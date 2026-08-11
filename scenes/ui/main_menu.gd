extends CanvasLayer

@onready var check_button: CheckButton = %CheckButton
@onready var ip_edit: LineEdit = %IpEdit
@onready var button_host: Button = %ButtonHost
@onready var button_join: Button = %ButtonJoin
@onready var main_menu: CanvasLayer = $"."

func _ready() -> void:
	check_button.toggled.connect(_on_mode_toggled)
	button_host.pressed.connect(host)
	button_join.pressed.connect(join)
	# hide the menu whenever we end up in a lobby
	Networking.lobby_entered.connect(func(): main_menu.hide())
	_on_mode_toggled(check_button.button_pressed)

# ticked = steam mode, unticked = lan mode
func _on_mode_toggled(is_steam: bool) -> void:
	Networking.use_lan = not is_steam
	ip_edit.visible = not is_steam
	check_button.text = "Steam Mode" if is_steam else "LAN Mode"

func host() -> void:
	# the menu hides by itself via lobby_entered
	if Networking.use_lan:
		Networking.host_lan()
	else:
		Networking.host_lobby()

func join() -> void:
	if Networking.use_lan:
		var address := ip_edit.text.strip_edges()
		if address.is_empty():
			address = "127.0.0.1"
		Networking.join_lan(address)
	else:
		# open the steam friends overlay to join a friend
		Steam.activateGameOverlay("friends")
