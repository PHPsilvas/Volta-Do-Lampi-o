class_name Hitbox extends Area2D

var attacker_stats: Stats
var hitbox_lifetime: float
var shape: Shape2D
var hit_log: HitLog
var is_aparar: bool

signal has_hit

func _init(_attacker_stats: Stats, _hitbox_lifetime: float, _shape:Shape2D, _hit_log: HitLog, _is_aparar: bool) -> void:
	attacker_stats = _attacker_stats
	hitbox_lifetime = _hitbox_lifetime
	shape = _shape
	hit_log = _hit_log
	is_aparar = _is_aparar
	
	

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	
	monitorable = false
	area_entered.connect(_on_area_entered)
	
	if hitbox_lifetime > 0.0:
		var new_timer = Timer.new()
		add_child(new_timer)
		new_timer.timeout.connect(queue_free)
		new_timer.call_deferred("start", hitbox_lifetime)
		
	if shape:
		var collision_shape = CollisionShape2D.new()
		collision_shape.shape = shape
		add_child(collision_shape)
		
	
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	
	match attacker_stats.faction:
		Stats.Factions.PLAYER:
			CollisionPresetsAPI.set_node_preset(self, CollisionPresets.PlayerHitbox)
			
		Stats.Factions.BOSS:
			CollisionPresetsAPI.set_node_preset(self, CollisionPresets.EnemyHitbox)
			


func _on_area_entered(area: Area2D):
	if not area.has_method("has_hit"):
		return

	var hurtbox_owner = area.owner
	if hit_log:
		if hit_log.has_hit(hurtbox_owner):
			return
		hit_log.log_hit(hurtbox_owner)
	# A Hurtbox devolve false quando o golpe foi aparado (nada acertou).
	if area.has_hit(attacker_stats.ataque_atual, is_aparar, self):
		has_hit.emit()
