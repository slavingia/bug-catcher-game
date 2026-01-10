extends Node

const PORT = 7777
const MAX_PLAYERS = 4

var peer = ENetMultiplayerPeer.new()
var player_scene = preload("res://scenes/Player.tscn")

signal player_connected(peer_id, player_info)
signal player_disconnected(peer_id)
signal server_disconnected

var players = {}

func _ready():
	multiplayer.peer_connected.connect(_on_player_connected)
	multiplayer.peer_disconnected.connect(_on_player_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func create_server():
	peer.create_server(PORT, MAX_PLAYERS)
	multiplayer.multiplayer_peer = peer
	print("Server started on port ", PORT)

	var player_id = multiplayer.get_unique_id()
	add_player(player_id)

func join_server(address: String):
	peer.create_client(address, PORT)
	multiplayer.multiplayer_peer = peer
	print("Connecting to server at ", address)

func _on_player_connected(id: int):
	print("Player connected: ", id)

func _on_player_disconnected(id: int):
	print("Player disconnected: ", id)
	if players.has(id):
		players[id].queue_free()
		players.erase(id)
	player_disconnected.emit(id)

func _on_connected_to_server():
	print("Successfully connected to server")
	var player_id = multiplayer.get_unique_id()
	rpc_id(1, "register_player", player_id)

func _on_connection_failed():
	print("Failed to connect to server")
	multiplayer.multiplayer_peer = null

func _on_server_disconnected():
	print("Disconnected from server")
	multiplayer.multiplayer_peer = null
	server_disconnected.emit()

@rpc("any_peer")
func register_player(id: int):
	if not multiplayer.is_server():
		return

	print("Registering player: ", id)
	add_player(id)

	for existing_id in players:
		if existing_id != id:
			rpc_id(id, "add_player", existing_id)

	rpc("add_player", id)

@rpc("any_peer", "call_local")
func add_player(id: int):
	if players.has(id):
		return

	var player = player_scene.instantiate()
	player.name = str(id)
	player.player_id = id
	player.set_multiplayer_authority(id)

	# Spawn within the world bounds (2400x1200 world, 100 margin for fences)
	var spawn_pos = Vector2(
		randf_range(200, 2200),
		randf_range(200, 1000)
	)
	player.position = spawn_pos

	var main = get_tree().get_root().get_node("Main")
	main.game_world.add_child(player)

	# Set as main player for camera tracking if this is the local player
	if id == multiplayer.get_unique_id():
		main.player = player

	players[id] = player

	print("Added player: ", id)
