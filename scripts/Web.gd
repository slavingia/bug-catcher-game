extends Area2D

@export var speed: float = 350.0
@export var lifetime: float = 4.0
var direction: Vector2 = Vector2.ZERO
var owner_id: int = -1
var time_alive: float = 0.0
var is_expanding: bool = true
var stuck_position: Vector2 = Vector2.ZERO
var is_stuck: bool = false

@onready var sprite: Sprite2D = $Sprite2D

func _ready():
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)

func setup(dir: Vector2, p_owner_id: int):
	direction = dir.normalized()
	rotation = direction.angle()
	owner_id = p_owner_id

	scale = Vector2(0.2, 0.2)
	modulate.a = 0.8

	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(1.0, 1.0), 0.3).set_ease(Tween.EASE_OUT)

func _physics_process(delta: float):
	time_alive += delta

	if time_alive >= lifetime:
		fade_out()
		return

	if not is_stuck:
		position += direction * speed * delta
		rotation += delta * 2.0

		# World boundaries (matching Main.gd constants)
		const WORLD_WIDTH = 2400.0
		const WORLD_HEIGHT = 1200.0

		if position.x < -50 or position.x > WORLD_WIDTH + 50 or \
		   position.y < -50 or position.y > WORLD_HEIGHT + 50:
			queue_free()
	else:
		var pulse = 1.0 + sin(time_alive * 3.0) * 0.1
		scale = Vector2(pulse, pulse)

		var remaining = lifetime - time_alive
		if remaining < 1.0:
			modulate.a = remaining

func _on_area_entered(area: Area2D):
	if area.is_in_group("bugs"):
		var bug = area.get_parent()
		if bug.has_method("slow_down"):
			bug.slow_down()
			create_catch_particles()

func _on_body_entered(_body):
	if not is_stuck:
		is_stuck = true
		stuck_position = global_position

func fade_out():
	var tween = create_tween()
	tween.tween_property(self, "scale", Vector2(0.1, 0.1), 0.3)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)

func create_catch_particles():
	for i in range(5):
		var particle = Sprite2D.new()
		particle.texture = sprite.texture
		particle.scale = Vector2(0.2, 0.2)
		particle.global_position = global_position
		get_parent().add_child(particle)

		var angle = randf() * TAU
		var vel = Vector2(cos(angle), sin(angle)) * randf_range(50, 100)

		var tween = particle.create_tween()
		tween.tween_property(particle, "position", particle.position + vel, 0.5)
		tween.parallel().tween_property(particle, "modulate:a", 0.0, 0.5)
		tween.parallel().tween_property(particle, "scale", Vector2.ZERO, 0.5)
		tween.tween_callback(particle.queue_free)
