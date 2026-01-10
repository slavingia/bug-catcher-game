extends Node2D

@export var is_pollinated: bool = false
@export var pollination_points: int = 10

@onready var sprite: Sprite2D = $Sprite2D
@onready var shadow: Sprite2D = $Shadow
@onready var pollination_area: Area2D = $PollinationArea

var pollen_color = Color(1, 1, 0.8, 1)
var pollinated_color = Color(1, 0.6, 0.8, 1)
var base_sprite_scale: Vector2 = Vector2.ONE

func _ready():
	add_to_group("flowers")
	sprite.modulate = pollen_color
	pollination_area.area_entered.connect(_on_area_entered)
	base_sprite_scale = sprite.scale

	# Apply initial perspective scaling based on spawn position
	update_perspective()

func update_perspective():
	var depth_scale = DepthManager.get_scale_for_y(global_position.y)
	sprite.scale = base_sprite_scale * depth_scale

	# Shadow configuration
	shadow.scale = Vector2(depth_scale * 0.7, depth_scale * 0.35)
	shadow.modulate.a = 0.35

func _on_area_entered(area: Area2D):
	if area.is_in_group("bee") and not is_pollinated:
		pollinate()

func pollinate():
	if is_pollinated:
		return

	is_pollinated = true
	sprite.modulate = pollinated_color

	var tween = create_tween()
	tween.tween_property(sprite, "scale", base_sprite_scale * DepthManager.get_scale_for_y(global_position.y) * 1.3, 0.2)
	tween.tween_property(sprite, "scale", base_sprite_scale * DepthManager.get_scale_for_y(global_position.y), 0.2)

func can_pollinate() -> bool:
	return not is_pollinated
