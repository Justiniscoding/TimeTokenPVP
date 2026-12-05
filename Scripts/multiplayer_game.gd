extends Node2D

var player
var otherPlayers

func playerMove(x: String, y: String, facing: String, anim: String) -> void:
	$DummyPlayer.targetPosition = Vector2(int(x), int(y))
	$DummyPlayer.facing = facing

	if $DummyPlayer.get_node("AnimatedSprite2D").animation != anim:
		$DummyPlayer.get_node("AnimatedSprite2D").play(anim)

func playerHit(damage: String, x: String, y: String, stun: String) -> void:
	player.targetVel.x += int(x)
	player.targetVel.y += int(y)

	if stun and stun != "0":
		player.stun.reset(int(stun))

func _ready() -> void:
	Global.clear_events()

	player = $Player

	if Global.multi_p2:
		var temp = player.position

		player.position = $DummyPlayer.position
		$DummyPlayer.position = temp

	Global.on("playerMove", playerMove)
	Global.on("hit", playerHit)

var lastUpdate = 0

func _process(delta: float) -> void:
	if !player:
		return

	lastUpdate += delta

	if lastUpdate >= 1 / 20.0:
		lastUpdate = 0

		var anim = player.get_node("AnimatedSprite2D").animation

		Global.emit("playerMove", Global.room_name, player.position.x, player.position.y, player.facing, anim)
