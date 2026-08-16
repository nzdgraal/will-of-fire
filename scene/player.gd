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

#  CAMERA SHAKE CONSTANTS
const DASH_SHAKE_TIME: float = 0.1
const DASH_SHAKE_STRENGTH: float = 1.0

#  RUNTIME VARIABLES
var dash_direction: int = 1
var attack_run_direction: int = 1

var shake_time: float = 0.0
var shake_strength: float = 0.0

#  NODE REFERENCES
@onready var camera: Camera2D = $Camera2D
@onready var animation: AnimatedSprite2D = $animation


#  LIFECYCLE
func _ready() -> void:
	state = State.ENTERING
	velocity = Vector2.ZERO
	animation.play("Entrance")


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)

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
func _handle_state_transitions() -> void:
	if Input.is_action_just_pressed("dash"):
		_start_dash()
		return

	if state != State.IDLE_MOVE:
		return

	if Input.is_action_just_pressed("attack_running") and is_on_floor():
		_start_attack()
		return

	if Input.is_action_just_pressed("guard") and is_on_floor():
		_start_guard()
		return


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


func _start_attack() -> void:
	state = State.ATTACKING
	velocity = Vector2.ZERO

	var direction := Input.get_axis("left", "right")
	var is_running := Input.is_action_pressed("run")

	if direction != 0 and is_running:
		_start_attack_running()
	else:
		animation.play("Attack_kunai")


func _start_attack_running() -> void:
	attack_run_direction = -1 if animation.flip_h else 1
	velocity.x = attack_run_direction * ATTACK_RUN_SPEED
	animation.play("Attack_running")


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
		"Attack_running", "Attack_kunai":
			_finish_attack()
		"Guard":
			_finish_guard()
		"Entrance":
			_finish_entrance()


func _finish_dash() -> void:
	state = State.IDLE_MOVE
	velocity.x = 0.0

	var direction := Input.get_axis("left", "right")
	var is_running := Input.is_action_pressed("run")
	_update_movement_animation(direction, is_running)
	

func _finish_attack() -> void:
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
