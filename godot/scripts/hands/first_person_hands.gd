extends Node3D

enum MotionState { IDLE, WALK, RUN, RISE, FALL, LAND, ROLL, SLIDE, AIR_TUCK }

@export_group("Rest Pose (camera space)")
@export var left_rest := Vector3(-0.76, -0.27, -0.80)
@export var right_rest := Vector3(0.76, -0.27, -0.80)

@export_group("Gait")
@export var walk_threshold := 0.14
@export var run_threshold := 4.6
@export var full_run_speed := 9.0
@export var walk_swing := Vector3(0.009, 0.016, 0.037)
@export var run_swing := Vector3(0.016, 0.024, 0.084)
@export var idle_breath := 0.008
@export var pose_response := 14.0

@export_group("Roll")
@export_range(0.1, 1.0) var roll_duration := 0.42

@export_group("Air and Camera")
@export var rise_lift := 0.085
@export var fall_lift := 0.042
@export var landing_depth := 0.15
@export var landing_duration := 0.25
@export var look_strength := Vector2(0.014, 0.016)
@export var look_response := 11.0

@onready var _camera := get_parent() as Camera3D
@onready var _body := _camera.get_parent() as CharacterBody3D
@onready var _left: Node3D = $LeftHand
@onready var _right: Node3D = $RightHand

var motion_state := MotionState.IDLE
const HAND_LAYER := 1 << 19
var _view_target: SubViewport
var _render_camera: Camera3D
var _last_view := Vector3.ZERO
var _view_rate := Vector2.ZERO
var _speed := 0.0
var _phase := 0.0
var _breath_phase := 0.0
var _was_grounded := false
var _last_fall_speed := 0.0
var _landing_remaining := 0.0
var _landing_strength := 0.0
var _roll_elapsed := INF


func _ready() -> void:
	_body.maneuver.connect(_on_maneuver)
	for hand in [_left, _right]:
		var art := hand.get_node("Artwork") as MeshInstance3D
		art.material_override = art.material_override.duplicate()
	_last_view = _camera.global_basis.get_euler()
	_left.position = left_rest
	_right.position = right_rest
	if DisplayServer.get_name() != "headless":
		_setup_compositor()


func _on_maneuver(event: StringName) -> void:
	if event == &"landing_roll":
		_roll_elapsed = 0.0


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var view := _camera.global_basis.get_euler()
	var angular_rate := Vector2(angle_difference(_last_view.y, view.y), angle_difference(_last_view.x, view.x)) / delta
	_last_view = view
	_view_rate = _view_rate.lerp(angular_rate, _weight(look_response, delta)).clamp(Vector2(-6, -6), Vector2(6, 6))

	var grounded := _body.is_on_floor()
	var travel := _body.get_real_velocity()
	var vertical := _body.velocity.y
	var speed := Vector2(travel.x, travel.z).length()
	_speed = lerpf(_speed, speed, _weight(pose_response, delta))
	_landing_remaining = maxf(_landing_remaining - delta, 0.0)
	if not grounded:
		_last_fall_speed = maxf(-vertical, 0.0)
		_landing_remaining = 0.0
	elif not _was_grounded and _last_fall_speed > 1.6:
		_landing_remaining = landing_duration
		_landing_strength = clampf(_last_fall_speed / 7.0, 0.3, 1.0)
	_was_grounded = grounded

	var air_offset := Vector3.ZERO
	var air_pitch := 0.0
	if not grounded:
		motion_state = MotionState.RISE if vertical > 0.12 else MotionState.FALL
		if motion_state == MotionState.RISE:
			air_offset = Vector3(0, rise_lift * clampf(vertical / 5.5, 0.2, 1.0), 0.04)
			air_pitch = 0.12
		else:
			air_offset = Vector3(0, fall_lift * clampf(-vertical / 5.0, 0.0, 1.0), -0.06)
			air_pitch = -0.10
	elif _landing_remaining > 0.0:
		motion_state = MotionState.LAND
		var recovery := _landing_remaining / landing_duration
		air_offset = Vector3(0, -landing_depth, 0.065) * recovery * recovery * _landing_strength
		air_pitch = -0.22 * recovery * _landing_strength
	elif speed >= run_threshold:
		motion_state = MotionState.RUN
	elif speed > walk_threshold:
		motion_state = MotionState.WALK
	else:
		motion_state = MotionState.IDLE

	_phase = _body.gait_phase
	_breath_phase = fposmod(_breath_phase + delta * 1.7, TAU)
	var running := smoothstep(run_threshold - 1.0, full_run_speed, _speed)
	var swing := walk_swing.lerp(run_swing, running) * smoothstep(0.0, run_threshold - 0.8, _speed)
	if not grounded or _body.low_profile:
		swing = Vector3.ZERO
	if _body.low_profile:
		air_offset.y -= 0.035
		air_pitch -= 0.065

	air_offset.y += 0.12 * _body.brake_weight
	air_pitch += 0.16 * _body.brake_weight
	_roll_elapsed += delta
	if grounded and _roll_elapsed < roll_duration:
		motion_state = MotionState.ROLL
		swing = Vector3.ZERO
	elif _body.air_rolling and not _body.wall.active:
		motion_state = MotionState.AIR_TUCK
		swing = Vector3.ZERO
	elif grounded and _body.sliding:
		motion_state = MotionState.SLIDE
		swing = Vector3.ZERO
	var sway := Vector3(_view_rate.x * look_strength.x, -_view_rate.y * look_strength.y, 0.0)
	var weight := _weight(pose_response, delta)
	_pose(_left, left_rest, -1.0, _phase, swing, sway, air_offset, air_pitch, weight)
	_pose(_right, right_rest, 1.0, _phase + PI + 0.12, swing, sway, air_offset, air_pitch, weight)
	var extension: float = _body.brake_weight
	$BrakeLeg.visible = extension > 0.01
	$BrakeLeg.position = Vector3(0.17, -0.83 + extension * 0.35, -0.55 - extension * 0.21)
	if is_instance_valid(_view_target):
		_sync_compositor()


func _pose(hand: Node3D, rest: Vector3, side: float, phase: float, swing: Vector3, sway: Vector3, air: Vector3, pitch: float, weight: float) -> void:
	var stride := sin(phase)
	var gait := Vector3(cos(phase) * swing.x * side, cos(phase) * swing.y, stride * swing.z)
	var breath := sin(_breath_phase + side * 0.45) * idle_breath
	var target := rest + gait + sway + air + Vector3(0.0, breath, 0.0)
	# Keep the entire quad away from the near plane and the hands off the crosshair.
	target.x = side * clampf(absf(target.x), 0.63, 0.90)
	target.y = clampf(target.y, -0.35, -0.15)
	target.z = minf(target.z, -maxf(_camera.near + 0.45, 0.57))
	var index := 0 if side < 0 else 1
	if _body.hand_fatigue[index] > 0.0:
		target.y -= 0.145
	var art := hand.get_node("Artwork") as MeshInstance3D
	var material := art.material_override as StandardMaterial3D
	var flash: float = _body.hand_flash[index] / 0.65
	material.albedo_color = Color(1.0 - flash * 0.22, 1.0 + flash * 0.4, 1.0 + flash * 0.48)
	var roll_twist := 0.0
	if motion_state == MotionState.ROLL:
		var progress := _roll_elapsed / roll_duration
		# One hand leads slightly: tuck low, sweep up in front, then settle.
		var beat := clampf(progress - (0.09 if side > 0.0 else 0.0), 0.0, 1.0) / (0.91 if side > 0.0 else 1.0)
		var tuck := sin(PI * clampf(beat / 0.52, 0.0, 1.0))
		var sweep := sin(PI * clampf((beat - 0.32) / 0.68, 0.0, 1.0))
		target += Vector3(side * (-0.08 * tuck + 0.035 * sweep), -0.17 * tuck + 0.19 * sweep, 0.07 * tuck - 0.14 * sweep)
		pitch += -0.48 * tuck + 0.36 * sweep
		roll_twist = side * (0.32 * tuck - 0.25 * sweep)
	elif motion_state == MotionState.AIR_TUCK:
		target += Vector3(-side * 0.045, -0.09, 0.055)
		pitch -= 0.23
		roll_twist = side * 0.12
	elif motion_state == MotionState.SLIDE:
		# Brace out to the sides and hold the pose instead of sweeping up.
		target += Vector3(side * 0.05, -0.095, -0.08)
		pitch -= 0.18
		roll_twist = side * 0.16
	var stretch := 1.0
	var ledge_hold: bool = _body.ledge.active
	if ledge_hold or (_body.wall.active and _body.wall.side == int(side)):
		# Project the contact onto the artwork plane. For peripheral contacts
		# keep the tip just in frame and extend the outer end past the border.
		var contact: Vector3 = _body.wall.point
		if ledge_hold:
			contact = _body.ledge.edge + _body.ledge.tangent * side * 0.29
			pitch = 0.28
		var hit := _camera.to_local(contact)
		var depth := -target.z
		var frame := _camera.get_viewport().get_visible_rect()
		var edge := _camera.to_local(_camera.project_position(frame.end, depth))
		var tip_x := clampf(hit.x * depth / maxf(-hit.z, 0.08), -absf(edge.x) * 0.90, absf(edge.x) * 0.90)
		var tip_y := clampf(hit.y * depth / maxf(-hit.z, 0.08), -absf(edge.y) * 0.72, absf(edge.y) * 0.72)
		var grip: Vector3 = hand.get_node("GripAnchor").position
		stretch = maxf(1.0, (absf(edge.x) * 1.14 - side * tip_x) / (0.34 + absf(grip.x)))
		target.x = tip_x - grip.x * stretch
		target.y = tip_y - grip.y
	hand.scale.x = lerpf(hand.scale.x, stretch, weight)
	hand.position = hand.position.lerp(target, weight)
	var tilt := Vector3(pitch - _view_rate.y * 0.019, _view_rate.x * 0.02, roll_twist + stride * swing.z * side * 0.55 - _view_rate.x * 0.012)
	hand.rotation = hand.rotation.lerp(tilt, weight)
	_protect_edge(hand, side)


func _weight(response: float, delta: float) -> float:
	return 1.0 - exp(-response * delta)


func _protect_edge(hand: Node3D, side: float) -> void:
	var frame := _camera.get_viewport().get_visible_rect()
	var margin := frame.size.x * 0.05
	var limit := frame.end.x + margin if side > 0.0 else frame.position.x - margin
	var mesh := hand.get_node("Artwork").mesh as QuadMesh
	var correction := 0.0
	for h in [-0.5, 0.5]:
		var point := hand.to_global(Vector3(side * mesh.size.x * 0.5, h * mesh.size.y, 0.0))
		var screen := _camera.unproject_position(point)
		if (limit - screen.x) * side > 0.0:
			var local := _camera.to_local(point)
			var edge := _camera.to_local(_camera.project_position(Vector2(limit, screen.y), -local.z))
			correction = maxf(correction, (edge.x - local.x) * side)
	hand.position.x += side * correction


# The HUD is composited after the main 3D view. Draw just the hands into a
# transparent target and composite them after the run overlays instead.
func _setup_compositor() -> void:
	_camera.cull_mask &= ~HAND_LAYER
	_view_target = SubViewport.new()
	_view_target.transparent_bg = true
	_view_target.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_view_target.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	add_child(_view_target)

	_render_camera = Camera3D.new()
	_render_camera.cull_mask = HAND_LAYER
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	_render_camera.environment = environment
	_view_target.add_child(_render_camera)
	_render_camera.make_current()

	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var composite := TextureRect.new()
	composite.texture = _view_target.get_texture()
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/hands/hands_composite.gdshader")
	composite.material = material
	composite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	composite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(composite)
	composite.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if is_instance_valid(_view_target):
		_sync_compositor()


func _sync_compositor() -> void:
	var size := Vector2i(_camera.get_viewport().get_visible_rect().size)
	if size.x > 0 and size.y > 0 and _view_target.size != size:
		_view_target.size = size
	_render_camera.global_transform = _camera.global_transform
	_render_camera.fov = _camera.fov
	_render_camera.keep_aspect = _camera.keep_aspect
	_render_camera.near = _camera.near
	_render_camera.far = _camera.far
