extends CharacterBody2D

# side: -1 = hit the left wall (horizontal) or the ceiling (vertical)
#        1 = hit the right wall (horizontal) or the floor (vertical)
# Hook camera shake / sound here.
signal hit_wall(side: int)

enum Axis { HORIZONTAL, VERTICAL }

@export var axis: Axis = Axis.HORIZONTAL   # which way this one patrols
@export var speed := 180.0
@export var acceleration := 1400.0     # how fast it gets up to speed after a pause
@export var pause_time := 0.5          # how long it rests after hitting a wall (player's reaction window)
@export var start_moving_right := true # used when axis is HORIZONTAL
@export var start_moving_down := true  # used when axis is VERTICAL

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Area2D = $Hurtbox
@onready var crash_sound: AudioStreamPlayer2D = $AudioStreamPlayer2D

var direction := 1   # +1 = right/down, -1 = left/up
var waiting := false

func _ready() -> void:
	blink()

	motion_mode = MOTION_MODE_FLOATING  # no floor/ceiling logic, every collision is a plain hit
	if axis == Axis.HORIZONTAL:
		direction = 1 if start_moving_right else -1
	else:
		direction = 1 if start_moving_down else -1

func _physics_process(delta: float) -> void:
	_damage_overlapping_bodies()

	if waiting:
		return

	if axis == Axis.HORIZONTAL:
		velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta)
		velocity.y = 0.0
	else:
		velocity.y = move_toward(velocity.y, direction * speed, acceleration * delta)
		velocity.x = 0.0
	move_and_slide()

	for i in get_slide_collision_count():
		var normal := get_slide_collision(i).get_normal()
		# Normal points away from the surface we hit.
		if axis == Axis.HORIZONTAL and absf(normal.x) > 0.5:
			# Left-pointing normal means we hit the right wall.
			_on_hit_wall(1 if normal.x < 0.0 else -1)
			break
		elif axis == Axis.VERTICAL and absf(normal.y) > 0.5:
			# Up-pointing normal means we hit the floor.
			_on_hit_wall(1 if normal.y < 0.0 else -1)
			break

func _damage_overlapping_bodies() -> void:
	for body in hurtbox.get_overlapping_bodies():
			if "invincible" in body and body.invincible:
				continue
			if body.has_method("take_damage"):
				body.take_damage(global_position)

func _on_hit_wall(side: int) -> void:
	waiting = true
	velocity = Vector2.ZERO
	hit_wall.emit(side)
	_play_hit_animation(side)
	crash_sound.play()
	await get_tree().create_timer(pause_time).timeout

	direction = -side  # head back the way we came
	blink()
	waiting = false

# Horizontal uses _righthit / _lefthit. Vertical uses _downhit / _uphit.
# If a vertical animation doesn't exist yet, it just stays on its current frame.
func _play_hit_animation(side: int) -> void:
	var anim := ""
	if axis == Axis.HORIZONTAL:
		anim = "_righthit" if side == 1 else "_lefthit"
	else:
		anim = "_bottomhit" if side == 1 else "_tophit"
	if sprite.sprite_frames and sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)

func blink():
	sprite.play("idle")
	await get_tree().create_timer(3).timeout
	sprite.play("blink")
	await get_tree().create_timer(1).timeout
