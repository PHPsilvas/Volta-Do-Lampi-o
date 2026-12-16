extends CharacterBody2D

@export var stats:Stats


func _ready() -> void:
	stats.vida_zerada.connect(_on_vida_zerada)
	

func _on_vida_zerada() -> void:
	queue_free()
