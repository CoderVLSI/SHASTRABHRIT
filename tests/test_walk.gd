extends SceneTree
## Nobody walks through anybody, and everyone still arrives.
## godot --headless --path . --fixed-fps 60 -s tests/test_walk.gd

const NEAR := 0.5

var _stage: Node3D
var _failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_stage = Node3D.new()
	root.add_child(_stage)
	await _walk("straight through one", [0, 0], [0, -8], [[0, -4]])
	await _walk("a little to one side", [0, 0], [0, -8], [[0.3, -4]])
	await _walk("a gap too narrow", [0, 0], [0, -8], [[-0.5, -4], [0.5, -4]])
	await _walk("one behind another", [0, 0], [0, -10], [[0, -3], [0.2, -5], [-0.2, -7]])
	await _walk("stopping before someone", [0, 0], [0, -4], [[0, -5]])
	await _meet()
	await _push()
	print("walking: %d failures" % _failed)
	quit(1 if _failed else 0)


func _person(id: String, at: Array) -> Actor:
	var actor := Actor.create({"id": id, "model": "Rama", "at": at})
	_stage.add_child(actor)
	return actor


func _clear() -> void:
	for child in _stage.get_children():
		child.free()


func _gap(one: Actor, other: Actor) -> float:
	return Vector2(one.global_position.x - other.global_position.x, one.global_position.z - other.global_position.z).length()


func _check(what: String, ok: bool, detail: String) -> void:
	print(("ok   " if ok else "FAIL ") + what + "  " + detail)
	if not ok:
		_failed += 1


func _walk(what: String, from: Array, to: Array, standing: Array) -> void:
	var walker := _person("Walker", from)
	var others: Array[Actor] = []
	for at: Array in standing:
		others.append(_person("P%d" % others.size(), at))
	await physics_frame
	walker.walk_to(Vector3(to[0], 0, to[1]), 2.5)
	var least := INF
	for i in 420:
		await physics_frame
		for other in others:
			least = minf(least, _gap(walker, other))
		if not walker.is_walking():
			break
	var missed := Vector2(walker.global_position.x - to[0], walker.global_position.z - to[1]).length()
	_check(what, least > NEAR and missed < 0.4, "nearest %.2f, missed the goal by %.2f" % [least, missed])
	_clear()


func _meet() -> void:
	var one := _person("One", [0, 0])
	var two := _person("Two", [0, -8])
	await physics_frame
	one.walk_to(Vector3(0, 0, -8), 2.5)
	two.walk_to(Vector3(0, 0, 0), 2.5)
	var least := INF
	for i in 420:
		await physics_frame
		least = minf(least, _gap(one, two))
	_check("two who meet on the road", least > NEAR and one.global_position.z < -7.6 and two.global_position.z > -0.4, "nearest %.2f" % least)
	_clear()


func _push() -> void:
	var one := _person("One", [0, 0])
	var two := _person("Two", [0, -3])
	await physics_frame
	var least := INF
	for i in 180:
		one.drive = Vector3(0, 0, -4)
		await physics_frame
		least = minf(least, _gap(one, two))
	_check("the player runs at someone", least > NEAR and one.global_position.z < -4.0, "nearest %.2f, came to %.1f" % [least, one.global_position.z])
	_clear()
