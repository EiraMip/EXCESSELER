extends Node3D

const Ramp := preload("res://scripts/world/ramp_geometry.gd")
var _deck := StandardMaterial3D.new()
var _slope := StandardMaterial3D.new()
var _arch := StandardMaterial3D.new()


func _ready() -> void:
	_deck.albedo_color = Color("#80728a")
	_slope.albedo_color = Color("#675e78")
	_arch.albedo_color = Color("#855465")
	_box(Vector3(0, 0.25, 13), Vector3(8, 0.5, 5), _deck)
	# Right lane: uphill access, flat crest, then a long descent.
	_ramp(Vector3(7, 0, 10.5), 9, 3.8, PI)
	_box(Vector3(6.4, 1.9, 3.5), Vector3(5.8, 3.8, 5), _slope)
	_ramp(Vector3(7, 0, -4.5), 11, 3.8, 0.0)
	# Left lane: supports touch the lintel, with 1.18 m clearance.
	for x in [-10.0, -4.0]:
		_box(Vector3(x, 1.5, 0), Vector3(1, 3, 4), _arch)
	_box(Vector3(-7, 2.09, 0), Vector3(5, 1.82, 4), _arch)
	_box(Vector3(0, 0.25, 2), Vector3(2, 0.5, 2), _deck)
	_box(Vector3(0, 0.5, -2), Vector3(2, 1, 2), _deck)

	_box(Vector3(-3.3, 1.275, -6.5), Vector3(2.5, 2.55, 2.5), _arch)

	# Two parallel catch faces flank the ramp; raised islands beyond the
	# crest leave gaps over a safe floor. The centre stays open for turns.
	_box(Vector3(9.65, 4, -5.0), Vector3(0.7, 8, 18), _arch)
	_box(Vector3(4.35, 2.7, -8.0), Vector3(0.7, 5.4, 12), _slope)
	_box(Vector3(1.8, 0.8, -7.4), Vector3(2, 1.6, 2.4), _deck)
	_box(Vector3(-1.1, 1.1, -11.2), Vector3(2.6, 2.2, 2.4), _deck)


func _box(center: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shape := BoxShape3D.new()
	shape.size = size
	_place(center, 0.0, mesh, shape, material)


func _ramp(center: Vector3, length: float, rise: float, yaw: float) -> void:
	var wedge := Ramp.build(4, length, rise)
	_place(center, yaw, wedge.mesh, wedge.shape, _slope)


func _place(center: Vector3, yaw: float, mesh: Mesh, shape: Shape3D, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = center
	body.rotation.y = yaw
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	body.add_child(visual)
	var physical := CollisionShape3D.new()
	physical.shape = shape
	body.add_child(physical)
	add_child(body)
