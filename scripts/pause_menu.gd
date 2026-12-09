class_name PauseMenu
extends CanvasLayer

# A translucent gray pause overlay: a big PAUSE, a small "press ESC to unpause" hint,
# and Restart / Quit buttons. Built in code, so there is no scene to set up.
# Call toggle() from your ESC handler.

@export var dim_color := Color(0.15, 0.15, 0.15, 0.7)   # lower alpha = more see-through

func _ready() -> void:
	layer = 90                                   # above the game, below the win screen (100)
	process_mode = Node.PROCESS_MODE_ALWAYS      # buttons keep working while the game is paused
	visible = false
	_build()

func is_open() -> bool:
	return visible

func toggle() -> void:
	if visible:
		close()
	else:
		open()

func open() -> void:
	visible = true
	get_tree().paused = true

func close() -> void:
	visible = false
	get_tree().paused = false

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

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	box.add_child(_make_label("PAUSE", 96))
	box.add_child(_make_label("Press ESC to unpause", 24))

	# A little breathing room before the buttons.
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 16)
	box.add_child(spacer)

	var restart_button := _make_button("Restart")
	restart_button.pressed.connect(_on_restart_pressed)
	box.add_child(restart_button)

	var quit_button := _make_button("Quit")
	quit_button.pressed.connect(func(): get_tree().quit())
	box.add_child(quit_button)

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
	close()   # hides the menu and unpauses before the scene reloads
	get_tree().reload_current_scene()
