class_name Encourado
extends CharacterBody2D
## "O Encourado": vampiro cangaceiro, boss tutorial da primeira fase.
##
## A IA é uma máquina de estados simples:
## INATIVO -> PERSEGUIR -> TELEGRAFAR -> ATACAR -> RECUPERAR -> PERSEGUIR ...
## Todo ataque é avisado (telegrafado) e seguido de uma janela em que o boss
## fica parado: é aí que o jogador aprende a contra-atacar.

signal luta_iniciada
signal fase_mudou(fase: int)
signal boss_derrotado

enum Estado { INATIVO, PERSEGUIR, TELEGRAFAR, ATACAR, RECUPERAR, MORTO }

@export var nome_boss: String = "O Encourado"
## Vida (base_vida_maxima) e dano por projétil (base_ataque).
@export var stats: Stats
## Alvo do boss. Se vazio, usa o primeiro nó do grupo "jogador".
@export var alvo: Node2D

@export_group("Ativação")
## A luta começa quando o jogador chega a esta distância.
@export var raio_ativacao: float = 650.0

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
## Fração da vida em que a fase 2 começa.
@export_range(0.0, 1.0) var limiar_fase_2: float = 0.5
## Tempo perseguindo antes de cada ataque.
@export var cooldown_ataque: float = 2.0
## Aviso antes do tiro (o boss pisca e mostra "!").
@export var tempo_telegrafo: float = 0.7
## Janela parada após atacar, para o jogador punir.
@export var tempo_vulneravel: float = 1.6
## Limite de projéteis do boss na tela ao mesmo tempo.
@export var max_projeteis_ativos: int = 5

@onready var visual: Node2D = $Visual
@onready var sprite: AnimatedSprite2D = $Visual/AnimatedSprite2D
@onready var muzzle: Marker2D = $Visual/Muzzle
@onready var alerta: Label = $Alerta
@onready var hurtbox: Hurtbox = $Hurtbox

var estado: Estado = Estado.INATIVO
var fase: int = 1
var tempo_estado: float = 0.0
var tempo_ate_ataque: float = 0.0
var tempo_ate_troca_strafe: float = 0.0
var sentido_strafe: float = 1.0
var ataque_atual: BossAttackPattern
var ultimo_ataque: BossAttackPattern
var projeteis_ativos: Array = []
var _vida_anterior: float = -1.0
var _tween_piscar: Tween


func _ready() -> void:
	add_to_group("boss")
	stats.faction = Stats.Factions.BOSS
	stats.vida_mudou.connect(_on_vida_mudou)
	stats.vida_zerada.connect(_on_vida_zerada)
	alerta.visible = false
	sprite.animation_finished.connect(_on_animacao_terminou)
	sprite.play(&"parado")
	if alvo == null:
		alvo = get_tree().get_first_node_in_group("jogador") as Node2D
	_sortear_strafe()


func _physics_process(delta: float) -> void:
	if alvo == null or not is_instance_valid(alvo):
		alvo = get_tree().get_first_node_in_group("jogador") as Node2D
		if alvo == null:
			return

	tempo_estado += delta
	match estado:
		Estado.INATIVO:
			velocity = Vector2.ZERO
			if global_position.distance_to(alvo.global_position) <= raio_ativacao:
				iniciar_luta()
		Estado.PERSEGUIR:
			_processar_perseguir(delta)
		Estado.TELEGRAFAR:
			_frear(delta)
			_olhar_para_alvo()
			if tempo_estado >= tempo_telegrafo:
				_mudar_estado(Estado.ATACAR)
		Estado.ATACAR:
			_frear(delta)
		Estado.RECUPERAR:
			_frear(delta)
			if tempo_estado >= tempo_vulneravel:
				_mudar_estado(Estado.PERSEGUIR)
		Estado.MORTO:
			velocity = Vector2.ZERO

	move_and_slide()
	_atualizar_animacao_movimento()


## Pode ser chamada pela fase (ex.: ao fechar a porta da arena).
func iniciar_luta() -> void:
	if estado != Estado.INATIVO:
		return
	tempo_ate_ataque = cooldown_ataque * 0.5
	_mudar_estado(Estado.PERSEGUIR)
	luta_iniciada.emit()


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
			ataque_atual = _escolher_ataque()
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
		Estado.MORTO:
			_parar_telegrafo()
			sprite.pause()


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


func _frear(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, aceleracao * 2.0 * delta)


func _sortear_strafe() -> void:
	sentido_strafe = 1.0 if randf() < 0.5 else -1.0
	tempo_ate_troca_strafe = randf_range(intervalo_troca_strafe.x, intervalo_troca_strafe.y)


func _olhar_para_alvo() -> void:
	if alvo:
		visual.scale.x = -absf(visual.scale.x) if alvo.global_position.x < global_position.x else absf(visual.scale.x)


#------------------------------------------------------------------
#                      ATAQUES
#-----------------------------------------------------------------

func _padroes_disponiveis() -> Array[BossAttackPattern]:
	var lista: Array[BossAttackPattern] = padroes_ataque.duplicate()
	if fase >= 2:
		lista.append_array(padroes_fase_2)
	return lista


## Sorteio por peso, evitando repetir o mesmo ataque duas vezes seguidas.
func _escolher_ataque() -> BossAttackPattern:
	var candidatos := _padroes_disponiveis()
	if candidatos.size() > 1 and ultimo_ataque in candidatos:
		candidatos.erase(ultimo_ataque)
	if candidatos.is_empty():
		return null

	var total := 0.0
	for p in candidatos:
		total += maxf(p.peso, 0.0)
	var sorteio := randf() * total
	for p in candidatos:
		sorteio -= maxf(p.peso, 0.0)
		if sorteio <= 0.0:
			return p
	return candidatos.back()


func _executar_ataque(padrao: BossAttackPattern) -> void:
	if padrao == null:
		_mudar_estado(Estado.RECUPERAR)
		return
	ultimo_ataque = padrao

	var direcao_base := _direcao_para_alvo()
	for i in padrao.rajadas:
		if estado != Estado.ATACAR:
			return # morreu no meio do ataque
		if padrao.mirar_cada_rajada or i == 0:
			direcao_base = _direcao_para_alvo()
		_disparar_rajada(padrao, direcao_base)
		if i < padrao.rajadas - 1:
			await get_tree().create_timer(padrao.intervalo_rajadas, false).timeout

	if estado == Estado.ATACAR:
		_mudar_estado(Estado.RECUPERAR)


func _disparar_rajada(padrao: BossAttackPattern, direcao_base: Vector2) -> void:
	var qtd := padrao.quantidade_por_rajada
	var abertura := deg_to_rad(padrao.angulo_leque)
	for i in qtd:
		var angulo := 0.0
		if qtd > 1:
			angulo = lerpf(-abertura / 2.0, abertura / 2.0, float(i) / float(qtd - 1))
		_disparar(direcao_base.rotated(angulo), padrao.velocidade_projetil)
	# Cada rajada reinicia a animação de tiro (clarão, recuo e fumaça)
	sprite.speed_scale = 1.0
	sprite.stop()
	sprite.play(&"atirar")


func _disparar(direcao: Vector2, velocidade: float) -> void:
	if cena_projetil == null:
		push_warning("Encourado: cena_projetil não configurada")
		return
	projeteis_ativos = projeteis_ativos.filter(func(p): return is_instance_valid(p))
	if projeteis_ativos.size() >= max_projeteis_ativos:
		return

	var projetil := cena_projetil.instantiate() as Node2D
	if projetil.has_method("configurar"):
		projetil.call("configurar", stats, direcao, velocidade)
	# Adiciona à fase, não ao boss, para o projétil não seguir o movimento dele
	get_parent().add_child(projetil)
	projetil.global_position = muzzle.global_position
	projeteis_ativos.append(projetil)


func _direcao_para_alvo() -> Vector2:
	if alvo == null:
		return Vector2.DOWN
	var dir := alvo.global_position - muzzle.global_position
	return dir.normalized() if dir.length() > 0.001 else Vector2.DOWN


#------------------------------------------------------------------
#                      ANIMAÇÃO
#-----------------------------------------------------------------

## Parado/andar só valem fora dos ataques; os outros estados controlam a
## animação ao entrar no estado e em _on_animacao_terminou.
func _atualizar_animacao_movimento() -> void:
	if estado != Estado.INATIVO and estado != Estado.PERSEGUIR:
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


func _tocar(anim: StringName) -> void:
	if sprite.animation != anim or not sprite.is_playing():
		sprite.play(anim)


func _on_animacao_terminou() -> void:
	match sprite.animation:
		&"atirar":
			if estado == Estado.RECUPERAR:
				sprite.play(&"baixar")
			# Entre rajadas, segura a pose de mira (último quadro)
		&"baixar":
			if estado == Estado.RECUPERAR:
				sprite.play(&"parado")


#------------------------------------------------------------------
#                      FEEDBACK VISUAL
#-----------------------------------------------------------------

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


#------------------------------------------------------------------
#                      VIDA
#-----------------------------------------------------------------

func _on_vida_mudou(vida_atual: float, vida_maxima: float) -> void:
	if _vida_anterior >= 0.0 and vida_atual < _vida_anterior and estado != Estado.MORTO:
		_piscar_dano()
		if estado == Estado.INATIVO:
			iniciar_luta() # levou dano antes de ver o jogador
	_vida_anterior = vida_atual

	if fase == 1 and vida_maxima > 0.0 and vida_atual / vida_maxima <= limiar_fase_2 and vida_atual > 0.0:
		fase = 2
		fase_mudou.emit(fase)


func _on_vida_zerada() -> void:
	if estado == Estado.MORTO:
		return
	_mudar_estado(Estado.MORTO)
	hurtbox.set_deferred("monitorable", false)
	$CollisionShape2D.set_deferred("disabled", true)

	# Remove as balas restantes: a vitória não deve ser seguida de dano
	for p in projeteis_ativos:
		if is_instance_valid(p):
			p.queue_free()
	projeteis_ativos.clear()

	boss_derrotado.emit()

	var tween := create_tween()
	tween.tween_property(visual, "modulate", Color(1, 0.2, 0.2, 0.0), 1.2)
	tween.tween_callback(queue_free)
