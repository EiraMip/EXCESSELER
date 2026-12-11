extends SceneTree

const Stage := preload("res://scenes/exploration.tscn")
var failures := 0
var body
var overlay
var world
var camera: Camera3D


func _initialize() -> void:
	call_deferred("_run")


func _wait(frames: int) -> void:
	for frame in frames:
		await process_frame


func _check(result: bool, label: String) -> void:
	print("PASS: " if result else "FAIL: ", label)
	if not result:
		failures += 1


func _place(point: Vector3) -> void:
	for action in ["slide", "run", "move_forward", "jump", "move_left", "move_right"]:
		Input.action_release(action)
	body.position = point
	body.rotation.y = 0.0
	body.velocity = Vector3.ZERO
	await _wait(20)


func _press(action: String, frames: int) -> void:
	Input.action_press(action)
	await _wait(frames)
	Input.action_release(action)


func _run() -> void:
	var scene := Stage.instantiate()
	root.add_child(scene)
	body = scene.get_node("Player")
	overlay = scene.get_node("HUD/RunOverlay")
	camera = body.get_node("Camera3D")
	var base_fov := camera.fov
	world = scene.get_node("World")
	await _wait(24)
	_check(body.is_on_floor() and body.position.y > 1.38 and world._layouts[Vector2i.ZERO].fixed_floor, "spawn stands on deterministic platform")
	await _place(Vector3(-12, 0.91, 13))
	var ctrl := InputEventKey.new()
	ctrl.physical_keycode = KEY_CTRL
	_check(InputMap.event_is_action(ctrl, "slide"), "Ctrl maps to slide")
	Input.action_press("move_forward")
	Input.action_press("run")
	await _wait(12)
	_check(-body.velocity.z < body.run_speed - 1.0 and -body.velocity.z > 1.0, "run accelerates gradually")
	await _wait(26)
	_check(camera.fov > base_fov + 4.0 and camera.fov < base_fov + body.sprint_fov_increase + 0.1, "sprint widens FOV smoothly")
	_check(overlay.star_intensity < 0.01 and overlay.vignette_intensity > 0.0, "ordinary sprint shows the speed vignette without stars")
	var expected: int = int(overlay._art_time)
	_check(overlay._stars.texture == overlay.STARS[expected % 3] and overlay._vignette.texture == overlay.VIGNETTES[expected % 2], "star and vignette drawings follow their one-second frames")
	var entry_speed: float = -body.velocity.z
	_check(entry_speed > 8.8, "sprint reaches 9 m/s promptly")
	Input.action_press("jump")
	await _wait(2)
	Input.action_release("jump")
	Input.action_release("run")
	Input.action_release("move_forward")
	await _wait(20)
	_check(not body.is_on_floor() and -body.velocity.z >= entry_speed - 0.12, "jump retains sprint momentum without input")
	for tick in 65:
		if body.is_on_floor():
			break
		await _wait(1)
	_check(body.is_on_floor() and -body.velocity.z > 6.0, "released sprint retains momentum at touchdown")
	body.velocity.z = -9.99
	Input.action_press("move_back")
	await _wait(2)
	_check(not body.braking and body.brake_cooldown_left == 0.0, "S just below 10 m/s does not turn on the foot brake or cooldown")
	await _wait(85)
	_check(body.is_on_floor() and body.velocity.z > 3.8 and body.velocity.z <= body.walk_speed + 0.1, "S below the threshold remains ordinary backward movement")
	Input.action_release("move_back")
	_check(absf(camera.fov - base_fov) < 0.15, "FOV returns after sprint")

	await _place(Vector3(-12, 0.91, 13))
	Input.action_press("move_forward")
	Input.action_press("run")
	for beat in 6:
		await _press("move_left" if beat % 2 == 0 else "move_right", 2)
		await _wait(12)
	_check(body.rhythm_bonus > 0.6 and -body.velocity.z > body.run_speed and absf(body.velocity.x) < 1.4, "alternating taps add mainly forward momentum")
	for beat in 6:
		await _press("move_left", 2)
		await _wait(12)
	_check(body.rhythm_bonus < 0.05, "repeated same-side taps do not maintain the rhythm bonus")

	await _place(Vector3(-12, 0.91, 13))
	Input.action_press("slide")
	Input.action_press("move_forward")
	await _wait(21)
	_check(body.low_profile and not body.sliding and absf(body.velocity.z + body.crouch_speed) < 0.15 and camera.position.y < 0.15, "Ctrl without sprint crouches and creeps")
	Input.action_release("slide")
	Input.action_release("move_forward")
	await _wait(20)
	_check(not body.low_profile, "releasing Ctrl stands up in open space")
	await _press("jump", 3)
	await _press("slide", 2)
	_check(body.air_rolling and body.sliding and body.low_profile and not body.is_on_floor(), "Ctrl starts the airborne roll")
	_check(overlay.star_intensity > 0.01, "the real airborne roll activates stars")
	var carried_roll := 0
	for frame_index in 105:
		await process_frame
		if body.is_on_floor() and body.sliding:
			carried_roll += 1
	_check(carried_roll >= 8 and not body.sliding and not body.low_profile and not body.air_rolling, "air roll follows through and then clears")

	# Slide straight into the lintel with the camera facing travel.
	await _place(Vector3(-7, 0.91, 9))
	Input.action_press("move_forward")
	Input.action_press("run")
	await _wait(30)
	Input.action_press("slide")
	await _wait(40)
	Input.action_release("slide")
	await _wait(4)
	_check(body.position.z < 1.7 and body.position.z > -2.0 and body.low_profile, "slide moves beneath the lintel and blocks standing")
	await _wait(70)
	_check(body.position.z < -2.6 and not body.low_profile, "player can stand after leaving low clearance")

	await _place(Vector3(7, 4.72, 2))
	body.velocity.z = -11.0
	Input.action_press("run")
	Input.action_press("slide")
	await _wait(40)
	_check(body.position.y < 4.4 and -body.velocity.z > 10.65 and body.low_profile, "downhill slide accelerates using the actual floor normal")
	_check(overlay.vignette_intensity > 0.02, "downhill speed strengthens the vignette")
	var hands := camera.get_node("FirstPersonHands")
	camera.rotation.x = 1.48
	body.rotation.y = 0.65
	await _wait(4)
	var frame := camera.get_viewport().get_visible_rect()
	var edges_hidden := true
	for entry in [[hands.get_node("LeftHand"), -1.0], [hands.get_node("RightHand"), 1.0]]:
		var hand: Node3D = entry[0]
		var side: float = entry[1]
		var art := hand.get_node("Artwork") as MeshInstance3D
		var mesh := art.mesh as QuadMesh
		for v in [-0.5, 0.5]:
			var edge := camera.unproject_position(art.to_global(Vector3(side * mesh.size.x * 0.5, v * mesh.size.y, 0)))
			edges_hidden = edges_hidden and (edge.x <= frame.position.x if side < 0.0 else edge.x >= frame.end.x)
	_check(edges_hidden, "both cropped outer edges stay offscreen while moving and turning")

	var ramp: Dictionary = {}
	var ramp_origin := Vector3.ZERO
	world.set_physics_process(false)
	for cell in world._active:
		if Vector2(cell).length() > 2.0:
			continue
		for piece in world._layouts[cell].pieces():
			if piece.get("ramp", false):
				ramp = piece
				ramp_origin = world._active[cell].position + piece.position
				break
		if not ramp.is_empty():
			break
	_check(not ramp.is_empty(), "deterministic world seed produces a nearby ramp")
	if not ramp.is_empty():
		var outward := Vector3.BACK.rotated(Vector3.UP, ramp.yaw)
		var entry: Vector3 = ramp_origin + outward * ramp.size.z * 0.5
		await _place(entry + outward * 8.45 + Vector3.UP * 0.91)
		camera.rotation.x = 0.0
		body.rotation.y = ramp.yaw
		body.velocity = -outward * 7.0
		Input.action_press("run")
		Input.action_press("move_forward")
		await _press("jump", 2)
		var entered := false
		var landed_on_deck := false
		for frame_index in 108:
			await process_frame
			var along: float = (body.position - entry).dot(outward)
			landed_on_deck = landed_on_deck or (body.is_on_floor() and along > 0.2 and along < 4.8 and body.position.y > 1.95)
			entered = entered or ((body.position - entry).dot(outward) < -0.65 and body.position.y > 1.15)
		_check(landed_on_deck, "jump from the floor lands on the new approach platform")
		_check(entered, "jump clears a generated opening and enters its descending ramp")
	quit(1 if failures else 0)
