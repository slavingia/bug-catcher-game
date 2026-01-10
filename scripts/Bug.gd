extends Node2D

enum BugBehavior { WANDER, FLEE, CHASE, SWARM, ERRATIC, AMBUSH }

@export var bug_type: String = "fly"
@export var speed: float = 100.0
@export var difficulty: float = 1.0
@export var points: int = 10
@export var ability_granted: String = ""
@export var ability_ammo: int = 0
@export var fly_height: float = 30.0  # How high the bug flies above ground
@export var height_variation: float = 15.0  # How much the height varies while flying
@export var behavior: BugBehavior = BugBehavior.WANDER
@export var awareness_radius: float = 200.0  # How far bug can "see" player
@export var flee_speed_multiplier: float = 1.6
@export var lunge_speed_multiplier: float = 2.5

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

# Behavior state
var is_alerted: bool = false
var alert_timer: float = 0.0
var ambush_triggered: bool = false
var erratic_timer: float = 0.0
var flee_cooldown: float = 0.0

func _ready():
	hitbox.add_to_group("bugs")
	add_to_group(bug_type)  # Add bug itself to type-specific group for swarming
	if bug_type == "bee":
		hitbox.add_to_group("bee")
	move_timer.timeout.connect(_on_move_timer_timeout)
	move_timer.start()
	_choose_new_direction()
	original_speed = speed
	hover_offset = randf() * TAU
	base_sprite_scale = sprite.scale

	# AMBUSH bugs start stationary
	if behavior == BugBehavior.AMBUSH:
		speed = 0
		direction = Vector2.ZERO

func _physics_process(delta: float):
	if is_caught:
		return

	if slowed_timer > 0:
		slowed_timer -= delta
		if slowed_timer <= 0:
			speed = original_speed
			sprite.modulate = Color.WHITE

	# Process behavior-specific logic
	_process_behavior(delta)

	# Apply movement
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

	# Wing flapping animation - faster when alerted
	var flap_speed := 15.0 if not is_alerted else 25.0
	var wing_scale := 1.0 + sin(wing_timer * flap_speed) * 0.05

	# Update 2.5D perspective
	update_perspective(wing_scale)

	# Alert visual feedback
	_update_alert_visuals(delta)

	if bug_type == "bee":
		pollination_timer += delta
		if pollination_timer >= 2.0:
			pollination_timer = 0.0
			check_for_flowers()

	# Occasional buzz sound (more frequent when alerted)
	buzz_timer -= delta
	var buzz_chance := 0.5 if is_alerted else 0.3
	if buzz_timer <= 0:
		buzz_timer = randf_range(1.0, 3.0) if is_alerted else randf_range(2.0, 5.0)
		if randf() < buzz_chance:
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

# === BEHAVIOR SYSTEM ===

func _process_behavior(delta: float) -> void:
	match behavior:
		BugBehavior.WANDER:
			_behavior_wander(delta)
		BugBehavior.FLEE:
			_behavior_flee(delta)
		BugBehavior.CHASE:
			_behavior_chase(delta)
		BugBehavior.SWARM:
			_behavior_swarm(delta)
		BugBehavior.ERRATIC:
			_behavior_erratic(delta)
		BugBehavior.AMBUSH:
			_behavior_ambush(delta)

func _behavior_wander(_delta: float) -> void:
	# Default behavior - just random movement via timer
	is_alerted = false
	if slowed_timer <= 0:
		speed = original_speed

func _behavior_flee(delta: float) -> void:
	flee_cooldown -= delta
	var player := _get_nearest_player()

	if player:
		var dist := global_position.distance_to(player.global_position)
		if dist < awareness_radius:
			# Flee from player!
			is_alerted = true
			flee_cooldown = 0.5  # Stay fleeing for a bit after losing sight
			var flee_dir := (global_position - player.global_position).normalized()
			direction = direction.lerp(flee_dir, 0.15)  # Smooth turning
			if slowed_timer <= 0:
				speed = original_speed * flee_speed_multiplier
		elif flee_cooldown <= 0:
			is_alerted = false
			if slowed_timer <= 0:
				speed = original_speed
	elif flee_cooldown <= 0:
		is_alerted = false
		if slowed_timer <= 0:
			speed = original_speed

func _behavior_chase(_delta: float) -> void:
	var player := _get_nearest_player()

	if player:
		var dist := global_position.distance_to(player.global_position)
		if dist < awareness_radius * 1.5:  # Larger awareness for chasers
			is_alerted = true
			var chase_dir := (player.global_position - global_position).normalized()
			direction = direction.lerp(chase_dir, 0.08)  # Slow, creepy turning
			if slowed_timer <= 0:
				speed = original_speed * 0.7  # Slow but persistent
		else:
			is_alerted = false
	else:
		is_alerted = false

func _behavior_swarm(delta: float) -> void:
	# Find other bugs of the same type and move toward the group
	var same_type_bugs := get_tree().get_nodes_in_group(bug_type)
	var group_center := Vector2.ZERO
	var count := 0

	for bug in same_type_bugs:
		if bug != self and is_instance_valid(bug) and not bug.is_caught:
			var dist := global_position.distance_to(bug.global_position)
			if dist < 300:  # Swarm radius
				group_center += bug.global_position
				count += 1

	if count > 0:
		group_center /= count
		var to_center := (group_center - global_position).normalized()
		# Blend between random movement and group cohesion
		direction = direction.lerp(to_center, 0.05)

	# Also flee from player if too close
	var player := _get_nearest_player()
	if player:
		var dist := global_position.distance_to(player.global_position)
		if dist < awareness_radius * 0.7:
			is_alerted = true
			var flee_dir := (global_position - player.global_position).normalized()
			direction = direction.lerp(flee_dir, 0.1)
		else:
			is_alerted = false
	else:
		is_alerted = false

func _behavior_erratic(delta: float) -> void:
	erratic_timer -= delta

	if erratic_timer <= 0:
		# Random direction change
		erratic_timer = randf_range(0.15, 0.5)
		var turn_amount := randf_range(-PI * 0.6, PI * 0.6)
		direction = direction.rotated(turn_amount).normalized()

	# Speed varies erratically too
	if slowed_timer <= 0:
		speed = original_speed * randf_range(0.7, 1.4)

	# Extra erratic when player is near
	var player := _get_nearest_player()
	if player:
		var dist := global_position.distance_to(player.global_position)
		if dist < awareness_radius:
			is_alerted = true
			erratic_timer *= 0.5  # Change direction more frequently
		else:
			is_alerted = false
	else:
		is_alerted = false

func _behavior_ambush(delta: float) -> void:
	var player := _get_nearest_player()

	if ambush_triggered:
		# Already lunging - gradually slow down
		if slowed_timer <= 0:
			speed = maxf(speed * 0.97, original_speed * 0.5)
		# Reset after slowing down enough
		if speed <= original_speed * 0.6:
			ambush_triggered = false
			is_alerted = false
			speed = 0
			direction = Vector2.ZERO
	elif player:
		var dist := global_position.distance_to(player.global_position)
		if dist < 120:  # Close enough - LUNGE!
			is_alerted = true
			ambush_triggered = true
			direction = (player.global_position - global_position).normalized()
			speed = original_speed * lunge_speed_multiplier
			# Visual feedback - brief scale up
			var tween := create_tween()
			tween.tween_property(sprite, "scale", base_sprite_scale * 1.3, 0.1)
			tween.tween_property(sprite, "scale", base_sprite_scale, 0.2)
		elif dist < awareness_radius:
			# Player nearby but not close enough - subtle warning
			is_alerted = true
			# Slight trembling
			sprite.position.x = sin(wing_timer * 30) * 1.5
		else:
			is_alerted = false
			sprite.position.x = 0
	else:
		is_alerted = false

func _get_nearest_player() -> Node2D:
	var players := get_tree().get_nodes_in_group("players")
	var nearest: Node2D = null
	var nearest_dist := awareness_radius * 2  # Start with max range

	for p in players:
		if is_instance_valid(p):
			var dist := global_position.distance_to(p.global_position)
			if dist < nearest_dist:
				nearest = p
				nearest_dist = dist

	return nearest

func _update_alert_visuals(_delta: float) -> void:
	if is_alerted:
		# Tint sprite slightly red/orange when alerted
		if behavior == BugBehavior.AMBUSH and ambush_triggered:
			sprite.modulate = Color(1.3, 0.8, 0.8, 1)  # Red tint when lunging
		elif behavior == BugBehavior.FLEE:
			sprite.modulate = Color(1.1, 1.1, 0.9, 1)  # Slight pale/scared
		else:
			sprite.modulate = Color(1.1, 1.0, 0.9, 1)
	elif slowed_timer <= 0:
		sprite.modulate = Color.WHITE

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
