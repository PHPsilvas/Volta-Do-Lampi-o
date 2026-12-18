class_name Encourado
extends Boss
## "O Encourado": vampiro cangaceiro, boss tutorial da primeira fase.
##
## A IA é uma máquina de estados simples:
## INATIVO -> PERSEGUIR -> TELEGRAFAR -> ATACAR -> RECUPERAR -> PERSEGUIR ...
## Todo ataque é avisado (telegrafado) e seguido de uma janela em que o boss
## fica parado: é aí que o jogador aprende a contra-atacar.
## O que é comum a todos os bosses (vida, fases, morte, avisos) está em Boss.

enum Estado { INATIVO, PERSEGUIR, TELEGRAFAR, ATACAR, RECUPERAR, MORTO }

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

@onready var muzzle: Marker2D = $Visual/Muzzle

var estado: Estado = Estado.INATIVO
var tempo_ate_ataque: float = 0.0
var tempo_ate_troca_strafe: float = 0.0
var sentido_strafe: float = 1.0
var ataque_atual: BossAttackPattern


func _ready() -> void:
	super()
	_sortear_strafe()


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
		Estado.RECUPERAR:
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
		_mudar_estado(Estado.TELEGRAFAR)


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
