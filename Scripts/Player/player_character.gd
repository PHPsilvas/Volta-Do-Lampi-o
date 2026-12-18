class_name Player
extends CharacterBody2D

enum State { MOVE, ROLL, PARRY }

#Bullet
@export var bullet_scene: PackedScene 
@onready var weapon_pivot :Marker2D = $Gun
@onready var muzzle: Marker2D = $Gun/bullet_spawner
var can_shoot := true


@export var stats: Stats
@export var hitbox_shape: Shape2D
## Sem a peixeira o Lampião só atira (Fase 1). Ele toma a peixeira do
## Encourado e a partir daí ESPAÇO golpeia e apara.
@export var tem_peixeira: bool = true
var tween:Tween

#carregador
var bullet_tween: Tween
@onready var carregador := $carregador
var numero_Balas: int = 6
const SOM_TIRO := preload("res://Sounds/shot.wav")
const SOM_RECARGA := preload("res://Sounds/recarga.mp3")
var _som_tiro: AudioStreamPlayer
var _som_recarga: AudioStreamPlayer



#invencibilidade
@export var duracao_invencibilidade: float = 1.0
@export var velocidade_piscada := 0.1
## Motivos ativos de invencibilidade (rolagem, dano, aparo). A hurtbox só
## volta a funcionar quando nenhum deles estiver ativo.
var _invencivel_por: Dictionary = {}
var _tween_aparo: Tween
var _vida_anterior: float = -1.0

@export_range(0, 1000) var SPEED := 50

#roll
@export var roll_speed: float = 2000.0
@export var roll_friction: float = 3.0
@export var roll_duration: float = 0.5
var roll_timer: float = 0.0


#Direction
var vector : Vector2
var dash_direction: Vector2
var parry_direction:Vector2

var last_direction: Vector2 = Vector2.DOWN


#parry
var parry_duration: float = 0.5
var parry_timer: float = 0.0
## Começo do golpe em que ele também APARA ataques aparáveis (investida do
## Boitatá): o dano é anulado e o boss fica atordoado.
@export var janela_aparo: float = 0.3
## Avisado quando um aparo dá certo (para efeitos ou sons).
signal aparou

#hitbox
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var marcador_golpe: Marker2D = $CollisionMarker/CollisionMarker2



#Animation
var playback : AnimationNodeStateMachinePlayback
@export var animation_tree: AnimationTree
@onready var timer = $Timer
@onready var sprite: Node2D = $sprites
@onready var sword_sound: AudioStreamPlayer = get_node_or_null("SwordSound")


var current_state: State = State.MOVE


func _ready() -> void:
	add_to_group("jogador")
	playback = animation_tree["parameters/playback"]
	stats.vida_mudou.connect(_on_vida_mudou)
	# Os Stats podem já ter sido inicializados antes deste _ready
	if stats.vida > 0.0:
		_vida_anterior = stats.vida
	# Sem isso, o primeiro tiro sai para a direita com o jogador olhando para baixo
	weapon_pivot.rotation = last_direction.angle()
	_som_tiro = _novo_som(SOM_TIRO, -8.0)
	_som_recarga = _novo_som(SOM_RECARGA, -4.0)


func _novo_som(stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	add_child(p)
	return p
	


func _physics_process(_delta: float) -> void:
	match current_state:
		State.MOVE:
			get_player_input()
		State.ROLL:
			handle_dash_state(_delta)
		State.PARRY:
			handle_parry_state(_delta)

	
	move_and_slide()
	
	
#------------------------------------------------------------------
					  #HURTBOX
#-----------------------------------------------------------------

# Frames de invencibilidade: desligar monitorable faz projéteis e hitboxes
# inimigas atravessarem o jogador durante a rolagem
func set_invencivel(valor: bool, motivo: StringName = &"geral") -> void:
	if valor:
		_invencivel_por[motivo] = true
	else:
		_invencivel_por.erase(motivo)
	hurtbox.set_deferred("monitorable", _invencivel_por.is_empty())



#------------------------------------------------------------------
#                      MOVE
#-----------------------------------------------------------------

func select_animation():
	if velocity == Vector2.ZERO:
		playback.travel("Idle")
	else:
		playback.travel("Running")
		
func get_player_input() -> void:
	vector = Input.get_vector("left", "right", "up", "down").normalized()
	velocity = vector * SPEED
	
	
	# Salva a última direção apontada para permitir rolar mesmo quando parado
	if vector != Vector2.ZERO:
		last_direction = vector
		weapon_pivot.rotation = last_direction.angle()
	if Input.is_action_just_pressed("Parry") and timer.is_stopped() and tem_peixeira:
		Parry()
		return
	if Input.is_action_just_pressed("roll"):
		start_dash()
		return # Impede que select_animation() cancele o Dash neste frame
	if Input.is_action_just_pressed("Shoot") and can_shoot:
		_shoot()
	
	select_animation()
	update_animation_parameters()

func update_animation_parameters() -> void: 
	if vector == Vector2.ZERO:
		return
		
	animation_tree["parameters/Idle/blend_position"] = vector
	animation_tree["parameters/Running/blend_position"] = vector
	


#------------------------------------------------------------------
#                      ROLL
#-----------------------------------------------------------------
func start_dash() -> void:
	current_state = State.ROLL
	roll_timer = roll_duration
	
	# Se estiver em movimento, usa o vetor atual; se estiver parado, usa a última direção olhada
	dash_direction = vector if vector != Vector2.ZERO else last_direction
	velocity = dash_direction * roll_speed
	set_invencivel(true, &"rolagem")
	
	animation_tree["parameters/Roll/blend_position"] = dash_direction
	playback.travel("Roll")


func handle_dash_state(delta: float) -> void:
	roll_timer -= delta
	# Desaceleração progressiva ao longo do impulso
	velocity = velocity.move_toward(
		dash_direction * (SPEED * 0.5), roll_speed * roll_friction * delta)
	
	
	# Quando a animação terminar e a AnimationTree voltar para Idle/Running
	if roll_timer <= 0.0:
		current_state = State.MOVE
		set_invencivel(false, &"rolagem")
		velocity = Vector2.ZERO
		select_animation()

#------------------------------------------------------------------
#                      Parry
#-----------------------------------------------------------------
func Parry():
	
	current_state = State.PARRY
	parry_direction = vector if vector != Vector2.ZERO else last_direction
	playback.travel("Parry")
	if sword_sound and sword_sound.stream:
		sword_sound.pitch_scale = 1.0
		sword_sound.play()
	velocity = Vector2.ZERO
	parry_timer = parry_duration
	animation_tree["parameters/Parry/blend_position"] = parry_direction
	
	#hitbox (o marcador gira junto com a animação do golpe)
	var hitlog = HitLog.new()
	for n in 3:
		var golpe := Hitbox.new(stats, 0.5, hitbox_shape, hitlog, true)
		golpe.position.x = (n*10)-10
		golpe.has_hit.connect(_has_hit)
		marcador_golpe.add_child(golpe)


## Chamado pela Hurtbox do jogador antes de aplicar dano. Se o golpe da
## peixeira ainda estiver na janela de aparo e o ataque for aparável, o dano
## é anulado e o atacante é avisado (o Boitatá fica atordoado).
func tentar_aparar(origem: Hitbox) -> bool:
	if current_state != State.PARRY or origem == null:
		return false
	if parry_duration - parry_timer > janela_aparo:
		return false
	if not origem.is_in_group(&"ataque_aparavel"):
		return false
	var atacante: Object = origem.get_meta("origem", null)
	if atacante == null or not atacante.has_method("aparado"):
		return false
	if not atacante.aparado():
		return false
	_efeito_aparo()
	aparou.emit()
	return true


func _efeito_aparo() -> void:
	if sword_sound and sword_sound.stream:
		sword_sound.pitch_scale = 1.4
		sword_sound.play()
	if _tween_aparo:
		_tween_aparo.kill()
	modulate = Color(1.8, 1.6, 1.0)
	_tween_aparo = create_tween()
	_tween_aparo.tween_property(self, "modulate", Color.WHITE, 0.3)


func handle_parry_state(delta: float):
	parry_timer -= delta
	
	if parry_timer <= 0.0:
		current_state = State.MOVE
		timer.start()
		select_animation()
		
	pass

func reset_tween() -> void:
	if tween:
		tween.kill()
	# Um tween interrompido não pode deixar o sprite deformado ou transparente
	sprite.modulate = Color.WHITE
	sprite.scale = Vector2.ONE
	tween = create_tween()
	
func reset_bullettween() -> void:
	if bullet_tween:
		bullet_tween.kill()
		
	bullet_tween = create_tween()

## O golpe da peixeira acertou: um instante de invencibilidade como recompensa.
func _has_hit():
	if _tween_aparo:
		_tween_aparo.kill()
	set_invencivel(true, &"golpe")
	_tween_aparo = create_tween()
	# Curtinho de propósito: senão bater sem parar deixaria o jogador sempre imune
	for i in 2:
		_tween_aparo.tween_property(self, "modulate:a", 0.4, velocidade_piscada)
		_tween_aparo.tween_property(self, "modulate:a", 1.0, velocidade_piscada)
	_tween_aparo.tween_callback(func():
		modulate = Color.WHITE
		set_invencivel(false, &"golpe"))


func _shoot():
	can_shoot = false
	
	var bullet: Node2D = bullet_scene.instantiate()
	bullet.global_position = muzzle.global_position
	bullet.global_rotation = muzzle.global_rotation
	# A bala usa o ataque do jogador
	bullet.set("atirador_stats", stats)
	get_tree().current_scene.add_child(bullet)
	_som_tiro.play()
	
	balaAtirada()

func balaAtirada():
	reset_bullettween()
	bullet_tween.tween_property(
		carregador.get_node("Bala%d" % numero_Balas), "modulate", Color.BLACK, 0.5)
	bullet_tween.tween_callback(func canShoot(): can_shoot = true)
	numero_Balas -= 1
	
	if numero_Balas == 0:
		can_shoot = false
		carregar()
		
		
func carregar():
	reset_bullettween()
	_som_recarga.play()
	for i in range(1, 7):
		bullet_tween.tween_property(
		carregador.get_node("Bala%d" % i), "modulate", Color.WHITE, 0.5)
	bullet_tween.tween_callback(
		func canShoot(): 
		can_shoot = true 
		numero_Balas=6
		)

## Só anima quando a vida DIMINUI (não no começo da fase nem ao curar).
func _on_vida_mudou(vida_atual: float, _vida_maxima: float) -> void:
	var levou_dano := _vida_anterior >= 0.0 and vida_atual < _vida_anterior
	_vida_anterior = vida_atual
	if levou_dano and vida_atual > 0.0:
		animacao_dano()


func animacao_dano() -> void:
	reset_tween()
	set_invencivel(true, &"dano")

	# 1. Impacto instantâneo (flash vermelho + achatamento no sprite)
	sprite.modulate = Color(2.5, 0.3, 0.3, 1.0)
	sprite.scale = Vector2(1.3, 0.7)

	# 2. Volta a cor e a escala ao mesmo tempo
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)
	tween.parallel().tween_property(sprite, "scale", Vector2.ONE, 0.25)\
		.set_trans(Tween.TRANS_ELASTIC)\
		.set_ease(Tween.EASE_OUT)

	# 3. Piscada de invencibilidade
	var ciclos: int = maxi(1, int(duracao_invencibilidade / (velocidade_piscada * 2.0)))
	for i in ciclos:
		tween.tween_property(sprite, "modulate:a", 0.2, velocidade_piscada)
		tween.tween_property(sprite, "modulate:a", 1.0, velocidade_piscada)

	# 4. Garante o estado limpo e reativa a hurtbox ao terminar
	tween.tween_callback(func():
		sprite.modulate = Color.WHITE
		sprite.scale = Vector2.ONE
		set_invencivel(false, &"dano")
	)
