class_name Boss
extends CharacterBody2D
## Base comum a todos os bosses.
##
## Cuida do que não muda de um boss para outro: ativação da luta, fases por
## vida, invulnerabilidade, aviso visual dos ataques, clarão de dano, sorteio
## de ataques, disparo de projéteis, morte e sinais para a fase e a interface.
##
## Cada boss herda desta classe, tem o próprio enum de estados e implementa:
##   _processar_estado(delta)  -> lógica por quadro durante a luta
##   _ao_iniciar_luta()        -> estado inicial ao começar a luta
## e, se precisar: _depois_de_mover, _ao_mudar_fase, _ao_morrer,
## _ao_terminar_animacao, _ao_disparar_rajada, _pode_continuar_disparo.
##
## Cena esperada (nomes dos nós):
##   Visual (Node2D, é espelhado para virar)
##     AnimatedSprite2D (com as animações; "parado" é obrigatória)
##   Hurtbox, CollisionShape2D, Alerta (Label com "!")

signal luta_iniciada
signal fase_mudou(fase: int)
signal boss_derrotado
signal vulnerabilidade_mudou(vulneravel: bool)
## Pedido de tremor de câmera (a arena decide se e como tremer).
signal pediu_tremor(intensidade: float)

@export var nome_boss: String = "Boss"
## Vida (base_vida_maxima) e dano do ataque principal (base_ataque).
@export var stats: Stats
## Alvo do boss. Se vazio, usa o primeiro nó do grupo "jogador".
@export var alvo: Node2D
## Enquanto verdadeiro, o boss não perde vida (a Hurtbox ignora o dano).
@export var invulneravel: bool = false: set = set_invulneravel

@export_group("Ativação")
## A luta começa quando o jogador chega a esta distância.
@export var raio_ativacao: float = 650.0

@export_group("Fases")
## Fração da vida em que a fase 2 começa.
@export_range(0.0, 1.0) var limiar_fase_2: float = 0.5

@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = $Visual/AnimatedSprite2D
@onready var alerta: Label = $Alerta
@onready var hurtbox: Hurtbox = $Hurtbox

var fase: int = 1
var luta_ativa: bool = false
var morto: bool = false
## Tempo no estado atual. As subclasses zeram ao trocar de estado.
var tempo_estado: float = 0.0
var ultimo_ataque: BossAtaque
var projeteis_ativos: Array = []
## Outros perigos (rastros de fogo etc.); não contam no limite de projéteis.
var perigos_ativos: Array = []

var _vida_anterior: float = -1.0
var _tween_piscar: Tween
var _ultimo_aviso_imune: float = -1.0


func _ready() -> void:
	add_to_group("boss")
	stats.faction = Stats.Factions.BOSS
	stats.vida_mudou.connect(_on_vida_mudou)
	stats.vida_zerada.connect(_on_vida_zerada)
	alerta.visible = false
	sprite.animation_finished.connect(_ao_terminar_animacao)
	sprite.play(&"parado")
	if alvo == null:
		alvo = get_tree().get_first_node_in_group("jogador") as Node2D


func _physics_process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		alvo = get_tree().get_first_node_in_group("jogador") as Node2D
		if alvo == null:
			return

	tempo_estado += delta
	if morto:
		velocity = Vector2.ZERO
	elif not luta_ativa:
		velocity = Vector2.ZERO
		_tocar(&"parado")
		if global_position.distance_to(alvo.global_position) <= raio_ativacao:
			iniciar_luta()
	else:
		_processar_estado(delta)

	move_and_slide()
	if luta_ativa and not morto:
		_depois_de_mover(delta)


## Pode ser chamada pela fase (ex.: ao fechar a porta da arena).
func iniciar_luta() -> void:
	if luta_ativa or morto:
		return
	luta_ativa = true
	_ao_iniciar_luta()
	luta_iniciada.emit()


func set_invulneravel(valor: bool) -> void:
	if invulneravel == valor:
		return
	invulneravel = valor
	vulnerabilidade_mudou.emit(not valor)


#------------------------------------------------------------------
#                      PONTOS DE EXTENSÃO
#-----------------------------------------------------------------

func _processar_estado(_delta: float) -> void:
	pass


func _depois_de_mover(_delta: float) -> void:
	pass


func _ao_iniciar_luta() -> void:
	pass


func _ao_mudar_fase(_nova_fase: int) -> void:
	pass


func _ao_morrer() -> void:
	pass


func _ao_terminar_animacao() -> void:
	pass


## Chamado a cada rajada de _disparar_padrao (ex.: tocar a animação de tiro).
func _ao_disparar_rajada(_padrao: BossAttackPattern) -> void:
	pass


## _disparar_padrao para no meio se isto devolver falso.
func _pode_continuar_disparo() -> bool:
	return not morto


#------------------------------------------------------------------
#                      UTILITÁRIOS DE MOVIMENTO
#-----------------------------------------------------------------

func _frear(delta: float, desaceleracao: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, desaceleracao * delta)


func _olhar_para_alvo() -> void:
	if alvo:
		_olhar_para_direcao(alvo.global_position - global_position)


func _olhar_para_direcao(direcao: Vector2) -> void:
	if absf(direcao.x) < 0.01:
		return
	visual.scale.x = -absf(visual.scale.x) if direcao.x < 0.0 else absf(visual.scale.x)


func _direcao_ate_alvo(de: Vector2) -> Vector2:
	if alvo == null:
		return Vector2.DOWN
	var dir := alvo.global_position - de
	return dir.normalized() if dir.length() > 0.001 else Vector2.DOWN


#------------------------------------------------------------------
#                      ATAQUES
#-----------------------------------------------------------------

## Sorteio por peso, evitando repetir o mesmo ataque duas vezes seguidas.
func _escolher_ataque(candidatos: Array) -> BossAtaque:
	var lista := candidatos.filter(func(a): return a != null)
	if lista.size() > 1 and ultimo_ataque in lista:
		lista.erase(ultimo_ataque)
	if lista.is_empty():
		return null

	var total := 0.0
	for a in lista:
		total += maxf(a.peso, 0.0)
	var sorteio := randf() * total
	var escolhido: BossAtaque = lista.back()
	for a in lista:
		sorteio -= maxf(a.peso, 0.0)
		if sorteio <= 0.0:
			escolhido = a
			break
	ultimo_ataque = escolhido
	return escolhido


## Dispara todas as rajadas de um padrão a partir de 'origem'.
## É assíncrona: use await se precisar esperar o fim.
func _disparar_padrao(padrao: BossAttackPattern, cena: PackedScene, origem: Node2D,
		stats_projetil: Stats = null, maximo_ativos: int = 8) -> void:
	if padrao == null:
		return
	var direcao_base := _direcao_ate_alvo(origem.global_position)
	for i in padrao.rajadas:
		if not _pode_continuar_disparo():
			return
		if padrao.mirar_cada_rajada or i == 0:
			direcao_base = _direcao_ate_alvo(origem.global_position)
		var qtd := padrao.quantidade_por_rajada
		var abertura := deg_to_rad(padrao.angulo_leque)
		for j in qtd:
			var angulo := 0.0
			if qtd > 1:
				angulo = lerpf(-abertura / 2.0, abertura / 2.0, float(j) / float(qtd - 1))
			_disparar_projetil(cena, origem.global_position, direcao_base.rotated(angulo),
				padrao.velocidade_projetil, stats_projetil, maximo_ativos)
		_ao_disparar_rajada(padrao)
		if i < padrao.rajadas - 1:
			await get_tree().create_timer(padrao.intervalo_rajadas, false).timeout


func _disparar_projetil(cena: PackedScene, posicao: Vector2, direcao: Vector2,
		velocidade: float, stats_projetil: Stats = null, maximo_ativos: int = 8) -> Node2D:
	if cena == null:
		push_warning("%s: cena de projétil não configurada" % nome_boss)
		return null
	projeteis_ativos = projeteis_ativos.filter(func(p): return is_instance_valid(p))
	if projeteis_ativos.size() >= maximo_ativos:
		return null

	var projetil := cena.instantiate() as Node2D
	if projetil.has_method("configurar"):
		projetil.call("configurar", stats_projetil if stats_projetil else stats, direcao, velocidade)
	# Adiciona à fase, não ao boss, para o projétil não seguir o movimento dele
	get_parent().add_child(projetil)
	projetil.global_position = posicao
	projeteis_ativos.append(projetil)
	return projetil


## Registra algo que deve sumir quando o boss morrer (projéteis, rastros...).
func _registrar_perigo(no: Node) -> void:
	perigos_ativos = perigos_ativos.filter(func(p): return is_instance_valid(p))
	perigos_ativos.append(no)


func _limpar_perigos() -> void:
	for p in projeteis_ativos + perigos_ativos:
		if is_instance_valid(p):
			p.queue_free()
	projeteis_ativos.clear()
	perigos_ativos.clear()


#------------------------------------------------------------------
#                      ANIMAÇÃO E FEEDBACK VISUAL
#-----------------------------------------------------------------

func _tocar(anim: StringName, alvo_sprite: AnimatedSprite2D = null) -> void:
	var s := alvo_sprite if alvo_sprite else sprite
	if s.animation != anim or not s.is_playing():
		s.play(anim)


## Aviso de ataque: o boss pisca em vermelho e mostra "!".
func _iniciar_telegrafo() -> void:
	alerta.visible = true
	if _tween_piscar:
		_tween_piscar.kill()
	_tween_piscar = create_tween().set_loops()
	_tween_piscar.tween_property(visual, "modulate", Color(1.6, 0.4, 0.4), 0.12)
	_tween_piscar.tween_property(visual, "modulate", Color.WHITE, 0.12)


func _parar_telegrafo() -> void:
	alerta.visible = false
	if _tween_piscar:
		_tween_piscar.kill()
		_tween_piscar = null
	visual.modulate = Color.WHITE


func _piscar_dano() -> void:
	var tween := create_tween()
	tween.tween_property(sprite, "self_modulate", Color(3, 3, 3), 0.05)
	tween.tween_property(sprite, "self_modulate", Color.WHITE, 0.1)


## Chamado pela Hurtbox quando um golpe acerta o boss invulnerável.
func dano_bloqueado(_dano: float) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if agora - _ultimo_aviso_imune < 0.2:
		return
	_ultimo_aviso_imune = agora

	# Faísca branca no sprite e texto "IMUNE" subindo
	var tween := create_tween()
	tween.tween_property(sprite, "self_modulate", Color(1.8, 1.8, 2.2), 0.04)
	tween.tween_property(sprite, "self_modulate", Color.WHITE, 0.08)

	var texto := Label.new()
	texto.text = "IMUNE"
	texto.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
	texto.add_theme_color_override("font_outline_color", Color.BLACK)
	texto.add_theme_constant_override("outline_size", 6)
	texto.add_theme_font_size_override("font_size", 22)
	texto.position = alerta.position + Vector2(randf_range(-30, 10), 30)
	add_child(texto)
	var sobe := create_tween().set_parallel()
	sobe.tween_property(texto, "position:y", texto.position.y - 40.0, 0.6)
	sobe.tween_property(texto, "modulate:a", 0.0, 0.6)
	sobe.chain().tween_callback(texto.queue_free)


#------------------------------------------------------------------
#                      VIDA
#-----------------------------------------------------------------

func _on_vida_mudou(vida_atual: float, vida_maxima: float) -> void:
	if _vida_anterior >= 0.0 and vida_atual < _vida_anterior and not morto:
		_piscar_dano()
		if not luta_ativa:
			iniciar_luta() # levou dano antes de ver o jogador
	_vida_anterior = vida_atual

	if fase == 1 and vida_maxima > 0.0 and vida_atual > 0.0 and vida_atual / vida_maxima <= limiar_fase_2:
		fase = 2
		_ao_mudar_fase(fase)
		fase_mudou.emit(fase)


func _on_vida_zerada() -> void:
	if morto:
		return
	morto = true
	_parar_telegrafo()
	sprite.pause()
	hurtbox.set_deferred("monitorable", false)
	$CollisionShape2D.set_deferred("disabled", true)
	# A vitória não deve ser seguida de dano
	_limpar_perigos()
	_ao_morrer()
	boss_derrotado.emit()

	var tween := create_tween()
	tween.tween_property(visual, "modulate", Color(1, 0.2, 0.2, 0.0), 1.2)
	tween.tween_callback(queue_free)
