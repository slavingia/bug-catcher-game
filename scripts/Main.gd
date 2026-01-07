extends Node2D

@onready var multiplayer_manager = $MultiplayerManager
@onready var spawn_timer: Timer = $SpawnTimer
@onready var ui: CanvasLayer = $UI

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
var flowers_spawned = 0
var max_flowers = 10

var game_started: bool = false

func _ready():
	spawn_timer.timeout.connect(_on_spawn_timer_timeout)
	spawn_timer.stop()
	spawn_flowers()

func start_game():
	game_started = true
	spawn_timer.start()

func _on_spawn_timer_timeout():
	spawn_random_bug()

func spawn_random_bug():
	var bug_types = bug_scenes.keys()
	var random_type = bug_types[randi() % bug_types.size()]
	var bug_scene = bug_scenes[random_type]

	var bug = bug_scene.instantiate()

	var screen_size = get_viewport_rect().size
	var spawn_pos = Vector2(
		randf_range(50, screen_size.x - 50),
		randf_range(50, screen_size.y - 50)
	)
	bug.position = spawn_pos

	add_child(bug)

func spawn_flowers():
	var screen_size = get_viewport_rect().size
	for i in range(max_flowers):
		var flower = flower_scene.instantiate()
		var spawn_pos = Vector2(
			randf_range(100, screen_size.x - 100),
			randf_range(100, screen_size.y - 100)
		)
		flower.position = spawn_pos
		add_child(flower)
		flowers_spawned += 1
