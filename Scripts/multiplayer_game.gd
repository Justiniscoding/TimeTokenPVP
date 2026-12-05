extends Node2D

var dummy_scene = preload("res://Scenes/DummyPlayer.tscn")

var player
var otherPlayers

func hpChange(player_num, _amount):
	var tween: Tween = get_tree().create_tween()
	if player_num == 2:
		tween.tween_property($"CanvasLayer/Health Bar2", "value", Global.p2hp, 0.5)
		$DummyPlayer.modulate = Color8(255, 100, 100, 255)
	
		get_tree().create_timer(0.5).connect("timeout", func():
			$DummyPlayer.modulate = Color8(255, 255, 255))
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

func playerMove(x: String, y: String, facing: String, anim: String) -> void:
	$DummyPlayer.targetPosition = Vector2(int(x), int(y))
	$DummyPlayer.facing = facing

	if $DummyPlayer.get_node("AnimatedSprite2D").animation != anim:
		$DummyPlayer.get_node("AnimatedSprite2D").play(anim)

func playerHit(damage: String, x: String, y: String, stun: String) -> void:
	Global.remove_hp(1, int(damage))

	if Global.p1hp <= 0:
		Global.emit("lose", Global.room_name)
		Global.player_won(2)

	player.targetVel.x += int(x)
	player.targetVel.y += int(y)

	if stun and stun != "0":
		player.stun.reset(int(stun))

func _ready() -> void:
	Global.clear_events()

	Global.hpChange.connect(hpChange)

	$"CanvasLayer/Health Bar1".init(Global.playerNumber - 1)
	$"CanvasLayer/Health Bar2".init(Global.player2Number - 1)

	var dummy = dummy_scene.instantiate()

	dummy.name = "DummyPlayer"
	dummy.player_number = Global.player2Number
	dummy.position = Vector2(286, -34)
	add_child(dummy)

	$Camera2D.player2 = dummy

	player = $Player

	$DummyPlayer.get_node("AnimatedSprite2D").play("idle" + str(Global.player2Number))

	$CanvasLayer/Pause.button_down.connect($CanvasLayer/PopupMenu.toggle)

	if Global.multi_p2:
		var temp = player.position

		player.position = $DummyPlayer.position
		$DummyPlayer.position = temp

	Global.on("playerMove", playerMove)
	Global.on("hit", playerHit)
	Global.on("win", func(): 
		Global.player_won(1))

var lastUpdate = 0

func _process(delta: float) -> void:
	if !player:
		return
	
	if $DeadZone.has_overlapping_bodies():
		for body in $DeadZone.get_overlapping_bodies():
			if body.name == "Player":
				Global.emit("lose", Global.room_name)
				Global.player_won(2)
				set_process(false)

	lastUpdate += delta

	if lastUpdate >= 1 / 20.0:
		lastUpdate = 0

		var anim = player.get_node("AnimatedSprite2D").animation

		Global.emit("playerMove", Global.room_name, player.position.x, player.position.y, player.facing, anim)
