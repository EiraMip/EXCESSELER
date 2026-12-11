extends RefCounted

# A watertight wedge with its high edge at +Z. Visual and collision use the
# same vertices, so both ends meet adjacent floors and platforms exactly.
static func build(width: float, length: float, rise: float) -> Dictionary:
	var w := width * 0.5
	var l := length * 0.5
	var vertices := PackedVector3Array([
		Vector3(-w, 0, -l), Vector3(w, 0, -l),
		Vector3(-w, 0, l), Vector3(w, 0, l),
		Vector3(-w, rise, l), Vector3(w, rise, l),
	])
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_smooth_group(-1)
	for index in [0, 1, 5, 0, 5, 4, 0, 2, 1, 1, 2, 3, 2, 4, 5, 2, 5, 3, 0, 4, 2, 1, 3, 5]:
		surface.add_vertex(vertices[index])
	surface.generate_normals()
	var shape := ConvexPolygonShape3D.new()
	shape.points = vertices
	return {"mesh": surface.commit(), "shape": shape}
