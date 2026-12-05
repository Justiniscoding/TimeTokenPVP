extends Area2D

var start = load("res://Sound Effects/fire ball conjure.mp3")
var middle = load("res://Sound Effects/fireball swoosh.mp3")
var end = load("res://Sound Effects/explode.mp3")

var player: Node

var speed = 250

var direction = 1
var angle = 0

var timer = 0
var damage = 0

var middleAudio

var did_hit = false


func playAudio(stream, db):
	var audio = AudioStreamPlayer.new()
	audio.bus = "SFX"
	audio.stream = stream
	audio.volume_db = db
	add_child(audio)
	audio.play()
	await audio.finished
	audio.queue_free()

func _ready() -> void:
	playAudio(start, 5)
	await $AnimatedSprite2D.animation_finished
	$AnimatedSprite2D.play("roll")
	middleAudio = AudioStreamPlayer.new()
	middleAudio.bus = "SFX"
	middleAudio.stream = middle
	add_child(middleAudio)
	add_to_group("projectiles")
	middleAudio.play()

func _physics_process(delta: float) -> void:
	timer += delta

	if timer > 1.5:
		$AnimatedSprite2D.play("explode")
		set_physics_process(false)
		if middleAudio:
			middleAudio.stop()
		playAudio(end, 10)
		$AnimatedSprite2D.connect("animation_finished", func():
			player.misses += 5
			queue_free())
		return

	if has_overlapping_bodies():
		for body in get_overlapping_bodies():
			if not body is CharacterBody2D:
				continue

			var playerNumber
			if body.name == "Player":
				playerNumber = 1
			else:				
				playerNumber = 2

			did_hit = true

			if Global.isMultiplayer:
				Global.emit("hitPlayer", Global.room_name, damage, 400 * direction, 0, 0)
			else:
				Global.remove_hp(playerNumber, damage)
				body.targetVel.x = 400 * direction

		$AnimatedSprite2D.play("explode")
		if middleAudio:
			middleAudio.stop()	
		playAudio(end, 10)
		set_physics_process(false)

		$AnimatedSprite2D.connect("animation_finished", func():
			if not did_hit:
				player.misses += 5
			queue_free())


	position.x += direction * speed * delta * cos(angle)
	position.y += direction * speed * delta * sin(angle)
