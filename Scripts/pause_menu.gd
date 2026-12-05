extends Popup

func toggle():
	if not visible:
		Engine.time_scale = 0.0

		%"Music Slider".value = Global.music_volume
		%"Sound Slider".value = Global.sound_volume

		show()
	else:
		hide()

func change_sound(value: float, is_sound_effects: bool) -> void:
	if is_sound_effects:
		Global.sound_volume = value
	else:
		Global.music_volume = value

	Global.update_volumes()

func _ready() -> void:
	popup_hide.connect(func(): 
		Engine.time_scale = 1.0)

	%"Music Slider".value_changed.connect(func(value):
		change_sound(value, false))

	%"Sound Slider".value_changed.connect(func(value):
		change_sound(value, true))
