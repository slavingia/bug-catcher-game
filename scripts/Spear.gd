extends Area2D

@export var speed: float = 700.0
@export var initial_speed: float = 900.0
var direction: Vector2 = Vector2.ZERO
var owner_id: int = -1
var current_speed: float = 0.0
var time_alive: float = 0.0

@onready var sprite: Sprite2D = $Sprite2D

func _ready():
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	current_speed = initial_speed

func setup(dir: Vector2, p_owner_id: int):
	direction = dir.normalized()
	rotation = direction.angle()
	owner_id = p_owner_id

	scale = Vector2(0.5, 0.5)
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.15).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float):
	time_alive += delta

	current_speed = lerp(current_speed, speed, delta * 3.0)
	position += direction * current_speed * delta

	var wobble = sin(time_alive * 20.0) * 0.02
	rotation = direction.angle() + wobble

	var screen_size = get_viewport_rect().size
	if position.x < -50 or position.x > screen_size.x + 50 or \
	   position.y < -50 or position.y > screen_size.y + 50:
		queue_free()

func _on_area_entered(area: Area2D):
	if area.is_in_group("bugs"):
		var bug = area.get_parent()
		if bug.has_method("get_caught"):
			var players = get_tree().get_nodes_in_group("players")
			for player in players:
				if player.player_id == owner_id:
					bug.get_caught(player)
					break
			create_hit_effect()
			queue_free()

func _on_body_entered(_body):
	create_hit_effect()
	queue_free()

func create_hit_effect():
	var effect = Sprite2D.new()
	effect.texture = sprite.texture
	effect.global_position = global_position
	effect.rotation = rotation
	get_parent().add_child(effect)

	var tween = effect.create_tween()
	tween.tween_property(effect, "scale", Vector2(1.5, 1.5), 0.2)
	tween.parallel().tween_property(effect, "modulate:a", 0.0, 0.2)
	tween.tween_callback(effect.queue_free)
