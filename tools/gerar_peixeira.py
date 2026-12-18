"""Gera o sprite da peixeira do Encourado (empunhada por ele e pega pelo Lampião).

Uso (a partir da raiz do projeto):
    python3 tools/gerar_peixeira.py

Saída: Assets/Itens/peixeira.png (22x7, lâmina apontando para a direita).
"""
from PIL import ImageDraw

import pixel_art
from pixel_art import RAIZ

CONTORNO = (34, 22, 20, 255)
LAMINA = [(150, 158, 170, 255), (206, 214, 222, 255), (246, 250, 255, 255)]
LATAO = (214, 168, 74, 255)
CABO = [(86, 52, 30, 255), (128, 82, 46, 255)]
SANGUE = (150, 30, 30, 255)


def peixeira():
    img, d = pixel_art.novo_quadro(22, 7)
    # cabo de madeira com anéis
    d.rectangle((1, 2, 6, 4), fill=CABO[1])
    d.line([(1, 4), (6, 4)], fill=CABO[0])
    d.point((3, 2), fill=LATAO)
    d.point((5, 2), fill=LATAO)
    # guarda de latão
    d.rectangle((7, 1, 7, 5), fill=LATAO)
    # lâmina longa e afilada (peixeira nordestina)
    d.polygon([(8, 2), (19, 2), (21, 3), (19, 4), (8, 4)], fill=LAMINA[1])
    d.line([(8, 2), (19, 2)], fill=LAMINA[2])
    d.line([(8, 4), (19, 4)], fill=LAMINA[0])
    d.point((20, 3), fill=LAMINA[2])
    # uma marca escura: a peixeira veio "do lado de lá"
    d.point((12, 3), fill=SANGUE)
    d.point((13, 3), fill=SANGUE)
    return pixel_art.contorno(img, CONTORNO)


if __name__ == "__main__":
    pasta = RAIZ / "Assets" / "Itens"
    pasta.mkdir(parents=True, exist_ok=True)
    peixeira().save(pasta / "peixeira.png")
    print("Itens/peixeira.png")
