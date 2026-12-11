extends SceneTree

var player: CharacterBody3D
var faults := 0


func _initialize() -> void:
	call_deferred("_run")


func frames(count: int) -> void:
	for i in count:
		await process_frame


func check(ok: bool, label: String) -> void:
	print("PASS: " if ok else "FAIL: ", label)
	if not ok:
		faults += 1


func _run() -> void:
	var arena := preload("res://scenes/test_arena.tscn").instantiate()
	root.add_child(arena)
	player = arena.get_node("Player")
	await frames(30)
	for yaw in [0.0, 0.8]:
		for pitch in [0.0, 1.48, -1.48]:
			for action in ["move_left", "move_right"]:
				for key in ["move_forward", "move_back", "move_right", "move_left", "run", "slide"]:
					Input.action_release(key)
				player.global_position = Vector3(-5, 1.0, 12)
				player.velocity = Vector3.ZERO
				player.rotation.y = yaw
				player.camera.rotation.x = pitch
				await frames(40)
				var origin := player.global_position
				var eye: Vector3 = player.camera.global_position
				if pitch > 1.0:
					check(player.camera.position.z - player._eye_rest.z < 0.045,
						"looking up does not place the camera far behind the player")
				Input.action_press(action)
				await frames(25)
				var displacement := (player.global_position - origin).rotated(Vector3.UP, -yaw)
				var camera_displacement: Vector3 = (player.camera.global_position - eye).rotated(Vector3.UP, -yaw)
				var direction := -1.0 if action == "move_left" else 1.0
				check(direction * displacement.x > 1.2 and absf(displacement.z) < 0.005 and absf(camera_displacement.z) < 0.045,
					"%s with pitch %.2f and yaw %.2f moves sideways without backward drift" % [action, pitch, yaw])
	for key in ["move_right", "move_left"]:
		Input.action_release(key)
	var level := sample_head_bob(0.0)
	var upward := sample_head_bob(1.48)
	check(upward < level * 0.55 and upward > level * 0.25,
		"vertical view stabilizes head bob during sideways movement")
	quit(1 if faults else 0)


func sample_head_bob(pitch: float) -> float:
	var head = preload("res://scripts/movement/head_motion.gd").new()
	head.reset(0.0)
	head.sample_support(true, false, 0.0)
	var lo := INF
	var hi := -INF
	for i in 120:
		var delta := 1.0 / 60.0
		head.sample_travel(Vector3(4, 0, 0), delta)
		head.update(delta, 0.0, pitch, i * 0.15, 0.4, 0.0, 0.0, 0.0)
		if i > 30:
			lo = minf(lo, head.offset.y)
			hi = maxf(hi, head.offset.y)
	return hi - lo
