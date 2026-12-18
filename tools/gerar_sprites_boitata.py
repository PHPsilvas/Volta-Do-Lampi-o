"""Gera os spritesheets do boss "O Boitatá" (boi coberto de serpentes de fogo).

Duas camadas com o mesmo tamanho de quadro (64x48), alinhadas:
  - corpo: o boi (com o coração em brasa nos quadros de "atordoado")
  - serpentes: as serpentes de fogo, que recuam quando ele é aparado
Personagem virado para a direita; o jogo espelha para a esquerda.

Uso (a partir da raiz do projeto):
    python3 tools/gerar_sprites_boitata.py
"""
import math

import pixel_art
from pixel_art import RAIZ, OUT, novo_quadro

L, A = 64, 48  # largura e altura do quadro
SAIDA = RAIZ / "Assets" / "Bosses" / "Boitata"
FRAMES_CORPO = RAIZ / "Scenes" / "Bosses" / "Boitata" / "boitata_frames.tres"
FRAMES_SERPENTES = RAIZ / "Scenes" / "Bosses" / "Boitata" / "serpentes_frames.tres"

# ---------------------------------------------------------------- paleta
B0, B1, B2, B3 = (30, 20, 20, 255), (58, 34, 28, 255), (92, 52, 38, 255), (128, 76, 52, 255)  # couro do boi
R0, R1, R2 = (176, 40, 12, 255), (255, 118, 30, 255), (255, 222, 96, 255)  # brasa / fogo
H0, H1 = (150, 132, 108, 255), (232, 220, 196, 255)  # chifre
CASCO = (22, 16, 14, 255)
CORACAO0, CORACAO1, CORACAO2 = (150, 10, 10, 255), (235, 50, 30, 255), (255, 210, 110, 255)
FUMACA0, FUMACA1 = (110, 104, 100, 210), (160, 154, 150, 180)
POEIRA0, POEIRA1 = (170, 140, 100, 200), (205, 180, 140, 170)
VENTO = (210, 170, 130, 150)
CONTORNO_FOGO = (96, 14, 6, 255)
SEMI = (FUMACA0, FUMACA1, POEIRA0, POEIRA1, VENTO)


def px(d, x, y, c):
    d.point((round(x), round(y)), fill=c)


def rect(d, x0, y0, x1, y1, c):
    d.rectangle((x0, y0, x1, y1), fill=c)


# ---------------------------------------------------------------- corpo
def perna(d, x, dx, levanta, cor):
    """Perna de x..x+2. dx desloca o casco (passada), levanta ergue o casco."""
    topo = 33
    base = 44 - levanta
    d.line([(x + 1, topo), (x + 1 + dx, base - 1)], fill=cor, width=3)
    rect(d, x + dx, base - 1, x + 2 + dx, base, CASCO)


def cauda(d, bob, balanco):
    pts = [(14, 22 + bob), (11, 25 + bob), (10 + balanco, 30 + bob), (9 + balanco, 33 + bob)]
    d.line(pts, fill=B1, width=2)
    # tufo de fogo na ponta
    x, y = 9 + balanco, 34 + bob
    d.ellipse((x - 2, y - 1, x + 1, y + 2), fill=R1)
    px(d, x - 1, y, R2)


def cabeca(d, bob, hy, olho, boca_aberta=False):
    y = bob + hy
    # pescoço ligando o tronco à cabeça
    d.polygon([(42, 20 + bob), (48, 19 + y), (50, 27 + y), (44, 33 + bob)], fill=B1)
    # crânio e focinho
    d.ellipse((45, 17 + y, 56, 28 + y), fill=B1)
    d.rounded_rectangle((52, 22 + y, 59, 29 + y), radius=2, fill=B2)
    px(d, 58, 24 + y, B0)  # narina
    d.line([(53, 28 + y), (58, 28 + y)], fill=B0)  # boca
    if boca_aberta:
        rect(d, 54, 28 + y, 58, 29 + y, R0)
    # orelha caída
    d.polygon([(46, 19 + y), (42, 22 + y), (46, 22 + y)], fill=B2)
    # chifres: o de trás mais escuro
    d.line([(47, 18 + y), (47, 14 + y), (49, 11 + y), (52, 10 + y)], fill=H0, width=2)
    d.line([(50, 18 + y), (51, 14 + y), (54, 11 + y), (57, 10 + y)], fill=H1, width=2)
    px(d, 57, 9 + y, H0)
    # olho em brasa
    rect(d, 51, 20 + y, 52, 21 + y, R1 if olho == "normal" else (R2 if olho == "forte" else B3))
    if olho == "forte":
        px(d, 53, 20 + y, R2)
    # brilho no topo da cabeça
    d.line([(48, 17 + y), (53, 17 + y)], fill=B2)


def tronco(d, bob, rachaduras):
    y = bob
    d.ellipse((12, 19 + y, 27, 35 + y), fill=B1)  # garupa
    d.ellipse((15, 20 + y, 48, 37 + y), fill=B1)  # barriga
    d.ellipse((29, 12 + y, 42, 25 + y), fill=B1)  # cupim (corcova do boi nordestino)
    # luz no dorso e sombra na barriga
    d.arc((29, 12 + y, 42, 25 + y), 200, 320, fill=B3)
    d.line([(17, 21 + y), (30, 20 + y)], fill=B2)
    d.arc((15, 20 + y, 48, 37 + y), 30, 150, fill=B0)
    # rachaduras em brasa no couro
    cor = R1 if rachaduras == "forte" else R0
    for linha in (((20, 25), (23, 28), (22, 31)), ((33, 28), (36, 26), (39, 27)), ((27, 31), (30, 33))):
        d.line([(x, yy + y) for x, yy in linha], fill=cor)


def coracao(d, bob, pulso):
    """Ponto fraco: coração em brasa no peito (só quando atordoado)."""
    x, y = 38, 29 + bob
    if pulso:
        d.ellipse((x - 4, y - 4, x + 4, y + 4), fill=CORACAO0)
    d.polygon([(x - 3, y - 1), (x - 1, y - 3), (x, y - 2), (x + 1, y - 3), (x + 3, y - 1), (x, y + 3)], fill=CORACAO1)
    px(d, x - 1, y - 1, CORACAO2)
    if pulso:
        px(d, x, y, CORACAO2)


def fumaca(d, bob, hy, passo):
    x, y = 60 + passo, 24 + bob + hy - passo
    d.ellipse((x, y - 1, x + 2, y + 1), fill=FUMACA1)
    if passo > 0:
        d.ellipse((x + 2, y - 3, x + 4, y - 1), fill=FUMACA0)


def poeira(d, quanto):
    for i in range(quanto):
        x = 36 + i * 6
        d.ellipse((x, 41 - i % 2, x + 3 + i % 2, 44), fill=POEIRA1 if i % 2 else POEIRA0)


def linhas_vento(d, bob):
    for y, comp in ((22, 6), (28, 9), (34, 5)):
        d.line([(2, y + bob), (2 + comp, y + bob)], fill=VENTO)


def corpo(bob=0, hy=0, pernas=((0, 0), (0, 0), (0, 0), (0, 0)), balanco=0, olho="normal",
          rachaduras="normal", com_coracao=False, pulso=False, fumo=-1, po=0, vento=False,
          boca_aberta=False, empina=0):
    """pernas: (dx, levanta) de traseira-longe, traseira-perto, dianteira-longe, dianteira-perto.
    empina: ergue a parte da frente (rugido)."""
    img, d = novo_quadro(L, A)
    p = pernas
    # pernas do lado de longe (mais escuras), atrás do corpo
    perna(d, 17, p[0][0], p[0][1], B0)
    perna(d, 39, p[2][0], p[2][1] + empina, B0)
    cauda(d, bob, balanco)
    tronco(d, bob, rachaduras)
    cabeca(d, bob - empina, hy, olho, boca_aberta)
    # pernas do lado de perto
    perna(d, 22, p[1][0], p[1][1], B1)
    perna(d, 43, p[3][0], p[3][1] + empina, B1)
    if com_coracao:
        coracao(d, bob, pulso)
    img = pixel_art.contorno(img, OUT, ignorar=SEMI)
    from PIL import ImageDraw
    d = ImageDraw.Draw(img)
    if fumo >= 0:
        fumaca(d, bob - empina, hy, fumo)
    if po:
        poeira(d, po)
    if vento:
        linhas_vento(d, bob)
    return img


# ---------------------------------------------------------------- serpentes
# Base de cada serpente no dorso e o ângulo em que ela sai (graus, 0 = para cima)
SERPENTES = [((16, 22), -35, 9), ((23, 20), -15, 10), ((31, 16), 5, 11), ((38, 14), 20, 10), ((44, 21), 40, 8)]


def serpentes(fase, tamanho=1.0, brasas=False):
    img, d = novo_quadro(L, A)
    if brasas:
        # recolhidas: só brasinhas piscando onde as serpentes ficam
        for i, ((x, y), _, _) in enumerate(SERPENTES):
            if (i + fase) % 2 == 0:
                px(d, x, y, R2)
                px(d, x + 1, y, R1)
            else:
                px(d, x, y, R1)
        return img
    for i, ((bx, by), ang, comp) in enumerate(SERPENTES):
        n = max(2, round(comp * tamanho))
        rad = math.radians(ang)
        frente = (math.sin(rad), -math.cos(rad))
        lado = (math.cos(rad), math.sin(rad))
        pts = []
        for k in range(n + 1):
            onda = 1.6 * math.sin(k * 0.9 + fase * 1.05 + i * 1.3) * min(1.0, k / 3)
            pts.append((bx + frente[0] * k + lado[0] * onda, by + frente[1] * k + lado[1] * onda))
        d.line(pts, fill=R1, width=2)
        d.line(pts[1:], fill=R2)
        # cabeça da serpente com olho
        hx, hy = pts[-1]
        d.ellipse((hx - 1.5, hy - 1.5, hx + 1.5, hy + 1.5), fill=R0)
        px(d, hx + (1 if frente[0] >= 0 else -1), hy - 1, R2)
    return pixel_art.contorno(img, CONTORNO_FOGO)


# ---------------------------------------------------------------- animações
def main():
    tiras = {}

    def tira(arquivo, nome, quadros, fps, loop):
        caminho = pixel_art.salvar_tira(SAIDA, f"{arquivo}_{nome}.png", quadros)
        tiras.setdefault(arquivo, []).append(
            {"nome": nome, "png": caminho, "quadros": len(quadros), "largura": L, "altura": A,
             "fps": fps, "loop": loop})

    # ---- corpo
    tira("boitata", "parado", [
        corpo(bob=0, balanco=0),
        corpo(bob=0, balanco=1, fumo=0),
        corpo(bob=1, balanco=1, fumo=1),
        corpo(bob=1, balanco=0),
    ], 6, True)

    passos = [((-2, 0), (2, 0), (2, 0), (-2, 0)), ((-1, 1), (1, 0), (1, 0), (-1, 1)), ((0, 2), (0, 0), (0, 0), (0, 2)),
              ((2, 0), (-2, 0), (-2, 0), (2, 0)), ((1, 0), (-1, 1), (-1, 1), (1, 0)), ((0, 0), (0, 2), (0, 2), (0, 0))]
    tira("boitata", "correr", [corpo(bob=b, pernas=p, balanco=b) for p, b in zip(passos, [0, 1, 1, 0, 1, 1])], 12, True)

    # raspa o casco no chão, cabeça baixa, bufando
    raspa = [((0, 0), (0, 0), (0, 0), (0, 0)), ((0, 0), (0, 0), (0, 0), (2, 2)),
             ((0, 0), (0, 0), (0, 0), (-3, 1)), ((0, 0), (0, 0), (0, 0), (0, 0))]
    tira("boitata", "preparar", [
        corpo(hy=6, pernas=raspa[0], olho="forte", rachaduras="forte"),
        corpo(hy=6, pernas=raspa[1], olho="forte", rachaduras="forte", fumo=0),
        corpo(hy=7, pernas=raspa[2], olho="forte", rachaduras="forte", fumo=1, po=1),
        corpo(hy=7, pernas=raspa[3], olho="forte", rachaduras="forte", fumo=2),
    ], 10, True)

    galope = [((-3, 0), (-2, 1), (3, 1), (4, 0)), ((0, 2), (1, 0), (0, 0), (-1, 2)),
              ((3, 1), (2, 0), (-3, 0), (-2, 1)), ((0, 0), (-1, 2), (0, 2), (1, 0))]
    tira("boitata", "investida", [
        corpo(bob=i % 2, hy=6, pernas=g, olho="forte", rachaduras="forte", vento=True)
        for i, g in enumerate(galope)
    ], 14, True)

    freio = ((3, 0), (3, 0), (4, 0), (4, 0))
    tira("boitata", "derrapar", [
        corpo(hy=2, pernas=freio, po=3, rachaduras="forte"),
        corpo(hy=2, pernas=freio, po=2, rachaduras="forte"),
    ], 8, True)

    # aparado: cabeça caída, pernas abertas e o coração exposto pulsando
    tonto = ((-2, 0), (-1, 0), (2, 0), (3, 0))
    tira("boitata", "atordoado", [
        corpo(bob=1, hy=7, pernas=tonto, olho="apagado", com_coracao=True, pulso=False),
        corpo(bob=1, hy=7, pernas=tonto, olho="apagado", com_coracao=True, pulso=True),
        corpo(bob=2, hy=8, pernas=tonto, olho="apagado", com_coracao=True, pulso=False),
        corpo(bob=2, hy=8, pernas=tonto, olho="apagado", com_coracao=True, pulso=True),
    ], 6, True)

    tira("boitata", "enfurecer", [
        corpo(hy=-2, empina=2, olho="forte", rachaduras="forte"),
        corpo(hy=-4, empina=4, olho="forte", rachaduras="forte", boca_aberta=True, fumo=1),
        corpo(hy=-4, empina=4, olho="forte", rachaduras="forte", boca_aberta=True, fumo=2),
        corpo(hy=0, empina=0, olho="forte", rachaduras="forte", po=2),
    ], 8, False)

    # ---- serpentes
    tira("serpentes", "agitadas", [serpentes(f) for f in range(6)], 10, True)
    tira("serpentes", "recuar", [serpentes(0, 0.7), serpentes(1, 0.4), serpentes(2, 0.2)], 12, False)
    tira("serpentes", "recolhidas", [serpentes(0, brasas=True), serpentes(1, brasas=True)], 4, True)
    tira("serpentes", "voltar", [serpentes(0, 0.3), serpentes(1, 0.6), serpentes(2, 0.9)], 12, False)

    pixel_art.gerar_spriteframes(FRAMES_CORPO, tiras["boitata"])
    pixel_art.gerar_spriteframes(FRAMES_SERPENTES, tiras["serpentes"])


if __name__ == "__main__":
    main()
