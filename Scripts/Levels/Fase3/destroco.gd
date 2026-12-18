class_name Destroco
extends Node2D
## Pedaço do telhado em chamas caindo (Fase 3, fase 2 da Mula).
## A sombra cresce no chão como aviso; o pedaço cai, machuca quem estiver
## embaixo, levanta poeira e vira entulho (obstáculo) por alguns segundos.

signal impacto

const TEX := preload("res://Assets/Levels/Fase3/objetos/destrocos.png")
const STATS := preload("res://Scenes/Bosses/Mula/destrocos_stats.tres")
const SOM := preload("res://Sounds/desabamento.ogg")

@export var tempo_aviso: float = 0.9
@export var raio: float = 58.0
@export var tempo_entulho: float = 9.0

var _t: float = 0.0
var _caiu: bool = false
var _peca: Sprite2D


func _ready() -> void:
	_peca = Sprite2D.new()
	_peca.texture = TEX
	_peca.scale = Vector2(4, 4)
	_peca.offset = Vector2(0, -TEX.get_height() / 2.0)
	_peca.position = Vector2(0, -420)
	_peca.visible = false
	add_child(_peca)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not _caiu and _t >= tempo_aviso - 0.18:
		_peca.visible = true
		var queda := clampf((_t - (tempo_aviso - 0.18)) / 0.18, 0.0, 1.0)
		_peca.position.y = lerpf(-420.0, 0.0, queda * queda)
		_peca.rotation = (1.0 - queda) * 1.2
	if not _caiu and _t >= tempo_aviso:
		_cair()


func _draw() -> void:
	if _caiu:
		return
	# Sombra crescendo: onde vai cair
	var p := clampf(_t / tempo_aviso, 0.0, 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, raio * (0.3 + 0.7 * p), Color(0, 0, 0, 0.25 + 0.35 * p))
	draw_arc(Vector2.ZERO, raio, 0.0, TAU, 32, Color(1.0, 0.35, 0.15, 0.6 * p), 3.0)


func _cair() -> void:
	_caiu = true
	queue_redraw()
	_peca.position = Vector2.ZERO
	_peca.rotation = 0.0
	var forma := CircleShape2D.new()
	forma.radius = raio
	add_child(Hitbox.new(STATS, 0.12, forma, HitLog.new(), false))
	var som := AudioStreamPlayer.new()
	som.stream = SOM
	som.volume_db = -4.0
	som.pitch_scale = randf_range(0.85, 1.15)
	add_child(som)
	som.play()
	impacto.emit()
	_poeira()
	# Entulho: obstáculo baixo que some depois de um tempo
	var corpo := StaticBody2D.new()
	corpo.collision_layer = 8
	corpo.collision_mask = 0
	var col := CollisionShape2D.new()
	var ret := RectangleShape2D.new()
	ret.size = Vector2(64, 24)
	col.shape = ret
	col.position = Vector2(0, -12)
	corpo.add_child(col)
	add_child(corpo)
	var t := create_tween()
	t.tween_interval(tempo_entulho)
	t.tween_property(self, "modulate:a", 0.0, 1.0)
	t.tween_callback(queue_free)


func _poeira() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 24
	p.lifetime = 0.8
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 30.0
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 60.0
	p.initial_velocity_max = 160.0
	p.gravity = Vector2(0, 200)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	p.color = Color(0.75, 0.68, 0.6, 0.8)
	add_child(p)
	p.emitting = true
