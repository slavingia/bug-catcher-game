extends CanvasLayer

@onready var menu_panel = $MenuPanel
@onready var hud_panel = $HUDPanel
@onready var info_panel = $InfoPanel

@onready var host_button = $MenuPanel/VBoxContainer/HostButton
@onready var join_button = $MenuPanel/VBoxContainer/JoinButton
@onready var address_input = $MenuPanel/VBoxContainer/AddressInput
@onready var start_button = $MenuPanel/VBoxContainer/StartButton
@onready var single_player_button = $MenuPanel/VBoxContainer/SinglePlayerButton

@onready var bugs_label = $HUDPanel/VBoxContainer/BugsLabel
@onready var ability_label = $HUDPanel/VBoxContainer/AbilityLabel
@onready var title_label = $HUDPanel/VBoxContainer/TitleLabel

var multiplayer_manager

func _ready():
	multiplayer_manager = get_parent().get_node("MultiplayerManager")

	host_button.pressed.connect(_on_host_pressed)
	join_button.pressed.connect(_on_join_pressed)
	start_button.pressed.connect(_on_start_pressed)
	single_player_button.pressed.connect(_on_single_player_pressed)

	start_button.visible = false
	hud_panel.visible = false
	info_panel.visible = false

func _on_host_pressed():
	multiplayer_manager.create_server()
	menu_panel.get_node("VBoxContainer/HostButton").disabled = true
	menu_panel.get_node("VBoxContainer/JoinButton").disabled = true
	start_button.visible = true

func _on_join_pressed():
	var address = address_input.text
	if address == "":
		address = "127.0.0.1"

	multiplayer_manager.join_server(address)
	menu_panel.visible = false
	hud_panel.visible = true

func _on_start_pressed():
	get_parent().start_game()
	menu_panel.visible = false
	hud_panel.visible = true

func _on_single_player_pressed():
	if OS.has_feature("web"):
		add_local_player()
	else:
		multiplayer_manager.create_server()
	get_parent().start_game()
	menu_panel.visible = false
	hud_panel.visible = true

func add_local_player():
	var player_scene = preload("res://scenes/Player.tscn")
	var player = player_scene.instantiate()
	player.name = "1"
	player.player_id = 1
	# Spawn in center of grass area (grass starts at y=500)
	player.position = Vector2(1200, 850)
	var main = get_parent()
	main.game_world.add_child(player)
	main.player = player

func _process(_delta):
	if not hud_panel.visible:
		return

	# Show/hide info panel with Tab
	if Input.is_action_pressed("show_info"):
		info_panel.visible = true
	else:
		info_panel.visible = false

	var local_player = get_local_player()
	if local_player:
		bugs_label.text = "Bugs Caught: " + str(local_player.bugs_caught)

		if local_player.current_ability != "":
			var ability_icon = ""
			match local_player.current_ability:
				"spear": ability_icon = "Spear"
				"web": ability_icon = "Web"
				"speed_boost": ability_icon = "Speed"
			ability_label.text = ability_icon + " (" + str(local_player.ability_ammo) + ")"
		else:
			ability_label.text = "Ability: None"

func get_local_player():
	var player_id = multiplayer.get_unique_id()
	var players = get_tree().get_nodes_in_group("players")
	for player in players:
		if player.name == str(player_id):
			return player
	return null
