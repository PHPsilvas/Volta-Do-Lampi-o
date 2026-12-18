class_name ArenaCapela
extends Node
## Roteiro da Fase 3 (A Capela da Vila). Sincroniza o cenário com a Mula:
##  - o sino começa a badalar quando a luta começa (a Mula ataca no ritmo dele);
##  - fase 2 (50% da vida): a capela pega fogo, a noite fica avermelhada, o sino
##    despenca da torre no meio do largo e passa a badalar mais rápido; a cada
##    badalada caem pedaços do telhado em chamas perto do jogador (sombra avisa);
##  - na vitória o sino para e os destroços param de cair.
## Fica como filho da cena da fase (ao lado do arena_boss.gd).

@export var arena: ArenaBoss
@export var mula: Boss
@export var sino: SinoCapela
## Onde o sino cai (posição global, no largo).
@export var destino_sino: Vector2 = Vector2(1010, 700)
@export var intervalo_fase_1: float = 2.6
@export var intervalo_fase_2: float = 1.7
@export var cor_noite_fase_2: Color = Color(0.66, 0.44, 0.4)
## Pontos (relativos à capela) onde o fogo aparece no telhado e na torre.
@export var focos_capela: Array[Vector2] = [Vector2(-130, -250), Vector2(-50, -330), Vector2(40, -250),
	Vector2(130, -420), Vector2(-150, -150), Vector2(150, -170)]

const FOGO_TEX := preload("res://Assets/Levels/Fase2/objetos/fogo.png")
const SPRITE_ANIMADO := preload("res://Scripts/Levels/sprite_animado.gd")
const LUZ_TREMULA := preload("res://Scripts/Levels/luz_tremula.gd")

var _fase_2: bool = false
var _terminou: bool = false


func _ready() -> void:
	sino.intervalo = intervalo_fase_1
	mula.luta_iniciada.connect(sino.comecar)
	mula.fase_mudou.connect(_on_fase_mudou)
	mula.boss_derrotado.connect(_on_vitoria)
	mula.pediu_tremor.connect(func(_i): pass)
	sino.badalou.connect(_on_badalada)
	sino.caiu_no_chao.connect(func(): arena.tremer_camera(16.0))
	for q in get_tree().get_nodes_in_group(Queimavel.GRUPO):
		q.pegou_fogo.connect(func(_o): arena.tremer_camera(2.0))


func _on_fase_mudou(nova_fase: int) -> void:
	if nova_fase < 2 or _fase_2:
		return
	_fase_2 = true
	arena.tremer_camera(12.0)
	_incendiar_capela()
	var noite := get_tree().current_scene.find_children("*", "CanvasModulate", true, false)
	if noite.size() > 0:
		create_tween().tween_property(noite[0], "color", cor_noite_fase_2, 2.5)
	# O sino despenca no largo e continua badalando, cada vez mais rápido
	sino.intervalo = intervalo_fase_2
	sino.cair(destino_sino)


func _on_badalada(numero: int) -> void:
	if not _fase_2 or _terminou or not is_instance_valid(mula) or mula.morto:
		return
	var jogador := arena.jogador
	var qtd := 2 if numero % 2 == 0 else 1
	for i in qtd:
		var d := Destroco.new()
		var pos := jogador.global_position + Vector2.from_angle(randf() * TAU) * randf_range(40.0, 230.0)
		pos.x = clampf(pos.x, 140.0, 1588.0)
		pos.y = clampf(pos.y, 520.0, 1400.0)
		d.position = pos
		d.impacto.connect(func(): arena.tremer_camera(5.0))
		arena.add_child(d)


func _on_vitoria() -> void:
	_terminou = true
	sino.parar()


func _incendiar_capela() -> void:
	var capela := get_tree().current_scene.find_child("Capela", true, false) as Node2D
	if capela == null:
		return
	var atraso := 0.0
	for foco in focos_capela:
		var t := get_tree().create_timer(atraso, false)
		t.timeout.connect(_criar_foco.bind(capela.global_position + foco))
		atraso += 0.35
	# Fumaça subindo da capela
	var fumaca := CPUParticles2D.new()
	fumaca.position = capela.global_position + Vector2(0, -300)
	fumaca.z_index = 4
	fumaca.amount = 40
	fumaca.lifetime = 4.0
	fumaca.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fumaca.emission_rect_extents = Vector2(180, 60)
	fumaca.direction = Vector2(0.3, -1)
	fumaca.spread = 20.0
	fumaca.gravity = Vector2(10, -10)
	fumaca.initial_velocity_min = 20.0
	fumaca.initial_velocity_max = 50.0
	fumaca.scale_amount_min = 10.0
	fumaca.scale_amount_max = 22.0
	var rampa := Gradient.new()
	rampa.offsets = PackedFloat32Array([0.0, 0.2, 1.0])
	rampa.colors = PackedColorArray([Color(0.2, 0.18, 0.18, 0.0), Color(0.22, 0.2, 0.2, 0.6), Color(0.3, 0.28, 0.28, 0.0)])
	fumaca.color_ramp = rampa
	get_tree().current_scene.add_child(fumaca)


func _criar_foco(pos: Vector2) -> void:
	var raiz := Node2D.new()
	raiz.position = pos
	raiz.z_index = 2
	var fogo := Sprite2D.new()
	fogo.texture = FOGO_TEX
	fogo.hframes = 4
	fogo.scale = Vector2(6, 6)
	fogo.offset = Vector2(0, -8)
	fogo.set_script(SPRITE_ANIMADO)
	fogo.set("fps", 10.0)
	raiz.add_child(fogo)
	var luz := PointLight2D.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	luz.texture = tex
	luz.color = Color(1.0, 0.5, 0.18)
	luz.energy = 0.55
	luz.texture_scale = 2.2
	luz.set_script(LUZ_TREMULA)
	luz.set("variacao", 0.3)
	raiz.add_child(luz)
	raiz.scale = Vector2(0.2, 0.2)
	get_tree().current_scene.add_child(raiz)
	create_tween().tween_property(raiz, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
