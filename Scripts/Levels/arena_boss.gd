extends Node2D
## Script genérico de arena de boss (usado pelas fases 1 e 2).
## Reinicia a luta quando o jogador morre, mostra uma mensagem quando o boss
## é derrotado, transiciona para proxima_cena se configurada e treme a câmera
## quando o boss pede (ex.: investida na parede).

signal fase_concluida

@export var jogador: Player
@export var boss: Boss
## Câmera a tremer. Opcional.
@export var camera: Camera2D
@export var tempo_para_reiniciar: float = 2.0
## Cena carregada após derrotar o boss (vazio = permanece na cena atual).
@export_file("*.tscn") var proxima_cena: String = ""
@export var tempo_para_proxima_cena: float = 2.5
@export var duracao_fade: float = 0.8

@onready var mensagem: Label = $Mensagens/Texto
@onready var boss_fight_sound: AudioStreamPlayer = get_node_or_null("BossFightSound")

var _terminou: bool = false
var _tween_tremor: Tween
var _tela_fade: ColorRect
var _tween_fade: Tween


func _ready() -> void:
	mensagem.visible = false
	_criar_tela_fade()
	if jogador:
		jogador.stats.vida_zerada.connect(_on_jogador_morreu)
	if boss:
		boss.luta_iniciada.connect(_on_luta_iniciada)
		boss.boss_derrotado.connect(_on_boss_derrotado)
		boss.pediu_tremor.connect(tremer_camera)


func tremer_camera(intensidade: float) -> void:
	if camera == null:
		return
	if _tween_tremor:
		_tween_tremor.kill()
	_tween_tremor = create_tween()
	for i in 6:
		var forca := intensidade * (1.0 - i / 6.0)
		_tween_tremor.tween_property(camera, "offset", Vector2(randf_range(-forca, forca), randf_range(-forca, forca)), 0.04)
	_tween_tremor.tween_property(camera, "offset", Vector2.ZERO, 0.05)


func _on_luta_iniciada() -> void:
	if boss_fight_sound and boss_fight_sound.stream and not boss_fight_sound.playing:
		boss_fight_sound.play()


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
	if proxima_cena.is_empty():
		return
	await get_tree().create_timer(tempo_para_proxima_cena).timeout
	if not is_inside_tree():
		return
	_transicionar_para(proxima_cena)


func _criar_tela_fade() -> void:
	var camada := CanvasLayer.new()
	camada.name = "Transicao"
	camada.layer = 30
	add_child(camada)

	_tela_fade = ColorRect.new()
	_tela_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tela_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela_fade.color = Color(0.0, 0.0, 0.0, 1.0)
	camada.add_child(_tela_fade)

	if duracao_fade > 0.0:
		_tween_fade = create_tween()
		_tween_fade.set_trans(Tween.TRANS_SINE)
		_tween_fade.set_ease(Tween.EASE_OUT)
		_tween_fade.tween_property(_tela_fade, "color:a", 0.0, duracao_fade * 0.75)
		_tween_fade.tween_callback(func(): _tela_fade.visible = false)
	else:
		_tela_fade.color.a = 0.0
		_tela_fade.visible = false


func _transicionar_para(caminho_cena: String) -> void:
	if is_instance_valid(jogador):
		jogador.set_physics_process(false)
		jogador.velocity = Vector2.ZERO
	if _tween_fade and _tween_fade.is_valid():
		_tween_fade.kill()
	if duracao_fade > 0.0 and is_instance_valid(_tela_fade):
		_tela_fade.color = Color(0.0, 0.0, 0.0, 0.0)
		_tela_fade.visible = true
		_tween_fade = create_tween()
		_tween_fade.set_trans(Tween.TRANS_SINE)
		_tween_fade.set_ease(Tween.EASE_IN_OUT)
		_tween_fade.tween_property(_tela_fade, "color:a", 1.0, duracao_fade)
		await _tween_fade.finished
	if not is_inside_tree():
		return
	var erro := get_tree().change_scene_to_file(caminho_cena)
	if erro != OK:
		push_error("Não foi possível carregar a próxima cena: " + caminho_cena)
		if is_instance_valid(_tela_fade):
			_tela_fade.visible = false
		if is_instance_valid(jogador):
			jogador.set_physics_process(true)


func _mostrar(texto: String, cor: Color) -> void:
	mensagem.text = texto
	mensagem.add_theme_color_override("font_color", cor)
	mensagem.modulate.a = 0.0
	mensagem.visible = true
	create_tween().tween_property(mensagem, "modulate:a", 1.0, 0.6)
