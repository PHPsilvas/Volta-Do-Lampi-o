class_name MenuPausa
extends CanvasLayer
## Menu de pausa das fases. ESC (ui_cancel) abre e fecha.
## Criado pelo arena_boss.gd; só funciona enquanto `habilitado` for true
## (fica desligado no cartão de abertura e nas transições de fase).

signal reiniciar_pedido
signal menu_pedido

const FONTE := preload("res://Assets/Menu/Fonts/PixelifySans-VariableFont_wght.ttf")
const TEMA := preload("res://Assets/Menu/UI/menu_theme.tres")

var habilitado: bool = false

var _raiz: Control
var _primeiro_botao: Button


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar()
	_raiz.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if get_tree().paused and _raiz.visible:
			fechar()
			get_viewport().set_input_as_handled()
		elif habilitado and not get_tree().paused:
			abrir()
			get_viewport().set_input_as_handled()


func abrir() -> void:
	get_tree().paused = true
	_raiz.visible = true
	_primeiro_botao.grab_focus()


func fechar() -> void:
	_raiz.visible = false
	get_tree().paused = false


func _montar() -> void:
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.theme = TEMA
	add_child(_raiz)

	var fundo := ColorRect.new()
	fundo.color = Color(0.02, 0.01, 0.01, 0.72)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_raiz.add_child(fundo)

	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_CENTER)
	caixa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caixa.grow_vertical = Control.GROW_DIRECTION_BOTH
	caixa.custom_minimum_size = Vector2(380, 0)
	caixa.add_theme_constant_override("separation", 16)
	_raiz.add_child(caixa)

	var titulo := Label.new()
	titulo.text = "PAUSADO"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_override("font", FONTE)
	titulo.add_theme_font_size_override("font_size", 64)
	titulo.add_theme_color_override("font_color", Color(0.96, 0.8, 0.45))
	titulo.add_theme_color_override("font_outline_color", Color.BLACK)
	titulo.add_theme_constant_override("outline_size", 8)
	caixa.add_child(titulo)

	_primeiro_botao = _botao(caixa, "CONTINUAR", fechar)
	_botao(caixa, "REINICIAR FASE", func():
		fechar()
		reiniciar_pedido.emit())
	_botao(caixa, "VOLTAR AO MENU", func():
		fechar()
		menu_pedido.emit())


func _botao(pai: Node, texto: String, acao: Callable) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 56)
	b.add_theme_font_override("font", FONTE)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(acao)
	pai.add_child(b)
	return b
