extends "res://scripts/Bug.gd"

var flutter_timer: float = 0.0
var flutter_speed: float = 12.0
var flutter_amount: float = 0.08

func _physics_process(delta: float):
	if is_caught:
		super._physics_process(delta)
		return

	# Movement and direction changes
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
	flutter_timer += delta

	# Calculate current flying height with extra flutter bobbing
	current_height = fly_height + sin(wing_timer * 3.0 + hover_offset) * height_variation
	current_height += sin(flutter_timer * 4.0) * 5.0  # Extra flutter height

	# Flutter wing animation with scale variation
	var flutter = sin(flutter_timer * flutter_speed) * flutter_amount
	var flutter_scale = Vector2(1.0 + flutter, 1.0 - flutter * 0.5)

	# Update 2.5D perspective with flutter effect
	var depth_scale = DepthManager.get_scale_for_y(global_position.y)

	# Apply perspective, wing animation, and flutter to sprite
	sprite.scale = base_sprite_scale * depth_scale * flutter_scale

	# Position sprite above shadow based on flying height
	sprite.position.y = -current_height * depth_scale

	# Shadow configuration
	var shadow_scale = DepthManager.get_shadow_scale(current_height)
	shadow.scale = shadow_scale * depth_scale
	shadow.modulate.a = DepthManager.get_shadow_alpha(current_height)
	shadow.position = Vector2(current_height * 0.15, 0)

	if bug_type == "bee":
		pollination_timer += delta
		if pollination_timer >= 2.0:
			pollination_timer = 0.0
			check_for_flowers()
