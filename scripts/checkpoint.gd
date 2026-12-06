extends Area2D

@export var respawn_offset := Vector2.ZERO  # nudge where the player respawns relative to this node
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sound: AudioStreamPlayer2D = $AudioStreamPlayer2D

var is_active := false

func _ready() -> void:
	sprite.play("noflag")

func _on_body_entered(body: Node2D) -> void:
	if is_active or not body.has_method("set_checkpoint"):
		return
	# Checkpoints are order-independent: touching any inactive one makes it the current one.
	if body.set_checkpoint(self):
		_activate()

func _activate() -> void:
	is_active = true
	sound.play()
	sprite.play("flagout")
	await sprite.animation_finished
	# Only move on to the idle loop if we weren't replaced while the flag was rising.
	if is_active:
		sprite.play("flagidle")

# Called by the player when a different checkpoint replaces this one.
func deactivate() -> void:
	is_active = false
	sprite.play("noflag")

func get_respawn_position() -> Vector2:
	return global_position + respawn_offset
