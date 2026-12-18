"""Utilitários compartilhados pelos geradores de sprites dos bosses.

- contorno(): contorno de 1px no estilo do jogador
- salvar_tira(): junta quadros numa tira horizontal (um PNG por animação)
- gerar_spriteframes(): escreve o SpriteFrames (.tres) do Godot com as tiras
"""
from pathlib import Path
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent
OUT = (0, 0, 0, 255)


def novo_quadro(largura, altura):
    img = Image.new("RGBA", (largura, altura), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def contorno(img, cor=OUT, ignorar=()):
    """Pinta de 'cor' todo pixel transparente vizinho (4 direções) de um pixel
    opaco. Pixels com cores em 'ignorar' (ex.: fumaça) não ganham contorno."""
    largura, altura = img.size
    src = img.load()
    res = img.copy()
    dst = res.load()
    for y in range(altura):
        for x in range(largura):
            if src[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < largura and 0 <= ny < altura and src[nx, ny][3] > 0 and src[nx, ny] not in ignorar:
                    dst[x, y] = cor
                    break
    return res


def salvar_tira(pasta, nome_arquivo, quadros):
    """Salva os quadros lado a lado em pasta/nome_arquivo e devolve o caminho."""
    largura, altura = quadros[0].size
    folha = Image.new("RGBA", (largura * len(quadros), altura), (0, 0, 0, 0))
    for i, q in enumerate(quadros):
        folha.paste(q, (i * largura, 0))
    pasta = Path(pasta)
    pasta.mkdir(parents=True, exist_ok=True)
    caminho = pasta / nome_arquivo
    folha.save(caminho)
    print(f"{nome_arquivo}: {len(quadros)} quadros")
    return caminho


def caminho_res(caminho):
    """Converte um caminho do disco em caminho res:// do Godot."""
    return "res://" + Path(caminho).resolve().relative_to(RAIZ).as_posix()


def gerar_spriteframes(destino, animacoes):
    """Escreve um SpriteFrames .tres.

    animacoes: lista de dicts com
        nome, png (caminho no disco), quadros, largura, altura, fps, loop
    """
    ext, subs, entradas = [], [], []
    for i, a in enumerate(animacoes, 1):
        rid = f"{i}_{a['nome']}"
        ext.append(f'[ext_resource type="Texture2D" path="{caminho_res(a["png"])}" id="{rid}"]')
        quadros = []
        for q in range(a["quadros"]):
            sid = f"AtlasTexture_{a['nome']}_{q}"
            subs.append(
                f'[sub_resource type="AtlasTexture" id="{sid}"]\n'
                f'atlas = ExtResource("{rid}")\n'
                f'region = Rect2({q * a["largura"]}, 0, {a["largura"]}, {a["altura"]})\n'
            )
            quadros.append('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % sid)
        entradas.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}' % (
            ", ".join(quadros), "true" if a["loop"] else "false", a["nome"], float(a["fps"])))
    texto = ('[gd_resource type="SpriteFrames" format=3]\n\n' + "\n".join(ext) + "\n\n"
             + "\n".join(subs) + "\n[resource]\nanimations = [" + ", ".join(entradas) + "]\n")
    destino = Path(destino)
    destino.parent.mkdir(parents=True, exist_ok=True)
    destino.write_text(texto, encoding="utf-8")
    print(f"{destino.name}: {len(animacoes)} animações")
