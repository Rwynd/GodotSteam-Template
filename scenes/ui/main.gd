extends Node

const PLAYER = preload("uid://nvq0cna84ksu")

var players: Array[CharacterBody3D]

func _ready() -> void:
	Networking.host_created.connect(_on_host_created)

# we are the host, spawn our own player
func _on_host_created() -> void:
	spawn_player(multiplayer.get_unique_id())
	multiplayer.peer_connected.connect(spawn_player)
	multiplayer.peer_disconnected.connect(remove_player)

# the server spawns a player for the peer that just connected
func spawn_player(peer_id: int) -> void:
	var new_player := PLAYER.instantiate() as CharacterBody3D
	new_player.name = str(peer_id)
	add_child(new_player)
	initialize_player(new_player)

func initialize_player(player: CharacterBody3D) -> void:
	player.position = Vector3.ZERO
	players.append(player)

# the server removes the player that just disconnected
func remove_player(peer_id: int) -> void:
	var player_node := get_node_or_null(str(peer_id)) as CharacterBody3D
	if player_node == null:
		return
	players.erase(player_node)
	player_node.queue_free()

# called by the MultiplayerSpawner when a player arrives
func _on_multiplayer_spawner_spawned(node: Node) -> void:
	if node is CharacterBody3D:
		initialize_player(node)
