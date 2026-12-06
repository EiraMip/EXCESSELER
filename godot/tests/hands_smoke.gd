extends SceneTree

const Rig := preload("res://scripts/hands/first_person_hands.gd")
const Arena := preload("res://scenes/test_arena.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func _wait(frames: int) -> void:
	for frame in frames:
		await process_frame


func _check(condition: bool, label: String) -> void:
	print("PASS: " if condition else "FAIL: ", label)
	if not condition:
		failures += 1


func _run() -> void:
	var arena := Arena.instantiate()
	root.add_child(arena)
	var body: CharacterBody3D = arena.get_node("Player")
	body.position = Vector3(-11, 1, 10)
	var camera: Camera3D = body.get_node("Camera3D")
	var rig: Rig = camera.get_node("FirstPersonHands")
	var left: Node3D = rig.get_node("LeftHand")
	var right: Node3D = rig.get_node("RightHand")
	await _wait(45)
	_check(rig.motion_state == Rig.MotionState.IDLE, "grounded at rest")
	var resting_x := left.position.x
	var resting_y := left.position.y
	camera.rotation.x = 1.49
	body.rotation.y = 0.7
	await _wait(6)
	_check(rig._view_rate.x > 0.5 and left.position.y < resting_y - 0.005, "fast yaw and pitch produce damped lag")
	await _wait(50)
	_check(absf(left.position.x - resting_x) < 0.004 and not camera.is_position_behind(left.global_position), "hands settle and stay ahead of camera at extreme pitch")
	camera.rotation.x = 0.0
	body.rotation.y = 0.0
	Input.action_press("move_forward")
	await _wait(24)
	_check(rig.motion_state == Rig.MotionState.WALK, "walking follows actual speed")
	Input.action_press("run")
	await _wait(24)
	var counter_swing := false
	for frame in 30:
		await process_frame
		counter_swing = counter_swing or (left.position.z - rig.left_rest.z) * (right.position.z - rig.right_rest.z) < -0.001
	_check(rig.motion_state == Rig.MotionState.RUN and counter_swing, "running drives opposite swings")
	Input.action_release("run")
	Input.action_release("move_forward")
	await _wait(24)
	Input.action_press("jump")
	await _wait(4)
	Input.action_release("jump")
	_check(rig.motion_state == Rig.MotionState.RISE and left.position.y > rig.left_rest.y + 0.02, "jump lifts hands")
	await _wait(38)
	_check(rig.motion_state == Rig.MotionState.FALL, "descent has a distinct pose")
	var landed := false
	for frame in 45:
		await process_frame
		landed = landed or (rig.motion_state == Rig.MotionState.LAND and left.position.y < rig.left_rest.y - 0.02)
	_check(landed, "landing gives a brief downward response")
	await _wait(48)
	_check(rig.motion_state == Rig.MotionState.IDLE, "landing recovers to idle after the final stride")
	body.position = Vector3(-11, 1, 10)
	body.velocity = Vector3.ZERO
	await _wait(20)
	var left_before := left.position.y
	var right_before := right.position.y
	await _press_sprint()
	Input.action_press("slide")
	await _wait(13)
	_check(rig.motion_state == Rig.MotionState.SLIDE and left.position.y < left_before - 0.07 and right.position.y < right_before - 0.07, "sprint slide holds both hands low")
	await _wait(16)
	_check(rig.motion_state == Rig.MotionState.SLIDE and left.position.y < left_before - 0.07, "slide does not sweep the hands back up")
	Input.action_release("slide")
	await _wait(14)
	_check(rig.motion_state != Rig.MotionState.SLIDE and left.position.y > left_before - 0.06, "hands return from the slide")
	quit(1 if failures else 0)


func _press_sprint() -> void:
	Input.action_press("move_forward")
	Input.action_press("run")
	await _wait(40)
	Input.action_release("move_forward")
	Input.action_release("run")
