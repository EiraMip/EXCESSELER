extends SceneTree

const Stage := preload("res://scenes/exploration.tscn")
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func check(condition: bool, label: String) -> void:
	print("PASS: " if condition else "FAIL: ", label)
	if not condition:
		failures += 1


func _run() -> void:
	var scene := Stage.instantiate()
	root.add_child(scene)
	var player = scene.get_node("Player")
	var overlay = scene.get_node("HUD/RunOverlay")
	await process_frame
	overlay.set_process(false)
	# Simulate a held Shift with no maneuver. Shift is not a star trigger.
	Input.action_press("run")
	overlay._update_effects(9.0, false, 1.0)
	check(overlay.star_intensity < 0.01 and overlay.vignette_intensity > 0.0, "Shift at normal speed shows a vignette but no stars")
	Input.action_release("run")
	overlay._update_effects(30.0, false, 1.0)
	check(overlay.star_intensity < 0.01, "30 m/s itself does not activate stars")
	var middle: float = overlay.vignette_intensity
	overlay._update_effects(30.01, false, 1.0)
	check(overlay.star_intensity > 0.99, "speed strictly above 30 activates stars without Shift")
	overlay._update_effects(45.0, false, 1.0)
	check(overlay.vignette_intensity > middle and overlay.vignette_intensity > 0.99, "speed controls vignette up to maximum speed")
	overlay._update_effects(0.0, false, 1.0)
	check(overlay.star_intensity < 0.01 and overlay.vignette_intensity < 0.01, "effects fade at rest")
	overlay._update_effects(0.0, true, 1.0)
	check(overlay.star_intensity > 0.99, "air roll activates stars without speed or Shift")
	overlay._update_effects(0.0, false, 1.0)
	player.maneuver.emit(&"wall_jump")
	overlay._update_effects(0.0, false, 0.3)
	check(overlay.star_intensity > 0.9 and overlay._maneuver_remaining > 0.0, "wall jump signal activates stars")
	overlay._update_effects(0.0, false, 2.0)
	overlay._update_effects(0.0, false, 1.0)
	check(overlay.star_intensity < 0.01, "wall jump stars expire")
	player.maneuver.emit(&"landing_roll")
	overlay._update_effects(0.0, false, 0.3)
	check(overlay.star_intensity > 0.9, "landing roll signal activates stars")
	player.maneuver.emit(&"jump")
	overlay._update_effects(0.0, false, 2.0)
	overlay._update_effects(0.0, false, 1.0)
	check(overlay.star_intensity < 0.01, "ordinary jump does not maintain stars")
	overlay._art_time = 0.0
	var sequence := true
	for frame in 6:
		overlay._update_effects(35.0, false, 0.01 if frame == 0 else 1.0)
		sequence = sequence and overlay._stars.texture == overlay.STARS[frame % 3] and overlay._vignette.texture == overlay.VIGNETTES[frame % 2]
	check(sequence, "stars cycle 1-2-3 once per second and vignette cycles 1-2")
	quit(1 if failures else 0)
