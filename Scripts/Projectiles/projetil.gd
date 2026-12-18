class_name Projetil
extends Area2D
## Projétil em linha reta. O dano é aplicado por um Hitbox filho, criado em
## _ready com os Stats de quem atirou (a facção define quem ele pode acertar).

@export var velocidade: float = 260.0
@export var tempo_de_vida: float = 4.0
@export var raio: float = 9.0
@export var cor: Color = Color(1.0, 0.55, 0.15)
@export var cor_borda: Color = Color(0.35, 0.05, 0.05)

var direcao: Vector2 = Vector2.RIGHT
var atirador_stats: Stats


## Chame antes de adicionar o projétil à árvore.
func configurar(_atirador_stats: Stats, _direcao: Vector2, _velocidade: float = -1.0) -> void:
	atirador_stats = _atirador_stats
	direcao = _direcao.normalized()
	if _velocidade > 0.0:
		velocidade = _velocidade


## Projéteis ignoram a escuridão da cena (CanvasModulate): continuam
## visíveis quando as luzes se apagam.
const SEM_SOMBRA := preload("res://Scripts/Levels/material_sem_sombra.tres")


func _ready() -> void:
	add_to_group("Projetil")
	material = SEM_SOMBRA
	rotation = direcao.angle()
	# Paredes / objetos do mapa (camada TileMapObjects)
	body_entered.connect(_on_body_entered)

	if atirador_stats:
		var forma := CircleShape2D.new()
		forma.radius = raio
		# Cada projétil tem o próprio HitLog: acerta no máximo uma vez
		var hitbox := Hitbox.new(atirador_stats, 0.0, forma, HitLog.new(), false)
		add_child(hitbox)
		# Some ao acertar alguém (o sinal só vem quando o golpe vale de fato)
		hitbox.has_hit.connect(queue_free)

	get_tree().create_timer(tempo_de_vida, false).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += direcao * velocidade * delta


func _draw() -> void:
	draw_circle(Vector2.ZERO, raio + 2.0, cor_borda)
	draw_circle(Vector2.ZERO, raio, cor)
	draw_circle(Vector2(raio * 0.3, -raio * 0.3), raio * 0.35, Color(1, 1, 0.8))


func _on_body_entered(_body: Node2D) -> void:
	queue_free()
