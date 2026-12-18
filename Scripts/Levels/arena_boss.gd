class_name ArenaBoss
extends Node2D
## Script genérico de arena de boss (usado pelas fases 1 e 2).
##  - Cartão de abertura (título, lugar, boss e lenda) até o jogador apertar
##    uma tecla; ao reiniciar depois de morrer, ele não aparece de novo.
##  - Reinicia a luta quando o jogador morre; pausa com ESC; música da luta.
##  - Quando o boss morre: "INIMIGO ABATIDO". Se o boss deixa a peixeira
##    (Fase 1), ela cai no chão e a fase só termina depois que o Lampião a
##    pega (com um cartão explicando a arma). Depois passa para proxima_cena.
##  - Treme a câmera quando o boss pede.

signal fase_concluida

@export var jogador: Player
@export var boss: Boss
## Câmera a tremer. Opcional.
@export var camera: Camera2D
@export var tempo_para_reiniciar: float = 2.0
## Se o Lampião já começa a fase com a peixeira (golpe + aparo).
@export var jogador_comeca_com_peixeira: bool = true

@export_group("Abertura")
## Ex.: "FASE 1". Se vazio, a fase começa sem cartão de abertura.
@export var titulo: String = ""
## Nome do lugar, ex.: "A Encruzilhada".
@export var lugar: String = ""
## Um trecho curto da história, mostrado na abertura.
@export_multiline var lenda: String = ""

@export_group("Peixeira")
## O boss deixa a peixeira cair ao morrer e o Lampião precisa pegá-la.
@export var boss_deixa_peixeira: bool = false
@export var titulo_peixeira: String = "PEIXEIRA DO ENCOURADO"
@export_multiline var texto_peixeira: String = ""
@export_multiline var controles_peixeira: String = ""

@export_group("Escuridão")
## Quando o boss entra na fase 2, as velas e lamparinas do mapa se apagam
## uma a uma e só sobram a luz do Lampião e os olhos do boss.
@export var apagar_luzes_na_fase_2: bool = false
@export var cor_escuridao: Color = Color(0.09, 0.09, 0.15)

@export_group("Saída depois da vitória")
## Depois da vitória o jogador anda até ponto_saida (seguindo uma fumaça que
## vem de cima) em vez de a fase escurecer sozinha.
@export var seguir_fumaca: bool = false
@export var ponto_saida: Vector2 = Vector2(832, 40)
@export var raio_saida: float = 130.0
## Camada de tiles da porteira que se abre e as células a apagar.
@export var porteira: TileMapLayer
@export var celulas_porteira: Array[Vector2i] = []
## Frase mostrada quando a fumaça aparece.
@export var texto_fumaca: String = "Um forte cheiro de fumaça paira no ar..."

@export_group("Próxima fase")
## Cena carregada depois que o boss é derrotado.
@export_file("*.tscn") var proxima_cena: String = ""
## Espera depois do "INIMIGO ABATIDO" antes de trocar de fase.
@export var tempo_ate_proxima: float = 3.0

const FONTE := preload("res://Assets/Menu/Fonts/PixelifySans-VariableFont_wght.ttf")
const MENU_PRINCIPAL := "res://Scenes/Menu/main_menu.tscn"
const COR_TITULO := Color(0.85, 0.65, 0.35)
const COR_GRANDE := Color(0.96, 0.86, 0.62)
const COR_BOSS := Color(0.78, 0.16, 0.1)
const COR_TEXTO := Color(0.82, 0.78, 0.7)
const COR_DICA := Color(0.7, 0.64, 0.56, 0.9)

## Guarda a última fase que já mostrou a abertura, para não repetir o
## cartão inteiro quando a fase reinicia depois de o jogador morrer.
static var _abertura_vista: String = ""


## Faz as aberturas aparecerem de novo (nova partida).
static func resetar_aberturas() -> void:
	_abertura_vista = ""


@onready var mensagem: Label = $Mensagens/Texto
@onready var boss_fight_sound: AudioStreamPlayer = get_node_or_null("BossFightSound")

var _terminou: bool = false
var _tween_tremor: Tween
var _cortina: ColorRect
var _cartao: VBoxContainer
var _cartao_aceita_tecla: bool = false
var _tecla_no_cartao: bool = false
var _pausa: MenuPausa
var _peixeira_pega: bool = false
var _ambiente: AmbienteHistoria
var _luzes_apagadas: Array = [] # [luz, energia original]
var _cor_noite: Color
var _noite: CanvasModulate


func _ready() -> void:
	mensagem.visible = false
	if jogador:
		jogador.tem_peixeira = jogador_comeca_com_peixeira
		jogador.stats.vida_zerada.connect(_on_jogador_morreu)
	if boss:
		boss.luta_iniciada.connect(_on_luta_iniciada)
		boss.boss_derrotado.connect(_on_boss_derrotado)
		boss.pediu_tremor.connect(tremer_camera)
		boss.fase_mudou.connect(_on_boss_mudou_fase)
	if boss_fight_sound and boss_fight_sound.stream is AudioStreamOggVorbis:
		boss_fight_sound.stream.loop = true
	_pausa = MenuPausa.new()
	add_child(_pausa)
	_pausa.reiniciar_pedido.connect(func(): get_tree().reload_current_scene())
	_pausa.menu_pedido.connect(_voltar_ao_menu)
	_ambiente = AmbienteHistoria.new()
	add_child(_ambiente)
	_criar_cortina()
	_abrir_fase()


func _voltar_ao_menu() -> void:
	# Na próxima partida as aberturas aparecem de novo
	resetar_aberturas()
	get_tree().change_scene_to_file(MENU_PRINCIPAL)


func _parar_musica(duracao: float) -> void:
	if boss_fight_sound == null or not boss_fight_sound.playing:
		return
	var t := create_tween()
	t.tween_property(boss_fight_sound, "volume_db", -40.0, duracao)
	t.tween_callback(boss_fight_sound.stop)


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


#------------------------------------------------------------------
#                      ABERTURA E TRANSIÇÕES
#------------------------------------------------------------------

func _abrir_fase() -> void:
	_congelar(true)
	var primeira_vez := titulo != "" and _abertura_vista != scene_file_path
	if primeira_vez:
		_abertura_vista = scene_file_path
		var linhas := [[titulo, 30, COR_TITULO], [lugar, 72, COR_GRANDE]]
		if boss:
			linhas.append([boss.nome_boss.to_upper(), 36, COR_BOSS])
		await _mostrar_cartao(linhas, lenda, "pressione qualquer tecla para começar")
	var clarear := create_tween()
	clarear.tween_property(_cortina, "color:a", 0.0, 0.7 if primeira_vez else 0.4)
	await clarear.finished
	_cortina.visible = false
	_congelar(false)
	_pausa.habilitado = true


## Mostra um cartão sobre a cortina e espera uma tecla.
## linhas: lista de [texto, tamanho, cor] mostradas em cima do texto corrido.
func _mostrar_cartao(linhas: Array, texto: String, dica: String) -> void:
	for filho in _cartao.get_children():
		filho.queue_free()
	for l in linhas:
		_rotulo(l[0], l[1], l[2])
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 18)
	_cartao.add_child(espaco)
	if texto != "":
		var corpo := _rotulo(texto, 26, COR_TEXTO)
		corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		corpo.custom_minimum_size = Vector2(960, 0)
		corpo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_rotulo(dica, 20, COR_DICA)

	_cartao.visible = true
	_cartao.modulate.a = 0.0
	_ambiente.tocar()
	_tecla_no_cartao = false
	_cartao_aceita_tecla = false
	var entrar := create_tween()
	entrar.tween_interval(0.3)
	entrar.tween_property(_cartao, "modulate:a", 1.0, 0.8)
	await entrar.finished
	_cartao_aceita_tecla = true
	while not _tecla_no_cartao:
		await get_tree().process_frame
	_cartao_aceita_tecla = false
	_ambiente.parar(0.8)
	var sair := create_tween()
	sair.tween_property(_cartao, "modulate:a", 0.0, 0.4)
	await sair.finished
	_cartao.visible = false


func _input(event: InputEvent) -> void:
	if not _cartao_aceita_tecla or not event.is_pressed():
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		_tecla_no_cartao = true
		get_viewport().set_input_as_handled()


func _ir_para_proxima_fase() -> void:
	if proxima_cena == "":
		return
	_pausa.habilitado = false
	await get_tree().create_timer(tempo_ate_proxima).timeout
	await _escurecer(1.0)
	get_tree().change_scene_to_file(proxima_cena)


func _escurecer(duracao: float) -> void:
	_cortina.visible = true
	var escurecer := create_tween()
	escurecer.tween_property(_cortina, "color:a", 1.0, duracao)
	await escurecer.finished


func _congelar(congelar: bool) -> void:
	if jogador:
		jogador.set_physics_process(not congelar)
		if congelar:
			jogador.velocity = Vector2.ZERO
	if boss and is_instance_valid(boss):
		boss.set_physics_process(not congelar)


func _criar_cortina() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 50
	add_child(camada)

	_cortina = ColorRect.new()
	_cortina.color = Color(0.02, 0.01, 0.01, 1.0)
	_cortina.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_cortina)

	_cartao = VBoxContainer.new()
	_cartao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cartao.alignment = BoxContainer.ALIGNMENT_CENTER
	_cartao.add_theme_constant_override("separation", 14)
	_cartao.visible = false
	camada.add_child(_cartao)


func _rotulo(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", FONTE)
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	_cartao.add_child(l)
	return l


#------------------------------------------------------------------
#                      FIM DA LUTA
#------------------------------------------------------------------

#------------------------------------------------------------------
#                      ESCURIDÃO
#------------------------------------------------------------------

func _on_boss_mudou_fase(nova_fase: int) -> void:
	if nova_fase >= 2 and apagar_luzes_na_fase_2 and not _terminou:
		_apagar_luzes()


func _apagar_luzes() -> void:
	var mapa := get_node_or_null("Mapa")
	if mapa == null:
		return
	var achados := mapa.find_children("*", "CanvasModulate", true, false)
	if achados.size() > 0:
		_noite = achados[0]
		_cor_noite = _noite.color
		create_tween().tween_property(_noite, "color", cor_escuridao, 1.8)
	# As luzes do mapa se apagam uma a uma, das mais perto do boss às mais longe
	var luzes: Array = mapa.find_children("*", "PointLight2D", true, false)
	luzes.sort_custom(func(a, b):
		return a.global_position.distance_to(boss.global_position) < b.global_position.distance_to(boss.global_position))
	var atraso := 0.0
	for luz in luzes:
		_luzes_apagadas.append([luz, luz.energy])
		luz.set_process(false) # para de tremular
		var t := create_tween()
		t.tween_interval(atraso)
		t.tween_property(luz, "energy", 0.0, 0.25)
		atraso += 0.12
	# O lampião do jogador fica um pouco mais forte (senão não dá para jogar)
	var luz_jogador := jogador.get_node_or_null("LuzLampiao") as PointLight2D
	if luz_jogador:
		create_tween().tween_property(luz_jogador, "texture_scale", 1.9, 1.5)
		create_tween().tween_property(luz_jogador, "energy", 0.95, 1.5)
	if boss.has_method("olhos_no_escuro"):
		boss.olhos_no_escuro(true)
	tremer_camera(5.0)
	# Vento e a coruja ao longe por baixo da música
	_ambiente.tocar(2.0, -12.0)


func _acender_luzes() -> void:
	if _luzes_apagadas.is_empty():
		return
	if _noite:
		create_tween().tween_property(_noite, "color", _cor_noite, 2.5)
	var atraso := 0.3
	for par in _luzes_apagadas:
		var luz: PointLight2D = par[0]
		if not is_instance_valid(luz):
			continue
		var t := create_tween()
		t.tween_interval(atraso)
		t.tween_property(luz, "energy", par[1], 0.4)
		t.tween_callback(luz.set_process.bind(true))
		atraso += 0.08
	_luzes_apagadas.clear()
	_ambiente.parar(2.0)


func _on_jogador_morreu() -> void:
	if _terminou:
		return
	_terminou = true
	_pausa.habilitado = false
	_parar_musica(1.0)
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
	_parar_musica(2.5)
	# As velas voltam a acender quando a assombração cai
	_acender_luzes()
	fase_concluida.emit()
	if boss_deixa_peixeira:
		_largar_peixeira()
	else:
		_ir_para_proxima_fase()


#------------------------------------------------------------------
#                      PEIXEIRA DO ENCOURADO
#------------------------------------------------------------------

func _largar_peixeira() -> void:
	var pos: Vector2 = boss.global_position
	if boss.has_method("posicao_da_peixeira"):
		pos = boss.posicao_da_peixeira()
	var item := PeixeiraItem.new()
	item.global_position = pos
	item.pega.connect(func(): _peixeira_pega = true)
	add_child(item)
	await get_tree().create_timer(1.6).timeout
	if not _peixeira_pega:
		_mostrar("PEGUE A PEIXEIRA", Color(0.95, 0.55, 0.4))
	while not _peixeira_pega:
		await get_tree().process_frame
	_pausa.habilitado = false
	jogador.tem_peixeira = true
	_congelar(true)
	tremer_camera(6.0)
	await get_tree().create_timer(0.7).timeout
	create_tween().tween_property(mensagem, "modulate:a", 0.0, 0.3)
	# Escurece só até a metade: o cartão aparece por cima do mapa
	_cortina.visible = true
	_cortina.color.a = 0.0
	var t := create_tween()
	t.tween_property(_cortina, "color:a", 0.85, 0.6)
	await t.finished
	var corpo := texto_peixeira
	if controles_peixeira != "":
		corpo += "\n\n" + controles_peixeira
	await _mostrar_cartao([[titulo_peixeira, 56, COR_GRANDE]], corpo, "pressione qualquer tecla para seguir")
	if seguir_fumaca:
		await _seguir_fumaca()
	else:
		await _escurecer(0.6)
	if proxima_cena != "":
		get_tree().change_scene_to_file(proxima_cena)


#------------------------------------------------------------------
#                      SEGUIR A FUMAÇA
#------------------------------------------------------------------

## A porteira se abre, uma fumaça desce do norte e o Lampião anda até a
## saída. Quando chega lá, a fase escurece.
func _seguir_fumaca() -> void:
	_criar_fumaca()
	if porteira:
		for c in celulas_porteira:
			porteira.erase_cell(c)
	var clarear := create_tween()
	clarear.tween_property(_cortina, "color:a", 0.0, 0.6)
	await clarear.finished
	_cortina.visible = false
	_congelar(false)
	_pausa.habilitado = true
	_mostrar(texto_fumaca, Color(0.86, 0.82, 0.74), 40)
	get_tree().create_timer(4.5).timeout.connect(func():
		create_tween().tween_property(mensagem, "modulate:a", 0.0, 1.2))
	while jogador.global_position.distance_to(ponto_saida) > raio_saida:
		await get_tree().physics_frame
	_pausa.habilitado = false
	_congelar(true)
	await _escurecer(1.0)


func _criar_fumaca() -> void:
	var raiz := Node2D.new()
	raiz.name = "FumacaDoNorte"
	raiz.z_index = 4
	add_child(raiz)

	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var bolha := GradientTexture2D.new()
	bolha.gradient = grad
	bolha.fill = GradientTexture2D.FILL_RADIAL
	bolha.fill_from = Vector2(0.5, 0.5)
	bolha.fill_to = Vector2(1.0, 0.5)
	bolha.width = 64
	bolha.height = 64

	var rampa := Gradient.new()
	rampa.offsets = PackedFloat32Array([0.0, 0.2, 0.7, 1.0])
	# Fumaça escura: aparece bem sobre a estrada de terra clara
	rampa.colors = PackedColorArray([Color(0.2, 0.18, 0.18, 0.0), Color(0.24, 0.22, 0.22, 0.85),
		Color(0.3, 0.28, 0.28, 0.6), Color(0.35, 0.33, 0.33, 0.0)])

	# Coluna de fumaça na borda de cima (o fogo está lá para o norte)
	var coluna := CPUParticles2D.new()
	coluna.texture = bolha
	coluna.position = ponto_saida + Vector2(0, -30)
	coluna.amount = 60
	coluna.lifetime = 5.0
	coluna.preprocess = 5.0
	coluna.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	coluna.emission_rect_extents = Vector2(110, 20)
	coluna.direction = Vector2(0.3, -1)
	coluna.spread = 25.0
	coluna.gravity = Vector2(12, -6)
	coluna.initial_velocity_min = 10.0
	coluna.initial_velocity_max = 30.0
	coluna.scale_amount_min = 3.0
	coluna.scale_amount_max = 6.0
	coluna.color_ramp = rampa
	raiz.add_child(coluna)

	# Fiapos que descem pela estrada até o jogador, mostrando o caminho
	var fiapos := CPUParticles2D.new()
	fiapos.texture = bolha
	fiapos.position = ponto_saida + Vector2(0, 40)
	fiapos.amount = 45
	fiapos.lifetime = 9.0
	fiapos.preprocess = 9.0
	fiapos.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fiapos.emission_rect_extents = Vector2(60, 10)
	fiapos.direction = Vector2(0, 1)
	fiapos.spread = 8.0
	fiapos.gravity = Vector2.ZERO
	fiapos.initial_velocity_min = 70.0
	fiapos.initial_velocity_max = 110.0
	fiapos.scale_amount_min = 1.6
	fiapos.scale_amount_max = 3.0
	fiapos.color_ramp = rampa
	raiz.add_child(fiapos)

	# Brilho alaranjado lá longe: o campo pegando fogo
	var luz := PointLight2D.new()
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	luz.texture = tex
	luz.position = ponto_saida + Vector2(0, -40)
	luz.color = Color(1.0, 0.45, 0.15)
	luz.energy = 0.0
	luz.texture_scale = 5.0
	raiz.add_child(luz)
	create_tween().tween_property(luz, "energy", 1.1, 2.0)


func _mostrar(texto: String, cor: Color, tamanho: int = 64) -> void:
	mensagem.text = texto
	mensagem.add_theme_color_override("font_color", cor)
	mensagem.add_theme_font_size_override("font_size", tamanho)
	mensagem.modulate.a = 0.0
	mensagem.visible = true
	create_tween().tween_property(mensagem, "modulate:a", 1.0, 0.6)
