extends Node2D

var network: NeuralNetwork
var network2: NeuralNetwork

func _ready() -> void:
	# TODO: Take this out
	var master_bus = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(master_bus, true) 


	$Player2.ai_disabled = false
	$Player.ai_disabled = false

	# INPUTS: currentx, currenty, other x dist, other y dist, velx, vely, can double jump
	network = NeuralNetwork.new(7, 3, 10, 6, func(x): 
		return max(0, x))
	network2 = NeuralNetwork.new(7, 3, 10, 6, func(x): 
		return max(0, x))

func calculate_nn() -> void:
	var network_input: Array[float] = [
		$Player2.position.x / 350.0,
		$Player2.position.y / -200.0,
		($Player2.position.x - $Player.position.x) / 300.0,
		($Player2.position.y - $Player.position.y) / 300.0,
		$Player2.velocity.x / 100.0,
		$Player2.velocity.y / 100.0,
		1.0 if $Player2.canDoubleJump or $Player2.is_on_floor() else 0.0
	]

	var results = network2.solve(network_input)

	$Player2.ai_inputs = {
		right = results[0],
		left = results[1],
		up = results[2],
		short = results[3],
		range = results[4],
	}

	network_input = [
		$Player.position.x / 350.0,
		$Player.position.y / -200.0,
		($Player.position.x - $Player2.position.x) / 300.0,
		($Player.position.y - $Player2.position.y) / 300.0,
		$Player.velocity.x / 100.0,
		$Player.velocity.y / 100.0,
		1.0 if $Player.canDoubleJump or $Player.is_on_floor() else 0.0
	]

	results = network.solve(network_input)

	$Player.ai_inputs = {
		right = results[0],
		left = results[1],
		up = results[2],
		short = results[3],
		range = results[4],
	}

var solve_timer = 0

func _process(delta: float) -> void:
	if Input.is_action_just_pressed("Set1"):
		network = NeuralNetwork.new(7, 3, 10, 6, func(x): 
			return max(0, x))
		network2 = NeuralNetwork.new(7, 3, 10, 6, func(x): 
			return max(0, x))
		$Player.position = Vector2(-206, -44)
		$Player2.position = Vector2(217, -44)

		calculate_nn()

		solve_timer = 1 / 20.0



	if solve_timer <= 0:
		calculate_nn()

		solve_timer = 1 / 20.0
	else:
		solve_timer -= delta
