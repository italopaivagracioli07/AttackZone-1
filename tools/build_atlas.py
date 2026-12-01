#!/usr/bin/env python3
"""Gera os atlas de animação (PNG + tabela Lua) a partir das folhas de sprites em tools/sheets/.

Uso (dentro da pasta do projeto):   python3 tools/build_atlas.py [reddeath takyon oceanking]
Requisitos: Python 3, Pillow, NumPy, SciPy.

Passos: detecta os quadros de cada folha (componentes conectados), remove o fundo escuro,
normaliza a escala por animação (ver tools/specs.py) e empacota tudo em assets/characters/<id>_atlas.*
"""
import sys, json, os, statistics
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import numpy as np
from PIL import Image
from scipy import ndimage as ndi
from extract_lib import *
from specs import SPECS

OUT = os.path.join(HERE, "..", "assets", "characters")
PAD = 3

SHEETS = {k: (v["sheet"], v["detect_thr"], {"reddeath": 5}.get(k, 4)) for k, v in SPECS.items() if "sheet" in v}


def detect(name):
    path, thr, dil = SHEETS[name]
    im = Image.open(os.path.join(HERE, path)).convert("RGB")
    a = np.array(im).astype(int)
    mask = a.max(axis=2) > thr
    # remove molduras: linhas retas longas (horizontais/verticais)
    hl = ndi.binary_opening(mask, structure=np.ones((1, 45)))
    vl = ndi.binary_opening(mask, structure=np.ones((45, 1)))
    lines = ndi.binary_dilation(hl | vl, structure=np.ones((3, 3)), iterations=2)
    mask = mask & ~lines
    d = ndi.binary_dilation(mask, structure=np.ones((3,3)), iterations=dil)
    lab, n = ndi.label(d, structure=np.ones((3,3)))
    objs = ndi.find_objects(lab)
    comps = []
    for i, sl in enumerate(objs, 1):
        y0, y1, x0, x1 = sl[0].start, sl[0].stop, sl[1].start, sl[1].stop
        area = int(mask[sl][lab[sl] == i].sum())
        w, h = x1 - x0, y1 - y0
        fill = area / float(w * h)
        if area < 400 or h < 38: continue
        if fill < 0.06 and (w > 250 or h > 250): continue   # molduras
        comps.append(dict(id=0, x0=x0, y0=y0, x1=x1, y1=y1, area=area, lab=i))
    comps.sort(key=lambda c: (c["y0"] // 60, c["x0"]))
    for k, c in enumerate(comps): c["id"] = k
    return im, comps, lab


def region_of(rgb, C, fs, dthr):
    kind = fs[0]
    if kind == "c":
        c = C[fs[1]]; return (c["x0"], c["y0"], c["x1"], c["y1"])
    if kind == "s":
        c = C[fs[1]]; n, k = fs[2], fs[3]
        sub = (rgb[c["y0"]:c["y1"], c["x0"]:c["x1"]].max(axis=2) > dthr).sum(axis=0)
        cuts = valley_splits(sub, n)
        return (c["x0"] + cuts[k], c["y0"], c["x0"] + cuts[k + 1], c["y1"])
    return fs[1]

def fx_frame(rgb, region, lo=6, hi=70):
    x0, y0, x1, y1 = region
    crop = rgb[y0:y1, x0:x1].astype(int)
    a = soft_alpha(crop, lo, hi)
    img = Image.fromarray(np.dstack([crop.astype(np.uint8), (a * 255).astype(np.uint8)]), "RGBA")
    bb = img.getchannel("A").point(lambda p: 255 if p > 30 else 0).getbbox()
    return img.crop(bb) if bb else img

def scale_img(img, f):
    w, h = max(1, round(img.width * f)), max(1, round(img.height * f))
    pm = img.convert("RGBa").resize((w, h), Image.LANCZOS)
    return pm.convert("RGBA")

def anchor_x(img, ax=None):
    a = np.array(img.getchannel("A")).astype(float)
    h, w = a.shape
    if ax is not None: return ax * w
    low = a[int(h * 0.45):, :] > 128
    cols = np.where(low.any(axis=0))[0]
    if len(cols) == 0: return w / 2
    xs = np.arange(w)
    com = (low.sum(axis=0) * xs).sum() / low.sum()
    return float(min(max(com, w * 0.3), w * 0.7))

def pack(items, maxw=2048):
    """items: [(key, img)] -> (atlas, {key:(x,y)}) com empacotamento em prateleiras."""
    order = sorted(items, key=lambda it: -it[1].height)
    x = y = PAD; shelf = 0; pos = {}
    for key, im in order:
        if x + im.width + PAD > maxw:
            x = PAD; y += shelf + PAD; shelf = 0
        pos[key] = (x, y); x += im.width + PAD; shelf = max(shelf, im.height)
    H = y + shelf + PAD
    atlas = Image.new("RGBA", (maxw, H), (0, 0, 0, 0))
    for key, im in order: atlas.alpha_composite(im, pos[key])
    return atlas, pos


def detect_white(path):
    """Componentes (quadros) de uma folha com fundo branco, em ordem de leitura."""
    rgb = np.array(Image.open(os.path.join(HERE, path)).convert("RGB"))
    fg = rgb.astype(int).min(axis=2) < 225
    lab, n = ndi.label(ndi.binary_dilation(fg, iterations=6))
    comps = []
    for i, sl in enumerate(ndi.find_objects(lab), 1):
        area = int(fg[sl][lab[sl] == i].sum())
        if area >= 3000:
            comps.append(dict(x0=sl[1].start, y0=sl[0].start, x1=sl[1].stop, y1=sl[0].stop))
    comps.sort(key=lambda c: (c["y0"] // 350, c["x0"]))
    return rgb, comps

def write_outputs(name, sp, items, meta, proj):
    atlas, pos = pack(items)
    for anim, m in meta.items():
        for i, fr in enumerate(m["frames"]):
            fr["x"], fr["y"] = pos[(anim, i)]
    if proj: proj["x"], proj["y"] = pos[("__proj__", 0)]
    atlas.save(f"{OUT}/{name}_atlas.png", optimize=True)
    lines = ["-- Gerado por tools/build_atlas.py. Não edite à mão.", "return {", f'  image = "assets/characters/{name}_atlas.png",', "  anims = {"]
    for anim in sp["anims"]:
        m = meta[anim]
        lines.append(f"    {anim} = {{ fps = {m['fps']}, frames = {{")
        for fr in m["frames"]:
            lines.append(f"      {{ x = {fr['x']}, y = {fr['y']}, w = {fr['w']}, h = {fr['h']}, px = {fr['px']}, py = {fr['py']} }},")
        lines.append("    } },")
    lines.append("  },")
    if proj: lines.append(f"  projectile = {{ x = {proj['x']}, y = {proj['y']}, w = {proj['w']}, h = {proj['h']} }},")
    lines.append("}")
    open(f"{OUT}/{name}_atlas.lua", "w").write("\n".join(lines) + "\n")
    print(name, "atlas", atlas.size, "frames", sum(len(m['frames']) for m in meta.values()))

def build_white(name):
    sp = SPECS[name]
    sheets = {k: detect_white(p) for k, p in sp["sheets"].items()}
    raw = {}
    for anim, d in sp["anims"].items():
        raw[anim] = []
        for key, idx in d["frames"]:
            rgb, comps = sheets[key]
            c = comps[idx]
            raw[anim].append(extract_white(rgb, (c["x0"], c["y0"], c["x1"], c["y1"])))
    idle_h = statistics.median(f.height for f in raw["idle"])
    base = sp["target"] / idle_h
    items, meta = [], {}
    for anim, d in sp["anims"].items():
        f = base * d["rel"]
        meta[anim] = dict(fps=d["fps"], frames=[])
        for i, img in enumerate(raw[anim]):
            s = scale_img(img, f)
            items.append(((anim, i), s))
            meta[anim]["frames"].append(dict(w=s.width, h=s.height, px=round(anchor_x(s), 1), py=s.height))
    write_outputs(name, sp, items, meta, None)

def build(name):
    sp = SPECS[name]
    if sp.get("mode") == "white":
        return build_white(name)
    dthr, cthr = sp["detect_thr"], sp["core_thr"]
    rgb = clean_lines(np.array(Image.open(os.path.join(HERE, sp["sheet"])).convert("RGB")), dthr)
    C = {c["id"]: c for c in detect(name)[1]}
    raw = {}
    for anim, d in sp["anims"].items():
        raw[anim] = []
        for fs in d["frames"]:
            reg = region_of(rgb, C, fs, dthr)
            opt = fs[-1] if isinstance(fs[-1], dict) else {}
            if opt.get("cut_top"): reg = (reg[0], reg[1] + opt["cut_top"], reg[2], reg[3])
            raw[anim].append((extract_frame(rgb, reg, cthr), fs[-1] if isinstance(fs[-1], dict) else {}))
    idle_h = statistics.median(f.height for f, _ in raw["idle"])
    base = sp["target"] / idle_h
    items, meta = [], {}
    for anim, d in sp["anims"].items():
        f = base * d["rel"]
        meta[anim] = dict(fps=d["fps"], frames=[])
        for i, (img, opt) in enumerate(raw[anim]):
            s = scale_img(img, f)
            px = anchor_x(s, opt.get("ax"))
            items.append(((anim, i), s))
            meta[anim]["frames"].append(dict(w=s.width, h=s.height, px=round(px, 1), py=s.height))
    proj = None
    if sp.get("projectile"):
        pj = sp["projectile"]
        reg = region_of(rgb, C, pj["region"], dthr)
        if pj.get("cut_left"): reg = (reg[0] + pj["cut_left"], reg[1], reg[2], reg[3])
        img = fx_frame(rgb, reg, *pj.get("alpha", (6, 70)))
        s = scale_img(img, pj["width"] / img.width)
        items.append((("__proj__", 0), s))
        proj = dict(w=s.width, h=s.height)
    atlas, pos = pack(items)
    for anim, m in meta.items():
        for i, fr in enumerate(m["frames"]):
            fr["x"], fr["y"] = pos[(anim, i)]
    if proj: proj["x"], proj["y"] = pos[("__proj__", 0)]
    atlas.save(f"{OUT}/{name}_atlas.png", optimize=True)
    # tabela Lua
    lines = ["-- Gerado por tools/build_atlas.py. Não edite à mão.", "return {", f'  image = "assets/characters/{name}_atlas.png",', "  anims = {"]
    for anim in sp["anims"]:
        m = meta[anim]
        lines.append(f"    {anim} = {{ fps = {m['fps']}, frames = {{")
        for fr in m["frames"]:
            lines.append(f"      {{ x = {fr['x']}, y = {fr['y']}, w = {fr['w']}, h = {fr['h']}, px = {fr['px']}, py = {fr['py']} }},")
        lines.append("    } },")
    lines.append("  },")
    if proj: lines.append(f"  projectile = {{ x = {proj['x']}, y = {proj['y']}, w = {proj['w']}, h = {proj['h']} }},")
    lines.append("}")
    open(f"{OUT}/{name}_atlas.lua", "w").write("\n".join(lines) + "\n")
    print(name, "atlas", atlas.size, "frames", sum(len(m['frames']) for m in meta.values()), "base", round(base, 2))
    return atlas, meta

if __name__ == "__main__":
    for n in (sys.argv[1:] or list(SPECS)):
        build(n)
