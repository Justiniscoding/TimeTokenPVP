extends Sprite2D

func _process(_delta: float) -> void:
	if $Back.button_pressed:
		get_tree().change_scene_to_file.call_deferred("res://Scenes/menu.tscn")
