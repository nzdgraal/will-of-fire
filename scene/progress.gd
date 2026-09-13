extends ProgressBar
@export var player:CharacterBody2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	player.damaged.connect(update)
	update()
	
func update():
	value = player.cur_health
