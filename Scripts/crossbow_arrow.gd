extends Area2D

const speed = 550
const gravity_amount = 330

var direction = 1
var angle = 0

var damage = 0

var player

var startTimer = 0

func _ready() -> void:
	add_to_group("projectiles")
	if direction == 1:
		$Sprite2D.flip_h = true

func _process(delta: float) -> void:
	startTimer += delta

	position.x += speed * delta * direction * cos(angle)
	position.y += speed * delta * direction * sin(angle)

	if startTimer > 5:
		queue_free()

	if has_overlapping_bodies():
		for body in get_overlapping_bodies():
			if body is CharacterBody2D:
				var playerNumber = 1 if body.name == "Player" else 2

				if Global.isMultiplayer:
					Global.emit("hitPlayer", Global.room_name, damage, 1000 * direction, 0, 0)
				else:
					Global.remove_hp(playerNumber, damage)
					body.targetVel.x = 1000 * direction
					# set_process(false)
					# reparent(body)
					# return
		queue_free()
