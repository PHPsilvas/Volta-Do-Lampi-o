extends CharacterBody2D

@export var stats:Stats
var tween: Tween

func _ready() -> void:
	stats.vida_zerada.connect(_on_vida_zerada)
	stats.vida_mudou.connect(_on_dano_recebido)
	

func _on_vida_zerada() -> void:
	reset_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2(0.1,0.1),0.4)
	tween.tween_callback(queue_free)
	

func reset_tween() -> void:
	if tween:
		tween.kill()
		
	tween = create_tween()

func _on_dano_recebido(_value: int, _max_value: int) -> void:
	
	reset_tween()
	
	self.scale = Vector2(1.35, 0.65)
	self.modulate = Color.RED
	
	tween.set_parallel(true)
	
	
	tween.tween_property(self, "scale", Vector2.ONE, 0.35)\
		.set_trans(Tween.TRANS_ELASTIC)\
		.set_ease(Tween.EASE_OUT)
	
	tween.tween_property(self, "modulate", Color.WHITE, 0.15)\
		.set_trans(Tween.TRANS_QUAD)\
		.set_ease(Tween.EASE_OUT)
	
