extends Node2D

const multiplayerRoomScene = preload("res://Scenes/MultiplayerRoom.tscn")

func createRoom() -> void:
	var roomName = $GUI/VBoxContainer2/LineEdit.text

	Global.emit("createRoom", roomName)

	var multiplayerRoom = multiplayerRoomScene.instantiate()
	multiplayerRoom.init(roomName, joinRoom, true)
	$GUI/OpenRooms/VBoxContainer.add_child(multiplayerRoom)

	$GUI/VBoxContainer2/CreatRoom.disabled = true
	$GUI/VBoxContainer2/LineEdit.editable = false
	
func joinRoom(roomName: String) -> void:
	Global.multi_p2 = true
	Global.emit("joinRoom", roomName)

func uuid() -> String:
	var hex: Array[String] = ["a", "b", "c", "d", "e", "f", "0", "1", "2", "3", "4", "5", "6", "7", "8", "9"]

	var uuid_string := ""

	for i in range(16):
		uuid_string += hex.pick_random()
	
	return uuid_string

func _ready() -> void:
	Global.init_multiplayer()

	$GUI/VBoxContainer2/CreatRoom.connect("pressed", createRoom)

	Global.on("createRoom", func(roomName):
		var multiplayerRoom = multiplayerRoomScene.instantiate()
		multiplayerRoom.init(roomName, joinRoom)
		$GUI/OpenRooms/VBoxContainer.add_child(multiplayerRoom)

	)

	Global.on("selectCharacters", func(room_name):
		Global.room_name = room_name
		get_tree().change_scene_to_file("res://Scenes/PlayerSelect.tscn"))

func _process(_delta: float) -> void:
	if $GUI/Back.button_pressed:
		get_tree().change_scene_to_file("res://Scenes/menu.tscn")
