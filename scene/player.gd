extends CharacterBody2D

enum State {
	ENTERING,
	IDLE_MOVE,
	DASHING,
	ATTACKING,
	GUARDING,
}

var state: State = State.ENTERING

#  MOVEMENT CONSTANTS
const RUN_SPEED: float = 250.0
const WALK_SPEED: float = 90.0
const JUMP_VELOCITY: float = -400.0

#  DASH CONSTANTS
const DASH_SPEED: float = 900.0
const DASH_ACCEL_END_FRAME: int = 6 # frame at which dash stops accelerating

#  ATTACK CONSTANTS
const ATTACK_RUN_SPEED: float = 500.0
const ATTACK_KUNAI_SPEED: float = 0
const ATTACK_SHURIKEN_SPEED: float = 0
const ATTACK_FIRE_BALL_SPEED: float = 0

#  CAMERA SHAKE CONSTANTS
const DASH_SHAKE_TIME: float = 0.1
const DASH_SHAKE_STRENGTH: float = 1.0

#  RUNTIME VARIABLES
var dash_direction: int = 1
var attack_run_direction: int = 1
var attack_kunai_direction: int = 1
var attack_shuriken_direction: int = 1
var attack_fire_ball_direction: int = 1

var kunai_in_hand = true
var shuriken_in_hand = false
var fire_ball_jutsu = false

var is_air_attacking = false
var is_taking_damage = false
var is_dying = false

var shake_time: float = 0.0
var shake_strength: float = 0.0

# health
var cur_health = 100

#  NODE REFERENCES
@onready var camera: Camera2D = $Camera2D
@onready var animation: AnimatedSprite2D = $animation
@export var shuriken_scene: PackedScene
@export var fire_ball_scene: PackedScene
@export var kunai_scene: PackedScene
@export var Leg_scene: PackedScene

@onready var collision: CollisionShape2D = $CollisionShape2D



#  LIFECYCLE
func _ready() -> void:
	state = State.ENTERING
	velocity = Vector2.ZERO
	animation.play("Entrance")


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

	if is_dying or is_taking_damage:
		velocity = Vector2.ZERO
		move_and_slide()
		return
		
	if state == State.ENTERING:
		velocity = Vector2.ZERO
		return
		
	
	_handle_state_transitions()
	_process_current_state(delta)

	move_and_slide()
	_update_camera_shake(delta)


#  GRAVITY
func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	


#  INPUT -> STATE TRANSITIONS
#  (Only allowed to start a new action from the free-movement state)
var is_fireballing = false
func _handle_state_transitions() -> void:
	if animation.animation == "Attack_fire_ball":
		if animation.frame == 6 and not is_fireballing:
			is_fireballing = true
			do_fire_ball()
			
			
	if Input.is_action_just_pressed("dash"):
		_start_dash()
		return

	if state != State.IDLE_MOVE:
		return

	if Input.is_action_just_pressed("attack_running") and is_on_floor():
		_start_attack()
		return
		
	if Input.is_action_just_pressed("attack_running") and not is_on_floor() and shuriken_in_hand:
		_start_air_shuriken_attack()
		return


	if Input.is_action_just_pressed("guard") and is_on_floor():
		_start_guard()
		return

	if Input.is_action_just_pressed("kunai"):
		handle_inventory("kunai")

	if Input.is_action_just_pressed("shuriken"):
		handle_inventory("shuriken")

	if Input.is_action_just_pressed("fire_ball"):
		handle_inventory("fire_ball")
	

		
#  PER-STATE BEHAVIOUR
func _process_current_state(delta: float) -> void:
	match state:
		State.ATTACKING, State.GUARDING:
			pass # frozen in place, animation drives the finish signal

		State.DASHING:
			_process_dash()

		State.IDLE_MOVE:
			_process_free_movement()


func _process_dash() -> void:
	velocity = Vector2.ZERO

	shake_time = DASH_SHAKE_TIME
	shake_strength = DASH_SHAKE_STRENGTH

	var frame := animation.frame
	if frame > 0 and frame < DASH_ACCEL_END_FRAME:
		velocity.x = dash_direction * DASH_SPEED
	elif frame == DASH_ACCEL_END_FRAME:
		velocity.x = 0.0


func _process_free_movement() -> void:
	# ---- Jump ----
	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# ---- Horizontal movement ----
	var direction := Input.get_axis("left", "right")
	var is_running := Input.is_action_pressed("run")

	if direction != 0:
		velocity.x = direction * (RUN_SPEED if is_running else WALK_SPEED)
	else:
		velocity.x = move_toward(velocity.x, 0.0, RUN_SPEED)

	_update_facing(direction)
	_update_movement_animation(direction, is_running)


func _update_facing(direction: float) -> void:
	if direction < 0:
		animation.flip_h = true
	elif direction > 0:
		animation.flip_h = false


func _update_movement_animation(direction: float, is_running: bool) -> void:
	if not is_on_floor():
		if not is_air_attacking:
			animation.play("Jump")
	elif direction != 0:
		animation.play("Run" if is_running else "Walk")
	else:
		animation.play("Idle")


#  ACTION STARTERS
func _start_dash() -> void:
	state = State.DASHING
	dash_direction = -1 if animation.flip_h else 1
	velocity = Vector2.ZERO
	animation.play("Dash")
	collision.disabled = true


func _start_attack() -> void:
	state = State.ATTACKING
	velocity = Vector2.ZERO

	var direction := Input.get_axis("left", "right")
	var is_running := Input.is_action_pressed("run")

	if direction != 0 and is_running:
		_start_attack_running()
	else:
		if kunai_in_hand:
			_start_attack_kunai()
		if shuriken_in_hand:
			_start_attack_shuriken()
		if fire_ball_jutsu:
			_start_attack_fire_ball()


func handle_inventory(weapon):
	if weapon == "shuriken":
		shuriken_in_hand = true
		kunai_in_hand = false
		fire_ball_jutsu = false

	if weapon == "kunai":
		kunai_in_hand = true
		shuriken_in_hand = false
		fire_ball_jutsu = false

	if weapon == "fire_ball":
		fire_ball_jutsu = true
		kunai_in_hand = false
		shuriken_in_hand = false


func _start_attack_running() -> void:
	attack_run_direction = -1 if animation.flip_h else 1
	velocity.x = attack_run_direction * ATTACK_RUN_SPEED
	animation.play("Attack_running")
	kick()
	

func kick():
	var Leg = Leg_scene.instantiate()
	add_child(Leg)
	Leg.global_position = global_position + Vector2(30 * -1 if animation.flip_h else 1, 0)
	


func _start_attack_kunai():
	attack_kunai_direction = -1 if animation.flip_h else 1
	velocity.x = attack_kunai_direction * ATTACK_KUNAI_SPEED
	animation.play("Attack_kunai")
	use_kunai()
	
	
func use_kunai():
	var kunai = kunai_scene.instantiate()
	add_child(kunai)
	kunai.global_position = global_position + Vector2(10 * -1 if animation.flip_h else 1, 0)

func _start_attack_shuriken():
	attack_shuriken_direction = -1 if animation.flip_h else 1
	velocity.x = attack_shuriken_direction * ATTACK_SHURIKEN_SPEED
	animation.play("Attack_shuriken")
	shoot_shuriken()
	
func _start_air_shuriken_attack():
	is_air_attacking = true
	attack_shuriken_direction = -1 if animation.flip_h else 1
	velocity.x = attack_shuriken_direction * 1
	animation.play("Air_shuriken_attack")
	shoot_shuriken()
	

func shoot_shuriken():
	var shuriken = shuriken_scene.instantiate()
	shuriken.position = Vector2(10, -10)
	shuriken.speed *= attack_shuriken_direction
	add_child(shuriken)

func _start_attack_fire_ball():
	attack_fire_ball_direction = -1 if animation.flip_h else 1
	velocity.x = attack_fire_ball_direction * ATTACK_FIRE_BALL_SPEED
	animation.play("Attack_fire_ball")
	
	
func do_fire_ball():
	var fire_ball = fire_ball_scene.instantiate()
	fire_ball.flipH = attack_fire_ball_direction
	fire_ball.position = Vector2(position.x+(30 * attack_fire_ball_direction) , position.y - 5)
	add_child(fire_ball)
	

func take_damage(dam):
	if is_dying:
		return

	is_taking_damage = true
	cur_health -= dam

	if cur_health <= 0:
		cur_health = 0
		died()
	else:
		animation.play("Damage")
	
	

func died():
	is_dying = true
	animation.play("Death")
	

func _start_guard() -> void:
	state = State.GUARDING
	velocity = Vector2.ZERO
	animation.play("Guard")


#  CAMERA SHAKE
func _update_camera_shake(delta: float) -> void:
	if shake_time > 0:
		shake_time -= delta
		camera.offset = Vector2(
			randf_range(-shake_strength, shake_strength),
			randf_range(-shake_strength, shake_strength)
		)
	else:
		camera.offset = Vector2.ZERO


#  ANIMATION FINISHED CALLBACK
func _on_animation_animation_finished() -> void:
	match animation.animation:
		"Dash":
			_finish_dash()
		"Attack_running", "Attack_kunai", "Attack_shuriken", "Attack_fire_ball":
			_finish_attack()
		"Air_shuriken_attack":
			_finish_attack_air()
		"Guard":
			_finish_guard()
		"Entrance":
			_finish_entrance()
		"Death":
			finish_dying()
		"Damage":
			finish_taking_damage()
		


func _finish_dash() -> void:
	state = State.IDLE_MOVE
	velocity.x = 0.0

	var direction := Input.get_axis("left", "right")
	var is_running := Input.is_action_pressed("run")
	_update_movement_animation(direction, is_running)
	collision.disabled = false
	

func _finish_attack() -> void:
	is_fireballing = false
	state = State.IDLE_MOVE
	velocity = Vector2.ZERO
	animation.play("Idle")
	
func _finish_attack_air():
	is_air_attacking = false
	if not is_on_floor():
		animation.play("Jump")
	else:
		state = State.IDLE_MOVE
		velocity = Vector2.ZERO
		animation.play("Idle")


func _finish_guard() -> void:
	state = State.IDLE_MOVE
	velocity = Vector2.ZERO
	animation.play("Idle")


func _finish_entrance() -> void:
	state = State.IDLE_MOVE
	velocity = Vector2.ZERO
	animation.play("Idle")
	
func finish_taking_damage():
	is_taking_damage = false
	state = State.IDLE_MOVE
	velocity = Vector2.ZERO
	animation.play("Idle")
	
func finish_dying():
	animation.visible = false
	collision.disabled = true
