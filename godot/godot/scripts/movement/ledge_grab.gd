extends RefCounted

var active := false
var used_this_jump := false
var climbing := false
var edge := Vector3.ZERO
var tangent := Vector3.ZERO
var _hang := Vector3.ZERO
var _lift := Vector3.ZERO
var _stand := Vector3.ZERO
var _time := 0.0


func try_grab(body: CharacterBody3D, direction: Vector3, radius: float, floor_offset: float) -> bool:
	if direction.length_squared() < 0.1:
		return false
	var origin := body.global_position
	var wish := direction.normalized()
	var face := _ray(body, origin + Vector3.UP * 0.16, origin + Vector3.UP * 0.16 + wish * 0.92)
	if face.is_empty() or not face.collider is StaticBody3D:
		return false
	var outward: Vector3 = face.normal
	if absf(outward.y) > 0.1 or wish.dot(-outward) < 0.65:
		return false
	outward.y = 0.0
	outward = outward.normalized()
	var across := Vector3.UP.cross(outward)
	if across.dot(body.global_basis.x) < 0.0:
		across = -across
	var face_point: Vector3 = face.position
	var top := _top(body, face_point - outward * 0.14, origin.y)
	if not _same_top(face, top):
		return false
	var height: float = top.position.y
	# Verify space for two hands and that the surface extends beneath the landing.
	for offset in [across * 0.29, -across * 0.29, -outward * (radius + 0.45)]:
		var support := _top(body, face_point - outward * 0.14 + offset, origin.y)
		if not _same_top(face, support) or absf(support.position.y - height) > 0.08:
			return false

	edge = Vector3(face_point.x, height, face_point.z)
	tangent = across
	_hang = edge + outward * (radius + 0.09) - Vector3.UP * 0.86
	_stand = edge - outward * (radius + 0.24) + Vector3.UP * (floor_offset + 0.055)
	_lift = Vector3(_hang.x, _stand.y, _hang.z)
	if _blocked(body, origin, _hang) or _blocked(body, _hang, _lift) or _blocked(body, _lift, _stand):
		return false

	body.global_position = _hang
	active = true
	climbing = false
	used_this_jump = true
	return true


func begin_climb(body: CharacterBody3D) -> bool:
	if _blocked(body, body.global_position, _lift) or _blocked(body, _lift, _stand):
		return false
	climbing = true
	_time = 0.0
	return true


func advance(body: CharacterBody3D, delta: float) -> void:
	_time += delta
	var target := _hang.lerp(_lift, smoothstep(0.0, 0.22, _time))
	if _time > 0.22:
		target = _lift.lerp(_stand, smoothstep(0.22, 0.40, _time))
	if body.move_and_collide(target - body.global_position) != null or _time >= 0.40:
		release()


func release() -> void:
	active = false
	climbing = false


func _blocked(body: CharacterBody3D, from: Vector3, to: Vector3) -> bool:
	return body.test_move(Transform3D(body.global_basis, from), to - from)


func _top(body: CharacterBody3D, at: Vector3, origin_y: float) -> Dictionary:
	return _ray(body, Vector3(at.x, origin_y + 1.58, at.z), Vector3(at.x, origin_y + 0.25, at.z))


func _same_top(face: Dictionary, top: Dictionary) -> bool:
	return not top.is_empty() and face.rid == top.rid and face.shape == top.shape and top.normal.y >= 0.95


func _ray(body: CharacterBody3D, from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, body.collision_mask, [body.get_rid()])
	return body.get_world_3d().direct_space_state.intersect_ray(query)
