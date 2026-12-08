extends Node3D
## Kenney Mini Arena — CC0 modular low-poly environment.

const ASSET := "res://assets/maps/kenney_mini_arena/"
const FLOOR_SIZE := 42.0
var _stone: StandardMaterial3D

func _ready() -> void:
	_stone = StandardMaterial3D.new()
	_stone.albedo_color = Color(0.36, 0.39, 0.43)
	_stone.roughness = 0.9
	_build_floor()
	_build_perimeter()
	_build_cover()
	_place_props()

func _build_floor() -> void:
	var body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(FLOOR_SIZE, FLOOR_SIZE)
	mesh.mesh = plane
	body.add_child(mesh)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(FLOOR_SIZE, 0.4, FLOOR_SIZE)
	cs.shape = shape
	cs.position.y = -0.2
	body.add_child(cs)
	add_child(body)

func _build_perimeter() -> void:
	var h := FLOOR_SIZE * 0.5
	for i in range(-8, 9):
		var p := float(i) * 2.35
		_wall(Vector3(p, 1.5, -h), Vector3(2.35, 3.0, 0.5))
		_wall(Vector3(p, 1.5, h), Vector3(2.35, 3.0, 0.5))
		_wall(Vector3(-h, 1.5, p), Vector3(0.5, 3.0, 2.35))
		_wall(Vector3(h, 1.5, p), Vector3(0.5, 3.0, 2.35))
	for corner in [Vector3(-19, 0, -19), Vector3(19, 0, -19), Vector3(-19, 0, 19), Vector3(19, 0, 19)]:
		_asset("column.glb", corner, Vector3.ONE * 1.5)
	_asset("wall-gate.glb", Vector3(0, 0, -20), Vector3.ONE * 2.0)

func _build_cover() -> void:
	var segments := [
		[Vector3(-10, 1.35, -10), Vector3(9, 2.7, 0.5)],
		[Vector3(7, 1.35, -10), Vector3(9, 2.7, 0.5)],
		[Vector3(-4, 1.35, 1), Vector3(0.5, 2.7, 12)],
		[Vector3(10, 1.35, 5), Vector3(12, 2.7, 0.5)],
		[Vector3(-12, 1.35, 10), Vector3(0.5, 2.7, 9)],
		[Vector3(2, 1.35, 12), Vector3(10, 2.7, 0.5)],
		[Vector3(14, 1.35, -4), Vector3(0.5, 2.7, 10)],
		[Vector3(-14, 1.35, -2), Vector3(7, 2.7, 0.5)]
	]
	for item in segments:
		_wall(item[0], item[1])
		_asset("wall.glb", item[0], Vector3.ONE * 1.7, 90.0 if item[1].x < item[1].z else 0.0)

func _place_props() -> void:
	_asset("statue.glb", Vector3(0, 0, 0), Vector3.ONE * 1.5)
	_asset("banner.glb", Vector3(-16, 0, 0), Vector3.ONE * 1.5)
	_asset("tree.glb", Vector3(15, 0, 14), Vector3.ONE * 1.7)
	_asset("tree.glb", Vector3(-15, 0, 14), Vector3.ONE * 1.4)
	_asset("bricks.glb", Vector3(-12, 0, -14), Vector3.ONE * 1.8)
	_asset("bricks.glb", Vector3(12, 0, 12), Vector3.ONE * 1.8)
	_asset("stairs.glb", Vector3(0, 0, 16), Vector3.ONE * 2.0)

func _wall(pos: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _stone
	body.add_child(mesh)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

func _asset(file: String, pos: Vector3, scale_value: Vector3, yaw: float = 0.0) -> void:
	var path := ASSET + file
	if not ResourceLoader.exists(path):
		push_warning("[mini_arena] missing asset: " + path)
		return
	var packed := load(path) as PackedScene
	if packed == null:
		push_warning("[mini_arena] failed to load: " + path)
		return
	var instance := packed.instantiate() as Node3D
	if instance == null:
		return
	instance.position = pos
	instance.scale = scale_value
	instance.rotation_degrees.y = yaw
	add_child(instance)
