extends CharacterBody2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var death_sound: AudioStreamPlayer2D = $DeathSound
@onready var dash_sound: AudioStreamPlayer2D = $DashSound

#-------------Constants---------------
const SPEED = 100.0
const ACCEL = 1.1
const JUMP_VELOCITY = -335.0
const WALL_JUMP_PUSH = 220.0
const WALL_JUMP_LOCK_TIME = 0.07
const WALL_SLIDE_SPEED = 40.0

# Dash (Hollow Knight style: short, straight, invincible, with a cooldown)
# 8 directions. With no direction held, it's a "phase": i-frames without movement.
const DASH_SPEED = 350.0          # speed during the dash
const DASH_TIME = 0.25            # how long the dash lasts (short)
const DASH_COOLDOWN = 0.6         # time after a dash ends before you can dash again
const DOWN_DASH_BOOST = 250.0     # extra downward speed added on top of your current fall when dashing down
const WAVE_GRACE_TIME = 0.10      # window after the dash ends where a jump still keeps dash speed
const WAVE_JUMP_SPEED = 320.0     # horizontal speed granted by a dash jump
const WAVE_JUMP_VELOCITY = -170.0 # dash jumps are low and fast
const WAVE_MOMENTUM_TIME = 0.35   # how long that speed is preserved
#-------------------------------------

var wall_jump_lock := 0.0

const RESPAWN_GRACE_TIME = 0.25
var respawn_grace := 0.0

var score = 0
var death_count = 0
var run_time := 0.0
var won := false

var facing := 1
var can_dash := true
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_dir := Vector2.ZERO      # zero while phasing
var dash_entry_vy := 0.0          # fall speed when the dash started, so dashing never slows a fall
var wave_grace := 0.0
var wave_momentum := 0.0
var flash_tween: Tween

# True while dashing. Check this in your damage code: if invincible: return
var invincible := false
var can_move = true
var has_taken_dmg = false

# Where the player goes back to after being hit (set to the starting position on load).
var spawn_position := Vector2.ZERO

var current_checkpoint: Node = null   # null means no checkpoint reached yet (the level start is the fallback)

func _ready() -> void:
	spawn_position = global_position

# Called by a checkpoint when the player touches it. Returns true if it was accepted.
# Any checkpoint can be taken at any time, in any order. Touching a different one
# than the current one makes it the new respawn point.
func set_checkpoint(checkpoint: Node) -> bool:
	if checkpoint == current_checkpoint:
		return false
	if is_instance_valid(current_checkpoint):
		current_checkpoint.deactivate()
	current_checkpoint = checkpoint
	spawn_position = checkpoint.get_respawn_position()
	return true

func _physics_process(delta: float) -> void:
	if not won:
		run_time += delta
	if (can_move):
		respawn_grace = max(respawn_grace - delta, 0.0)
		wall_jump_lock = max(wall_jump_lock - delta, 0.0)
		wave_grace = max(wave_grace - delta, 0.0)
		wave_momentum = max(wave_momentum - delta, 0.0)
		dash_cooldown = max(dash_cooldown - delta, 0.0)

		# Input Directions.
		var direction := Input.get_axis("key.left", "key.right")
		var vertical := Input.get_axis("key.up", "key.down")
		if direction != 0:
			facing = int(sign(direction))

		# Refresh dash on the ground or on a wall.
		if is_on_floor() or is_on_wall_only():
			can_dash = true

		# Start dash: follows the held direction, needs a refresh and no cooldown.
		if Input.is_action_just_pressed("key.shift") and can_dash and dash_cooldown <= 0.0 and dash_timer <= 0.0:
			can_dash = false
			dash_timer = DASH_TIME
			# Snap to 8 directions; normalized so diagonals aren't faster.
			dash_dir = Vector2(sign(direction), sign(vertical)).normalized()
			dash_entry_vy = max(velocity.y, 0.0)
			invincible = true
			dash_sound.play()
			wave_momentum = 0.0
			wave_grace = 0.0
			_flash_white()

		# Dash in progress.
		if dash_timer > 0.0:
			dash_timer -= delta
			if dash_dir.x != 0:
				sprite.flip_h = dash_dir.x < 0

			# Jump during a grounded dash (not an upward one): end it early so the
			# jump handler below takes over.
			if is_on_floor() and dash_dir.y >= 0 and Input.is_action_just_pressed("key.jump"):
				_end_dash()
				_start_wave_grace()
			else:
				if dash_dir == Vector2.ZERO:
					# Phase: no horizontal movement, but gravity and fall speed carry on.
					velocity.x = 0.0
					if not is_on_floor():
						velocity += get_gravity() * delta * .95
				elif dash_dir.y > 0.0:
					# Downward dash: never slower than the fall you were already in.
					velocity = dash_dir * DASH_SPEED
					# Fixed dash speed, or the fall you were already in plus a boost, whichever is faster.
					velocity.y = max(velocity.y, dash_entry_vy + DOWN_DASH_BOOST * dash_dir.y)
				else:
					velocity = dash_dir * DASH_SPEED  # no gravity during a sideways/upward dash
				move_and_slide()
				if dash_timer <= 0.0:
					# Dash ended naturally: keep a short jump window and settle the velocity.
					_end_dash()
					_start_wave_grace()
					_settle_velocity_after_dash()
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


# Called by hazards (like the spike block). Dash i-frames make the player immune.
func take_damage(_from_position: Vector2 = Vector2.ZERO) -> void:
	# Ignore hits while dashing, already dying, or after winning.
	if invincible or not can_move or respawn_grace > 0.0:
		return
	can_move = false
	death_count += 1
	death_sound.play()
	sprite.play("hit")
	await get_tree().create_timer(0.5).timeout
	_respawn()

func increment_score(add):
	score += add

func reset_dash():
	dash_cooldown = 0
	can_dash = true

# Sends the player back to the start and clears any dash / momentum state.
func _respawn() -> void:
	dash_timer = 0.0
	dash_cooldown = 0.0
	can_dash = true
	invincible = false
	wave_grace = 0.0
	wave_momentum = 0.0
	wall_jump_lock = 0.0
	velocity = Vector2.ZERO
	if flash_tween:
		flash_tween.kill()
	sprite.modulate = Color.WHITE
	global_position = spawn_position
	move_and_slide()   # refreshes floor/slide contacts at the new spot, clearing stale ones
	await get_tree().physics_frame
	await get_tree().physics_frame
	respawn_grace = RESPAWN_GRACE_TIME
	can_move = true

# Stops the dash, removes i-frames and starts the cooldown.
func _end_dash() -> void:
	dash_timer = 0.0
	invincible = false
	dash_cooldown = DASH_COOLDOWN

# Sets the velocity right after a dash ends. Falling momentum is kept, not reset.
func _settle_velocity_after_dash() -> void:
	if dash_dir == Vector2.ZERO:
		return  # phase: velocity is already correct (falling, no horizontal)
	velocity.x = dash_dir.x * SPEED
	if dash_dir.y < 0.0:
		velocity.y = dash_dir.y * SPEED  # upward dash: gentle upward pop, then gravity takes over
	elif dash_dir.y == 0.0:
		velocity.y = 0.0
	# dash_dir.y > 0: keep the downward speed so the fall continues

# Only dashes that go sideways or diagonally down can turn into a dash jump.
func _start_wave_grace() -> void:
	if dash_dir.x != 0 and dash_dir.y >= 0:
		wave_grace = WAVE_GRACE_TIME

# Turns the sprite bright white, then fades it back to normal over the dash.
func _flash_white() -> void:
	if flash_tween:
		flash_tween.kill()
	sprite.modulate = Color(5, 5, 5, 1)  # values above 1 push the sprite to pure white
	flash_tween = create_tween()
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, DASH_TIME)

func win():
	if won:
		return
	won = true
	can_move = false
	sprite.play("idle")
	var screen := WinScreen.new()
	get_tree().current_scene.add_child(screen)
	screen.show_results(death_count, score, run_time)
