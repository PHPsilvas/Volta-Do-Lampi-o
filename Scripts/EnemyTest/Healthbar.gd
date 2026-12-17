extends ProgressBar



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if owner.get("stats"):
		owner.stats.vida_mudou.connect(_on_health_changed)
		_on_health_changed(owner.stats.vida, owner.stats.vida_maxima_atual)
		

func _on_health_changed(_value: int, _max_value: int) -> void:
	max_value = _max_value
	value = _value
