class_name Encourado
extends Boss
## "O Encourado": vampiro cangaceiro, boss tutorial da primeira fase.
##
## A IA é uma máquina de estados simples:
## INATIVO -> PERSEGUIR -> TELEGRAFAR -> ATACAR -> RECUPERAR -> PERSEGUIR ...
## Na fase 2 ele saca a PEIXEIRA e também avança para golpear:
## PERSEGUIR -> PREPARAR_FACA -> AVANCO (1 ou 2 vezes) -> RECUPERAR
## Ao morrer, a peixeira cai no chão (a fase cria o item para o Lampião pegar).
## Todo ataque é avisado (telegrafado) e seguido de uma janela em que o boss
## fica parado: é aí que o jogador aprende a contra-atacar.
## O que é comum a todos os bosses (vida, fases, morte, avisos) está em Boss.

enum Estado { INATIVO, PERSEGUIR, TELEGRAFAR, ATACAR, RECUPERAR, PREPARAR_FACA, AVANCO, MORTO }

@export_group("Movimento")
@export var velocidade_movimento: float = 130.0
@export var aceleracao: float = 600.0
## Distância que o boss tenta manter do jogador.
@export var distancia_preferida: float = 380.0
## Abaixo desta distância o boss recua.
@export var distancia_minima: float = 220.0
@export var tolerancia_distancia: float = 60.0
## Peso do movimento lateral (andar em volta do jogador).
@export_range(0.0, 1.0) var forca_strafe: float = 0.6
## Intervalo (mín, máx) em segundos para trocar o lado do strafe.
@export var intervalo_troca_strafe: Vector2 = Vector2(1.5, 3.0)

@export_group("Combate")
@export var cena_projetil: PackedScene
@export var padroes_ataque: Array[BossAttackPattern] = []
## Ataques extras liberados na fase 2.
@export var padroes_fase_2: Array[BossAttackPattern] = []
## Tempo perseguindo antes de cada ataque.
@export var cooldown_ataque: float = 2.0
## Aviso antes do tiro (o boss pisca e mostra "!").
@export var tempo_telegrafo: float = 0.7
## Janela parada após atacar, para o jogador punir.
@export var tempo_vulneravel: float = 1.6
## Limite de projéteis do boss na tela ao mesmo tempo.
@export var max_projeteis_ativos: int = 5

@export_group("Peixeira (fase 2)")
## Chance de escolher o avanço com a peixeira em vez de atirar (fase 2).
@export_range(0.0, 1.0) var chance_facada: float = 0.55
## Só avança se o jogador estiver mais perto que isso.
@export var distancia_facada: float = 560.0
## Aviso antes do avanço (linha vermelha mostrando o caminho).
@export var tempo_preparar_facada: float = 0.6
@export var velocidade_avanco: float = 1150.0
@export var duracao_avanco: float = 0.36
@export var raio_golpe: float = 78.0
## O golpe de peixeira dói mais que o tiro.
@export var multiplicador_dano_faca: float = 1.6
## Chance de emendar um segundo avanço logo depois do primeiro.
@export_range(0.0, 1.0) var chance_avanco_duplo: float = 0.4

const TEXTURA_PEIXEIRA := preload("res://Assets/Itens/peixeira.png")
## Centro do corpo (onde fica o golpe e de onde sai a linha de aviso).
const CENTRO_CORPO := Vector2(4, -72)

@onready var muzzle: Marker2D = $Visual/Muzzle

var peixeira: Sprite2D
var _linha_facada: Line2D
var _golpe: Hitbox
var _stats_faca: Stats
var _direcao_avanco: Vector2 = Vector2.RIGHT
var _avancos_restantes: int = 0

var estado: Estado = Estado.INATIVO
var tempo_ate_ataque: float = 0.0
var tempo_ate_troca_strafe: float = 0.0
var sentido_strafe: float = 1.0
var ataque_atual: BossAttackPattern


func _ready() -> void:
	super()
	_sortear_strafe()
	# Peixeira na mão (aparece na fase 2). Filha do Visual: vira junto com ele.
	peixeira = Sprite2D.new()
	peixeira.texture = TEXTURA_PEIXEIRA
	peixeira.scale = Vector2(4, 4)
	peixeira.position = Vector2(-34, -60)
	peixeira.rotation = deg_to_rad(-30)
	peixeira.visible = false
	visual.add_child(peixeira)
	_linha_facada = Line2D.new()
	_linha_facada.width = 16.0
	_linha_facada.default_color = Color(0.9, 0.1, 0.05, 0.0)
	_linha_facada.visible = false
	add_child(_linha_facada)
	# O golpe usa uma cópia dos Stats com mais ataque
	_stats_faca = stats.duplicate()
	_stats_faca.base_ataque = stats.base_ataque * multiplicador_dano_faca
	_stats_faca.faction = Stats.Factions.BOSS


func _ao_mudar_fase(nova_fase: int) -> void:
	if nova_fase < 2:
		return
	_stats_faca.recalculate_stats()
	peixeira.visible = true
	_texto_flutuante("SACOU A PEIXEIRA!", Color(0.95, 0.3, 0.2))
	pediu_tremor.emit(8.0)
	var t := create_tween()
	t.tween_property(peixeira, "self_modulate", Color(3, 3, 3), 0.08)
	t.tween_property(peixeira, "self_modulate", Color.WHITE, 0.3)


func _texto_flutuante(texto: String, cor: Color) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_font_size_override("font_size", 30)
	l.position = alerta.position + Vector2(-110, -10)
	add_child(l)
	var t := create_tween().set_parallel()
	t.tween_property(l, "position:y", l.position.y - 60.0, 1.4)
	t.tween_property(l, "modulate:a", 0.0, 1.4).set_delay(0.6)
	t.chain().tween_callback(l.queue_free)


func _ao_iniciar_luta() -> void:
	tempo_ate_ataque = cooldown_ataque * 0.5
	_mudar_estado(Estado.PERSEGUIR)


func _processar_estado(delta: float) -> void:
	match estado:
		Estado.PERSEGUIR:
			_processar_perseguir(delta)
		Estado.TELEGRAFAR:
			_frear(delta, aceleracao * 2.0)
			_olhar_para_alvo()
			if tempo_estado >= tempo_telegrafo:
				_mudar_estado(Estado.ATACAR)
		Estado.ATACAR:
			_frear(delta, aceleracao * 2.0)
		Estado.RECUPERAR:
			_frear(delta, aceleracao * 2.0)
			if tempo_estado >= tempo_vulneravel:
				_mudar_estado(Estado.PERSEGUIR)
		Estado.PREPARAR_FACA:
			_frear(delta, aceleracao * 3.0)
			_atualizar_linha_facada()
			if tempo_estado >= tempo_preparar_facada:
				_mudar_estado(Estado.AVANCO)
		Estado.AVANCO:
			velocity = _direcao_avanco * velocidade_avanco
			# Bateu em parede/obstáculo ou acabou o fôlego: para
			if tempo_estado >= duracao_avanco or (tempo_estado > 0.05 and get_slide_collision_count() > 0):
				_fim_do_avanco()


func _depois_de_mover(_delta: float) -> void:
	_atualizar_animacao_movimento()


#------------------------------------------------------------------
#                      ESTADOS
#-----------------------------------------------------------------

func _mudar_estado(novo: Estado) -> void:
	estado = novo
	tempo_estado = 0.0
	match novo:
		Estado.PERSEGUIR:
			tempo_ate_ataque = maxf(tempo_ate_ataque, cooldown_ataque)
		Estado.TELEGRAFAR:
			ataque_atual = _escolher_ataque(_padroes_disponiveis()) as BossAttackPattern
			_iniciar_telegrafo()
			sprite.speed_scale = 1.0
			sprite.play(&"mirar")
		Estado.ATACAR:
			_parar_telegrafo()
			_executar_ataque(ataque_atual)
		Estado.PREPARAR_FACA:
			# Mira uma vez e trava a direção: o jogador tem tempo de sair da linha
			_direcao_avanco = _direcao_ate_alvo(global_position + CENTRO_CORPO)
			_olhar_para_direcao(_direcao_avanco)
			_iniciar_telegrafo()
			sprite.speed_scale = 1.0
			sprite.play(&"parado")
			_linha_facada.visible = true
			peixeira.rotation = deg_to_rad(-70)
		Estado.AVANCO:
			_parar_telegrafo()
			_linha_facada.visible = false
			_avancos_restantes -= 1
			peixeira.rotation = deg_to_rad(10)
			sprite.play(&"andar")
			sprite.speed_scale = 2.5
			_criar_golpe()
			_efeito_corte()
		Estado.RECUPERAR:
			_remover_golpe()
			_linha_facada.visible = false
			peixeira.rotation = deg_to_rad(-30)
			# Visual levemente "cansado" para indicar a janela de punição
			visual.modulate = Color(0.75, 0.75, 0.9)
			# Se ainda estiver no meio do tiro, baixa a arma quando ele terminar
			if sprite.animation != &"atirar" or not sprite.is_playing():
				sprite.play(&"baixar")


func _processar_perseguir(delta: float) -> void:
	var para_alvo := alvo.global_position - global_position
	var distancia := para_alvo.length()
	var dir := para_alvo / maxf(distancia, 0.001)
	visual.modulate = Color.WHITE

	# Componente radial: aproxima, mantém ou recua
	var radial := 0.0
	if distancia > distancia_preferida + tolerancia_distancia:
		radial = 1.0
	elif distancia < distancia_minima:
		radial = -1.0
	elif distancia < distancia_preferida - tolerancia_distancia:
		radial = -0.5

	# Componente lateral: anda em volta do jogador
	tempo_ate_troca_strafe -= delta
	if tempo_ate_troca_strafe <= 0.0:
		_sortear_strafe()
	var lateral := dir.orthogonal() * sentido_strafe * forca_strafe

	var movimento := (dir * radial + lateral).normalized()
	velocity = velocity.move_toward(movimento * velocidade_movimento, aceleracao * delta)
	_olhar_para_alvo()

	# Bateu em algo: troca o lado do strafe
	if get_slide_collision_count() > 0:
		sentido_strafe *= -1.0
		tempo_ate_troca_strafe = intervalo_troca_strafe.x

	tempo_ate_ataque -= delta
	if tempo_ate_ataque <= 0.0 and distancia <= distancia_preferida * 2.0:
		tempo_ate_ataque = cooldown_ataque
		if fase >= 2 and distancia <= distancia_facada and randf() < chance_facada:
			_avancos_restantes = 2 if randf() < chance_avanco_duplo else 1
			_mudar_estado(Estado.PREPARAR_FACA)
		else:
			_mudar_estado(Estado.TELEGRAFAR)


#------------------------------------------------------------------
#                      PEIXEIRA
#-----------------------------------------------------------------

func _fim_do_avanco() -> void:
	_remover_golpe()
	velocity = velocity * 0.2
	if _avancos_restantes > 0 and not morto:
		_mudar_estado(Estado.PREPARAR_FACA)
	else:
		_mudar_estado(Estado.RECUPERAR)


func _atualizar_linha_facada() -> void:
	var inicio := CENTRO_CORPO
	var fim := inicio + _direcao_avanco * velocidade_avanco * duracao_avanco
	_linha_facada.points = PackedVector2Array([inicio, fim])
	# Pisca cada vez mais forte até o avanço
	var p := clampf(tempo_estado / tempo_preparar_facada, 0.0, 1.0)
	var pisca := 0.5 + 0.5 * sin(tempo_estado * 30.0)
	_linha_facada.default_color = Color(1.0, 0.15, 0.05, 0.3 + 0.6 * p * pisca)


func _criar_golpe() -> void:
	_remover_golpe()
	var forma := CircleShape2D.new()
	forma.radius = raio_golpe
	# HitLog novo: cada avanço acerta o jogador no máximo uma vez
	_golpe = Hitbox.new(_stats_faca, 0.0, forma, HitLog.new(), false)
	_golpe.position = CENTRO_CORPO
	add_child(_golpe)


func _remover_golpe() -> void:
	if _golpe and is_instance_valid(_golpe):
		_golpe.queue_free()
	_golpe = null


## Rastro branco do corte acompanhando o avanço.
func _efeito_corte() -> void:
	var corte := Line2D.new()
	corte.width = 14.0
	corte.default_color = Color(1, 0.95, 0.9, 0.8)
	corte.begin_cap_mode = Line2D.LINE_CAP_ROUND
	corte.end_cap_mode = Line2D.LINE_CAP_ROUND
	var lado := _direcao_avanco.orthogonal()
	var pts := PackedVector2Array()
	for i in 7:
		var a := lerpf(-1.0, 1.0, i / 6.0)
		pts.append(CENTRO_CORPO + _direcao_avanco * (60.0 - absf(a) * 30.0) + lado * a * 70.0)
	corte.points = pts
	add_child(corte)
	var t := create_tween()
	t.tween_property(corte, "modulate:a", 0.0, 0.3)
	t.tween_callback(corte.queue_free)


func _sortear_strafe() -> void:
	sentido_strafe = 1.0 if randf() < 0.5 else -1.0
	tempo_ate_troca_strafe = randf_range(intervalo_troca_strafe.x, intervalo_troca_strafe.y)


#------------------------------------------------------------------
#                      ATAQUES
#-----------------------------------------------------------------

func _padroes_disponiveis() -> Array:
	var lista: Array = padroes_ataque.duplicate()
	if fase >= 2:
		lista.append_array(padroes_fase_2)
	return lista


func _executar_ataque(padrao: BossAttackPattern) -> void:
	if padrao == null:
		_mudar_estado(Estado.RECUPERAR)
		return
	await _disparar_padrao(padrao, cena_projetil, muzzle, null, max_projeteis_ativos)
	if estado == Estado.ATACAR and not morto:
		_mudar_estado(Estado.RECUPERAR)


func _pode_continuar_disparo() -> bool:
	return not morto and estado == Estado.ATACAR


func _ao_disparar_rajada(_padrao: BossAttackPattern) -> void:
	# Cada rajada reinicia a animação de tiro (clarão, recuo e fumaça)
	sprite.speed_scale = 1.0
	sprite.stop()
	sprite.play(&"atirar")


func _ao_morrer() -> void:
	estado = Estado.MORTO
	_remover_golpe()
	_linha_facada.visible = false
	# A peixeira cai no chão: quem cria o item é a fase
	peixeira.visible = false


## Onde a peixeira cai quando ele morre (posição global).
func posicao_da_peixeira() -> Vector2:
	return global_position + Vector2(0, -20)


#------------------------------------------------------------------
#                      ANIMAÇÃO
#-----------------------------------------------------------------

## Parado/andar só valem fora dos ataques; os outros estados controlam a
## animação ao entrar no estado e em _ao_terminar_animacao.
func _atualizar_animacao_movimento() -> void:
	if estado != Estado.PERSEGUIR:
		return
	var rapidez := velocity.length()
	# Histerese: evita alternar andar/parado quando ele só muda de lado
	var limite := 6.0 if sprite.animation == &"andar" else 20.0
	if rapidez > limite:
		_tocar(&"andar")
		sprite.speed_scale = clampf(rapidez / velocidade_movimento, 0.5, 1.3)
	else:
		_tocar(&"parado")
		sprite.speed_scale = 1.0


func _ao_terminar_animacao() -> void:
	match sprite.animation:
		&"atirar":
			if estado == Estado.RECUPERAR:
				sprite.play(&"baixar")
			# Entre rajadas, segura a pose de mira (último quadro)
		&"baixar":
			if estado == Estado.RECUPERAR:
				sprite.play(&"parado")
