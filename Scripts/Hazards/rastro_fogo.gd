class_name RastroFogo
extends Node2D
## Chama deixada no chão pelo Boitatá. Causa dano com um Hitbox de tempo de
## vida limitado (cada chama acerta o jogador no máximo uma vez).

@export var raio: float = 26.0
@export var duracao: float = 2.0

var stats_atacante: Stats
var _tempo: float = 0.0
var _semente: float = 0.0


## Chame antes de adicionar à árvore.
func configurar(_stats: Stats, _duracao: float = -1.0) -> void:
	stats_atacante = _stats
	if _duracao > 0.0:
		duracao = _duracao


func _ready() -> void:
	z_index = -1 # por baixo dos personagens
	_semente = randf() * 100.0
	if stats_atacante:
		var forma := CircleShape2D.new()
		forma.radius = raio
		add_child(Hitbox.new(stats_atacante, duracao, forma, HitLog.new(),false))
	var tween := create_tween()
	tween.tween_interval(duracao * 0.65)
	tween.tween_property(self, "modulate:a", 0.0, duracao * 0.35)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


func _draw() -> void:
	# Chamas em pixel: círculos que tremulam
	var t := _tempo * 9.0 + _semente
	draw_circle(Vector2(0, 4), raio, Color(0.45, 0.08, 0.02, 0.55))
	for i in 5:
		var ang := i * 1.256 + _semente
		var base := Vector2(cos(ang), sin(ang) * 0.5) * raio * 0.55
		var altura := 6.0 + 5.0 * absf(sin(t + i * 1.7))
		draw_circle(base + Vector2(0, -altura * 0.5), 9.0, Color(1.0, 0.42, 0.08))
		draw_circle(base + Vector2(0, -altura), 5.0, Color(1.0, 0.82, 0.25))
