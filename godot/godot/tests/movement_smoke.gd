extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run_checks")


func wait_physics(frames: int) -> void:
	for i in frames:
		await physics_frame


func check(condition: bool, message: String) -> void:
	if condition:
		print("PASS: ", message)
	else:
		push_error("FAIL: " + message)
		failures.append(message)


func vertical_span(camera: Camera3D, ticks: int) -> float:
	var bottom := INF
	var top := -INF
	for i in ticks:
		await wait_physics(1)
		bottom = minf(bottom, camera.position.y)
		top = maxf(top, camera.position.y)
	return top - bottom


func run_checks() -> void:
	for binding in [["move_forward", KEY_W], ["move_back", KEY_S], ["move_left", KEY_A], ["move_right", KEY_D], ["run", KEY_SHIFT], ["jump", KEY_SPACE], ["interact", KEY_E]]:
		var event := InputEventKey.new()
		event.physical_keycode = binding[1]
		check(InputMap.event_is_action(event, binding[0]), "%s key mapping" % binding[0])
	var arena: Node3D = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)
	current_scene = arena
	var player: CharacterBody3D = arena.get_node("Player")
	var camera: Camera3D = player.get_node("Camera3D")
	var block: RigidBody3D = arena.get_node("PushableBlock")
	await wait_physics(40)
	check(player.is_on_floor(), "player lands on the ground")
	if DisplayServer.get_name() == "headless":
		print("SKIP: mouse capture requires a display")
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var mouse_motion := InputEventMouseMotion.new()
		mouse_motion.relative = Vector2(30, -20)
		player._unhandled_input(mouse_motion)
		await process_frame
		check(player.rotation.y < 0.0 and player.get_node("Camera3D").rotation.x > 0.0, "mouse motion changes view")
		player.rotation.y = 0.0
		player.get_node("Camera3D").rotation.x = 0.0
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await wait_physics(40)
	var eye_rest: Vector3 = player._eye_rest
	var idle_left := 0.0
	var idle_right := 0.0
	var idle_depth := 0.0
	var idle_height := 0.0
	var depth_crossings := 0
	var last_side := 0.0
	for frame in 132:
		await wait_physics(1)
		var shift := camera.position - eye_rest
		idle_left = minf(idle_left, shift.x)
		idle_right = maxf(idle_right, shift.x)
		idle_depth = maxf(idle_depth, absf(shift.z))
		idle_height = maxf(idle_height, absf(shift.y))
		var side := signf(shift.z)
		if last_side != 0.0 and side != last_side:
			depth_crossings += 1
		last_side = side
	check(idle_left < -0.003 and idle_right > 0.003 and idle_depth > 0.001
		and idle_height < 0.002 and depth_crossings >= 3,
		"idle head traces a small horizontal figure-eight without bobbing")
	player.rotate_y(0.7)
	camera.rotation.x = -0.4
	await wait_physics(2)
	check(absf(camera.rotation.x + 0.4) < 0.01 and camera.position.x < eye_rest.x - 0.025
		and camera.position.y < eye_rest.y - 0.015 and camera.position.z < eye_rest.z - 0.025,
		"gaze responds right away while the eyes sweep around the neck")
	await wait_physics(45)
	check(absf(camera.position.x - eye_rest.x) < 0.007 and absf(camera.rotation.x + 0.4) < 0.01
		and camera.position.z < eye_rest.z - 0.025,
		"the torso catches up while the held downwards gaze retains its pose")
	player.rotation.y = 0.0
	camera.rotation.x = 0.0
	await wait_physics(45)
	var starting_z := player.position.z
	Input.action_press("move_forward")
	await wait_physics(10)
	check(camera.position.z > eye_rest.z + 0.018, "the head trails the body on acceleration")
	await wait_physics(18)
	var walk_span := await vertical_span(camera, 32)
	check(walk_span > 0.018, "walking shifts the head with each planted foot")
	check(player.position.z < starting_z - 2.0, "forward input moves player")
	check(absf(player.velocity.z) > 3.8 and absf(player.velocity.z) < 4.2, "walking reaches walk speed")
	Input.action_release("move_forward")
	await wait_physics(10)
	check(camera.position.z < eye_rest.z - 0.015, "the body's stop carries the head briefly forward")
	player.position = Vector3(-5, 1, 10)
	player.velocity = Vector3.ZERO
	await wait_physics(10)
	Input.action_press("move_forward")
	Input.action_press("run")
	await wait_physics(30)
	check(absf(player.velocity.z) > player.run_speed - 0.25, "run input increases speed")
	Input.action_release("run")
	Input.action_release("move_forward")
	player.position = Vector3(-5, 1, 10)
	player.velocity = Vector3.ZERO
	await wait_physics(20)
	var ground_y := player.position.y
	Input.action_press("jump")
	await wait_physics(2)
	Input.action_release("jump")
	await wait_physics(4)
	check(camera.position.y < eye_rest.y - 0.022 and camera.rotation.x > 0.006,
		"the head briefly trails takeoff while the gaze lifts")
	await wait_physics(16)
	check(player.position.y > ground_y + 0.5, "jump rises above the floor")
	var jump_ticks := 22
	while not player.is_on_floor() and jump_ticks < 100:
		await wait_physics(1)
		jump_ticks += 1
	check(player.is_on_floor() and absf(player.position.y - ground_y) < 0.1, "gravity returns player to ground")
	check(jump_ticks >= 46 and jump_ticks <= 54, "flat jump lands in about 0.83 seconds")
	await wait_physics(5)
	check(camera.position.y < eye_rest.y - 0.04, "landing compresses the stance")
	await wait_physics(35)
	check(absf(camera.position.y - eye_rest.y) < 0.004 and absf(camera.rotation.x) < 0.004,
		"head motion settles after landing without continuing to bounce")
	player.position = Vector3(-12, 0.92, 10)
	player.velocity = Vector3.ZERO
	await wait_physics(16)
	Input.action_press("slide")
	Input.action_press("move_forward")
	await wait_physics(30)
	var crouch_span := await vertical_span(camera, 60)
	check(player.low_profile and camera.position.y < eye_rest.y - 0.5 and crouch_span > 0.005 and crouch_span < walk_span * 0.6,
		"creeping keeps a low camera and a softer footfall than walking")
	Input.action_release("slide")
	Input.action_release("move_forward")
	player.position = Vector3(0, 1, -16.5)
	player.velocity = Vector3.ZERO
	await wait_physics(10)
	Input.action_press("move_forward")
	await wait_physics(60)
	Input.action_release("move_forward")
	check(player.position.z > -17.5, "wall blocks forward movement")
	player.position = Vector3(2, 1, 9)
	player.velocity = Vector3.ZERO
	await wait_physics(10)
	player.get_node("Camera3D").look_at(block.global_position)
	player.interact()
	await wait_physics(5)
	check(block.linear_velocity.length() > 0.1, "interaction pushes the physics block")
	block.linear_velocity = Vector3.ZERO
	player.position = Vector3(2, 1, 14)
	player.velocity = Vector3.ZERO
	await wait_physics(10)
	player.get_node("Camera3D").look_at(block.global_position)
	player.interact()
	await wait_physics(5)
	check(block.linear_velocity.length() < 0.1, "interaction does not reach distant block")
	if failures.is_empty():
		print("All movement smoke checks passed.")
		quit(0)
	else:
		quit(1)
