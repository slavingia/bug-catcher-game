extends "res://scripts/Bug.gd"

var flutter_timer: float = 0.0
var flutter_speed: float = 12.0
var flutter_amount: float = 0.08

func _physics_process(delta: float):
	super._physics_process(delta)

	if is_caught:
		return

	flutter_timer += delta

	var flutter = sin(flutter_timer * flutter_speed) * flutter_amount
	sprite.scale = Vector2(1.0 + flutter, 1.0 - flutter * 0.5)

	sprite.position.y = sin(flutter_timer * 4.0) * 3.0
