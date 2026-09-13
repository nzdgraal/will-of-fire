extends TextureProgressBar
@export var player2:CharacterBody2D

# Called when the node enters the scene tree for the first time.
func _ready() -> void:

	player2.damaged.connect(update)
	update()
	
func update():
	value = player2.cur_health
