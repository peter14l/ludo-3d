class_name TokenMesh
extends Node3D
## Turned wooden Ludo pawn with brushed brass collar and seat-specific crown shape (T-021).
## Seat shapes match docs/DESIGN.md: 0 circle/sphere, 1 triangle/prism, 2 square/cube, 3 diamond.

signal clicked(seat: int, token_index: int)

var seat: int = 0
var token_index: int = 0
var _highlight_ring: MeshInstance3D
var _body_root: Node3D
var _body_meshes: Array[MeshInstance3D] = []
var _metal_meshes: Array[MeshInstance3D] = []
var _crown_mesh: MeshInstance3D
var _is_legal: bool = false
var _pulse_time: float = 0.0


func setup(
	p_seat: int,
	p_index: int,
	body_mat: Material,
	metal_mat: Material,
	crown_mat: Material = null
) -> void:
	seat = p_seat
	token_index = p_index
	name = "Token_%d_%d" % [seat, token_index]

	_body_root = Node3D.new()
	add_child(_body_root)

	# Weighted turned base.
	var base := MeshInstance3D.new()
	var base_mesh := CylinderMesh.new()
	base_mesh.top_radius = 0.19
	base_mesh.bottom_radius = 0.24
	base_mesh.height = 0.10
	base_mesh.radial_segments = 20
	base.mesh = base_mesh
	base.material_override = body_mat
	base.position.y = 0.05
	_body_root.add_child(base)
	_body_meshes.append(base)

	# Brushed brass inlay collar.
	var collar := MeshInstance3D.new()
	var collar_mesh := TorusMesh.new()
	collar_mesh.inner_radius = 0.155
	collar_mesh.outer_radius = 0.205
	collar_mesh.rings = 20
	collar_mesh.ring_segments = 10
	collar.mesh = collar_mesh
	collar.material_override = metal_mat
	collar.position.y = 0.10
	_body_root.add_child(collar)
	_metal_meshes.append(collar)

	# Tapered waist/stem.
	var stem := MeshInstance3D.new()
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.095
	stem_mesh.bottom_radius = 0.165
	stem_mesh.height = 0.34
	stem_mesh.radial_segments = 18
	stem.mesh = stem_mesh
	stem.material_override = body_mat
	stem.position.y = 0.27
	_body_root.add_child(stem)
	_body_meshes.append(stem)

	# Neck ring.
	var neck := MeshInstance3D.new()
	var neck_mesh := TorusMesh.new()
	neck_mesh.inner_radius = 0.075
	neck_mesh.outer_radius = 0.115
	neck_mesh.rings = 16
	neck_mesh.ring_segments = 8
	neck.mesh = neck_mesh
	neck.material_override = metal_mat
	neck.position.y = 0.44
	_body_root.add_child(neck)
	_metal_meshes.append(neck)

	# Seat-distinct glossy crystal/enamel crown emblem.
	var crown := MeshInstance3D.new()
	crown.material_override = crown_mat if crown_mat != null else body_mat
	_crown_mesh = crown
	crown.position.y = 0.56
	match seat:
		0:
			var sp := SphereMesh.new()
			sp.radius = 0.135
			sp.height = 0.27
			sp.radial_segments = 18
			sp.rings = 10
			crown.mesh = sp
		1:
			var pr := PrismMesh.new()
			pr.size = Vector3(0.24, 0.24, 0.24)
			crown.mesh = pr
			crown.position.y = 0.55
		2:
			var bx := BoxMesh.new()
			bx.size = Vector3(0.20, 0.20, 0.20)
			crown.mesh = bx
			crown.rotation_degrees = Vector3(0.0, 45.0, 0.0)
			crown.position.y = 0.54
		3:
			var dm := SphereMesh.new()
			dm.radius = 0.145
			dm.height = 0.29
			dm.radial_segments = 4
			dm.rings = 2
			crown.mesh = dm
			crown.position.y = 0.56
		4:
			var pent := CylinderMesh.new()
			pent.top_radius = 0.125
			pent.bottom_radius = 0.125
			pent.height = 0.16
			pent.radial_segments = 5
			crown.mesh = pent
			crown.position.y = 0.54
		5:
			var hx := CylinderMesh.new()
			hx.top_radius = 0.125
			hx.bottom_radius = 0.125
			hx.height = 0.16
			hx.radial_segments = 6
			crown.mesh = hx
			crown.position.y = 0.54
	_body_root.add_child(crown)

	# Highlight ring shown under legal tokens.
	_highlight_ring = MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.245
	ring_mesh.outer_radius = 0.295
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 10
	_highlight_ring.mesh = ring_mesh
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("f6d475")
	ring_mat.metallic = 0.85
	ring_mat.roughness = 0.2
	ring_mat.emission_enabled = true
	ring_mat.emission = Color("f2b21b")
	ring_mat.emission_energy_multiplier = 0.85
	_highlight_ring.material_override = ring_mat
	_highlight_ring.position.y = 0.025
	_highlight_ring.visible = false
	add_child(_highlight_ring)

	# Click/tap collider.
	var body := StaticBody3D.new()
	body.input_ray_pickable = true
	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.30
	shape.height = 0.78
	col.shape = shape
	col.position.y = 0.39
	body.add_child(col)
	body.input_event.connect(_on_input_event)
	add_child(body)


func apply_style(body_mat: Material, metal_mat: Material, crown_mat: Material) -> void:
	for mi: MeshInstance3D in _body_meshes:
		mi.material_override = body_mat
	for mi: MeshInstance3D in _metal_meshes:
		mi.material_override = metal_mat
	if _crown_mesh != null:
		_crown_mesh.material_override = crown_mat


func set_legal(legal: bool) -> void:
	_is_legal = legal
	if _highlight_ring != null:
		_highlight_ring.visible = legal
	if not legal and _body_root != null:
		_body_root.position.y = 0.0


func _process(delta: float) -> void:
	if not _is_legal or _body_root == null:
		return
	_pulse_time += delta * 5.0
	_body_root.position.y = (sin(_pulse_time) * 0.5 + 0.5) * 0.075
	if _highlight_ring != null:
		var s := 1.0 + sin(_pulse_time) * 0.06
		_highlight_ring.scale = Vector3(s, 1.0, s)


func _on_input_event(_camera: Node, event: InputEvent, _pos: Vector3, _normal: Vector3, _shape_idx: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(seat, token_index)
	elif event is InputEventScreenTouch and event.pressed:
		clicked.emit(seat, token_index)
