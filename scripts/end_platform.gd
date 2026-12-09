extends Area2D
@onready var sprite_2d: AnimatedSprite2D = $Sprite2D
@onready var sound: AudioStreamPlayer2D = $AudioStreamPlayer2D


func _on_body_entered(body: Node2D) -> void:
	sprite_2d.play("win")
	sound.play()
	await sound.finished
	body.win()
	
