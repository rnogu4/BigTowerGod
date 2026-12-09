extends Area2D
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sound: AudioStreamPlayer2D = $AudioStreamPlayer2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	sprite.play("float")


func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("increment_score"):
		return
	sprite.hide()
	body.increment_score(3)
	sound.play()
	await sound.finished
	queue_free()
