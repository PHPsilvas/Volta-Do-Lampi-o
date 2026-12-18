extends Resource
class_name Stats

const BASE_LEVEL_XP: float = 100.0

enum StatusMelhoraveis{
	VIDA_MAXIMA,
	DEFESA,
	ATAQUE
}

enum Factions{
	PLAYER,
	BOSS
}
 
const STAT_CURVES: Dictionary[StatusMelhoraveis,Curve] = {
	StatusMelhoraveis.VIDA_MAXIMA: preload("uid://bel7jfrfbblov"),
	StatusMelhoraveis.DEFESA: preload("uid://byfhxf3sdlog0"),
	StatusMelhoraveis.ATAQUE: preload("uid://h6se2e38xnme")
}

signal vida_zerada
signal vida_mudou(vida_atual: int, vida_maxima: int)


@export var faction: Factions = Factions.PLAYER


## Valores base (os que se editam no Inspetor / nos .tres dos bosses).
@export var base_vida_maxima: float = 100
@export var base_defesa: float = 10
@export var base_ataque: float = 10

## Valores em uso, recalculados a partir dos base_* + buffs.
var vida_maxima_atual: float = 100
var defesa_atual: float = 10
var ataque_atual: float = 10


var vida: float = 0.0: set = _on_health_set

var stat_buffs: Array[StatBuff]

func _init() -> void:
	setup_stats.call_deferred()
	
func setup_stats() -> void:
	recalculate_stats()
	vida = vida_maxima_atual
	
func recalculate_stats() -> void:
	# Sempre parte dos valores base, para que os buffs não se acumulem a cada recálculo
	vida_maxima_atual = base_vida_maxima
	defesa_atual = base_defesa
	ataque_atual = base_ataque

	var stat_multi: Dictionary = {}
	var stat_add: Dictionary = {}
	for buff in stat_buffs:
		var stat_name: String = StatusMelhoraveis.keys()[buff.stat].to_lower()
		match buff.tipo_buff:
			StatBuff.TipoBuff.ADD:
				if not stat_add.has(stat_name):
					stat_add[stat_name] = 0.0
				stat_add[stat_name] += buff.quant_buff
			StatBuff.TipoBuff.MULT:
				if not stat_multi.has(stat_name):
					stat_multi[stat_name] = 1.0
				stat_multi[stat_name] += buff.quant_buff
				if stat_multi[stat_name] < 0.0:
					stat_multi[stat_name] = 0.0
	
	
	
	for stat_name in stat_multi:
		var cur_property_name: String = str(stat_name + "_atual")
		set(cur_property_name, get(cur_property_name) * stat_multi[stat_name])
	for stat_name in stat_add:
		var cur_property_name: String = str(stat_name + "_atual")
		set(cur_property_name, get(cur_property_name) + stat_add[stat_name])
	
	if vida > vida_maxima_atual:
		vida = vida_maxima_atual
	

func add_buff(buff: StatBuff):
	stat_buffs.append(buff)
	recalculate_stats.call_deferred()

func remove_buff(buff: StatBuff) -> void:
	stat_buffs.erase(buff)
	recalculate_stats.call_deferred()
	
	
	
#region SETTERS
func _on_health_set(novo_valor: float) -> void:
	vida = clampf(novo_valor, 0, vida_maxima_atual)
	vida_mudou.emit(vida, vida_maxima_atual)
	if vida <= 0:
		vida_zerada.emit()
		
	
#endregion

	
	
