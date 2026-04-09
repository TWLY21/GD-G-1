extends CharacterBody2D

@export var speed := 235.0
@export var acceleration := 1800.0
@export var deceleration := 2200.0
@export var gravity := 1400.0
@export var max_fall_speed := 950.0
@export var jump_force := -500.0
@export var coyote_time := 0.10
@export var jump_buffer_time := 0.12
@export var floor_snap := 10.0

@onready var sprite: Sprite2D = $KnightSprite

var _anim_timer := 0.0
var _run_frame := 0
var _coyote_left := 0.0
var _jump_buffer_left := 0.0
var _spawn_point := Vector2.ZERO
var _world_min_x := -64.0
var _world_max_x := 99999.0
var _kill_y := 1500.0
var _defeated := false

func _ready() -> void:
	_spawn_point = global_position
	floor_snap_length = floor_snap
	safe_margin = 0.04

func set_spawn_point(point: Vector2) -> void:
	_spawn_point = point

func set_world_bounds(min_x: float, max_x: float, kill_y: float) -> void:
	_world_min_x = min_x
	_world_max_x = max_x
	_kill_y = kill_y

func _physics_process(delta: float) -> void:
	if _defeated:
		return

	if Input.is_action_just_pressed("ui_accept"):
		_jump_buffer_left = jump_buffer_time
	else:
		_jump_buffer_left = max(_jump_buffer_left - delta, 0.0)

	if is_on_floor():
		_coyote_left = coyote_time
	else:
		_coyote_left = max(_coyote_left - delta, 0.0)
		velocity.y = min(velocity.y + gravity * delta, max_fall_speed)

	var dir := Input.get_axis("ui_left", "ui_right")
	var target_speed := dir * speed
	if abs(target_speed) > 0.1:
		velocity.x = move_toward(velocity.x, target_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, deceleration * delta)

	if dir != 0:
		sprite.flip_h = dir < 0

	if _jump_buffer_left > 0.0 and _coyote_left > 0.0:
		velocity.y = jump_force
		_jump_buffer_left = 0.0
		_coyote_left = 0.0
		_notify_game("notify_player_jump")

	move_and_slide()

	if velocity.y >= 0.0:
		apply_floor_snap()

	if global_position.y > _kill_y or global_position.x < _world_min_x or global_position.x > _world_max_x:
		_defeated = true
		_notify_game("notify_player_hurt", "out_of_bounds")
		return

	_update_animation(delta)

func _update_animation(delta: float) -> void:
	var row := 0
	var frame := 0

	if not is_on_floor():
		row = 3
		frame = 1
	elif abs(velocity.x) > 5:
		row = 2
		_anim_timer += delta
		if _anim_timer >= 0.08:
			_anim_timer = 0.0
			_run_frame = (_run_frame + 1) % 4
		frame = _run_frame
	else:
		row = 0
		frame = 0
		_anim_timer = 0.0
		_run_frame = 0

	sprite.region_rect = Rect2(frame * 32, row * 32, 32, 32)

func _notify_game(method_name: String, arg = null) -> void:
	var scene := get_tree().current_scene
	if scene == null or not scene.has_method(method_name):
		return
	if arg == null:
		scene.call(method_name)
	else:
		scene.call(method_name, arg)
