"""Gera a arte dos mapas das fases 1 e 2 (tiles 16x16 e objetos).

Fase 1 - "A Encruzilhada" (O Encourado): caatinga à noite, estrada de terra
em cruz, cruzes de beira de estrada com velas, casa de taipa em ruína,
curral abandonado, mandacarus e ossadas.

Fase 2 - "O Brejo Queimado" (Boitatá): campo queimado à beira de um brejo,
com fogo-fátuo sobre a água, árvores carbonizadas, carcaças e os restos
deixados por quem pôs fogo no mato (o Boitatá castiga quem queima o campo).

Estilo: o mesmo do tileset "Pixel Lands" e dos bosses (contorno escuro de
1px nos objetos, tiles de 16px, o jogo escala tudo por 4).

Uso (a partir da raiz do projeto):
    python3 tools/gerar_tiles_fases.py

Saída em Assets/Levels/Fase1 e Assets/Levels/Fase2.
"""
import random
from PIL import Image, ImageDraw

import pixel_art
from pixel_art import RAIZ

T = 16
SAIDA1 = RAIZ / "Assets" / "Levels" / "Fase1"
SAIDA2 = RAIZ / "Assets" / "Levels" / "Fase2"

N, E, S, W = 1, 2, 4, 8  # bits da máscara de vizinhos (tiles de borda)

# ------------------------------------------------------------------ paletas
CONTORNO = (34, 22, 20, 255)
# fase 1: terra da caatinga
TERRA = [(176, 128, 82, 255), (190, 140, 90, 255), (202, 154, 100, 255), (164, 116, 74, 255)]
TERRA_ESC = (138, 96, 62, 255)
RACHA = (110, 74, 50, 255)
ESTRADA = [(214, 172, 118, 255), (224, 184, 128, 255), (204, 160, 108, 255)]
ESTRADA_BORDA = (186, 138, 88, 255)
SULCO = (178, 132, 86, 255)
SECO = [(150, 128, 70, 255), (178, 156, 88, 255), (122, 104, 60, 255)]  # capim seco
ESPINHO = [(62, 70, 48, 255), (84, 92, 58, 255), (104, 108, 66, 255), (48, 52, 40, 255)]  # caatinga densa
PEDRA = [(104, 98, 92, 255), (138, 130, 120, 255), (170, 162, 150, 255), (78, 72, 70, 255)]
CACTO = [(46, 84, 58, 255), (70, 118, 72, 255), (104, 150, 88, 255), (30, 58, 44, 255)]
MADEIRA = [(78, 52, 34, 255), (112, 78, 48, 255), (146, 106, 66, 255), (56, 38, 28, 255)]
TAIPA = [(150, 98, 62, 255), (176, 120, 78, 255), (198, 146, 98, 255), (118, 76, 50, 255)]
TELHA = [(132, 58, 38, 255), (164, 78, 48, 255), (190, 104, 64, 255)]
OSSO = [(214, 206, 184, 255), (240, 234, 214, 255), (170, 160, 140, 255)]
COURO = [(96, 56, 28, 255), (140, 86, 42, 255), (180, 120, 60, 255)]
VELA = [(236, 226, 196, 255), (255, 240, 170, 255), (255, 170, 60, 255)]
FLOR = [(214, 70, 90, 255), (240, 200, 80, 255), (200, 120, 220, 255)]
# fase 2: campo e brejo
CAMPO = [(118, 126, 64, 255), (132, 138, 70, 255), (146, 148, 78, 255), (104, 112, 58, 255)]
CAMPO_SECO = (164, 150, 84, 255)
CINZA = [(64, 58, 56, 255), (78, 70, 66, 255), (92, 84, 78, 255), (50, 46, 46, 255)]
BRASA = [(255, 120, 40, 255), (255, 190, 70, 255), (200, 60, 30, 255)]
AGUA = [(38, 70, 78, 255), (46, 84, 90, 255), (58, 100, 104, 255), (30, 56, 64, 255)]
AGUA_BRILHO = (110, 160, 150, 255)
LAMA = (78, 66, 46, 255)
MATA = [(34, 70, 46, 255), (46, 92, 54, 255), (64, 116, 64, 255), (24, 50, 36, 255), (90, 140, 76, 255)]
CARVAO = [(30, 26, 26, 255), (48, 42, 40, 255), (70, 62, 58, 255)]
FATUO = [(140, 255, 220, 255), (70, 200, 200, 255), (220, 255, 250, 255), (40, 140, 160, 200)]
FOGO = [(255, 90, 30, 255), (255, 170, 50, 255), (255, 240, 150, 255), (190, 40, 20, 255)]


def novo(w, h):
    return pixel_art.novo_quadro(w, h)


def contorno(img):
    return pixel_art.contorno(img, CONTORNO)


def salvar(img, pasta, nome):
    pasta.mkdir(parents=True, exist_ok=True)
    img.save(pasta / nome)
    print(f"{pasta.name}/{nome}: {img.size[0]}x{img.size[1]}")


# ------------------------------------------------------------------ texturas
def preencher(img, x0, y0, w, h, cores, pesos, rng):
    p = img.load()
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            p[x, y] = rng.choices(cores, pesos)[0]


def manchas(img, x0, y0, w, h, cor, qtd, rng, tam=(1, 2)):
    d = ImageDraw.Draw(img)
    for _ in range(qtd):
        x = x0 + rng.randrange(w)
        y = y0 + rng.randrange(h)
        s = rng.randint(*tam)
        d.rectangle((x, y, min(x + s - 1, x0 + w - 1), min(y + rng.randint(0, s - 1), y0 + h - 1)), fill=cor)


def chao(cores, pesos, extra, semente):
    """Um tile de chão 16x16 'liso', com ruído e detalhes."""
    rng = random.Random(semente)
    img = Image.new("RGBA", (T, T))
    preencher(img, 0, 0, T, T, cores, pesos, rng)
    for cor, qtd, tam in extra:
        manchas(img, 0, 0, T, T, cor, qtd, rng, tam)
    return img


def rachaduras(img, rng, cor=RACHA, n=3):
    """Terra rachada: linhas quebradas que se cruzam."""
    p = img.load()
    for _ in range(n):
        x, y = rng.randrange(T), rng.randrange(T)
        dx, dy = rng.choice([(1, 0), (0, 1), (1, 1), (1, -1)])
        for _ in range(rng.randint(5, 10)):
            p[x % T, y % T] = cor
            if rng.random() < 0.35:
                dx, dy = rng.choice([(1, 0), (0, 1), (1, 1), (1, -1), (-1, 1)])
            x, y = x + dx, y + dy


# ------------------------------------------------------- tiles com máscara
def _jitter(semente, lado, n=T):
    """Ondulação da borda ao longo de um lado (0 nas pontas, para encaixar)."""
    rng = random.Random(semente * 31 + lado)
    v = [0] * n
    for i in range(2, n - 2):
        v[i] = rng.choice([0, 0, 1, 1, 1, 2]) if i not in (2, n - 3) else rng.choice([0, 1])
    return v


def tiles_mascara(pintar, borda, margem, semente, cor_borda2=None):
    """16 tiles (um por máscara N/E/S/W) de um material com borda orgânica.

    pintar(img) preenche um tile cheio do material; o que fica fora da
    máscara vira transparente. 'borda' pinta o contorno interno.
    Devolve uma lista indexada pela máscara.
    """
    res = []
    jit = {lado: _jitter(semente, lado) for lado in (N, E, S, W)}
    for mask in range(16):
        base = Image.new("RGBA", (T, T))
        pintar(base, mask)
        p = base.load()
        dentro = [[True] * T for _ in range(T)]
        for y in range(T):
            for x in range(T):
                ok = True
                if not mask & N and y < margem + jit[N][x]:
                    ok = False
                if not mask & S and (T - 1 - y) < margem + jit[S][x]:
                    ok = False
                if not mask & W and x < margem + jit[W][y]:
                    ok = False
                if not mask & E and (T - 1 - x) < margem + jit[E][y]:
                    ok = False
                # cantos arredondados quando dois lados vizinhos estão abertos
                for (a, b, cx, cy) in ((N, W, 0, 0), (N, E, T - 1, 0), (S, W, 0, T - 1), (S, E, T - 1, T - 1)):
                    if not mask & a and not mask & b:
                        if abs(x - cx) + abs(y - cy) < margem * 2 + 2:
                            ok = False
                dentro[y][x] = ok
        for y in range(T):
            for x in range(T):
                if not dentro[y][x]:
                    p[x, y] = (0, 0, 0, 0)
        # borda: pixels de dentro vizinhos de fora (dentro do tile)
        for y in range(T):
            for x in range(T):
                if not dentro[y][x]:
                    continue
                viz = [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
                if any(0 <= vx < T and 0 <= vy < T and not dentro[vy][vx] for vx, vy in viz):
                    p[x, y] = borda
                elif cor_borda2 and any(
                        0 <= vx < T and 0 <= vy < T and not dentro[vy][vx]
                        for vx, vy in ((x + 2, y), (x - 2, y), (x, y + 2), (x, y - 2))):
                    p[x, y] = cor_borda2
        res.append(base)
    return res


def folha_mascara(tiles, colunas=8):
    linhas = (len(tiles) + colunas - 1) // colunas
    folha = Image.new("RGBA", (colunas * T, linhas * T))
    for i, t in enumerate(tiles):
        folha.paste(t, ((i % colunas) * T, (i // colunas) * T))
    return folha


# ------------------------------------------------------------------ objetos
def r(d, x0, y0, x1, y1, c):
    d.rectangle((x0, y0, x1, y1), fill=c)


def mandacaru(alto=True, semente=1):
    w, h = 20, 40 if alto else 30
    img, d = novo(w, h)
    c0, c1, c2, c3 = CACTO
    tronco_top = 3
    x = 7
    r(d, x, tronco_top, x + 5, h - 2, c1)
    r(d, x + 1, tronco_top, x + 1, h - 2, c2)
    r(d, x + 4, tronco_top, x + 5, h - 2, c0)
    # braços
    ya = h - 18 if alto else h - 14
    r(d, 2, ya, x, ya + 3, c1)
    r(d, 2, ya - 10, 5, ya + 3, c1)
    r(d, 3, ya - 10, 3, ya + 2, c2)
    yb = h - 24 if alto else h - 18
    r(d, x + 5, yb, 17, yb + 3, c1)
    r(d, 14, yb - 8, 17, yb + 3, c1)
    r(d, 15, yb - 8, 15, yb + 2, c2)
    r(d, 17, yb - 8, 17, yb + 3, c0)
    # topo arredondado
    for (a, b) in ((x, tronco_top), (2, ya - 10), (14, yb - 8)):
        d.point((a, b), fill=(0, 0, 0, 0))
    d.point((x + 5, tronco_top), fill=(0, 0, 0, 0))
    d.point((5, ya - 10), fill=(0, 0, 0, 0))
    d.point((17, yb - 8), fill=(0, 0, 0, 0))
    # espinhos
    rng = random.Random(semente)
    p = img.load()
    for _ in range(26):
        xx, yy = rng.randrange(w), rng.randrange(h)
        if p[xx, yy][3] and p[xx, yy] != c0:
            p[xx, yy] = (232, 228, 190, 255)
    # flor no topo
    d.point((x + 2, tronco_top), fill=FLOR[0])
    d.point((x + 3, tronco_top), fill=FLOR[0])
    img = contorno(img)
    # base de terra
    return img


def xique_xique():
    img, d = novo(18, 14)
    c0, c1, c2, c3 = CACTO
    hastes = [(2, 6, 4), (5, 2, 4), (9, 4, 4), (12, 7, 3)]
    for (x, y, lw) in hastes:
        r(d, x, y, x + lw - 1, 13, c1)
        r(d, x, y, x, 13, c2)
        r(d, x + lw - 1, y + 1, x + lw - 1, 13, c0)
        d.point((x + 1, y), fill=FLOR[2] if x == 5 else c2)
    rng = random.Random(4)
    p = img.load()
    for _ in range(10):
        xx, yy = rng.randrange(18), rng.randrange(14)
        if p[xx, yy][3]:
            p[xx, yy] = (232, 228, 190, 255)
    return contorno(img)


def arvore_seca(semente=3, w=44, h=46, folhas=None, cores=None):
    """Árvore da caatinga sem folhas (ou queimada, com 'cores' de carvão)."""
    img, d = novo(w, h)
    m0, m1, m2, m3 = cores or MADEIRA
    rng = random.Random(semente)
    cx = w // 2
    # tronco
    d.polygon([(cx - 4, h - 1), (cx + 4, h - 1), (cx + 2, h - 16), (cx - 2, h - 16)], fill=m1)
    d.line([(cx - 3, h - 2), (cx - 1, h - 15)], fill=m2)
    d.line([(cx + 3, h - 2), (cx + 2, h - 15)], fill=m0)

    def galho(x, y, ang, comp, larg):
        import math
        if comp < 3:
            return
        x2 = x + math.cos(ang) * comp
        y2 = y - math.sin(ang) * comp
        d.line([(x, y), (x2, y2)], fill=m1, width=larg)
        if larg > 1:
            d.line([(x, y), (x2, y2)], fill=m0, width=1)
        if folhas and comp < 8:
            for _ in range(2):
                fx, fy = int(x2) + rng.randint(-2, 2), int(y2) + rng.randint(-2, 2)
                if 0 <= fx < w and 0 <= fy < h:
                    d.point((fx, fy), fill=rng.choice(folhas))
        for _ in range(2):
            galho(x2, y2, ang + rng.uniform(-0.7, 0.7), comp * rng.uniform(0.55, 0.75), max(1, larg - 1))

    import math
    galho(cx, h - 15, math.pi / 2 + 0.5, 12, 3)
    galho(cx, h - 15, math.pi / 2 - 0.55, 12, 3)
    galho(cx, h - 17, math.pi / 2, 10, 2)
    img = contorno(img)
    return img


def pedra(w, h, semente=5):
    img, d = novo(w, h)
    p0, p1, p2, p3 = PEDRA
    d.ellipse((0, 2, w - 1, h - 1), fill=p0)
    d.ellipse((1, 1, w - 3, h - 4), fill=p1)
    d.ellipse((3, 2, w // 2, h // 2), fill=p2)
    rng = random.Random(semente)
    for _ in range(w // 3):
        x, y = rng.randrange(2, w - 2), rng.randrange(3, h - 2)
        if img.getpixel((x, y))[3]:
            d.point((x, y), fill=p3 if rng.random() < 0.5 else p2)
    d.line([(w // 2, 3), (w // 2 + 2, h // 2)], fill=p3)
    return contorno(img)


def cruz(com_chapeu=False):
    w, h = 16, 28
    img, d = novo(w, h)
    m0, m1, m2, m3 = MADEIRA
    # pedras na base
    for (x, y) in ((3, 24), (6, 25), (10, 24), (12, 25)):
        r(d, x, y, x + 2, y + 1, PEDRA[1])
        d.point((x, y), fill=PEDRA[2])
    r(d, 7, 3, 9, 25, m1)
    r(d, 7, 3, 7, 25, m2)
    r(d, 3, 8, 13, 10, m1)
    r(d, 3, 8, 13, 8, m2)
    d.point((8, 9), fill=m3)  # prego
    # fita / terço
    d.line([(9, 11), (11, 15)], fill=FLOR[1])
    # vela acesa no pé da cruz
    r(d, 12, 20, 13, 23, VELA[0])
    d.point((12, 19), fill=VELA[2])
    d.point((12, 18), fill=VELA[1])
    # flor
    d.point((4, 22), fill=FLOR[0])
    d.point((5, 23), fill=CACTO[1])
    if com_chapeu:
        # chapéu de couro de vaqueiro pendurado (meia-lua)
        c0, c1, c2 = COURO
        d.ellipse((2, 4, 14, 9), fill=c1)
        r(d, 5, 1, 11, 6, c1)
        r(d, 5, 1, 11, 1, c2)
        d.line([(2, 7), (14, 7)], fill=c0)
        d.point((8, 3), fill=(240, 200, 80, 255))  # estrela de metal
        d.point((8, 2), fill=(240, 200, 80, 255))
    return contorno(img)


def cova():
    img, d = novo(22, 12)
    d.ellipse((1, 2, 20, 11), fill=TERRA_ESC)
    d.ellipse((3, 3, 18, 8), fill=TERRA[2])
    for x in range(1, 21, 3):
        r(d, x, 9 + (x % 2), x + 1, 10 + (x % 2), PEDRA[1])
    d.point((9, 4), fill=FLOR[0])
    d.point((12, 5), fill=FLOR[1])
    d.point((10, 5), fill=CACTO[1])
    return contorno(img)


def ossada():
    img, d = novo(26, 14)
    o0, o1, o2 = OSSO
    # costelas
    for i, x in enumerate(range(12, 25, 3)):
        d.arc((x - 2, 4, x + 2, 12), 180, 360, fill=o0)
    d.line([(11, 8), (25, 8)], fill=o2)
    # crânio com chifres
    r(d, 3, 5, 9, 11, o1)
    r(d, 4, 11, 8, 12, o0)
    d.point((4, 7), fill=CONTORNO)
    d.point((8, 7), fill=CONTORNO)
    d.line([(3, 5), (0, 2)], fill=o0)
    d.line([(9, 5), (12, 1)], fill=o0)
    d.point((0, 1), fill=o1)
    d.point((12, 0), fill=o1)
    return contorno(img)


def cocho():
    img, d = novo(30, 14)
    m0, m1, m2, m3 = MADEIRA
    r(d, 1, 3, 28, 11, m1)
    r(d, 1, 3, 28, 4, m2)
    r(d, 3, 5, 26, 8, m0)  # vazio por dentro
    d.line([(1, 11), (28, 11)], fill=m3)
    r(d, 3, 12, 4, 13, m0)
    r(d, 25, 12, 26, 13, m0)
    d.line([(10, 3), (10, 11)], fill=m0)
    d.line([(20, 3), (20, 11)], fill=m0)
    return contorno(img)


def casa_taipa():
    """Casa de taipa (pau-a-pique) em ruína, telhado meio caído."""
    w, h = 64, 54
    img, d = novo(w, h)
    t0, t1, t2, t3 = TAIPA
    m0, m1, m2, m3 = MADEIRA
    rng = random.Random(11)
    # parede da frente
    r(d, 4, 22, 59, 52, t1)
    preencher_parcial(img, 4, 22, 56, 31, [t1, t2, t0], [6, 2, 2], rng)
    # trama de varas exposta onde o barro caiu
    for (x0, y0, x1, y1) in ((36, 28, 52, 42), (8, 40, 18, 50)):
        r(d, x0, y0, x1, y1, m3)
        for x in range(x0, x1 + 1, 3):
            d.line([(x, y0), (x, y1)], fill=m1)
        for y in range(y0 + 1, y1 + 1, 4):
            d.line([(x0, y), (x1, y)], fill=m2)
    # porta escura e janela
    r(d, 22, 32, 31, 52, (26, 18, 16, 255))
    r(d, 21, 31, 32, 31, m1)
    r(d, 21, 31, 21, 52, m1)
    r(d, 32, 31, 32, 52, m1)
    # telhado (telhas) com um buraco
    tl0, tl1, tl2 = TELHA
    d.polygon([(0, 24), (8, 4), (56, 4), (63, 24)], fill=tl1)
    for y in range(6, 24, 3):
        d.line([(1, y), (62, y)], fill=tl0)
    for x in range(4, 62, 4):
        d.line([(x, 5), (x - 2, 23)], fill=tl2)
    # buraco no telhado mostrando caibros
    d.polygon([(30, 6), (48, 6), (52, 20), (34, 22)], fill=(30, 20, 18, 255))
    for x in range(32, 52, 5):
        d.line([(x, 6), (x + 3, 21)], fill=m1)
    d.line([(31, 12), (50, 12)], fill=m0)
    # telhas caídas na frente
    for (x, y) in ((40, 50), (45, 51), (50, 49), (56, 51)):
        r(d, x, y, x + 2, y + 1, tl0)
    d.line([(0, 24), (63, 24)], fill=m0)
    # rachaduras na parede
    for _ in range(4):
        x, y = rng.randrange(6, 58), rng.randrange(24, 50)
        for _ in range(6):
            if img.getpixel((x, y))[3]:
                d.point((x, y), fill=t3)
            x += rng.choice((-1, 0, 1))
            y += 1
    return contorno(img)


def preencher_parcial(img, x0, y0, w, h, cores, pesos, rng):
    p = img.load()
    for y in range(y0, y0 + h):
        for x in range(x0, x0 + w):
            if p[x, y][3]:
                p[x, y] = rng.choices(cores, pesos)[0]


def porteira():
    w, h = 36, 22
    img, d = novo(w, h)
    m0, m1, m2, m3 = MADEIRA
    # mourões
    r(d, 0, 0, 3, 21, m1)
    r(d, 0, 0, 0, 21, m2)
    r(d, 32, 0, 35, 21, m1)
    r(d, 32, 0, 32, 21, m2)
    # porteira aberta (tábuas na diagonal, caída para o lado)
    for y in (5, 10, 15):
        r(d, 4, y, 20, y + 1, m1)
        d.line([(4, y), (20, y)], fill=m2)
    d.line([(4, 16), (20, 5)], fill=m1, width=2)
    r(d, 19, 4, 20, 17, m0)
    return contorno(img)


def lamparina():
    img, d = novo(8, 10)
    r(d, 2, 4, 5, 9, (90, 90, 100, 255))
    r(d, 2, 4, 2, 9, (150, 150, 160, 255))
    d.point((3, 3), fill=FOGO[1])
    d.point((3, 2), fill=FOGO[2])
    d.point((4, 3), fill=FOGO[0])
    return contorno(img)


# ---------------------------------------------------------- objetos fase 2
def arvore_queimada(semente=7):
    img = arvore_seca(semente, 40, 48, cores=CARVAO + [CARVAO[0]])
    p = img.load()
    rng = random.Random(semente)
    # brasas nas rachaduras do tronco
    for _ in range(14):
        x, y = rng.randrange(14, 26), rng.randrange(30, 47)
        if p[x, y][3] and p[x, y] != CONTORNO:
            p[x, y] = rng.choice(BRASA)
    return img


def arvore_mata(semente=9, w=40, h=48):
    """Árvore viva da mata (copa cheia), para as bordas."""
    img, d = novo(w, h)
    m0, m1, m2, m3 = MADEIRA
    f0, f1, f2, f3, f4 = MATA
    cx = w // 2
    r(d, cx - 3, h - 16, cx + 2, h - 1, m1)
    r(d, cx - 3, h - 16, cx - 2, h - 1, m2)
    rng = random.Random(semente)
    for (dx, dy, rr) in ((0, 14, 13), (-9, 20, 9), (9, 20, 9), (-5, 9, 8), (6, 10, 8)):
        d.ellipse((cx + dx - rr, dy - rr + 4, cx + dx + rr, dy + rr + 4), fill=f1)
    p = img.load()
    for y in range(h - 16):
        for x in range(w):
            if p[x, y][3] and p[x, y] == f1:
                rr = rng.random()
                if y < 14 and rr < 0.35:
                    p[x, y] = f2
                elif rr < 0.12:
                    p[x, y] = f4
                elif y > 22 and rr < 0.45:
                    p[x, y] = f0
    return contorno(img)


def tronco_caido():
    img, d = novo(36, 13)
    c0, c1, c2 = CARVAO
    r(d, 2, 3, 31, 10, c1)
    r(d, 2, 3, 31, 4, c2)
    d.ellipse((29, 2, 35, 11), fill=c2)
    d.ellipse((31, 4, 34, 9), fill=MADEIRA[1])
    d.point((32, 6), fill=MADEIRA[0])
    rng = random.Random(2)
    for _ in range(10):
        d.point((rng.randrange(3, 30), rng.randrange(5, 10)), fill=rng.choice(BRASA))
    d.line([(10, 3), (7, 0)], fill=c1)
    return contorno(img)


def toco_queimado():
    img, d = novo(14, 12)
    c0, c1, c2 = CARVAO
    d.polygon([(1, 11), (12, 11), (11, 3), (8, 1), (6, 4), (3, 2), (2, 6)], fill=c1)
    d.line([(3, 3), (3, 10)], fill=c2)
    d.point((7, 7), fill=BRASA[0])
    d.point((9, 9), fill=BRASA[1])
    return contorno(img)


def cupinzeiro():
    img, d = novo(18, 24)
    t0, t1, t2, t3 = TAIPA
    d.polygon([(1, 23), (16, 23), (14, 10), (11, 2), (8, 0), (5, 4), (3, 12)], fill=t1)
    d.polygon([(4, 23), (7, 6), (8, 2), (6, 14)], fill=t2)
    d.line([(12, 6), (14, 22)], fill=t3)
    for (x, y) in ((8, 10), (10, 15), (6, 18), (12, 12)):
        d.point((x, y), fill=t3)
    return contorno(img)


def taboa(semente=1):
    img, d = novo(14, 20)
    rng = random.Random(semente)
    for x in (2, 5, 8, 11):
        top = rng.randint(1, 6)
        d.line([(x, 19), (x + rng.choice((-1, 0, 1)), top)], fill=MATA[2])
        if rng.random() < 0.7:
            r(d, x, top + 1, x + 1, top + 4, MADEIRA[1])
    d.line([(0, 19), (3, 12)], fill=MATA[1])
    d.line([(13, 19), (10, 13)], fill=MATA[1])
    return contorno(img)


def restos_queimadores():
    """Lata de querosene tombada e tocha apagada: quem botou fogo no campo."""
    img, d = novo(22, 12)
    r(d, 1, 3, 9, 10, (150, 40, 34, 255))
    r(d, 1, 3, 9, 4, (196, 70, 50, 255))
    r(d, 9, 5, 10, 7, (120, 120, 130, 255))
    d.point((4, 6), fill=(230, 210, 120, 255))
    d.line([(12, 11), (20, 2)], fill=MADEIRA[1], width=2)
    r(d, 18, 0, 21, 3, CARVAO[1])
    d.point((19, 1), fill=BRASA[0])
    return contorno(img)


def fogo_tira(quadros=4):
    """Fogueirinha de capim queimando (tira horizontal 12x16 por quadro)."""
    lista = []
    for q in range(quadros):
        img, d = novo(12, 16)
        rng = random.Random(40 + q)
        h1 = 8 + (q % 2) * 2
        d.polygon([(1, 15), (10, 15), (9, 15 - h1 + 2), (6, 15 - h1 - rng.randint(0, 2)), (3, 15 - h1 + 3)], fill=FOGO[0])
        d.polygon([(3, 15), (8, 15), (7, 10 - (q % 2)), (5, 7 + (q % 3)), (4, 11)], fill=FOGO[1])
        d.polygon([(4, 15), (7, 15), (6, 12), (5, 11 + (q % 2))], fill=FOGO[2])
        d.line([(1, 15), (10, 15)], fill=CARVAO[1])
        lista.append(contorno(img))
    return lista


def fatuo_tira(quadros=4):
    """Fogo-fátuo: chama azul-esverdeada flutuante (8x10 por quadro)."""
    lista = []
    for q in range(quadros):
        img, d = novo(10, 12)
        off = (0, 1, 0, -1)[q]
        d.ellipse((2, 4, 7, 10), fill=FATUO[1])
        d.polygon([(3, 6), (6, 6), (5 + off, 1), (4, 3)], fill=FATUO[1])
        d.ellipse((3, 6, 6, 9), fill=FATUO[0])
        d.point((4, 7), fill=FATUO[2])
        lista.append(img)  # sem contorno: é luz
    return lista


def vela_tira(quadros=3):
    lista = []
    for q in range(quadros):
        img, d = novo(4, 6)
        r(d, 1, 3, 2, 5, VELA[0])
        d.point((1, 2), fill=VELA[2])
        d.point((1 + (q == 1), 1), fill=VELA[1])
        lista.append(img)
    return lista


def tira(quadros):
    w, h = quadros[0].size
    folha = Image.new("RGBA", (w * len(quadros), h))
    for i, q in enumerate(quadros):
        folha.paste(q, (i * w, 0))
    return folha


# ------------------------------------------------------------- decorações
def deco_tile(desenho, semente):
    img, d = novo(T, T)
    desenho(d, random.Random(semente))
    return img


def tufo(cores, alto=5):
    def f(d, rng):
        x0 = rng.randint(3, 8)
        for i in range(5):
            x = x0 + i
            h = rng.randint(2, alto)
            d.line([(x, 13), (x + rng.choice((-1, 0, 1)), 13 - h)], fill=rng.choice(cores))
    return f


def pedrinhas(cores):
    def f(d, rng):
        for _ in range(3):
            x, y = rng.randint(2, 12), rng.randint(3, 12)
            r(d, x, y, x + 1, y + rng.randint(0, 1), cores[0])
            d.point((x, y), fill=cores[1])
    return f


def galhos(cor):
    def f(d, rng):
        x, y = rng.randint(2, 6), rng.randint(6, 10)
        d.line([(x, y), (x + 8, y + 2)], fill=cor)
        d.line([(x + 4, y + 1), (x + 6, y - 2)], fill=cor)
    return f


def cascos(cor):
    """Rastro de cascos: o cavalo do Encourado passou por aqui."""
    def f(d, rng):
        for (x, y) in ((4, 3), (9, 6), (4, 9), (9, 12)):
            d.arc((x, y, x + 3, y + 3), 200, 340, fill=cor)
    return f


def florzinhas(cores):
    def f(d, rng):
        for _ in range(3):
            x, y = rng.randint(2, 13), rng.randint(2, 13)
            d.point((x, y), fill=rng.choice(cores))
            d.point((x, y + 1), fill=CACTO[1])
    return f


def brasas(d, rng):
    for _ in range(4):
        x, y = rng.randint(1, 14), rng.randint(1, 14)
        d.point((x, y), fill=rng.choice(BRASA))


def cinzas(d, rng):
    for _ in range(6):
        x, y = rng.randint(1, 14), rng.randint(1, 14)
        d.point((x, y), fill=rng.choice((CINZA[2], (130, 124, 118, 255))))


# ==================================================================== FASE 1
def gerar_fase1():
    # --- terreno: linha 0 = chão (8 variações), linha 1 = mais variações
    chaos = []
    for i in range(4):
        chaos.append(chao(TERRA, [16, 3, 1, 2], [(TERRA[3], 2, (2, 3)), (TERRA_ESC, 2, (1, 2)), (TERRA[2], 2, (1, 1))], 100 + i))
    for i in range(2):
        t = chao(TERRA, [6, 14, 1, 2], [(TERRA_ESC, 2, (1, 1))], 110 + i)
        rachaduras(t, random.Random(120 + i), n=4)
        chaos.append(t)
    for i in range(2):
        t = chao(TERRA, [16, 3, 1, 2], [(PEDRA[1], 4, (1, 1)), (PEDRA[0], 3, (1, 1))], 130 + i)
        chaos.append(t)
    salvar(folha_mascara(chaos), SAIDA1, "chao.png")

    # --- estrada de terra (16 tiles com borda) + caatinga densa (16 tiles)
    def pintar_estrada(img, mask):
        rng = random.Random(200 + mask)
        preencher(img, 0, 0, T, T, ESTRADA, [14, 2, 2], rng)
        p = img.load()
        # sulcos das rodas de carro de boi no sentido da estrada
        vertical = bool(mask & (N | S)) and not (mask & (E | W) and not mask & (N | S))
        if mask in (N | S, N, S) or (vertical and not mask & (E | W)):
            for y in range(T):
                p[5, y] = SULCO
                p[10, y] = SULCO
        elif mask in (E | W, E, W):
            for x in range(T):
                p[x, 5] = SULCO
                p[x, 10] = SULCO
        manchas(img, 0, 0, T, T, ESTRADA_BORDA, 3, rng)

    estrada = tiles_mascara(pintar_estrada, ESTRADA_BORDA, 2, 7)
    salvar(folha_mascara(estrada), SAIDA1, "estrada.png")

    def pintar_mato(img, mask):
        rng = random.Random(300 + mask)
        preencher(img, 0, 0, T, T, ESPINHO, [8, 4, 1, 3], rng)
        manchas(img, 0, 0, T, T, SECO[0], 4, rng)
        manchas(img, 0, 0, T, T, (36, 40, 32, 255), 5, rng)

    mato = tiles_mascara(pintar_mato, ESPINHO[3], 3, 13, cor_borda2=ESPINHO[2])
    salvar(folha_mascara(mato), SAIDA1, "caatinga_densa.png")

    # --- decorações (8 tiles, sem colisão)
    decos = [
        deco_tile(tufo(SECO, 5), 1), deco_tile(tufo(SECO, 3), 2),
        deco_tile(pedrinhas([PEDRA[0], PEDRA[2]]), 3), deco_tile(galhos(MADEIRA[1]), 4),
        deco_tile(cascos(RACHA), 5), deco_tile(florzinhas(FLOR), 6),
        deco_tile(tufo([CACTO[1], CACTO[0], SECO[1]], 4), 7), deco_tile(pedrinhas([TERRA_ESC, TERRA[2]]), 8),
    ]
    salvar(folha_mascara([contorno(t) if i in (3,) else t for i, t in enumerate(decos)]), SAIDA1, "decoracao.png")

    # --- cerca de varas (tiles com colisão): h, v, cantos, mourão
    cercas = []
    m0, m1, m2, m3 = MADEIRA
    def cerca(h=True, v=False, mourao=False):
        img, d = novo(T, T)
        if h:
            for y in (5, 10):
                r(d, 0, y, 15, y + 1, m1)
                d.line([(0, y), (15, y)], fill=m2)
        if v:
            r(d, 7, 0, 8, 15, m1)
            d.line([(7, 0), (7, 15)], fill=m2)
        if mourao or (h and v):
            r(d, 6, 2, 9, 14, m1)
            r(d, 6, 2, 6, 14, m2)
            r(d, 9, 2, 9, 14, m0)
        return contorno(img)
    cercas = [cerca(True), cerca(False, True), cerca(True, True), cerca(False, False, True)]
    salvar(folha_mascara(cercas, 4), SAIDA1, "cerca.png")

    # --- objetos (cada um num PNG; viram cenas em Scenes/Levels/Props)
    obj = SAIDA1 / "objetos"
    salvar(mandacaru(True, 1), obj, "mandacaru.png")
    salvar(mandacaru(False, 2), obj, "mandacaru_baixo.png")
    salvar(xique_xique(), obj, "xique_xique.png")
    salvar(arvore_seca(3), obj, "arvore_seca.png")
    salvar(pedra(30, 22, 5), obj, "pedra_grande.png")
    salvar(pedra(16, 11, 6), obj, "pedra_pequena.png")
    salvar(cruz(False), obj, "cruz.png")
    salvar(cruz(True), obj, "cruz_chapeu.png")
    salvar(cova(), obj, "cova.png")
    salvar(ossada(), obj, "ossada.png")
    salvar(cocho(), obj, "cocho.png")
    salvar(casa_taipa(), obj, "casa_taipa.png")
    salvar(porteira(), obj, "porteira.png")
    salvar(tira(vela_tira()), obj, "vela.png")


# ==================================================================== FASE 2
def gerar_fase2():
    chaos = []
    for i in range(4):
        chaos.append(chao(CAMPO, [3, 16, 2, 2], [(CAMPO[0], 3, (2, 3)), (CAMPO_SECO, 2, (1, 1)), (CAMPO[3], 2, (1, 2))], 500 + i))
    for i in range(2):
        chaos.append(chao(CAMPO, [2, 14, 4, 1], [(CAMPO_SECO, 5, (1, 2))], 510 + i))
    for i in range(2):
        t = chao(CAMPO, [3, 16, 2, 2], [(FLOR[1], 2, (1, 1)), (FLOR[2], 1, (1, 1))], 520 + i)
        chaos.append(t)
    salvar(folha_mascara(chaos), SAIDA2, "chao.png")

    def pintar_cinza(img, mask):
        rng = random.Random(600 + mask)
        preencher(img, 0, 0, T, T, CINZA, [12, 3, 1, 3], rng)
        for _ in range(3):
            img.putpixel((rng.randrange(T), rng.randrange(T)), rng.choice(BRASA))
        manchas(img, 0, 0, T, T, CARVAO[0], 3, rng)

    salvar(folha_mascara(tiles_mascara(pintar_cinza, CARVAO[1], 2, 21, cor_borda2=CINZA[3])), SAIDA2, "queimado.png")

    def pintar_agua(img, mask):
        rng = random.Random(700 + mask)
        preencher(img, 0, 0, T, T, AGUA, [3, 14, 1, 2], rng)
        d = ImageDraw.Draw(img)
        for _ in range(2):
            x, y = rng.randrange(2, 12), rng.randrange(2, 14)
            d.line([(x, y), (x + 3, y)], fill=AGUA_BRILHO)

    salvar(folha_mascara(tiles_mascara(pintar_agua, LAMA, 3, 33, cor_borda2=AGUA[3])), SAIDA2, "brejo.png")

    def pintar_mata(img, mask):
        rng = random.Random(800 + mask)
        preencher(img, 0, 0, T, T, MATA, [4, 10, 2, 3, 1], rng)
        manchas(img, 0, 0, T, T, MATA[3], 5, rng, (1, 2))
        manchas(img, 0, 0, T, T, MATA[4], 3, rng, (1, 1))

    salvar(folha_mascara(tiles_mascara(pintar_mata, MATA[3], 3, 17, cor_borda2=MATA[0])), SAIDA2, "mata.png")

    decos = [
        deco_tile(tufo([CAMPO[2], CAMPO_SECO, CAMPO[0]], 6), 11), deco_tile(tufo([CAMPO_SECO, CAMPO[1]], 3), 12),
        deco_tile(tufo([CARVAO[1], CARVAO[2]], 4), 13), deco_tile(brasas, 14),
        deco_tile(cinzas, 15), deco_tile(florzinhas([FLOR[1], FLOR[2], (240, 240, 240, 255)]), 16),
        deco_tile(pedrinhas([PEDRA[0], PEDRA[2]]), 17), deco_tile(tufo([MATA[1], MATA[2], MATA[4]], 7), 18),
    ]
    salvar(folha_mascara(decos), SAIDA2, "decoracao.png")

    obj = SAIDA2 / "objetos"
    salvar(arvore_queimada(7), obj, "arvore_queimada.png")
    salvar(arvore_queimada(19), obj, "arvore_queimada2.png")
    salvar(arvore_mata(9), obj, "arvore_mata.png")
    salvar(arvore_mata(23, 34, 42), obj, "arvore_mata_pequena.png")
    salvar(tronco_caido(), obj, "tronco_caido.png")
    salvar(toco_queimado(), obj, "toco_queimado.png")
    salvar(cupinzeiro(), obj, "cupinzeiro.png")
    salvar(ossada(), obj, "carcaca.png")
    salvar(taboa(1), obj, "taboa.png")
    salvar(taboa(5), obj, "taboa2.png")
    salvar(restos_queimadores(), obj, "restos_queimadores.png")
    salvar(tira(fogo_tira()), obj, "fogo.png")
    salvar(tira(fatuo_tira()), obj, "fogo_fatuo.png")


if __name__ == "__main__":
    gerar_fase1()
    gerar_fase2()
