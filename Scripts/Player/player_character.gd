class_name Player
extends CharacterBody2D

enum State { MOVE, ROLL, ATTACK, PARRY }

@export var stats: Stats
@export var hitbox_shape: Shape2D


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
var hitbox_offSet: Vector2

#Animation
var playback : AnimationNodeStateMachinePlayback
@export var animation_tree: AnimationTree
@onready var timer = $Timer


var current_state: State = State.MOVE


func _ready() -> void:
	add_to_group("jogador")
	playback = animation_tree["parameters/playback"]
	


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
#                      HURTBOX
#-----------------------------------------------------------------

# Frames de invencibilidade: desligar monitorable faz projéteis e hitboxes
# inimigas atravessarem o jogador durante a rolagem
func set_invencivel(valor: bool) -> void:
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
	if Input.is_action_just_pressed("Parry") and timer.is_stopped():
		Parry()
		return
	if Input.is_action_just_pressed("roll"):
		start_dash()
		return # Impede que select_animation() cancele o Dash neste frame
	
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
	velocity = velocity.move_toward(dash_direction * (SPEED * 0.5), roll_speed * roll_friction * delta)
	
	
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
	velocity = Vector2.ZERO
	parry_timer = parry_duration
	animation_tree["parameters/Parry/blend_position"] = parry_direction
	
	#hitbox
	var hitlog = HitLog.new()
	for n in 3:
		var hitbox = Hitbox.new(stats,0.5,hitbox_shape, hitlog)
		hitbox.position.x = (n*10)-10
		get_child(0).get_child(0).add_child(hitbox)


func handle_parry_state(delta: float):
	parry_timer -= delta
	
	if parry_timer <= 0.0:
		current_state = State.MOVE
		timer.start()
		select_animation()
		
	pass
