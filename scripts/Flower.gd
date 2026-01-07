extends Node2D

@export var is_pollinated: bool = false
@export var pollination_points: int = 10

@onready var sprite: Sprite2D = $Sprite2D
@onready var pollination_area: Area2D = $PollinationArea

var pollen_color = Color(1, 1, 0.5, 1)
var pollinated_color = Color(1, 0.5, 1, 1)

func _ready():
	add_to_group("flowers")
	sprite.modulate = pollen_color
	pollination_area.area_entered.connect(_on_area_entered)

func _on_area_entered(area: Area2D):
	if area.is_in_group("bee") and not is_pollinated:
		pollinate()

func pollinate():
	if is_pollinated:
		return

	is_pollinated = true
	sprite.modulate = pollinated_color

	var tween = create_tween()
	tween.tween_property(sprite, "scale", Vector2(1.3, 1.3), 0.2)
	tween.tween_property(sprite, "scale", Vector2(1.0, 1.0), 0.2)

func can_pollinate() -> bool:
	return not is_pollinated
