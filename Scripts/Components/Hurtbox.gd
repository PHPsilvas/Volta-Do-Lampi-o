@icon ("res://Assets/hurtbox.svg")
class_name Hurtbox extends Area2D

@onready var owner_stats: Stats = owner.stats


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	monitoring = false
	
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	
	match owner_stats.faction:
		Stats.Factions.PLAYER:
			CollisionPresetsAPI.set_node_preset(self, CollisionPresets.PlayerHurtbox)
		Stats.Factions.BOSS:
			CollisionPresetsAPI.set_node_preset(self, CollisionPresets.EnemyHurtbox)


func has_hit(damage: int,aparar: bool):
	# Bosses podem ficar imunes (ex.: Boitatá blindado): o golpe é ignorado
	if owner.get("invulneravel") == true:
		if owner.has_method("dano_bloqueado"):
			owner.dano_bloqueado(damage)
		if owner.has_method("aparado") and aparar:
			owner.aparado()
		return
	owner_stats.vida -= damage
	
