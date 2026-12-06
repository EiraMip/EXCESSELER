extends StaticBody3D

const Layout := preload("res://scripts/world/section_layout.gd")
const FLOOR := 3
const Ramp := preload("res://scripts/world/ramp_geometry.gd")

# Allocated once per section, then reused for resculpting and streaming.
var _meshes: Array[MeshInstance3D] = []
var _shapes: Array[CollisionShape3D] = []
var _materials: Array[StandardMaterial3D]
var _mesh_cache: Dictionary
var _shape_cache: Dictionary


func _init(materials: Array[StandardMaterial3D], mesh_cache: Dictionary, shape_cache: Dictionary) -> void:
	_materials = materials
	_mesh_cache = mesh_cache
	_shape_cache = shape_cache
	for index in Layout.MAX_PIECES + 1:
		var mesh := MeshInstance3D.new()
		add_child(mesh)
		_meshes.append(mesh)
		var shape := CollisionShape3D.new()
		shape.disabled = true
		add_child(shape)
		_shapes.append(shape)
	_set_piece(0, Vector3(0.0, -0.5, 0.0), Vector3(Layout.SIZE, 1.0, Layout.SIZE), FLOOR)


func apply_layout(layout: Layout) -> void:
	var pieces := layout.pieces()
	for index in Layout.MAX_PIECES:
		if index < pieces.size():
			var piece := pieces[index]
			_set_piece(index + 1, piece.position, piece.size, piece.material, piece.get("ramp", false), piece.get("yaw", 0.0))
		else:
			_meshes[index + 1].hide()
			_shapes[index + 1].disabled = true


func _set_piece(index: int, center: Vector3, size: Vector3, material: int, ramp := false, yaw := 0.0) -> void:
	var key := Vector4(size.x, size.y, size.z, float(ramp))
	if not _mesh_cache.has(key) and ramp:
		var wedge := Ramp.build(size.x, size.z, size.y)
		_mesh_cache[key] = wedge.mesh
		_shape_cache[key] = wedge.shape
	elif not _mesh_cache.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_mesh_cache[key] = mesh
		var shape := BoxShape3D.new()
		shape.size = size
		_shape_cache[key] = shape

	var visual := _meshes[index]
	visual.mesh = _mesh_cache[key]
	visual.material_override = _materials[material]
	visual.position = center
	visual.rotation.y = yaw
	visual.show()

	var collision := _shapes[index]
	collision.shape = _shape_cache[key]
	collision.position = center
	collision.rotation.y = yaw
	collision.disabled = false
