extends Area2D

@export var stats: Stats
@export var shape: Shape2D
@export var speed: int
var hit_box: Hitbox


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	var hit_log = HitLog.new()
	hit_box = Hitbox.new(stats,20,shape,hit_log, false)
	hit_box.has_hit.connect(_has_hit)
	add_child(hit_box)
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	position += transform.x*speed*_delta
	pass

func _has_hit() -> void:
	
	queue_free()
