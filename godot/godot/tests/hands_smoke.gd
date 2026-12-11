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
	_check(not _shown(left) and not _shown(right), "idle hands rest out of view")
	Input.action_press("move_forward")
	await _wait(25)
	_check(rig.motion_state == Rig.MotionState.WALK and _shown(left) and _shown(right),
		"walking reveals both hands")
	var walk := await _measure_swing(left, right)
	_check(walk.magnitude < 0.002 and walk.crop_safe,
		"walking has no alternating hand stroke and keeps cut edges outside the frame")
	Input.action_press("run")
	await _wait(30)
	_check(rig.motion_state == Rig.MotionState.RUN and _shown(left) and _shown(right),
		"running reveals both hands")
	var run := await _measure_swing(left, right)
	_check(run.magnitude < 0.002 and run.crop_safe,
		"running has no alternating hand stroke and keeps cut edges outside the frame")
	Input.action_release("run")
	Input.action_release("move_forward")
	await _wait(25)
	Input.action_press("slide")
	await _wait(20)
	var viewport := camera.get_viewport().get_visible_rect()
	var framed := true
	for hand in [left, right]:
		var tip := camera.unproject_position(hand.get_node("GripAnchor").global_position) / viewport.size
		framed = framed and tip.y > 0.69 and tip.y < 0.91 and absf(tip.x - 0.5) > 0.29 and absf(tip.x - 0.5) < 0.49
	_check(rig.motion_state == Rig.MotionState.CROUCH and framed and _shown(left) and _shown(right),
		"crouch brings both hands into the lower corners")
	var crouch_art := left.get_node("Artwork") as MeshInstance3D
	var material := crouch_art.material_override as ShaderMaterial
	var changes: Array[int] = []
	var previous: Texture2D = material.get_shader_parameter("artwork")
	for tick in 150:
		await process_frame
		var texture: Texture2D = material.get_shader_parameter("artwork")
		if texture != previous:
			changes.append(tick)
			previous = texture
	var one_second := changes.size() >= 2
	for i in range(1, changes.size()):
		one_second = one_second and absi(changes[i] - changes[i - 1] - 60) <= 1
	_check(one_second, "visible hand drawings switch once per second")
	var right_material := (right.get_node("Artwork") as MeshInstance3D).material_override as ShaderMaterial
	var baseline_y := left.position.y
	body.hand_fatigue[0] = body.hand_recovery_time
	await _wait(4)
	_check(material.get_shader_parameter("fatigue_active") and not right_material.get_shader_parameter("fatigue_active")
		and material.get_shader_parameter("mirrored") and not right_material.get_shader_parameter("mirrored")
		and absf(left.position.y - baseline_y) < 0.04, "fatigue marks affect only the tired mirrored hand without lowering it")
	_check(material.get_shader_parameter("fatigue_art") == Rig.FATIGUE_FRAMES[0], "fatigue starts at its first drawing")
	body.hand_fatigue[0] = body.hand_recovery_time - 1.1
	await _wait(2)
	_check(material.get_shader_parameter("fatigue_art") == Rig.FATIGUE_FRAMES[1], "fatigue changes to its second drawing")
	body.hand_fatigue[0] = body.hand_recovery_time - 2.1
	await _wait(2)
	_check(material.get_shader_parameter("fatigue_art") == Rig.FATIGUE_FRAMES[2], "fatigue changes to its third drawing")
	body.hand_fatigue[0] = 0.0
	body.hand_fatigue[1] = body.hand_recovery_time
	await _wait(2)
	_check(not material.get_shader_parameter("fatigue_active") and right_material.get_shader_parameter("fatigue_active"), "recovery clears marks and the other hand can tire independently")
	body.hand_fatigue[1] = 0.0
	var crisp: float = material.get_shader_parameter("defocus")
	Input.action_release("slide")
	await _wait(28)
	_check(not _shown(left) and not _shown(right), "standing lowers the hands again")
	body.position.y += 3.0
	await _wait(4)
	Input.action_press("slide")
	await _wait(10)
	var roll_art := left.get_node("RollArtwork") as MeshInstance3D
	var roll_material := roll_art.material_override as ShaderMaterial
	var roll_texture: Texture2D = roll_material.get_shader_parameter("artwork")
	var blur: float = roll_material.get_shader_parameter("defocus")
	_check(rig.motion_state == Rig.MotionState.AIR_TUCK and roll_art.visible and not crouch_art.visible
		and roll_texture.resource_path.get_file().begins_with("handuprun"), "air roll uses the second hand drawing set")
	_check(blur > crisp + 0.25, "close roll hands receive stronger optical defocus")
	Input.action_release("slide")
	await _wait(100)
	# Use a straight runway away from the arena walls for above-sprint speeds.
	var runway := StaticBody3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(6, 1, 140)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	runway.position = Vector3(100, -0.5, 0)
	runway.add_child(collision)
	arena.add_child(runway)
	var sprint_sample := await _sample_speed(body, 9.0)
	var fast_sample := await _sample_speed(body, 35.0)
	_check(fast_sample.speed > 24.0 and fast_sample.phase < sprint_sample.phase * 0.84,
		"high-speed steps use a slower shared phase on the runway")
	_check(fast_sample.hand_difference < 0.002, "high speed does not reintroduce alternating hand swings")
	_check(fast_sample.camera_x > 0.05 and fast_sample.camera_y > 0.045,
		"long strides produce visible lateral sway and vertical footfall")
	quit(1 if failures else 0)


func _measure_swing(left: Node3D, right: Node3D) -> Dictionary:
	var camera := left.get_parent().get_parent() as Camera3D
	var result := {"magnitude": 0.0, "crop_safe": true}
	for i in 72:
		await process_frame
		var difference := maxf(absf(left.position.y - right.position.y), absf(left.position.z - right.position.z))
		result.magnitude = maxf(result.magnitude, maxf(difference, absf(left.rotation.x - right.rotation.x)))
		var frame := camera.get_viewport().get_visible_rect()
		for hand in [left, right]:
			var side := -1.0 if hand == left else 1.0
			var artwork := hand.get_node("Artwork") as MeshInstance3D
			var mesh := artwork.mesh as QuadMesh
			for y in [-0.5, 0.5]:
				var edge := camera.unproject_position(artwork.to_global(Vector3(side * mesh.size.x * 0.5, y * mesh.size.y, 0)))
				result.crop_safe = result.crop_safe and (edge.x < frame.position.x if side < 0.0 else edge.x >= frame.end.x)
	return result


func _sample_speed(body: CharacterBody3D, entry: float) -> Dictionary:
	body.position = Vector3(100, 0.92, 50)
	body.velocity = Vector3.ZERO
	await _wait(20)
	Input.action_press("move_forward")
	Input.action_press("run")
	body.velocity.z = -entry
	await _wait(10)
	var camera := body.get_node("Camera3D") as Camera3D
	var phase: float = body.gait_phase
	var amount := 0.0
	var min_x := INF
	var max_x := -INF
	var min_y := INF
	var max_y := -INF
	var rig: Node = camera.get_node("FirstPersonHands")
	var left: Node3D = rig.get_node("LeftHand")
	var right: Node3D = rig.get_node("RightHand")
	var hand_difference := 0.0
	for frame in 36:
		await process_frame
		amount += fposmod(body.gait_phase - phase, TAU)
		phase = body.gait_phase
		min_x = minf(min_x, camera.position.x)
		max_x = maxf(max_x, camera.position.x)
		min_y = minf(min_y, camera.position.y)
		max_y = maxf(max_y, camera.position.y)
		hand_difference = maxf(hand_difference, maxf(absf(left.position.y - right.position.y), absf(left.position.z - right.position.z)))
	Input.action_release("run")
	Input.action_release("move_forward")
	return {"phase": amount, "speed": -body.velocity.z, "camera_x": max_x - min_x, "camera_y": max_y - min_y, "hand_difference": hand_difference}


func _shown(hand: Node3D) -> bool:
	return hand.get_node("Artwork").visible or hand.get_node("RollArtwork").visible
