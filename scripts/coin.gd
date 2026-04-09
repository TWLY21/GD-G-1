extends Area2D

@onready var sprite: Sprite2D = $CoinSprite
var _frame_time := 0.0
var _frame := 0
var _picked := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	_frame_time += delta
	if _frame_time >= 0.08:
		_frame_time = 0.0
		_frame = (_frame + 1) % 12
		sprite.region_rect = Rect2(_frame * 16, 0, 16, 16)

func _on_body_entered(body: Node) -> void:
	if _picked:
		return
	if body is CharacterBody2D:
		_picked = true
		var scene := get_tree().current_scene
		if scene and scene.has_method("notify_coin_collected"):
			scene.call("notify_coin_collected")
		call_deferred("queue_free")
