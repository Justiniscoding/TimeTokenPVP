extends Control

var time_tokens := 0

func get_time_token() -> void:
	if time_tokens != 3:
		time_tokens += 1

		$AnimationPlayer.play_section("move", time_tokens - 1, time_tokens)
		

func use_time_token() -> void:
	time_tokens -= 1

	$AnimationPlayer.play_section_backwards("move", time_tokens, time_tokens + 1)

func can_super() -> bool:
	return time_tokens == 3

func did_super() -> void:
	$AnimationPlayer.play_section_backwards("move", 0, time_tokens)
	time_tokens = 0
