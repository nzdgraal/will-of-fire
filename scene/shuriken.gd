extends Area2D

var speed := 700.0

func _process(delta):
	position.x += speed * delta

func _on_body_entered(body):
	if body.has_method("take_damage"):
		body.take_damage(10)
	queue_free()
