extends CharacterBody2D

enum State {
	ENTERING,
	IDLE_MOVE,
	DASHING,
	ATTACKING,
	GUARDING,
}

var state: State = State.ENTERING

signal damaged

const RUN_SPEED: float = 250.0
const WALK_SPEED: float = 90.0
const JUMP_VELOCITY: float = -400.0

const DASH_SPEED: float = 900.0
const DASH_ACCEL_END_FRAME: int = 6

const NORMAL_COLLISION_MASK: int = (1 << 0) | (1 << 10)
const DASH_COLLISION_MASK: int = (1 << 0)

const ATTACK_RUN_SPEED: float = 500.0
const ATTACK_KUNAI_SPEED: float = 0
const ATTACK_SHURIKEN_SPEED: float = 0
const ATTACK_FIRE_BALL_SPEED: float = 0

const DASH_SHAKE_TIME: float = 0.1
const DASH_SHAKE_STRENGTH: float = 1.0

var dash_direction: int = 1
var attack_run_direction: int = 1
var attack_kunai_direction: int = 1
var attack_shuriken_direction: int = 1
var attack_fire_ball_direction: int = 1

var kunai_in_hand: bool = true
var shuriken_in_hand: bool = false
var fire_ball_jutsu: bool = false

var is_air_attacking: bool = false
var is_taking_damage: bool = false
var is_dying: bool = false
var is_fireballing: bool = false
var is_dashing = false

var shake_time: float = 0.0
var shake_strength: float = 0.0

var cur_health: int = 100

@onready var camera: Camera2D = $Camera2D
@onready var animation: AnimatedSprite2D = $animation

@export var shuriken_scene: PackedScene
@export var fire_ball_scene: PackedScene
@export var kunai_scene: PackedScene
@export var Leg_scene: PackedScene

@onready var collision: CollisionShape2D = $CollisionShape2D
@onready var timer: Timer = $Timer


func _ready() -> void:
	state = State.ENTERING
	velocity = Vector2.ZERO
	collision_mask = NORMAL_COLLISION_MASK
	animation.play("Entrance")



func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	camera.position = Vector2(0, -45)

	if is_dying or is_taking_damage:
		collision_mask = NORMAL_COLLISION_MASK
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


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta


func _handle_state_transitions() -> void:
	if animation.animation == "Attack_fire_ball":
		if animation.frame == 6 and not is_fireballing:
			is_fireballing = true
			do_fire_ball()

	if Input.is_action_just_pressed("dash"):
		if state == State.IDLE_MOVE:
			_start_dash()
			return

	if state != State.IDLE_MOVE:
		return

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		var direction := Input.get_axis("left", "right")
		var is_running := Input.is_action_pressed("run")

		velocity.y = JUMP_VELOCITY

		if direction != 0 and is_running:
			velocity.x = direction * RUN_SPEED

		animation.play("Jump")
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


func _process_current_state(delta: float) -> void:
	match state:
		State.ATTACKING, State.GUARDING:
			pass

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
	var direction := Input.get_axis("left", "right")
	var is_running := Input.is_action_pressed("run")

	if not is_on_floor():
		_update_movement_animation(direction, is_running)
		return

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


func _start_dash() -> void:
	is_dashing = true
	state = State.DASHING
	dash_direction = -1 if animation.flip_h else 1
	velocity = Vector2.ZERO
	collision_mask = DASH_COLLISION_MASK
	animation.play("Dash")


func _start_attack() -> void:
	state = State.ATTACKING
	velocity = Vector2.ZERO

	var direction := Input.get_axis("left", "right")
	var is_running := Input.is_action_pressed("run")

	if direction != 0 and is_running:
		_start_attack_running()
	elif kunai_in_hand:
		_start_attack_kunai()
	elif shuriken_in_hand:
		_start_attack_shuriken()
	elif fire_ball_jutsu:
		_start_attack_fire_ball()


func handle_inventory(weapon) -> void:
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


func kick() -> void:
	var Leg = Leg_scene.instantiate()
	add_child(Leg)
	Leg.global_position = global_position + Vector2(
		30 * (-1 if animation.flip_h else 1),
		0
	)


func _start_attack_kunai() -> void:
	attack_kunai_direction = -1 if animation.flip_h else 1
	velocity.x = attack_kunai_direction * ATTACK_KUNAI_SPEED
	animation.play("Attack_kunai")
	use_kunai()


func use_kunai() -> void:
	var kunai = kunai_scene.instantiate()
	add_child(kunai)
	kunai.global_position = global_position + Vector2(
		10 * (-1 if animation.flip_h else 1),
		0
	)


func _start_attack_shuriken() -> void:
	attack_shuriken_direction = -1 if animation.flip_h else 1
	velocity.x = attack_shuriken_direction * ATTACK_SHURIKEN_SPEED
	animation.play("Attack_shuriken")
	shoot_shuriken()


func _start_air_shuriken_attack() -> void:
	is_air_attacking = true
	attack_shuriken_direction = -1 if animation.flip_h else 1
	velocity.x = attack_shuriken_direction
	animation.play("Air_shuriken_attack")
	shoot_shuriken()


func shoot_shuriken() -> void:
	var shuriken = shuriken_scene.instantiate()
	shuriken.position = Vector2(10, -10)
	shuriken.speed *= attack_shuriken_direction
	add_child(shuriken)


func _start_attack_fire_ball() -> void:
	attack_fire_ball_direction = -1 if animation.flip_h else 1
	velocity.x = attack_fire_ball_direction * ATTACK_FIRE_BALL_SPEED
	animation.play("Attack_fire_ball")


func do_fire_ball() -> void:
	var fire_ball = fire_ball_scene.instantiate()
	fire_ball.flipH = attack_fire_ball_direction
	fire_ball.position = Vector2(
		position.x + (30 * attack_fire_ball_direction),
		position.y - 5
	)
	add_child(fire_ball)


func take_damage(dam) -> void:
	if is_dying:
		return

	is_taking_damage = true
	collision_mask = NORMAL_COLLISION_MASK
	cur_health -= dam
	

	if cur_health <= 0:
		cur_health = 0
		damaged.emit()
		died()
	else:
		animation.play("Damage")
		damaged.emit()


func died() -> void:
	is_dying = true
	collision_mask = NORMAL_COLLISION_MASK
	animation.play("Death")


func _start_guard() -> void:
	state = State.GUARDING
	velocity = Vector2.ZERO
	animation.play("Guard")


func _update_camera_shake(delta: float) -> void:
	if shake_time > 0:
		shake_time -= delta
		camera.offset = Vector2(
			randf_range(-shake_strength, shake_strength),
			randf_range(-shake_strength, shake_strength)
		)
	else:
		camera.offset = Vector2.ZERO
		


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
	is_dashing = false
	state = State.IDLE_MOVE
	velocity.x = 0.0
	collision_mask = NORMAL_COLLISION_MASK

	var direction := Input.get_axis("left", "right")
	var is_running := Input.is_action_pressed("run")
	_update_movement_animation(direction, is_running)


func _finish_attack() -> void:
	is_fireballing = false
	state = State.IDLE_MOVE
	velocity = Vector2.ZERO
	animation.play("Idle")


func _finish_attack_air() -> void:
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


func finish_taking_damage() -> void:
	is_taking_damage = false
	state = State.IDLE_MOVE
	velocity = Vector2.ZERO
	animation.play("Idle")


func finish_dying() -> void:
	animation.visible = false
	collision.disabled = true
	timer.start()


func _on_timer_timeout() -> void:
	get_tree().reload_current_scene()
