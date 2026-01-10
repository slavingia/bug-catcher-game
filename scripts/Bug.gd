extends Node2D

@export var bug_type: String = "fly"
@export var speed: float = 100.0
@export var difficulty: float = 1.0
@export var points: int = 10
@export var ability_granted: String = ""
@export var ability_ammo: int = 0
@export var fly_height: float = 30.0  # How high the bug flies above ground
@export var height_variation: float = 15.0  # How much the height varies while flying

@onready var sprite: Sprite2D = $Sprite2D
@onready var shadow: Sprite2D = $Shadow
@onready var hitbox: Area2D = $Hitbox
@onready var move_timer: Timer = $MoveTimer

var direction: Vector2 = Vector2.ZERO
var is_caught: bool = false
var pollination_timer: float = 0.0
var slowed_timer: float = 0.0
var original_speed: float = 0.0
var hover_offset: float = 0.0
var wing_timer: float = 0.0
var base_sprite_scale: Vector2 = Vector2.ONE
var current_height: float = 0.0
var buzz_timer: float = 0.0

func _ready():
	hitbox.add_to_group("bugs")
	if bug_type == "bee":
		hitbox.add_to_group("bee")
	move_timer.timeout.connect(_on_move_timer_timeout)
	move_timer.start()
	_choose_new_direction()
	original_speed = speed
	hover_offset = randf() * TAU
	base_sprite_scale = sprite.scale

func _physics_process(delta: float):
	if is_caught:
		return

	if slowed_timer > 0:
		slowed_timer -= delta
		if slowed_timer <= 0:
			speed = original_speed
			sprite.modulate = Color.WHITE

	position += direction * speed * delta

	# World boundaries (matching Main.gd constants)
	const WORLD_WIDTH = 2400.0
	const WORLD_HEIGHT = 1200.0
	const FENCE_MARGIN = 120.0
	const GRASS_TOP = 500.0

	# Bounce off world boundaries (stay within grass area)
	if position.x < FENCE_MARGIN + 50 or position.x > WORLD_WIDTH - FENCE_MARGIN - 50:
		direction.x = -direction.x
		position.x = clamp(position.x, FENCE_MARGIN + 50, WORLD_WIDTH - FENCE_MARGIN - 50)
	if position.y < GRASS_TOP + 50 or position.y > WORLD_HEIGHT - 50:
		direction.y = -direction.y
		position.y = clamp(position.y, GRASS_TOP + 50, WORLD_HEIGHT - 50)

	if direction.x != 0:
		sprite.flip_h = direction.x < 0

	wing_timer += delta

	# Calculate current flying height with bobbing
	current_height = fly_height + sin(wing_timer * 3.0 + hover_offset) * height_variation

	# Wing flapping animation
	var wing_scale = 1.0 + sin(wing_timer * 15.0) * 0.05

	# Update 2.5D perspective
	update_perspective(wing_scale)

	if bug_type == "bee":
		pollination_timer += delta
		if pollination_timer >= 2.0:
			pollination_timer = 0.0
			check_for_flowers()

	# Occasional buzz sound (random interval 2-5 seconds)
	buzz_timer -= delta
	if buzz_timer <= 0:
		buzz_timer = randf_range(2.0, 5.0)
		if randf() < 0.3:  # 30% chance to actually buzz
			SFXManager.play_buzz()

func update_perspective(wing_scale: float):
	# Get depth scale based on Y position
	var depth_scale = DepthManager.get_scale_for_y(global_position.y)

	# Apply perspective and wing animation to sprite
	sprite.scale = base_sprite_scale * depth_scale * wing_scale

	# Position sprite above shadow based on flying height
	sprite.position.y = -current_height * depth_scale

	# Shadow configuration
	var shadow_scale = DepthManager.get_shadow_scale(current_height)
	shadow.scale = shadow_scale * depth_scale
	shadow.modulate.a = DepthManager.get_shadow_alpha(current_height)
	shadow.position = Vector2(current_height * 0.15, 0)  # Slight offset for depth effect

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

	# Add points to player
	if player.has_method("add_points"):
		player.add_points(points)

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
