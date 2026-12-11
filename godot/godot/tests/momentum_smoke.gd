extends SceneTree

const Hands := preload("res://scripts/hands/first_person_hands.gd")

var player
var hud
var failures := 0
var rolls := 0
var kicks := 0
var final_steps := 0


func _initialize() -> void:
	call_deferred("_run")


func frames(count: int) -> void:
	for i in count:
		await process_frame


func check(ok: bool, label: String) -> void:
	print("PASS: " if ok else "FAIL: ", label)
	if not ok:
		failures += 1


func place(at: Vector3) -> void:
	for action in ["run", "slide", "move_forward", "move_left", "move_right", "jump"]:
		Input.action_release(action)
	player.position = at
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	await frames(20)


func land() -> void:
	for i in 180:
		if player.is_on_floor():
			return
		await frames(1)


func _run() -> void:
	var scene = load("res://scenes/exploration.tscn").instantiate()
	root.add_child(scene)
	player = scene.get_node("Player")
	hud = scene.get_node("HUD")
	player.maneuver.connect(func(event):
		if event == &"landing_roll": rolls += 1
		if event == &"wall_jump": kicks += 1
		if event == &"coast_stop": final_steps += 1)
	await place(Vector3(-12, 0.92, 14))
	Input.action_press("jump")
	await frames(5)
	Input.action_release("jump")
	await frames(57)
	Input.action_press("slide")
	await land()
	await frames(10)
	check(rolls == 0, "ordinary jump never earns the landing speed bonus")

	await place(Vector3(-12, 0.92, 14))
	player.position.y = 13.0
	await frames(2)
	player.velocity.z = -5.0
	await frames(28)
	check(-player.velocity.z < 5.0 and -player.velocity.z > 4.9, "airborne momentum fades very slowly")
	for i in 120:
		if player.position.y < 2.0:
			break
		await frames(1)
	Input.action_press("slide")
	var rig: Hands = player.camera.get_node("FirstPersonHands")
	await frames(2)
	check(not player.is_on_floor() and rig.motion_state == Hands.MotionState.AIR_TUCK and player.air_rolling, "airborne roll tucks without starting the landing sweep")
	await land()
	check(rolls == 1 and -player.velocity.z > 6.3 and player.sliding, "timed Ctrl on a long drop starts a roll and adds speed")
	await frames(2)
	check(rig.motion_state == Hands.MotionState.ROLL and rig._roll_elapsed <= 0.05, "buffered roll animation starts on ground contact")
	await frames(16)
	check(rolls == 1, "holding Ctrl never repeats the bonus")

	await place(Vector3(-12, 0.92, 14))
	player.position.y = 13.0
	await frames(2)
	await land()
	check(rolls == 1, "long landing alone awards no bonus")
	Input.action_press("slide")
	await frames(2)
	check(rolls == 2, "Ctrl immediately after a long landing still rolls")
	check(rig.motion_state == Hands.MotionState.ROLL, "late landing roll starts its own hand animation")

	await place(Vector3(-12, 0.92, 14))
	player.position.y = 13.0
	await frames(2)
	player.velocity.z = -60.0
	await frames(3)
	check(-player.velocity.z <= 45.0 and -player.velocity.z > 44.8, "horizontal speed is capped at 45 m/s")

	# Ride off the training island without pressing jump, as at a ramp lip.
	await place(Vector3(-1.1, 3.13, -11.4))
	player.rotation.y = PI
	player.velocity.z = 8.0
	Input.action_press("slide")
	var took_off := false
	var landed_sliding := false
	var stayed_low := true
	for tick in 100:
		await frames(1)
		if not player.is_on_floor():
			took_off = true
			stayed_low = stayed_low and player.sliding and player.low_profile and player.velocity.z > 7.0
		elif took_off:
			landed_sliding = player.sliding and player.low_profile
			break
	check(took_off and stayed_low and landed_sliding, "held slide keeps posture and momentum off a ledge through touchdown")
	Input.action_release("slide")

	var ordinary_fall := 0.0
	for fast_fall in [false, true]:
		await place(Vector3(-12, 0.92, 14))
		await frames(30)
		var base_fov := float(player.camera.fov)
		player.position.y = 24.0
		await frames(4)
		if fast_fall:
			Input.action_press("slide")
		await frames(16)
		var early_fov := float(player.camera.fov)
		await frames(28)
		check(not player.is_on_floor() and player.camera.fov > early_fov + 1.0 and early_fov >= base_fov, "FOV grows with free-fall speed")
		if fast_fall:
			check(-player.velocity.y > ordinary_fall * 1.35, "held Ctrl accelerates downward movement")
		else:
			ordinary_fall = -player.velocity.y
		await land()
		Input.action_release("slide")
		await frames(55)
		check(absf(player.camera.fov - base_fov) < 0.1, "landing restores the base FOV")

	await place(Vector3(-12, 0.92, 14))
	player.velocity.z = -18.0
	await frames(12)
	check(-player.velocity.z > 16.55 and -player.velocity.z < 16.95, "released high-speed coast loses speed more slowly above 14 m/s")

	var drag_samples: Array[float] = []
	for seed_speed in [16.0, 32.0]:
		await place(Vector3(-12, 0.92, 14))
		player.velocity.z = -seed_speed
		await frames(9)
		drag_samples.append(seed_speed + player.velocity.z)
	check(drag_samples[1] > 3.3 * drag_samples[0] and drag_samples[1] < 4.7 * drag_samples[0], "doubling coast speed roughly quadruples decay")

	var threshold_losses: Array[float] = []
	for seed_speed in [14.9, 13.9]:
		await place(Vector3(-12, 0.92, 14))
		player.velocity.z = -seed_speed
		await frames(5)
		threshold_losses.append(seed_speed + player.velocity.z)
	check(threshold_losses[0] > 0.25, "release starts slowing immediately while still above 14 m/s")
	check(threshold_losses[1] > threshold_losses[0] * 4.0, "strong braking starts below the single 14 m/s threshold")

	var losses: Array[float] = []
	for hold_shift in [true, false]:
		await place(Vector3(-12, 0.92, 14))
		player.velocity.z = -12.0
		Input.action_press("move_forward")
		if hold_shift:
			Input.action_press("run")
		await frames(12)
		losses.append(12.0 + player.velocity.z)
	check(losses[1] > losses[0] * 1.35, "releasing Shift sheds excess speed faster than keeping it held")

	for seed_speed in [9.5, 18.0]:
		var sprint_losses: Array[float] = []
		for with_direction in [false, true]:
			await place(Vector3(-12, 0.92, 14))
			player.velocity.z = -seed_speed
			Input.action_press("run")
			if with_direction:
				Input.action_press("move_forward")
			await frames(10)
			sprint_losses.append(seed_speed + player.velocity.z)
		check(sprint_losses[1] > 0.0 and sprint_losses[1] < sprint_losses[0] * 0.63 and -player.velocity.z > 9.0,
			"active sprint retains excess momentum better than Shift alone at %s m/s" % seed_speed)

	for entry_speed in [9.0, 18.0]:
		var samples: Array[float] = []
		for keep_shift in [false, true]:
			await place(Vector3(-12, 0.92, 14))
			Input.action_press("run")
			Input.action_press("move_forward")
			await frames(38)
			player.velocity.z = -entry_speed
			Input.action_release("move_forward")
			if not keep_shift:
				Input.action_release("run")
			await frames(12)
			samples.append(-player.velocity.z)
			if entry_speed == 9.0:
				check(player.velocity.length() < 0.05, "releasing W at sprint speed stops within 0.2 s (keep Shift: %s)" % keep_shift)
		check(absf(samples[0] - samples[1]) < 0.1, "Shift alone uses the same no-direction braking at %s m/s" % entry_speed)

	var turns: Array[float] = []
	for seed_speed in [8.0, 16.0, 25.0, 32.0]:
		await place(Vector3(-12, 0.92, 14))
		player.velocity.z = -seed_speed
		player.rotate_y(-PI / 2)
		Input.action_press("run")
		Input.action_press("move_forward")
		await frames(2)
		turns.append(absf(Vector2(0, -1).angle_to(Vector2(player.velocity.x, player.velocity.z))))
	check(turns[0] > turns[1] and turns[1] > turns[2] and absf(turns[2] - turns[3]) < 0.008, "turn resistance ramps from 7 to 25 and plateaus")

	await place(Vector3(-12, 0.92, 14))
	player.velocity.z = -13.9
	var stop_at: float = player.position.z
	await frames(16)
	check(player.velocity.length() < 0.05 and stop_at - player.position.z < 1.85, "no-input release comes to rest promptly from just under 14 m/s")

	check(final_steps == 0, "straight release does not use the staged turn stop")

	await place(Vector3(-12, 0.92, 14))
	Input.action_press("run")
	Input.action_press("move_forward")
	await frames(40)
	for i in 12:
		player.rotate_y(0.025)
		await frames(1)
	check(player.camera.rotation.z > deg_to_rad(3.0), "modest sustained turning gives a visible sprint bank")
	Input.action_release("run")
	var min_speed := 999.0
	var crossed := false
	var frames_below := 0
	for i in 110:
		await frames(1)
		var speed := Vector2(player.velocity.x, player.velocity.z).length()
		min_speed = minf(min_speed, speed)
		if speed <= 14.0:
			crossed = true
			frames_below += 1
		if speed <= 4.1:
			break
	check(crossed and min_speed >= player.walk_speed - 0.05 and frames_below <= 26, "held W reaches walking speed quickly without pausing")
	await frames(20)
	check(player.velocity.length() > 3.8 and player.velocity.length() <= player.walk_speed + 0.1, "held W keeps walking after the transition")

	await place(Vector3(-12, 0.92, 14))
	Input.action_press("run")
	Input.action_press("move_forward")
	await frames(40)
	Input.action_release("run")
	Input.action_release("move_forward")
	var overlay: Node = hud.get_node("RunOverlay")
	await frames(1)
	check(overlay.star_intensity < 0.01 and overlay.vignette_intensity > 0.0 and -player.velocity.z > 7.0, "ordinary coasting shows the speed vignette without stars")
	for frame in 8:
		player.rotate_y(deg_to_rad(2.0))
		await frames(1)
	check(player._turn_stopping and player._stop_step_left > 0.0 and -player.velocity.z < 8.4, "a camera turn with Shift released starts stopping above 7 m/s")
	var hidden_below_cutoff := false
	for frame in 25:
		await frames(1)
		var velocity: Vector3 = player.get_real_velocity()
		var speed := Vector2(velocity.x, velocity.z).length()
		if speed < 6.0 and speed > 0.5:
			await frames(1)
			hidden_below_cutoff = overlay._stars.modulate.a < 0.01
			break
	check(hidden_below_cutoff, "stars remain hidden below the speed threshold without a maneuver")
	await frames(27)
	check(player.velocity.length() < 0.05 and not player.push_ready and overlay.star_intensity < 0.01, "turn stop ends at rest without a dash")

	for attempt in 5:
		await place(Vector3(10.6, 0.92, 6.0))
		Input.action_press("move_forward")
		Input.action_press("run")
		await frames(32)
		Input.action_press("jump")
		await frames(3)
		Input.action_release("jump")
		Input.action_press("move_left")
		await frames(4)
		if attempt < 4:
			check(player.wall.active and player.wall.side < 0 and hud._grip_marker.visible, "left wall contact shows grip marker before kick")
			Input.action_press("jump")
			await frames(2)
			if attempt == 0:
				check(overlay.star_intensity > 0.01, "a real wall jump activates stars")
		else:
			check(not player.wall.active and not hud._grip_marker.visible and kicks == 4, "fifth attempt cannot use the tired left hand")
	check(player.hand_fatigue[0] > 0 and player.hand_fatigue[1] == 0, "fatigue affects only the hand used for four kicks")
	await place(Vector3(8.7, 4.55, 0))
	Input.action_press("move_forward")
	Input.action_press("run")
	await frames(25)
	Input.action_press("jump")
	await frames(2)
	Input.action_release("jump")
	Input.action_press("move_right")
	await frames(6)
	check(player.wall.active and player.wall.side > 0, "other hand can still catch a wall")
	await place(Vector3(-12, 0.92, 14))
	await frames(maxi(0, floori(player.hand_fatigue[0] * 60.0) - 2))
	check(player.hand_fatigue[0] > 0, "hand remains locked just before the ten second deadline")
	await frames(5)
	check(player.hand_fatigue[0] == 0 and player.hand_flash[0] > 0.0, "hand recovers and flashes at deadline")
	quit(1 if failures else 0)
