class_name SinoCapela
extends Node2D
## O sino da Capela: o "relógio" da luta contra a Mula sem Cabeça.
##
## Enquanto ativo, badala a cada 'intervalo' segundos: balança, brilha, solta
## uma onda e emite badalou(numero). A Mula galopa a cada badalada.
## Na fase 2 o sino despenca da torre (cair()), vira um obstáculo no largo e
## continua badalando sozinho, cada vez mais rápido.

signal badalou(numero: int)
signal caiu_no_chao

const SOM := preload("res://Sounds/sino.ogg")
const TEX_CAIDO := preload("res://Assets/Levels/Fase3/objetos/sino_caido.png")

@export var intervalo: float = 2.6
@export var ativo: bool = false

var numero: int = 0
var caido: bool = false
var _t: float = 0.0
var _caindo: bool = false

@onready var sprite: Sprite2D = $Sprite2D

var _som: AudioStreamPlayer
var _luz: PointLight2D


func _ready() -> void:
	_som = AudioStreamPlayer.new()
	_som.stream = SOM
	_som.volume_db = -3.0
	add_child(_som)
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
	_luz.color = Color(1.0, 0.85, 0.5)
	_luz.energy = 0.0
	_luz.texture_scale = 2.5
	add_child(_luz)


## Começa a badalar (a primeira badalada vem logo).
func comecar() -> void:
	ativo = true
	_t = minf(intervalo * 0.5, 1.0)


func parar() -> void:
	ativo = false


func _process(delta: float) -> void:
	if not ativo or _caindo:
		return
	_t -= delta
	if _t <= 0.0:
		_t = intervalo
		badalar()


func badalar() -> void:
	numero += 1
	# Rachado no chão, o sino soa mais grave
	_som.pitch_scale = 0.82 if caido else 1.0
	_som.play()
	var t := create_tween()
	if not caido:
		t.tween_property(sprite, "rotation", 0.45, 0.12).set_trans(Tween.TRANS_SINE)
		t.tween_property(sprite, "rotation", -0.35, 0.22).set_trans(Tween.TRANS_SINE)
		t.tween_property(sprite, "rotation", 0.0, 0.25).set_trans(Tween.TRANS_SINE)
	else:
		t.tween_property(sprite, "scale", Vector2(4.4, 3.7), 0.06)
		t.tween_property(sprite, "scale", Vector2(4, 4), 0.2)
	var l := create_tween()
	l.tween_property(_luz, "energy", 1.4, 0.05)
	l.tween_property(_luz, "energy", 0.0, 0.6)
	var onda := OndaSino.new()
	add_child(onda)
	badalou.emit(numero)


## O sino despenca da torre até 'destino' (posição global) e vira obstáculo.
func cair(destino: Vector2) -> void:
	if caido or _caindo:
		return
	_caindo = true
	var inicio := global_position
	var t := create_tween()
	t.tween_method(func(p: float):
		var pos := inicio.lerp(destino, p)
		pos.y -= sin(p * PI) * 120.0
		global_position = pos
		sprite.rotation = p * 7.0, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	sprite.rotation = 0.0
	sprite.texture = TEX_CAIDO
	sprite.offset = Vector2(0, -TEX_CAIDO.get_height() / 2.0)
	# Vira obstáculo no meio do largo
	var corpo := StaticBody2D.new()
	corpo.collision_layer = 8
	corpo.collision_mask = 0
	var forma := CollisionShape2D.new()
	var circulo := CircleShape2D.new()
	circulo.radius = 40.0
	forma.shape = circulo
	forma.position = Vector2(0, -20)
	corpo.add_child(forma)
	add_child(corpo)
	caido = true
	_caindo = false
	z_index = 0
	_som.pitch_scale = 0.6
	_som.play()
	caiu_no_chao.emit()


## Onda que se espalha a cada badalada.
class OndaSino:
	extends Node2D
	var _t: float = 0.0

	func _ready() -> void:
		z_index = 5
		material = preload("res://Scripts/Levels/material_sem_sombra.tres")

	func _process(delta: float) -> void:
		_t += delta
		if _t > 0.9:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var p := _t / 0.9
		draw_arc(Vector2(0, -10), 20.0 + p * 220.0, 0.0, TAU, 48, Color(1.0, 0.9, 0.6, (1.0 - p) * 0.55), 6.0 * (1.0 - p) + 1.0)
