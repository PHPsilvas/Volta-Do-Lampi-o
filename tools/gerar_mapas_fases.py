"""Monta as cenas dos mapas das fases 1 e 2 a partir da arte gerada por
gerar_tiles_fases.py.

Gera:
  Assets/Levels/FaseN/tileset_faseN.tres   TileSet com todos os tiles da fase
  Scenes/Levels/Props/FaseN/*.tscn         um objeto por cena (sprite, colisão, luz)
  Scenes/Levels/Mapas/mapa_faseN.tscn      o mapa: camadas de tiles + objetos + clima

Depois de gerado, o mapa pode (e deve) ser editado no Godot: as camadas são
TileMapLayer comuns e os objetos são cenas instanciadas que dá para arrastar.
Rodar este script de novo SOBRESCREVE os mapas.

Uso (a partir da raiz do projeto):
    python3 tools/gerar_mapas_fases.py

Medidas: o mapa tem 27x24 tiles de 16px escalados por 4 (1728x1536), o mesmo
tamanho da arena antiga e dos limites de câmera das fases.
"""
import base64
import math
import random
import struct
from pathlib import Path

from PIL import Image

from pixel_art import RAIZ

T = 16
ESCALA = 4
TW = T * ESCALA  # 64 px no mundo
LARG, ALT = 27, 24
N, E, S, W = 1, 2, 4, 8

CAMADA_COLISAO = 8  # "TileMapObjects" (bloqueia jogador, boss e projéteis)

# ------------------------------------------------------------------ util


def res(caminho):
    return "res://" + Path(caminho).resolve().relative_to(RAIZ).as_posix()


def escrever(caminho, texto):
    caminho = Path(caminho)
    caminho.parent.mkdir(parents=True, exist_ok=True)
    caminho.write_text(texto, encoding="utf-8")
    print(caminho.relative_to(RAIZ))


def mundo(tx, ty):
    """Posição no mundo (base do objeto) a partir de coordenadas em tiles."""
    return (round(tx * TW), round(ty * TW))


def v2(x, y):
    return f"Vector2({x:g}, {y:g})"


def cor(c):
    return "Color(" + ", ".join(f"{v:g}" for v in c) + ")"


# ------------------------------------------------------------------ tileset
class Fonte:
    """Uma imagem do tileset (TileSetAtlasSource)."""

    def __init__(self, sid, png, colide=False):
        self.sid = sid
        self.png = Path(png)
        self.colide = colide
        w, h = Image.open(self.png).size
        self.cols, self.linhas = w // T, h // T


def gerar_tileset(destino, fontes):
    ext, subs, srcs = [], [], []
    for i, f in enumerate(fontes):
        ext.append(f'[ext_resource type="Texture2D" path="{res(f.png)}" id="{i + 1}_tex"]')
        linhas = [f'[sub_resource type="TileSetAtlasSource" id="Atlas_{f.sid}"]',
                  f'texture = ExtResource("{i + 1}_tex")']
        img = Image.open(f.png).convert("RGBA")
        for ay in range(f.linhas):
            for ax in range(f.cols):
                caixa = img.crop((ax * T, ay * T, ax * T + T, ay * T + T))
                if caixa.getbbox() is None:
                    continue  # tile vazio
                linhas.append(f"{ax}:{ay}/0 = 0")
                if f.colide:
                    linhas.append(f"{ax}:{ay}/0/physics_layer_0/polygon_0/points = "
                                  "PackedVector2Array(-8, -8, 8, -8, 8, 8, -8, 8)")
        subs.append("\n".join(linhas) + "\n")
        srcs.append(f'sources/{f.sid} = SubResource("Atlas_{f.sid}")')
    texto = ('[gd_resource type="TileSet" format=3]\n\n' + "\n".join(ext) + "\n\n" + "\n".join(subs)
             + "\n[resource]\n"
             + f"physics_layer_0/collision_layer = {CAMADA_COLISAO}\nphysics_layer_0/collision_mask = 0\n"
             + "\n".join(srcs) + "\n")
    escrever(destino, texto)


class Camada:
    def __init__(self, nome, z=0):
        self.nome = nome
        self.z = z
        self.celulas = {}

    def por(self, x, y, fonte, ax, ay=0):
        self.celulas[(x, y)] = (fonte, ax, ay)

    def dados(self):
        b = bytearray(struct.pack("<H", 0))
        for (x, y), (f, ax, ay) in sorted(self.celulas.items(), key=lambda k: (k[0][1], k[0][0])):
            b += struct.pack("<hhHHHH", x, y, f, ax, ay, 0)
        return base64.b64encode(bytes(b)).decode()


def mascara(conj, x, y, fora_conta=True, tambem=()):
    """Máscara N/E/S/W de vizinhos que pertencem a 'conj' (ou a 'tambem')."""
    m = 0
    for bit, (dx, dy) in ((N, (0, -1)), (E, (1, 0)), (S, (0, 1)), (W, (-1, 0))):
        nx, ny = x + dx, y + dy
        fora = not (0 <= nx < LARG and 0 <= ny < ALT)
        if (fora and fora_conta) or (nx, ny) in conj or (nx, ny) in tambem:
            m |= bit
    return m


def ruido(x, y, s=0.0):
    """Ruído suave (sem aleatoriedade por célula) para manchas orgânicas."""
    return (0.16 * math.sin(x * 0.9 + y * 0.45 + s) + 0.1 * math.sin(y * 1.25 - x * 0.55 + s * 2)
            + 0.06 * math.sin((x + y) * 1.9 + s * 3))


def suavizar(conj, passos=2, limite=(LARG, ALT)):
    """Autômato celular: tira pontas soltas e tapa buracos pequenos."""
    for _ in range(passos):
        novo = set()
        for x in range(limite[0]):
            for y in range(limite[1]):
                viz = sum((x + dx, y + dy) in conj for dx in (-1, 0, 1) for dy in (-1, 0, 1))
                if viz >= 5:
                    novo.add((x, y))
        conj = novo
    return conj


def pintar_mascara(camada, conj, fonte, **kw):
    for (x, y) in conj:
        m = mascara(conj, x, y, **kw)
        camada.por(x, y, fonte, m % 8, m // 8)


# ------------------------------------------------------------------ props
GRAD = """[sub_resource type="Gradient" id="Gradient_luz"]
offsets = PackedFloat32Array(0, 0.35, 1)
colors = PackedColorArray(1, 1, 1, 1, 1, 1, 1, 0.45, 1, 1, 1, 0)

[sub_resource type="GradientTexture2D" id="GradientTexture2D_luz"]
gradient = SubResource("Gradient_luz")
width = 128
height = 128
fill = 1
fill_from = Vector2(0.5, 0.5)
fill_to = Vector2(1, 0.5)
"""


def gerar_prop(destino, nome, png, colisao=None, luz=None, quadros=1, fps=0, fatuo=False, script=None, extra=""):
    """Cena de um objeto do cenário, com a origem no pé do objeto.

    colisao: (largura, altura) em px da arte, retângulo junto ao pé.
    luz: dict(cor, energia, escala, pos=(x, y) em px da arte acima do pé).
    """
    w, h = Image.open(png).size
    w //= quadros
    ext = [f'[ext_resource type="Texture2D" path="{res(png)}" id="1_tex"]']
    subs = []
    if fps:
        ext.append(f'[ext_resource type="Script" path="res://Scripts/Levels/sprite_animado.gd" id="2_anim"]')
    if luz:
        ext.append(f'[ext_resource type="Script" path="res://Scripts/Levels/luz_tremula.gd" id="3_luz"]')
        subs.append(GRAD)
    if fatuo:
        ext.append(f'[ext_resource type="Script" path="res://Scripts/Levels/fogo_fatuo.gd" id="4_fatuo"]')
    if colisao:
        subs.append(f'[sub_resource type="RectangleShape2D" id="Forma_base"]\nsize = {v2(*colisao)}\n')
    if script:
        ext.append(f'[ext_resource type="Script" path="{script}" id="5_scr"]')

    nos = []
    if colisao:
        raiz = (f'[node name="{nome}" type="StaticBody2D"]\ncollision_layer = {CAMADA_COLISAO}\n'
                f'collision_mask = 0\nscale = Vector2(4, 4)')
        if script:
            raiz += '\nscript = ExtResource("5_scr")'
        if extra:
            raiz += "\n" + extra
        nos.append(raiz)
    else:
        raiz = f'[node name="{nome}" type="Node2D"]\nscale = Vector2(4, 4)'
        if fatuo:
            raiz += '\nscript = ExtResource("4_fatuo")'
        nos.append(raiz)
    sprite = (f'[node name="Sprite2D" type="Sprite2D" parent="."]\ntexture = ExtResource("1_tex")\n'
              f'offset = {v2(0 if w % 2 == 0 else 0.5, -h / 2)}')
    if quadros > 1:
        sprite += f"\nhframes = {quadros}"
    if fps:
        sprite += f'\nscript = ExtResource("2_anim")\nfps = {fps:g}'
    nos.append(sprite)
    if colisao:
        nos.append(f'[node name="CollisionShape2D" type="CollisionShape2D" parent="."]\n'
                   f'position = {v2(0, -colisao[1] / 2)}\nshape = SubResource("Forma_base")')
    if luz:
        px, py = luz.get("pos", (0, -h / 2))
        nos.append(f'[node name="Luz" type="PointLight2D" parent="."]\nposition = {v2(px, py)}\n'
                   f'color = {cor(luz["cor"])}\nenergy = {luz["energia"]:g}\n'
                   f'texture = SubResource("GradientTexture2D_luz")\ntexture_scale = {luz["escala"]:g}\n'
                   f'script = ExtResource("3_luz")\nvariacao = {luz.get("variacao", 0.25):g}')
    texto = "[gd_scene format=3]\n\n" + "\n".join(ext) + "\n\n" + "\n".join(subs) + "\n" + "\n\n".join(nos) + "\n"
    escrever(destino, texto)
    return destino


# ------------------------------------------------------------------ mapa
class Mapa:
    def __init__(self, nome, tileset):
        self.nome = nome
        self.tileset = tileset
        self.camadas = []
        self.props = []  # (cena, nome, x, y)
        self.extras = []  # nós extras (texto já formatado, parent relativo à raiz)
        self.ext_extra = []
        self.sub_extra = []

    def camada(self, nome, z):
        c = Camada(nome, z)
        self.camadas.append(c)
        return c

    def prop(self, cena, tx, ty):
        self.props.append((cena, tx, ty))

    def salvar(self, destino):
        ext = [f'[ext_resource type="TileSet" path="{res(self.tileset)}" id="1_tileset"]']
        ids = {}
        for cena, _, _ in self.props:
            if cena not in ids:
                ids[cena] = f"{len(ids) + 2}_{Path(cena).stem}"
                ext.append(f'[ext_resource type="PackedScene" path="{res(cena)}" id="{ids[cena]}"]')
        ext += self.ext_extra
        nos = [f'[node name="{self.nome}" type="Node2D"]\ny_sort_enabled = true']
        for c in self.camadas:
            nos.append(f'[node name="{c.nome}" type="TileMapLayer" parent="."]\nz_index = {c.z}\n'
                       f'scale = Vector2(4, 4)\ntile_map_data = PackedByteArray("{c.dados()}")\n'
                       f'tile_set = ExtResource("1_tileset")')
        nos.append('[node name="Objetos" type="Node2D" parent="."]\ny_sort_enabled = true')
        contagem = {}
        for cena, tx, ty in sorted(self.props, key=lambda p: p[2]):
            base = "".join(p.capitalize() for p in Path(cena).stem.split("_"))
            contagem[base] = contagem.get(base, 0) + 1
            nome = base if contagem[base] == 1 else f"{base}{contagem[base]}"
            nos.append(f'[node name="{nome}" parent="Objetos" instance=ExtResource("{ids[cena]}")]\n'
                       f'position = {v2(*mundo(tx, ty))}')
        nos += self.extras
        texto = ("[gd_scene format=3]\n\n" + "\n".join(ext) + "\n\n" + "\n".join(self.sub_extra) + "\n"
                 + "\n\n".join(nos) + "\n")
        escrever(destino, texto)


def borda_com_bolsas(rng, chance=0.35, livres=()):
    """Anel de borda (1 tile) com 'bolsas' para dentro, para não ficar reto."""
    borda = set()
    for x in range(LARG):
        for y in range(ALT):
            if x in (0, LARG - 1) or y in (0, ALT - 1):
                borda.add((x, y))
    for x in range(LARG):
        for y in range(ALT):
            perto = x in (1, LARG - 2) or y in (1, ALT - 2)
            if perto and (x, y) not in livres and rng.random() < chance:
                borda.add((x, y))
    # cantos sempre mais cheios
    for (cx, cy) in ((1, 1), (LARG - 2, 1), (1, ALT - 2), (LARG - 2, ALT - 2)):
        borda.add((cx, cy))
    return borda


def particulas(nome, pos, extents, cor_ini, cor_fim, qtd, vida, gravidade, vel, tamanho, z=2):
    """CPUParticles2D simples (poeira, brasas) com sub_resource de rampa."""
    gid = f"Gradient_{nome}"
    sub = (f'[sub_resource type="Gradient" id="{gid}"]\noffsets = PackedFloat32Array(0, 1)\n'
           f'colors = PackedColorArray({", ".join(f"{v:g}" for v in cor_ini)}, '
           f'{", ".join(f"{v:g}" for v in cor_fim)})\n')
    no = (f'[node name="{nome}" type="CPUParticles2D" parent="."]\nz_index = {z}\nposition = {v2(*pos)}\n'
          f'amount = {qtd}\nlifetime = {vida:g}\npreprocess = {vida:g}\n'
          f'emission_shape = 3\nemission_rect_extents = {v2(*extents)}\n'
          f'direction = Vector2(0, -1)\nspread = 35.0\ngravity = {v2(*gravidade)}\n'
          f'initial_velocity_min = {vel[0]:g}\ninitial_velocity_max = {vel[1]:g}\n'
          f'scale_amount_min = {tamanho[0]:g}\nscale_amount_max = {tamanho[1]:g}\n'
          f'color_ramp = SubResource("{gid}")')
    return sub, no


# ==================================================================== FASE 1
def fase1():
    pasta_art = RAIZ / "Assets" / "Levels" / "Fase1"
    pasta_props = RAIZ / "Scenes" / "Levels" / "Props" / "Fase1"
    obj = pasta_art / "objetos"
    VELA_LUZ = dict(cor=(1, 0.72, 0.38, 1), energia=0.8, escala=0.7)

    P = {}
    P["mandacaru"] = gerar_prop(pasta_props / "mandacaru.tscn", "Mandacaru", obj / "mandacaru.png", colisao=(6, 4))
    P["mandacaru_baixo"] = gerar_prop(pasta_props / "mandacaru_baixo.tscn", "MandacaruBaixo", obj / "mandacaru_baixo.png", colisao=(6, 4))
    P["xique"] = gerar_prop(pasta_props / "xique_xique.tscn", "XiqueXique", obj / "xique_xique.png")
    P["arvore"] = gerar_prop(pasta_props / "arvore_seca.tscn", "ArvoreSeca", obj / "arvore_seca.png", colisao=(8, 4))
    P["pedra"] = gerar_prop(pasta_props / "pedra_grande.tscn", "PedraGrande", obj / "pedra_grande.png", colisao=(28, 12))
    P["pedrinha"] = gerar_prop(pasta_props / "pedra_pequena.tscn", "PedraPequena", obj / "pedra_pequena.png")
    P["cruz"] = gerar_prop(pasta_props / "cruz.tscn", "Cruz", obj / "cruz.png", colisao=(4, 3),
                           luz=dict(VELA_LUZ, pos=(4.5, -8)))
    P["cruz_chapeu"] = gerar_prop(pasta_props / "cruz_chapeu.tscn", "CruzChapeu", obj / "cruz_chapeu.png", colisao=(4, 3),
                                  luz=dict(VELA_LUZ, pos=(4.5, -8)))
    P["cova"] = gerar_prop(pasta_props / "cova.tscn", "Cova", obj / "cova.png")
    P["ossada"] = gerar_prop(pasta_props / "ossada.tscn", "Ossada", obj / "ossada.png")
    P["cocho"] = gerar_prop(pasta_props / "cocho.tscn", "Cocho", obj / "cocho.png", colisao=(28, 8))
    P["casa"] = gerar_prop(pasta_props / "casa_taipa.tscn", "CasaTaipa", obj / "casa_taipa.png", colisao=(58, 18),
                           luz=dict(cor=(1, 0.6, 0.3, 1), energia=0.9, escala=0.9, pos=(-5, -10)))
    P["porteira"] = gerar_prop(pasta_props / "porteira.tscn", "Porteira", obj / "porteira.png")
    P["vela"] = gerar_prop(pasta_props / "vela.tscn", "Vela", obj / "vela.png", quadros=3, fps=7,
                           luz=dict(VELA_LUZ, escala=0.55, pos=(0, -4)))

    fontes = [Fonte(0, pasta_art / "chao.png"), Fonte(1, pasta_art / "estrada.png"),
              Fonte(2, pasta_art / "caatinga_densa.png", colide=True), Fonte(3, pasta_art / "decoracao.png"),
              Fonte(4, pasta_art / "cerca.png", colide=True)]
    tileset = pasta_art / "tileset_fase1.tres"
    gerar_tileset(tileset, fontes)

    rng = random.Random(1)
    m = Mapa("MapaFase1", tileset)
    chao = m.camada("Chao", -3)
    estrada = m.camada("Estrada", -2)
    deco = m.camada("Decoracao", -1)
    borda = m.camada("CaatingaDensa", -1)
    cerca = m.camada("Cercas", 0)

    # estradas em cruz (2 tiles de largura), saindo pelos quatro lados
    vias = {(x, y) for x in (12, 13) for y in range(ALT)} | {(x, y) for x in range(LARG) for y in (11, 12)}
    saidas = {(12, 0), (13, 0), (12, ALT - 1), (13, ALT - 1), (0, 11), (0, 12), (LARG - 1, 11), (LARG - 1, 12)}
    livres = vias | {(x, 1) for x in (11, 14)} | {(x, ALT - 2) for x in (11, 14)}
    parede = borda_com_bolsas(rng, 0.4, livres) - saidas
    pintar_mascara(borda, parede, 2)
    pintar_mascara(estrada, vias, 1)

    # porteiras fechadas nas quatro saídas (a encruzilhada vira arena)
    for (x, y) in saidas:
        cerca.por(x, y, 4, 0 if y in (0, ALT - 1) else 1)

    # curral abandonado ao lado da casa de taipa (cerca quebrada)
    for x in range(2, 10):
        if x not in (5, 6):
            cerca.por(x, 9, 4, 0)
    for y in range(6, 9):
        cerca.por(9, y, 4, 1)
    cerca.por(9, 9, 4, 2)
    cerca.por(4, 9, 4, 3)

    # chão: terra com manchas de terra rachada e pedregulho
    rachado = set()
    for (cx, cy, rr) in ((6, 16, 3.2), (20, 6, 2.6), (21, 17, 2.8), (7, 5, 1.8), (16, 20, 2.0)):
        for x in range(LARG):
            for y in range(ALT):
                if math.hypot(x - cx, (y - cy) * 1.2) < rr + ruido(x, y, cx) * 3:
                    rachado.add((x, y))
    rachado = suavizar(rachado, 1)
    for x in range(LARG):
        for y in range(ALT):
            if (x, y) in rachado:
                chao.por(x, y, 0, rng.choice((4, 5)))
            elif rng.random() < 0.07:
                chao.por(x, y, 0, rng.choice((6, 7)))
            else:
                chao.por(x, y, 0, rng.choices((0, 1, 2, 3), (5, 3, 2, 2))[0])

    # decoração: capim seco, galhos, pedrinhas; rastros de casco na estrada
    for x in range(1, LARG - 1):
        for y in range(1, ALT - 1):
            if (x, y) in parede:
                continue
            if (x, y) in vias:
                if x in (12, 13) and y % 4 == (1 if x == 12 else 3) and 2 < y < 21:
                    deco.por(x, y, 3, 4)  # rastro de cascos subindo a estrada
                continue
            if rng.random() < 0.13:
                deco.por(x, y, 3, rng.choices((0, 1, 2, 3, 6, 7), (4, 4, 2, 2, 2, 2))[0])
    # flores no cemitério de beira de estrada
    for (x, y) in ((18, 5), (20, 4), (22, 5), (19, 3)):
        deco.por(x, y, 3, 5)

    # --- objetos
    m.prop(P["casa"], 5.0, 5.7)
    m.prop(P["cocho"], 4.6, 8.4)
    m.prop(P["porteira"], 6.0, 10.05)
    m.prop(P["vela"], 5.7, 6.05)
    # a encruzilhada: cruzes nas esquinas, a do vaqueiro com o chapéu de couro
    m.prop(P["cruz_chapeu"], 15.0, 10.6)
    m.prop(P["cruz"], 10.9, 14.5)
    m.prop(P["vela"], 15.6, 10.9)
    # cemitério de beira de estrada (NE)
    for (cx, cy, tipo) in ((18.5, 4.3, "cruz"), (20.5, 3.6, "cruz"), (22.6, 4.5, "cruz_chapeu")):
        m.prop(P[tipo], cx, cy)
        m.prop(P["cova"], cx, cy + 0.55)
    m.prop(P["vela"], 21.2, 4.4)
    m.prop(P["mandacaru"], 24.0, 3.2)
    # cobertura contra os tiros do Encourado
    m.prop(P["pedra"], 7.6, 15.4)
    m.prop(P["pedra"], 19.6, 8.4)
    m.prop(P["pedra"], 19.8, 16.2)
    # caatinga
    for (x, y) in ((2.6, 13.8), (24.2, 9.6), (17.6, 19.4), (8.4, 20.6), (23.2, 15.6), (10.2, 3.0), (3.0, 3.4)):
        m.prop(P["mandacaru"], x, y)
    for (x, y) in ((21.0, 8.9), (4.2, 17.4), (15.8, 21.2), (16.4, 2.6)):
        m.prop(P["mandacaru_baixo"], x, y)
    for (x, y) in ((6.2, 11.0), (20.6, 13.0), (3.2, 20.3), (22.4, 21.2), (17.0, 6.6), (9.4, 16.8),
                   (24.0, 6.4), (2.4, 10.4), (10.6, 7.6), (15.6, 17.0)):
        m.prop(P["xique"], x, y)
    m.prop(P["arvore"], 4.6, 20.0)
    m.prop(P["arvore"], 22.8, 19.0)
    for (x, y) in ((11.0, 17.6), (15.2, 7.4), (3.2, 15.4), (24.1, 20.4), (8.8, 3.8), (17.2, 13.8)):
        m.prop(P["pedrinha"], x, y)
    m.prop(P["ossada"], 6.0, 18.6)
    m.prop(P["ossada"], 21.4, 20.9)

    # noite no sertão: tudo azulado, só as velas e o lampião iluminam
    m.extras.append('[node name="Noite" type="CanvasModulate" parent="."]\ncolor = Color(0.42, 0.46, 0.68, 1)')
    sub, no = particulas("Poeira", (864, 768), (900, 800), (0.85, 0.75, 0.6, 0.0), (0.85, 0.75, 0.6, 0.0),
                         24, 6.0, (18, -2), (8, 20), (3, 5), z=3)
    sub = sub.replace("colors = PackedColorArray(0.85, 0.75, 0.6, 0, 0.85, 0.75, 0.6, 0)",
                      "colors = PackedColorArray(0.85, 0.75, 0.6, 0, 0.85, 0.75, 0.6, 0.35, 0.85, 0.75, 0.6, 0)")
    sub = sub.replace("offsets = PackedFloat32Array(0, 1)", "offsets = PackedFloat32Array(0, 0.5, 1)")
    m.sub_extra.append(sub)
    m.extras.append(no)
    m.salvar(RAIZ / "Scenes" / "Levels" / "Mapas" / "mapa_fase1.tscn")


# ==================================================================== FASE 2
def fase2():
    pasta_art = RAIZ / "Assets" / "Levels" / "Fase2"
    pasta_props = RAIZ / "Scenes" / "Levels" / "Props" / "Fase2"
    obj = pasta_art / "objetos"
    FOGO_LUZ = dict(cor=(1, 0.55, 0.2, 1), energia=1.2, escala=0.9, pos=(0, -6), variacao=0.35)

    P = {}
    P["arvore_q"] = gerar_prop(pasta_props / "arvore_queimada.tscn", "ArvoreQueimada", obj / "arvore_queimada.png", colisao=(8, 4))
    P["arvore_q2"] = gerar_prop(pasta_props / "arvore_queimada2.tscn", "ArvoreQueimada2", obj / "arvore_queimada2.png", colisao=(8, 4))
    P["arvore_mata"] = gerar_prop(pasta_props / "arvore_mata.tscn", "ArvoreMata", obj / "arvore_mata.png", colisao=(8, 4))
    P["arvore_mata_p"] = gerar_prop(pasta_props / "arvore_mata_pequena.tscn", "ArvoreMataPequena", obj / "arvore_mata_pequena.png", colisao=(8, 4))
    P["tronco"] = gerar_prop(pasta_props / "tronco_caido.tscn", "TroncoCaido", obj / "tronco_caido.png", colisao=(32, 8))
    P["toco"] = gerar_prop(pasta_props / "toco_queimado.tscn", "TocoQueimado", obj / "toco_queimado.png")
    P["cupinzeiro"] = gerar_prop(pasta_props / "cupinzeiro.tscn", "Cupinzeiro", obj / "cupinzeiro.png", colisao=(14, 8))
    P["carcaca"] = gerar_prop(pasta_props / "carcaca.tscn", "Carcaca", obj / "carcaca.png")
    P["taboa"] = gerar_prop(pasta_props / "taboa.tscn", "Taboa", obj / "taboa.png")
    P["taboa2"] = gerar_prop(pasta_props / "taboa2.tscn", "Taboa2", obj / "taboa2.png")
    P["restos"] = gerar_prop(pasta_props / "restos_queimadores.tscn", "RestosQueimadores", obj / "restos_queimadores.png")
    P["fogo"] = gerar_prop(pasta_props / "fogo.tscn", "Fogo", obj / "fogo.png", quadros=4, fps=9, luz=FOGO_LUZ)
    P["fatuo"] = gerar_prop(pasta_props / "fogo_fatuo.tscn", "FogoFatuo", obj / "fogo_fatuo.png", quadros=4, fps=6,
                            fatuo=True, luz=dict(cor=(0.45, 1, 0.9, 1), energia=1.0, escala=0.8, pos=(0, -6), variacao=0.15))

    fontes = [Fonte(0, pasta_art / "chao.png"), Fonte(1, pasta_art / "queimado.png"),
              Fonte(2, pasta_art / "brejo.png", colide=True), Fonte(3, pasta_art / "mata.png", colide=True),
              Fonte(4, pasta_art / "decoracao.png")]
    tileset = pasta_art / "tileset_fase2.tres"
    gerar_tileset(tileset, fontes)

    rng = random.Random(2)
    m = Mapa("MapaFase2", tileset)
    chao = m.camada("Chao", -4)
    queimado = m.camada("Queimado", -3)
    brejo = m.camada("Brejo", -2)
    deco = m.camada("Decoracao", -1)
    mata = m.camada("Mata", -1)

    parede = borda_com_bolsas(rng, 0.45)

    # brejo ao norte: água colada na mata, margem ondulada
    agua = set()
    for x in range(1, LARG - 1):
        fundo = 2.8 + 1.2 * math.sin(x * 0.5) + 0.5 * math.sin(x * 1.1 + 1)
        if x < 3 or x > LARG - 4:
            fundo -= 1.2
        for y in range(1, int(round(fundo)) + 1):
            agua.add((x, y))
    agua -= parede
    pintar_mascara(brejo, agua, 2, tambem=parede)

    # campo queimado: grande clareira de cinzas e o rastro de quem pôs fogo
    cinza = set()
    for x in range(LARG):
        for y in range(ALT):
            d1 = math.hypot((x - 13) / 7.5, (y - 14.5) / 5.0)
            d2 = math.hypot((x - 4) / 2.6, (y - 12) / 2.2)
            d3 = math.hypot((x - 22) / 2.4, (y - 11) / 2.6)
            trilha = abs(x - 13 - math.sin(y * 0.7) * 1.2) < 1.6 and y > 15
            if min(d1, d2, d3) < 1 + ruido(x, y, 4.0) or trilha:
                cinza.add((x, y))
    cinza = suavizar(cinza, 2)
    cinza -= agua
    pintar_mascara(queimado, cinza, 1, fora_conta=False, tambem=parede)
    pintar_mascara(mata, parede, 3)

    for x in range(LARG):
        for y in range(ALT):
            chao.por(x, y, 0, rng.choices(range(8), (5, 4, 3, 3, 2, 2, 1, 1))[0])

    margem = {(x, y) for (x, y) in [(a, b + 1) for (a, b) in agua] if (x, y) not in agua and (x, y) not in parede}
    for x in range(1, LARG - 1):
        for y in range(1, ALT - 1):
            c = (x, y)
            if c in parede or c in agua:
                continue
            if c in cinza:
                if rng.random() < 0.3:
                    deco.por(x, y, 4, rng.choice((2, 3, 4, 4)))
            elif c in margem:
                if rng.random() < 0.5:
                    deco.por(x, y, 4, 7)
            elif rng.random() < 0.15:
                deco.por(x, y, 4, rng.choices((0, 1, 5, 6), (4, 3, 2, 1))[0])

    # --- objetos
    # mata viva em volta (o que o Boitatá protege)
    for (x, y) in ((1.2, 9.0), (1.0, 15.5), (1.4, 21.6), (5.5, 23.2), (10.0, 23.4), (17.5, 23.3), (22.0, 23.2),
                   (25.7, 20.0), (25.9, 14.0), (25.6, 8.2), (0.9, 4.6), (26.0, 3.4)):
        m.prop(P["arvore_mata" if rng.random() < 0.6 else "arvore_mata_p"], x, y)
    # o estrago do fogo
    m.prop(P["arvore_q"], 5.2, 13.8)
    m.prop(P["arvore_q2"], 21.4, 12.6)
    m.prop(P["arvore_q"], 9.0, 19.6)
    m.prop(P["arvore_q2"], 18.2, 20.2)
    for (x, y) in ((10.2, 13.0), (16.4, 16.2), (11.8, 20.4), (3.2, 10.2), (23.0, 10.0), (15.0, 12.0)):
        m.prop(P["toco"], x, y)
    m.prop(P["restos"], 14.6, 21.2)
    # cobertura (cuidado: o centro fica livre para as investidas do Boitatá)
    m.prop(P["tronco"], 6.8, 10.4)
    m.prop(P["tronco"], 19.8, 17.6)
    m.prop(P["cupinzeiro"], 20.6, 9.4)
    m.prop(P["cupinzeiro"], 5.4, 17.4)
    # beira do brejo: ossadas dos bichos (de onde sobe o fogo-fátuo) e taboas
    m.prop(P["carcaca"], 8.2, 6.3)
    m.prop(P["carcaca"], 18.6, 6.6)
    margem_lista = sorted(margem)
    rng.shuffle(margem_lista)
    for i, (x, y) in enumerate(margem_lista[:9]):
        m.prop(P["taboa" if i % 2 else "taboa2"], x + 0.5, y + 0.1)
    for (x, y) in ((4.5, 2.6), (9.2, 2.2), (14.0, 2.8), (19.0, 2.3), (23.0, 2.9), (8.4, 5.6)):
        m.prop(P["fatuo"], x, y)
    # focos de fogo que ainda queimam na beira da mata
    for (x, y) in ((2.4, 14.6), (24.6, 12.2), (3.0, 20.8), (23.6, 21.0), (12.4, 22.2)):
        m.prop(P["fogo"], x, y)

    m.extras.append('[node name="Anoitecer" type="CanvasModulate" parent="."]\ncolor = Color(0.6, 0.5, 0.6, 1)')
    sub, no = particulas("Brasas", (864, 980), (560, 360), (1, 0.75, 0.3, 1), (1, 0.3, 0.1, 0),
                         36, 3.5, (6, -14), (10, 30), (3, 5), z=3)
    m.sub_extra.append(sub)
    m.extras.append(no)
    m.salvar(RAIZ / "Scenes" / "Levels" / "Mapas" / "mapa_fase2.tscn")


if __name__ == "__main__":
    fase1()
    fase2()
