extends Area2D

# Fires when something bounces. Hook screen shake / particles here.
signal bounced(body: Node2D)

@export var bounce_velocity := 520.0          # upward speed with no left/right input (straight up)
@export var forward_bounce_velocity := 400.0  # upward speed when launching sideways (flatter arc)
@export var forward_speed := 280.0            # horizontal launch speed when left/right is held
@export var forward_time := 0.35              # how long that speed is kept before normal steering resumes
@export var held_jump_bonus := 130.0          # extra upward speed if the jump key is held as you land
@export var boost_action := "key.jump"        # the input action that counts as "holding jump"
@export var left_action := "key.left"
@export var right_action := "key.right"
@export var refresh_dash := true              # landing on the pad gives the dash back

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sound: AudioStreamPlayer2D = $AudioStreamPlayer2D

func _ready() -> void:
	_play("idle")
	sprite.animation_finished.connect(_on_animation_finished)

func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		var character := body as CharacterBody2D
		if character and _can_bounce(character):
			_bounce(character)

func _can_bounce(character: CharacterBody2D) -> bool:
	if "can_move" in character and not character.can_move:
		return false  # dying
	# Only bounce when falling or standing. Rising bodies are already leaving the pad.
	return character.velocity.y >= 0.0

func _bounce(character: CharacterBody2D) -> void:
	# A dash overwrites velocity every frame, so cut it short and let the bounce take over.
	if "dash_timer" in character and character.dash_timer > 0.0 and character.has_method("_end_dash"):
		character._end_dash()

	var steer := Input.get_axis(left_action, right_action)
	var power := bounce_velocity
	if steer != 0.0:
		# Left/right held: flatter arc, pushed the way the player is steering.
		power = forward_bounce_velocity
		character.velocity.x = signf(steer) * forward_speed
		# The player's run code resets horizontal speed every frame; this lets the launch
		# last (same trick as the dash jump). Steering the other way cancels it early.
		if "wave_momentum" in character:
			character.wave_momentum = forward_time

	if Input.is_action_pressed(boost_action):
		power += held_jump_bonus
	character.velocity.y = -power

	if refresh_dash and "can_dash" in character:
		character.can_dash = true
	sound.play()
	_play("bounce")
	bounced.emit(character)

func _on_animation_finished() -> void:
	if sprite.animation == "bounce":
		_play("idle")

# Optional animations: "idle" and "bounce" (turn looping off on "bounce").
# Missing ones are skipped, so you can add art later.
func _play(anim: String) -> void:
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)
