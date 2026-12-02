class_name NeuralNetwork

func sigmoid(x: float) -> float:
	return 1 / (1 + exp(-x))

func derivative_leaky_ReLU(x: float) -> float:
	if x >= 0:
		return 1

	return 0.01

class NeuralNode:
	var bias: float
	var value: float

	func _init(val: float) -> void:
		value = val
		bias = randfn(0.0, 0.5)

class NeuralLayer:
	var nodes: Array[NeuralNode]
	func _init(size: int) -> void:
		nodes = []

		for i in range(size):
			nodes.push_back(NeuralNode.new(0))

class NeuralConnector:
	var weight: float

	var start_layer: int
	var in_node: int
	var out_node: int

	func _init(start: int, in_id: int, out_id: int) -> void:
		weight = randfn(0.0, 0.5)

		start_layer = start
		in_node = in_id
		out_node = out_id

var layers: Array[NeuralLayer]
var connectors: Array[NeuralConnector]
var activation_function: Callable

func _init(input_nodes: int, hidden_amount: int, hidden_nodes: int, output_nodes: int, activation: Callable) -> void:
	activation_function = activation

	var input_layer := NeuralLayer.new(input_nodes)
	var output_layer := NeuralLayer.new(output_nodes)

	layers.push_back(input_layer)

	for i in range(hidden_amount):
		layers.push_back(NeuralLayer.new(hidden_nodes))

	layers.push_back(output_layer)

	connectors = []

	for i in range(layers.size() - 1):
		for end_node in range(layers[i + 1].nodes.size()):
			for start_node in range(layers[i].nodes.size()):
				connectors.push_back(NeuralConnector.new(i, start_node, end_node))

func solve(inputs: Array) -> Array[float]:
	for i in range(layers[0].nodes.size()):
		layers[0].nodes[i].value = inputs[i]

	var connector_index := 0
	var last_layer_size := layers[0].nodes.size()

	for i in range(1, layers.size()):
		for j in range(layers[i].nodes.size()):
			var value := 0.0

			for k in range(last_layer_size):
				var connector := connectors[connector_index]
				connector_index += 1
				value += layers[i - 1].nodes[connector.in_node].value * connector.weight

			value += layers[i].nodes[j].bias

			layers[i].nodes[j].value = activation_function.call(value);

		last_layer_size = layers[i].nodes.size()

	var output: Array[float] = []

	for node in layers[layers.size() - 1].nodes:
		output.push_back(min(node.value, 1.0))

	return output

func load_weights(weight_string: String) -> void:
	var network_parts := weight_string.split(";")

	var weights := network_parts[0].split(",")
	var biases := network_parts[1].split(",")

	var weight_index := 0

	for connector in connectors:
		connector.weight = float(weights[weight_index])
		weight_index += 1

	var bias_index := 0

	for i in range(1, layers.size()):
		for node in layers[i].nodes:
			node.bias = float(biases[bias_index])
			bias_index += 1


func save_weights() -> String:
	var weights = ""

	for connector in connectors:
		weights += str(connector.weight) + ","

	weights = weights.substr(0, len(weights) - 1) + ";"

	for i in range(1, layers.size()):
		for node in layers[i].nodes:
			weights += str(node.bias) + ","

	weights = weights.substr(0, len(weights) - 1)

	return weights

func clone() -> NeuralNetwork:
	var cloned := NeuralNetwork.new(layers[0].nodes.size(), layers.size() - 2, layers[1].nodes.size(), layers[layers.size() - 1].nodes.size(), activation_function)

	for connector_index in range(connectors.size()):
		cloned.connectors[connector_index].weight = connectors[connector_index].weight

	for i in range(1, layers.size()):
		for node_index in range(layers[i].nodes.size()):
			cloned.layers[i].nodes[node_index].bias = layers[i].nodes[node_index].bias

	return cloned

func train(pair, learning_rate: float) -> void:
	var result = solve(pair.input as Array[float])
	var gradients: Array[float] = []

	for i in range(result.size()):
		var cost: float = result[i] - pair.output[i]
		gradients.push_back(derivative_leaky_ReLU(result[i]) * cost)

	var hidden_error: Array[float] = []

	for i in range(layers[1].nodes.size()):
		var error = 0

		for connector in connectors:
			if connector.start_layer == 1 and connector.in_node == i:
				error += gradients[connector.out_node] * connector.weight;

		hidden_error.push_back(error)
	
	for connector in connectors:
		if connector.start_layer == 1:
			connector.weight -= layers[1].nodes[connector.in_node].value * gradients[connector.out_node] * learning_rate;

	for i in range(gradients.size()):
		layers[2].nodes[i].bias -= gradients[i] * learning_rate

	gradients.clear()

	for i in range(hidden_error.size()):
		gradients.push_back(derivative_leaky_ReLU(layers[1].nodes[i].value) * hidden_error[i])

	for connector in connectors:
		if connector.start_layer == 0:
			connector.weight -= learning_rate * layers[0].nodes[connector.in_node].value * gradients[connector.out_node]

	for i in range(gradients.size()):
		layers[1].nodes[i].bias -= gradients[i] * learning_rate;
