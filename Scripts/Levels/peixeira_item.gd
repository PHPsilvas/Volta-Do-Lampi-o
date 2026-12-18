class_name PeixeiraItem
extends Node2D
## A peixeira do Encourado caída no chão. Brilha, flutua e é pega quando o
## jogador encosta nela.

signal pega

const TEXTURA := preload("res://Assets/Itens/peixeira.png")
const SOM := preload("res://Sounds/sword.wav")

@export var raio_pegar: float = 80.0

var _jogador: Node2D
var _sprite: Sprite2D
var _t: float = 0.0
var _pega: bool = false


func _ready() -> void:
	_jogador = get_tree().get_first_node_in_group("jogador") as Node2D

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
	luz.color = Color(1.0, 0.45, 0.35)
	luz.energy = 1.3
	luz.texture_scale = 2.2
	add_child(luz)

	_sprite = Sprite2D.new()
	_sprite.texture = TEXTURA
	_sprite.scale = Vector2(4, 4)
	_sprite.rotation = deg_to_rad(-35)
	add_child(_sprite)

	# Cai do alto girando
	_sprite.position.y = -120
	var t := create_tween()
	t.tween_property(_sprite, "position:y", -24.0, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_t += delta
	if _pega:
		return
	_sprite.offset.y = sin(_t * 3.0) * 1.5
	_sprite.self_modulate = Color(1, 1, 1).lerp(Color(1.8, 1.5, 1.4), 0.5 + 0.5 * sin(_t * 5.0))
	if _t > 0.5 and _jogador and is_instance_valid(_jogador):
		if _jogador.global_position.distance_to(global_position) <= raio_pegar:
			_pegar()


func _pegar() -> void:
	_pega = true
	var som := AudioStreamPlayer.new()
	som.stream = SOM
	som.pitch_scale = 0.8
	add_child(som)
	som.play()
	var t := create_tween().set_parallel()
	t.tween_property(_sprite, "position:y", -140.0, 0.4)
	t.tween_property(_sprite, "modulate:a", 0.0, 0.4)
	pega.emit()
	t.chain().tween_interval(0.6)
	t.chain().tween_callback(queue_free)
