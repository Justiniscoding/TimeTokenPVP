extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	Global.isMultiplayer = false
	$AudioStreamPlayer2D.play()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if $Play.is_hovered():
		$StartScene.frame = 2
	elif $Online.is_hovered():
		$StartScene.frame = 1
	elif $Tutorial.is_hovered():
		$StartScene.frame = 0
	else:
		$StartScene.frame = 3
	
	if $Play.button_pressed:
		get_tree().change_scene_to_file("res://Scenes/PlayerSelect.tscn")
	elif $Online.button_pressed:
		get_tree().change_scene_to_file("res://Scenes/MultiplayerMenu.tscn")
	elif $Tutorial.button_pressed:
		get_tree().change_scene_to_file("res://tutorial.tscn")

	# if Input.is_action_just_pressed("Set1"):
	# 	$AudioStreamPlayer2D.stop()
	# 	get_tree().change_scene_to_file("res://Scenes/PlayerSelect.tscn")
	# pass


func _on_button_button_down() -> void:
	print("enter")
	$AudioStreamPlayer2D.stop()
	get_tree().change_scene_to_file("res://Scenes/PlayerSelect.tscn")
	pass # Replace with function body.
