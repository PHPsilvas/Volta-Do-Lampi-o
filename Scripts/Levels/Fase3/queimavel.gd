class_name Queimavel
extends StaticBody2D
## Objeto da Capela que pega fogo (fardos de feno, bancos).
##
## incendiar(): queima por tempo_queimando segundos, machuca quem encosta,
## espalha o fogo para os vizinhos depois de atraso_espalhar e vira cinzas
## (sem colisão: deixa de ser cobertura). atropelar(): a Mula passou por cima.
## O nó raiz é escalado por 4 (como os outros objetos do mapa).

signal pegou_fogo(objeto: Queimavel)

const FOGO_TEX := preload("res://Assets/Levels/Fase2/objetos/fogo.png")
const SPRITE_ANIMADO := preload("res://Scripts/Levels/sprite_animado.gd")
const LUZ_TREMULA := preload("res://Scripts/Levels/luz_tremula.gd")
const STATS_FOGO := preload("res://Scenes/Bosses/Mula/fogo_mula_stats.tres")
const GRUPO := &"queimavel"

@export var tempo_queimando: float = 6.0
## Distância (em pixels do mundo) até onde o fogo pula para outros objetos.
@export var raio_espalhar: float = 130.0
@export var atraso_espalhar: float = 1.2

var queimando: bool = false
var queimado: bool = false

var _fogo: Sprite2D
var _luz: PointLight2D


func _ready() -> void:
	add_to_group(GRUPO)


## Acende todos os queimáveis a até 'raio' de 'pos' (usado pelo fogo da Mula).
static func incendiar_perto(arvore: SceneTree, pos: Vector2, raio: float) -> void:
	for q in arvore.get_nodes_in_group(GRUPO):
		if q is Queimavel and q.global_position.distance_to(pos) <= raio:
			q.incendiar()


func incendiar() -> void:
	if queimando or queimado:
		return
	queimando = true
	pegou_fogo.emit(self)

	_fogo = Sprite2D.new()
	_fogo.texture = FOGO_TEX
	_fogo.hframes = 4
	_fogo.offset = Vector2(0, -10)
	_fogo.scale = Vector2(1.2, 1.2)
	_fogo.set_script(SPRITE_ANIMADO)
	_fogo.set("fps", 10.0)
	add_child(_fogo)

	_luz = PointLight2D.new()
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
	_luz.texture = tex
	_luz.color = Color(1.0, 0.55, 0.2)
	_luz.energy = 1.1
	_luz.texture_scale = 0.8
	_luz.position = Vector2(0, -8)
	_luz.set_script(LUZ_TREMULA)
	_luz.set("variacao", 0.35)
	add_child(_luz)

	_queimar()


## A Mula passou por cima: acende e deixa de ser obstáculo na hora.
var _atropelado: bool = false


func atropelar() -> void:
	if _atropelado:
		return
	_atropelado = true
	_tirar_colisao()
	incendiar()
	var t := create_tween()
	t.tween_property(self, "rotation", randf_range(-0.4, 0.4), 0.15)


func _queimar() -> void:
	var tempo := 0.0
	var espalhou := false
	while tempo < tempo_queimando and is_inside_tree():
		# Um Hitbox novo por segundo: queima de novo quem continuar no fogo
		var forma := CircleShape2D.new()
		forma.radius = 12.0
		add_child(Hitbox.new(STATS_FOGO, 0.9, forma, HitLog.new(), false))
		await get_tree().create_timer(1.0, false).timeout
		tempo += 1.0
		if not espalhou and tempo >= atraso_espalhar:
			espalhou = true
			incendiar_perto(get_tree(), global_position, raio_espalhar)
	if not is_inside_tree():
		return
	queimando = false
	queimado = true
	_tirar_colisao()
	# Vira cinzas: o fogo apaga e o objeto fica carbonizado
	var t := create_tween().set_parallel()
	t.tween_property(_fogo, "modulate:a", 0.0, 0.8)
	t.tween_property(_luz, "energy", 0.0, 0.8)
	for filho in get_children():
		if filho is Sprite2D and filho != _fogo:
			t.tween_property(filho, "modulate", Color(0.22, 0.19, 0.18), 0.8)
	t.chain().tween_callback(_fogo.queue_free)
	t.chain().tween_callback(_luz.queue_free)


func _tirar_colisao() -> void:
	set_deferred("collision_layer", 0)
	for filho in get_children():
		if filho is CollisionShape2D:
			filho.set_deferred("disabled", true)
