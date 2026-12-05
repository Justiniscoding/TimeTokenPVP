extends Popup

func toggle():
	if not visible:
		Engine.time_scale = 0.0

		%"Music Slider".value = Global.music_volume
		%"Sound Slider".value = Global.sound_volume

		get_parent().get_node("Pause Display").visible = true
		show()
	else:
		get_parent().get_node("Pause Display").visible = false
		hide()

func change_sound(value: float, is_sound_effects: bool) -> void:
	if is_sound_effects:
		Global.sound_volume = value
	else:
		Global.music_volume = value

	Global.update_volumes()

func _ready() -> void:
	popup_hide.connect(func(): 
		get_parent().get_node("Pause Display").visible = false
		Engine.time_scale = 1.0)

	%"Music Slider".value_changed.connect(func(value):
		change_sound(value, false))

	%"Sound Slider".value_changed.connect(func(value):
		change_sound(value, true))

	$Back.pressed.connect(func():
		Global.p1hp = 100
		Global.p2hp = 100
		Engine.time_scale = 1.0
		get_tree().change_scene_to_file.call_deferred("res://Scenes/menu.tscn"))

	$Resume.pressed.connect(func():
		hide())
