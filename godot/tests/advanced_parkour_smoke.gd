extends SceneTree

const Stage := preload("res://scenes/exploration.tscn")
const Player := preload("res://scripts/player.gd")
var player: Player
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


func start_at(pos: Vector3) -> void:
	for a in ["run", "slide", "jump", "move_forward", "move_back", "move_right", "move_left"]:
		Input.action_release(a)
	player.global_position = pos
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	await frames(24)


func sprint(count: int) -> void:
	Input.action_press("move_forward")
	Input.action_press("run")
	await frames(count)


func _run() -> void:
	var scene := Stage.instantiate()
	root.add_child(scene)
	player = scene.get_node("Player")
	var rig := player.camera.get_node("FirstPersonHands")
	await frames(20)
	await start_at(Vector3(-12, 0.91, 3))
	Input.action_press("move_back")
	Input.action_press("run")
	await frames(35)
	check(absf(player.velocity.length() - player.walk_speed) < 0.1 and not player.running_feedback, "S + Shift from rest is a backward walk")
	Input.action_press("move_right")
	await frames(16)
	check(player.velocity.length() <= player.walk_speed + 0.1 and not player.running_feedback, "diagonal backward input also cannot sprint")
	await start_at(Vector3(-12, 0.91, 14))
	await sprint(39)
	var hud := scene.get_node("HUD")
	# Keep Shift held but release W so a full slow turn stays above the sprint threshold.
	Input.action_release("move_forward")
	var slow_armed := false
	for step in 106:
		player.rotate_y(TAU / 106.0)
		await frames(1)
		slow_armed = slow_armed or player.push_ready
	check(not slow_armed and -player.velocity.z > 7.0, "slow 360 cannot arm a dash while travelling at sprint speed")

	await start_at(Vector3(-12, 0.91, 14))
	await sprint(39)
	Input.action_release("move_forward")
	Input.action_release("run")
	for step in 52:
		player.rotate_y(deg_to_rad(120.0 / 52.0))
		await frames(1)
	player.rotate_y(deg_to_rad(16.0))
	await frames(2)
	check(not player.push_ready and hud.cross.scale == Vector2.ONE, "a quick nudge after a slow turn does not open the dash cue")
	Input.action_press("run")
	await frames(2)
	check(not player.braking and is_zero_approx(player.brake_cooldown_left), "Shift after a slow turn does not brake")

	await start_at(Vector3(-12, 0.91, 14))
	await sprint(39)
	var tank := player.stamina
	Input.action_release("run")
	Input.action_release("move_forward")
	await frames(20)
	check(-player.velocity.z > 8.1 and player.running_feedback, "release Shift and W: sprint coasts with slow speed loss")
	# Turn continuously through opposite, finish a full circle, then tap Shift.
	for step in 12:
		player.rotate_y(PI / 6.0)
		await frames(1)
		if step == 5:
			check(player.push_ready and not player.braking and player._turn_stopping and -player.velocity.z > 0.5, "fast reversal still arms a dash during the turn stop")
	check(player.push_ready and hud.cross.scale.x > 1.5 and hud.log_label.text.contains("Рывок готов"), "full 360 retains the dash cue")
	Input.action_press("run")
	await frames(2)
	check(player.brake_cooldown_left > 1.94 and hud.brake_indicator.text.contains("2.0"), "accepted dash brake starts a visible two-second cooldown")
	check(player.braking and player.velocity.length() > 0.1 and player.stamina == tank, "Shift starts physical braking before spending stamina")
	var stopped := false
	var launched := false
	for tick in 35:
		await frames(1)
		if Vector2(player.velocity.x, player.velocity.z).length() < 0.001:
			stopped = true
		if stopped and -player.velocity.z >= player.dash_speed - 0.1:
			launched = true
			break
	check(launched and not player.braking, "one stopped tick precedes launch in the selected direction")
	check(is_equal_approx(player.stamina, tank - player.brake_push_cost) and hud.log_label.text.contains("Рывок") and hud.cross.scale == Vector2.ONE, "dash consumes one cost and clears cue")
	check("Рывок" in hud.history[0] or "Рывок" in hud.history[1], "dash execution appears in debug history")
	Input.action_press("jump")
	await frames(2)
	check(not player.is_on_floor() and -player.velocity.z > 9.0, "dash flows into jump with momentum")

	await start_at(Vector3(-12, 0.91, 14))
	await sprint(39)
	Input.action_press("slide")
	await frames(4)
	check(player.sliding and not player.braking, "Ctrl still slides")
	Input.action_release("slide")
	Input.action_release("move_forward")
	player.rotate_y(PI)
	await frames(3)
	check(player.brake_cooldown_left > 0.1 and not player.push_ready, "direction change cannot bypass dash brake cooldown")
	Input.action_press("move_back")
	await frames(2)
	check(not player.braking, "S cannot start another brake on cooldown")
	Input.action_release("move_back")
	await frames(ceili(player.brake_cooldown_left * 60.0) + 1)
	check(is_zero_approx(player.brake_cooldown_left) and hud.brake_indicator.text.contains("ГОТОВ"), "indicator returns to ready at two seconds")
	Input.action_release("run")
	Input.action_press("move_back")
	await frames(8)
	check(player.braking and player.push_ready and rig.get_node("BrakeLeg").visible and rig.get_node("LeftHand").position.y > rig.left_rest.y + 0.03 and rig.get_node("RightHand").position.y > rig.right_rest.y + 0.03, "S raises both hands, braces foot and reduces speed")
	await frames(80)
	check(player.velocity.length() < 0.01 and not player.push_ready and hud.cross.scale == Vector2.ONE, "S stops without reversing; no post-stop dash")
	Input.action_release("move_back")
	var key := InputEventKey.new()
	key.keycode = KEY_F3
	key.pressed = true
	Input.parse_input_event(key)
	await frames(3)
	check(not hud.panel.visible, "F3 hides the panel")
	key.pressed = false
	Input.parse_input_event(key)
	await frames(2)
	key.pressed = true
	Input.parse_input_event(key)
	await frames(3)
	check(hud.panel.visible, "F3 restores the panel")

	# Compare identical steering input across two real grounded speeds.
	var turn_angles: Array[float] = []
	for entry_speed in [6.0, 12.0]:
		await start_at(Vector3(-12, 0.91, 14))
		player.velocity = Vector3.FORWARD * entry_speed
		player.rotate_y(-PI / 2.0)
		await sprint(3)
		turn_angles.append(absf(Vector2(0, -1).angle_to(Vector2(player.velocity.x, player.velocity.z))))
	check(turn_angles[1] < turn_angles[0] and turn_angles[1] > 0.02, "increasing sprint speed widens the turning arc without locking steering")

	# Bank right and left while attempting to steer, then return to level.
	for side in [-1.0, 1.0]:
		await start_at(Vector3(-12, 0.91, 14))
		await sprint(39)
		player.rotate_y(side * 0.75)
		await frames(8)
		check(player.camera.rotation.z * side > 0.01 and absf(player.camera.rotation.z) <= deg_to_rad(player.turn_bank_degrees), "turn banks toward intended side within cap")
	await start_at(Vector3(-12, 0.91, 14))
	check(absf(player.camera.rotation.z) < 0.006, "bank settles at rest")
	await sprint(39)
	player.stamina = 1.0
	player.rotate_y(PI)
	Input.action_release("run")
	await frames(7)
	Input.action_press("run")
	await frames(2)
	check(not player.braking and not player.push_ready and hud.cross.scale == Vector2.ONE and player.stamina < player.brake_push_cost, "unaffordable dash cannot brake or launch")
	await start_at(Vector3(-12, 0.91, 14))
	await frames(360)
	check(is_equal_approx(player.stamina, player.stamina_max), "grounded recovery refills without exceeding capacity")

	# Compare pre-contact speed with an early kick after visible contact drag.
	await start_at(Vector3(10.6, 0.92, 6.0))
	await sprint(32)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	var approach := Vector2(player.velocity.x, player.velocity.z).length()
	Input.action_press("move_left")
	await frames(13)
	check(player.wall.active and player.wall.elapsed < player.hang_duration and Vector2(player.velocity.x, player.velocity.z).length() < approach - 1.0, "hang visibly slows the body without spending banked entry speed")
	Input.action_press("jump")
	await frames(2)
	var kick := Vector2(player.velocity.x, player.velocity.z)
	check(absf(kick.length() - (approach + player.wall_jump_outward)) < 0.3 and kick.x > 2.0 and kick.y < 0.0, "early wall kick adds impulse to original speed and aims away and along wall")
	Input.action_release("move_left")
	Input.action_release("jump")
	var landed := false
	for tick in 100:
		await frames(1)
		if player.is_on_floor():
			landed = true
			break
	check(landed and Vector2(player.velocity.x, player.velocity.z).length() > player.run_speed + 1.0, "running landing retains wall kick momentum")

	# Right face: approach at sprint speed, jump, then hold diagonally into it.
	await start_at(Vector3(10.6, 0.92, 6.0))
	await sprint(32)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	Input.action_press("move_left")
	await frames(3)
	check(player.wall.active and player.wall.side == -1 and player.velocity.z < -5.5, "left-hand catch carries tangential sprint momentum")
	tank = player.stamina
	var catch_pos := player.position
	await frames(13)
	check(absf(tank - player.stamina - 13.0 / 60.0 * player.wall_drain_per_second) < 0.1, "wall hold drains stamina per second")
	check(player.wall.active and player.position.z < catch_pos.z - 0.55 and absf(player.position.y - catch_pos.y) < 0.18 and absf(player.velocity.z) < 6.0, "wall contact travels along face, slows and holds height")
	check(rig.get_node("LeftHand").position.y < rig.get_node("RightHand").position.y - 0.045, "only the contacting hand reaches toward the measured grip")
	await frames(30)
	check(player.wall.active and player.velocity.y < -0.2 and player.velocity.y >= -player.descent_limit, "hang blends into limited descent")
	Input.action_press("jump")
	await frames(2)
	check(not player.wall.active and player.velocity.x > 4 and player.velocity.y > 4 and Vector2(player.velocity.x, player.velocity.z).length() < player.run_speed, "late wall jump uses remaining speed plus outward impulse, without restoring entry speed")
	await frames(4)
	check(not player.wall.active, "holding toward the wall does not instantly catch it again")

	# Opposite face: descend the actual training ramp, jump out of a slide,
	# press toward the wall and release while still carrying tangent speed.
	await start_at(Vector3(8.7, 4.55, 0))
	await sprint(25)
	Input.action_press("slide")
	var slope_entry := absf(player.velocity.z)
	await frames(12)
	check(player.sliding and not player.braking and absf(player.velocity.z) > slope_entry, "gravity builds speed on the training slope")
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	Input.action_release("slide")
	var carried := -player.velocity.z
	check(not player.is_on_floor() and player.velocity.y > 0 and carried >= slope_entry, "jump exits slide with slope momentum")
	Input.action_press("move_right")
	await frames(5)
	check(player.wall.active and player.wall.side == 1 and -player.velocity.z > 2.0, "air control from slope jump catches opposite wall")
	Input.action_release("move_right")
	var release_speed := -player.velocity.z
	await frames(4)
	check(not player.wall.active and not player.is_on_floor() and -player.velocity.z >= release_speed - 0.15, "release resumes free air movement with remaining speed")

	await start_at(Vector3(10.6, 0.92, 6.0))
	await sprint(32)
	Input.action_press("jump")
	await frames(3)
	Input.action_release("jump")
	player.stamina = player.wall_drain_per_second * 0.10
	Input.action_press("move_left")
	await frames(2)
	check(player.wall.active, "low stamina still permits a short wall hold")
	await frames(10)
	check(not player.wall.active and is_zero_approx(player.stamina) and player.velocity.y < 0.0, "empty stamina releases the wall with no midair refill")

	await start_at(Vector3(10.22, 0.92, 1.4))
	player.position.y = 4.0
	Input.action_press("move_left")
	await frames(12)
	check(not player.wall.active and player.velocity.y < 0, "falling without a jump cannot catch a wall")
	quit(1 if faults else 0)
