class_name PlayerHealthBar
extends CanvasLayer
## Barra de vida do jogador no canto superior esquerdo da tela, no estilo soulslike.
## Fica visível desde o início e atualiza automaticamente conforme a vida muda.

@export var jogador: Player
@export var nome_jogador: String = "Lampião"
@export var cor_vida: Color = Color(0.62, 0.08, 0.06)

@onready var painel: Control = $Painel
@onready var nome_label: Label = $Painel/Nome
@onready var barra: ProgressBar = $Painel/Barra

var _estilo_vida: StyleBoxFlat
var _jogador_vinculado: Player


func _ready() -> void:
	painel.visible = true
	nome_label.text = nome_jogador.to_upper()
	# Cópia própria do estilo, para mudar a cor sem afetar outras barras
	_estilo_vida = (barra.get_theme_stylebox("fill") as StyleBoxFlat).duplicate()
	_estilo_vida.bg_color = cor_vida
	barra.add_theme_stylebox_override("fill", _estilo_vida)
	if jogador:
		vincular(jogador)
	else:
		_tentar_vincular_automatico.call_deferred()


func _tentar_vincular_automatico() -> void:
	if _jogador_vinculado != null:
		return
	var alvo := get_parent() as Player
	if alvo == null:
		alvo = get_tree().get_first_node_in_group("jogador") as Player
	if alvo:
		vincular(alvo)


func vincular(_jogador: Player) -> void:
	if _jogador == null or _jogador.stats == null:
		return
	if is_instance_valid(_jogador_vinculado) and _jogador_vinculado.stats != null:
		if _jogador_vinculado.stats.vida_mudou.is_connected(_on_vida_mudou):
			_jogador_vinculado.stats.vida_mudou.disconnect(_on_vida_mudou)
	jogador = _jogador
	_jogador_vinculado = _jogador
	nome_label.text = nome_jogador.to_upper()
	if not jogador.stats.vida_mudou.is_connected(_on_vida_mudou):
		jogador.stats.vida_mudou.connect(_on_vida_mudou)
	barra.max_value = jogador.stats.vida_maxima_atual
	barra.value = jogador.stats.vida


func _on_vida_mudou(vida: float, vida_maxima: float) -> void:
	barra.max_value = vida_maxima
	barra.value = vida
