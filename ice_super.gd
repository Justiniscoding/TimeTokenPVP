extends Area2D

var player: Node

func _ready() -> void:
	print("start")
	if Global.iceSuperDirection == 1:
		$AnimatedSprite2D.flip_h = false
	else:
		$AnimatedSprite2D.flip_h = true
	$AnimatedSprite2D.play()

var didStun = false

func _physics_process(_delta: float) -> void:
	if has_overlapping_bodies():
		for body in get_overlapping_bodies():
			var playerNumber
			if body.name == "Player":
				playerNumber = 1
			else:
				playerNumber = 2

			if not didStun:
				didStun = true

				if Global.isMultiplayer:
					Global.emit("hitPlayer", Global.room_name, 20, 0, 0, 0)
				else:
					Global.remove_hp(playerNumber, 20)
					

	if not $AnimatedSprite2D.is_playing():
		if not didStun:
			player.misses += 2
		else:
			player.misses -= 10
		queue_free()
