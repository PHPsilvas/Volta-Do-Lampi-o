
extends Control

# ==========================================
# CONFIGURAÇÕES GERAIS
# ==========================================

const GAME_SCENE = "res://Scenes/Levels/fase1_boss.tscn"

# Animações dos botões
const NORMAL_SCALE = Vector2(1.0, 1.0)
const HOVER_SCALE = Vector2(1.05, 1.05)
const PRESSED_SCALE = Vector2(0.97, 0.97)

const ANIMATION_DURATION = 0.15
const PRESS_DURATION = 0.08

# Transições entre interfaces
const FADE_OUT_DURATION = 0.18
const FADE_IN_DURATION = 0.25

# Transição para o jogo
const GAME_TRANSITION_DURATION = 0.8

# Configurações sonoras
const MUSIC_FADE_VOLUME = -60.0
const HOVER_SOUND_INTERVAL = 0.08

# ==========================================
# REFERÊNCIAS AOS NÓS
# ==========================================

# Painéis
@onready var menu_container: CenterContainer = $MenuContainer
@onready var controls_panel: PanelContainer = $ControlsPanel
@onready var credits_panel: PanelContainer = $CreditsPanel

# Elementos visuais
@onready var lampiao_art: TextureRect = $LampiaoArt
@onready var title_art: TextureRect = $MenuContainer/VBoxContainer/Title
@onready var subtitle: Label = $MenuContainer/VBoxContainer/Subtitle

# Botões principais
@onready var play_button: Button = $MenuContainer/VBoxContainer/PlayButton
@onready var controls_button: Button = $MenuContainer/VBoxContainer/ControlsButton
@onready var credits_button: Button = $MenuContainer/VBoxContainer/CreditsButton
@onready var exit_button: Button = $MenuContainer/VBoxContainer/ExitButton

# Botões de retorno
@onready var controls_back_button: Button = $ControlsPanel/MarginContainer/VBoxContainer/BackButton
@onready var credits_back_button: Button = $CreditsPanel/MarginContainer/VBoxContainer/BackButton

# Áudio
@onready var background_music: AudioStreamPlayer = $BackgroundMusic
@onready var hover_sound: AudioStreamPlayer = $HoverSound
@onready var click_sound: AudioStreamPlayer = $ClickSound
@onready var back_sound: AudioStreamPlayer = $BackSound

# Controle das animações
var button_tweens: Dictionary = {}

var intro_running: bool = false
var transition_running: bool = false
var game_starting: bool = false

# Controle dos efeitos sonoros
var last_hover_sound_time: float = -1.0


# ==========================================
# INICIALIZAÇÃO
# ==========================================

func _ready() -> void:

	# Conectar os botões principais
	play_button.pressed.connect(_on_play_pressed)
	controls_button.pressed.connect(_on_controls_pressed)
	credits_button.pressed.connect(_on_credits_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

	# Conectar os botões de retorno
	controls_back_button.pressed.connect(_on_back_pressed)
	credits_back_button.pressed.connect(_on_back_pressed)

	# Configurar os seis botões
	for button in _get_all_buttons():
		_setup_button_animation(button)

	# Garantir a reprodução da música
	if background_music.stream != null:
		if not background_music.playing:
			background_music.play()

	_show_main_menu()
	_play_intro_animation()


func _get_all_buttons() -> Array[Button]:

	var buttons: Array[Button] = [
		play_button,
		controls_button,
		credits_button,
		exit_button,
		controls_back_button,
		credits_back_button
	]

	return buttons


func _get_main_buttons() -> Array[Button]:

	var buttons: Array[Button] = [
		play_button,
		controls_button,
		credits_button,
		exit_button
	]

	return buttons


func _input_locked() -> bool:

	return intro_running or transition_running or game_starting


# ==========================================
# EFEITOS SONOROS
# ==========================================

func _play_hover_sound() -> void:

	if _input_locked():
		return

	if hover_sound.stream == null:
		return

	# Evitar sons duplicados em intervalos muito curtos
	var current_time: float = Time.get_ticks_msec() / 1000.0

	if current_time - last_hover_sound_time < HOVER_SOUND_INTERVAL:
		return

	last_hover_sound_time = current_time

	# Pequena variação no tom
	hover_sound.pitch_scale = randf_range(0.95, 1.05)

	hover_sound.play()


func _play_click_sound() -> void:

	if click_sound.stream == null:
		return

	click_sound.pitch_scale = randf_range(0.97, 1.03)

	click_sound.play()


func _play_back_sound() -> void:

	if back_sound.stream == null:
		return

	back_sound.pitch_scale = randf_range(0.97, 1.03)

	back_sound.play()


func _on_button_selected(button: Button) -> void:

	if _input_locked():
		return

	if button.disabled or not button.is_visible_in_tree():
		return

	_play_hover_sound()

	_update_button_animation(button)


# ==========================================
# ANIMAÇÕES DOS BOTÕES
# ==========================================

func _setup_button_animation(button: Button) -> void:

	button.pivot_offset = button.size / 2.0

	button.resized.connect(
		func():
			button.pivot_offset = button.size / 2.0
	)

	# Eventos do mouse
	button.mouse_entered.connect(
		_on_button_selected.bind(button)
	)

	button.mouse_exited.connect(
		_update_button_animation.bind(button)
	)

	# Eventos do teclado
	button.focus_entered.connect(
		_on_button_selected.bind(button)
	)

	button.focus_exited.connect(
		_update_button_animation.bind(button)
	)

	# Eventos de clique
	button.button_down.connect(
		_on_button_down.bind(button)
	)

	button.button_up.connect(
		_update_button_animation.bind(button)
	)


func _stop_button_tween(button: Button) -> void:

	if button_tweens.has(button):

		var previous_tween: Tween = button_tweens[button]

		if previous_tween.is_valid():
			previous_tween.kill()

		button_tweens.erase(button)


func _animate_button(
	button: Button,
	target_scale: Vector2,
	duration: float
) -> void:

	_stop_button_tween(button)

	button.pivot_offset = button.size / 2.0

	var tween: Tween = create_tween()

	button_tweens[button] = tween

	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)

	tween.tween_property(
		button,
		"scale",
		target_scale,
		duration
	)


func _update_button_animation(button: Button) -> void:

	if _input_locked():
		return

	if not button.is_visible_in_tree() or button.disabled:

		_animate_button(
			button,
			NORMAL_SCALE,
			ANIMATION_DURATION
		)

	elif button.is_pressed():

		_animate_button(
			button,
			PRESSED_SCALE,
			PRESS_DURATION
		)

	elif button.is_hovered() or button.has_focus():

		_animate_button(
			button,
			HOVER_SCALE,
			ANIMATION_DURATION
		)

	else:

		_animate_button(
			button,
			NORMAL_SCALE,
			ANIMATION_DURATION
		)


func _on_button_down(button: Button) -> void:

	if _input_locked() or button.disabled:
		return

	_animate_button(
		button,
		PRESSED_SCALE,
		PRESS_DURATION
	)


func _reset_button_animations() -> void:

	for button in _get_all_buttons():

		_stop_button_tween(button)

		button.release_focus()

		button.scale = NORMAL_SCALE


# ==========================================
# ANIMAÇÃO DE ENTRADA
# ==========================================

func _play_intro_animation() -> void:

	intro_running = true

	modulate.a = 0.0

	lampiao_art.modulate.a = 0.0
	title_art.modulate.a = 0.0
	subtitle.modulate.a = 0.0

	var buttons: Array[Button] = _get_main_buttons()

	_reset_button_animations()

	for button in buttons:

		button.modulate.a = 0.0
		button.disabled = true

	var tween: Tween = create_tween()

	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)

	# Cenário
	tween.tween_property(
		self,
		"modulate:a",
		1.0,
		0.9
	)

	# Lampião
	tween.tween_property(
		lampiao_art,
		"modulate:a",
		1.0,
		0.75
	).set_delay(0.2)

	# Logotipo
	tween.tween_property(
		title_art,
		"modulate:a",
		1.0,
		0.6
	).set_delay(0.45)

	# Subtítulo
	tween.tween_property(
		subtitle,
		"modulate:a",
		1.0,
		0.6
	).set_delay(0.55)

	# Aparecimento sequencial dos botões
	for i in range(buttons.size()):

		tween.tween_property(
			buttons[i],
			"modulate:a",
			1.0,
			0.35
		).set_delay(0.7 + i * 0.1)

	await tween.finished

	for button in buttons:
		button.disabled = false

	# Definir foco sem reproduzir som
	play_button.grab_focus()

	intro_running = false

	for button in buttons:
		_update_button_animation(button)


# ==========================================
# TRANSIÇÕES ENTRE INTERFACES
# ==========================================

func _transition_to(
	target_panel: Control,
	target_button: Button
) -> void:

	if _input_locked():
		return

	transition_running = true

	_reset_button_animations()

	for button in _get_all_buttons():
		button.disabled = true

	# Identificar painel atualmente visível
	var current_panel: Control = menu_container

	if controls_panel.visible:
		current_panel = controls_panel

	elif credits_panel.visible:
		current_panel = credits_panel

	# Fade Out
	var fade_out: Tween = create_tween()

	fade_out.set_parallel(true)
	fade_out.set_trans(Tween.TRANS_SINE)
	fade_out.set_ease(Tween.EASE_IN_OUT)

	fade_out.tween_property(
		current_panel,
		"modulate:a",
		0.0,
		FADE_OUT_DURATION
	)

	# Ocultar Lampião suavemente
	if lampiao_art.visible and target_panel != menu_container:

		fade_out.tween_property(
			lampiao_art,
			"modulate:a",
			0.0,
			FADE_OUT_DURATION
		)

	await fade_out.finished

	# Ocultar todas as interfaces
	menu_container.hide()
	controls_panel.hide()
	credits_panel.hide()
	lampiao_art.hide()

	# Restaurar transparência
	menu_container.modulate.a = 1.0
	controls_panel.modulate.a = 1.0
	credits_panel.modulate.a = 1.0

	# Preparar destino
	target_panel.modulate.a = 0.0
	target_panel.show()

	# Fade In
	var fade_in: Tween = create_tween()

	fade_in.set_parallel(true)
	fade_in.set_trans(Tween.TRANS_SINE)
	fade_in.set_ease(Tween.EASE_IN_OUT)

	fade_in.tween_property(
		target_panel,
		"modulate:a",
		1.0,
		FADE_IN_DURATION
	)

	# Restaurar Lampião ao voltar
	if target_panel == menu_container:

		lampiao_art.modulate.a = 0.0
		lampiao_art.show()

		fade_in.tween_property(
			lampiao_art,
			"modulate:a",
			1.0,
			FADE_IN_DURATION
		)

	await fade_in.finished

	for button in _get_all_buttons():
		button.disabled = false

	# Selecionar botão sem som adicional
	target_button.grab_focus()

	transition_running = false

	for button in _get_all_buttons():
		_update_button_animation(button)


# ==========================================
# NAVEGAÇÃO ENTRE PAINÉIS
# ==========================================

func _show_main_menu() -> void:

	menu_container.show()
	lampiao_art.show()

	controls_panel.hide()
	credits_panel.hide()


func _on_play_pressed() -> void:

	if _input_locked():
		return

	# Som de confirmação
	_play_click_sound()

	game_starting = true

	_reset_button_animations()

	for button in _get_all_buttons():
		button.disabled = true

	# Guardar o volume original
	var original_music_volume: float = background_music.volume_db

	# Transição visual e sonora simultânea
	var tween: Tween = create_tween()

	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	# Desaparecimento da interface
	tween.tween_property(
		self,
		"modulate:a",
		0.0,
		GAME_TRANSITION_DURATION
	)

	# Redução gradual da música
	tween.tween_property(
		background_music,
		"volume_db",
		MUSIC_FADE_VOLUME,
		GAME_TRANSITION_DURATION
	)

	await tween.finished

	# Carregar a primeira fase
	var result: Error = get_tree().change_scene_to_file(GAME_SCENE)

	# Recuperar o menu caso a cena não carregue
	if result != OK:

		push_error(
			"Não foi possível carregar a cena: " + GAME_SCENE
		)

		modulate.a = 1.0

		background_music.volume_db = original_music_volume

		game_starting = false

		for button in _get_all_buttons():
			button.disabled = false

		play_button.grab_focus()

		_update_button_animation(play_button)


func _on_controls_pressed() -> void:

	if _input_locked():
		return

	_play_click_sound()

	_transition_to(
		controls_panel,
		controls_back_button
	)


func _on_credits_pressed() -> void:

	if _input_locked():
		return

	_play_click_sound()

	_transition_to(
		credits_panel,
		credits_back_button
	)


func _on_back_pressed() -> void:

	if _input_locked():
		return

	_play_back_sound()

	_transition_to(
		menu_container,
		play_button
	)


func _on_exit_pressed() -> void:

	if _input_locked():
		return

	_play_click_sound()

	game_starting = true

	_reset_button_animations()

	for button in _get_all_buttons():
		button.disabled = true

	# Pequeno Fade Out antes de encerrar
	var tween: Tween = create_tween()

	tween.set_parallel(true)
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_IN_OUT)

	tween.tween_property(
		self,
		"modulate:a",
		0.0,
		0.35
	)

	tween.tween_property(
		background_music,
		"volume_db",
		MUSIC_FADE_VOLUME,
		0.35
	)

	await tween.finished

	get_tree().quit()


# ==========================================
# ENTRADAS DO TECLADO
# ==========================================

func _unhandled_input(event: InputEvent) -> void:

	if _input_locked():
		return

	if event.is_action_pressed("ui_cancel"):

		if controls_panel.visible or credits_panel.visible:

			_on_back_pressed()

			get_viewport().set_input_as_handled()
