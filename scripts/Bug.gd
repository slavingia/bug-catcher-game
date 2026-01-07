extends Node2D

@export var bug_type: String = "fly"
@export var speed: float = 100.0
@export var difficulty: float = 1.0
@export var points: int = 10
@export var ability_granted: String = ""
@export var ability_ammo: int = 0

@onready var sprite: Sprite2D = $Sprite2D
@onready var hitbox: Area2D = $Hitbox
@onready var move_timer: Timer = $MoveTimer

var direction: Vector2 = Vector2.ZERO
var is_caught: bool = false
var pollination_timer: float = 0.0
var slowed_timer: float = 0.0
var original_speed: float = 0.0
var hover_offset: float = 0.0
var wing_timer: float = 0.0

func _ready():
	hitbox.add_to_group("bugs")
	if bug_type == "bee":
		hitbox.add_to_group("bee")
	move_timer.timeout.connect(_on_move_timer_timeout)
	move_timer.start()
	_choose_new_direction()
	original_speed = speed
	hover_offset = randf() * TAU

func _physics_process(delta: float):
	if is_caught:
		return

	if slowed_timer > 0:
		slowed_timer -= delta
		if slowed_timer <= 0:
			speed = original_speed
			sprite.modulate = Color.WHITE

	position += direction * speed * delta

	var screen_size = get_viewport_rect().size
	if position.x < 0 or position.x > screen_size.x:
		direction.x = -direction.x
	if position.y < 0 or position.y > screen_size.y:
		direction.y = -direction.y

	if direction.x != 0:
		sprite.flip_h = direction.x < 0

	wing_timer += delta
	var wing_scale = 1.0 + sin(wing_timer * 15.0) * 0.05
	sprite.scale = Vector2(wing_scale, wing_scale)

	sprite.position.y = sin(wing_timer * 3.0 + hover_offset) * 2.0

	if bug_type == "bee":
		pollination_timer += delta
		if pollination_timer >= 2.0:
			pollination_timer = 0.0
			check_for_flowers()

func _on_move_timer_timeout():
	if randf() < 0.3 / difficulty:
		_choose_new_direction()

func _choose_new_direction():
	var angle = randf() * TAU
	direction = Vector2(cos(angle), sin(angle)).normalized()

func get_caught(player):
	if is_caught:
		return

	is_caught = true

	if ability_granted != "":
		player.grant_ability(ability_granted, ability_ammo)

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector2.ZERO, 0.25).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "rotation", rotation + TAU, 0.25)
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	tween.set_parallel(false)
	tween.tween_callback(queue_free)

func check_for_flowers():
	var flowers = get_tree().get_nodes_in_group("flowers")
	var closest_flower = null
	var closest_distance = 999999.0

	for flower in flowers:
		if flower.has_method("can_pollinate") and flower.can_pollinate():
			var distance = global_position.distance_to(flower.global_position)
			if distance < closest_distance and distance < 200:
				closest_distance = distance
				closest_flower = flower

	if closest_flower:
		var dir_to_flower = (closest_flower.global_position - global_position).normalized()
		direction = dir_to_flower

func slow_down():
	speed = original_speed * 0.4
	slowed_timer = 3.0
	sprite.modulate = Color(0.7, 0.7, 0.9, 1.0)

	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color(0.8, 0.8, 1.0, 1.0), 0.3)
