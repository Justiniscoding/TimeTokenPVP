extends Area2D

var hasBeenPickedUp = false
var playerNode
var teleTo
var beenPlaced = false

var debounce = 0

@export var original := false

var isTeleporting = false

func _ready() -> void:
	if not original:
		$AudioStreamPlayer2D.play()


func teleport() -> void:
	playerNode.hasTime = false
	isTeleporting = true
	playerNode.get_node("AnimatedSprite2D").material.set_shader_parameter("enabled", true)

	if playerNode.name == "Player":
		get_parent().get_node("CanvasLayer/Super1").use_time_token()
	else:
		get_parent().get_node("CanvasLayer/Super2").use_time_token()

func _process(delta: float) -> void:
	if isTeleporting:
		var time = playerNode.get_node("AnimatedSprite2D").material.get_shader_parameter("time")

		if time >= 0.5:
			playerNode.get_node("AnimatedSprite2D").material.set_shader_parameter("enabled", false)
			playerNode.position = teleTo
			playerNode.canDoubleJump = true
			playerNode.get_node("AnimatedSprite2D").material.set_shader_parameter("time", 0.0)
			queue_free()
			return

		playerNode.get_node("AnimatedSprite2D").material.set_shader_parameter("time", time + delta * 3.0)
		return

	if debounce > 0:
		debounce -= delta

	if hasBeenPickedUp:
		var pnum = "1" if playerNode.name == "Player" else "2"
		var can_super = get_parent().get_node("CanvasLayer/Super" + pnum).can_super()

		if Input.is_action_just_released("down" + pnum) and not beenPlaced and not can_super:
			teleTo = playerNode.position
			beenPlaced = true
			debounce = 0.5
		elif Input.is_action_just_released("down" + pnum) and beenPlaced and debounce < 0 and not can_super:
			teleport()

func _on_body_entered(body: Node2D) -> void:
	if body.name.begins_with("Player"):
		if body.name == "Player":
			get_parent().get_node("CanvasLayer/Super1").get_time_token()
		else:
			get_parent().get_node("CanvasLayer/Super2").get_time_token()
		hasBeenPickedUp = true
		playerNode = body
		$CollisionShape2D.set_deferred("disabled", true)
		$CollisionShape2D/AnimatedSprite2D.visible = false
		if body.hasTime:
			queue_free()
		body.hasTime = true
