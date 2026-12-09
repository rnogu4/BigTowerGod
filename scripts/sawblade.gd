extends Area2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sawblade: Area2D = $"."

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	sprite.play("on")


func _on_body_entered(body: Node2D) -> void:
	_damage_overlapping_bodies(body)

func _damage_overlapping_bodies(body) -> void:
	for bodies in sawblade.get_overlapping_bodies():
		if body.has_method("take_damage"):
			body.take_damage(global_position)
