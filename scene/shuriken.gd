extends RigidBody2D

var speed: float = 700
var angle = 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	rotate(delta * speed / 100)
	linear_velocity = Vector2(speed*delta*100,0)
