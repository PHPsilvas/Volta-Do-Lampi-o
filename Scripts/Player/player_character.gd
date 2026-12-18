class_name Player
extends CharacterBody2D

enum State { MOVE, ROLL, ATTACK, PARRY }

#Bullet
@export var bullet_scene: PackedScene 
@onready var weapon_pivot :Marker2D = $Gun
@onready var muzzle: Marker2D = $Gun/bullet_spawner
var can_shoot := true


@export var stats: Stats
@export var hitbox_shape: Shape2D
var tween:Tween

#carregador
var bullet_tween: Tween
@onready var carregador := $carregador
var numero_Balas: int = 6
var tempo_carregamento:int = 3



#invencibilidade
@export var duração_invencibilidade :int = 1
@export var velocidade_piscada := 0.1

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

#hitbox
@onready var hitbox: Area2D = $Hitbox
@onready var hurtbox: Hurtbox = $Hurtbox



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
	stats.vida_mudou.connect(animacao_dano)
	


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
func set_invencivel(valor: bool) -> void:
	print("invencivel")
	hurtbox.set_deferred("monitorable", not valor)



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
	if Input.is_action_just_pressed("Parry") and timer.is_stopped():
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
	set_invencivel(true)
	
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
		set_invencivel(false)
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
		sword_sound.play()
	velocity = Vector2.ZERO
	parry_timer = parry_duration
	animation_tree["parameters/Parry/blend_position"] = parry_direction
	
	#hitbox
	var hitlog = HitLog.new()
	for n in 3:
		hitbox = Hitbox.new(stats,0.5,hitbox_shape, hitlog,true)
		hitbox.position.x = (n*10)-10
		hitbox.has_hit.connect(_has_hit)
		get_child(0).get_child(0).add_child(hitbox)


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
		
	tween = create_tween()
	
func reset_bullettween() -> void:
	if bullet_tween:
		bullet_tween.kill()
		
	bullet_tween = create_tween()

func _has_hit():
	print("aparou")
	reset_tween()
	set_invencivel(true)
	
	var ciclos: int = max(1, int(duração_invencibilidade / (velocidade_piscada * 2.0)))
	for i in ciclos:
		tween.tween_property(self, "modulate:a", 0.2, velocidade_piscada)
		tween.tween_property(self, "modulate:a", 1, velocidade_piscada)
	tween.tween_callback(func(): set_invencivel(false))
func _shoot():
	can_shoot = false
	
	var bullet: Object = bullet_scene.instantiate()
	bullet.global_position = muzzle.global_position
	bullet.global_rotation = muzzle.global_rotation
	
	get_tree().current_scene.add_child(bullet)
	
	balaAtirada()

func balaAtirada():
	reset_bullettween()
	bullet_tween.tween_property(
		carregador.get_child(numero_Balas-1),"modulate", Color.BLACK, 0.5)
	bullet_tween.tween_callback(func canShoot(): can_shoot = true)
	numero_Balas -= 1
	
	if numero_Balas == 0:
		can_shoot = false
		carregar()
		
		
func carregar():
	reset_bullettween()
	for i in 6:
		bullet_tween.tween_property(
		carregador.get_child(i),"modulate", Color.WHITE, 0.5)
	bullet_tween.tween_callback(
		func canShoot(): 
		can_shoot = true 
		numero_Balas=6
		)

func animacao_dano(_value: int, _max_value: int) -> void:
	print(10)
	reset_tween()
	set_invencivel(true)

	# 1. Impacto instantâneo (flash vermelho + achatamento no sprite)
	sprite.modulate = Color(2.5, 0.3, 0.3, 1.0)
	sprite.scale = Vector2(1.3, 0.7)

	# 2. Volta a cor e a escala ao mesmo tempo
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)
	tween.parallel().tween_property(sprite, "scale", Vector2.ONE, 0.25)\
		.set_trans(Tween.TRANS_ELASTIC)\
		.set_ease(Tween.EASE_OUT)

	# 3. Piscada de invencibilidade (usando for para não repetir o flash acima)
	var ciclos: int = max(1, int(duração_invencibilidade / (velocidade_piscada * 2.0)))
	for i in ciclos:
		tween.tween_property(sprite, "modulate:a", 0.2, velocidade_piscada)
		tween.tween_property(sprite, "modulate:a", 1.0, velocidade_piscada)

	# 4. Garante o estado limpo e reativa a hurtbox ao terminar
	tween.tween_callback(func():
		sprite.modulate = Color.WHITE
		sprite.scale = Vector2.ONE
		set_invencivel(false)
	)
	
	
	
	
	
	
	
	
	
	
