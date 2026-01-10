extends Area2D

@export var speed: float = 1200.0
var direction: Vector2 = Vector2.ZERO
var owner_id: int = -1
var time_alive: float = 0.0
var bugs_hit: Array = []  # Track bugs already hit to avoid double-hits
var owner_player = null
var kill_count: int = 0
var multikill_announced: bool = false

@onready var sprite: Sprite2D = $Sprite2D

func _ready():
	area_entered.connect(_on_area_entered)
	# Don't connect body_entered - we want spear to fly over fences

func setup(dir: Vector2, p_owner_id: int):
	direction = dir.normalized()
	rotation = direction.angle()
	owner_id = p_owner_id

	# Cache the owner player reference
	var players = get_tree().get_nodes_in_group("players")
	for player in players:
		if player.player_id == owner_id:
			owner_player = player
			break

	# Launch animation - start small and grow
	scale = Vector2(0.3, 0.3)
	modulate = Color(1.2, 1.2, 0.8, 1)  # Slight glow

	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.2, 1.2), 0.1).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.05)

func _physics_process(delta: float):
	time_alive += delta

	# Move at constant high speed
	position += direction * speed * delta

	# Slight rotation wobble for dynamic feel
	var wobble = sin(time_alive * 25.0) * 0.03
	rotation = direction.angle() + wobble

	# Spawn trail particles
	if fmod(time_alive, 0.03) < delta:
		spawn_trail()

	# World boundaries
	const WORLD_WIDTH = 2400.0
	const WORLD_HEIGHT = 1200.0

	if position.x < -100 or position.x > WORLD_WIDTH + 100 or \
	   position.y < -100 or position.y > WORLD_HEIGHT + 100:
		queue_free()

func _on_area_entered(area: Area2D):
	if area.is_in_group("bugs"):
		var bug = area.get_parent()

		# Skip if we already hit this bug
		if bug in bugs_hit:
			return

		bugs_hit.append(bug)
		kill_count += 1

		if bug.has_method("get_caught") and owner_player:
			bug.get_caught(owner_player)
			create_hit_effect()
			spawn_impact_burst()

			# Check for multi-kill (2+ bugs)
			if kill_count >= 2 and not multikill_announced:
				multikill_announced = true
				_trigger_multikill_effect()

func spawn_trail():
	var trail = Sprite2D.new()
	trail.texture = sprite.texture
	trail.global_position = global_position
	trail.rotation = rotation
	trail.scale = Vector2(0.6, 0.6)
	trail.modulate = Color(1, 0.9, 0.5, 0.6)
	trail.z_index = -1
	get_parent().add_child(trail)

	var tween = trail.create_tween()
	tween.tween_property(trail, "scale", Vector2(0.2, 0.2), 0.15)
	tween.parallel().tween_property(trail, "modulate:a", 0.0, 0.15)
	tween.tween_callback(trail.queue_free)

func create_hit_effect():
	var effect = Sprite2D.new()
	effect.texture = sprite.texture
	effect.global_position = global_position
	effect.rotation = rotation
	effect.modulate = Color(1, 1, 0.5, 0.8)
	get_parent().add_child(effect)

	var tween = effect.create_tween()
	tween.tween_property(effect, "scale", Vector2(2.0, 2.0), 0.15)
	tween.parallel().tween_property(effect, "modulate:a", 0.0, 0.15)
	tween.tween_callback(effect.queue_free)

func spawn_impact_burst():
	# Create multiple particles bursting outward
	for i in range(6):
		var particle = ColorRect.new()
		particle.size = Vector2(8, 8)
		particle.color = Color(1, 0.8, 0.2, 1)
		particle.global_position = global_position - Vector2(4, 4)
		get_parent().add_child(particle)

		var angle = (TAU / 6) * i + randf() * 0.5
		var vel = Vector2(cos(angle), sin(angle)) * randf_range(80, 150)

		var tween = particle.create_tween()
		tween.tween_property(particle, "position", particle.position + vel, 0.3).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(particle, "modulate:a", 0.0, 0.3)
		tween.parallel().tween_property(particle, "size", Vector2(2, 2), 0.3)
		tween.tween_callback(particle.queue_free)

func _trigger_multikill_effect():
	# Play epic multikill sound
	SFXManager.play_multikill(kill_count)

	# Create "DOUBLE KILL!" or "MULTI KILL!" text popup
	var kill_text := "DOUBLE KILL!" if kill_count == 2 else "MULTI KILL x%d!" % kill_count

	var label = Label.new()
	label.text = kill_text
	label.add_theme_font_size_override("font_size", 32)
	label.add_theme_color_override("font_color", Color(1, 0.3, 0.1, 1))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", 4)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.global_position = global_position - Vector2(100, 50)
	label.z_index = 100
	get_parent().add_child(label)

	# Animate the text
	label.scale = Vector2(0.5, 0.5)
	var tween = label.create_tween()
	tween.tween_property(label, "scale", Vector2(1.2, 1.2), 0.15).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "scale", Vector2(1.0, 1.0), 0.1)
	tween.tween_property(label, "position:y", label.position.y - 40, 0.8).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.8).set_delay(0.5)
	tween.tween_callback(label.queue_free)

	# Create explosion ring effect
	for ring in range(3):
		var ring_node = ColorRect.new()
		ring_node.size = Vector2(20, 20)
		ring_node.color = Color(1, 0.5, 0.1, 0.8)
		ring_node.global_position = global_position - Vector2(10, 10)
		ring_node.pivot_offset = Vector2(10, 10)
		get_parent().add_child(ring_node)

		var ring_tween = ring_node.create_tween()
		ring_tween.set_parallel(true)
		ring_tween.tween_property(ring_node, "scale", Vector2(15, 15), 0.4 + ring * 0.1).set_ease(Tween.EASE_OUT)
		ring_tween.tween_property(ring_node, "modulate:a", 0.0, 0.4 + ring * 0.1)
		ring_tween.set_parallel(false)
		ring_tween.tween_callback(ring_node.queue_free)
