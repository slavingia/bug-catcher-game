extends Node2D

@onready var multiplayer_manager = $MultiplayerManager
@onready var spawn_timer: Timer = $SpawnTimer
@onready var ui: CanvasLayer = $UI
@onready var game_world: Node2D = $GameWorld
@onready var camera: Camera2D = $Camera2D

# World boundaries (larger than screen for exploration)
const WORLD_WIDTH: float = 2400.0
const WORLD_HEIGHT: float = 1200.0
const FENCE_MARGIN: float = 120.0  # Where fences are placed from edge
const GRASS_TOP: float = 500.0  # Grass/ground starts here, nothing goes above

var bug_scenes = {
	"fly": preload("res://scenes/bugs/Fly.tscn"),
	"ant": preload("res://scenes/bugs/Ant.tscn"),
	"bee": preload("res://scenes/bugs/Bee.tscn"),
	"spider": preload("res://scenes/bugs/Spider.tscn"),
	"butterfly": preload("res://scenes/bugs/Butterfly.tscn"),
	"mosquito": preload("res://scenes/bugs/Mosquito.tscn"),
	"dragonfly": preload("res://scenes/bugs/Dragonfly.tscn"),
	"beetle": preload("res://scenes/bugs/Beetle.tscn"),
	"ladybug": preload("res://scenes/bugs/Ladybug.tscn"),
}

var flower_scene = preload("res://scenes/Flower.tscn")
var fence_scene = preload("res://scenes/Fence.tscn")
var flowers_spawned = 0
var max_flowers = 20

var game_started: bool = false
var player: CharacterBody2D = null

func _ready():
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	spawn_timer.stop()

	# Make camera active and set limits
	camera.make_current()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(WORLD_WIDTH)
	camera.limit_bottom = int(WORLD_HEIGHT)
	camera.position = Vector2(WORLD_WIDTH / 2, (GRASS_TOP + WORLD_HEIGHT) / 2)

	spawn_fences()
	spawn_flowers()

func start_game():
	game_started = true
	spawn_timer.start()

func _on_spawn_timer_timeout():
	spawn_random_bug()

func _process(_delta: float):
	# Camera follows player
	if player and is_instance_valid(player):
		camera.position = camera.position.lerp(player.global_position, 0.1)

func spawn_fences():
	var fence_spacing = 96.0

	# Left fence
	for y in range(-100, int(WORLD_HEIGHT) + 100, int(fence_spacing)):
		var fence = fence_scene.instantiate()
		fence.position = Vector2(FENCE_MARGIN, y)
		fence.rotation = PI / 2
		game_world.add_child(fence)

	# Right fence
	for y in range(-100, int(WORLD_HEIGHT) + 100, int(fence_spacing)):
		var fence = fence_scene.instantiate()
		fence.position = Vector2(WORLD_WIDTH - FENCE_MARGIN, y)
		fence.rotation = PI / 2
		game_world.add_child(fence)

func spawn_random_bug():
	var bug_types = bug_scenes.keys()
	var random_type = bug_types[randi() % bug_types.size()]
	var bug_scene = bug_scenes[random_type]

	var spawn_pos = Vector2(
		randf_range(FENCE_MARGIN + 100, WORLD_WIDTH - FENCE_MARGIN - 100),
		randf_range(GRASS_TOP + 50, WORLD_HEIGHT - 50)
	)

	# Ants spawn in swarms!
	if random_type == "ant":
		var swarm_size = randi_range(3, 6)
		for i in range(swarm_size):
			var ant = bug_scene.instantiate()
			var offset = Vector2(randf_range(-60, 60), randf_range(-40, 40))
			ant.position = spawn_pos + offset
			game_world.add_child(ant)
	else:
		var bug = bug_scene.instantiate()
		bug.position = spawn_pos
		game_world.add_child(bug)

func spawn_flowers():
	for i in range(max_flowers):
		var flower = flower_scene.instantiate()
		var spawn_pos = Vector2(
			randf_range(FENCE_MARGIN + 150, WORLD_WIDTH - FENCE_MARGIN - 150),
			randf_range(GRASS_TOP + 50, WORLD_HEIGHT - 50)
		)
		flower.position = spawn_pos
		game_world.add_child(flower)
		flowers_spawned += 1

func get_world_bounds() -> Rect2:
	return Rect2(FENCE_MARGIN, 0, WORLD_WIDTH - FENCE_MARGIN * 2, WORLD_HEIGHT)
