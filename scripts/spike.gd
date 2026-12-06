extends Area2D

@onready var sfx: AudioStreamPlayer2D = $AudioStreamPlayer2D
@onready var spikes: Area2D = $"."

func _on_body_entered(body: Node2D) -> void:
	_damage_overlapping_bodies(body)

func _damage_overlapping_bodies(body) -> void:
	for bodies in spikes.get_overlapping_bodies():
			if "invincible" in bodies and bodies.invincible:
				continue
			if body.has_method("take_damage"):
				body.take_damage(global_position)
