extends Node2D

const player_scene = preload("res://Scenes/player.tscn")

const POPULATION_SIZE = 20
const INACTIVITY_TIMEOUT = 15

class AiPlayer:
	var nn: NeuralNetwork
	var fitness: int
	var character: int

var population1: Array[AiPlayer] = []
var population2: Array[AiPlayer] = []
var last_fought = 0

var generation = 1

var top_fitness_1 = 0
var top_fitness_2 = 0

var network: NeuralNetwork
var network2: NeuralNetwork

var useless_timer1 = 0
var last_hp2 = 0

var useless_timer2 = 0
var last_hp1 = 0

func _ready() -> void:
	# TODO: Take this out
	var master_bus = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(master_bus, true) 

	Global.playerNumber = 1
	Global.player2Number = 2

	var p1 := player_scene.instantiate()
	p1.name = "Player"
	p1.position = Vector2(-206, -20)
	add_child(p1)
	$Camera2D.player1 = p1

	var p2 := player_scene.instantiate()
	p2.name = "Player2"
	p2.position = Vector2(217, -20)
	add_child(p2)
	$Camera2D.player2 = p2

	$Player2.ai_disabled = false
	$Player.ai_disabled = false

	for i in range(POPULATION_SIZE):
		var player = AiPlayer.new()

		player.nn = NeuralNetwork.new(7, 2, 10, 6, func(x):
			return max(0, x))

		var player2 = AiPlayer.new()

		player2.nn = NeuralNetwork.new(7, 2, 10, 6, func(x):
			return max(0, x))


		population1.push_back(player)
		population2.push_back(player2)

	network = population1[0].nn
	network2 = population2[0].nn

func calculate_nn() -> void:
	var network_input: Array[float] = [
		$Player2.position.x / 350.0,
		$Player2.position.y / -200.0,
		($Player2.position.x - $Player.position.x) / 300.0,
		($Player2.position.y - $Player.position.y) / 300.0,
		$Player2.velocity.x / 300.0,
		$Player2.velocity.y / 1000.0,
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
		$Player.velocity.x / 300.0,
		$Player.velocity.y / 1000.0,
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

func reset_scene() -> void:
	$Player.position = Vector2(-206, -20)
	$Player2.position = Vector2(217, -20)
	$Camera2D.zoom = Vector2(0.5, 0.5)
	$Camera2D.position = Vector2(24, -7)

	for child in get_children():
		if child.name.begins_with("Fireball") or child.name.begins_with("Crossbow Arrow") or child.name.begins_with("RigidBody"):
			child.queue_free()

	Global.p1hp = 100
	Global.p2hp = 100


func assign_fitness() -> void:
	var fitness1 = 100 - Global.p2hp + 1
	var fitness2 = 100 - Global.p1hp + 1

	if Global.p1hp > Global.p2hp:
		fitness1 += 10
	elif Global.p1hp < Global.p2hp:
		fitness2 += 10
	
	if useless_timer1 <= 0.1:
		fitness1 -= 5
	if useless_timer2 <= 0.1:
		fitness2 -= 5
	
	if Global.p1hp == 0:
		fitness2 += 300
	if Global.p2hp == 0:
		fitness2 += 300

	if $Player in $DeadZone.get_overlapping_bodies():
		fitness1 /= 3.0
	if $Player2 in $DeadZone.get_overlapping_bodies():
		fitness2 /= 3.0

	population1[last_fought].fitness = fitness1
	population2[last_fought].fitness = fitness2

	top_fitness_1 = max(top_fitness_1, fitness1)
	top_fitness_2 = max(top_fitness_2, fitness2)

func evolve() -> void:
	var evolution_pool := [[], []]

	var best1: AiPlayer
	var best1_fitness = -1
	var best2: AiPlayer
	var best2_fitness = -1

	for player in population1:
		if player.fitness > best1_fitness:
			best1 = player
		for i in range(player.fitness):
			evolution_pool[0].push_back(player.nn)
	for player in population2:
		if player.fitness > best2_fitness:
			best2 = player
		for i in range(player.fitness):
			evolution_pool[1].push_back(player.nn)
	
	for i in range(2):
		var new_player_1 = AiPlayer.new()
		new_player_1.character = best1.character
		new_player_1.nn = best1.nn.clone()
		population1.push_back(new_player_1)

		var new_player_2 = AiPlayer.new()
		new_player_2.character = best2.character
		new_player_2.nn = best2.nn.clone()
		population2.push_back(new_player_2)
	
	for pool in evolution_pool:
		for i in range(POPULATION_SIZE - 2):
			var p1: NeuralNetwork = pool.pick_random()
			var p2: NeuralNetwork = pool.pick_random()

			var child: NeuralNetwork = p1.clone()

			var is_mutating = randf() < 0.85;

			for connector_index in range(child.connectors.size()):
				if is_mutating:
					var alpha = randf() * 1.1 - 0.1;
					child.connectors[connector_index].weight = alpha * p1.connectors[connector_index].weight + (1.0 - alpha) * p2.connectors[connector_index].weight
				child.connectors[connector_index].weight += randfn(0.0, 0.25);
			for layer_index in range(child.layers.size()):
				for node_index in range(child.layers[layer_index].nodes.size()):
					if is_mutating:
						var alpha = randf() * 1.1 - 0.1;
						child.layers[layer_index].nodes[node_index].bias = alpha * p1.layers[layer_index].nodes[node_index].bias + (1.0 - alpha) * p2.layers[layer_index].nodes[node_index].bias
					child.layers[layer_index].nodes[node_index].bias += randfn(0.0, 0.25);

			var new_player = AiPlayer.new()
			new_player.nn = child

			if pool == evolution_pool[0]:
				new_player.character = best1.character
				population1.push_back(new_player)
			else:
				new_player.character = best2.character
				population2.push_back(new_player)

	population1.shuffle()
	population2.shuffle()


var reset_cooldown = 0

func start_next_generation() -> void:
	assign_fitness()
	reset_scene()

	last_fought += 1

	if last_fought == POPULATION_SIZE:
		last_fought = 0
		evolve()
		generation += 1

	network = population1[last_fought].nn
	network2 = population2[last_fought].nn

	calculate_nn()

	solve_timer = 1 / 20.0
	useless_timer1 = INACTIVITY_TIMEOUT
	useless_timer2 = INACTIVITY_TIMEOUT

	reset_cooldown = 1

func _process(delta: float) -> void:
	if Input.is_action_pressed("ui_text_backspace"):
		Engine.time_scale = 1
	else:
		Engine.time_scale = 8

	if reset_cooldown > 0:
		reset_cooldown -= delta
	
	if useless_timer1 >= 0:
		useless_timer1 -= delta

		if Global.p2hp != last_hp2:
			last_hp2 = Global.p2hp
			useless_timer1 = INACTIVITY_TIMEOUT

	if useless_timer2 >= 0:
		useless_timer2 -= delta

		if Global.p1hp != last_hp1:
			last_hp1 = Global.p1hp
			useless_timer2 = INACTIVITY_TIMEOUT

	if useless_timer2 < 0 and useless_timer1 < 0:
		start_next_generation()

	if (Input.is_action_just_pressed("Set1") or $DeadZone.has_overlapping_bodies() or $CanvasLayer/New.button_pressed or Global.p1hp <= 0 or Global.p2hp <= 0) and reset_cooldown <= 0:
		start_next_generation()

	if $CanvasLayer/Replay.button_pressed:
		reset_scene()

		calculate_nn()
		solve_timer = 1 / 20.0

	if $CanvasLayer/Export.button_pressed:
		DisplayServer.clipboard_set("1\n" + network.save_weights() + "\n2\n" + network2.save_weights())

	if solve_timer <= 0:
		calculate_nn()

		solve_timer = 1 / 20.0
	else:
		solve_timer -= delta
	
	$CanvasLayer/Label.text = "Generation: " + str(generation) + "\nCurrent index: " + str(last_fought + 1) + "\nP1 Top fitness: " + str(top_fitness_1) + "\nP2 Top fitness: " + str(top_fitness_2)
