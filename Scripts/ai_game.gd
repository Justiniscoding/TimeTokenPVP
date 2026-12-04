extends Node2D

const player_scene = preload("res://Scenes/player.tscn")

const POPULATION_SIZE = 40
const INACTIVITY_TIMEOUT = 15

const INPUT_NODES = 13
const HIDDEN_LAYERS = 1
const HIDDEN_NODES = 10
const OUTPUT_NODES = 5

class AiPlayer:
	var nn: NeuralNetwork
	var fitness: int
	var character: int

var population1: Array[AiPlayer] = []
var population2: Array[AiPlayer] = []
var last_fought = 0

var generation = 1

var last_fitness_1 := 0.0
var last_fitness_2 := 0.0
var top_fitness_1 = 0
var top_fitness_2 = 0

var network: NeuralNetwork
var network2: NeuralNetwork

var facing_timer1 = 0
var facing_timer2 = 0

var useless_timer1 = 0
var last_hp2 = 0

var useless_timer2 = 0
var last_hp1 = 0

var game_time := 0.0

func leakyReLU(x: float) -> float:
	if x >= 0:
		return x

	return x / 100.0

var training_data = []

func _ready() -> void:
	# TODO: Take this out
	var master_bus = AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(master_bus, true) 

	Global.playerNumber = 3
	Global.player2Number = 1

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

	# $Player2.ai_disabled = false
	$Player.ai_disabled = false

	for i in range(POPULATION_SIZE):
		var player = AiPlayer.new()

		player.nn = NeuralNetwork.new(INPUT_NODES, HIDDEN_LAYERS, HIDDEN_NODES, OUTPUT_NODES, leakyReLU)

		var player2 = AiPlayer.new()

		player2.nn = NeuralNetwork.new(INPUT_NODES, HIDDEN_LAYERS, HIDDEN_NODES, OUTPUT_NODES, leakyReLU)

		population1.push_back(player)
		population2.push_back(player2)

	network = population1[0].nn
	network2 = population2[1].nn

	network.load_weights(FileAccess.get_file_as_string("./trained_ai.txt"))

	# var data = JSON.parse_string(FileAccess.get_file_as_string("./training_data.txt"))

	# for i in range(2000):
	# 	network2.train(data.pick_random(), 0.01)

	# set_process(false)

func calculate_nn() -> void:
	var projectile_coords = Vector2.ZERO
	var projectile_dist = 99999

	for child in get_children():
		if child.name.begins_with("RigidBody") or child.name.begins_with("Fireball") or child.name.begins_with("Crossbow") or child.name.begins_with("Lightning"):
			var distance = ($Player2.position - child.position).length()
			if distance < projectile_dist:
				projectile_dist = distance
				projectile_coords = ($Player2.position - child.position) / Vector2(400.0, 400.0)
	
	# var network_input: Array[float] = [
	# 	$Player2.position.x / 350.0,
	# 	$Player2.position.y / -200.0,
	# 	($Player2.position.x - $Player.position.x) / 300.0,
	# 	($Player2.position.y - $Player.position.y) / 300.0,
	# 	$Player2.velocity.x / 300.0,
	# 	$Player2.velocity.y / 1000.0,
	# 	1.0 if $Player2.canDoubleJump or $Player2.is_on_floor() else 0.0,
	# 	Global.p2hp / 100.0,
	# 	Global.p1hp / 100.0,
	# 	$Player2.weaponState / 3.0,
	# 	$Player.weaponState / 3.0,
	# 	projectile_coords.x,
	# 	projectile_coords.y,
	# ]


	# var results = network2.solve(network_input)
	#
	# print(results.slice(3, 5))

	# $Player2.ai_inputs = {
	# 	right = results[0],
	# 	left = results[1],
	# 	up = results[2],
	# 	short = results[3],
	# 	range = results[4],
	# }

	projectile_coords = Vector2.ZERO
	projectile_dist = 99999

	for child in get_children():
		if child.name.begins_with("RigidBody") or child.name.begins_with("Fireball") or child.name.begins_with("Crossbow") or child.name.begins_with("Lightning"):
			var distance = ($Player.position - child.position).length()
			if distance < projectile_dist:
				projectile_dist = distance
				projectile_coords = ($Player.position - child.position) / Vector2(400.0, 400.0)
	

	var network_input = [
		$Player.position.x / 350.0,
		$Player.position.y / -200.0,
		($Player.position.x - $Player2.position.x) / 300.0,
		($Player.position.y - $Player2.position.y) / 300.0,
		$Player.velocity.x / 300.0,
		$Player.velocity.y / 1000.0,
		1.0 if $Player.canDoubleJump or $Player.is_on_floor() else 0.0,
		Global.p1hp / 100.0,
		Global.p2hp / 100.0,
		$Player.weaponState / 3.0,
		$Player2.weaponState / 3.0,
		projectile_coords.x,
		projectile_coords.y
	]

	# var player_actions = [
	# 	Input.get_action_strength("right1"),
	# 	Input.get_action_strength("left1"),
	# 	Input.get_action_strength("up1"),
	# 	Input.get_action_strength("short1"),
	# 	Input.get_action_strength("range1")
	# ]

	# training_data.push_back({
	# 	input = network_input,
	# 	output = player_actions
	# })

	var results = network.solve(network_input)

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
		if child.name.begins_with("Fireball") or child.name.begins_with("Crossbow Arrow") or child.name.begins_with("RigidBody") or child.name.begins_with("Lightning"):
			child.queue_free()

	Global.p1hp = 100
	Global.p2hp = 100

	game_time = 0

	$Player.misses = 0
	$Player2.misses = 0


func assign_fitness() -> void:
	var p1_dmg = 100 - Global.p2hp
	var p2_dmg = 100 - Global.p1hp

	var fitness1 = 15 * p1_dmg - 3 * p2_dmg - $Player.misses * 1.5
	var fitness2 = 15 * p2_dmg - 3 * p1_dmg - $Player2.misses * 1.5

	print("misses: ", $Player.misses, " ", $Player2.misses)

	if game_time > 5:
		fitness1 += (facing_timer1 / game_time) * 5.0
		fitness2 += (facing_timer2 / game_time) * 5.0
	
	if Global.p1hp <= 0:
		fitness2 += 100 + max(0, game_time - 45)
	elif Global.p2hp <= 0:
		fitness1 += 100 + max(0, game_time - 45)

	if $Player in $DeadZone.get_overlapping_bodies():
		fitness1 -= 150

	if $Player2 in $DeadZone.get_overlapping_bodies():
		fitness2 -= 150

	population1[last_fought].fitness = fitness1
	population2[last_fought].fitness = fitness2

	top_fitness_1 = max(top_fitness_1, fitness1)
	top_fitness_2 = max(top_fitness_2, fitness2)

	last_fitness_1 = fitness1
	last_fitness_2 = fitness2

func evolve() -> void:
	var evolution_pool := [[], []]

	var best1: AiPlayer
	var best1_fitness = -999999
	var best2: AiPlayer
	var best2_fitness = -999999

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

	population1.clear()
	population2.clear()
	
	for i in range(4):
		var new_player_1 = AiPlayer.new()
		new_player_1.character = best1.character
		new_player_1.nn = best1.nn.clone()
		population1.push_back(new_player_1)

		var new_player_2 = AiPlayer.new()
		new_player_2.character = best2.character
		new_player_2.nn = best2.nn.clone()
		population2.push_back(new_player_2)
	
	for pool in evolution_pool:
		for i in range(POPULATION_SIZE - 4):
			if pool.size() < 2:
				break
			var p1: NeuralNetwork = pool.pick_random()
			var p2: NeuralNetwork = pool.pick_random()

			pool.erase(p1)
			pool.erase(p2)

			var child: NeuralNetwork = p1.clone()

			var is_mutating = randf() < 0.85;

			for connector_index in range(child.connectors.size()):
				if is_mutating:
					# var alpha = randf() * 1.1 - 0.1;
					var alpha = 0.5;
					child.connectors[connector_index].weight = alpha * p1.connectors[connector_index].weight + (1.0 - alpha) * p2.connectors[connector_index].weight

				if randf() <= 0.1:
					child.connectors[connector_index].weight += randfn(0.0, 0.20);
				if randf() <= 0.005:
					child.connectors[connector_index].weight = randfn(0.0, 0.5);
			for layer_index in range(child.layers.size()):
				for node_index in range(child.layers[layer_index].nodes.size()):
					if is_mutating:
						# var alpha = randf() * 1.1 - 0.1;
						var alpha = 0.5;
						child.layers[layer_index].nodes[node_index].bias = alpha * p1.layers[layer_index].nodes[node_index].bias + (1.0 - alpha) * p2.layers[layer_index].nodes[node_index].bias

					if randf() <= 0.1:
						child.layers[layer_index].nodes[node_index].bias += randfn(0.0, 0.20);
					if randf() <= 0.005:
						child.layers[layer_index].nodes[node_index].bias = randfn(0.0, 0.5)

			var new_player = AiPlayer.new()
			new_player.nn = child

			if pool == evolution_pool[0]:
				new_player.character = best1.character
				population1.push_back(new_player)
			else:
				new_player.character = best2.character
				population2.push_back(new_player)
	
	for i in range(POPULATION_SIZE - population1.size()):
		if i == 0:
			print("Adding ", POPULATION_SIZE - population1.size(), " random networks to population1")
		var new_player = AiPlayer.new()
		new_player.nn = NeuralNetwork.new(INPUT_NODES, HIDDEN_LAYERS, HIDDEN_NODES, OUTPUT_NODES, leakyReLU)
		population1.push_back(new_player)

	for i in range(POPULATION_SIZE - population2.size()):
		if i == 0:
			print("Adding ", POPULATION_SIZE - population2.size(), " random networks to population2")
		var new_player = AiPlayer.new()
		new_player.nn = NeuralNetwork.new(INPUT_NODES, HIDDEN_LAYERS, HIDDEN_NODES, OUTPUT_NODES, leakyReLU)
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
	facing_timer1 = 0
	facing_timer2 = 0

	reset_cooldown = 1

func _process(delta: float) -> void:
	game_time += delta

	if Input.is_action_pressed("ui_text_backspace"):
		Engine.time_scale = 1
	else:
		Engine.time_scale = 1

	if Input.is_action_just_pressed("Set1"):
		reset_scene()

	if reset_cooldown > 0:
		reset_cooldown -= delta
	
	# if useless_timer1 >= 0:
	# 	useless_timer1 -= delta
	#
	# 	if Global.p2hp != last_hp2:
	# 		last_hp2 = Global.p2hp
	# 		useless_timer1 = INACTIVITY_TIMEOUT
	#
	# if useless_timer2 >= 0:
	# 	useless_timer2 -= delta
	#
	# 	if Global.p1hp != last_hp1:
	# 		last_hp1 = Global.p1hp
	# 		useless_timer2 = INACTIVITY_TIMEOUT

	if $Player.facing != sign($Player.position.x - $Player2.position.x):
		facing_timer1 += delta
	if $Player2.facing != sign($Player2.position.x - $Player.position.x):
		facing_timer2 += delta
	
	if Input.is_action_just_pressed("ui_text_backspace"):
		var file = FileAccess.open("./training_data.txt", FileAccess.WRITE)
		if file:
			file.store_string(JSON.stringify(training_data))

	# if useless_timer2 < 0 and useless_timer1 < 0:
	# 	start_next_generation()

	# if (Input.is_action_just_pressed("Set1") or $DeadZone.has_overlapping_bodies() or Global.p1hp <= 0 or Global.p2hp <= 0) and reset_cooldown <= 0:
	# 	start_next_generation()
	#
	if $CanvasLayer/Replay.button_pressed:
		reset_scene()

		calculate_nn()
		solve_timer = 1 / 20.0

	if $CanvasLayer/Export.button_pressed:
		var file = FileAccess.open("./population.txt", FileAccess.WRITE)
		if file:
			file.store_string(str(generation) + "\n")
			for player in population1:
				file.store_string(player.nn.save_weights() + "\n")
			for player in population2:
				file.store_string(player.nn.save_weights() + "\n")
			file.close()
		else:
			print(FileAccess.get_open_error())
	
	if $CanvasLayer/Load.button_pressed:
		reset_scene()
		var f := FileAccess.get_file_as_string("./population.txt").split("\n")

		for i in range(1, f.size() - 1):
			var nn = NeuralNetwork.new(INPUT_NODES, HIDDEN_LAYERS, HIDDEN_NODES, OUTPUT_NODES, leakyReLU)
			nn.load_weights(f[i])
			if i < 41:
				population1[i - 1].nn = nn
			else:
				population2[i - 41].nn = nn

		generation = int(f[0])
		last_fought = 0

	if solve_timer <= 0:
		calculate_nn()

		solve_timer = 1 / 20.0
	else:
		solve_timer -= delta

	$CanvasLayer/Label.text = "Generation: " + str(generation) + "\nCurrent index: " + str(last_fought + 1) + "\nP1 fitness: " + format_decimal(last_fitness_1)  + " top: " + format_decimal(top_fitness_1) + "\nP2 fitness: " + format_decimal(last_fitness_2) + " top: " + format_decimal(top_fitness_2)

func format_decimal(x: float) -> String:
	return str(int(x * 10) / 10.0)
