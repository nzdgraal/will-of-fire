extends Area2D


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage") and body.name != "Itachi":
		body.take_damage(10)
	queue_free()
