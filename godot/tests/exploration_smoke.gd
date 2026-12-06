extends SceneTree

const Layout := preload("res://scripts/world/section_layout.gd")
const World := preload("res://scripts/world/procedural_world.gd")
const Scene := preload("res://scenes/exploration.tscn")
var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _wait(frames: int) -> void:
	for frame in frames:
		await physics_frame


func _check(ok: bool, description: String) -> void:
	if ok:
		print("PASS: ", description)
	else:
		push_error(description)
		failures.append(description)


func _geometry_is_valid() -> bool:
	var recipes := {}
	var block_sizes := {}
	for x in range(-8, 9):
		for z in range(-8, 9):
			var cell := Vector2i(x, z)
			var layout := Layout.new(42, cell, 1.0, 0.0)
			for revision in 20:
				layout.revision = revision
				var pieces := layout.pieces()
				recipes[layout.recipe_index()] = true
				if pieces.size() > Layout.MAX_PIECES:
					return false
				var boxes: Array[AABB] = []
				for piece in pieces:
					if piece.material == Layout.ACCENT and piece.size.y > 2.0:
						block_sizes[piece.size.y] = true
					var box := AABB(piece.position - piece.size * 0.5, piece.size)
					if not is_zero_approx(box.position.y) or box.end.y > Layout.MAX_HEIGHT:
						return false
					# Keep a walkable perimeter even when two sections place props
					# in opposite corners at the same seam.
					if maxf(box.position.abs().x, box.end.abs().x) > Layout.SIZE * 0.5 - 2.5:
						return false
					if maxf(box.position.abs().z, box.end.abs().z) > Layout.SIZE * 0.5 - 2.5:
						return false
					for other in boxes:
						var overlap := box.intersection(other)
						if overlap.size.x > 0.001 and overlap.size.y > 0.001 and overlap.size.z > 0.001:
							return false
					boxes.append(box)
	return recipes.size() == Layout.RECIPES.size() and block_sizes.size() == 5


func _run() -> void:
	_check(_geometry_is_valid(), "five new block heights stay grounded and clear of seams and overlaps")
	var stable_empty := Layout.new(42, Vector2i(7, -2), 0.0, 0.0)
	var previous := stable_empty.recipe_index()
	var changes := true
	for revision in range(1, 40):
		stable_empty.revision = revision
		changes = changes and not stable_empty.has_object and stable_empty.recipe_index() != previous
		previous = stable_empty.recipe_index()
	_check(changes, "successive layouts differ without adding objects to an empty object slot")

	var scene := Scene.instantiate()
	root.add_child(scene)
	current_scene = scene
	var world: World = scene.get_node("World")
	var player: CharacterBody3D = scene.get_node("Player")
	var camera: Camera3D = player.get_node("Camera3D")
	await _wait(20)
	_check(player.is_on_floor(), "player spawns on the procedural floor")
	var current := world.cell_at(player.global_position)
	var north := Vector2i(0, -1)
	var state := world._layouts[north]
	var original_recipe := state.recipe_index()
	var north_node := world._active[north]
	var wall: Dictionary = state.pieces()[0]
	var wall_center: Vector3 = north_node.to_global(wall.position)
	var ray := PhysicsRayQueryParameters3D.create(wall_center + Vector3.UP * 30.0, wall_center)
	var hit := player.get_world_3d().direct_space_state.intersect_ray(ray)
	_check(hit.get("collider") == north_node, "a generated tall structure has solid collision")
	var origin_revision := world._layouts[current].revision
	var camera_frustum := camera.get_frustum()
	_check(world._possibly_visible(north, camera_frustum), "north section starts in the camera frustum")
	await _wait(90)
	_check(state.revision == 0, "a visible section does not reshape")

	player.rotation.y = PI
	await _wait(12)
	_check(state.revision == 0, "a brief glance away is shorter than the reshape delay")
	player.rotation.y = 0.0
	await _wait(30)
	_check(state.revision == 0, "returning to view cancels the hidden timer")
	player.rotation.y = PI
	await _wait(180)
	_check(state.revision > 0 and state.recipe_index() != original_recipe, "looking away brings in a different wall arrangement")
	_check(world._active[north] == north_node, "reshaping reuses the same section body")
	_check(world._layouts[current].revision == origin_revision and player.is_on_floor(), "nearby geometry and support stay intact")
	player.rotation.y = 0.0
	var changed_revision := state.revision
	await _wait(60)
	_check(state.revision == changed_revision, "the changed layout remains stable once visible again")

	# A long span crossing multiple sections must protect its middle as well
	# as the endpoints and the neighbour near the boundary.
	world.preserve_path(PackedVector3Array([Vector3(-40, 0, -17), Vector3(40, 0, -17)]), 3.0)
	_check(state.pinned and world._layouts[current].pinned and world._layouts[Vector2i(1, -1)].pinned, "route pins its middle and the neighbouring sections within clearance")
	player.rotation.y = PI
	await _wait(120)
	_check(state.revision == changed_revision and world._active[north] == north_node, "pinned sections never reshape while hidden")

	# Run over a seam inside the protected open perimeter.
	player.position = Vector3(13.9, 0.91, 13.9)
	player.velocity = Vector3.ZERO
	player.rotation.y = 0.0
	await _wait(10)
	Input.action_press("move_right")
	Input.action_press("run")
	var no_fall := true
	for frame in 42:
		await physics_frame
		no_fall = no_fall and player.is_on_floor()
	Input.action_release("move_right")
	Input.action_release("run")
	_check(player.position.x > 16.5 and no_fall, "running across a section seam keeps floor collision")

	# Continue north along the clear perimeter; cross several section
	# boundaries using normal gameplay input, without a teleport.
	player.position = Vector3(13.9, 0.91, 13.9)
	player.velocity = Vector3.ZERO
	await _wait(10)
	Input.action_press("move_forward")
	Input.action_press("run")
	no_fall = true
	for frame in 1250:
		await physics_frame
		no_fall = no_fall and player.is_on_floor()
	Input.action_release("move_forward")
	Input.action_release("run")
	_check(player.position.z < -120.0 and no_fall, "sustained running streams new floor without falling")

	# Jump the observer far from the original area; allow the usual streaming
	# budget to settle, rather than giving the test a special streaming path.
	var unpinned := Vector2i(2, 2)
	player.position = Vector3(9 * Layout.SIZE, 0.91, 13.9)
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	await _wait(100)
	player.set_physics_process(true)
	await _wait(20)
	_check(not world._active.has(unpinned), "a distant unpinned section unloads")
	_check(world._active.has(north) and world._active[north] == north_node and state.revision == changed_revision, "distant pinned section keeps the original body and layout")
	_check(world._active.has(world.cell_at(player.global_position)) and player.is_on_floor(), "streaming creates safe floor in unexplored space")
	var radius := world._load_radius()
	_check(world._active.size() <= (2 * (radius + 1) + 1) ** 2 + 12, "active geometry remains bounded apart from route pins")
	quit(0 if failures.is_empty() else 1)
