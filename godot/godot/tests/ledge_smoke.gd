extends SceneTree

const Player := preload("res://scripts/player.gd")
var player: Player
var failures := 0


func _initialize() -> void:
	call_deferred("_run")


func frames(count: int) -> void:
	for i in count:
		await process_frame


func check(ok: bool, label: String) -> void:
	print("PASS: " if ok else "FAIL: ", label)
	if not ok:
		failures += 1


func approach() -> void:
	Input.action_release("move_forward")
	Input.action_release("jump")
	player.position = Vector3(-3.3, 0.925, -3.3)
	player.rotation.y = 0.0
	player.velocity = Vector3.ZERO
	await frames(14)
	Input.action_press("move_forward")
	await frames(7)
	Input.action_press("jump")
	await frames(5)
	Input.action_release("jump")
	await frames(28)


func _run() -> void:
	var scene := preload("res://scenes/exploration.tscn").instantiate()
	root.add_child(scene)
	player = scene.get_node("Player")
	var rig := player.camera.get_node("FirstPersonHands")
	await frames(25)
	await approach()
	check(player.ledge.active and not player.wall.active and not player.is_on_floor(), "jump toward training cube catches the ledge instead of a single-hand wall hold")
	var anchor := player.global_position
	await frames(19)
	check(player.ledge.active and player.global_position.distance_to(anchor) < 0.03, "player hangs without sliding or climbing automatically")
	var left: Node3D = rig.get_node("LeftHand")
	var right: Node3D = rig.get_node("RightHand")
	check(left.position.y > 0.1 and right.position.y > 0.1, "both hands reach up to the cube edge")
	Input.action_release("move_forward")
	Input.action_press("jump")
	await frames(4)
	check(player.ledge.climbing and player.global_position.y > anchor.y, "second jump starts the pull-up")
	var uses_grip_art := true
	for hand in [left, right]:
		var art := hand.get_node("Artwork") as MeshInstance3D
		var material := art.material_override as ShaderMaterial
		var texture: Texture2D = material.get_shader_parameter("artwork")
		uses_grip_art = uses_grip_art and art.visible and texture.resource_path.get_file() in ["handup.png", "handup2.png"]
	check(uses_grip_art, "both hands remain visible in the grip drawing during the pull-up")
	Input.action_release("jump")
	await frames(45)
	check(not player.ledge.active and player.is_on_floor() and absf(player.position.y - 3.45) < 0.08 and player.position.z < -5.7, "climb lands on the top of the cube")
	await approach()
	Input.action_press("move_back")
	await frames(4)
	Input.action_release("move_back")
	Input.action_release("move_forward")
	check(not player.ledge.active and player.velocity.y < 0.0, "S releases the grip into a fall")
	await frames(40)

	player.hand_fatigue[0] = 9.0
	await approach()
	check(not player.ledge.active, "a tired hand blocks the two-handed grip")
	player.hand_fatigue[0] = 0.0
	var obstacle := StaticBody3D.new()
	var obstacle_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.3, 0.20, 2.4)
	obstacle_shape.shape = box
	obstacle.add_child(obstacle_shape)
	obstacle.position = Vector3(-3.3, 4.05, -6.5)
	scene.add_child(obstacle)
	await approach()
	check(not player.ledge.active, "insufficient overhead clearance blocks the grab")
	quit(1 if failures else 0)
