extends Node2D

var player_number := 1
var character_number := 2

func _ready() -> void:
	player_number = Global.winning_player

	character_number = Global.playerNumber if player_number == 1 else Global.player2Number

	$Background.play(str(player_number))

	if character_number == 4:
		$Front.position.y += 35

	await get_tree().create_timer(0.2).timeout
	$Front.play(str(character_number))

	await $Front.animation_finished

	get_tree().create_timer(4).connect("timeout", func():
		if Global.isMultiplayer:
			get_tree().change_scene_to_file("res://Scenes/menu.tscn")
		else:
			get_tree().change_scene_to_file("res://Scenes/PlayerSelect.tscn")
		Global.isMultiplayer = false
		Global.p1hp = 100
		Global.p2hp = 100)
