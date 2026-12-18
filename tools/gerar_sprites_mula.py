"""Gera os sprites da Mula sem Cabeça (chefe da Fase 3).

A mula é vista de lado, virada para a direita (o jogo espelha). No lugar da
cabeça, o pescoço termina num toco de onde sai fogo; na frente dele fica o
freio de ferro, com as rédeas penduradas: o ponto fraco da lenda. Quando ela
tropeça, o freio fica em brasa.

Quadros de 72x56 px (o jogo escala por 4).

Uso (a partir da raiz do projeto):
    python3 tools/gerar_sprites_mula.py

Saída: Assets/Bosses/Mula/mula_<animacao>.png e
       Scenes/Bosses/Mula/mula_frames.tres
"""
import math
import random

from PIL import Image, ImageDraw

import pixel_art
from pixel_art import RAIZ

W, H = 72, 56
OX, OY = 4, 8  # folga para o fogo não ser cortado
CHAO = 46 + OY  # y dos cascos

PASTA = RAIZ / "Assets" / "Bosses" / "Mula"
FRAMES = RAIZ / "Scenes" / "Bosses" / "Mula" / "mula_frames.tres"

# pelagem escura, quase preta, com brilho avermelhado do fogo
P0 = (34, 24, 24, 255)
P1 = (52, 36, 33, 255)
P2 = (74, 50, 42, 255)
P3 = (98, 66, 52, 255)
CRINA = (24, 18, 18, 255)
CASCO = (20, 16, 16, 255)
FAISCA = (255, 200, 90, 255)
CARNE = (120, 30, 24, 255)  # toco do pescoço
FERRO = [(58, 60, 66, 255), (96, 98, 106, 255), (150, 152, 160, 255)]
BRASA = [(255, 110, 40, 255), (255, 190, 80, 255), (255, 245, 190, 255)]
FOGO = [(190, 40, 20, 255), (255, 90, 30, 255), (255, 170, 50, 255), (255, 240, 150, 255)]
OUT = (16, 10, 10, 255)


def novo():
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def perna(d, quadril, a1, a2, cor, larg=3, l1=8, l2=8):
    """Perna em dois segmentos. a1/a2: ângulos (graus) a partir da vertical,
    positivo = para a frente (direita)."""
    x0, y0 = quadril
    r1, r2 = math.radians(a1), math.radians(a1 + a2)
    joelho = (x0 + math.sin(r1) * l1, y0 + math.cos(r1) * l1)
    pe = (joelho[0] + math.sin(r2) * l2, joelho[1] + math.cos(r2) * l2)
    d.line([quadril, joelho], fill=cor, width=larg)
    d.line([joelho, pe], fill=cor, width=larg - 1)
    d.rectangle((round(pe[0]) - 1, round(pe[1]) - 1, round(pe[0]) + 1, round(pe[1])), fill=CASCO)
    return pe


def chama(d, base, direcao, tam, fase, rng):
    """Labareda saindo de 'base' na direção (dx, dy)."""
    bx, by = base
    dx, dy = direcao
    n = math.hypot(dx, dy) or 1.0
    dx, dy = dx / n, dy / n
    px_, py_ = -dy, dx  # perpendicular
    for camada, (cor, esc) in enumerate(zip(FOGO, (1.0, 0.8, 0.55, 0.3))):
        comp = tam * esc
        larg = 4.5 * esc + 1
        oscila = math.sin(fase * 2.1 + camada) * 1.6
        ponta = (bx + dx * comp + px_ * oscila, by + dy * comp + py_ * oscila)
        meio_e = (bx + dx * comp * 0.45 + px_ * larg, by + dy * comp * 0.45 + py_ * larg)
        meio_d = (bx + dx * comp * 0.45 - px_ * larg, by + dy * comp * 0.45 - py_ * larg)
        d.polygon([(bx + px_ * larg * 0.6, by + py_ * larg * 0.6), meio_e, ponta, meio_d,
                   (bx - px_ * larg * 0.6, by - py_ * larg * 0.6)], fill=cor)
    for _ in range(3):
        t = rng.uniform(0.5, 1.3)
        x = bx + dx * tam * t + px_ * rng.uniform(-4, 4)
        y = by + dy * tam * t + py_ * rng.uniform(-4, 4)
        d.point((x, y), fill=rng.choice(FOGO[2:]))


def quadro(pernas=((0, 0), (0, 0), (0, 0), (0, 0)), corpo_dy=0, corpo_rot=0, rabo=0,
           fogo=(0.6, -1.0), fogo_tam=10, freio_brasa=False, caida=0, sopro=False, fase=0, semente=0):
    """pernas: (traseira_fundo, traseira_frente, dianteira_fundo, dianteira_frente),
    cada uma (a1, a2). caida: 0..1 (deitada no chão). corpo_rot: graus (empina)."""
    rng = random.Random(semente)
    img, d = novo()
    dy = corpo_dy + caida * 9
    # pontos do corpo (antes da rotação)
    cx, cy = 31, 25 + dy
    rot = math.radians(-corpo_rot)

    def rodar(x, y):
        x -= cx
        y -= cy
        return (cx + x * math.cos(rot) - y * math.sin(rot) + OX, cy + x * math.sin(rot) + y * math.cos(rot) + OY)

    quadril_t = rodar(20, 30 + dy - 25 + 25)
    quadril_d = rodar(42, 30 + dy - 25 + 25)
    # pernas do fundo (mais escuras), atrás do corpo
    l2 = max(3, 8 - caida * 5)
    perna(d, (quadril_t[0] + 2, quadril_t[1]), *pernas[0], P0, l2=l2)
    perna(d, (quadril_d[0] + 2, quadril_d[1]), *pernas[2], P0, l2=l2)
    # rabo
    base_rabo = rodar(15, 22 + dy)
    ponta = (base_rabo[0] - 4 + rabo, base_rabo[1] + 12 - abs(rabo))
    d.line([base_rabo, (base_rabo[0] - 3, base_rabo[1] + 5), ponta], fill=CRINA, width=2)
    # corpo
    pts = [rodar(x, y + dy) for x, y in [(16, 20), (22, 17), (34, 17), (42, 18), (46, 22), (45, 30),
                                         (38, 32), (24, 32), (17, 30), (15, 25)]]
    d.polygon(pts, fill=P1)
    d.polygon([rodar(x, y + dy) for x, y in [(20, 19), (34, 18), (40, 20), (30, 21), (20, 22)]], fill=P2)
    d.line([rodar(22, 31 + dy), rodar(40, 31 + dy)], fill=P0)
    # costelas aparentes (mula assombrada, magra)
    for x in (28, 31, 34):
        d.line([rodar(x, 24 + dy), rodar(x + 1, 29 + dy)], fill=P0)
    # pescoço subindo para a frente, terminando num toco
    pescoco = [rodar(x, y + dy) for x, y in [(40, 18), (46, 20), (52, 12), (53, 8), (48, 7), (45, 11)]]
    d.polygon(pescoco, fill=P1)
    d.line([rodar(45, 12 + dy), rodar(48, 8 + dy)], fill=P2)
    # crina eriçada ao longo do pescoço
    for i, (x, y) in enumerate([(41, 17), (43, 14), (45, 11), (47, 8)]):
        a = rodar(x, y + dy)
        d.line([a, (a[0] - 2, a[1] - 3 - (i % 2))], fill=CRINA)
    # toco em carne viva
    toco = rodar(50, 7 + dy)
    d.ellipse((toco[0] - 3, toco[1] - 2, toco[0] + 3, toco[1] + 1), fill=CARNE)
    # pernas da frente (mais claras)
    perna(d, quadril_t, *pernas[1], P2, l2=l2)
    perna(d, quadril_d, *pernas[3], P2, l2=l2)
    # freio de ferro: argola na frente do toco + rédeas penduradas
    f = rodar(55, 10 + dy)
    cor_freio = BRASA if freio_brasa else FERRO
    d.ellipse((f[0] - 2, f[1] - 2, f[0] + 2, f[1] + 2), outline=cor_freio[1], width=1)
    d.line([(f[0] - 3, f[1]), (f[0] + 3, f[1])], fill=cor_freio[2], width=1)
    redea_fim = rodar(44, 21 + dy)
    meio = ((f[0] + redea_fim[0]) / 2, max(f[1], redea_fim[1]) + 5)
    d.line([f, meio, redea_fim], fill=cor_freio[0], width=1)
    # corrente solta balançando
    d.line([f, (f[0] + 1 + rabo * 0.2, f[1] + 7)], fill=cor_freio[0])
    img = pixel_art.contorno(img, OUT)
    d = ImageDraw.Draw(img)
    # fogo saindo do pescoço (sem contorno: é luz)
    if fogo_tam > 0:
        chama(d, (toco[0], toco[1] - 1), fogo, fogo_tam, fase, rng)
    if sopro:
        chama(d, (toco[0] + 1, toco[1]), (1.0, -0.15), 16, fase + 1, rng)
    if freio_brasa:
        d.ellipse((f[0] - 1, f[1] - 1, f[0] + 1, f[1] + 1), fill=BRASA[2])
    return img


def tira(quadros):
    return quadros


def main():
    PASTA.mkdir(parents=True, exist_ok=True)
    anims = []

    def salvar(nome, quadros, fps, loop):
        folha = Image.new("RGBA", (W * len(quadros), H))
        for i, q in enumerate(quadros):
            folha.paste(q, (i * W, 0))
        png = PASTA / f"mula_{nome}.png"
        folha.save(png)
        anims.append(dict(nome=nome, png=png, quadros=len(quadros), largura=W, altura=H, fps=fps, loop=loop))

    parado_p = ((-4, 4), (4, -2), (-2, 2), (3, -1))
    salvar("parado", [quadro(pernas=parado_p, rabo=r, fase=i, semente=i, corpo_dy=b)
                      for i, (r, b) in enumerate([(0, 0), (1, 0), (2, 1), (1, 1)])], 6, True)

    # trote: pares diagonais alternando
    trote = []
    for i in range(6):
        t = i / 6 * math.tau
        s = math.sin(t)
        trote.append(quadro(pernas=((-14 * s, 18 * max(0, s)), (14 * s, 18 * max(0, -s)),
                                    (14 * s, 22 * max(0, -s)), (-14 * s, 22 * max(0, s))),
                            corpo_dy=round(abs(s)), rabo=round(2 * s), fase=i, semente=10 + i))
    salvar("trotar", trote, 10, True)

    # galope: pernas esticadas e recolhidas, fogo voando para trás
    galope_p = [
        ((-30, 10), (-20, 30), (30, -10), (40, -20)),
        ((-10, 40), (5, 50), (10, 40), (20, 30)),
        ((20, -10), (25, 0), (-25, 20), (-10, 10)),
        ((0, 35), (-5, 45), (0, 45), (10, 40)),
    ]
    salvar("galopar", [quadro(pernas=p, corpo_dy=(0, -1, 0, 1)[i], rabo=-3, fogo=(-1.0, -0.55),
                              fogo_tam=13, fase=i, semente=20 + i) for i, p in enumerate(galope_p)], 14, True)

    # preparar: cava o chão com a pata da frente (aviso do galope)
    prep = [((-4, 4), (4, -2), (-2, 2), (20, 60)), ((-4, 4), (4, -2), (-2, 2), (-10, 10))]
    salvar("preparar", [quadro(pernas=p, rabo=3, fogo=(0.3, -1.0), fogo_tam=14, fase=i, semente=30 + i)
                        for i, p in enumerate(prep)], 8, True)

    # coice: abaixa a frente e joga as patas de trás para cima
    coice = [
        quadro(pernas=((-4, 4), (4, -2), (-2, 2), (3, -1)), semente=40),
        quadro(pernas=((-40, -30), (-35, -40), (10, 0), (15, -5)), corpo_rot=-8, semente=41, fase=1),
        quadro(pernas=((-70, -40), (-65, -50), (15, 0), (20, -5)), corpo_rot=-14, semente=42, fase=2),
        quadro(pernas=((-20, 10), (-10, 5), (5, 0), (8, 0)), corpo_rot=-4, semente=43, fase=3),
    ]
    salvar("coice", coice, 12, False)

    # sopro: empina e solta um jato de fogo pelo pescoço
    salvar("soprar", [quadro(pernas=((-30, 10), (-20, 30), (30, -10), (40, -20)), corpo_dy=(0, -1, 0)[i],
                             fogo=(1.0, -0.4), fogo_tam=18, sopro=True, fase=i * 2, semente=50 + i)
                      for i in range(3)], 12, True)

    # tropeçar: cai de joelhos e o freio fica em brasa (aparo)
    trop = [
        quadro(pernas=((-10, 20), (0, 20), (30, 40), (40, 40)), corpo_rot=8, semente=60, fase=0),
        quadro(pernas=((-10, 50), (0, 60), (60, 60), (70, 50)), caida=0.5, corpo_rot=4, freio_brasa=True,
               fogo_tam=6, semente=61, fase=1),
        quadro(pernas=((-60, 90), (-50, 100), (70, 80), (80, 80)), caida=1.0, freio_brasa=True, fogo_tam=4,
               semente=62, fase=2),
    ]
    salvar("tropecar", trop, 10, False)
    salvar("caida", [quadro(pernas=((-60, 90), (-50, 100), (70, 80), (80, 80)), caida=1.0, freio_brasa=True,
                            fogo_tam=3 + i, rabo=i, semente=70 + i, fase=i) for i in range(2)], 4, True)
    salvar("levantar", [
        quadro(pernas=((-10, 50), (0, 60), (60, 60), (70, 50)), caida=0.5, corpo_rot=4, fogo_tam=8, semente=80),
        quadro(pernas=((-10, 20), (0, 20), (30, 40), (40, 40)), corpo_rot=8, fogo_tam=12, semente=81, fase=1),
        quadro(pernas=parado_p, fogo_tam=14, semente=82, fase=2),
    ], 8, False)

    pixel_art.gerar_spriteframes(FRAMES, anims)
    for a in anims:
        print(f"Mula/mula_{a['nome']}.png: {a['quadros']} quadros")


if __name__ == "__main__":
    main()
