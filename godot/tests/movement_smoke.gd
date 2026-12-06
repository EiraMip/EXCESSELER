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


func run_checks() -> void:
	for binding in [["move_forward", KEY_W], ["move_back", KEY_S], ["move_left", KEY_A], ["move_right", KEY_D], ["run", KEY_SHIFT], ["jump", KEY_SPACE], ["interact", KEY_E]]:
		var event := InputEventKey.new()
		event.physical_keycode = binding[1]
		check(InputMap.event_is_action(event, binding[0]), "%s key mapping" % binding[0])
	var arena: Node3D = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)
	current_scene = arena
	var player: CharacterBody3D = arena.get_node("Player")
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
	var starting_z := player.position.z
	Input.action_press("move_forward")
	await wait_physics(60)
	check(player.position.z < starting_z - 2.0, "forward input moves player")
	check(absf(player.velocity.z) > 3.8 and absf(player.velocity.z) < 4.2, "walking reaches walk speed")
	player.position = Vector3(-5, 1, 10)
	player.velocity = Vector3.ZERO
	await wait_physics(10)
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
	await wait_physics(20)
	check(player.position.y > ground_y + 0.5, "jump rises above the floor")
	await wait_physics(110)
	check(player.is_on_floor() and absf(player.position.y - ground_y) < 0.1, "gravity returns player to ground")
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
