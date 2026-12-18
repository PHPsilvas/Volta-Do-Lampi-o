extends Sprite2D
## Anima um Sprite2D cuja textura é uma tira de quadros (hframes).
## Serve para decorações simples (velas, fogueiras), sem SpriteFrames.

@export var fps: float = 8.0

var _t: float


func _ready() -> void:
	# Começa num quadro aleatório para várias cópias não piscarem juntas.
	frame = randi() % maxi(hframes, 1)
	_t = randf()


func _process(delta: float) -> void:
	_t += delta * fps
	if _t >= 1.0:
		_t -= 1.0
		frame = (frame + 1) % hframes
