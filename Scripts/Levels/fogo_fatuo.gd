extends Node2D
## Fogo-fátuo: luzinha que flutua e vagueia devagar perto de onde foi posta.
## No folclore, é a origem da lenda do Boitatá (luzes sobre brejos e ossadas).

## Distância máxima (em pixels do mundo) que ele se afasta do ponto inicial.
@export var raio: float = 90.0
@export var velocidade: float = 0.35

var _origem: Vector2
var _t: float


func _ready() -> void:
	_origem = position
	_t = randf() * TAU


func _process(delta: float) -> void:
	_t += delta * velocidade
	position = _origem + Vector2(cos(_t) * raio, sin(_t * 1.7) * raio * 0.45)
	position.y += sin(_t * 6.0) * 6.0
	modulate.a = 0.75 + sin(_t * 4.3) * 0.25
