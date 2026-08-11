extends CharacterBody3D

const SPEED := 5.0
const JUMP_VELOCITY := 4.5

@export var sensitivity: float = 0.002

@onready var mesh_body: CollisionShape3D = %Meshbody
@onready var head: Node3D = %Head
@onready var camera_3d: Camera3D = %Camera3D
@onready var nameplate: Label3D = %Nameplate
@onready var player_ui: CanvasLayer = $PlayerUI

var immobile := false

func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func _ready() -> void:
	Input.use_accumulated_input = false
	player_ui.hide()
	if is_multiplayer_authority():
		camera_3d.current = true
		mesh_body.hide()
		player_ui.show()
		if Networking.use_lan:
			nameplate.text = "Player " + str(multiplayer.get_unique_id())
		else:
			nameplate.text = Steam.getPersonaName()
		open_menu(true)

func open_menu(current_visibility: bool) -> void:
	player_ui.menu.visible = !current_visibility
	immobile = player_ui.menu.visible
	if player_ui.menu.visible:
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta: float) -> void:
	if not is_multiplayer_authority():
		return
	# stop input but keep gravity while the menu is open
	if immobile:
		velocity.x = 0.0
		velocity.z = 0.0
		if not is_on_floor():
			velocity += get_gravity() * delta
		move_and_slide()
		return
	# gravity
	if not is_on_floor():
		velocity += get_gravity() * delta
	# jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	# move
	var input_dir := Input.get_vector("left", "right", "forward", "backward")
	var direction := (head.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)
	move_and_slide()

func _unhandled_input(event: InputEvent) -> void:
	if not is_multiplayer_authority() or immobile:
		return
	if event is InputEventMouseMotion:
		head.rotate_y(-event.relative.x * sensitivity)
		camera_3d.rotate_x(-event.relative.y * sensitivity)
		camera_3d.rotation.x = clamp(camera_3d.rotation.x, deg_to_rad(-90), deg_to_rad(90))

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("escape"):
		open_menu(player_ui.menu.visible)
