extends CharacterBody2D

@export var attack_damage := 10
@export var attack_cooldown := 0.0  # seconds between attacks

signal died

enum State { IDLE, ATTACKING, TAKING_DAMAGE, DEAD }

var cur_health := 100
var state: State = State.IDLE


var attack_target: Node2D = null    # set while the player is inside Bomb (attack range)
var cooldown_left := 0.0

var player_seen = false
var body_following

var run_speed = 200.0
var is_running = false
var should_run = false

var direction = -1

@onready var animation: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape_2d: CollisionShape2D = $CollisionShape2D
@onready var bomb: Area2D = $Bomb

# frame in each attack anim where the hit actually lands
const DAMAGE_FRAME := {
	"Attack": 4,
	"Attack2": 6,
	"Attack3": 4,
}

func _ready() -> void:
	animation.play("Idle")
	animation.animation_finished.connect(_on_animation_finished)
	animation.frame_changed.connect(_on_frame_changed)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
		
	handle_dir()

	if state == State.DEAD:
		return

	if cur_health <= 0:
		_start_death()
		return

	if cooldown_left > 0.0:
		cooldown_left -= delta

	if state == State.IDLE and attack_target != null and cooldown_left <= 0.0:
		_start_attack()
		
	if state == State.IDLE and attack_target == null and player_seen:
		start_following()
		
	if is_running and attack_target != null:
		velocity.x = 0.0
	

	move_and_slide()

func take_damage(dam: int) -> void:
	if state == State.DEAD:
		return
	cur_health -= dam
	if cur_health <= 0:
		_start_death()
		return
	if state != State.ATTACKING:
		state = State.TAKING_DAMAGE
		animation.play("damage")

func _start_death() -> void:
	died.emit()
	state = State.DEAD
	animation.play("Death")

func _start_attack() -> void:
	state = State.ATTACKING
	animation.play(["Attack", "Attack2" , "Attack3"].pick_random())
	
func start_following():
	if body_following and body_following.cur_health > 0:
		is_running = true
		animation.play("Run")
		var x = body_following.position.x
		if position.x < x:
			direction = 1
		else:
			direction = -1

		velocity.x = direction * run_speed


		
func handle_dir():
	if direction == -1:
		animation.flip_h = true
	else:
		animation.flip_h = false
	

func _on_frame_changed() -> void:
	var anim_name := animation.animation
	if not DAMAGE_FRAME.has(anim_name):
		return
	if animation.frame != DAMAGE_FRAME[anim_name]:
		return
	if attack_target and attack_target.has_method("take_damage"):
		attack_target.take_damage(attack_damage)

func _on_animation_finished() -> void:
	match animation.animation:
		"damage":
			state = State.IDLE
			animation.play("Idle")
		"Death":
			queue_free()
		"Attack", "Attack2" , "Attack3":
			cooldown_left = attack_cooldown
			state = State.IDLE
			animation.play("Idle")

func _on_bomb_body_entered(body: Node2D) -> void:

	direction = -1
	if body.has_method("take_damage"):
		attack_target = body

func _on_bomb_body_exited(body: Node2D) -> void:
	if body == attack_target:
		attack_target = null


func _on_bomb_2_body_entered(body: Node2D) -> void:

	direction = 1
	if body.has_method("take_damage"):
		attack_target = body

func _on_bomb_2_body_exited(body: Node2D) -> void:
	if body == attack_target:
		attack_target = null


func _on_range_body_entered(body: Node2D) -> void:
	body_following = body
	player_seen = true
