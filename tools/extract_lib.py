import numpy as np
from PIL import Image
from scipy import ndimage as ndi

def valley_splits(colsum, n, minw=20):
    """Divide um perfil de colunas em n partes escolhendo os vales mais fundos perto das divisões iguais."""
    L = len(colsum)
    cuts = []
    for k in range(1, n):
        center = int(L * k / n)
        lo, hi = max(minw, center - L // (n * 3)), min(L - minw, center + L // (n * 3))
        seg = colsum[lo:hi]
        # menor valor; empate => mais perto do centro
        m = seg.min()
        cand = [lo + i for i, v in enumerate(seg) if v <= m + 1]
        cuts.append(min(cand, key=lambda c: abs(c - center)))
    return [0] + cuts + [L]

def soft_alpha(rgb, t0, t1):
    v = rgb.max(axis=2).astype(float)
    return np.clip((v - t0) / float(t1 - t0), 0, 1)

def extract_frame(rgb_full, region, core_thr, soft=(10, 60), close=3, keep_islands=False, min_island=12):
    """rgb_full: HxWx3 uint8 da folha. region: (x0,y0,x1,y1) em coords da folha.
    Retorna RGBA recortado rente ao conteúdo."""
    x0, y0, x1, y1 = region
    crop = rgb_full[y0:y1, x0:x1].astype(int)
    v = crop.max(axis=2)
    core = v > core_thr
    if close:
        core = ndi.binary_closing(core, structure=np.ones((close, close)))
    core = ndi.binary_fill_holes(core)
    # mantém o componente principal + pedaços próximos (espadas, mechas); descarta texto e sobras
    lab, n = ndi.label(core, structure=np.ones((3, 3)))
    if n > 1:
        sizes = ndi.sum(core, lab, range(1, n + 1))
        main = 1 + int(np.argmax(sizes))
        near_main = ndi.binary_dilation(lab == main, structure=np.ones((3, 3)), iterations=5)
        keep = np.zeros(n + 1, bool)
        keep[main] = True
        for i in range(1, n + 1):
            if i != main and sizes[i - 1] >= min_island and (near_main & (lab == i)).any():
                keep[i] = True
        core = keep[lab]
    a = soft_alpha(crop, *soft)
    near = ndi.binary_dilation(core, structure=np.ones((3, 3)), iterations=3)
    alpha = np.where(core, 1.0, np.where(near, a, 0.0))
    out = np.dstack([crop.astype(np.uint8), (alpha * 255).astype(np.uint8)])
    img = Image.fromarray(out, "RGBA")
    bb = img.getchannel("A").point(lambda p: 255 if p > 40 else 0).getbbox()
    return img.crop(bb) if bb else img

def preview(frames, path, scale=2, bg=(90, 30, 40)):
    W = sum(f.width * scale + 8 for f in frames) + 8
    H = max(f.height for f in frames) * scale + 16
    sheet = Image.new("RGBA", (W, H), bg + (255,))
    x = 8
    for f in frames:
        g = f.resize((f.width * scale, f.height * scale), Image.NEAREST)
        sheet.alpha_composite(g, (x, H - 8 - g.height)); x += g.width + 8
    sheet.convert("RGB").save(path)


def clean_lines(rgb, thr):
    """Apaga (pinta de preto) linhas retas finas das molduras, preservando áreas grossas."""
    m = rgb.max(axis=2) > thr
    hl = ndi.binary_opening(m, structure=np.ones((1, 30)))
    vl = ndi.binary_opening(m, structure=np.ones((30, 1)))
    thick = ndi.binary_dilation(ndi.binary_opening(m, structure=np.ones((5, 5))), structure=np.ones((3, 3)), iterations=2)
    lines = ndi.binary_dilation(hl | vl, structure=np.ones((3, 3)), iterations=1) & ~thick
    out = rgb.copy()
    out[lines] = 0
    return out


def white_bg_mask(rgb, min_hole=1500):
    """True onde há FUNDO branco. Considera fundo as áreas quase brancas ligadas à borda ou
    grandes (vãos entre braço e corpo); brilhos pequenos e fechados (chifre) continuam personagem."""
    a = rgb.astype(int)
    cand = (a.min(axis=2) > 232) & ((a.max(axis=2) - a.min(axis=2)) < 28)
    lab, n = ndi.label(cand)
    if n == 0:
        return cand
    h, w = cand.shape
    border = set(np.unique(np.concatenate([lab[0, :], lab[-1, :], lab[:, 0], lab[:, -1]])))
    sizes = ndi.sum(cand, lab, range(1, n + 1))
    keep = np.zeros(n + 1, bool)
    for i in range(1, n + 1):
        if i in border or sizes[i - 1] >= min_hole:
            keep[i] = True
    return keep[lab] & cand

def extract_white(rgb_full, region, margin=8):
    """Recorta um quadro de uma folha com fundo branco e devolve RGBA com borda suave."""
    x0, y0, x1, y1 = region
    H, W = rgb_full.shape[:2]
    x0, y0, x1, y1 = max(0, x0 - margin), max(0, y0 - margin), min(W, x1 + margin), min(H, y1 + margin)
    crop = rgb_full[y0:y1, x0:x1]
    fg = ~white_bg_mask(crop, 350)
    fg = ndi.binary_closing(fg, structure=np.ones((3, 3)))
    # fecha só buracos minúsculos; vãos grandes (entre pernas/braços) continuam transparentes
    holes, nh = ndi.label(ndi.binary_fill_holes(fg) & ~fg)
    for i, sz in enumerate(ndi.sum(holes > 0, holes, range(1, nh + 1)), 1):
        if sz < 250: fg |= (holes == i)
    lab, n = ndi.label(fg, structure=np.ones((3, 3)))
    if n > 1:
        sizes = ndi.sum(fg, lab, range(1, n + 1))
        main = 1 + int(np.argmax(sizes))
        near = ndi.binary_dilation(lab == main, structure=np.ones((3, 3)), iterations=8)
        keep = np.zeros(n + 1, bool); keep[main] = True
        for i in range(1, n + 1):
            if i != main and sizes[i - 1] >= 40 and (near & (lab == i)).any(): keep[i] = True
        fg = keep[lab]
    fg = ndi.binary_erosion(fg, structure=np.ones((3, 3)), iterations=1)   # tira o halo claro do JPEG
    alpha = ndi.gaussian_filter(fg.astype(float), 0.8)
    out = np.dstack([crop.astype(np.uint8), (np.clip(alpha * 1.15, 0, 1) * 255).astype(np.uint8)])
    img = Image.fromarray(out, "RGBA")
    bb = img.getchannel("A").point(lambda p: 255 if p > 40 else 0).getbbox()
    return img.crop(bb) if bb else img
