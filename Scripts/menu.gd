extends Node2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	$AudioStreamPlayer2D.play()
	# $"Multiplayer Button".connect("button_down", func(): 
	# 	Global.isMultiplayer = true
	# 	get_tree().change_scene_to_file("res://Scenes/MultiplayerGame.tscn"))
	# $"ai button".connect("button_down", func(): 
	# 	get_tree().change_scene_to_file("res://Scenes/ai_game.tscn"))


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

	if Input.is_action_just_pressed("Set1"):
		print("enter")
		$AudioStreamPlayer2D.stop()
		get_tree().change_scene_to_file("res://Scenes/PlayerSelect.tscn")
	pass


func _on_button_button_down() -> void:
	print("enter")
	$AudioStreamPlayer2D.stop()
	get_tree().change_scene_to_file("res://Scenes/PlayerSelect.tscn")
	pass # Replace with function body.
