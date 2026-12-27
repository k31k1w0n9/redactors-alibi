class_name PlayerController
extends CharacterBody3D

signal aimed_clue_changed(clue_id: StringName, prompt_key: StringName)
signal clue_interacted(clue_id: StringName)

const LAYER_FEET: int = 2 # things on this layer stop the feet, not the eyes

@export var move_speed: float = 3.2
@export var mouse_sensitivity: float = 0.0024
@export var start_tilt: float = -0.06 # how far you look down at the start

var is_active: bool = true
var camera: Camera3D
var _ray: RayCast3D
var _pitch: float = 0.0
var _last_clue_id: StringName = &""
var _gravity: float = 9.8
var _step_accum: float = 0.0


func _ready() -> void:
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.30
	cap.height = 1.65
	col.shape = cap
	col.position = Vector3(0.0, 0.85, 0.0)
	add_child(col)
	collision_mask |= LAYER_FEET

	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.position = Vector3(0.0, 1.58, 0.0)
	camera.fov = 60.0
	_pitch = start_tilt
	camera.rotation.x = _pitch
	add_child(camera)

	_ray = RayCast3D.new()
	_ray.name = "InspectRay"
	_ray.target_position = Vector3(0.0, 0.0, -3.2)
	_ray.collide_with_areas = false
	_ray.collide_with_bodies = true
	camera.add_child(_ray)


## Turns the body and the eyes to a place. After a talk you look where it ended.
func look(turn: float, up: float) -> void:
	rotation.y = turn
	_pitch = clampf(up, -1.25, 1.25)
	camera.rotation.x = _pitch


func _unhandled_input(event: InputEvent) -> void:
	if not is_active or ScreenStack.is_modal_open():
		return
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var mm := event as InputEventMouseMotion
		rotate_y(-mm.relative.x * mouse_sensitivity)
		_pitch = clampf(_pitch - mm.relative.y * mouse_sensitivity, -1.25, 1.25)
		camera.rotation.x = _pitch
	elif event.is_action_pressed("interact") and _last_clue_id != &"":
		clue_interacted.emit(_last_clue_id)


func _physics_process(delta: float) -> void:
	if not is_active or ScreenStack.is_modal_open():
		velocity.x = 0.0
		velocity.z = 0.0
		return

	var input_vec: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis_dir: Vector3 = transform.basis * Vector3(input_vec.x, 0.0, input_vec.y)
	var move_dir: Vector3 = Vector3(basis_dir.x, 0.0, basis_dir.z)
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()
	velocity.x = move_dir.x * move_speed
	velocity.z = move_dir.z * move_speed

	if not is_on_floor():
		velocity.y -= _gravity * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	if is_on_floor() and Vector2(velocity.x, velocity.z).length() > 0.35:
		_step_accum += Vector2(velocity.x, velocity.z).length() * delta
		if _step_accum >= 1.75:
			_step_accum = 0.0
			var am := get_node_or_null("/root/AudioManager")
			if am != null:
				am.call("play_footstep", global_position.x < -2.6)
	else:
		_step_accum = minf(_step_accum, 1.1)
	_update_aim_target()


func _update_aim_target() -> void:
	_ray.force_raycast_update()
	var next_id: StringName = &""
	var next_prompt: StringName = &""
	if _ray.is_colliding():
		var hit: Object = _ray.get_collider()
		if hit is ClueInteractable3D:
			var ci := hit as ClueInteractable3D
			next_id = ci.get_clue_id()
			next_prompt = ci.get_prompt_key()
	if next_id != _last_clue_id:
		_last_clue_id = next_id
		aimed_clue_changed.emit(next_id, next_prompt)
