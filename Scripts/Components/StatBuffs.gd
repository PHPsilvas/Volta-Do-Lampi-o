extends Resource
class_name  StatBuff

enum TipoBuff {
	MULT,
	ADD
}

@export var stat: Stats.StatusMelhoraveis
@export var quant_buff: float
@export var tipo_buff: TipoBuff

func _init_(_stat: Stats.StatusMelhoraveis = Stats.StatusMelhoraveis.VIDA_MAXIMA, _quanti_buff: float = 1.0, _tipo_buff: StatBuff.TipoBuff = TipoBuff.MULT) ->void:
	stat = _stat
	tipo_buff = _tipo_buff
	quant_buff = _quanti_buff
