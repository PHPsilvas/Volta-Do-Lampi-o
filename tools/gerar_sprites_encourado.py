"""Gera os spritesheets do boss "O Encourado" (vampiro cangaceiro).

Pixel art no mesmo estilo do jogador: contorno preto de 1px, quadros
de 48x48 (o jogador usa 32x32), personagem virado para a direita.
O jogo espelha o sprite para olhar para a esquerda.

Uso (a partir da raiz do projeto):
    python3 tools/gerar_sprites_encourado.py

Saída em Assets/Bosses/Encourado/: uma tira horizontal por animação.
"""
from PIL import Image, ImageDraw

import pixel_art
from pixel_art import RAIZ, OUT

F = 48  # tamanho do quadro
SAIDA = RAIZ / "Assets" / "Bosses" / "Encourado"
FRAMES = RAIZ / "Scenes" / "Bosses" / "Encourado" / "encourado_frames.tres"

# ---------------------------------------------------------------- paleta
L0, L1, L2, L3 = (74, 42, 24, 255), (122, 74, 38, 255), (168, 108, 56, 255), (210, 156, 88, 255)  # couro
S0, S1, S2 = (118, 128, 128, 255), (176, 184, 178, 255), (218, 224, 214, 255)  # pele pálida
OLHO, BRILHO = (235, 30, 30, 255), (255, 150, 120, 255)
BRANCO = (255, 255, 255, 255)
C0, C1, C2 = (36, 8, 16, 255), (86, 16, 30, 255), (132, 28, 42, 255)  # capa
G0, G1 = (168, 116, 24, 255), (246, 200, 70, 255)  # ouro / cartuchos
M0, M1 = (56, 58, 68, 255), (128, 130, 146, 255)  # metal
W0, W1 = (88, 48, 24, 255), (142, 86, 40, 255)  # madeira
P0, P1 = (50, 36, 30, 255), (86, 62, 46, 255)  # calça
CABELO = (28, 18, 16, 255)
FOGO0, FOGO1, FOGO2 = (255, 110, 30, 255), (255, 210, 60, 255), (255, 255, 210, 255)
FUMACA0, FUMACA1 = (120, 120, 120, 200), (170, 170, 170, 170)


def px(d, x, y, c):
    d.point((x, y), fill=c)


def rect(d, x0, y0, x1, y1, c):
    d.rectangle((x0, y0, x1, y1), fill=c)


def contorno(img):
    """Contorno preto de 1px (a fumaça não ganha contorno)."""
    return pixel_art.contorno(img, OUT, ignorar=(FUMACA0, FUMACA1))


# ---------------------------------------------------------------- partes
def capa(d, bob, aba):
    """Capa de vampiro atrás do corpo. 'aba' faz a ponta balançar."""
    pts = [(19, 22 + bob), (24, 22 + bob), (23, 40), (16 - aba, 42), (12 - aba, 39), (14 - aba, 33)]
    d.polygon(pts, fill=C1)
    d.line([(19, 23 + bob), (14 - aba, 34)], fill=C2)  # dobra iluminada
    d.line([(13 - aba, 39), (17 - aba, 41)], fill=C0)


def perna(d, x, alto, cor_calca, cor_bota):
    """Perna com alpercata/bota. 'alto' levanta o pé (passada)."""
    rect(d, x, 35, x + 2, 41 - alto, cor_calca)
    rect(d, x - 1, 42 - alto, x + 3, 44 - alto, cor_bota)
    px(d, x + 3, 44 - alto, L2 if cor_bota == L1 else L1)


def corpo(d, bob):
    y = bob
    # gibão de couro
    rect(d, 18, 23 + y, 27, 35, L1)
    rect(d, 18, 23 + y, 19, 35, L0)
    rect(d, 26, 24 + y, 27, 34, L2)
    rect(d, 17, 33, 28, 36, L1)  # barra do gibão
    d.line([(17, 36), (28, 36)], fill=L0)
    for xx in range(18, 28, 3):  # pespontos decorativos
        px(d, xx, 34, L3)
    # cartucheira em diagonal
    d.line([(19, 23 + y), (27, 31 + y)], fill=L0, width=2)
    for i in range(0, 8, 2):
        px(d, 19 + i, 23 + y + i, G1)
    # cinturão com fivela
    rect(d, 18, 31, 27, 32, L0)
    for xx in range(19, 27, 2):
        px(d, xx, 31, G0)
    rect(d, 22, 31, 23, 32, G1)


def cabeca(d, bob, olho_brilha=False):
    y = bob
    # rosto
    rect(d, 20, 14 + y, 27, 22 + y, S1)
    rect(d, 20, 20 + y, 23, 22 + y, S0)
    px(d, 28, 18 + y, S1)  # nariz
    px(d, 28, 19 + y, S0)
    # orelha pontuda de vampiro
    px(d, 20, 16 + y, S2)
    px(d, 19, 15 + y, S1)
    px(d, 19, 16 + y, S1)
    # cabelo na nuca e barba rala de cangaceiro
    rect(d, 20, 14 + y, 21, 16 + y, CABELO)
    px(d, 22, 20 + y, CABELO)
    d.line([(22, 21 + y), (24, 22 + y)], fill=CABELO)
    d.line([(25, 22 + y), (27, 22 + y)], fill=S0)
    # olho vermelho e sobrancelha
    d.line([(24, 16 + y), (27, 16 + y)], fill=CABELO)
    px(d, 25, 17 + y, OLHO)
    px(d, 26, 17 + y, BRILHO if olho_brilha else OLHO)
    # boca e presa
    d.line([(25, 20 + y), (27, 20 + y)], fill=C0)
    px(d, 26, 21 + y, BRANCO)
    # luz no rosto
    rect(d, 25, 14 + y, 27, 15 + y, S2)


def chapeu(d, bob):
    """Chapéu de couro meia-lua com estrela, típico do cangaço."""
    y = bob
    rect(d, 19, 7 + y, 27, 13 + y, L0)  # copa
    rect(d, 20, 8 + y, 23, 12 + y, L1)
    # aba em meia-lua: elipse cheia menos uma elipse deslocada para cima
    meia = Image.new("1", (F, F), 0)
    md = ImageDraw.Draw(meia)
    md.ellipse((10, 3 + y, 36, 15 + y), fill=1)
    md.ellipse((12, -1 + y, 34, 11 + y), fill=0)
    d.bitmap((0, 0), meia, fill=L2)
    # sombra na parte de baixo da aba e brilho
    for x in range(14, 33):
        for yy in range(15 + y, 8 + y, -1):
            if meia.getpixel((x, yy)):
                px(d, x, yy, L1)
                break
    d.line([(16, 11 + y), (30, 11 + y)], fill=L3)
    # estrela dourada (símbolo do cangaço) e enfeites
    cx, cy = 23, 12 + y
    for dx, dy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)):
        px(d, cx + dx, cy + dy, G1)
    px(d, 16, 10 + y, G1)
    px(d, 30, 10 + y, G1)
    px(d, 12, 8 + y, G0)
    px(d, 34, 8 + y, G0)


def braco_e_arma(d, pose, bob, recuo=0):
    """Desenha o rifle (mosquetão) e o braço que o segura.
    pose: 'quadril' (andando/parado), 'erguendo', 'mirando'.
    Devolve a posição da boca do cano."""
    y = bob
    if pose == "quadril":
        d.line([(16, 27 + y), (25, 31 + y)], fill=W1, width=2)  # coronha
        d.line([(25, 31 + y), (36, 35 + y)], fill=M0, width=2)  # cano
        d.line([(26, 31 + y), (35, 34 + y)], fill=M1)
        rect(d, 23, 25 + y, 25, 30 + y, L2)  # braço
        rect(d, 24, 30 + y, 26, 32 + y, S1)  # mão
        return (37, 35 + y)
    if pose == "erguendo":
        d.line([(17, 28 + y), (26, 27 + y)], fill=W1, width=2)
        d.line([(26, 27 + y), (38, 25 + y)], fill=M0, width=2)
        d.line([(27, 26 + y), (37, 24 + y)], fill=M1)
        rect(d, 24, 24 + y, 27, 27 + y, L2)
        rect(d, 27, 26 + y, 29, 28 + y, S1)
        return (39, 25 + y)
    # mirando: rifle na altura do ombro
    r = -recuo
    d.line([(19 + r, 24), (28 + r, 24)], fill=W1, width=2)
    d.line([(28 + r, 23), (42 + r, 23)], fill=M0, width=2)
    d.line([(29 + r, 23), (41 + r, 23)], fill=M1)
    px(d, 40 + r, 22, M0)  # mira
    rect(d, 24, 23, 29 + r, 26, L2)
    rect(d, 29 + r, 25, 31 + r, 26, S1)
    return (43 + r, 23)


def rifle_nas_costas(d, bob):
    """Bacamarte pendurado nas costas (fase da peixeira): atrás do corpo."""
    y = bob
    d.line([(13, 17 + y), (20, 33 + y)], fill=M0, width=2)  # cano para cima
    d.line([(14, 17 + y), (20, 31 + y)], fill=M1)
    d.line([(20, 33 + y), (23, 37 + y)], fill=W1, width=2)  # coronha embaixo
    d.line([(15, 22 + y), (24, 30 + y)], fill=L0)  # bandoleira


# Mesmo modelo da peixeira do jogador (Assets/Player/SlashEffect): lâmina
# branca de 2 px com detalhe azul-escuro no cabo; o contorno preto vem depois.
FACA_LAMINA = (255, 255, 255, 255)
FACA_CABO = (0, 82, 128, 255)


def faca(d, cabo, ponta, brilho=False):
    """Peixeira no modelo da do jogador. cabo/ponta: (x, y); ~14 px:
    uma peixeira longa, de dar medo, mas ainda na escala do corpo."""
    (x0, y0), (x1, y1) = cabo, ponta
    dx, dy = x1 - x0, y1 - y0
    n = max(abs(dx), abs(dy))
    # espessura de 2 px: segunda linha deslocada para "baixo" da lâmina
    ox, oy = (0, 1) if abs(dx) >= abs(dy) else (1, 0)
    for i in range(n + 1):
        x = round(x0 + dx * i / n)
        yy = round(y0 + dy * i / n)
        cor = FACA_CABO if i <= 2 else FACA_LAMINA
        px(d, x, yy, cor)
        if i < n:  # a ponta fica com 1 px
            px(d, x + ox, yy + oy, cor)


def braco_e_faca(d, pose, bob):
    """Braço da frente segurando a peixeira.
    pose: 'guarda' (faca baixa, à frente), 'erguida' (preparando o golpe),
    'golpe' (braço esticado), 'sacando' (mão no cinto)."""
    y = bob
    if pose == "sacando":
        rect(d, 23, 25 + y, 25, 31 + y, L2)
        rect(d, 23, 31 + y, 25, 32 + y, S1)
        faca(d, (24, 35 + y), (24, 27 + y))
        return
    if pose == "guarda":
        rect(d, 23, 25 + y, 25, 30 + y, L2)
        rect(d, 25, 29 + y, 27, 31 + y, S1)
        faca(d, (26, 31 + y), (39, 24 + y))
        return
    if pose == "erguida":
        # braço puxado para trás, na altura do ombro, pronto para a estocada
        rect(d, 14, 24 + y, 20, 26 + y, L2)
        rect(d, 12, 23 + y, 14, 26 + y, S1)
        faca(d, (13, 24 + y), (6, 11 + y), brilho=True)
        return
    # golpe: braço esticado para a frente, lâmina na horizontal
    rect(d, 24, 25 + y, 31, 27 + y, L2)
    rect(d, 31, 25 + y, 33, 27 + y, S1)
    faca(d, (32, 26 + y), (46, 26 + y), brilho=True)


def rastro_golpe(d, forte):
    """Corte em crescente branco sólido, como o efeito do golpe do jogador."""
    meia = Image.new("1", (F, F), 0)
    md = ImageDraw.Draw(meia)
    md.ellipse((22, 12, 46, 40), fill=1)
    md.ellipse((20 if forte else 18, 14, 42 if forte else 43, 38), fill=0)
    md.rectangle((0, 0, 33, F), fill=0)  # só a metade da frente
    d.bitmap((0, 0), meia, fill=FACA_LAMINA)


def clarao(d, boca, tam):
    x, y = boca
    if tam >= 2:
        d.polygon([(x, y - 3), (x + 7, y), (x, y + 4), (x + 2, y)], fill=FOGO0)
        d.polygon([(x, y - 2), (x + 5, y), (x, y + 3)], fill=FOGO1)
        rect(d, x, y - 1, x + 2, y + 1, FOGO2)
    else:
        d.polygon([(x, y - 1), (x + 3, y), (x, y + 2)], fill=FOGO1)


def fumaca(d, boca, passo):
    x, y = boca
    d.ellipse((x + passo, y - 3 - passo, x + 3 + passo, y - passo), fill=FUMACA1)
    d.ellipse((x + 2 + passo, y - 6 - passo, x + 4 + passo, y - 4 - passo), fill=FUMACA0)
    px(d, x - 1 + passo, y - 1 - passo, FUMACA0)


# ---------------------------------------------------------------- quadros
def quadro(bob=0, aba=0, pernas=(0, 0, 0, 0), pose="quadril", recuo=0,
           tiro=0, fumo=-1, olho_brilha=False, faca_pose=None, rastro=0):
    """pernas = (desloc_tras, alto_tras, desloc_frente, alto_frente)
    faca_pose: se dado, ele está com a peixeira (bacamarte nas costas)."""
    img = Image.new("RGBA", (F, F), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if faca_pose:
        rifle_nas_costas(d, bob)
    capa(d, bob, aba)
    perna(d, 19 + pernas[0], pernas[1], P0, L0)
    perna(d, 23 + pernas[2], pernas[3], P1, L1)
    corpo(d, bob)
    cabeca(d, bob, olho_brilha)
    chapeu(d, bob)
    boca = (0, 0)
    if faca_pose:
        braco_e_faca(d, faca_pose, bob)
        if rastro:
            rastro_golpe(d, rastro >= 2)
    else:
        boca = braco_e_arma(d, pose, bob, recuo)
    img = contorno(img)
    d = ImageDraw.Draw(img)
    if tiro:
        clarao(d, boca, tiro)
    if fumo >= 0:
        fumaca(d, boca, fumo)
    return img


# nome -> (fps, loop) de cada animação
ANIMACOES = {
    "parado": (5, True),
    "andar": (10, True),
    "mirar": (8, False),
    "atirar": (14, False),
    "baixar": (8, False),
    # Fase 2: bacamarte nas costas e peixeira na mão
    "sacar": (8, False),
    "faca_parado": (5, True),
    "faca_andar": (10, True),
    "faca_preparar": (6, False),
    "faca_golpe": (16, False),
}
_tiras = {}


def tira(nome, quadros):
    _tiras[nome] = (pixel_art.salvar_tira(SAIDA, f"encourado_{nome}.png", quadros), len(quadros))


def main():
    # Parado: respiração lenta e capa balançando
    tira("parado", [
        quadro(bob=0, aba=0),
        quadro(bob=0, aba=1),
        quadro(bob=1, aba=1),
        quadro(bob=1, aba=0),
    ])
    # Andar: ciclo de 6 passos
    passos = [(-3, 0, 3, 0), (-1, 1, 1, 0), (1, 2, -1, 0),
              (3, 0, -3, 0), (1, 0, -1, 1), (-1, 0, 1, 2)]
    bobs = [0, 1, 1, 0, 1, 1]
    abas = [1, 2, 2, 1, 2, 2]
    tira("andar", [quadro(bob=b, aba=a, pernas=p) for p, b, a in zip(passos, bobs, abas)])
    # Mirar: ergue o rifle e o olho brilha (aviso do ataque)
    tira("mirar", [
        quadro(pose="erguendo", aba=1),
        quadro(pose="mirando", aba=1, olho_brilha=True),
    ])
    # Atirar: clarão, recuo, fumaça e volta à mira
    tira("atirar", [
        quadro(pose="mirando", tiro=2, olho_brilha=True, aba=2),
        quadro(pose="mirando", recuo=1, tiro=1, aba=2),
        quadro(pose="mirando", recuo=1, fumo=0, aba=1),
        quadro(pose="mirando", fumo=2, aba=1),
    ])
    # Baixar: devolve o rifle ao quadril depois do ataque
    tira("baixar", [
        quadro(pose="erguendo", aba=1),
        quadro(pose="quadril", aba=0),
    ])
    # Sacar: guarda o bacamarte nas costas e puxa a peixeira do cinto
    tira("sacar", [
        quadro(pose="erguendo", aba=1),
        quadro(faca_pose="sacando", aba=1),
        quadro(faca_pose="guarda", aba=2, olho_brilha=True),
    ])
    tira("faca_parado", [
        quadro(faca_pose="guarda", bob=0, aba=0),
        quadro(faca_pose="guarda", bob=0, aba=1),
        quadro(faca_pose="guarda", bob=1, aba=1),
        quadro(faca_pose="guarda", bob=1, aba=0),
    ])
    tira("faca_andar", [quadro(faca_pose="guarda", bob=b, aba=a, pernas=p)
                        for p, b, a in zip(passos, bobs, abas)])
    # Preparar: ergue a peixeira (o olho brilha: aviso do avanço)
    tira("faca_preparar", [
        quadro(faca_pose="guarda", aba=1, pernas=(-1, 0, 2, 0)),
        quadro(faca_pose="erguida", aba=2, pernas=(-2, 0, 3, 0), olho_brilha=True),
    ])
    # Golpe: estocada para a frente com rastro do corte
    tira("faca_golpe", [
        quadro(faca_pose="golpe", aba=3, pernas=(-3, 0, 4, 0), rastro=2, olho_brilha=True),
        quadro(faca_pose="golpe", aba=3, pernas=(-3, 0, 4, 0), rastro=1),
        quadro(faca_pose="guarda", aba=2, pernas=(-1, 0, 2, 0)),
    ])
    pixel_art.gerar_spriteframes(FRAMES, [
        {"nome": n, "png": _tiras[n][0], "quadros": _tiras[n][1], "largura": F, "altura": F,
         "fps": fps, "loop": loop}
        for n, (fps, loop) in ANIMACOES.items()
    ])


if __name__ == "__main__":
    main()
