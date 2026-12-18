extends PointLight2D
## Faz a luz tremer como chama de vela, lamparina ou fogueira.

## Quanto a energia varia para cima e para baixo.
@export var variacao: float = 0.25
## Velocidade da tremulação.
@export var velocidade: float = 9.0

var _energia_base: float
var _t: float


func _ready() -> void:
	_energia_base = energy
	_t = randf() * 100.0


func _process(delta: float) -> void:
	_t += delta * velocidade
	var ruido := sin(_t) * 0.5 + sin(_t * 2.37 + 1.3) * 0.3 + sin(_t * 5.1) * 0.2
	energy = _energia_base * (1.0 + ruido * variacao)
