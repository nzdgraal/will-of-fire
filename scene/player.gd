extends CharacterBody2D


const SPEED = 250.0
const JUMP_VELOCITY = -400.0
const DASH_SPEED = 900.0

var is_dashing = false
var dash_direction = 1
@onready var camera: Camera2D = $Camera2D

var shake_time = 0.0
var shake_strength = 0.0

@onready var animation: AnimatedSprite2D = $animation


func _physics_process(delta: float) -> void:
	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta


	# ---------------- DASH ----------------

	if Input.is_action_just_pressed("dash") and not is_dashing:
		is_dashing = true

		# Remember the direction the player is facing
		if animation.flip_h:
			dash_direction = -1
		else:
			dash_direction = 1

		# Don't move during the preparation frames
		velocity.x = 0

		animation.play("Dash")


	if is_dashing:
		# Don't allow normal movement while dashing
		velocity.x = 0
		velocity.y = 0
		shake_time = 0.1
		shake_strength = 1.0

		# Start moving when the actual dash frame is reached
		if animation.frame > 0 and animation.frame <6:
			velocity.x = dash_direction * DASH_SPEED

		#elif animation.frame == 3:
			#velocity.x = dash_direction * DASH_SPEED

		# Stop on the final frame
		elif animation.frame == 6:
			velocity.x = 0


	# ---------------- NORMAL MOVEMENT ----------------

	else:
		# Jump
		if Input.is_action_just_pressed("ui_accept") and is_on_floor():
			velocity.y = JUMP_VELOCITY


		# Movement
		var direction := Input.get_axis("left", "right")

		if direction:
			velocity.x = direction * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)


		# Flip sprite
		if direction < 0:
			animation.flip_h = true
		elif direction > 0:
			animation.flip_h = false


		# Play animations
		if direction:
			animation.play("Run")
		else:
			animation.play("Idle")


	move_and_slide()
	
	if shake_time > 0:
		shake_time -= delta
		camera.offset = Vector2(
			randf_range(-shake_strength, shake_strength),
			randf_range(-shake_strength, shake_strength)
			)
	else:
		camera.offset = Vector2.ZERO


# ---------------- ANIMATION FINISHED ----------------

func _on_animation_animation_finished() -> void:
	if animation.animation == "Dash":
		is_dashing = false
		velocity.x = 0

		# Choose the correct animation after the dash
		var direction := Input.get_axis("left", "right")

		if direction:
			animation.play("Run")
		else:
			animation.play("Idle")
