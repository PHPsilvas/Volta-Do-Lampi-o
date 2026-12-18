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
@export_range(0.0, 1.0) var chance_facada: float = 0.45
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

const SOM_SACAR := preload("res://Sounds/sword.wav")
## Centro do corpo (onde fica o golpe e de onde sai a linha de aviso).
const CENTRO_CORPO := Vector2(4, -72)

@onready var muzzle: Marker2D = $Visual/Muzzle

## Na fase 2 ele anda com a peixeira na mão (bacamarte nas costas).
var com_peixeira: bool = false
var _tempo_sacando: float = 0.0
var _som_sacar: AudioStreamPlayer
var _linha_facada: Line2D
var _olhos: Node2D
const SEM_SOMBRA := preload("res://Scripts/Levels/material_sem_sombra.tres")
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
	_som_sacar = AudioStreamPlayer.new()
	_som_sacar.stream = SOM_SACAR
	_som_sacar.pitch_scale = 0.7
	_som_sacar.volume_db = -4.0
	add_child(_som_sacar)
	_linha_facada = Line2D.new()
	_linha_facada.width = 16.0
	_linha_facada.default_color = Color(0.9, 0.1, 0.05, 0.0)
	_linha_facada.visible = false
	# O aviso do avanço e o "!" aparecem mesmo com as luzes apagadas
	_linha_facada.material = SEM_SOMBRA
	alerta.material = SEM_SOMBRA
	add_child(_linha_facada)
	_criar_olhos()
	# O golpe usa uma cópia dos Stats com mais ataque
	_stats_faca = stats.duplicate()
	_stats_faca.base_ataque = stats.base_ataque * multiplicador_dano_faca
	_stats_faca.faction = Stats.Factions.BOSS


## Dois pontos vermelhos sobre os olhos do sprite, que ignoram a escuridão:
## com as luzes apagadas, é só isso que se vê dele de longe.
func _criar_olhos() -> void:
	_olhos = Node2D.new()
	_olhos.visible = false
	_olhos.material = SEM_SOMBRA
	visual.add_child(_olhos)
	# pixels (25,17) e (26,17) do quadro de 48 px, escalado 4x em (8, -84)
	for x in [12.0, 16.0]:
		var p := ColorRect.new()
		p.color = Color(1.0, 0.12, 0.08)
		p.position = Vector2(x, -112)
		p.size = Vector2(4, 4)
		p.use_parent_material = true
		_olhos.add_child(p)
	var brilho := PointLight2D.new()
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	brilho.texture = tex
	brilho.color = Color(1.0, 0.1, 0.05)
	brilho.energy = 0.9
	brilho.texture_scale = 0.9
	brilho.position = Vector2(16, -110)
	_olhos.add_child(brilho)


## Chamado pela fase quando as luzes se apagam (true) ou voltam (false).
func olhos_no_escuro(ligar: bool) -> void:
	_olhos.visible = ligar


func _process(_delta: float) -> void:
	# Os olhos acompanham o balanço do corpo (bob de 1 px) e piscam de vez em quando
	if _olhos and _olhos.visible:
		var quadro_baixo := sprite.frame % 4 >= 2 if sprite.animation in [&"parado", &"faca_parado"] else false
		_olhos.position.y = 4.0 if quadro_baixo else 0.0
		_olhos.modulate.a = 0.0 if fmod(Time.get_ticks_msec() / 1000.0, 3.7) < 0.12 else 1.0


func _ao_mudar_fase(nova_fase: int) -> void:
	if nova_fase < 2:
		return
	_stats_faca.recalculate_stats()
	com_peixeira = true
	# Se estiver só andando, para um instante para pendurar o bacamarte
	# nas costas e puxar a peixeira do cinto
	if estado == Estado.PERSEGUIR:
		_tempo_sacando = 0.45
		sprite.speed_scale = 1.0
		sprite.play(&"sacar")
	_som_sacar.play()


func _ao_iniciar_luta() -> void:
	tempo_ate_ataque = cooldown_ataque * 0.5
	_mudar_estado(Estado.PERSEGUIR)


func _sortear_strafe() -> void:
	sentido_strafe = 1.0 if randf() < 0.5 else -1.0
	tempo_ate_troca_strafe = randf_range(intervalo_troca_strafe.x, intervalo_troca_strafe.y)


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
			_linha_facada.visible = true
			sprite.play(&"faca_preparar")
		Estado.AVANCO:
			_parar_telegrafo()
			_linha_facada.visible = false
			_avancos_restantes -= 1
			sprite.speed_scale = 1.0
			sprite.play(&"faca_golpe")
			_criar_golpe()
		Estado.RECUPERAR:
			_remover_golpe()
			_linha_facada.visible = false
			if sprite.animation in [&"faca_golpe", &"faca_preparar"]:
				sprite.play(&"faca_parado")
			# Visual levemente "cansado" para indicar a janela de punição
			visual.modulate = Color(0.75, 0.75, 0.9)
			# Se ainda estiver no meio do tiro, baixa a arma quando ele terminar
			if sprite.animation != &"atirar" or not sprite.is_playing():
				sprite.play(&"baixar")


func _processar_perseguir(delta: float) -> void:
	if _tempo_sacando > 0.0:
		_tempo_sacando -= delta
		_frear(delta, aceleracao * 2.0)
		_olhar_para_alvo()
		return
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
	_olhos.visible = false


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
	var limite := 6.0 if sprite.animation in [&"andar", &"faca_andar"] else 20.0
	if _tempo_sacando > 0.0:
		return
	var andar := &"faca_andar" if com_peixeira else &"andar"
	var parado := &"faca_parado" if com_peixeira else &"parado"
	if rapidez > limite:
		_tocar(andar)
		sprite.speed_scale = clampf(rapidez / velocidade_movimento, 0.5, 1.3)
	else:
		_tocar(parado)
		sprite.speed_scale = 1.0


func _ao_terminar_animacao() -> void:
	match sprite.animation:
		&"atirar":
			if estado == Estado.RECUPERAR:
				sprite.play(&"baixar")
			# Entre rajadas, segura a pose de mira (último quadro)
		&"baixar":
			if estado == Estado.RECUPERAR:
				# Na fase 2, depois de atirar, guarda o bacamarte e volta à peixeira
				sprite.play(&"sacar" if com_peixeira else &"parado")
		&"sacar":
			if estado in [Estado.RECUPERAR, Estado.PERSEGUIR]:
				sprite.play(&"faca_parado")
		&"faca_golpe":
			if estado == Estado.RECUPERAR:
				sprite.play(&"faca_parado")
