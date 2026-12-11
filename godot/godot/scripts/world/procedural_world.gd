extends Node3D

const Layout := preload("res://scripts/world/section_layout.gd")
const Section := preload("res://scripts/world/world_section.gd")
const STREAM_BUDGET := 4
const LOAD_MARGIN := 10.0
const POOL_LIMIT := 24

@export var observer: CharacterBody3D
@export var camera: Camera3D
@export var reserve_spawn := false
@export_range(0.0, 1.0) var ramp_chance := 0.22
@export_range(10.0, 24.0) var ramp_angle := 14.0
@export var world_seed := 51809
@export_range(0.0, 1.0, 0.01) var object_chance := 0.22
@export_range(0.0, 0.01, 0.001) var rare_object_chance := 0.0
@export_range(4.0, 24.0, 0.5) var safety_radius := 9.0
@export_range(32.0, 128.0, 1.0) var reshape_radius := 78.0
@export_range(0.1, 2.0, 0.05) var hidden_delay := 0.45
@export_range(0.1, 2.0, 0.05) var reshape_interval := 0.30
@export_range(1.0, 20.0, 0.5) var section_cooldown := 5.0
@export_range(0.0, 10.0, 0.5) var frame_margin := 3.0

# Lightweight records outlive their section nodes.
var _layouts: Dictionary[Vector2i, Layout] = {}
var _active: Dictionary[Vector2i, Section] = {}
var _pool: Array[Section] = []
var _hidden_since: Dictionary[Vector2i, float] = {}
var _last_reshape: Dictionary[Vector2i, float] = {}
var _mesh_cache: Dictionary = {}
var _shape_cache: Dictionary = {}
var _materials: Array[StandardMaterial3D] = []
var _clock := 0.0
var _next_reshape := 0.0


func _ready() -> void:
	if not is_instance_valid(observer) or not is_instance_valid(camera):
		push_error("Procedural world requires an observer and its camera.")
		set_physics_process(false)
		return
	for color in [Color("#594454"), Color("#786680"), Color("#884653"), Color("#474058")]:
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 1.0
		_materials.append(material)
	# Bootstrap before the player takes a physics step.
	_load_ring(cell_at(observer.global_position), _load_radius(), -1)


func _exit_tree() -> void:
	for section in _pool:
		section.free()
	_pool.clear()


func _physics_process(delta: float) -> void:
	_clock += delta
	var center := cell_at(observer.global_position)
	var radius := _load_radius()
	_load_ring(center, radius, STREAM_BUDGET)
	var frustum := camera.get_frustum()
	if frustum.is_empty():
		return

	var player_xz := Vector2(observer.global_position.x, observer.global_position.z)
	var closest := reshape_radius
	var candidate := center
	var found := false
	var unloaded := 0
	for cell in _active.keys():
		var layout := _layouts[cell]
		if layout.pinned:
			continue
		var distance := _distance_to_cell(player_xz, cell)
		if distance <= safety_radius or _possibly_visible(cell, frustum):
			_hidden_since.erase(cell)
			continue
		if not _hidden_since.has(cell):
			_hidden_since[cell] = _clock
		if _clock - _hidden_since[cell] < hidden_delay:
			continue
		var offset: Vector2i = (cell - center).abs()
		if maxi(offset.x, offset.y) > radius + 1 and unloaded < STREAM_BUDGET:
			_unload(cell)
			unloaded += 1
		elif distance < closest and _clock - _last_reshape.get(cell, -section_cooldown) >= section_cooldown:
			closest = distance
			candidate = cell
			found = true
	if found and _clock >= _next_reshape:
		_layouts[candidate].revision += 1
		_active[candidate].apply_layout(_layouts[candidate])
		_last_reshape[candidate] = _clock
		_next_reshape = _clock + reshape_interval


func cell_at(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / Layout.SIZE + 0.5), floori(point.z / Layout.SIZE + 0.5))


# Preserve every section crossed by a route or within its clearance. This is
# a permanent pin for the prototype session; no gameplay calls it yet.
func preserve_path(points: PackedVector3Array, clearance: float = 6.0) -> void:
	if points.is_empty():
		return
	var previous := Vector2(points[0].x, points[0].z)
	for point in points:
		var endpoint := Vector2(point.x, point.z)
		# Short spans keep candidate rectangles small on long diagonal routes.
		var spans := maxi(1, ceili(previous.distance_to(endpoint) / Layout.SIZE))
		for index in spans:
			var a := previous.lerp(endpoint, float(index) / spans)
			var b := previous.lerp(endpoint, float(index + 1) / spans)
			_pin_near_span(a, b, maxf(clearance, 0.0))
		previous = endpoint


func _pin_near_span(a: Vector2, b: Vector2, clearance: float) -> void:
	var low := a.min(b) - Vector2.ONE * (clearance + 0.001)
	var high := a.max(b) + Vector2.ONE * (clearance + 0.001)
	var first := cell_at(Vector3(low.x, 0, low.y))
	var last := cell_at(Vector3(high.x, 0, high.y))
	for x in range(first.x, last.x + 1):
		for z in range(first.y, last.y + 1):
			var cell := Vector2i(x, z)
			var rect := Rect2(Vector2(cell) * Layout.SIZE - Vector2.ONE * Layout.SIZE * 0.5, Vector2.ONE * Layout.SIZE)
			if _segment_touches_rect(a, b, rect.grow(clearance + 0.001)):
				_load(cell)
				_layouts[cell].pinned = true
				_hidden_since.erase(cell)
				_last_reshape.erase(cell)


func _segment_touches_rect(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	if rect.has_point(a) or rect.has_point(b):
		return true
	var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for index in 4:
		if Geometry2D.segment_intersects_segment(a, b, corners[index], corners[(index + 1) % 4]) != null:
			return true
	return false


func _load_radius() -> int:
	# Use the far-plane corner, not just forward depth: a wide view reaches
	# further along the ground at either side. A lead covers paced loading.
	var viewport_corner := camera.get_viewport().get_visible_rect().end
	var reach := camera.global_position.distance_to(camera.project_position(viewport_corner, camera.far))
	return ceili((reach + LOAD_MARGIN) / Layout.SIZE)


func _load_ring(center: Vector2i, radius: int, budget: int) -> void:
	var loaded := 0
	for ring in range(radius + 1):
		for z in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				if maxi(absi(x), absi(z)) != ring:
					continue
				var cell := center + Vector2i(x, z)
				if not _active.has(cell):
					_load(cell)
					loaded += 1
					if budget > 0 and loaded >= budget:
						return


func _load(cell: Vector2i) -> void:
	if _active.has(cell):
		return
	if not _layouts.has(cell):
		_layouts[cell] = Layout.new(world_seed, cell, object_chance, rare_object_chance, ramp_chance, ramp_angle)
		if reserve_spawn and cell == Vector2i.ZERO:
			_layouts[cell].fixed_floor = true
			_layouts[cell].pinned = true
	var section: Section = _pool.pop_back() if not _pool.is_empty() else Section.new(_materials, _mesh_cache, _shape_cache)
	section.position = Vector3(cell.x * Layout.SIZE, 0.0, cell.y * Layout.SIZE)
	section.apply_layout(_layouts[cell])
	add_child(section)
	_active[cell] = section


func _unload(cell: Vector2i) -> void:
	var section := _active[cell]
	_active.erase(cell)
	_hidden_since.erase(cell)
	_last_reshape.erase(cell)
	remove_child(section)
	if _pool.size() < POOL_LIMIT:
		_pool.append(section)
	else:
		section.queue_free()


func _distance_to_cell(point: Vector2, cell: Vector2i) -> float:
	var delta := (point - Vector2(cell) * Layout.SIZE).abs() - Vector2.ONE * Layout.SIZE * 0.5
	return delta.max(Vector2.ZERO).length()


func _possibly_visible(cell: Vector2i, frustum: Array[Plane]) -> bool:
	# Conservative: reject only if the whole section (including any future
	# layout) plus padding is outside a single outward-facing frustum plane.
	var center := Vector3(cell.x * Layout.SIZE, (Layout.MAX_HEIGHT - 1.0) * 0.5, cell.y * Layout.SIZE)
	var halfsize := Vector3(Layout.SIZE, Layout.MAX_HEIGHT + 1.0, Layout.SIZE) * 0.5 + Vector3.ONE * frame_margin
	for plane in frustum:
		if plane.distance_to(center) > plane.normal.abs().dot(halfsize):
			return false
	return true
