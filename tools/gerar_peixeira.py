"""Gera o sprite da peixeira do Encourado (empunhada por ele e pega pelo Lampião).

Uso (a partir da raiz do projeto):
    python3 tools/gerar_peixeira.py

Saída: Assets/Itens/peixeira.png (17x4, lâmina apontando para a direita).
"""
import pixel_art
from pixel_art import RAIZ

# Mesmo modelo da peixeira do jogador (Assets/Player/SlashEffect).
CONTORNO = (0, 0, 0, 255)
LAMINA = (255, 255, 255, 255)
CABO = (0, 82, 128, 255)


def peixeira():
    """17x4: lâmina branca de 2 px com cabo azul-escuro e contorno preto
    (mesmo tamanho da peixeira na mão do Encourado)."""
    img, d = pixel_art.novo_quadro(17, 4)
    d.rectangle((1, 1, 4, 2), fill=CABO)
    d.rectangle((5, 1, 14, 2), fill=LAMINA)
    d.point((15, 1), fill=LAMINA)  # ponta
    return pixel_art.contorno(img, CONTORNO)


if __name__ == "__main__":
    pasta = RAIZ / "Assets" / "Itens"
    pasta.mkdir(parents=True, exist_ok=True)
    peixeira().save(pasta / "peixeira.png")
    print("Itens/peixeira.png")
