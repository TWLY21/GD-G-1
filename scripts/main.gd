extends Node2D

@export var tile_size: int = 32
@export var map_width_tiles: int = 138
@export var map_bottom_tile_y: int = 28

const PLAYER_SCENE := preload("res://scenes/Player.tscn")
const COIN_SCENE := preload("res://scenes/Coin.tscn")
const HAZARD_SCENE := preload("res://scenes/Hazard.tscn")
const GROUND_SCENE := preload("res://scenes/Ground.tscn")

const BLOCK_TEXTURE := preload("res://brackeys_platformer_assets/sprites/platforms.png")
const WORLD_TILESET_TEXTURE := preload("res://brackeys_platformer_assets/sprites/world_tileset.png")
const FRUIT_TEXTURE := preload("res://brackeys_platformer_assets/sprites/fruit.png")
const KNIGHT_DEBUG_TEXTURE := preload("res://brackeys_platformer_assets/sprites/knight_debug_x4.png")

const PIXEL_FONT_BOLD := preload("res://brackeys_platformer_assets/fonts/PixelOperator8-Bold.ttf")
const PIXEL_FONT_REGULAR := preload("res://brackeys_platformer_assets/fonts/PixelOperator8.ttf")

const MUSIC_BGM := preload("res://brackeys_platformer_assets/music/time_for_adventure.mp3")
const SFX_COIN := preload("res://brackeys_platformer_assets/sounds/coin.wav")
const SFX_JUMP := preload("res://brackeys_platformer_assets/sounds/jump.wav")
const SFX_HURT := preload("res://brackeys_platformer_assets/sounds/hurt.wav")
const SFX_EXPLOSION := preload("res://brackeys_platformer_assets/sounds/explosion.wav")
const SFX_POWER_UP := preload("res://brackeys_platformer_assets/sounds/power_up.wav")
const SFX_TAP := preload("res://brackeys_platformer_assets/sounds/tap.wav")

@onready var world: Node2D = $World
@onready var pickups: Node2D = $Pickups
@onready var hazards: Node2D = $Hazards
@onready var decor: Node2D = $Decor
@onready var spawn: Marker2D = $PlayerSpawn
@onready var coin_label: Label = $HUD/CoinLabel
@onready var info_label: Label = $HUD/InfoLabel

var _tiles: Dictionary = {}
var _total_coins := 0
var _player: CharacterBody2D
var _is_resetting := false

var _bgm: AudioStreamPlayer
var _sfx_coin: AudioStreamPlayer
var _sfx_jump: AudioStreamPlayer
var _sfx_hurt: AudioStreamPlayer
var _sfx_explosion: AudioStreamPlayer
var _sfx_power_up: AudioStreamPlayer
var _sfx_tap: AudioStreamPlayer

func _ready() -> void:
	add_to_group("game_director")
	_setup_hud()
	_setup_audio()
	_build_layout()
	_render_world()
	_create_world_bounds()
	_spawn_ground_supports()
	_spawn_player()
	_spawn_coins()
	_spawn_hazards()
	_spawn_decor()
	_spawn_signs()
	_update_hud()

func _process(_delta: float) -> void:
	_update_hud()

func _setup_hud() -> void:
	var coin_settings := LabelSettings.new()
	coin_settings.font = PIXEL_FONT_BOLD
	coin_settings.font_size = 24
	coin_settings.font_color = Color(0.96, 0.96, 0.96, 1)
	coin_settings.outline_size = 4
	coin_settings.outline_color = Color(0.07, 0.20, 0.42, 1)
	coin_label.label_settings = coin_settings

	var info_settings := LabelSettings.new()
	info_settings.font = PIXEL_FONT_REGULAR
	info_settings.font_size = 20
	info_settings.font_color = Color(0.88, 0.97, 1, 1)
	info_settings.outline_size = 3
	info_settings.outline_color = Color(0.08, 0.22, 0.45, 1)
	info_label.label_settings = info_settings

func _setup_audio() -> void:
	_bgm = _make_audio_player("BGM", MUSIC_BGM, -14.0)
	_sfx_coin = _make_audio_player("SfxCoin", SFX_COIN, -10.0)
	_sfx_jump = _make_audio_player("SfxJump", SFX_JUMP, -12.0)
	_sfx_hurt = _make_audio_player("SfxHurt", SFX_HURT, -9.0)
	_sfx_explosion = _make_audio_player("SfxExplosion", SFX_EXPLOSION, -9.5)
	_sfx_power_up = _make_audio_player("SfxPowerUp", SFX_POWER_UP, -9.5)
	_sfx_tap = _make_audio_player("SfxTap", SFX_TAP, -14.0)

	if _bgm and not _bgm.playing:
		_bgm.play()

func _make_audio_player(name_value: String, stream: AudioStream, db: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = name_value
	player.stream = stream
	player.volume_db = db
	if name_value == "BGM":
		player.bus = "Master"
		player.autoplay = true
		player.stream_paused = false
	add_child(player)
	return player

func _play_sfx(player: AudioStreamPlayer) -> void:
	if player == null:
		return
	player.stop()
	player.play()

func notify_player_jump() -> void:
	_play_sfx(_sfx_jump)

func notify_coin_collected() -> void:
	_play_sfx(_sfx_coin)
	_update_hud()

	if get_tree().get_nodes_in_group("coin_pickup").size() <= 1:
		_play_sfx(_sfx_power_up)
		info_label.text = "All coins collected. Nice run!"

func notify_player_hurt(_reason: String = "") -> void:
	if _is_resetting:
		return
	_is_resetting = true
	_play_sfx(_sfx_hurt)
	_play_sfx(_sfx_explosion)
	_play_sfx(_sfx_tap)
	get_tree().call_deferred("reload_current_scene")

func _update_hud() -> void:
	var remaining := get_tree().get_nodes_in_group("coin_pickup").size()
	var collected := _total_coins - remaining
	coin_label.text = "Coins: %d / %d" % [collected, _total_coins]
	if remaining == 0:
		info_label.text = "All coins collected. Reach the finish platforms!"
	else:
		info_label.text = "Collect coins, avoid slimes, and stay in-bounds."

func _build_layout() -> void:
	_tiles.clear()

	# Base floor layer so the level always has visible ground support.
	_add_rect(0, 23, map_width_tiles, map_bottom_tile_y - 23, 1)

	# Main traversable route (intentionally spaced for reliable jumps).
	_add_rect(2, 21, 7, 1, 0)
	_add_rect(11, 20, 6, 1, 0)
	_add_rect(20, 19, 7, 1, 1)
	_add_rect(30, 20, 7, 1, 1)
	_add_rect(40, 19, 8, 1, 2)
	_add_rect(51, 18, 7, 1, 2)
	_add_rect(61, 19, 8, 1, 1)
	_add_rect(72, 18, 9, 1, 1)
	_add_rect(84, 17, 9, 1, 0)
	_add_rect(96, 16, 9, 1, 0)
	_add_rect(108, 15, 10, 1, 2)
	_add_rect(121, 14, 9, 1, 2)

	# Decorative/optional vertical supports and stairs to match creator style.
	_add_step_stairs(17, 21, 4, 1, 2)
	_add_step_stairs(58, 19, 4, 1, 0)
	_add_step_stairs(93, 18, 4, 1, 2)
	_add_step_stairs(117, 17, 4, 1, 1)

	_add_rect(44, 14, 8, 1, 0)
	_add_rect(70, 12, 11, 1, 2)
	_add_rect(88, 11, 9, 1, 1)
	_add_rect(104, 10, 10, 1, 0)

	# Structural columns for visual cohesion.
	for x in [7, 24, 34, 46, 56, 67, 78, 90, 101, 113, 125]:
		_add_column_to_floor(x, 22, 2 + int(abs(x) % 2))

func _add_column_to_floor(tx: int, start_y: int, palette: int) -> void:
	for y in range(start_y, map_bottom_tile_y):
		_set_tile(tx, y, palette)

func _add_rect(x: int, y: int, w: int, h: int, palette: int) -> void:
	for ty in range(y, y + h):
		for tx in range(x, x + w):
			_set_tile(tx, ty, palette)

func _add_step_stairs(x: int, y_base: int, steps: int, dir: int, palette: int) -> void:
	for i in range(steps):
		var tx := x + i * dir
		var ty := y_base - i
		_set_tile(tx, ty, palette)
		_set_tile(tx, ty + 1, palette)

func _set_tile(tx: int, ty: int, palette: int) -> void:
	if tx < 0 or tx >= map_width_tiles:
		return
	if ty < 0 or ty >= map_bottom_tile_y + 2:
		return
	var key := _tile_key(tx, ty)
	_tiles[key] = {
		"pos": Vector2i(tx, ty),
		"palette": clamp(palette, 0, 3)
	}

func _tile_key(tx: int, ty: int) -> String:
	return "%d,%d" % [tx, ty]

func _has_tile(tx: int, ty: int) -> bool:
	return _tiles.has(_tile_key(tx, ty))

func _render_world() -> void:
	for child in world.get_children():
		child.queue_free()

	var tile_visual_root := Node2D.new()
	tile_visual_root.name = "TileVisuals"
	world.add_child(tile_visual_root)

	var collision_root := Node2D.new()
	collision_root.name = "CollisionRuns"
	world.add_child(collision_root)

	var values: Array = _tiles.values()
	values.sort_custom(func(a: Dictionary, b: Dictionary):
		var ap: Vector2i = a["pos"]
		var bp: Vector2i = b["pos"]
		if ap.y == bp.y:
			return ap.x < bp.x
		return ap.y < bp.y
	)

	for v in values:
		var p: Vector2i = v["pos"]
		_create_tile_visual(tile_visual_root, p.x, p.y, int(v["palette"]))

	_create_merged_colliders(collision_root)

func _create_tile_visual(parent: Node2D, tx: int, ty: int, palette: int) -> void:
	var left_empty := not _has_tile(tx - 1, ty)
	var right_empty := not _has_tile(tx + 1, ty)

	var variant_x := 1
	if left_empty and not right_empty:
		variant_x = 0
	elif right_empty and not left_empty:
		variant_x = 2
	elif left_empty and right_empty:
		variant_x = int(abs(tx * 17 + ty * 3)) % 3

	var sprite := Sprite2D.new()
	sprite.texture = BLOCK_TEXTURE
	sprite.region_enabled = true
	sprite.region_rect = Rect2(variant_x * 16, palette * 16, 16, 16)
	sprite.scale = Vector2(tile_size / 16.0, tile_size / 16.0)
	sprite.position = Vector2((tx + 0.5) * tile_size, (ty + 0.5) * tile_size)
	parent.add_child(sprite)

func _create_merged_colliders(parent: Node2D) -> void:
	var rows := {}
	for value in _tiles.values():
		var p: Vector2i = value["pos"]
		if not rows.has(p.y):
			rows[p.y] = []
		rows[p.y].append(p.x)

	var row_keys: Array = rows.keys()
	row_keys.sort()

	for y in row_keys:
		var xs: Array = rows[y]
		xs.sort()
		if xs.is_empty():
			continue

		var start_x: int = xs[0]
		var prev_x: int = xs[0]
		for i in range(1, xs.size()):
			var x: int = xs[i]
			if x == prev_x + 1:
				prev_x = x
				continue
			_create_collision_run(parent, start_x, prev_x, int(y))
			start_x = x
			prev_x = x

		_create_collision_run(parent, start_x, prev_x, int(y))

func _create_collision_run(parent: Node2D, start_x: int, end_x: int, y: int) -> void:
	var run_tiles := (end_x - start_x) + 1
	var body := StaticBody2D.new()
	body.position = Vector2((start_x + end_x + 1) * 0.5 * tile_size, (y + 0.5) * tile_size)

	var shape := RectangleShape2D.new()
	shape.size = Vector2(run_tiles * tile_size, tile_size)

	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)

	parent.add_child(body)

func _spawn_ground_supports() -> void:
	var supports := Node2D.new()
	supports.name = "GroundSupports"
	add_child(supports)

	_add_ground_support(supports, Vector2(350, float((map_bottom_tile_y + 0.8) * tile_size)), Vector2(480, 30))
	_add_ground_support(supports, Vector2(2140, float((map_bottom_tile_y + 0.8) * tile_size)), Vector2(620, 30))
	_add_ground_support(supports, Vector2(3900, float((map_bottom_tile_y + 0.8) * tile_size)), Vector2(420, 30))

func _add_ground_support(parent: Node2D, pos: Vector2, size: Vector2) -> void:
	var ground := GROUND_SCENE.instantiate()
	ground.position = pos
	var collider: CollisionShape2D = ground.get_node("CollisionShape2D")
	var shape := collider.shape as RectangleShape2D
	if shape:
		var unique_shape := shape.duplicate() as RectangleShape2D
		if unique_shape:
			unique_shape.size = size
			collider.shape = unique_shape
	parent.add_child(ground)

func _create_world_bounds() -> void:
	var bounds_root := Node2D.new()
	bounds_root.name = "WorldBounds"
	add_child(bounds_root)

	var world_px: float = float(map_width_tiles * tile_size)
	var world_height: float = float((map_bottom_tile_y + 8) * tile_size)

	# Invisible side blockers so player cannot walk out of map.
	_make_bound_rect(bounds_root, Vector2(-0.5 * tile_size, world_height * 0.5), Vector2(tile_size, world_height))
	_make_bound_rect(bounds_root, Vector2(world_px + 0.5 * tile_size, world_height * 0.5), Vector2(tile_size, world_height))
	_make_bound_rect(bounds_root, Vector2(world_px * 0.5, -2.5 * tile_size), Vector2(world_px + 2 * tile_size, tile_size))

	# Killzone catches any deep fall.
	var killzone := Area2D.new()
	killzone.name = "Killzone"
	killzone.monitoring = true
	killzone.monitorable = true

	var kill_shape := RectangleShape2D.new()
	kill_shape.size = Vector2(world_px + 10 * tile_size, 6 * tile_size)

	var kill_collider := CollisionShape2D.new()
	kill_collider.shape = kill_shape
	killzone.add_child(kill_collider)
	killzone.position = Vector2(world_px * 0.5, float((map_bottom_tile_y + 5) * tile_size))

	killzone.body_entered.connect(_on_killzone_body_entered)
	add_child(killzone)

func _make_bound_rect(parent: Node, center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = center

	var shape := RectangleShape2D.new()
	shape.size = size

	var collider := CollisionShape2D.new()
	collider.shape = shape
	body.add_child(collider)

	parent.add_child(body)

func _on_killzone_body_entered(body: Node) -> void:
	if body is CharacterBody2D:
		notify_player_hurt("fall")

func _spawn_player() -> void:
	_player = PLAYER_SCENE.instantiate()
	_player.position = spawn.position
	add_child(_player)

	if _player.has_method("set_spawn_point"):
		_player.call("set_spawn_point", spawn.global_position)

	if _player.has_method("set_world_bounds"):
		_player.call("set_world_bounds", -tile_size, map_width_tiles * tile_size + tile_size, (map_bottom_tile_y + 6) * tile_size)

	var camera: Camera2D = _player.get_node("Camera2D")
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = map_width_tiles * tile_size
	camera.limit_bottom = (map_bottom_tile_y + 5) * tile_size

func _spawn_coins() -> void:
	for child in pickups.get_children():
		child.queue_free()

	var coin_tiles := [
		Vector2i(4, 20), Vector2i(13, 19), Vector2i(22, 18), Vector2i(33, 19),
		Vector2i(43, 18), Vector2i(53, 17), Vector2i(64, 18), Vector2i(75, 17),
		Vector2i(86, 16), Vector2i(98, 15), Vector2i(111, 14), Vector2i(124, 13),
		Vector2i(46, 13), Vector2i(73, 11), Vector2i(90, 10), Vector2i(107, 9)
	]

	_total_coins = coin_tiles.size()
	for c in coin_tiles:
		var coin := COIN_SCENE.instantiate()
		coin.position = Vector2((c.x + 0.5) * tile_size, (c.y + 0.15) * tile_size)
		coin.add_to_group("coin_pickup")
		pickups.add_child(coin)

func _spawn_hazards() -> void:
	for child in hazards.get_children():
		child.queue_free()

	var hazard_defs := [
		{"tile": Vector2i(26, 18), "variant": "green"},
		{"tile": Vector2i(48, 18), "variant": "purple"},
		{"tile": Vector2i(82, 17), "variant": "green"},
		{"tile": Vector2i(102, 15), "variant": "purple"}
	]

	for entry in hazard_defs:
		var h := HAZARD_SCENE.instantiate()
		var t: Vector2i = entry["tile"]
		h.position = Vector2((t.x + 0.5) * tile_size, (t.y + 0.5) * tile_size)
		h.set("variant", entry["variant"])
		hazards.add_child(h)

func _spawn_decor() -> void:
	for child in decor.get_children():
		child.queue_free()

	var fruit_positions := [
		Vector2(520, 612), Vector2(1480, 560), Vector2(2380, 495), Vector2(3550, 430)
	]
	for pos in fruit_positions:
		var fruit := Sprite2D.new()
		fruit.texture = FRUIT_TEXTURE
		fruit.region_enabled = true
		fruit.region_rect = Rect2(16, 0, 16, 16)
		fruit.scale = Vector2(2.0, 2.0)
		fruit.position = pos
		decor.add_child(fruit)

	# World tileset decorative bits to better match bundle style.
	var deco_tiles := [
		{"pos": Vector2(900, 610), "region": Rect2(16, 16, 16, 16)},
		{"pos": Vector2(1560, 580), "region": Rect2(32, 16, 16, 16)},
		{"pos": Vector2(2120, 540), "region": Rect2(48, 16, 16, 16)},
		{"pos": Vector2(2940, 470), "region": Rect2(64, 16, 16, 16)},
		{"pos": Vector2(3440, 430), "region": Rect2(80, 16, 16, 16)}
	]

	for d in deco_tiles:
		var s := Sprite2D.new()
		s.texture = WORLD_TILESET_TEXTURE
		s.region_enabled = true
		s.region_rect = d["region"]
		s.scale = Vector2(2.0, 2.0)
		s.position = d["pos"]
		decor.add_child(s)

	# Optional artist/debug board using provided debug sprite sheet.
	var board := Sprite2D.new()
	board.texture = KNIGHT_DEBUG_TEXTURE
	board.scale = Vector2(0.25, 0.25)
	board.modulate = Color(1, 1, 1, 0.65)
	board.position = Vector2(map_width_tiles * tile_size - 300, 210)
	decor.add_child(board)

func _spawn_signs() -> void:
	_make_sign("Welcome!", Vector2(250, 620))
	_make_sign("Great jump line", Vector2(1680, 500))
	_make_sign("Collect all coins", Vector2(2680, 430))
	_make_sign("Almost there", Vector2(3650, 360))

func _make_sign(text_value: String, pos: Vector2) -> void:
	var label := Label.new()
	label.text = text_value
	label.position = pos

	var settings := LabelSettings.new()
	settings.font = PIXEL_FONT_BOLD
	settings.font_size = 20
	settings.font_color = Color(0.07, 0.24, 0.46, 1)
	settings.outline_size = 2
	settings.outline_color = Color(0.95, 0.98, 1, 1)
	label.label_settings = settings

	decor.add_child(label)

