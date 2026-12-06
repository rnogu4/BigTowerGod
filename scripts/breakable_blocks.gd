extends StaticBody2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sound: AudioStreamPlayer2D = $AudioStreamPlayer2D
var hits = 0

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	sprite.play("idle")

func _on_area_2d_body_entered(body: Node2D) -> void:
	sound.play()
	sprite.play("_tophit")
	await sprite.animation_finished
	sprite.play("idle")
	hits += 1
	if(hits == 3):
		queue_free()
