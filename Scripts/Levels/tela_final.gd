extends Control
## Tela mostrada depois da última fase. Qualquer tecla volta ao menu.

const MENU := "res://Scenes/Menu/main_menu.tscn"
const FONTE := preload("res://Assets/Menu/Fonts/PixelifySans-VariableFont_wght.ttf")

@export_multiline var texto: String = "O Encourado voltou pra cova, o Boitatá se recolheu ao brejo e, com o freio de ferro arrancado, a Mula sem Cabeça voltou a ser gente.\n\nMas quem mexeu com as almas dos finados ainda anda solto, e o sertão segue cheio de lendas acordadas.\n\nLampião ainda não encontrou o seu descanso."

var _pode_sair: bool = false


var _ambiente: AmbienteHistoria


func _ready() -> void:
	_ambiente = AmbienteHistoria.new()
	add_child(_ambiente)
	_ambiente.tocar(2.0)
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.02, 0.02)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.alignment = BoxContainer.ALIGNMENT_CENTER
	caixa.add_theme_constant_override("separation", 22)
	add_child(caixa)

	_rotulo(caixa, "FIM... POR ENQUANTO", 80, Color(0.96, 0.8, 0.45))
	var corpo := _rotulo(caixa, texto, 28, Color(0.85, 0.8, 0.72))
	corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	corpo.custom_minimum_size = Vector2(900, 0)
	corpo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var dica := _rotulo(caixa, "pressione qualquer tecla para voltar ao menu", 20, Color(0.6, 0.55, 0.5))

	modulate.a = 0.0
	dica.modulate.a = 0.0
	var t := create_tween()
	t.tween_property(self, "modulate:a", 1.0, 1.2)
	t.tween_interval(1.0)
	t.tween_property(dica, "modulate:a", 1.0, 0.6)
	t.tween_callback(func(): _pode_sair = true)


func _input(event: InputEvent) -> void:
	if not _pode_sair or not event.is_pressed():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		_pode_sair = false
		_ambiente.parar(0.6)
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.6)
		await t.finished
		# Numa nova partida as aberturas das fases aparecem de novo
		ArenaBoss.resetar_aberturas()
		get_tree().change_scene_to_file(MENU)


func _rotulo(pai: Node, txt: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FONTE)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	pai.add_child(l)
	return l
