extends Area2D



func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage") and body.name == "Deidara":
		body.take_damage(15)
	queue_free()
