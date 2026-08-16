extends CharacterBody2D


const SPEED = 250.0
const WALK_SPEED = 90.0
const JUMP_VELOCITY = -400.0
const DASH_SPEED = 900.0
const DOUBLE_TAP_TIME = 0.25


var is_dashing = false
var is_attacking = false
var is_guarding = false
var is_entering = true

var dash_direction = 1
var last_shift_press = 0.0

var shake_time = 0.0
var shake_strength = 0.0
var attack_running_speed = 500	
var attack_running_dir = 1


@onready var camera: Camera2D = $Camera2D
@onready var animation: AnimatedSprite2D = $animation



func _ready() -> void:
	is_entering = true
	velocity = Vector2.ZERO
	animation.play("Entrance")


func _physics_process(delta: float) -> void:

	# ---------------- GRAVITY ----------------

	if not is_on_floor():
		velocity += get_gravity() * delta

	# ---------------- ENTRANCE ----------------

	if is_entering:
		velocity = Vector2.ZERO
		return

	# ---------------- DOUBLE-TAP SHIFT ----------------

	if Input.is_action_just_pressed("dash"):
		start_dash()


	# ---------------- ATTACK ----------------

	if Input.is_action_just_pressed("attack_running") \
	and not is_dashing \
	and not is_attacking \
	and not is_guarding:

		if is_on_floor():

			var direction := Input.get_axis("left", "right")
			var is_running := Input.is_action_pressed("run")

			is_attacking = true
			velocity = Vector2.ZERO

			if direction != 0 and is_running:
				start_attack_running()
			else:
				animation.play("Attack_kunai")


	# ---------------- GUARD ----------------

	if Input.is_action_just_pressed("guard") \
	and not is_dashing \
	and not is_attacking \
	and not is_guarding:

		if is_on_floor():

			is_guarding = true
			velocity = Vector2.ZERO
			animation.play("Guard")


	# ---------------- PLAYER STATES ----------------

	if is_attacking or is_guarding:

		# Completely freeze while attacking or guarding
		#velocity = Vector2.ZERO
		pass


	elif is_dashing:

		# Completely freeze normal movement
		velocity = Vector2.ZERO

		# Camera shake
		shake_time = 0.1
		shake_strength = 1.0

		# Dash movement based on animation frames
		if animation.frame > 0 and animation.frame < 6:
			velocity.x = dash_direction * DASH_SPEED

		elif animation.frame == 6:
			velocity.x = 0


	# ---------------- NORMAL MOVEMENT ----------------

	else:

		# Jump
		if Input.is_action_just_pressed("ui_accept") and is_on_floor():
			velocity.y = JUMP_VELOCITY


		# Movement
		var direction := Input.get_axis("left", "right")
		var is_running := Input.is_action_pressed("run")


		if direction != 0:

			if is_running:
				velocity.x = direction * SPEED
			else:
				velocity.x = direction * WALK_SPEED

		else:

			velocity.x = move_toward(velocity.x, 0, SPEED)


		# Flip sprite
		if direction < 0:
			animation.flip_h = true

		elif direction > 0:
			animation.flip_h = false


		# ---------------- ANIMATIONS ----------------

		if not is_on_floor():

			animation.play("Jump")

		elif direction != 0:

			if is_running:
				animation.play("Run")
			else:
				animation.play("Walk")

		else:

			animation.play("Idle")


	move_and_slide()


	# ---------------- CAMERA SHAKE ----------------

	if shake_time > 0:

		shake_time -= delta

		camera.offset = Vector2(
			randf_range(-shake_strength, shake_strength),
			randf_range(-shake_strength, shake_strength)
		)

	else:

		camera.offset = Vector2.ZERO


# ---------------- START DASH ----------------

func start_dash():

	is_dashing = true

	# Dash in the direction the player is facing
	if animation.flip_h:
		dash_direction = -1
		
	else:
		dash_direction = 1

	velocity = Vector2.ZERO

	animation.play("Dash")
	
	
func start_attack_running():
	is_attacking = true
	if animation.flip_h:
		attack_running_dir = -1
	else:
		attack_running_dir = 1
		
	velocity = Vector2.ZERO
	velocity.x = attack_running_dir * attack_running_speed
	print("ghd ", velocity.x)
	animation.play("Attack_running")

# ---------------- ANIMATION FINISHED ----------------

func _on_animation_animation_finished() -> void:

	# ---------------- DASH FINISHED ----------------

	if animation.animation == "Dash":
		is_dashing = false
		velocity.x = 0

		var direction := Input.get_axis("left", "right")
		var is_running := Input.is_action_pressed("run")

		if direction != 0:

			if is_running:
				animation.play("Run")
			else:
				animation.play("Walk")
		else:
			animation.play("Idle")


	# ---------------- ATTACK FINISHED ----------------
	elif animation.animation == "Attack_running" \
	or animation.animation == "Attack_kunai":

		is_attacking = false
		velocity = Vector2.ZERO
		animation.play("Idle")


	# ---------------- GUARD FINISHED ----------------
	elif animation.animation == "Guard":

		is_guarding = false
		velocity = Vector2.ZERO
		animation.play("Idle")


	# ---------------- ENTRANCE FINISHED ----------------
	elif animation.animation == "Entrance":
		#print("finished")
		is_entering = false
		velocity = Vector2.ZERO
		animation.play("Idle")
