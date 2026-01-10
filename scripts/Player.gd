extends CharacterBody2D

@export var speed: float = 300.0
@export var net_swing_duration: float = 0.4
@export var net_catch_radius: float = 80.0

var player_id: int = 1
var bugs_caught: int = 0
var total_points: int = 0
var current_ability: String = ""
var ability_ammo: int = 0
var speed_boost_timer: float = 0.0
var base_speed: float = 300.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var shadow: Sprite2D = $Shadow
@onready var net_sprite: Sprite2D = $NetSprite
@onready var net_area: Area2D = $NetArea
@onready var net_collision: CollisionShape2D = $NetArea/CollisionShape2D
@onready var ability_timer: Timer = $AbilityTimer
@onready var name_label: Label = $NameLabel

var is_swinging_net: bool = false
var net_swing_timer: float = 0.0
var swing_start_angle: float = 0.0
var swing_target_angle: float = 0.0
var base_sprite_scale: Vector2 = Vector2.ONE

func _ready():
	add_to_group("players")
	net_area.monitoring = false
	net_sprite.visible = false
	name_label.text = "Player " + str(player_id)
	base_sprite_scale = sprite.scale

	if OS.has_feature("web") or is_multiplayer_authority():
		net_area.area_entered.connect(_on_net_area_entered)

func _physics_process(delta: float):
	if not OS.has_feature("web") and not is_multiplayer_authority():
		return

	if speed_boost_timer > 0:
		speed_boost_timer -= delta
		if speed_boost_timer <= 0:
			speed = base_speed
			sprite.modulate = Color.WHITE

	var input_vector = Vector2.ZERO
	input_vector.x = Input.get_axis("move_left", "move_right")
	input_vector.y = Input.get_axis("move_up", "move_down")

	if input_vector.length() > 0:
		input_vector = input_vector.normalized()
		velocity = input_vector * speed
	else:
		velocity = velocity.move_toward(Vector2.ZERO, speed * delta * 5)

	move_and_slide()

	# Clamp player position within world bounds (grass area only)
	const WORLD_WIDTH = 2400.0
	const WORLD_HEIGHT = 1200.0
	const FENCE_MARGIN = 120.0
	const GRASS_TOP = 500.0
	position.x = clamp(position.x, FENCE_MARGIN + 30, WORLD_WIDTH - FENCE_MARGIN - 30)
	position.y = clamp(position.y, GRASS_TOP + 30, WORLD_HEIGHT - 30)

	if velocity.x != 0:
		sprite.flip_h = velocity.x < 0

	if Input.is_action_just_pressed("use_net") and not is_swinging_net:
		swing_net()

	if Input.is_action_just_pressed("use_ability") and current_ability != "" and ability_ammo > 0:
		use_ability()

	if is_swinging_net:
		update_net_swing(delta)

	# Update 2.5D perspective scaling
	update_perspective()

func update_perspective():
	# Scale sprite based on Y position for depth effect
	var depth_scale = DepthManager.get_scale_for_y(global_position.y)
	sprite.scale = base_sprite_scale * depth_scale

	# Shadow stays on ground, slightly offset and flattened
	shadow.scale = Vector2(depth_scale * 0.8, depth_scale * 0.4)
	shadow.modulate.a = 0.4

func swing_net():
	is_swinging_net = true
	net_swing_timer = net_swing_duration
	net_sprite.visible = true
	net_area.monitoring = true
	SFXManager.play_swing()

	var mouse_pos = get_global_mouse_position()
	var direction = (mouse_pos - global_position).normalized()
	var target_angle = direction.angle()

	swing_start_angle = target_angle - PI / 3
	swing_target_angle = target_angle + PI / 3

	net_sprite.rotation = swing_start_angle
	net_area.rotation = swing_start_angle
	net_sprite.scale = Vector2(0.8, 0.8)

	if not OS.has_feature("web"):
		rpc("sync_net_swing", swing_start_angle, swing_target_angle)

func update_net_swing(delta: float):
	net_swing_timer -= delta
	var progress = 1.0 - (net_swing_timer / net_swing_duration)

	var swing_progress = ease(progress, -2.0)
	var current_angle = lerp(swing_start_angle, swing_target_angle, swing_progress)

	net_sprite.rotation = current_angle
	net_area.rotation = current_angle

	var scale_curve = 1.0 + 0.3 * sin(progress * PI)
	net_sprite.scale = Vector2(scale_curve, scale_curve)

	net_sprite.modulate.a = 1.0 - (progress * 0.3)

	if net_swing_timer <= 0:
		is_swinging_net = false
		net_sprite.visible = false
		net_area.monitoring = false
		net_sprite.scale = Vector2(1, 1)
		net_sprite.modulate.a = 1.0

@rpc("any_peer", "call_local")
func sync_net_swing(start_angle: float, target_angle: float):
	if not is_multiplayer_authority():
		is_swinging_net = true
		net_swing_timer = net_swing_duration
		net_sprite.visible = true
		swing_start_angle = start_angle
		swing_target_angle = target_angle
		net_sprite.rotation = start_angle

func _on_net_area_entered(area: Area2D):
	if area.is_in_group("bugs"):
		var bug = area.get_parent()
		if bug.has_method("get_caught"):
			bug.get_caught(self)
			spawn_catch_effect()

func spawn_catch_effect():
	var effect = Node2D.new()
	effect.global_position = net_sprite.global_position
	get_parent().add_child(effect)

	var tween = effect.create_tween()
	tween.tween_property(effect, "scale", Vector2(2, 2), 0.3)
	tween.parallel().tween_property(effect, "modulate:a", 0.0, 0.3)
	tween.tween_callback(effect.queue_free)

func spawn_points_popup(points: int):
	var label = Label.new()
	label.text = "+%d" % points
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color(1, 1, 0.3, 1))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	label.add_theme_constant_override("outline_size", 3)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.global_position = global_position - Vector2(20, 60)
	label.z_index = 50
	get_parent().add_child(label)

	var tween = label.create_tween()
	tween.tween_property(label, "position:y", label.position.y - 50, 0.6).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.6).set_delay(0.3)
	tween.tween_callback(label.queue_free)

@rpc("any_peer", "call_local")
func sync_bug_catch(count: int, points: int):
	bugs_caught = count
	total_points = points

func add_points(pts: int):
	# Called when bug is caught via spear or other means
	bugs_caught += 1
	total_points += pts
	spawn_points_popup(pts)
	SFXManager.play_catch()
	if not OS.has_feature("web"):
		rpc("sync_bug_catch", bugs_caught, total_points)

func grant_ability(ability_name: String, ammo: int):
	current_ability = ability_name
	ability_ammo = ammo
	SFXManager.play_powerup()
	if not OS.has_feature("web"):
		rpc("sync_ability", ability_name, ammo)

@rpc("any_peer", "call_local")
func sync_ability(ability_name: String, ammo: int):
	current_ability = ability_name
	ability_ammo = ammo

func use_ability():
	match current_ability:
		"spear":
			throw_spear()
			ability_ammo -= 1
			if ability_ammo <= 0:
				current_ability = ""
		"web":
			throw_web()
			ability_ammo -= 1
			if ability_ammo <= 0:
				current_ability = ""
		"speed_boost":
			activate_speed_boost()
			ability_ammo -= 1
			if ability_ammo <= 0:
				current_ability = ""
	if not OS.has_feature("web"):
		rpc("sync_ability_use", current_ability, ability_ammo)

@rpc("any_peer", "call_local")
func sync_ability_use(ability_name: String, ammo: int):
	current_ability = ability_name
	ability_ammo = ammo

func throw_spear():
	var spear_scene = preload("res://scenes/Spear.tscn")
	var spear = spear_scene.instantiate()
	get_parent().add_child(spear)

	var mouse_pos = get_global_mouse_position()
	var direction = (mouse_pos - global_position).normalized()

	spear.global_position = global_position
	spear.setup(direction, player_id)

func throw_web():
	var web_scene = preload("res://scenes/Web.tscn")
	var web = web_scene.instantiate()
	get_parent().add_child(web)

	var mouse_pos = get_global_mouse_position()
	var direction = (mouse_pos - global_position).normalized()

	web.global_position = global_position
	web.setup(direction, player_id)

func activate_speed_boost():
	speed = base_speed * 2.0
	speed_boost_timer = 5.0
	sprite.modulate = Color(0.4, 0.9, 1, 1)


func set_player_name(p_name: String):
	name_label.text = p_name
	if not OS.has_feature("web"):
		rpc("sync_player_name", p_name)

@rpc("any_peer", "call_local")
func sync_player_name(p_name: String):
	name_label.text = p_name
