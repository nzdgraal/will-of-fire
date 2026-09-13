extends Control
@onready var animation: AnimationPlayer = $AnimationPlayer
@onready var itachi: CharacterBody2D = $"../../Itachi"





# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	animation.play("RESET")


func resume():
	get_tree().paused = false
	animation.play_backwards("blur")
	
func pause():
	get_tree().paused = true
	animation.play("blur")
	
	
func test_esc():
	if Input.is_action_just_pressed("pause") and !get_tree().paused:
		pause()
	elif Input.is_action_just_pressed("pause") and get_tree().paused:
		resume()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	test_esc()


func _on_resume_pressed() -> void:
	resume()


func _on_restart_pressed() -> void:
	if get_tree().paused == true:
		resume()
		get_tree().reload_current_scene()


func _on_exit_pressed() -> void:
	if get_tree().paused == true:
		get_tree().quit()
