extends RefCounted
## Visual neck and upper body. All forces are sampled from the controller;
## this model never changes collision, velocity or the player's aim.

const NECK_TO_EYE := Vector3(0.0, 0.13, -0.075)
const FOLLOW_RATE := 34.0

var stride_depth := 0.105
var stride_width := 0.036
var step_roll := 1.6
var idle_width := 0.005
var offset := Vector3.ZERO
var pitch := 0.0
var roll := 0.0

var _torso_yaw := 0.0
var _travel := Vector3.ZERO
var _acceleration := Vector3.ZERO
var _shift := Vector3.ZERO
var _shift_velocity := Vector3.ZERO
var _gait_weight := 0.0
var _bank := 0.0
var _landing_load := 0.0
var _wall_recoil := Vector3.ZERO
var _idle_phase := 0.0
var _idle_weight := 0.0
var _creep_weight := 0.0
var _grounded := false
var _creeping := false
var _air_speed := 0.0


func reset(yaw: float) -> void:
	_torso_yaw = yaw


func sample_travel(travel: Vector3, delta: float) -> void:
	var horizontal := Vector3(travel.x, 0.0, travel.z)
	var force := ((horizontal - _travel) / delta).limit_length(35.0)
	_acceleration = _acceleration.lerp(force, 1.0 - exp(-13.0 * delta))
	_travel = horizontal


func sample_support(grounded: bool, creeping: bool, air_speed: float) -> void:
	_grounded = grounded
	_creeping = creeping
	_air_speed = air_speed


func takeoff(wall_normal: Vector3) -> void:
	# The head remains loaded for a moment as the legs launch the body.
	_shift_velocity.y -= 0.65
	_wall_recoil = wall_normal * 0.068


func land(speed: float, cushioned: bool) -> void:
	var load := maxf(speed - 2.0, 0.0)
	var absorption := 0.67 if cushioned else 1.0
	_landing_load = minf(load * 0.016, 0.13) * absorption
	_shift_velocity.y = minf(_shift_velocity.y, 0.0) - minf(load * 0.15, 1.5) * absorption


func update(delta: float, yaw: float, gaze_pitch: float, phase: float, gait: float,
		bank_target: float, posture_drop: float, stop_plant: float) -> void:
	_torso_yaw = lerp_angle(_torso_yaw, yaw, 1.0 - exp(-8.0 * delta))
	var twist := clampf(angle_difference(_torso_yaw, yaw), -0.85, 0.85)
	# The eyes sweep around the neck on arcs; the view itself follows the input.
	var neck := NECK_TO_EYE.rotated(Vector3.RIGHT, gaze_pitch) - NECK_TO_EYE.rotated(Vector3.UP, -twist)
	# Looking up must not pull the viewpoint far behind the body.  Keep the
	# neck arc, but limit the backwards offset as the view approaches vertical.
	neck.z = minf(neck.z, 0.035)
	var local_force := _acceleration.rotated(Vector3.UP, -yaw)
	var wall_recoil := _wall_recoil.rotated(Vector3.UP, -yaw)
	var local_travel := _travel.rotated(Vector3.UP, -yaw)
	var side_fraction := absf(local_travel.x) / maxf(local_travel.length(), 0.001)
	var high_side_view := smoothstep(0.95, 1.40, absf(gaze_pitch)) * smoothstep(0.4, 0.9, side_fraction)
	# When looking nearly straight up/down during strafing, vertical head
	# bob projects along the view and can look like forward/back movement.
	var view_stabilization := lerpf(1.0, 0.4, high_side_view)

	var blend := 1.0 - exp(-13.0 * delta)
	_gait_weight = lerpf(_gait_weight, gait, blend)
	_creep_weight = lerpf(_creep_weight, 1.0 if _creeping else 0.0, blend)
	var quiet := _grounded and _travel.length_squared() < 0.04 and absf(twist) < 0.025
	_idle_weight = lerpf(_idle_weight, (1.0 - 0.55 * _creep_weight) if quiet else 0.0, 1.0 - exp(-7.0 * delta))
	_idle_phase = fposmod(_idle_phase + TAU * 0.46 * delta, TAU)
	var idle := Vector3(sin(_idle_phase), 0.0, sin(2.0 * _idle_phase) * 0.47) * idle_width * _idle_weight

	var support := cos(phase)
	var contact := 0.5 + 0.5 * cos(phase * 2.0 - 0.18)
	var foot_load := lerpf(contact * contact, contact, _creep_weight)
	var load := (_landing_load + 0.075 * stop_plant)
	var air_float := 0.02 * smoothstep(0.0, 10.0, -_air_speed) - 0.035 * smoothstep(0.0, 6.6, _air_speed)
	var target := Vector3(
		support * stride_width * _gait_weight * lerpf(1.0, 0.72, _creep_weight) - local_force.x * 0.0018,
		(0.37 - foot_load) * stride_depth * _gait_weight * lerpf(1.0, 0.42, _creep_weight) * view_stabilization - posture_drop - load + air_float,
		(sin(phase * 2.0) * 0.018 * _gait_weight * view_stabilization) - local_force.z * 0.0024 - load * 0.32)
	target += idle - wall_recoil
	_spring_to(target, delta)
	offset = _shift + neck
	_landing_load *= exp(-10.0 * delta)
	_wall_recoil *= exp(-9.0 * delta)

	# The head counters some body pitch instead of following every impact.
	var nod := (local_force.z * 0.00065 - load * 0.17 + clampf(_air_speed, -10.0, 6.6) * 0.0022)
	nod += (sin(phase * 2.0 - 0.18) * 0.009) * _gait_weight * lerpf(1.0, 0.40, _creep_weight) * view_stabilization
	pitch = lerpf(pitch, clampf(nod, -0.035, 0.035), 1.0 - exp(-17.0 * delta))
	_bank = lerp_angle(_bank, bank_target, 1.0 - exp(-10.0 * delta))
	var step_weight := 1.0 - smoothstep(0.015, 0.05, absf(_bank))
	var balance := -support * deg_to_rad(step_roll) * _gait_weight * step_weight
	roll = _bank + balance + wall_recoil.x * 0.48


func _spring_to(target: Vector3, delta: float) -> void:
	# Exact critically damped response for a held target over this frame.
	var error := _shift - target
	var impulse := _shift_velocity + error * FOLLOW_RATE
	var decay := exp(-FOLLOW_RATE * delta)
	_shift = target + (error + impulse * delta) * decay
	_shift_velocity = (_shift_velocity - impulse * FOLLOW_RATE * delta) * decay
