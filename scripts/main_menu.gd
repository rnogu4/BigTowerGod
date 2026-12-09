class_name MainMenu
extends CanvasLayer

# A translucent gray main menu shown over the start of the level: the game's title,
# Start, Settings (shows the controls) and Quit. The game stays paused behind it until
# Start is pressed. Built in code, so there is no scene to set up.

# Remembers that the player already pressed Start, even across scene reloads, so
# Restart from the pause or win screen doesn't bring the main menu back.
static var has_started := false

signal started

const GAME_TITLE := "Big Tower God"

const INTRO_TEXT := "Hey! Welcome to the tower. It's a BIG tower. And you're trying to become the god of it. Reach the end and you'll have succeeded in your goal. I'm the current god of this tower and this is your challenge: try to be as fast as possible, with as little deaths as possible. Oh, I also left some fruit for you to collect along the way in case you get hungry. Bananas are easy pickings, but apples are a little harder to get to. I'll let you know how you did at the end of it all. Good luck!"

# Label shown on the controls screen, and the input action it reads its key from.
const CONTROLS := [
	["Move Left", "key.left"],
	["Move Right", "key.right"],
	["Aim Up", "key.up"],
	["Aim Down", "key.down"],
	["Jump", "key.jump"],
	["Dash", "key.shift"],
	["Pause", "ui_cancel"],
]

@export var dim_color := Color(0.15, 0.15, 0.15, 0.7)   # lower alpha = more see-through

@export var intro_font_size := 24    # size of the intro text; lower it if your window is small
@export var intro_width := 760.0      # max width of the intro text before it wraps

var _intro_box: VBoxContainer
var _intro_label: Label
var _continue_button: Button
var _main_box: VBoxContainer
var _controls_box: VBoxContainer
var _controls_grid: GridContainer
var _start_button: Button
var _back_button: Button

func _ready() -> void:
	layer = 110                                  # above the pause (90) and win (100) screens
	process_mode = Node.PROCESS_MODE_ALWAYS      # buttons keep working while the game is paused
	visible = false
	_build()

func is_open() -> bool:
	return visible

func open() -> void:
	visible = true
	get_tree().paused = true
	_show_main()

# Start leads to the intro screen. The game itself only begins on Continue.
func _show_intro() -> void:
	_main_box.hide()
	_intro_label.custom_minimum_size.x = minf(intro_width, get_viewport().get_visible_rect().size.x - 120.0)
	_intro_box.show()
	_continue_button.grab_focus()

func _begin_game() -> void:
	has_started = true
	visible = false
	get_tree().paused = false
	started.emit()

func _show_main() -> void:
	_intro_box.hide()
	_controls_box.hide()
	_main_box.show()
	_start_button.grab_focus()

func _show_controls() -> void:
	_populate_controls()   # rebuilt each time so it always shows the current bindings
	_main_box.hide()
	_controls_box.show()
	_back_button.grab_focus()

func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	# The gray layer. It also swallows mouse clicks so nothing behind it can be clicked.
	var dim := ColorRect.new()
	dim.color = dim_color
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	# Main screen.
	_main_box = VBoxContainer.new()
	_main_box.add_theme_constant_override("separation", 14)
	center.add_child(_main_box)

	_main_box.add_child(_make_label(GAME_TITLE, 80))
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 24)
	_main_box.add_child(spacer)

	_start_button = _make_button("Start")
	_start_button.pressed.connect(_show_intro)
	_main_box.add_child(_start_button)

	var settings_button := _make_button("Controls")
	settings_button.pressed.connect(_show_controls)
	_main_box.add_child(settings_button)

	var quit_button := _make_button("Quit")
	quit_button.pressed.connect(func(): get_tree().quit())
	_main_box.add_child(quit_button)

	# Controls screen (hidden until Settings is pressed).
	_controls_box = VBoxContainer.new()
	_controls_box.add_theme_constant_override("separation", 14)
	_controls_box.hide()
	center.add_child(_controls_box)

	_controls_box.add_child(_make_label("CONTROLS", 56))

	_controls_grid = GridContainer.new()
	_controls_grid.columns = 2
	_controls_grid.add_theme_constant_override("h_separation", 48)
	_controls_grid.add_theme_constant_override("v_separation", 8)
	_controls_box.add_child(_controls_grid)

	_controls_box.add_child(_make_label("Dash in any of 8 directions by holding a direction.\nDash with no direction to phase through hazards.", 18))

	_back_button = _make_button("Back")
	_back_button.pressed.connect(_show_main)
	_controls_box.add_child(_back_button)

	# Intro screen (hidden until Start is pressed).
	_intro_box = VBoxContainer.new()
	_intro_box.add_theme_constant_override("separation", 28)
	_intro_box.hide()
	center.add_child(_intro_box)

	_intro_label = Label.new()
	_intro_label.text = INTRO_TEXT
	_intro_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_label.add_theme_font_size_override("font_size", intro_font_size)
	_intro_box.add_child(_intro_label)

	_continue_button = _make_button("Continue")
	_continue_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_continue_button.pressed.connect(_begin_game)
	_intro_box.add_child(_continue_button)

func _populate_controls() -> void:
	for child in _controls_grid.get_children():
		child.queue_free()
	for entry in CONTROLS:
		var action_label := Label.new()
		action_label.text = entry[0]
		action_label.add_theme_font_size_override("font_size", 24)
		_controls_grid.add_child(action_label)

		var key_label := Label.new()
		key_label.text = _action_keys(entry[1])
		key_label.add_theme_font_size_override("font_size", 24)
		_controls_grid.add_child(key_label)

# Reads the real keys bound to an action from the Input Map, so this never goes stale.
func _action_keys(action: StringName) -> String:
	if not InputMap.has_action(action):
		return "?"
	var names: Array[String] = []
	for event in InputMap.action_get_events(action):
		var key_event := event as InputEventKey
		var text := ""
		if key_event:
			var code: Key = key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
			text = OS.get_keycode_string(code)
		else:
			text = event.as_text()
		if not names.has(text):
			names.append(text)
	return " / ".join(names) if not names.is_empty() else "Unbound"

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
