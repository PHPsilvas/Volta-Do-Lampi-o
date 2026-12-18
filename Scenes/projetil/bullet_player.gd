extends Area2D
## Bala do revólver do Lampião. Anda em linha reta, causa dano com um Hitbox
## (facção do jogador) e some ao acertar alguém, ao bater em parede/objeto do
## mapa ou depois de tempo_de_vida segundos.

@export var speed: float = 600.0
@export var tempo_de_vida: float = 2.0
## Stats de reserva, usados só se ninguém passar atirador_stats.
@export var stats: Stats
@export var shape: Shape2D

## Preenchido pelo jogador ao atirar (o dano vem do ataque dele).
var atirador_stats: Stats


func _ready() -> void:
	var dono := atirador_stats if atirador_stats else stats
	var hit_box := Hitbox.new(dono, 0.0, shape, HitLog.new(), false)
	hit_box.has_hit.connect(queue_free)
	add_child(hit_box)
	# Paredes e objetos do mapa (camada TileMapObjects)
	body_entered.connect(func(_corpo: Node2D): queue_free())
	get_tree().create_timer(tempo_de_vida, false).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += transform.x.normalized() * speed * delta
