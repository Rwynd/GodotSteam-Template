extends CanvasLayer

const AVATAR_SIZE := 32

@onready var menu: Control = %Menu
@onready var player_list: VBoxContainer = %PlayerList
@onready var chat_box: VBoxContainer = %ChatBox
@onready var chat_input: LineEdit = %ChatInput
@onready var button_send: Button = %ButtonSend
@onready var button_invite: Button = %ButtonInvite
@onready var button_leave: Button = %ButtonLeave

# steam_id -> ImageTexture, so each avatar is only fetched once
var avatar_cache: Dictionary = {}

func _ready() -> void:
	button_leave.pressed.connect(func(): Networking.leave())
	button_invite.pressed.connect(_on_invite_pressed)
	button_invite.disabled = Networking.use_lan
	button_send.pressed.connect(send_message)
	chat_input.text_submitted.connect(func(_t): send_message())
	# steam only - refresh the list when we enter a lobby or someone joins/leaves
	Networking.lobby_entered.connect(update_player_list)
	Steam.lobby_chat_update.connect(_on_lobby_chat_update)
	Steam.lobby_message.connect(_on_lobby_message)
	Steam.avatar_loaded.connect(_on_avatar_loaded)
	# build the list once our player exists
	update_player_list.call_deferred()

func send_message() -> void:
	# chat works in steam mode only
	if Networking.use_lan or Networking.lobby_id == 0:
		return
	var text := chat_input.text.strip_edges()
	if text.is_empty():
		return
	Steam.sendLobbyChatMsg(Networking.lobby_id, text)
	chat_input.clear()

func _on_invite_pressed() -> void:
	# steam only - open steam's lobby invite dialog
	if Networking.use_lan or Networking.lobby_id == 0:
		return
	Steam.activateGameOverlayInviteDialog(Networking.lobby_id)

func _on_lobby_message(lobby_id: int, user_id: int, message: String, _chat_type: int) -> void:
	if Networking.use_lan or lobby_id != Networking.lobby_id:
		return
	add_message(Steam.getFriendPersonaName(user_id), message)

func _on_lobby_chat_update(lobby_id: int, _user_changed_id: int, _making_change_id: int, _chat_state: int) -> void:
	# someone joined or left, refresh the list
	if not Networking.use_lan and lobby_id == Networking.lobby_id:
		update_player_list()

func _on_avatar_loaded(_user_id: int, _size: int, _handle: int) -> void:
	# an avatar finished downloading, rebuild so it shows up
	if not Networking.use_lan:
		update_player_list()

func add_message(sender: String, message: String) -> void:
	var label := Label.new()
	label.text = sender + ": " + message
	chat_box.add_child(label)

func update_player_list() -> void:
	# steam only
	if Networking.use_lan or Networking.lobby_id == 0:
		return
	# clear the old list
	for child in player_list.get_children():
		child.queue_free()
	# add the current members
	for i in Steam.getNumLobbyMembers(Networking.lobby_id):
		var steam_id := Steam.getLobbyMemberByIndex(Networking.lobby_id, i)
		player_list.add_child(_make_player_row(steam_id))

func _make_player_row(steam_id: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 10)

	var avatar := TextureRect.new()
	avatar.custom_minimum_size = Vector2(AVATAR_SIZE, AVATAR_SIZE)
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	avatar.texture = _get_avatar_texture(steam_id)
	row.add_child(avatar)

	var label := Label.new()
	label.text = Steam.getFriendPersonaName(steam_id)
	label.add_theme_font_size_override("font_size", 18)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)

	return row

func _get_avatar_texture(steam_id: int) -> Texture2D:
	if avatar_cache.has(steam_id):
		return avatar_cache[steam_id]
	var handle := Steam.getMediumFriendAvatar(steam_id)
	if handle == 0:
		# not downloaded yet, avatar_loaded will trigger a rebuild
		return null
	var texture := _build_avatar(handle)
	if texture == null:
		return null
	avatar_cache[steam_id] = texture
	return texture

func _build_avatar(handle: int) -> Texture2D:
	var info := Steam.getImageSize(handle)
	if info.is_empty() or info.width <= 0 or info.height <= 0:
		return null
	var data := Steam.getImageRGBA(handle)
	if data.is_empty():
		return null
	var image := Image.create_from_data(info.width, info.height, false, Image.FORMAT_RGBA8, data.buffer)
	return ImageTexture.create_from_image(image)
