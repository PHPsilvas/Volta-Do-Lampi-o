"""Gera a arte e o mapa da Fase 3: "A Capela da Vila" (Mula sem Cabeça).

O largo de uma capela em ruína, numa vila do sertão, à noite: a capela com o
sino na torre, o cruzeiro no meio do largo calçado de pedra, colunas do
alpendre (derrubáveis), bancos e fardos de feno (queimáveis), postes com
lamparina, um cemitério pequeno atrás do muro e casinhas.

Usa as mesmas ferramentas das fases 1 e 2 (gerar_tiles_fases.py e
gerar_mapas_fases.py). Rodar de novo SOBRESCREVE o mapa.

Uso (a partir da raiz do projeto):
    python3 tools/gerar_fase3.py
"""
import math
import random

from PIL import Image, ImageDraw

import gerar_mapas_fases as gm
import gerar_tiles_fases as gt
from gerar_tiles_fases import (FLOR, MADEIRA, PEDRA, TELHA, T, chao, contorno, deco_tile, folha_mascara,
                               manchas, novo, pedrinhas, preencher, r, salvar, tiles_mascara, tufo)
from pixel_art import RAIZ

SAIDA = RAIZ / "Assets" / "Levels" / "Fase3"
OBJ = SAIDA / "objetos"
PROPS = RAIZ / "Scenes" / "Levels" / "Props" / "Fase3"
PROPS1 = RAIZ / "Scenes" / "Levels" / "Props" / "Fase1"

# terra batida da vila, cal, pedra do largo
VILA = [(164, 146, 118, 255), (176, 158, 128, 255), (152, 136, 110, 255), (186, 168, 138, 255)]
VILA_ESC = (132, 118, 96, 255)
REJUNTE = (110, 100, 88, 255)
LAJE = [(168, 160, 146, 255), (156, 148, 136, 255), (182, 174, 160, 255), (144, 136, 124, 255)]
CAL = [(228, 222, 206, 255), (212, 204, 188, 255), (196, 188, 172, 255), (238, 234, 222, 255)]
BARRADO = [(150, 92, 60, 255), (128, 76, 50, 255)]  # barra de barro no pé do muro
FENO = [(196, 164, 86, 255), (220, 190, 104, 255), (166, 136, 70, 255), (238, 210, 130, 255)]
BRONZE = [(120, 84, 40, 255), (164, 118, 54, 255), (204, 158, 80, 255), (236, 200, 120, 255)]
FERRO = [(50, 52, 58, 255), (84, 86, 94, 255)]
LAMP = [(255, 210, 120, 255), (255, 240, 180, 255)]


# ------------------------------------------------------------------ tiles
def gerar_tiles():
    chaos = []
    for i in range(4):
        chaos.append(chao(VILA, [14, 3, 2, 1], [(VILA_ESC, 2, (1, 2)), (VILA[3], 2, (1, 1))], 900 + i))
    for i in range(2):
        t = chao(VILA, [14, 3, 2, 1], [(PEDRA[1], 4, (1, 1)), (PEDRA[0], 2, (1, 1))], 910 + i)
        chaos.append(t)
    for i in range(2):
        t = chao(VILA, [10, 5, 2, 2], [(VILA_ESC, 5, (1, 2))], 920 + i)
        gt.rachaduras(t, random.Random(930 + i), cor=VILA_ESC, n=3)
        chaos.append(t)
    salvar(folha_mascara(chaos), SAIDA, "chao.png")

    # calçamento do largo: pedras irregulares com rejunte
    def pintar_largo(img, mask):
        rng = random.Random(1000 + mask)
        preencher(img, 0, 0, T, T, [REJUNTE], [1], rng)
        d = ImageDraw.Draw(img)
        for linha, y in enumerate(range(0, T, 4)):
            desloc = 2 if linha % 2 else 0
            for x in range(-desloc, T, 5):
                c = rng.choice(LAJE)
                d.rectangle((x + 1, y + 1, x + 4, y + 3), fill=c)
                d.point((x + 1, y + 1), fill=LAJE[2])
        manchas(img, 0, 0, T, T, VILA[2], 2, rng)

    salvar(folha_mascara(tiles_mascara(pintar_largo, REJUNTE, 2, 41, cor_borda2=VILA_ESC)), SAIDA, "largo.png")

    # muro de taipa caiado (borda da arena, com colisão)
    def pintar_muro(img, mask):
        rng = random.Random(1100 + mask)
        preencher(img, 0, 0, T, T, CAL, [8, 4, 1, 2], rng)
        d = ImageDraw.Draw(img)
        # cal descascada mostrando o barro
        for _ in range(2):
            x, y = rng.randrange(1, 12), rng.randrange(1, 12)
            d.rectangle((x, y, x + rng.randint(1, 3), y + rng.randint(0, 2)), fill=BARRADO[0])
        if not mask & gt.S:
            d.rectangle((0, 12, 15, 15), fill=BARRADO[1])

    salvar(folha_mascara(tiles_mascara(pintar_muro, CAL[2], 1, 51, cor_borda2=CAL[1])), SAIDA, "muro.png")

    decos = [
        deco_tile(tufo([(150, 140, 80, 255), (176, 164, 96, 255)], 4), 61),
        deco_tile(tufo([(122, 118, 70, 255), (150, 140, 80, 255)], 3), 62),
        deco_tile(pedrinhas([PEDRA[0], PEDRA[2]]), 63),
        deco_tile(gt.galhos(MADEIRA[1]), 64),
        deco_tile(gt.florzinhas(FLOR), 65),
        deco_tile(lambda d, rng: [d.point((rng.randint(2, 13), rng.randint(2, 13)), fill=FENO[1]) for _ in range(6)], 66),
        deco_tile(gt.cascos((110, 96, 80, 255)), 67),  # marcas de casco no chão
        deco_tile(lambda d, rng: [r(d, x, y, x + 1, y, TELHA[0]) for x, y in
                                  [(rng.randint(2, 12), rng.randint(2, 12)) for _ in range(3)]], 68),
    ]
    salvar(folha_mascara(decos), SAIDA, "decoracao.png")


# ------------------------------------------------------------------ objetos
def capela():
    """Fachada caiada com porta, óculo, frontão e torre do sino à direita."""
    w, h = 104, 112
    img, d = novo(w, h)
    c0, c1, c2, c3 = CAL
    m0, m1, m2, m3 = MADEIRA
    t0, t1, t2 = TELHA
    rng = random.Random(7)
    # telhado da nave aparecendo atrás
    d.polygon([(6, 40), (40, 26), (74, 40), (74, 56), (6, 56)], fill=t1)
    for y in range(30, 56, 3):
        d.line([(8, y), (72, y)], fill=t0)
    # corpo da nave (fachada)
    r(d, 8, 50, 72, 110, c0)
    # frontão triangular com cruz
    d.polygon([(8, 52), (40, 20), (72, 52)], fill=c0)
    d.line([(8, 52), (40, 20), (72, 52)], fill=c2)
    r(d, 39, 6, 41, 20, m1)
    r(d, 35, 10, 45, 12, m1)
    # óculo
    d.ellipse((33, 34, 47, 48), fill=c2)
    d.ellipse((35, 36, 45, 46), fill=(40, 30, 40, 255))
    d.line([(40, 36), (40, 46)], fill=m0)
    d.line([(35, 41), (45, 41)], fill=m0)
    # porta de madeira em arco, entreaberta
    d.rectangle((30, 74, 50, 110), fill=m1)
    d.ellipse((30, 66, 50, 82), fill=m1)
    d.rectangle((41, 74, 50, 110), fill=(24, 16, 16, 255))
    d.ellipse((41, 66, 50, 82), fill=(24, 16, 16, 255))
    d.line([(40, 70), (40, 110)], fill=m0)
    for y in range(78, 110, 6):
        d.line([(31, y), (39, y)], fill=m2)
    # janelinhas
    for x in (14, 58):
        r(d, x, 64, x + 8, 76, (40, 30, 40, 255))
        r(d, x, 64, x + 8, 64, m1)
    # barrado de barro e cal descascada
    r(d, 8, 104, 72, 110, BARRADO[0])
    for _ in range(14):
        x, y = rng.randrange(10, 70), rng.randrange(52, 100)
        if img.getpixel((x, y)) == c0:
            r(d, x, y, x + rng.randint(1, 3), y + rng.randint(0, 2), rng.choice([c1, c2, BARRADO[0]]))
    # torre do sino (à direita)
    r(d, 74, 24, 98, 110, c1)
    d.polygon([(72, 26), (86, 6), (100, 26)], fill=t1)
    d.line([(72, 26), (86, 6), (100, 26)], fill=t0)
    r(d, 78, 32, 94, 50, (34, 26, 32, 255))  # vão do sino (o sino é outro nó)
    d.arc((78, 26, 94, 40), 180, 360, fill=c2)
    r(d, 78, 30, 94, 32, (34, 26, 32, 255))
    r(d, 84, 32, 88, 33, m0)  # trave do sino
    r(d, 74, 104, 98, 110, BARRADO[0])
    r(d, 82, 70, 90, 80, (40, 30, 40, 255))
    # rachadura grande na torre
    x, y = 90, 56
    for _ in range(16):
        d.point((x, y), fill=c3 if False else c2)
        x += rng.choice((-1, 0, 1))
        y += 1
    # degraus
    r(d, 26, 108, 54, 111, PEDRA[1])
    return contorno(img)


def sino(caido=False):
    if not caido:
        img, d = novo(14, 14)
        r(d, 6, 0, 7, 1, FERRO[0])
        d.polygon([(4, 2), (9, 2), (11, 9), (13, 11), (0, 11), (2, 9)], fill=BRONZE[1])
        d.line([(4, 3), (2, 10)], fill=BRONZE[2])
        d.line([(1, 11), (12, 11)], fill=BRONZE[0])
        r(d, 6, 12, 7, 13, FERRO[1])  # badalo
        return contorno(img)
    img, d = novo(22, 14)
    d.polygon([(2, 12), (6, 2), (14, 1), (20, 6), (21, 12)], fill=BRONZE[1])
    d.ellipse((12, 4, 21, 13), fill=BRONZE[0])
    d.ellipse((14, 6, 19, 11), fill=(40, 26, 20, 255))
    d.line([(6, 3), (3, 11)], fill=BRONZE[2])
    d.line([(9, 2), (11, 8), (9, 11)], fill=(60, 40, 24, 255))  # rachado
    return contorno(img)


def cruzeiro():
    img, d = novo(24, 48)
    m0, m1, m2, m3 = MADEIRA
    # base de pedra em degraus
    r(d, 1, 40, 22, 47, PEDRA[0])
    r(d, 4, 34, 19, 40, PEDRA[1])
    r(d, 4, 34, 19, 34, PEDRA[2])
    r(d, 1, 40, 22, 40, PEDRA[2])
    # cruz alta
    r(d, 10, 2, 13, 34, m1)
    r(d, 10, 2, 10, 34, m2)
    r(d, 3, 9, 20, 12, m1)
    r(d, 3, 9, 20, 9, m2)
    # fitas e velas na base
    d.line([(13, 13), (16, 19)], fill=FLOR[0])
    d.line([(10, 13), (8, 18)], fill=FLOR[2])
    for x in (6, 17):
        r(d, x, 31, x, 33, gt.VELA[0])
        d.point((x, 30), fill=gt.VELA[2])
    return contorno(img)


def banco():
    img, d = novo(28, 12)
    m0, m1, m2, m3 = MADEIRA
    r(d, 1, 2, 26, 5, m1)
    r(d, 1, 2, 26, 2, m2)
    r(d, 2, 6, 25, 8, m1)
    for x in (3, 23):
        r(d, x, 6, x + 1, 11, m0)
    return contorno(img)


def fardo():
    img, d = novo(18, 14)
    f0, f1, f2, f3 = FENO
    r(d, 1, 2, 16, 12, f0)
    r(d, 1, 2, 16, 4, f1)
    rng = random.Random(3)
    for _ in range(18):
        x, y = rng.randrange(2, 16), rng.randrange(3, 12)
        d.point((x, y), fill=rng.choice([f2, f3, f1]))
    for x in (5, 12):
        d.line([(x, 2), (x, 12)], fill=MADEIRA[0])
    return contorno(img)


def coluna():
    img, d = novo(12, 36)
    c0, c1, c2, c3 = CAL
    r(d, 1, 30, 10, 35, PEDRA[1])  # base
    r(d, 2, 4, 9, 30, c0)
    r(d, 2, 4, 3, 30, c3)
    r(d, 8, 4, 9, 30, c2)
    r(d, 1, 1, 10, 4, c1)  # capitel
    rng = random.Random(9)
    for _ in range(5):
        x, y = rng.randrange(3, 8), rng.randrange(6, 28)
        r(d, x, y, x + 1, y + rng.randint(0, 2), BARRADO[0])
    return contorno(img)


def destrocos():
    img, d = novo(18, 12)
    rng = random.Random(11)
    for _ in range(7):
        x, y = rng.randrange(1, 13), rng.randrange(2, 9)
        d.polygon([(x, y), (x + 4, y - 1), (x + 5, y + 2), (x + 1, y + 3)], fill=rng.choice(TELHA))
    d.line([(1, 9), (16, 5)], fill=MADEIRA[1], width=2)
    for _ in range(4):
        d.point((rng.randrange(2, 16), rng.randrange(2, 10)), fill=gt.BRASA[0])
    return contorno(img)


def poste():
    img, d = novo(12, 38)
    m0, m1, m2, m3 = MADEIRA
    r(d, 5, 6, 6, 37, m1)
    r(d, 5, 6, 5, 37, m2)
    r(d, 6, 6, 10, 7, m1)  # braço
    r(d, 8, 8, 11, 13, FERRO[0])  # lamparina
    r(d, 9, 9, 10, 12, LAMP[0])
    d.point((9, 10), fill=LAMP[1])
    return contorno(img)


def casinha(semente=5):
    w, h = 50, 46
    img, d = novo(w, h)
    rng = random.Random(semente)
    t0, t1, t2 = TELHA
    m0, m1, m2, m3 = MADEIRA
    d.polygon([(0, 18), (8, 4), (42, 4), (49, 18)], fill=t1)
    for y in range(6, 18, 3):
        d.line([(2, y), (47, y)], fill=t0)
    r(d, 3, 18, 46, 45, CAL[0])
    r(d, 3, 40, 46, 45, BARRADO[0])
    r(d, 20, 27, 29, 45, m1)
    r(d, 25, 27, 29, 45, (24, 16, 16, 255))
    r(d, 7, 24, 14, 31, (40, 30, 40, 255))
    r(d, 36, 24, 43, 31, (60, 46, 30, 255) if semente % 2 else (40, 30, 40, 255))
    if semente % 2:
        d.point((39, 27), fill=LAMP[0])  # luz acesa na janela
    for _ in range(8):
        x, y = rng.randrange(4, 45), rng.randrange(19, 39)
        r(d, x, y, x + rng.randint(1, 2), y + rng.randint(0, 1), CAL[2])
    return contorno(img)


def muro_baixo():
    img, d = novo(48, 12)
    r(d, 0, 2, 47, 11, CAL[1])
    r(d, 0, 2, 47, 3, CAL[3])
    r(d, 0, 9, 47, 11, BARRADO[0])
    for x in (10, 30):
        r(d, x, 4, x + 3, 6, BARRADO[1])
    return contorno(img)


def gerar_objetos():
    salvar(capela(), OBJ, "capela.png")
    salvar(sino(), OBJ, "sino.png")
    salvar(sino(caido=True), OBJ, "sino_caido.png")
    salvar(cruzeiro(), OBJ, "cruzeiro.png")
    salvar(banco(), OBJ, "banco.png")
    salvar(fardo(), OBJ, "fardo.png")
    salvar(coluna(), OBJ, "coluna.png")
    salvar(destrocos(), OBJ, "destrocos.png")
    salvar(poste(), OBJ, "poste.png")
    salvar(casinha(5), OBJ, "casinha.png")
    salvar(casinha(6), OBJ, "casinha2.png")
    salvar(muro_baixo(), OBJ, "muro_baixo.png")


# ------------------------------------------------------------------ mapa
def gerar_mapa():
    LAMP_LUZ = dict(cor=(1, 0.75, 0.4, 1), energia=1.0, escala=1.1, pos=(4.5, -25))
    QUEIMAVEL = "res://Scripts/Levels/Fase3/queimavel.gd"
    DERRUBAVEL = "res://Scripts/Levels/Fase3/derrubavel.gd"
    P = {}
    P["capela"] = gm.gerar_prop(PROPS / "capela.tscn", "Capela", OBJ / "capela.png", colisao=(98, 22),
                                luz=dict(cor=(1, 0.6, 0.3, 1), energia=0.8, escala=1.0, pos=(4, -14)))
    P["cruzeiro"] = gm.gerar_prop(PROPS / "cruzeiro.tscn", "Cruzeiro", OBJ / "cruzeiro.png", colisao=(20, 10),
                                  luz=dict(cor=(1, 0.72, 0.38, 1), energia=0.7, escala=0.8, pos=(0, -12)))
    P["banco"] = gm.gerar_prop(PROPS / "banco.tscn", "Banco", OBJ / "banco.png", colisao=(26, 6), script=QUEIMAVEL)
    P["fardo"] = gm.gerar_prop(PROPS / "fardo.tscn", "Fardo", OBJ / "fardo.png", colisao=(16, 8), script=QUEIMAVEL)
    P["coluna"] = gm.gerar_prop(PROPS / "coluna.tscn", "Coluna", OBJ / "coluna.png", colisao=(10, 6), script=DERRUBAVEL)
    P["poste"] = gm.gerar_prop(PROPS / "poste.tscn", "Poste", OBJ / "poste.png", colisao=(3, 3), luz=LAMP_LUZ)
    P["casinha"] = gm.gerar_prop(PROPS / "casinha.tscn", "Casinha", OBJ / "casinha.png", colisao=(46, 14))
    P["casinha2"] = gm.gerar_prop(PROPS / "casinha2.tscn", "Casinha2", OBJ / "casinha2.png", colisao=(46, 14),
                                  luz=dict(cor=(1, 0.7, 0.35, 1), energia=0.6, escala=0.5, pos=(14, -16)))
    P["muro_baixo"] = gm.gerar_prop(PROPS / "muro_baixo.tscn", "MuroBaixo", OBJ / "muro_baixo.png", colisao=(48, 8))
    # reaproveita objetos da Fase 1 no cemitério
    P["cruz"] = PROPS1 / "cruz.tscn"
    P["cova"] = PROPS1 / "cova.tscn"
    P["mandacaru"] = PROPS1 / "mandacaru_baixo.tscn"
    P["xique"] = PROPS1 / "xique_xique.tscn"

    fontes = [gm.Fonte(0, SAIDA / "chao.png"), gm.Fonte(1, SAIDA / "largo.png"),
              gm.Fonte(2, SAIDA / "muro.png", colide=True), gm.Fonte(3, SAIDA / "decoracao.png")]
    tileset = SAIDA / "tileset_fase3.tres"
    gm.gerar_tileset(tileset, fontes)

    rng = random.Random(3)
    m = gm.Mapa("MapaFase3", tileset)
    chao_c = m.camada("Chao", -4)
    largo = m.camada("Largo", -3)
    deco = m.camada("Decoracao", -2)
    muro = m.camada("Muro", -1)

    parede = gm.borda_com_bolsas(rng, 0.0)
    gm.pintar_mascara(muro, parede, 2)

    # largo calçado: elipse grande em volta do cruzeiro + caminho até a capela
    pedra = set()
    for x in range(LARG := gm.LARG):
        for y in range(gm.ALT):
            if math.hypot((x - 13) / 9.0, (y - 13.5) / 7.2) < 1.0 + gm.ruido(x, y, 2.0) * 0.6:
                pedra.add((x, y))
            if 12 <= x <= 14 and 6 <= y <= 9:
                pedra.add((x, y))
    pedra = gm.suavizar(pedra, 1) - parede
    gm.pintar_mascara(largo, pedra, 1, fora_conta=False)

    for x in range(gm.LARG):
        for y in range(gm.ALT):
            chao_c.por(x, y, 0, rng.choices(range(8), (6, 4, 3, 3, 1, 1, 1, 1))[0])
            if (x, y) in parede or (x, y) in pedra:
                continue
            if rng.random() < 0.12:
                deco.por(x, y, 3, rng.choices((0, 1, 2, 3, 4, 5), (4, 4, 2, 2, 1, 1))[0])
    for (x, y) in ((12, 15), (15, 11), (10, 12), (17, 16)):
        deco.por(x, y, 3, 6)  # marcas de casco no largo

    # --- capela no topo, sino na torre (o nó do sino é criado na cena da fase)
    m.prop(P["capela"], 13.5, 7.1)
    m.prop(P["cruzeiro"], 13.5, 13.6)
    # cemitério atrás de um muro baixo (canto superior esquerdo)
    m.prop(P["muro_baixo"], 5.0, 6.6)
    for (x, y) in ((3.0, 3.6), (5.0, 3.2), (7.0, 3.8)):
        m.prop(P["cruz"], x, y)
        m.prop(P["cova"], x, y + 0.5)
    m.prop(P["mandacaru"], 2.2, 5.6)
    # casinhas (direita no alto, esquerda embaixo)
    m.prop(P["casinha2"], 22.0, 5.0)
    m.prop(P["casinha"], 4.0, 22.6)
    m.prop(P["casinha2"], 23.0, 22.6)
    # colunas do alpendre em ruína (derrubáveis), flanqueando o largo
    for (x, y) in ((7.5, 10.0), (7.5, 17.2), (19.5, 10.0), (19.5, 17.2), (10.0, 8.6), (17.0, 8.6)):
        m.prop(P["coluna"], x, y)
    # bancos em volta do cruzeiro (queimáveis)
    for (x, y) in ((10.4, 14.2), (16.6, 14.2), (13.5, 18.0)):
        m.prop(P["banco"], x, y)
    # fardos de feno nas beiradas (queimáveis, em grupos: o fogo pula de um para outro)
    for (x, y) in ((3.6, 11.6), (4.4, 12.4), (3.4, 13.3), (23.4, 11.2), (22.6, 12.1), (23.6, 13.0),
                   (6.5, 19.8), (7.3, 20.4), (20.6, 19.6), (19.8, 20.4), (11.6, 21.2), (15.4, 21.2)):
        m.prop(P["fardo"], x, y)
    for (x, y) in ((5.0, 8.4), (22.0, 8.4), (5.2, 18.0), (21.8, 18.0)):
        m.prop(P["poste"], x, y)
    for (x, y) in ((2.4, 17.0), (24.6, 16.6), (9.0, 2.4), (18.6, 2.6)):
        m.prop(P["xique"], x, y)

    m.extras.append('[node name="Noite" type="CanvasModulate" parent="."]\ncolor = Color(0.46, 0.47, 0.64, 1)')
    sub, no = gm.particulas("Poeira", (864, 900), (800, 600), (0.85, 0.8, 0.7, 0.0), (0.85, 0.8, 0.7, 0.0),
                            20, 6.0, (14, -2), (6, 16), (3, 5), z=3)
    sub = sub.replace("colors = PackedColorArray(0.85, 0.8, 0.7, 0, 0.85, 0.8, 0.7, 0)",
                      "colors = PackedColorArray(0.85, 0.8, 0.7, 0, 0.85, 0.8, 0.7, 0.3, 0.85, 0.8, 0.7, 0)")
    sub = sub.replace("offsets = PackedFloat32Array(0, 1)", "offsets = PackedFloat32Array(0, 0.5, 1)")
    m.sub_extra.append(sub)
    m.extras.append(no)
    m.salvar(RAIZ / "Scenes" / "Levels" / "Mapas" / "mapa_fase3.tscn")


if __name__ == "__main__":
    gerar_tiles()
    gerar_objetos()
    gerar_mapa()
