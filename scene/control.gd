extends Control

var margin: int = 5
var width: int = 65
var height: int = 6
var stroke: int = 1

var damage: int = 0
var damaged: int = (damage * width) / 100.0


func update_damage(value: int) -> void:
	damage = value
	damaged = (damage * width) / 100.0

func _draw() -> void:
	
	draw_rect(Rect2(Vector2(margin - stroke, margin - stroke), Vector2(width + (2 * stroke), height + (2 * stroke))), Color.BLACK)
	draw_rect(Rect2(Vector2(margin, margin), Vector2(width, height)), Color.WHITE)
	draw_rect(Rect2(Vector2(margin, margin), Vector2(width - damaged,height)), Color.RED)

func _ready() -> void:
	queue_redraw()

func _process(delta: float) -> void:
	pass
