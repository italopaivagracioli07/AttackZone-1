# Especificação final dos atlas.
# Quadro:  ("c", id) | ("s", id, n, k) | ("r", (x0,y0,x1,y1))  [+ dict opcional: ax=fração do pivô X, fx=True p/ efeito]
# rel  = escala relativa da animação (a IA desenhou cada seção em tamanho diferente)
SPECS = {
 "reddeath": dict(
    sheet="sheets/Sprites_RedDeath_3.png", detect_thr=45, core_thr=16, target=310,
    anims=dict(
        idle=dict(fps=6, rel=1.0, frames=[("c",0),("c",1),("c",2),("c",3)]),
        walk=dict(fps=8, rel=1.27, frames=[("s",6,2,0),("s",6,2,1)]),
        run=dict(fps=11, rel=1.27, frames=[("s",7,3,0),("s",7,3,1),("s",7,3,2)]),
        jump=dict(fps=1, rel=1.27, frames=[("c",4)]),
        punch=dict(fps=1, rel=1.30, frames=[("s",5,4,0),("s",5,4,1)]),
        kick=dict(fps=1, rel=1.30, frames=[("s",5,4,2),("s",5,4,3,{"ax":0.36})]),
        special=dict(fps=1, rel=1.30, frames=[("c",11),("r",(604,262,694,350))]),
        block=dict(fps=1, rel=1.30, frames=[("c",15)]),
        blockhit=dict(fps=1, rel=1.30, frames=[("c",17,{"ax":0.33})]),
        hurt=dict(fps=1, rel=1.30, frames=[("c",18),("s",23,2,0),("c",24)]),
    ),
    projectile=dict(region=("r",(690,250,918,350,)), width=215, fx=True)),
 "takyon": dict(
    sheet="sheets/Sprites_Takyon_2.png", detect_thr=70, core_thr=45, target=300,
    anims=dict(
        idle=dict(fps=6, rel=1.0, frames=[("c",1),("c",2),("c",3),("c",4),("c",5)]),
        walk=dict(fps=8, rel=1.22, frames=[("s",7,2,0),("s",7,2,1),("c",8)]),
        run=dict(fps=11, rel=1.22, frames=[("s",9,3,0),("s",9,3,1),("s",9,3,2)]),
        jump=dict(fps=1, rel=1.32, frames=[("c",12),("c",13),("c",14,{"cut_top":14})]),
        block=dict(fps=1, rel=1.15, frames=[("c",18)]),
        hurt=dict(fps=1, rel=1.22, frames=[("s",20,3,0),("s",20,3,1),("s",20,3,2)]),
        punch=dict(fps=1, rel=1.22, frames=[("c",24),("c",25)]),
        kick=dict(fps=1, rel=1.22, frames=[("c",26),("s",27,3,0),("s",27,3,2)]),
        special=dict(fps=1, rel=1.22, frames=[("s",39,2,0)]),
        win=dict(fps=1, rel=1.12, frames=[("c",17)]),
        ko=dict(fps=1, rel=1.0, frames=[("r",(1417,862,1528,1010))]),
    ),
    projectile=dict(region=("s",39,2,1), width=105, fx=True, cut_left=38)),
 "oceanking": dict(
    sheet="sheets/OceanKing__Water_and_Ice_Moveset.png", detect_thr=85, core_thr=55, target=290,
    anims=dict(
        idle=dict(fps=6, rel=1.0, frames=[("c",0),("c",1),("c",2),("c",3)]),
        walk=dict(fps=9, rel=1.0, frames=[("c",4),("c",5),("c",6),("c",7),("c",8)]),
        run=dict(fps=12, rel=1.0, frames=[("c",9),("c",10),("c",11)]),
        jump=dict(fps=1, rel=1.0, frames=[("c",12),("c",13),("c",14)]),
        fall=dict(fps=1, rel=1.0, frames=[("c",16),("c",17),("c",18)]),
        block=dict(fps=1, rel=1.0, frames=[("c",19),("c",20),("c",21),("c",22)]),
        punch=dict(fps=1, rel=1.0, frames=[("c",15),("c",23)]),
        kick=dict(fps=1, rel=1.0, frames=[("c",26),("c",29)]),
        special=dict(fps=1, rel=1.0, frames=[("c",31),("r",(1135,535,1262,645))]),
        hurt=dict(fps=1, rel=1.0, frames=[("c",53),("c",54)]),
        ko=dict(fps=1, rel=1.0, frames=[("c",55),("c",56),("c",65)]),
    ),
    projectile=dict(region=("r",(1385,528,1522,632)), width=170, fx=True, alpha=(34,120))),
 "razer": dict(
    mode="white", target=292,
    sheets=dict(a="sheets/razer_a.jpg", b="sheets/razer_b.jpg", c="sheets/razer_idle.jpg"),
    # As folhas a/b têm a mesma escala/proporção (rel 1.0). A folha "c" (idle) foi desenhada
    # com corpo mais alto e cabeça menor: só a pose de vitória vem dela, reescalada (rel 0.80)
    # para a cabeça ficar do mesmo tamanho. O idle usa a pose parada da folha a.
    anims=dict(
        idle=dict(fps=1, rel=1.0, frames=[("a",0)]),
        walk=dict(fps=1, rel=1.0, frames=[("a",1)]),
        run=dict(fps=1, rel=1.0, frames=[("a",2)]),
        jump=dict(fps=1, rel=1.0, frames=[("b",0),("b",1),("a",3)]),
        punch=dict(fps=1, rel=1.0, frames=[("a",4),("a",5)]),
        kick=dict(fps=1, rel=1.0, frames=[("b",4),("a",3)]),
        special=dict(fps=1, rel=1.0, frames=[("a",6),("a",5)]),
        block=dict(fps=1, rel=1.0, frames=[("b",3)]),
        hurt=dict(fps=1, rel=1.0, frames=[("b",2),("b",5)]),
        win=dict(fps=1, rel=0.80, frames=[("c",2)]),
    )),
}
