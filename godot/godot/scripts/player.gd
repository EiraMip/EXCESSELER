extends CharacterBody3D

signal maneuver(event: StringName)
signal hand_tired(side: int)

@export_group("Movement")
@export var walk_speed := 4.0
@export var run_speed := 9.0
@export var ground_acceleration := 24.0
@export var run_acceleration := 31.0
@export var ground_braking := 21.0
@export var steering_rate := 13.0
@export var sprint_turn_rate := 6.0
@export var fast_turn_rate := 1.15
@export var momentum_speed := 7.0
@export var max_horizontal_speed := 45.0
@export var turn_resistance_peak_speed := 25.0
@export var coast_drag := 1.3
@export_range(0.1, 1.0) var sprint_overspeed_drag_multiplier := 0.5
@export var released_sprint_drag_multiplier := 1.65
@export var coast_braking_speed := 14.0
@export_range(0.1, 1.0) var high_speed_drag_multiplier := 0.75
@export var coast_walk_braking := 13.0
@export var coast_idle_braking := 55.0
@export_range(2.0, 45.0) var coast_turn_stop_angle := 12.0
@export_range(0.15, 0.6) var coast_turn_stop_duration := 0.30
@export var air_drag := 0.055
@export_range(1.0, 3.0) var gravity_scale := 1.62
@export_range(1.0, 3.0) var ctrl_fall_gravity_multiplier := 1.55
@export var gait_cycles_per_meter := 0.32
@export var long_stride_speed := 24.0
@export var long_stride_full_speed := 36.0
@export var air_acceleration := 7.0
@export var air_steering := 1.8
@export var jump_velocity := 6.6
@export var mouse_sensitivity := 0.002

@export_group("Rhythm")
@export var rhythm_enabled := true
@export var rhythm_window := Vector2(0.14, 0.40)
@export var rhythm_max_speed := 1.6
@export var rhythm_decay := 1.9

@export_group("Slide")
@export var slide_min_speed := 5.5
@export var crouch_speed := 2.2
@export var crouch_height := 1.10
@export var landing_roll_bonus := 1.6
@export var landing_roll_extra_airtime := 0.15
@export var landing_roll_window := 0.14
@export var landing_roll_follow_through := 0.28
@export var slide_height := 0.92
@export var slide_friction := 0.9
@export var slide_steering := 1.5
@export var slope_speed_limit := 14.0

@export_group("Brake and push")
@export var foot_brake_min_speed := 10.0
@export_range(0.1, 10.0) var brake_cooldown := 2.0
@export var brake_drag := 5.0
@export var brake_speed_drag := 0.75
@export var dash_stop_drag := 29.0
@export_range(95.0, 175.0) var brake_angle := 125.0
@export_range(0.15, 1.0) var dash_turn_window := 0.5
@export var dash_turn_min_speed := 14.0
@export var dash_speed := 11.5

@export_group("Stamina")
@export_range(1, 300) var stamina_max := 100.0
@export_range(0, 100) var wall_drain_per_second := 30.0
@export_range(0, 100) var brake_push_cost := 25.0
@export_range(0, 100) var recovery_per_second := 18.0
@export_range(0, 5) var recovery_delay := 1.0

@export_group("Wall catch")
@export var catch_reach := 0.85
@export var catch_drag := 3.5
@export var hang_duration := 0.42
@export var descent_blend := 0.46
@export var descent_limit := 3.0
@export var wall_jump_outward := 7.2
@export var hand_recovery_time := 10.0
@export var hand_kicks_before_fatigue := 4

@export_group("Camera")
@export_range(0, 10) var turn_bank_degrees := 7.0
@export var sprint_fov_increase := 8.0
@export var fall_fov_increase := 8.0
@export var fall_fov_full_speed := 20.0
@export var sprint_bob_height := 0.105
@export var sprint_sway_width := 0.036
@export var sprint_step_roll := 1.6
@export_range(0.0, 0.015, 0.001) var idle_head_sway := 0.005
@export var sprint_fov_response := 9.0

@export_group("Interaction")
@export var interaction_distance := 2.5
@export var push_impulse := 4.0

@onready var camera: Camera3D = $Camera3D
@onready var gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity")) * gravity_scale


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		_mouse_yaw += -event.relative.x * mouse_sensitivity
		_read_aim_pitch()
		_aim_pitch = clampf(_aim_pitch - event.relative.y * mouse_sensitivity, -1.5, 1.5)
		camera.rotation.x = _aim_pitch
		_last_camera_pitch = camera.rotation.x
	elif event.is_action_pressed("interact"):
		interact()


var ledge := preload("res://scripts/movement/ledge_grab.gd").new()
var wall := preload("res://scripts/movement/wall_contact.gd").new()
var _head := preload("res://scripts/movement/head_motion.gd").new()
var brake_cooldown_left := 0.0
var braking := false
var push_ready := false
var brake_weight := 0.0
var stamina: float
var _recovery_wait := 0.0
var _carry := false
var _foot_stop := false
var _wait_back_release := false
var _dash_armed := false
var _dash_direction := Vector2.ZERO
var _bank_target := 0.0
var _yaw_rate := 0.0
var _last_yaw := 0.0
var _mouse_yaw := 0.0
var _turn_travel := 0.0
var _turn_clock := 0.0
var _turn_samples: Array[Vector2] = []
var sliding := false
var air_rolling := false
var low_profile := false
var gait_phase := 0.0
var _previous_gait_phase := 0.0
var presentation_frame := 0
var _presentation_phase := 0.0
var running_feedback := false
var rhythm_bonus := 0.0
var _since_tap := INF
var _since_reward := INF
var _last_side := 0
var _rhythm_hits := 0
var _standing_shape: CapsuleShape3D
var _standing_center: Vector3
var _eye_rest := Vector3.ZERO
var _aim_pitch := 0.0
var _last_camera_pitch := 0.0
var _gait_weight := 0.0
var _base_fov: float
var _run_view_weight := 0.0
var _ignore_ctrl := false
var _air_time := 0.0
var _roll_buffer := 0.0
var _land_roll_grace := 0.0
var _coast_phase := 0.0
var _stop_step_left := 0.0
var _stop_step_duration := 0.30
var _turn_stopping := false
var _coast_yaw_anchor := 0.0
var hand_fatigue := [0.0, 0.0]
var hand_flash := [0.0, 0.0]
var _hand_kicks := [0, 0]
var _roll_follow_through := 0.0
@onready var _capsule: CollisionShape3D = $Collision


func _ready() -> void:
	stamina = stamina_max
	_last_yaw = rotation.y
	_coast_yaw_anchor = rotation.y
	_capsule.shape = _capsule.shape.duplicate()
	_standing_shape = _capsule.shape.duplicate()
	_standing_center = _capsule.position
	_eye_rest = camera.position
	_aim_pitch = camera.rotation.x
	_last_camera_pitch = _aim_pitch
	_head.reset(rotation.y)
	_head.stride_depth = sprint_bob_height
	_head.stride_width = sprint_sway_width
	_head.step_roll = sprint_step_roll
	_head.idle_width = idle_head_sway
	_base_fov = camera.fov
	floor_snap_length = 0.45


func _physics_process(delta: float) -> void:
	_previous_gait_phase = gait_phase
	var grounded := is_on_floor()
	_update_hands(delta)
	_air_time = 0.0 if grounded else _air_time + delta
	_roll_buffer = maxf(0.0, _roll_buffer - delta)
	_land_roll_grace = maxf(0.0, _land_roll_grace - delta) if grounded else 0.0
	if Input.is_action_just_pressed("slide"):
		_roll_buffer = landing_roll_window
	_coast_phase = fposmod(_coast_phase + delta * 5.0, TAU)
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var running := Input.is_action_pressed("run") and not Input.is_action_pressed("move_back")
	brake_cooldown_left = maxf(0.0, brake_cooldown_left - delta)
	var horizontal := Vector2(velocity.x, velocity.z)
	var speed := horizontal.length()
	var jump_pressed := Input.is_action_just_pressed("jump")
	var ctrl_held := Input.is_action_pressed("slide")
	var jump := grounded and jump_pressed
	if grounded and not ledge.active:
		wall.landed()
		ledge.used_this_jump = false
	_update_posture(delta, grounded, speed, jump)
	if jump and low_profile and not sliding:
		jump = false

	_update_rhythm(delta, grounded and running and not low_profile and input.y < -0.5)
	if rhythm_bonus > 0.02 and running and input.y < -0.5:
		input.x *= 0.20
	var direction := global_basis * Vector3(input.x, 0.0, input.y)
	var wish := Vector2(direction.x, direction.z)
	var wish_speed := (run_speed + rhythm_bonus if running and not low_profile else walk_speed) * wish.length()
	if ledge.active:
		velocity = Vector3.ZERO
		_head.sample_travel(Vector3.ZERO, delta)
		_gait_weight = 0.0
		if Input.is_action_just_pressed("slide") or Input.is_action_just_pressed("move_back"):
			ledge.release()
		elif ledge.climbing:
			ledge.advance(self, delta)
		elif jump_pressed and ledge.begin_climb(self):
			maneuver.emit(&"ledge_climb")
		return
	if not grounded and wall.jump_started and not ledge.used_this_jump and velocity.y >= -2.0 and not low_profile:
		if hand_fatigue[0] <= 0.0 and hand_fatigue[1] <= 0.0 and ledge.try_grab(self, direction, _standing_shape.radius, _standing_shape.height * 0.5 - _standing_center.y):
			wall.landed()
			velocity = Vector3.ZERO
			running_feedback = false
			_run_view_weight = 0.0
			_bank_target = 0.0
			_head.sample_travel(Vector3.ZERO, delta)
			_gait_weight = 0.0
			push_ready = false
			maneuver.emit(&"ledge_grab")
			return
	if not grounded and stamina > 0.0:
		wall.sample(self, direction, catch_reach, hand_fatigue[0] <= 0.0, hand_fatigue[1] <= 0.0)
	var wall_jump := wall.active and jump_pressed
	if wall.active and not wall_jump:
		_spend_stamina(wall_drain_per_second * delta)
		if stamina <= 0.0:
			wall.active = false
			maneuver.emit(&"exhausted")
	var normal := get_floor_normal() if grounded else Vector3.UP
	var look := Vector2(-global_basis.z.x, -global_basis.z.z).normalized()
	var steering := not wish.is_zero_approx()
	var sprint_drive := running and steering
	if speed >= momentum_speed:
		_carry = true
	elif speed <= (walk_speed if steering else 0.05):
		_carry = false
	var upright := grounded and not jump and not low_profile
	if not upright or running or steering:
		_stop_step_left = 0.0
	_update_turn_gesture(delta, upright, horizontal, look)
	if not Input.is_action_pressed("move_back"):
		_wait_back_release = false
	if upright and brake_cooldown_left <= 0.0 and not braking and speed >= foot_brake_min_speed and Input.is_action_just_pressed("move_back"):
		brake_cooldown_left = brake_cooldown
		_foot_stop = true
		_wait_back_release = true
	if not upright:
		_foot_stop = false
		_dash_direction = Vector2.ZERO
	push_ready = (_foot_stop or brake_cooldown_left <= 0.0) and _dash_armed and _dash_direction.is_zero_approx() and stamina >= brake_push_cost
	if push_ready and Input.is_action_just_pressed("run"):
		# Converting an ongoing S stop into a dash continues the same brake.
		if not _foot_stop:
			brake_cooldown_left = brake_cooldown
		_dash_direction = look
		_dash_armed = false
		push_ready = false
		_foot_stop = false
	braking = upright and (_foot_stop or not _dash_direction.is_zero_approx())
	if not upright or running or not _carry:
		_coast_yaw_anchor = rotation.y
	elif not braking and not steering and _stop_step_left <= 0.0:
		var yaw_change := maxf(absf(angle_difference(_coast_yaw_anchor, rotation.y)), absf(_yaw_rate * delta))
		if yaw_change >= deg_to_rad(coast_turn_stop_angle):
			_start_stop_step(coast_turn_stop_duration, true)
	_bank_target = 0.0
	if braking:
		_stop_step_left = 0.0
		if speed < 0.001 and not _dash_direction.is_zero_approx():
			# Launch only after a physics step at rest; an interrupted stop is free.
			horizontal = _dash_direction * dash_speed
			_dash_direction = Vector2.ZERO
			_spend_stamina(brake_push_cost)
			maneuver.emit(&"dash")
			braking = false
		else:
			var drag := dash_stop_drag if not _dash_direction.is_zero_approx() else brake_drag + brake_speed_drag * speed
			horizontal = horizontal.move_toward(Vector2.ZERO, drag * delta)
			if horizontal.is_zero_approx():
				_foot_stop = false
				_dash_armed = false
				push_ready = false
	elif _wait_back_release and grounded and not jump and Input.is_action_pressed("move_back"):
		horizontal = horizontal.move_toward(Vector2.ZERO, ground_braking * delta)
	elif wall_jump:
		horizontal = wall.kick_velocity(horizontal, wall_jump_outward, hang_duration)
		wall.active = false
		_register_wall_kick(wall.side)
	elif wall.active:
		horizontal = wall.apply_drag(horizontal, delta, catch_drag)
	elif grounded and sliding:
		var steer := wish
		if steer.length_squared() > 0.01 and speed > 0.01:
			horizontal = Vector2.from_angle(rotate_toward(horizontal.angle(), steer.angle(), slide_steering * delta)) * speed
		horizontal = horizontal.move_toward(Vector2.ZERO, slide_friction * delta)
		horizontal += Vector2(normal.x, normal.z) * (normal.y * gravity * delta)
		horizontal = horizontal.limit_length(maxf(speed, slope_speed_limit))
	elif grounded and low_profile:
		horizontal = horizontal.move_toward(wish * crouch_speed, ground_acceleration * delta)
	elif _stop_step_left > 0.0:
		var remaining := smoothstep(0.0, _stop_step_duration, _stop_step_left)
		_stop_step_left = maxf(0.0, _stop_step_left - delta)
		var ratio := smoothstep(0.0, _stop_step_duration, _stop_step_left) / maxf(remaining, 0.0001)
		horizontal *= ratio
		if _stop_step_left <= 0.0 or horizontal.is_zero_approx():
			_stop_step_left = 0.0
			_carry = false
			_dash_armed = false
			push_ready = false
	elif grounded and not jump:
		# A mouse-only turn while coasting also banks the view. With no
		# directional input the body keeps travelling along its incoming line.
		var view_bank := clampf(_yaw_rate / 2.4, -1.0, 1.0)
		var bank_weight := smoothstep(walk_speed, run_speed, speed)
		_bank_target = deg_to_rad(turn_bank_degrees) * view_bank * bank_weight
		var released_low := _carry and not sprint_drive and speed <= coast_braking_speed
		var drag := _coast_drag(speed, sprint_drive) if _carry else ground_braking
		if sprint_drive and speed >= run_speed:
			drag *= sprint_overspeed_drag_multiplier
		if released_low:
			# Keep the commanded walking speed as the floor while input is held.
			drag = coast_walk_braking if steering else coast_idle_braking
		var response := ground_acceleration
		if running:
			# Pull away quickly, with a gentler finish as sprint speed is approached.
			response = run_acceleration * lerpf(1.35, 0.55, smoothstep(0.0, maxf(run_speed, 0.01), speed))
		if wish.length_squared() > 0.001 and speed > 0.05:
			var turn := angle_difference(horizontal.angle(), wish.angle())
			var rate := steering_rate
			if running or _carry:
				rate = lerpf(steering_rate, sprint_turn_rate, smoothstep(0.0, walk_speed, speed))
				rate = lerpf(rate, fast_turn_rate, smoothstep(momentum_speed, turn_resistance_peak_speed, speed))
			var steered := rotate_toward(horizontal.angle(), wish.angle(), rate * delta)
			# Keep the mouse cue even when the movement vector isn't changing.
			var steering_bank := -clampf(turn / 0.55, -1.0, 1.0)
			_bank_target = deg_to_rad(turn_bank_degrees) * clampf(view_bank + steering_bank, -1.0, 1.0) * bank_weight
			var goal := wish_speed if _carry else wish_speed * lerpf(1.0, 0.48, absf(turn) / PI)
			var amount := (response if speed < goal else drag) * delta
			horizontal = Vector2.from_angle(steered) * move_toward(speed, goal, amount)
		else:
			horizontal = horizontal.move_toward(wish.normalized() * wish_speed, (response if wish_speed > 0.0 else drag) * delta)
	elif not grounded and wish_speed > 0.0:
		var heading := rotate_toward(horizontal.angle(), wish.angle(), air_steering * delta) if speed > 0.05 else wish.angle()
		horizontal = Vector2.from_angle(heading) * maxf(speed, move_toward(speed, wish_speed, air_acceleration * delta))

	if not grounded and not wall.active and not wall_jump:
		horizontal = horizontal.move_toward(Vector2.ZERO, air_drag * delta)
	if grounded and not jump and _land_roll_grace > 0.0 and _roll_buffer > 0.0:
		horizontal = _landing_roll(horizontal, look)
	horizontal = horizontal.limit_length(max_horizontal_speed)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	brake_weight = move_toward(brake_weight, clampf(speed / run_speed, 0.35, 1.0) if braking else 0.0, delta * 7.0)
	if jump or wall_jump:
		maneuver.emit(&"wall_jump" if wall_jump else &"jump")
		wall.jump_started = true
		velocity.y = jump_velocity
		_head.takeoff(wall.normal if wall_jump else Vector3.ZERO)
	elif wall.active:
		wall.elapsed += delta
		if wall.elapsed <= hang_duration:
			velocity.y = move_toward(velocity.y, 0.0, 55.0 * delta)
		else:
			velocity.y = maxf(-descent_limit, velocity.y - gravity * smoothstep(0.0, maxf(descent_blend, 0.01), wall.elapsed - hang_duration) * delta)
	elif not grounded:
		var fall_multiplier := ctrl_fall_gravity_multiplier if ctrl_held and velocity.y <= 0.0 else 1.0
		velocity.y -= gravity * fall_multiplier * delta
	var incoming_y := velocity.y
	move_and_slide()
	if not wall.active:
		_resolve_wall_impact(horizontal)
	if not grounded and is_on_floor():
		maneuver.emit(&"land")
		if incoming_y < 0.0 and _air_time > 2.0 * jump_velocity / gravity + landing_roll_extra_airtime:
			_land_roll_grace = landing_roll_window
			if _roll_buffer > 0.0:
				var boosted := _landing_roll(Vector2(velocity.x, velocity.z), look)
				velocity.x = boosted.x
				velocity.z = boosted.y
		wall.landed()
		_head.land(-incoming_y, low_profile or sliding)
	if not wall.active:
		_recovery_wait = maxf(0.0, _recovery_wait - delta)
		if is_on_floor() and _recovery_wait <= 0.0:
			stamina = move_toward(stamina, stamina_max, recovery_per_second * delta)
	var travel := get_real_velocity()
	_head.sample_travel(travel, delta)
	var actual_speed := Vector2(travel.x, travel.z).length()
	if is_on_floor() and actual_speed > 0.15:
		gait_phase = fposmod(gait_phase + _gait_frequency(actual_speed) * TAU * delta, TAU)
	running_feedback = (sprint_drive or _carry) and _stop_step_left <= 0.0 and not braking and actual_speed > walk_speed + 0.3 and not low_profile
	_run_view_weight = smoothstep(walk_speed, run_speed, actual_speed) if running_feedback else 0.0
	_gait_weight = 0.0
	if is_on_floor() and not sliding and not braking and _stop_step_left <= 0.0:
		if low_profile:
			_gait_weight = 0.24 * smoothstep(0.15, crouch_speed, actual_speed)
		else:
			var walk_feedback := 0.36 * smoothstep(0.15, walk_speed, actual_speed)
			_gait_weight = walk_feedback + (1.0 - walk_feedback) * _run_view_weight


func _resolve_wall_impact(incoming: Vector2) -> void:
	var remaining := incoming
	var hit_wall := false
	for i in get_slide_collision_count():
		var contact := get_slide_collision(i)
		var normal := contact.get_normal()
		if not contact.get_collider() is StaticBody3D or absf(normal.y) > 0.2:
			continue
		var outward := Vector2(normal.x, normal.z).normalized()
		var impact_speed := -remaining.dot(outward)
		if impact_speed <= 0.01:
			continue
		hit_wall = true
		# A glancing hit keeps most of its tangent. A direct impact spends
		# its momentum on the wall instead of sending the player sideways.
		remaining = remaining.slide(outward).move_toward(Vector2.ZERO, impact_speed * 0.45)
	if hit_wall:
		velocity.x = remaining.x
		velocity.z = remaining.y


func _start_stop_step(duration: float, turning: bool) -> void:
	_stop_step_duration = duration
	_stop_step_left = duration
	_turn_stopping = turning
	maneuver.emit(&"coast_stop")


func _coast_drag(speed: float, running: bool) -> float:
	# Quadratic resistance with a bounded, deterministic 6% variation.
	var multiplier := 1.0 if running else released_sprint_drag_multiplier
	if speed > coast_braking_speed:
		multiplier *= high_speed_drag_multiplier
	return coast_drag * multiplier * pow(speed / maxf(run_speed, 0.1), 2.0) * (1.0 + 0.06 * sin(_coast_phase))


func _landing_roll(horizontal: Vector2, look: Vector2) -> Vector2:
	_roll_buffer = 0.0
	_land_roll_grace = 0.0
	air_rolling = false
	sliding = true
	_roll_follow_through = landing_roll_follow_through
	maneuver.emit(&"landing_roll")
	var heading := horizontal.normalized() if horizontal.length() > 0.1 else look
	return (horizontal + heading * landing_roll_bonus).limit_length(max_horizontal_speed)


func _register_wall_kick(side: int) -> void:
	var index := 0 if side < 0 else 1
	_hand_kicks[index] += 1
	if _hand_kicks[index] >= hand_kicks_before_fatigue:
		_hand_kicks[index] = 0
		hand_fatigue[index] = hand_recovery_time
		hand_flash[index] = 0.0
		hand_tired.emit(side)


func _update_hands(delta: float) -> void:
	for index in 2:
		hand_flash[index] = maxf(0.0, hand_flash[index] - delta)
		if hand_fatigue[index] > 0.0:
			hand_fatigue[index] = maxf(0.0, hand_fatigue[index] - delta)
			if hand_fatigue[index] <= 0.0:
				hand_flash[index] = 0.65


func _update_turn_gesture(delta: float, upright: bool, horizontal: Vector2, look: Vector2) -> void:
	# Raw mouse travel also recognises a complete turn between two physics ticks.
	var yaw_delta := _mouse_yaw if not is_zero_approx(_mouse_yaw) else angle_difference(_last_yaw, rotation.y)
	_yaw_rate = yaw_delta / delta
	_last_yaw = rotation.y
	_mouse_yaw = 0.0
	var speed := horizontal.length()
	if not upright or speed < 0.1 or not _dash_direction.is_zero_approx():
		_dash_armed = false
	# Check entry speed while reading the turn, not again at takeoff:
	# braking can bring an already armed dash below the threshold.
	if not upright or speed < dash_turn_min_speed or _dash_armed or not _dash_direction.is_zero_approx():
		_turn_samples.clear()
		_turn_travel = 0.0
		_turn_clock = 0.0
		return

	# Count only recent signed yaw. A slow turn cannot bank angle for a
	# finishing nudge, and moving the mouse back and forth cancels itself.
	_turn_clock += delta
	while not _turn_samples.is_empty() and _turn_clock - _turn_samples[0].x >= dash_turn_window:
		_turn_travel -= _turn_samples.pop_front().y
	if not is_zero_approx(yaw_delta):
		_turn_samples.append(Vector2(_turn_clock, yaw_delta))
		_turn_travel += yaw_delta
	var sweep := absf(_turn_travel)
	var reverse_angle := deg_to_rad(brake_angle)
	if sweep >= TAU - 0.001 or (sweep >= reverse_angle - 0.001 and horizontal.normalized().dot(look) <= cos(reverse_angle)):
		_dash_armed = true


func _spend_stamina(amount: float) -> void:
	if amount > 0.0:
		stamina = maxf(0.0, stamina - amount)
		_recovery_wait = recovery_delay


func render_gait_phase() -> float:
	# Render at the same fractional tick as the hand poses, even when
	# multiple rendered frames fall between two physics steps.
	return lerp_angle(_previous_gait_phase, gait_phase, Engine.get_physics_interpolation_fraction())


func _gait_frequency(speed: float) -> float:
	# Continue the same cycle at a lower rate as each step covers more ground.
	var stretch := smoothstep(long_stride_speed, maxf(long_stride_speed + 0.01, long_stride_full_speed), speed)
	return minf(speed, run_speed + rhythm_max_speed) * gait_cycles_per_meter * lerpf(1.0, 0.53, stretch)


func _read_aim_pitch() -> void:
	# Keep direct camera edits (e.g. a scripted look_at) as authored gaze.
	if not is_equal_approx(camera.rotation.x, _last_camera_pitch):
		_aim_pitch = camera.rotation.x


func _process(delta: float) -> void:
	# The stepped reticle advances independently of gait.
	_presentation_phase = fposmod(_presentation_phase + delta, 1.0)
	presentation_frame = int(_presentation_phase * 4.0)
	_read_aim_pitch()
	var plant_progress := 1.0 - clampf(_stop_step_left / _stop_step_duration, 0.0, 1.0)
	var plant := smoothstep(0.12, 0.55, plant_progress) * (1.0 - smoothstep(0.55, 1.0, plant_progress))
	var drop: float = (_standing_shape.height - _capsule.shape.height) if low_profile else 0.0
	var grounded := is_on_floor() and not ledge.active
	var free_air := not grounded and not wall.active and not ledge.active
	_head.sample_support(grounded, grounded and low_profile and not sliding, velocity.y if free_air else 0.0)
	_head.update(delta, rotation.y, _aim_pitch, render_gait_phase(), _gait_weight, _bank_target, drop, plant)
	camera.position = _eye_rest + _head.offset
	camera.rotation.x = clampf(_aim_pitch + _head.pitch, -1.52, 1.52)
	_last_camera_pitch = camera.rotation.x
	camera.rotation.z = _head.roll
	var fall_view := 0.0
	if free_air:
		fall_view = fall_fov_increase * smoothstep(2.0, maxf(2.1, fall_fov_full_speed), -velocity.y)
	var view_zoom := maxf(sprint_fov_increase * _run_view_weight, fall_view)
	camera.fov = lerpf(camera.fov, _base_fov + view_zoom, 1.0 - exp(-sprint_fov_response * delta))


func _update_rhythm(delta: float, eligible: bool) -> void:
	_since_tap += delta
	_since_reward += delta
	var left := Input.is_action_just_pressed("move_left")
	var right := Input.is_action_just_pressed("move_right")
	if not eligible or not rhythm_enabled or _since_tap > rhythm_window.y:
		_rhythm_hits = 0
		_last_side = 0
	if not eligible or not rhythm_enabled or _since_reward > rhythm_window.y:
		rhythm_bonus = move_toward(rhythm_bonus, 0.0, rhythm_decay * delta)
	if not eligible or not rhythm_enabled or left == right:
		return
	var side := -1 if left else 1
	if _last_side == -side and _since_tap >= rhythm_window.x:
		_rhythm_hits += 1
		if _rhythm_hits >= 2:
			_since_reward = 0.0
			maneuver.emit(&"rhythm")
			rhythm_bonus = minf(rhythm_max_speed, rhythm_bonus + rhythm_max_speed * 0.25)
	else:
		_rhythm_hits = 0
	_last_side = side
	_since_tap = 0.0


func _update_posture(delta: float, grounded: bool, speed: float, jump: bool) -> void:
	var ctrl_held := Input.is_action_pressed("slide")
	if not ctrl_held:
		_ignore_ctrl = false
	var held := grounded and ctrl_held and not _ignore_ctrl
	if ctrl_held and not _ignore_ctrl and Input.is_action_just_pressed("slide"):
		air_rolling = not grounded
		sliding = air_rolling or speed >= slide_min_speed
	if grounded and air_rolling:
		air_rolling = false
		_roll_follow_through = landing_roll_follow_through
	_roll_follow_through = maxf(0.0, _roll_follow_through - delta)
	# A held slide is a posture, not a floor contact state. Keep it
	# through a jump or a ramp exit; only ground applies slide friction.
	var keep_slide := ctrl_held and not _ignore_ctrl and (speed >= 1.0 or not grounded)
	if not air_rolling and not keep_slide and (not grounded or jump or _roll_follow_through <= 0.0):
		sliding = false

	if jump and held and not sliding and _has_clearance(_standing_shape.height):
		held = false
		_ignore_ctrl = true
	var shape := _capsule.shape as CapsuleShape3D
	var height := slide_height if sliding else (crouch_height if held else _standing_shape.height)
	height = clampf(height, shape.radius * 2.0, _standing_shape.height)
	if height > shape.height and not _has_clearance(height):
		height = shape.height
	if not is_equal_approx(height, shape.height):
		shape.height = height
		_capsule.position.y = _standing_center.y - (_standing_shape.height - height) * 0.5
	low_profile = height < _standing_shape.height - 0.001


func _has_clearance(height: float) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var probe := _standing_shape.duplicate() as CapsuleShape3D
	probe.height = height
	query.shape = probe
	var center := _standing_center - Vector3.UP * (_standing_shape.height - height) * 0.5
	query.transform = global_transform * Transform3D(Basis.IDENTITY, center + Vector3.UP * 0.05)
	query.exclude = [get_rid()]
	query.collision_mask = collision_mask
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func interact() -> void:
	var start := camera.global_position
	var end := start - camera.global_basis.z * interaction_distance
	var query := PhysicsRayQueryParameters3D.create(start, end)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit and hit.collider is RigidBody3D:
		var body: RigidBody3D = hit.collider
		# Looking down should push along the floor, not drive the block into it.
		var push_direction := -camera.global_basis.z
		push_direction.y = 0.0
		if push_direction.length_squared() < 0.0001:
			push_direction = -global_basis.z
		body.apply_central_impulse(push_direction.normalized() * push_impulse)
