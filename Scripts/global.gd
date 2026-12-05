extends Node

signal hpChange(player, amount)

var p1hp = 100
var p2hp = 100
var iceSuperDirection
var winning_player = 0
var p2IsAI = true
var playerNumber = 3
var player2Number = 3

var isMultiplayer = false
var room_name := ""
var multi_p2 = false
var socket: WebSocketPeer

var music_volume = 1.0
var sound_volume = 1.0

var settings_config := ConfigFile.new()

func update_volumes() -> void:
	for i in range(2):
		var volume = music_volume if i == 0 else sound_volume

		if volume <= 0.01:
			AudioServer.set_bus_mute(i + 1, true)
		else:
			AudioServer.set_bus_mute(i + 1, false)
			AudioServer.set_bus_volume_db(i + 1, linear_to_db(volume))

	settings_config.set_value("audio", "music_volume", music_volume)
	settings_config.set_value("audio", "sound_volume", sound_volume)
	settings_config.save("user://settings.cfg")

func remove_hp(playerNum: int, amount: int) -> void:
	if playerNum == 1:
		p1hp -= amount
	else:
		p2hp -= amount
	emit_signal("hpChange", playerNum, amount)

func player_won(player_number: int) -> void:
	winning_player = player_number
	clear_events()
	get_tree().change_scene_to_file("res://Scenes/win_screen.tscn")

func _ready() -> void:
	var err := settings_config.load("user://settings.cfg")

	if err != OK:
		settings_config.set_value("audio", "music_volume", 1.0)
		settings_config.set_value("audio", "sound_volume", 1.0)
		settings_config.save("user://settings.cfg")
	else:
		music_volume = settings_config.get_value("audio", "music_volume")
		sound_volume = settings_config.get_value("audio", "sound_volume")

	update_volumes()
	set_process(false)

func clear_events() -> void:
	events.clear()

func init_multiplayer():
	isMultiplayer = true

	socket = WebSocketPeer.new()

	var wsUrl = "wss://24.141.80.54:8080"

	if OS.has_feature("web"):
		wsUrl = "ws://localhost:8080"

	var error = socket.connect_to_url(wsUrl, TLSOptions.client_unsafe())

	if error == OK:
		print("connected to websocket")
		set_process(true)
	else:
		push_error("error connecting to websocket")

var events = {}

func on(event_name: String, callback: Callable):
	if events.has(event_name):
		events[event_name].push_back(callback)
	else:
		events[event_name] = [
			callback
		]

func emit(event_name: String, ...params):
	if event_name == "hitPlayer":
		Global.remove_hp(2, int(params[1]))

	var text = event_name
	for param in params:
		text += "\n" + str(param)
		socket.send_text(text)
	
func setIsP2AI(isAI: bool):
	p2IsAI = isAI

func _process(_delta: float) -> void:
	socket.poll()
	var state = socket.get_ready_state()

	if state == WebSocketPeer.STATE_OPEN:
		while socket.get_available_packet_count():
			var packet = socket.get_packet()
			if socket.was_string_packet():
				var content = packet.get_string_from_utf8().split("\n")
				var title = content[0]

				if events.has(title):
					for callback in events[title]:
						callback.callv(content.slice(1))
	if state == WebSocketPeer.STATE_CLOSED:
		if socket.get_close_code() != -1:
			print("[[ERROR]]: socket closed with code ", socket.get_close_code())
		set_process(false)

# all this is just to make sure players get removed in multiplayer and don't persist
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and Global.isMultiplayer:
		socket.close()
		get_tree().quit()
