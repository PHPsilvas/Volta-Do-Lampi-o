extends Node2D
## Arena do primeiro boss. Reinicia a luta quando o jogador morre e mostra
## uma mensagem quando o Encourado é derrotado.

signal fase_concluida

@export var jogador: Player
@export var boss: Encourado
@export var tempo_para_reiniciar: float = 2.0

@onready var mensagem: Label = $Mensagens/Texto

var _terminou: bool = false


func _ready() -> void:
	mensagem.visible = false
	if jogador:
		jogador.stats.vida_zerada.connect(_on_jogador_morreu)
	if boss:
		boss.boss_derrotado.connect(_on_boss_derrotado)


func _on_jogador_morreu() -> void:
	if _terminou:
		return
	_terminou = true
	_mostrar("VOCÊ MORREU", Color(0.75, 0.1, 0.08))
	jogador.set_physics_process(false)
	jogador.velocity = Vector2.ZERO
	await get_tree().create_timer(tempo_para_reiniciar).timeout
	get_tree().reload_current_scene()


func _on_boss_derrotado() -> void:
	if _terminou:
		return
	_terminou = true
	_mostrar("INIMIGO ABATIDO", Color(0.95, 0.8, 0.4))
	fase_concluida.emit()


func _mostrar(texto: String, cor: Color) -> void:
	mensagem.text = texto
	mensagem.add_theme_color_override("font_color", cor)
	mensagem.modulate.a = 0.0
	mensagem.visible = true
	create_tween().tween_property(mensagem, "modulate:a", 1.0, 0.6)
