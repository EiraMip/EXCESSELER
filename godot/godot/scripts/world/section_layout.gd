extends RefCounted

# All layouts fit inside the interior of a 32 m section. The open perimeter
# connects every section to its neighbours, independent of their revisions.
const SIZE := 32.0
const MAX_HEIGHT := 24.0
const WALL := 0
const STONE := 1
const ACCENT := 2
const MAX_PIECES := 7
const RAMP_RISE := 1.2
const PORTAL_Z := 5.0

# Each row describes a grounded box: x, z, width, height, depth, material.
# Adjacent wall runs may share a face, but never a volume.
const RECIPES := [
	[
		[-8.0, 1.0, 1.0, 22.0, 17.0, WALL],
		[-3.5, -7.0, 8.0, 22.0, 1.0, WALL],
		[7.0, -4.0, 3.0, 17.0, 3.0, WALL],
		[3.0, 1.0, 3.0, 0.6, 4.0, STONE],
		[3.0, 5.0, 3.0, 1.5, 4.0, STONE],
		[7.0, 8.0, 2.4, 2.4, 2.4, ACCENT],
	],
	[
		[3.0, -7.0, 17.0, 24.0, 1.0, WALL],
		[11.0, -2.0, 1.0, 24.0, 9.0, WALL],
		[-8.0, 3.0, 4.0, 15.0, 7.0, WALL],
		[3.0, 4.0, 5.0, 1.2, 4.0, STONE],
		[5.0, 9.0, 3.4, 3.1, 2.8, ACCENT],
	],
	[
		[-6.0, -5.0, 4.0, 21.0, 5.0, WALL],
		[6.0, -4.0, 3.0, 24.0, 4.0, WALL],
		[-4.0, 6.0, 3.0, 17.0, 3.0, WALL],
		[5.0, 7.0, 4.0, 20.0, 3.0, WALL],
		[0.0, 0.0, 4.0, 0.8, 5.0, STONE],
		[0.0, 8.0, 2.6, 2.8, 2.6, ACCENT],
	],
	[
		[-5.0, -4.0, 12.0, 23.0, 1.0, WALL],
		[0.5, 1.0, 1.0, 23.0, 9.0, WALL],
		[4.5, 5.0, 7.0, 23.0, 1.0, WALL],
		[7.0, -4.0, 4.0, 18.0, 4.0, WALL],
		[-7.0, 5.0, 3.0, 1.2, 4.0, STONE],
		[-4.0, 10.0, 2.2, 2.1, 2.2, ACCENT],
	],
	[
		[2.0, -2.0, 9.0, 18.0, 8.0, WALL],
		[-8.0, -3.0, 2.0, 24.0, 14.0, WALL],
		[7.0, 7.0, 4.0, 15.0, 4.0, WALL],
		[-2.0, 7.0, 4.0, 0.6, 4.0, STONE],
		[-2.0, 10.0, 4.0, 1.4, 2.0, STONE],
		[3.0, 10.0, 2.8, 3.4, 2.8, ACCENT],
	],
]

var revision := 0
var pinned := false
var fixed_floor := false
var _ramp_eligible := false
var _ramp_angle := 14.0
var has_object: bool:
	get:
		return _initial_object or (_late_object and revision > 0)

var _first_recipe: int
var _recipe_step: int
var _rotation: int
var _initial_object: bool
var _late_object: bool


func _init(world_seed: int, cell: Vector2i, object_chance: float, late_object_chance: float, ramp_chance: float = 0.0, ramp_angle: float = 14.0) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("%d:%d:%d" % [world_seed, cell.x, cell.y]).hash()
	_first_recipe = rng.randi_range(0, RECIPES.size() - 1)
	# The current catalog contains five recipes (a prime), so every step visits all five.
	_recipe_step = rng.randi_range(1, RECIPES.size() - 1)
	_rotation = rng.randi_range(0, 3)
	_initial_object = rng.randf() < object_chance
	# Decide once per cell. Repeated revisions cannot accumulate new chances.
	_late_object = not _initial_object and rng.randf() < late_object_chance
	_ramp_eligible = rng.randf() < ramp_chance
	_ramp_angle = clampf(ramp_angle, 10.0, 24.0)


func recipe_index() -> int:
	return (_first_recipe + revision * _recipe_step) % RECIPES.size()


func pieces() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if fixed_floor:
		return result
	var turns := (_rotation + revision) % 4
	if _ramp_eligible and recipe_index() % 2 == 0:
		var length := RAMP_RISE / tan(deg_to_rad(_ramp_angle))
		var ramp_position := _rotate(Vector2(0, PORTAL_Z - length * 0.5), turns)
		result.append({"position": Vector3(ramp_position.x, 0, ramp_position.y),
			"size": Vector3(6.5, RAMP_RISE, length), "material": STONE, "ramp": true, "yaw": -turns * PI * 0.5})
		result.append(_rotated_box(Vector2(0, PORTAL_Z + 2.5), Vector3(6.5, RAMP_RISE, 5), STONE, turns))
		for side in [-1.0, 1.0]:
			result.append(_rotated_box(Vector2(side * 7.25, PORTAL_Z), Vector3(8, 22, 1), WALL, turns))
		var lintel := _rotated_box(Vector2(0, PORTAL_Z), Vector3(6.5, 17, 1), WALL, turns)
		lintel.position.y += 5.0
		result.append(lintel)
	else:
		for row in RECIPES[recipe_index()]:
			result.append(_rotated_box(Vector2(row[0], row[1]), Vector3(row[2], row[3], row[4]), row[5], turns))
	if has_object:
		result.append(_box(Vector2(12.5, 12.5), Vector3(1.5, 2.0, 1.5), ACCENT))
	return result


func _box(center: Vector2, size: Vector3, material: int) -> Dictionary:
	return {"position": Vector3(center.x, size.y * 0.5, center.y), "size": size, "material": material}


func _rotated_box(center: Vector2, size: Vector3, material: int, turns: int) -> Dictionary:
	if turns % 2 == 1:
		size = Vector3(size.z, size.y, size.x)
	return _box(_rotate(center, turns), size, material)


func _rotate(point: Vector2, turns: int) -> Vector2:
	for turn in turns:
		point = Vector2(-point.y, point.x)
	return point
