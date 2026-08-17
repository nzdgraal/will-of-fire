extends Area2D

@onready var animation: AnimatedSprite2D = $AnimatedSprite2D
var flipH = 1
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	animation.play("fire_ball")
	scale = Vector2(flipH,1)


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
	
	


func _on_animated_sprite_2d_animation_finished() -> void:
	queue_free()
