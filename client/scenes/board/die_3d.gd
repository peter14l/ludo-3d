class_name Die3D
extends Node3D
## Carved ivory 3D die with recessed ebony pips and deterministic landing orientation (T-023).
## Local face normals: +Y = 1, -Y = 6, +Z = 2, -Z = 5, +X = 3, -X = 4.

const SIZE := 0.72
const HALF := SIZE * 0.5
const ROLL_DURATION := 0.70

var _mesh_root: Node3D
var _rest_position: Vector3 = Vector3.ZERO
var _spin_tween: Tween
var _arc_tween: Tween


static func target_rotation_degrees(value: int) -> Vector3:
	match value:
		1: return Vector3(0.0, 0.0, 0.0)
		2: return Vector3(-90.0, 0.0, 0.0)
		3: return Vector3(0.0, 0.0, 90.0)
		4: return Vector3(0.0, 0.0, -90.0)
		5: return Vector3(90.0, 0.0, 0.0)
		6: return Vector3(180.0, 0.0, 0.0)
		_: return Vector3.ZERO


static func face_up_normal(value: int) -> Vector3:
	var deg := target_rotation_degrees(value)
	var b := Basis.from_euler(Vector3(deg_to_rad(deg.x), deg_to_rad(deg.y), deg_to_rad(deg.z)))
	var local_normals := {
		1: Vector3.UP,
		2: Vector3.BACK,
		3: Vector3.RIGHT,
		4: Vector3.LEFT,
		5: Vector3.FORWARD,
		6: Vector3.DOWN,
	}
	return b * (local_normals.get(value, Vector3.UP) as Vector3)


func _ready() -> void:
	_rest_position = position
	_build_die()


func _build_die() -> void:
	_mesh_root = Node3D.new()
	add_child(_mesh_root)

	var ivory := BoardTextures.make_lacquer_material(Color("d8ccb4"), 313, 0.34)
	var pip_mat := StandardMaterial3D.new()
	pip_mat.albedo_color = Color("171c28")
	pip_mat.roughness = 0.55

	# Core slightly inset block + chamfer spheres/cylinders for rounded bone die look.
	var core := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(SIZE, SIZE, SIZE)
	core.mesh = box
	core.material_override = ivory
	_mesh_root.add_child(core)

	# Slight edge trim strips with small bevel spheres at the 8 corners.
	var edge_r := 0.055
	var inset := HALF - edge_r
	var corner_mesh := SphereMesh.new()
	corner_mesh.radius = edge_r
	corner_mesh.height = edge_r * 2.0
	corner_mesh.radial_segments = 10
	corner_mesh.rings = 6
	for sx: int in [-1, 1]:
		for sy: int in [-1, 1]:
			for sz: int in [-1, 1]:
				var c := MeshInstance3D.new()
				c.mesh = corner_mesh
				c.material_override = ivory
				c.position = Vector3(sx * inset, sy * inset, sz * inset)
				_mesh_root.add_child(c)

	var pip_mesh := CylinderMesh.new()
	pip_mesh.top_radius = 0.068
	pip_mesh.bottom_radius = 0.068
	pip_mesh.height = 0.02
	pip_mesh.radial_segments = 14

	var d := 0.165
	var pip_layouts := {
		1: [Vector2(0, 0)],
		2: [Vector2(-d, -d), Vector2(d, d)],
		3: [Vector2(-d, -d), Vector2(0, 0), Vector2(d, d)],
		4: [Vector2(-d, -d), Vector2(d, -d), Vector2(-d, d), Vector2(d, d)],
		5: [Vector2(-d, -d), Vector2(d, -d), Vector2(0, 0), Vector2(-d, d), Vector2(d, d)],
		6: [Vector2(-d, -d), Vector2(d, -d), Vector2(-d, 0), Vector2(d, 0), Vector2(-d, d), Vector2(d, d)],
	}

	_add_face_pips(pip_mesh, pip_mat, pip_layouts[1], Vector3.UP, Vector3.ZERO)
	_add_face_pips(pip_mesh, pip_mat, pip_layouts[6], Vector3.DOWN, Vector3(180, 0, 0))
	_add_face_pips(pip_mesh, pip_mat, pip_layouts[2], Vector3.BACK, Vector3(90, 0, 0))
	_add_face_pips(pip_mesh, pip_mat, pip_layouts[5], Vector3.FORWARD, Vector3(-90, 0, 0))
	_add_face_pips(pip_mesh, pip_mat, pip_layouts[3], Vector3.RIGHT, Vector3(0, 0, -90))
	_add_face_pips(pip_mesh, pip_mat, pip_layouts[4], Vector3.LEFT, Vector3(0, 0, 90))


func _add_face_pips(
	pip_mesh: Mesh,
	pip_mat: Material,
	coords: Array,
	normal: Vector3,
	face_rot_deg: Vector3
) -> void:
	var holder := Node3D.new()
	holder.position = normal * (HALF + 0.002)
	holder.rotation_degrees = face_rot_deg
	_mesh_root.add_child(holder)
	for pt: Vector2 in coords:
		var pip := MeshInstance3D.new()
		pip.mesh = pip_mesh
		pip.material_override = pip_mat
		pip.position = Vector3(pt.x, 0.0, pt.y)
		holder.add_child(pip)


func roll_to(value: int, reduce_motion: bool = false, on_landed: Callable = Callable()) -> void:
	if _mesh_root == null:
		return
	if _spin_tween != null and _spin_tween.is_valid():
		_spin_tween.kill()
	if _arc_tween != null and _arc_tween.is_valid():
		_arc_tween.kill()
	var target_deg := target_rotation_degrees(value)
	var target_rad := Vector3(deg_to_rad(target_deg.x), deg_to_rad(target_deg.y), deg_to_rad(target_deg.z))
	if reduce_motion:
		_mesh_root.rotation = target_rad
		position = _rest_position
		if on_landed.is_valid():
			on_landed.call()
		return

	# Physics-like multi-bounce tumble inside the felt tray (always settles on target face).
	var kick := Vector3(randf_range(-0.42, 0.42), 0.0, randf_range(-0.42, 0.42))
	var start_pos := _rest_position + kick * 0.75 + Vector3(0.0, 0.15, 0.0)
	position = start_pos
	var start_rot := _mesh_root.rotation
	var spin_rad := target_rad + Vector3(TAU * 2.0, TAU * 1.0, TAU * 2.0)
	_mesh_root.rotation = start_rot

	_spin_tween = create_tween()
	_spin_tween.tween_property(_mesh_root, "rotation", spin_rad, ROLL_DURATION)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_spin_tween.tween_callback(func() -> void:
		_mesh_root.rotation = target_rad
	)

	var mid_pos := _rest_position - kick * 0.30
	_arc_tween = create_tween()
	_arc_tween.tween_property(self, "position", Vector3((start_pos.x + mid_pos.x) * 0.5, _rest_position.y + 1.55, (start_pos.z + mid_pos.z) * 0.5), ROLL_DURATION * 0.32)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_arc_tween.tween_property(self, "position", Vector3(mid_pos.x, _rest_position.y, mid_pos.z), ROLL_DURATION * 0.24)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_arc_tween.tween_property(self, "position", Vector3((mid_pos.x + _rest_position.x) * 0.5, _rest_position.y + 0.52, (mid_pos.z + _rest_position.z) * 0.5), ROLL_DURATION * 0.16)\
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_arc_tween.tween_property(self, "position", _rest_position, ROLL_DURATION * 0.18)\
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_arc_tween.tween_callback(func() -> void:
		position = _rest_position
		if on_landed.is_valid():
			on_landed.call()
	)
