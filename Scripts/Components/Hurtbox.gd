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


## Recebe um golpe. Devolve true se o golpe "acertou" (mesmo sem tirar vida,
## como no boss blindado) e false se ele foi aparado pelo dono da Hurtbox.
## origem: o Hitbox que bateu (usado pelo aparo do jogador).
func has_hit(damage: float, aparar: bool = false, origem: Hitbox = null) -> bool:
	# O jogador pode aparar ataques marcados como aparáveis (investida do Boitatá)
	if owner.has_method("tentar_aparar") and owner.tentar_aparar(origem):
		return false
	# Bosses podem ficar imunes (ex.: Boitatá blindado): o golpe é ignorado
	if owner.get("invulneravel") == true:
		if owner.has_method("dano_bloqueado"):
			owner.dano_bloqueado(damage)
		if owner.has_method("aparado") and aparar:
			owner.aparado()
		return true
	# Alguns chefes levam dano extra em certos momentos (ex.: a Mula caída
	# com o freio exposto)
	var mult = owner.get("multiplicador_dano_recebido")
	if mult != null:
		damage *= float(mult)
	owner_stats.vida -= damage
	return true
