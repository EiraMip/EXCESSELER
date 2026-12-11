extends RefCounted

# A catch belongs to a jump, not to any arbitrary fall. One hold cannot
# repeatedly reset the hang timer on the same surface.
var active := false
var jump_started := false
var normal := Vector3.ZERO
var point := Vector3.ZERO
var side := 0
var entry_velocity := Vector2.ZERO
var elapsed := 0.0
var _spent_normal := Vector3.ZERO


func landed() -> void:
	active = false
	jump_started = false
	_spent_normal = Vector3.ZERO


func sample(body: CharacterBody3D, wish: Vector3, reach: float, left_available: bool, right_available: bool) -> void:
	if not active and not _spent_normal.is_zero_approx() and (body.global_position - point).dot(_spent_normal) > reach:
		_spent_normal = Vector3.ZERO
	if not jump_started or wish.length_squared() < 0.1:
		active = false
		return
	var aim := wish.normalized()
	var origin := body.global_position + Vector3.UP * 0.32
	# Reach slightly ahead of the shoulder, where the player can see the grip.
	var ahead := -body.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(origin, origin, body.collision_mask, [body.get_rid()])
	var probes: Array[Vector3] = []
	if active:
		probes.append((-normal + ahead.slide(normal) * 0.95).normalized())
		probes.append(-normal)
	else:
		for angle in [0.0, -PI/4, PI/4]:
			probes.append(aim.rotated(Vector3.UP, angle))
	for ray in probes:
		query.to = origin + ray * reach
		var hit := body.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			continue
		var n: Vector3 = hit.normal
		if absf(n.y) > 0.16 or aim.dot(-n) < 0.32:
			continue
		if active and n.dot(normal) < 0.94:
			continue
		var contact: Vector3 = hit.position
		var candidate := side if active else (1 if body.global_basis.x.dot(contact - body.global_position) >= 0.0 else -1)
		if (candidate < 0 and not left_available) or (candidate > 0 and not right_available):
			continue
		if not active:
			if n.dot(_spent_normal) > 0.92:
				continue
			elapsed = 0.0
			entry_velocity = Vector2(body.velocity.x, body.velocity.z)
			_spent_normal = n
			active = true
		point = hit.position
		normal = n
		side = candidate
		return
	active = false


func apply_drag(v: Vector2, delta: float, drag: float) -> Vector2:
	var outward := Vector2(normal.x, normal.z).normalized()
	# Contact absorbs incoming normal velocity. Tangential travel dissipates
	# over distance; there is no input acceleration or propulsion on the wall.
	var tangent := v - outward * minf(v.dot(outward), 0.0)
	return tangent.move_toward(Vector2.ZERO, (drag + tangent.length() * 1.8) * delta)


func kick_velocity(current: Vector2, impulse: float, hang_duration: float) -> Vector2:
	var outward := Vector2(normal.x, normal.z).normalized()
	if elapsed > hang_duration:
		return current + outward * impulse
	# Restore entry speed only for an intentional kick during the hang.
	# Use the approach tangent and the outward impulse to aim a safe exit;
	# even a head-on approach must launch away from the wall.
	var tangent := entry_velocity.slide(outward)
	var heading := (tangent + outward * impulse).normalized()
	return heading * (entry_velocity.length() + impulse)
