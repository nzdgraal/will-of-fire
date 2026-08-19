extends CharacterBody2D

var cur_health := 100

var is_dying = false
var is_taking_damage = false
var is_attacking = false

var body_in_range = false
var body_in_attack_range = false

var attack_target: Node2D = null
var is_bomb_frame: bool = false


@onready var animation: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var bomb: Area2D = $Bomb


func _ready() -> void:
	animation.play("Idle")


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	animation.flip_h = true

	if cur_health <= 0:
		if not is_dying:
			start_death()
		return
	
	# mark the bomb frame so the enemy takes damage at that frame
	if animation.animation == "Attack":
		if animation.frame == 4 and not is_bomb_frame:
			is_bomb_frame = true
		else:
			is_bomb_frame = false
	
	#print(is_bomb_frame)
			

	# Start attacking when the player is in the normal detection range
	if body_in_range and not is_taking_damage and not is_attacking and is_bomb_frame:
		start_attack()

	move_and_slide()


func take_damage(dam):
	if cur_health > 0:
		if not is_dying and not is_attacking:
			is_taking_damage = true
			animation.play("damage")

		cur_health -= dam


func start_death():
	is_dying = true
	animation.play("Death")


func start_attack():
	is_attacking = true
	print(body_in_attack_range, attack_target)
	# Damage immediately when the attack starts
	
	if body_in_attack_range and attack_target != null and is_bomb_frame:
		if attack_target.has_method("take_damage"):
			attack_target.take_damage(10)



func _on_animated_sprite_2d_animation_finished() -> void:
	match animation.animation:
		"damage":
			damage_finish()

		"Death":
			death_finish()

		"Attack":
			attack_finish()


func damage_finish():
	is_taking_damage = false
	animation.play("Idle")


func attack_finish():
	is_attacking = false
	animation.play("Idle")


func death_finish():
	queue_free()


func entered_range(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body_in_range = true


func exited_range(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body_in_range = false


func _on_bomb_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		animation.play("Attack")
		body_in_attack_range = true
		attack_target = body
		if body_in_range and not is_taking_damage and not is_attacking and is_bomb_frame:
			start_attack()


func _on_bomb_body_exited(body: Node2D) -> void:
	if body == attack_target:
		body_in_attack_range = false
		attack_target = null
