extends Node

const SPIKE_THWOMP_SCENE: PackedScene = preload("res://scenes/spike_thwomp.tscn")
const SPIKE_SCENE: PackedScene = preload("res://scenes/spike.tscn")
const CHECKPOINT_SCENE: PackedScene = preload("res://scenes/checkpoint.tscn")
@onready var game_music: AudioStreamPlayer2D = $"../Player/GameMusic"

var pause_menu: PauseMenu
var main_menu: MainMenu

# Hardcoded thwomp spawns. Only "pos" is required; the other keys are optional
# and fall back to the defaults in spike_thwomp.gd.
#   pos    - global position of the thwomp's center (its origin)
#   dir    - the direction it starts moving in. This also picks the axis:
#              Vector2.RIGHT / Vector2.LEFT -> patrols horizontally
#              Vector2.DOWN  / Vector2.UP   -> patrols vertically
#            (defaults to Vector2.RIGHT)
#   speed  - movement speed (omit for the default)
#   pause  - seconds it rests after hitting a wall (omit for the default)
const THWOMP_SPAWNS := [
	{"pos": Vector2(424, -72), "dir": Vector2.RIGHT},
	{"pos": Vector2(616, 8), "dir": Vector2.LEFT, "speed": 200, "pause": 1},
	{"pos": Vector2(424, 88), "dir": Vector2.RIGHT, "speed": 220, "pause": 0.5},
	{"pos": Vector2(616, 168), "dir": Vector2.LEFT, "speed": 240, "pause": 0.7},
	{"pos": Vector2(424, 248), "dir": Vector2.RIGHT, "speed": 160, "pause": 0.55},
	{"pos": Vector2(616, 328), "dir": Vector2.LEFT, "speed": 170, "pause": 0.8},
	# Vertical examples (x is the lane it travels along, y is where it starts in that lane):
	{"pos": Vector2(232, -696), "dir": Vector2.UP, "speed": 180, "pause": 0.7},
	{"pos": Vector2(312, -937), "dir": Vector2.DOWN, "speed": 200, "pause": 0.6},
	{"pos": Vector2(392, -696), "dir": Vector2.UP, "speed": 160, "pause": 0.65},
	{"pos": Vector2(472, -937), "dir": Vector2.DOWN, "speed": 170, "pause": 0.4},
	{"pos": Vector2(552, -696), "dir": Vector2.UP, "speed": 190, "pause": 1},
	{"pos": Vector2(743, -153), "dir": Vector2.DOWN, "speed": 170, "pause": 0.4},
]

var spawned_thwomps: Array[Node] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # so ESC still works while the game is paused
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	main_menu = MainMenu.new()
	add_child(main_menu)
	# comment out for main screen
	if not MainMenu.has_started:
		main_menu.open()
	call_deferred("spawn_all_thwomps")

func spawn_all_thwomps() -> void:
	for data in THWOMP_SPAWNS:
		spawn_thwomp(
			data["pos"],
			data.get("dir", Vector2.RIGHT),
			data.get("speed", -1.0),
			data.get("pause", -1.0)
		)

func spawn_thwomp(pos: Vector2, dir := Vector2.RIGHT, speed := -1.0, pause := -1.0) -> Node:
	var spike_thwomp := SPIKE_THWOMP_SCENE.instantiate()

	# Set exports before add_child so they are in place when the thwomp's _ready runs.
	# The direction decides the axis: any horizontal component means horizontal,
	# otherwise it's a vertical thwomp.
	if dir.x != 0.0:
		spike_thwomp.axis = 0  # Axis.HORIZONTAL
		spike_thwomp.start_moving_right = dir.x > 0.0
	else:
		spike_thwomp.axis = 1  # Axis.VERTICAL
		spike_thwomp.start_moving_down = dir.y >= 0.0  # Godot's +y is down
	if speed >= 0.0:
		spike_thwomp.speed = speed
	if pause >= 0.0:
		spike_thwomp.pause_time = pause

	get_tree().current_scene.add_child(spike_thwomp)
	spike_thwomp.global_position = pos
	spawned_thwomps.append(spike_thwomp)
	return spike_thwomp

func clear_thwomps() -> void:
	for thwomp in spawned_thwomps:
		if is_instance_valid(thwomp):
			thwomp.queue_free()
	spawned_thwomps.clear()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var blocked := main_menu.is_open() or not get_tree().get_nodes_in_group("win_screen").is_empty()
		if not blocked:
			pause_menu.toggle()
		get_viewport().set_input_as_handled()
