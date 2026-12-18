class_name Boitata
extends Boss
## "O Boitatá": boi enfurecido coberto de serpentes de fogo (boss da fase 2).
##
## Ele vive dando investidas (dashes) no jogador e fica BLINDADO quase o tempo
## todo: tiros e golpes não tiram vida. Só quando o jogador APARA uma
## investida com a peixeira é que as serpentes recuam, o coração em brasa
## aparece e ele pode levar dano por alguns segundos.
##
## INATIVO -> RODEAR -> PREPARAR -> INVESTIDA -> DERRAPAR -> (PREPARAR | RODEAR)
## INVESTIDA --(aparado)--> ATORDOADO -> ENFURECER -> RODEAR
##
## CONTRATO COM O APARO DO JOGADOR (implementado em outra branch):
##   - Durante a investida existe um Hitbox no grupo GRUPO_APARAVEL
##     ("ataque_aparavel"), com get_meta("origem") apontando para este boss.
##   - Quando a janela de aparo do jogador encostar numa área desse grupo, o
##     aparo deve impedir o dano no jogador e chamar origem.aparado().
##   - aparado() devolve true se o aparo valeu (o boi fica vulnerável).
##   - O sinal vulnerabilidade_mudou(bool) (de Boss) avisa quando a fraqueza
##     abre e fecha, para efeitos visuais ou sonoros.

const GRUPO_APARAVEL := &"ataque_aparavel"
# Obs.: na cena o corpo do boi fica na camada de colisão 0, para ele atravessar
# o jogador em vez de empurrá-lo; só o Hitbox da investida causa dano. Ele
# continua colidindo com as paredes (máscara 1 + TileMapObjects).

enum Estado { INATIVO, RODEAR, PREPARAR, INVESTIDA, DERRAPAR, ATORDOADO, ENFURECER, MORTO }

@export_group("Movimento")
@export var velocidade_rodear: float = 170.0
@export var aceleracao: float = 900.0
## Distância que ele mantém do jogador enquanto rodeia.
@export var distancia_rodear: float = 380.0
@export var tolerancia_distancia: float = 80.0
## Tempo (mín, máx) rodeando antes de cada sequência de investidas.
@export var tempo_rodeando: Vector2 = Vector2(1.6, 2.6)

@export_group("Investidas")
@export var investidas: Array[AtaqueInvestida] = []
## Sequências extras liberadas na fase 2.
@export var investidas_fase_2: Array[AtaqueInvestida] = []
## Na fase 2 o aviso antes da investida é multiplicado por este fator.
@export_range(0.3, 1.0) var fator_preparo_fase_2: float = 0.8
## A direção da investida trava este tempo antes da arrancada.
@export var tempo_trava_direcao: float = 0.2
## Quão rápido ele freia depois da investida.
@export var atrito_derrapagem: float = 2600.0
## Pausa extra quando a investida termina batendo na parede.
@export var pausa_apos_parede: float = 0.6
## Forma do Hitbox da investida. Se vazio, usa um círculo de raio 70.
@export var forma_hitbox_investida: Shape2D
## Centro do corpo (onde fica o Hitbox da investida), relativo aos pés.
@export var centro_corpo: Vector2 = Vector2(8, -60)

@export_group("Fraqueza")
## Quanto tempo ele fica vulnerável depois de ser aparado.
@export var tempo_atordoado: float = 3.0
## Rugido antes de voltar a rodear (já blindado de novo).
@export var tempo_enfurecer: float = 0.9
## Velocidade com que ele é jogado para trás ao ser aparado.
@export var recuo_aparo: float = 380.0

@export_group("Fogo (fase 2)")
@export var cena_rastro_fogo: PackedScene
## Stats usados pelo fogo (rastro e bolas): o dano vem de base_ataque.
@export var stats_fogo: Stats
@export var distancia_entre_chamas: float = 56.0
@export var duracao_rastro: float = 2.0
@export var cena_bola_fogo: PackedScene
@export var cuspes: Array[BossAttackPattern] = []
## Intervalo (mín, máx) entre cuspes de fogo enquanto rodeia.
@export var intervalo_cuspe: Vector2 = Vector2(2.2, 3.4)
@export var max_projeteis_ativos: int = 8

@export_group("Debug")
## Em builds de debug, esta tecla simula um aparo bem-sucedido.
@export var tecla_debug_aparo: Key = KEY_P

@onready var serpentes: AnimatedSprite2D = $Visual/Serpentes
@onready var boca_serpentes: Marker2D = $Visual/BocaSerpentes
@onready var linha_aviso: Line2D = $LinhaAviso

var estado: Estado = Estado.INATIVO
var tempo_ate_investida: float = 0.0
var tempo_ate_cuspe: float = 0.0
var investida_atual: AtaqueInvestida
var investidas_restantes: int = 0
var direcao_investida: Vector2 = Vector2.RIGHT
var hitbox_investida: Hitbox
var sentido_rodear: float = 1.0
var _primeira_da_sequencia: bool = true
var _bateu_parede: bool = false
var _distancia_desde_chama: float = 0.0


const SOM_MUGIDO := preload("res://Sounds/cow.wav")
var _som_mugido: AudioStreamPlayer


func _ready() -> void:
	super()
	invulneravel = true
	_som_mugido = AudioStreamPlayer.new()
	_som_mugido.stream = SOM_MUGIDO
	_som_mugido.volume_db = -6.0
	add_child(_som_mugido)
	linha_aviso.visible = false
	serpentes.play(&"agitadas")
	serpentes.animation_finished.connect(_ao_terminar_animacao_serpentes)
	if forma_hitbox_investida == null:
		var circulo := CircleShape2D.new()
		circulo.radius = 70.0
		forma_hitbox_investida = circulo
	sentido_rodear = 1.0 if randf() < 0.5 else -1.0


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == tecla_debug_aparo:
		if aparado():
			print("[debug] Boitatá aparado")


#------------------------------------------------------------------
#                      CONTRATO DO APARO
#-----------------------------------------------------------------

## Chamado pelo aparo do jogador. Devolve true se o aparo valeu.
func aparado() -> bool:
	if morto or estado != Estado.INVESTIDA:
		return false
	_mudar_estado(Estado.ATORDOADO)
	pediu_tremor.emit(10.0)
	return true


#------------------------------------------------------------------
#                      CICLO DA LUTA
#-----------------------------------------------------------------

func _ao_iniciar_luta() -> void:
	_mudar_estado(Estado.RODEAR)
	tempo_ate_investida *= 0.6


func _processar_estado(delta: float) -> void:
	match estado:
		Estado.RODEAR:
			_processar_rodear(delta)
		Estado.PREPARAR:
			_processar_preparar(delta)
		Estado.INVESTIDA:
			velocity = direcao_investida * investida_atual.velocidade
			if tempo_estado >= investida_atual.duracao:
				_mudar_estado(Estado.DERRAPAR)
		Estado.DERRAPAR:
			_processar_derrapar(delta)
		Estado.ATORDOADO:
			_frear(delta, aceleracao)
			if tempo_estado >= tempo_atordoado:
				_mudar_estado(Estado.ENFURECER)
		Estado.ENFURECER:
			_frear(delta, aceleracao)
			if tempo_estado >= tempo_enfurecer:
				_mudar_estado(Estado.RODEAR)


func _depois_de_mover(delta: float) -> void:
	match estado:
		Estado.INVESTIDA:
			_soltar_rastro(delta)
			if _bateu_de_frente():
				_bateu_parede = true
				pediu_tremor.emit(14.0)
				_mudar_estado(Estado.DERRAPAR)
		Estado.RODEAR:
			if get_slide_collision_count() > 0:
				sentido_rodear *= -1.0
			var rapidez := velocity.length()
			var limite := 8.0 if sprite.animation == &"correr" else 25.0
			if rapidez > limite:
				_tocar(&"correr")
				sprite.speed_scale = clampf(rapidez / velocidade_rodear, 0.6, 1.3)
			else:
				_tocar(&"parado")
				sprite.speed_scale = 1.0


func _mudar_estado(novo: Estado) -> void:
	estado = novo
	tempo_estado = 0.0
	sprite.speed_scale = 1.0
	match novo:
		Estado.RODEAR:
			invulneravel = true
			_parar_telegrafo()
			linha_aviso.visible = false
			_remover_hitbox()
			tempo_ate_investida = randf_range(tempo_rodeando.x, tempo_rodeando.y)
			serpentes.speed_scale = 1.0
			_tocar(&"agitadas", serpentes)
		Estado.PREPARAR:
			# Muge ao começar uma sequência de investidas (aviso sonoro)
			if _primeira_da_sequencia and not _som_mugido.playing:
				_som_mugido.play()
			if _primeira_da_sequencia or investida_atual.mirar_novamente:
				direcao_investida = _direcao_ate_alvo(global_position + centro_corpo)
			_olhar_para_direcao(direcao_investida)
			linha_aviso.visible = true
			_iniciar_telegrafo()
			sprite.play(&"preparar")
			serpentes.speed_scale = 2.0
		Estado.INVESTIDA:
			_parar_telegrafo()
			linha_aviso.visible = false
			investidas_restantes -= 1
			_primeira_da_sequencia = false
			_bateu_parede = false
			_distancia_desde_chama = 0.0
			velocity = direcao_investida * investida_atual.velocidade
			_olhar_para_direcao(direcao_investida)
			_criar_hitbox()
			sprite.play(&"investida")
		Estado.DERRAPAR:
			_remover_hitbox()
			sprite.play(&"derrapar")
			serpentes.speed_scale = 1.0
		Estado.ATORDOADO:
			_remover_hitbox()
			_parar_telegrafo()
			linha_aviso.visible = false
			investidas_restantes = 0
			velocity = -direcao_investida * recuo_aparo
			invulneravel = false
			sprite.play(&"atordoado")
			serpentes.speed_scale = 1.0
			serpentes.play(&"recuar")
		Estado.ENFURECER:
			invulneravel = true
			sprite.play(&"enfurecer")
			serpentes.play(&"voltar")
			pediu_tremor.emit(6.0)


func _processar_rodear(delta: float) -> void:
	var para_alvo := alvo.global_position - global_position
	var distancia := para_alvo.length()
	var dir := para_alvo / maxf(distancia, 0.001)

	var radial := 0.0
	if distancia > distancia_rodear + tolerancia_distancia:
		radial = 1.0
	elif distancia < distancia_rodear - tolerancia_distancia:
		radial = -1.0
	var movimento := (dir * radial + dir.orthogonal() * sentido_rodear).normalized()
	velocity = velocity.move_toward(movimento * velocidade_rodear, aceleracao * delta)
	_olhar_para_alvo()

	# Fase 2: as serpentes cospem fogo enquanto ele rodeia
	if fase >= 2 and not cuspes.is_empty():
		tempo_ate_cuspe -= delta
		if tempo_ate_cuspe <= 0.0:
			tempo_ate_cuspe = randf_range(intervalo_cuspe.x, intervalo_cuspe.y)
			_cuspir_fogo()

	tempo_ate_investida -= delta
	if tempo_ate_investida <= 0.0:
		investida_atual = _escolher_ataque(_investidas_disponiveis()) as AtaqueInvestida
		if investida_atual == null:
			tempo_ate_investida = tempo_rodeando.x
			return
		investidas_restantes = investida_atual.quantidade
		_primeira_da_sequencia = true
		_mudar_estado(Estado.PREPARAR)


func _processar_preparar(delta: float) -> void:
	_frear(delta, aceleracao * 2.0)
	var preparo := _tempo_preparo()
	# Segue o jogador até pouco antes de arrancar; depois a direção trava
	var travada := tempo_estado >= preparo - tempo_trava_direcao
	if not travada and (investida_atual.mirar_novamente or _primeira_da_sequencia):
		direcao_investida = _direcao_ate_alvo(global_position + centro_corpo)
		_olhar_para_direcao(direcao_investida)
	_atualizar_linha_aviso(travada)
	if tempo_estado >= preparo:
		_mudar_estado(Estado.INVESTIDA)


func _processar_derrapar(delta: float) -> void:
	_frear(delta, atrito_derrapagem)
	var pausa := investida_atual.pausa_entre if investidas_restantes > 0 else 0.45
	if _bateu_parede:
		pausa += pausa_apos_parede
	if velocity.length() < 10.0 and tempo_estado >= pausa:
		if investidas_restantes > 0:
			_mudar_estado(Estado.PREPARAR)
		else:
			_mudar_estado(Estado.RODEAR)


func _tempo_preparo() -> float:
	var t := investida_atual.tempo_preparo
	if not _primeira_da_sequencia:
		t *= investida_atual.fator_preparo_encadeado
	if fase >= 2:
		t *= fator_preparo_fase_2
	return maxf(t, tempo_trava_direcao + 0.1)


func _ao_mudar_fase(nova_fase: int) -> void:
	if nova_fase >= 2:
		# O contador do cuspe só anda enquanto ele rodeia e não zera entre as
		# investidas; começa curto para o jogador ver logo a novidade da fase
		tempo_ate_cuspe = intervalo_cuspe.x * 0.5


func _investidas_disponiveis() -> Array:
	var lista: Array = investidas.duplicate()
	if fase >= 2:
		lista.append_array(investidas_fase_2)
	return lista


func _ao_morrer() -> void:
	estado = Estado.MORTO
	_remover_hitbox()
	linha_aviso.visible = false
	serpentes.pause()


#------------------------------------------------------------------
#                      INVESTIDA
#-----------------------------------------------------------------

## Só conta como "bateu na parede" se a colisão for contra o sentido do
## movimento (raspar de lado numa parede não interrompe a investida).
func _bateu_de_frente() -> bool:
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_normal().dot(direcao_investida) < -0.5:
			return true
	return false


func _criar_hitbox() -> void:
	_remover_hitbox()
	# HitLog novo a cada investida: acerta o jogador no máximo uma vez
	hitbox_investida = Hitbox.new(stats, 0.0, forma_hitbox_investida, HitLog.new(), false)
	hitbox_investida.position = centro_corpo
	hitbox_investida.add_to_group(GRUPO_APARAVEL)
	hitbox_investida.set_meta("origem", self)
	add_child(hitbox_investida)


func _remover_hitbox() -> void:
	if hitbox_investida and is_instance_valid(hitbox_investida):
		hitbox_investida.queue_free()
	hitbox_investida = null


func _atualizar_linha_aviso(travada: bool) -> void:
	var alcance := investida_atual.velocidade * investida_atual.duracao
	linha_aviso.points = PackedVector2Array([centro_corpo, centro_corpo + direcao_investida * alcance])
	# Avermelhada enquanto mira; mais forte e clara quando a direção trava
	linha_aviso.default_color = Color(1.0, 0.85, 0.6, 0.55) if travada else Color(1.0, 0.25, 0.1, 0.3)


#------------------------------------------------------------------
#                      FOGO (FASE 2)
#-----------------------------------------------------------------

func _soltar_rastro(delta: float) -> void:
	if fase < 2 or cena_rastro_fogo == null or not investida_atual.deixa_rastro:
		return
	_distancia_desde_chama += velocity.length() * delta
	if _distancia_desde_chama < distancia_entre_chamas:
		return
	_distancia_desde_chama = 0.0
	var chama := cena_rastro_fogo.instantiate() as Node2D
	if chama.has_method("configurar"):
		chama.call("configurar", stats_fogo if stats_fogo else stats, duracao_rastro)
	get_parent().add_child(chama)
	chama.global_position = global_position
	_registrar_perigo(chama)


func _cuspir_fogo() -> void:
	var padrao: BossAttackPattern = cuspes.pick_random()
	# Clarão nas serpentes avisando o cuspe
	var tween := create_tween()
	tween.tween_property(serpentes, "self_modulate", Color(2.2, 1.8, 1.2), 0.08)
	tween.tween_property(serpentes, "self_modulate", Color.WHITE, 0.15)
	_disparar_padrao(padrao, cena_bola_fogo, boca_serpentes, stats_fogo, max_projeteis_ativos)


func _pode_continuar_disparo() -> bool:
	return not morto and estado == Estado.RODEAR


#------------------------------------------------------------------
#                      ANIMAÇÃO
#-----------------------------------------------------------------

func _ao_terminar_animacao() -> void:
	if sprite.animation == &"enfurecer" and estado == Estado.ENFURECER:
		sprite.play(&"parado")


func _ao_terminar_animacao_serpentes() -> void:
	match serpentes.animation:
		&"recuar":
			serpentes.play(&"recolhidas")
		&"voltar":
			serpentes.play(&"agitadas")
