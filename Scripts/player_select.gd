extends Node2D

const origins = [
	Vector2(160, 137),
	Vector2(326, 137)
]

const TIME_PER_FRAME = 0.075
const LERP_SPEED = 0.15;

var player_nums = [Global.playerNumber - 1, Global.player2Number - 1]
var player_ready := [false, false]
var frame_timers = [0, 0]
var clock_frames = [0, 0]
var clock_targets = [0, 0]
var counting_down = false

var start_timer = 0

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	Global.clear_events()

	if Global.isMultiplayer:
		$"CheckBox cover".visible = true
		$CheckBox.disabled = true

		player_nums = [0, 0]

		Global.on("changeCharacter", func(character_number):
			player_nums[1] = int(character_number))
		Global.on("selectCharacter", func():
			player_ready[1] = true)
		Global.on("deselectCharacter", func():
			player_ready[1] = false)
		Global.on("countdown", func():
			counting_down = true)
		Global.on("countdownReset", func():
			counting_down = false)

	$AudioStreamPlayer2D.play()

func _process(delta: float) -> void:
	if $Back.button_pressed:
		get_tree().change_scene_to_file("res://Scenes/menu.tscn")

	for i in range(0, 2):
		if frame_timers[i] > 0:
			frame_timers[i] -= delta

		var old_pnum = player_nums[i]
		var selected_node = get_node("Player" + str(i + 1) + " Selected")

		if Global.isMultiplayer and i == 0 or not Global.isMultiplayer:
			if Input.is_action_just_pressed("right" + str(i + 1)) and not player_ready[i]:
				if player_nums[i] < 2:
					player_nums[i] += 1
				elif player_nums[i] == 4:
					player_nums[i] -= 1

			if Input.is_action_just_pressed("down" + str(i + 1)) and not player_ready[i]:
				if player_nums[i] == 0:
					player_nums[i] = 4

				elif player_nums[i] == 2:
					player_nums[i] = 3

			if Input.is_action_just_pressed("left" + str(i + 1)) and not player_ready[i]:
				if player_nums[i] > 0 and player_nums[i] < 3:
					player_nums[i] -= 1

				if player_nums[i] == 3:
					player_nums[i] = 4

			if Input.is_action_just_pressed("up" + str(i + 1)) and not player_ready[i]:
				if player_nums[i] == 4:
					player_nums[i] = 0

				if player_nums[i] == 3:
					player_nums[i] = 2

			if Input.is_action_just_pressed("short" + str(i + 1)):
				player_ready[i] = !player_ready[i]

				if player_ready[i]:
					if Global.isMultiplayer:
						Global.emit("selectCharacter", Global.room_name)
				else:
					if Global.isMultiplayer:
						Global.emit("deselectCharacter", Global.room_name)

		if player_nums[i] < 3:
			selected_node.position = lerp(selected_node.position, origins[i] + Vector2(48 * player_nums[i], 0), LERP_SPEED)
		elif player_nums[i] == 3:
			selected_node.position = lerp(selected_node.position, origins[i] + Vector2(96, 54), LERP_SPEED)
		else:
			selected_node.position = lerp(selected_node.position, origins[i] + Vector2(0, 54), LERP_SPEED)

		selected_node.get_node("Checkmark").visible = player_ready[i]

		if player_ready[i]:
			selected_node.pause()
			selected_node.frame = 0
		else:
			if selected_node.is_playing():
				selected_node.play()

		# put back for juan animation purpose
		if player_nums[i] == 4:
			player_nums[i] = old_pnum

		if Global.isMultiplayer and player_nums[i] != old_pnum:
			Global.emit("changeCharacter", Global.room_name, player_nums[i])
		
		if player_nums[i] < 3:
			clock_targets[i] = (11 + player_nums[i]) % 12
		elif player_nums[i] == 3:
			clock_targets[i] = 3
		else:
			clock_targets[i] = 9

		if clock_frames[i] != clock_targets[i] and frame_timers[i] <= 0:
			frame_timers[i] = TIME_PER_FRAME

			if min(clock_frames[i], clock_targets[i]) - (max(clock_frames[i], clock_targets[i]) - 12) < abs(clock_frames[i] - clock_targets[i]):
				clock_frames[i] += sign(clock_frames[i] - clock_targets[i])
			else:
				clock_frames[i] += sign(clock_targets[i] - clock_frames[i])

			clock_frames[i] %= 12
			clock_frames[i] += 12
			clock_frames[i] %= 12

		get_node("Player" + str(i + 1) + " TT").frame = clock_frames[i]

	if player_ready[0] and player_ready[1] and not Global.isMultiplayer or Global.isMultiplayer and counting_down:
		if start_timer == 0:
			$AudioStreamPlayer2D.stop()
			$AudioStreamPlayer2D2.play()
		start_timer += delta
		$Fade.color.a = start_timer / 6.0

		if start_timer > 6:
			Global.playerNumber = player_nums[0] + 1
			Global.player2Number = player_nums[1] + 1

			if Global.isMultiplayer:
				get_tree().change_scene_to_file("res://Scenes/MultiplayerGame.tscn")
				Global.emit("starting", Global.room_name)
			else:
				Global.p2IsAI = $CheckBox.button_pressed
				get_tree().change_scene_to_file("res://Scenes/game.tscn")
	else:
		start_timer = 0
		$Fade.color.a = 0
		if $AudioStreamPlayer2D2.playing:
			$AudioStreamPlayer2D2.stop()
			$AudioStreamPlayer2D.play()
