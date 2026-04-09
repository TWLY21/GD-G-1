extends Area2D

const GREEN_TEXTURE := preload("res://brackeys_platformer_assets/sprites/slime_green.png")
const PURPLE_TEXTURE := preload("res://brackeys_platformer_assets/sprites/slime_purple.png")

@export_enum("green", "purple") var variant := "green"

@onready var sprite: Sprite2D = $SlimeSprite
var _frame_time := 0.0
var _frame := 0
var _triggered := false

func _ready() -> void:
	_apply_variant_texture()
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_frame_time += delta
	if _frame_time >= 0.12:
		_frame_time = 0.0
		_frame = (_frame + 1) % 4
		sprite.region_rect = Rect2(_frame * 24, 0, 24, 24)

func _apply_variant_texture() -> void:
	sprite.texture = PURPLE_TEXTURE if variant == "purple" else GREEN_TEXTURE

func _on_body_entered(body: Node) -> void:
	if _triggered:
		return
	if body is CharacterBody2D:
		_triggered = true
		var scene := get_tree().current_scene
		if scene and scene.has_method("notify_player_hurt"):
			scene.call_deferred("notify_player_hurt", "hazard")
		else:
			get_tree().call_deferred("reload_current_scene")
