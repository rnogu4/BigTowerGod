extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

#-------------Constants---------------
const SPEED = 100.0
const ACCEL = 1.1
const JUMP_VELOCITY = -335.0
const WALL_JUMP_PUSH = 220.0
const WALL_JUMP_LOCK_TIME = 0.07
const WALL_SLIDE_SPEED = 40.0

# Dash (Hollow Knight style: short, straight, invincible, with a cooldown)
const DASH_SPEED = 350.0          # speed during the dash
const DASH_TIME = 0.15            # how long the dash lasts (short)
const DASH_COOLDOWN = 0.6         # time after a dash ends before you can dash again
const WAVE_GRACE_TIME = 0.10      # window after the dash ends where a jump still keeps dash speed
const WAVE_JUMP_SPEED = 320.0     # horizontal speed granted by a dash jump
const WAVE_JUMP_VELOCITY = -170.0 # dash jumps are low and fast
const WAVE_MOMENTUM_TIME = 0.35   # how long that speed is preserved
#-------------------------------------

var wall_jump_lock := 0.0

var facing := 1
var can_dash := true
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_dir := Vector2.ZERO
var wave_grace := 0.0
var wave_momentum := 0.0
var flash_tween: Tween

# True while dashing. Check this in your damage code: if invincible: return
var invincible := false

func _physics_process(delta: float) -> void:
	wall_jump_lock = max(wall_jump_lock - delta, 0.0)
	wave_grace = max(wave_grace - delta, 0.0)
	wave_momentum = max(wave_momentum - delta, 0.0)
	dash_cooldown = max(dash_cooldown - delta, 0.0)

	# Input Directions.
	var direction := Input.get_axis("key.left", "key.right")
	if direction != 0:
		facing = int(sign(direction))

	# Refresh dash on the ground or on a wall.
	if is_on_floor() or is_on_wall_only():
		can_dash = true

	# Start dash: always straight horizontal, needs a refresh and no cooldown.
	if Input.is_action_just_pressed("key.shift") and can_dash and dash_cooldown <= 0.0 and dash_timer <= 0.0:
		can_dash = false
		dash_timer = DASH_TIME
		dash_dir = Vector2(facing, 0)
		invincible = true
		wave_momentum = 0.0
		_flash_white()

	# Dash in progress.
	if dash_timer > 0.0:
		dash_timer -= delta
		sprite.flip_h = dash_dir.x < 0

		# Jump during a grounded dash: end it early so the jump handler below
		# turns it into a fast, low dash jump.
		if is_on_floor() and Input.is_action_just_pressed("key.jump"):
			_end_dash()
			wave_grace = WAVE_GRACE_TIME
		else:
			velocity = dash_dir * DASH_SPEED  # no gravity while dashing
			move_and_slide()
			if dash_timer <= 0.0:
				# Dash ended naturally: drop back to run speed and keep a short jump window.
				_end_dash()
				wave_grace = WAVE_GRACE_TIME
				velocity = Vector2(facing * SPEED, 0)
			return

	# Gravity.
	if not is_on_floor():
		velocity += get_gravity() * (delta) * .95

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
			if wave_grace > 0.0:
				# Dash jump: low jump that keeps the dash's horizontal speed.
				velocity.y = WAVE_JUMP_VELOCITY
				velocity.x = facing * WAVE_JUMP_SPEED
				wave_momentum = WAVE_MOMENTUM_TIME
				wave_grace = 0.0
			else:
				velocity.y = JUMP_VELOCITY
			sprite.play("jump")
		elif on_wall:
			velocity.y = JUMP_VELOCITY
			velocity.x = wall_normal.x * WALL_JUMP_PUSH
			wall_jump_lock = WALL_JUMP_LOCK_TIME
			wave_momentum = 0.0
			sprite.play("jump")
	if !is_on_floor() and !on_wall and velocity.y > 0:
		sprite.play("fall")

	# Horizontal Movement.
	if wall_jump_lock <= 0.0:
		# While wave momentum is active, don't clamp speed down unless the player steers the other way.
		var keeping_momentum = wave_momentum > 0.0 and (direction == 0 or sign(direction) == sign(velocity.x))
		if not keeping_momentum:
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

# Stops the dash, removes i-frames and starts the cooldown.
func _end_dash() -> void:
	dash_timer = 0.0
	invincible = false
	dash_cooldown = DASH_COOLDOWN

# Turns the sprite bright white, then fades it back to normal over the dash.
func _flash_white() -> void:
	if flash_tween:
		flash_tween.kill()
	sprite.modulate = Color(5, 5, 5, 1)  # values above 1 push the sprite to pure white
	flash_tween = create_tween()
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, DASH_TIME)
