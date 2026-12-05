extends Area2D

var player: Node

func _ready() -> void:
	$AudioStreamPlayer.play()
	$AnimatedSprite2D.play()
	add_to_group("projectiles")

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
					Global.emit("hitPlayer", Global.room_name, 5, 0, 0, 45)
				else:
					Global.remove_hp(playerNumber, 10)
					body.stun.reset(90)

	if not $AnimatedSprite2D.is_playing():
		if not didStun:
			player.misses += 2
		else:
			player.misses -= 10
		queue_free()
