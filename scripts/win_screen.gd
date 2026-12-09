class_name WinScreen
extends CanvasLayer

# A translucent gray overlay with a "YOU WIN!" title, the player's death count and
# points, and Restart / Quit buttons. The whole UI is built in code, so there is no
# scene to set up. Call show_results() on a new instance.

@export var dim_color := Color(0.15, 0.15, 0.15, 0.7)   # gray with ~70% opacity; lower alpha = more see-through
@export var fade_time := 0.4

var _root: Control
var _time_label: Label
var _deaths_label: Label
var _points_label: Label
var _restart_button: Button

func _ready() -> void:
	add_to_group("win_screen")                   # lets the pause menu know not to open over this
	layer = 100                                  # draw above everything else
	process_mode = Node.PROCESS_MODE_ALWAYS      # keep working while the game is paused
	_build()

func show_results(deaths: int, points: int, time_seconds := 0.0) -> void:
	_time_label.text = "Time: %s" % _format_time(time_seconds)
	_deaths_label.text = "Deaths: %d" % deaths
	_points_label.text = "Points: %d" % points
	get_tree().paused = true                     # freeze thwomps, spikes, etc. behind the overlay
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, fade_time)
	_restart_button.grab_focus()                 # so keyboard / gamepad can press it right away

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# The gray layer. It also swallows mouse clicks so nothing behind it can be clicked.
	var dim := ColorRect.new()
	dim.color = dim_color
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	box.add_child(_make_label("YOU WIN!", 64))
	_time_label = _make_label("", 28)
	box.add_child(_time_label)
	_deaths_label = _make_label("", 28)
	box.add_child(_deaths_label)
	_points_label = _make_label("", 28)
	box.add_child(_points_label)

	_restart_button = _make_button("Restart")
	_restart_button.pressed.connect(_on_restart_pressed)
	box.add_child(_restart_button)

	var quit_button := _make_button("Quit")
	quit_button.pressed.connect(func(): get_tree().quit())
	box.add_child(quit_button)

# Formats seconds as m:ss.hh, e.g. 3:07.42
func _format_time(seconds: float) -> String:
	var minutes := int(seconds) / 60
	var secs := fmod(seconds, 60.0)
	return "%d:%05.2f" % [minutes, secs]

func _make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _make_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(220, 48)
	button.add_theme_font_size_override("font_size", 24)
	return button

func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")
