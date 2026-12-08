extends Node3D
## Runtime adapter for the MIT mg-prop-hunt JSON maps.
## Geometry is rebuilt locally on every peer so LAN clients share the same map.
@export_file("*.json") var map_file: String = ""

const MATERIALS := {
	"wood_floor": Color("#806044"), "parquet": Color("#9a7049"), "gym": Color("#777d83"),
	"tile": Color("#b8b9b5"), "tile_check": Color("#a6a6a0"), "tile_small": Color("#c4c2b9"),
	"carpet": Color("#626b78"), "paint": Color("#dedbd0"), "plaster": Color("#d2c9b9"),
	"ceiling": Color("#e5e2d9"), "brick": Color("#9b6250"), "stone": Color("#777b7d"),
	"concrete": Color("#85888b"), "sidewalk": Color("#a3a09a"), "asphalt": Color("#45494d"),
	"grass": Color("#66834b"), "dirt": Color("#80694d"), "sand": Color("#c6ae7b"),
	"rubber": Color("#34383d"), "roof": Color("#66534b"), "wood": Color("#8b6847"),
	"metal": Color("#697782"), "locker": Color("#4d708c"), "chalkboard": Color("#304c43"),
	"whiteboard": Color("#e5e6e2"), "glass": Color("#91b8c5"), "water": Color("#438fae"),
	"line": Color("#e8d78a"), "hedge": Color("#466d3e"), "fabric": Color("#8a6f73"),
	"flat": Color("#a6a6a6")
}

func _ready() -> void:
	_build()

func _build() -> void:
	if map_file.is_empty():
		push_error("[map] JSON path is empty")
		return
	var file := FileAccess.open(map_file, FileAccess.READ)
	if file == null:
		push_error("[map] Cannot open " + map_file)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		push_error("[map] Invalid JSON: " + map_file)
		return
	var data: Dictionary = parsed
	for item in data.get("boxes", []):
		_add_box(item)
	for item in data.get("props", []):
		_add_prop(item)
	for item in data.get("lights", []):
		_add_light(item)
	print("[map] loaded %s: %d boxes, %d props" % [data.get("name", map_file), data.get("boxes", []).size(), data.get("props", []).size()])

func _vec3(value: Variant, fallback: Vector3 = Vector3.ZERO) -> Vector3:
	if value is Array and value.size() >= 3:
		return Vector3(float(value[0]), float(value[1]), float(value[2]))
	return fallback

func _tint(base: Color, value: Variant) -> Color:
	if value is Array and value.size() >= 3:
		return Color(base.r * float(value[0]), base.g * float(value[1]), base.b * float(value[2]), base.a)
	return base

func _material(mat_name: String, tint: Variant = null) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _tint(MATERIALS.get(mat_name, MATERIALS["flat"]), tint)
	if mat_name == "glass" or mat_name == "water":
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 0.48 if mat_name == "glass" else 0.72
		mat.roughness = 0.18
	elif mat_name == "metal":
		mat.metallic = 0.45
		mat.roughness = 0.42
	else:
		mat.roughness = 0.82
	return mat

func _add_box(item: Dictionary) -> void:
	var size := _vec3(item.get("size", [1, 1, 1]), Vector3.ONE)
	size = Vector3(maxf(size.x, 0.02), maxf(size.y, 0.02), maxf(size.z, 0.02))
	var at := _vec3(item.get("at", [0, 0, 0]))
	var yaw := deg_to_rad(float(item.get("yaw", 0.0)))
	var visible_box := bool(item.get("visible", true))
	var solid := bool(item.get("solid", true))
	var root: Node3D
	if solid:
		var body := StaticBody3D.new()
		body.position = at
		body.rotation.y = yaw
		body.collision_layer = 1
		body.collision_mask = 1
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
		root = body
	else:
		root = Node3D.new()
		root.position = at
		root.rotation.y = yaw
	add_child(root)
	if visible_box:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = size
		mesh.mesh = box
		mesh.material_override = _material(String(item.get("mat", "flat")), item.get("tint"))
		root.add_child(mesh)

func _add_prop(item: Dictionary) -> void:
	var prop_id := String(item.get("id", "prop"))
	var at := _vec3(item.get("at", [0, 0, 0]))
	var yaw := deg_to_rad(float(item.get("yaw", 0.0)))
	var dims := _prop_size(prop_id)
	var body := StaticBody3D.new()
	body.position = at + Vector3(0, dims.y * 0.5, 0)
	body.rotation.y = yaw
	body.collision_layer = 1
	body.collision_mask = 1
	var collision := CollisionShape3D.new()
	if prop_id.contains("tree") or prop_id.contains("pine"):
		var capsule := CylinderShape3D.new()
		capsule.radius = maxf(dims.x * 0.18, 0.16)
		capsule.height = dims.y
		collision.shape = capsule
	else:
		var shape := BoxShape3D.new()
		shape.size = dims
		collision.shape = shape
	body.add_child(collision)
	add_child(body)
	if prop_id.contains("tree") or prop_id.contains("pine"):
		var trunk := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = maxf(dims.x * 0.10, 0.12)
		trunk_mesh.bottom_radius = maxf(dims.x * 0.16, 0.18)
		trunk_mesh.height = dims.y * 0.62
		trunk.mesh = trunk_mesh
		trunk.position.y = -dims.y * 0.19
		trunk.material_override = _material("wood")
		body.add_child(trunk)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = dims.x * 0.48
		crown_mesh.height = dims.x * 0.95
		crown.mesh = crown_mesh
		crown.position.y = dims.y * 0.22
		crown.material_override = _material("hedge")
		body.add_child(crown)
	elif prop_id.contains("rock") or prop_id.contains("stone"):
		var rock := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = maxf(dims.x, dims.z) * 0.48
		sphere.height = dims.y
		rock.mesh = sphere
		rock.material_override = _material("stone")
		body.add_child(rock)
	else:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = dims
		mesh.mesh = box
		mesh.material_override = _material(_prop_material(prop_id))
		body.add_child(mesh)

func _prop_size(prop_id: String) -> Vector3:
	var s := prop_id.to_lower()
	if s.contains("tree") or s.contains("pine"):
		return Vector3(3.2, 7.0 if s.contains("tree") else 5.5, 3.2)
	if s.contains("sofa") or s.contains("couch"):
		return Vector3(2.4, 0.9, 1.0)
	if s.contains("desk") or s.contains("table"):
		return Vector3(1.5, 0.9, 0.9)
	if s.contains("bed"):
		return Vector3(2.0, 0.65, 1.5)
	if s.contains("chair") or s.contains("stool"):
		return Vector3(0.65, 0.9, 0.65)
	if s.contains("cabinet") or s.contains("locker") or s.contains("shelf"):
		return Vector3(0.9, 1.8, 0.45)
	if s.contains("lamp") or s.contains("plant"):
		return Vector3(0.45, 1.1, 0.45)
	if s.contains("rock") or s.contains("stone"):
		return Vector3(1.2, 0.8, 1.0)
	if s.contains("lily"):
		return Vector3(0.9, 0.12, 0.9)
	return Vector3(0.8, 0.8, 0.8)

func _prop_material(prop_id: String) -> String:
	var s := prop_id.to_lower()
	if s.begins_with("nature_"):
		return "hedge" if s.contains("plant") or s.contains("tree") else "stone"
	if s.contains("metal") or s.contains("locker"):
		return "metal"
	if s.contains("sofa") or s.contains("couch") or s.contains("chair"):
		return "fabric"
	if s.contains("wood") or s.contains("desk") or s.contains("table") or s.contains("bed"):
		return "wood"
	return "paint"

func _add_light(item: Dictionary) -> void:
	var light := OmniLight3D.new()
	light.position = _vec3(item.get("at", [0, 2, 0]))
	light.omni_range = float(item.get("range", 8.0))
	light.light_energy = float(item.get("energy", 1.0))
	var c: Variant = item.get("colour", [1.0, 0.95, 0.85])
	if c is Array and c.size() >= 3:
		light.light_color = Color(float(c[0]), float(c[1]), float(c[2]))
	add_child(light)
