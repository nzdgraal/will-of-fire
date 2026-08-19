extends ProgressBar


@export var player: CharacterBody2D
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	max_value = 100
	value = player.cur_health
	position = Vector2(30,30)
	


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if is_instance_valid(player):
		value = player.cur_health
