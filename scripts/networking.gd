extends Node

signal host_created()
signal lobby_entered()

const LOBBY_TYPE := Steam.LobbyType.LOBBY_TYPE_FRIENDS_ONLY
const MAX_MEMBERS := 4
const LAN_PORT := 7777

var use_lan := false
var peer: MultiplayerPeer
var lobby_id: int = 0

func _ready() -> void:
	Steam.initRelayNetworkAccess()
	Steam.lobby_created.connect(_on_lobby_created)
	Steam.lobby_joined.connect(_on_lobby_joined)
	Steam.join_requested.connect(_on_join_requested)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)

func _process(delta: float) -> void:
	# steam needs this every frame
	Steam.run_callbacks()

func _notification(what: int) -> void:
	# close our connection cleanly when the window closes
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if multiplayer.multiplayer_peer != null:
			multiplayer.multiplayer_peer.close()
		if lobby_id != 0:
			Steam.leaveLobby(lobby_id)

# ---- steam ----

func host_lobby() -> void:
	Steam.createLobby(LOBBY_TYPE, MAX_MEMBERS)

# we made the lobby, so we act as the server
func _on_lobby_created(connect: int, lobby_id: int) -> void:
	if connect == Steam.RESULT_OK:
		self.lobby_id = lobby_id
		peer = SteamMultiplayerPeer.new()
		peer.server_relay = true
		peer.create_host()
		multiplayer.multiplayer_peer = peer
		lobby_entered.emit()
		host_created.emit()

# we joined a lobby, unless we are the owner
func _on_lobby_joined(lobby_id: int, permissions: int, locked: bool, response: int) -> void:
	if response == Steam.CHAT_ROOM_ENTER_RESPONSE_SUCCESS:
		self.lobby_id = lobby_id
		if Steam.getLobbyOwner(lobby_id) == Steam.getSteamID():
			return
		# ignore extra joins while we are already connected
		if peer != null:
			return
		peer = SteamMultiplayerPeer.new()
		peer.server_relay = true
		peer.create_client(Steam.getLobbyOwner(lobby_id))
		multiplayer.multiplayer_peer = peer
		lobby_entered.emit()

# we clicked join on a friend in the steam overlay
func _on_join_requested(lobby_id: int, steam_id: int) -> void:
	# ignore extra joins while we are already connected
	if peer != null:
		return
	Steam.joinLobby(lobby_id)

# ---- lan ----

func host_lan() -> void:
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_server(LAN_PORT, MAX_MEMBERS)
	if err != OK:
		push_error("lan server failed: %s" % error_string(err))
		return
	peer = enet
	multiplayer.multiplayer_peer = enet
	lobby_entered.emit()
	host_created.emit()

func join_lan(address: String) -> void:
	var enet := ENetMultiplayerPeer.new()
	var err := enet.create_client(address, LAN_PORT)
	if err != OK:
		push_error("lan join failed: %s" % error_string(err))
		return
	peer = enet
	multiplayer.multiplayer_peer = enet

# client connected to the server, leave the menu
func _on_connected_to_server() -> void:
	lobby_entered.emit()

# the server is gone, send us back to the menu
func _on_server_disconnected() -> void:
	leave()

func leave() -> void:
	# leave the steam lobby if we are in one
	if lobby_id != 0:
		Steam.leaveLobby(lobby_id)
		lobby_id = 0

	# close our multiplayer connection
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	peer = null

	# reload the scene to reset everything
	get_tree().reload_current_scene()
