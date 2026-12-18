extends Control
## Introdução da história (antes da Fase 1).
## Qualquer tecla: completa o texto que está sendo escrito ou passa para o
## próximo quadro. ESC pula tudo.

const PROXIMA := "res://Scenes/Levels/fase1_boss.tscn"
const FONTE := preload("res://Assets/Menu/Fonts/PixelifySans-VariableFont_wght.ttf")
const CRUZ := preload("res://Assets/Levels/Fase1/objetos/cruz_chapeu.png")
const VELOCIDADE_ESCRITA := 38.0 # letras por segundo

## Cada quadro: texto e "clima" (vela acesa, apagada ou vermelha).
var quadros := [
	["Sertão nordestino.\n\nMuitos anos depois que a volante derrubou Lampião, a alma dele descansava em paz debaixo de uma cruz de beira de estrada.", "vela"],
	["Sem bala, sem fuga, sem pressa. Só o vento quente da caatinga e, de vez em quando, uma vela acesa por alguém que ainda lembrava dele.", "vela"],
	["Até que alguém mexeu com as almas dos finados.\n\nArrancaram cruzes, apagaram velas, rezaram tudo ao contrário.", "apagada"],
	["E os mortos acordaram enfurecidos.\n\nLampião... e com ele o Encourado, o Boitatá e tantas outras lendas do sertão.", "vermelha"],
	["Agora o sertão é um caos. E Lampião só conhece um jeito de voltar a dormir:\n\nir atrás de cada assombração. Ele vai caçar o seu descanso.", "vermelha"],
]

var _indice: int = -1
var _texto: Label
var _titulo: Label
var _dica: Label
var _cruz: TextureRect
var _vela: ColorRect
var _brilho: ColorRect
var _escrevendo: bool = false
var _letras: float = 0.0
var _saindo: bool = false
var _t: float = 0.0
var _ambiente: AmbienteHistoria


func _ready() -> void:
	ArenaBoss.resetar_aberturas()
	_ambiente = AmbienteHistoria.new()
	add_child(_ambiente)
	_ambiente.tocar(2.0)
	var fundo := ColorRect.new()
	fundo.color = Color(0.03, 0.02, 0.03)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	# Brilho da vela atrás da cruz
	_brilho = ColorRect.new()
	_brilho.set_anchors_preset(Control.PRESET_FULL_RECT)
	_brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = _shader_brilho()
	_brilho.material = mat
	add_child(_brilho)

	_cruz = TextureRect.new()
	_cruz.texture = CRUZ
	_cruz.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cruz.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cruz.custom_minimum_size = CRUZ.get_size() * 8
	_cruz.size = CRUZ.get_size() * 8
	_cruz.anchor_left = 0.5
	_cruz.anchor_right = 0.5
	_cruz.anchor_top = 0.07
	_cruz.anchor_bottom = 0.07
	_cruz.offset_left = -CRUZ.get_width() * 4
	_cruz.offset_right = CRUZ.get_width() * 4
	_cruz.offset_bottom = CRUZ.get_height() * 8
	add_child(_cruz)

	_texto = _label(30, Color(0.88, 0.82, 0.72))
	_texto.anchor_left = 0.0
	_texto.anchor_right = 1.0
	_texto.anchor_top = 0.47
	_texto.anchor_bottom = 0.9
	_texto.offset_left = 180
	_texto.offset_right = -180
	_texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.vertical_alignment = VERTICAL_ALIGNMENT_TOP

	_titulo = _label(96, Color(0.96, 0.8, 0.45))
	_titulo.text = "A VOLTA DO LAMPIÃO"
	_titulo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titulo.modulate.a = 0.0

	_dica = _label(18, Color(0.6, 0.55, 0.5, 0.8))
	_dica.text = "qualquer tecla — continuar     •     ESC — pular"
	_dica.anchor_left = 0.0
	_dica.anchor_right = 1.0
	_dica.anchor_top = 1.0
	_dica.anchor_bottom = 1.0
	_dica.offset_top = -56
	_dica.offset_bottom = -20

	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 1.0)
	_proximo()


func _process(delta: float) -> void:
	_t += delta
	if _escrevendo:
		_letras += delta * VELOCIDADE_ESCRITA
		_texto.visible_characters = int(_letras)
		if _texto.visible_characters >= _texto.get_total_character_count():
			_escrevendo = false
	var clima: String = quadros[clamp(_indice, 0, quadros.size() - 1)][1]
	var tremula := 0.85 + 0.15 * sin(_t * 9.0) * sin(_t * 3.7)
	var cor := Color(1.0, 0.7, 0.35) * tremula
	match clima:
		"apagada": cor = Color(0.3, 0.35, 0.5) * 0.6
		"vermelha": cor = Color(0.9, 0.15, 0.1) * (0.8 + 0.2 * sin(_t * 2.0))
	(_brilho.material as ShaderMaterial).set_shader_parameter("cor", cor)


func _input(event: InputEvent) -> void:
	if _saindo or not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		_sair()
	elif _escrevendo:
		_letras = _texto.get_total_character_count()
	elif _texto.modulate.a >= 1.0:
		_proximo()


func _proximo() -> void:
	_indice += 1
	if _indice >= quadros.size():
		_mostrar_titulo()
		return
	# Guarda o texto agora: o jogador pode apertar de novo durante a troca
	var proximo_texto: String = quadros[_indice][0]
	_escrevendo = false
	var t := create_tween()
	if _indice > 0:
		t.tween_property(_texto, "modulate:a", 0.0, 0.25)
	t.tween_callback(func():
		_texto.text = proximo_texto
		_texto.visible_characters = 0
		_texto.modulate.a = 1.0
		_letras = 0.0
		_escrevendo = true)


func _mostrar_titulo() -> void:
	_saindo = true
	var t := create_tween()
	t.tween_property(_texto, "modulate:a", 0.0, 0.4)
	t.parallel().tween_property(_dica, "modulate:a", 0.0, 0.4)
	t.parallel().tween_property(_cruz, "modulate:a", 0.25, 0.8)
	t.tween_property(_titulo, "modulate:a", 1.0, 1.2)
	t.tween_interval(1.8)
	t.tween_callback(_ambiente.parar.bind(1.0))
	t.tween_property(self, "modulate:a", 0.0, 1.0)
	t.tween_callback(func(): get_tree().change_scene_to_file(PROXIMA))


func _sair() -> void:
	_saindo = true
	_ambiente.parar(0.5)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.5)
	t.tween_callback(func(): get_tree().change_scene_to_file(PROXIMA))


func _label(tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FONTE)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	return l


func _shader_brilho() -> Shader:
	var s := Shader.new()
	s.code = """
shader_type canvas_item;
uniform vec4 cor : source_color = vec4(1.0, 0.7, 0.35, 1.0);
void fragment() {
	vec2 centro = vec2(0.5, 0.22);
	vec2 d = (UV - centro) * vec2(1.6, 1.0);
	float a = smoothstep(0.55, 0.0, length(d));
	COLOR = vec4(cor.rgb, a * 0.35);
}
"""
	return s
