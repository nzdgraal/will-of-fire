extends Control
var margin = 5
var width = 80
var height = 8
var stroke = 1

var damage = 0
var damaged = (damage * width) / 100
func _draw() -> void:
	draw_rect(Rect2(Vector2(margin - stroke, margin - stroke), Vector2(width + (2 * stroke), height + (2 * stroke))), Color.BLACK)
	draw_rect(Rect2(Vector2(margin, margin), Vector2(width, height)), Color.WHITE)
	draw_rect(Rect2(Vector2(margin, margin), Vector2(width - damaged,height)), Color.RED)

func _ready() -> void:
	queue_redraw()
	
func change_health_bar(dam):
	damage = dam
	


func _process(delta: float) -> void:
	pass
