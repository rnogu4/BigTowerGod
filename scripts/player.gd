extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

#-------------Constants---------------
const SPEED = 100.0
const ACCEL = 1.1
const JUMP_VELOCITY = -325.0
const WALL_JUMP_PUSH = 140.0
const WALL_JUMP_LOCK_TIME = 0.10
const WALL_SLIDE_SPEED = 40.0
#-------------------------------------

var has_double_jump := true
var wall_jump_lock := 0.0

func _physics_process(delta: float) -> void:
	wall_jump_lock = max(wall_jump_lock - delta, 0.0)
	
	# Gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Input Directions.
	var direction := Input.get_axis("key.left", "key.right")
	
	# Wall state.
	var on_wall := is_on_wall_only()
	var wall_normal := get_wall_normal()
	
	# Wall slide.
	if on_wall and velocity.y > 0 and direction != 0 and sign(direction) == -sign(wall_normal.x):
		velocity.y = min(velocity.y, WALL_SLIDE_SPEED)
		sprite.play("wall jump")
	
	# Handle jump.
	if Input.is_action_just_pressed("key.jump"):
		if is_on_floor():
			velocity.y = JUMP_VELOCITY
			sprite.play("jump")
		elif on_wall:
			velocity.y = JUMP_VELOCITY
			velocity.x = wall_normal.x * WALL_JUMP_PUSH
			wall_jump_lock = WALL_JUMP_LOCK_TIME
			sprite.play("jump")
		elif !is_on_floor() and has_double_jump:
			velocity.y = JUMP_VELOCITY
			sprite.play("doublejump")
	if !is_on_floor() and !on_wall and velocity.y > 0:
		sprite.play("fall")

	# Horizontal Movement.
	if wall_jump_lock <= 0.0:
		if direction:
			velocity.x = direction * SPEED
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)

	if velocity.x == 0 && velocity.y == 0:
		sprite.play("idle")
	elif velocity.x != 0:
		# Sprite Flip.
		sprite.flip_h = velocity.x < 0
		if velocity.y == 0:
			sprite.play("run")

	move_and_slide()
