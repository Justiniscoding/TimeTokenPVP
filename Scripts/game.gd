extends Node2D

var timeTokenScene = preload("res://Scenes/TimeToken.tscn")
var timePerToken = 10

var hide_mouse_timer = 0

func pause_button():
	if not $CanvasLayer/PopupMenu.visible:
		Engine.time_scale = 0.0

		%"Music Slider".value = Global.music_volume
		%"Sound Slider".value = Global.sound_volume

		$CanvasLayer/PopupMenu.show()
	else:
		$CanvasLayer/PopupMenu.hide()

func change_sound(value: float, is_sound_effects: bool) -> void:
	if is_sound_effects:
		Global.sound_volume = value
	else:
		Global.music_volume = value

	Global.update_volumes()

func _ready() -> void:
	$"CanvasLayer/Health Bar1".init(Global.playerNumber - 1)
	$"CanvasLayer/Health Bar2".init(Global.player2Number - 1)
	$MainThemeLoopPlayer.play()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

	Global.connect("hpChange", hpChange)

	$CanvasLayer/Pause.button_down.connect(pause_button)
	$CanvasLayer/PopupMenu.popup_hide.connect(func(): 
		Engine.time_scale = 1.0)

	%"Music Slider".value_changed.connect(func(value):
		change_sound(value, false))

	%"Sound Slider".value_changed.connect(func(value):
		change_sound(value, true))

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hide_mouse_timer = 2

func hpChange(player_num, _amount):
	var tween: Tween = get_tree().create_tween()
	if player_num == 2:
		tween.tween_property($"CanvasLayer/Health Bar2", "value", Global.p2hp, 0.5)
		$Player2.modulate = Color8(255, 100, 100, 255)
	
		get_tree().create_timer(0.5).connect("timeout", func():
			$Player2.modulate = Color8(255, 255, 255))
	else:
		tween.tween_property($"CanvasLayer/Health Bar1", "value", Global.p1hp, 0.5)
		$Player.modulate = Color8(100, 100, 255)
		get_tree().create_timer(0.5).connect("timeout", func():
			$Player.modulate = Color8(255, 255, 255))
	tween.play()

	await tween.finished
	if Global.p1hp <= 0:
		Global.player_won(2)
	elif Global.p2hp <= 0:
		Global.player_won(1)

var startDelay = 2

func _process(delta: float) -> void:
	if hide_mouse_timer > 0:
		hide_mouse_timer -= delta

		if hide_mouse_timer <= 0:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN

	timePerToken -= delta
	if timePerToken <= 0:
		var timeToken = timeTokenScene.instantiate()
		add_child(timeToken)
		timeToken.position.x = (randf() * 550) - 275
		timeToken.position.y = 50
		timePerToken = 10 + randf() * 8
	startDelay -= delta

	if startDelay <= 0:
		$"Time Demon".modulate.a += (delta) * 0.25
		$"Time Demon".rotation_degrees += delta * 5
	
	if $DeadZone.has_overlapping_bodies():
		for body in $DeadZone.get_overlapping_bodies():
			if body.name == "Player":
				Global.player_won(2)
			if body.name == "Player2":
				Global.player_won(1)
