extends Node2D

const origins = [
	Vector2(195, 144),
	Vector2(361, 144)
]

const TIME_PER_FRAME = 0.075
const LERP_SPEED = 0.15;

var player_nums = [Global.playerNumber - 1, Global.player2Number - 1]
var frame_timers = [0, 0]
var clock_frames = [0, 0]
var clock_targets = [0, 0]

func _ready() -> void:
	$AudioStreamPlayer2D.play()

func _process(delta: float) -> void:
	for i in range(0, 2):
		if frame_timers[i] > 0:
			frame_timers[i] -= delta

		if Input.is_action_just_pressed("right" + str(i + 1)):
			if player_nums[i] < 2:
				player_nums[i] += 1
			elif player_nums[i] == 4:
				player_nums[i] -= 1

		# for animation that you can't pick juan
		var old_pnum = 0

		if Input.is_action_just_pressed("down" + str(i + 1)):
			if player_nums[i] == 0:
				old_pnum = player_nums[i]
				player_nums[i] = 4
				pass

			elif player_nums[i] == 2:
				player_nums[i] = 3

		if Input.is_action_just_pressed("left" + str(i + 1)):
			if player_nums[i] > 0 and player_nums[i] < 3:
				player_nums[i] -= 1

			if player_nums[i] == 3:
				old_pnum = player_nums[i]
				player_nums[i] = 4
				pass

		if Input.is_action_just_pressed("up" + str(i + 1)):
			if player_nums[i] == 4:
				player_nums[i] = 0

			if player_nums[i] == 3:
				player_nums[i] = 2

		var selected_node = get_node("Player" + str(i + 1) + " Selected")

		if player_nums[i] < 3:
			selected_node.position = lerp(selected_node.position, origins[i] + Vector2(48 * player_nums[i], 0), LERP_SPEED)
		elif player_nums[i] == 3:
			selected_node.position = lerp(selected_node.position, origins[i] + Vector2(96, 54), LERP_SPEED)
		else:
			selected_node.position = lerp(selected_node.position, origins[i] + Vector2(0, 54), LERP_SPEED)

		# put back for animation purpose
		if player_nums[i] == 4:
			player_nums[i] = old_pnum
		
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

	if Input.is_action_just_pressed("Set1"):
		Global.playerNumber = player_nums[0] + 1
		Global.player2Number = player_nums[1] + 1
		get_tree().change_scene_to_file("res://Scenes/Countdown.tscn")
