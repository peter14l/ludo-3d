class_name SnakesBoardBuilder
extends RefCounted
## Builds a procedural 3D heirloom 10x10 Snake & Ladder board with numbered
## tiles, wooden/brass ladders, and sinuous curved snake meshes.
## Zero external assets; reuses the active board materials.


static func build_board(
	parent: Node3D,
	cream_mat: StandardMaterial3D,
	alt_mat: StandardMaterial3D,
	rail_mat: StandardMaterial3D,
	brass_mat: StandardMaterial3D,
	frame_mat: StandardMaterial3D,
) -> Node3D:
	var root := Node3D.new()
	root.name = "SnakesBoardRoot"
	parent.add_child(root)

	var span := SnakesBoardLayout.board_span()
	var frame_box := MeshInstance3D.new()
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(span + 0.9, 0.34, span + 0.9)
	frame_box.mesh = frame_mesh
	frame_box.material_override = frame_mat
	frame_box.position = Vector3(0.0, 0.0, 0.0)
	root.add_child(frame_box)

	# 10x10 numbered checker surface rendered cleanly onto one crisp ImageTexture.
	var surface := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(span, span)
	surface.mesh = plane
	surface.position = Vector3(0.0, SnakesBoardLayout.BOARD_TOP_Y + 0.002, 0.0)
	var surface_mat := StandardMaterial3D.new()
	surface_mat.albedo_texture = _build_grid_texture()
	surface_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	surface_mat.roughness = 0.38
	surface_mat.metallic = 0.04
	surface.material_override = surface_mat
	root.add_child(surface)

	# Chamfered corner brass medallions and rounded perimeter edging.
	var corner_off := span * 0.5 + 0.36
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var cap := MeshInstance3D.new()
			var cap_mesh := CylinderMesh.new()
			cap_mesh.top_radius = 0.17
			cap_mesh.bottom_radius = 0.22
			cap_mesh.height = 0.38
			cap_mesh.radial_segments = 24
			cap.mesh = cap_mesh
			cap.material_override = brass_mat
			cap.position = Vector3(sx * corner_off, 0.02, sz * corner_off)
			root.add_child(cap)

	var edge_off := span * 0.5 + 0.34
	for axis: int in range(2):
		for sign_val: float in [-1.0, 1.0]:
			var rod := MeshInstance3D.new()
			var rod_mesh := CylinderMesh.new()
			rod_mesh.top_radius = 0.055
			rod_mesh.bottom_radius = 0.055
			rod_mesh.height = span + 0.68
			rod_mesh.radial_segments = 12
			rod.mesh = rod_mesh
			rod.material_override = brass_mat
			if axis == 0:
				rod.position = Vector3(0.0, 0.17, sign_val * edge_off)
				rod.rotation = Vector3(PI * 0.5, 0.0, 0.0)
			else:
				rod.position = Vector3(sign_val * edge_off, 0.17, 0.0)
				rod.rotation = Vector3(0.0, 0.0, PI * 0.5)
			root.add_child(rod)

	# Off-board waiting tray bar along the bottom edge (for pawns waiting for a 6).
	var tray := MeshInstance3D.new()
	var tray_mesh := BoxMesh.new()
	tray_mesh.size = Vector3(9.4, 0.14, 0.92)
	tray.mesh = tray_mesh
	tray.material_override = rail_mat
	tray.position = Vector3(0.0, 0.10, span * 0.5 + 0.85)
	root.add_child(tray)

	var tray_lip := MeshInstance3D.new()
	var lip_mesh := CylinderMesh.new()
	lip_mesh.top_radius = 0.045
	lip_mesh.bottom_radius = 0.045
	lip_mesh.height = 9.4
	lip_mesh.radial_segments = 12
	tray_lip.mesh = lip_mesh
	tray_lip.material_override = alt_mat if cream_mat == null else rail_mat
	tray_lip.position = Vector3(0.0, 0.17, span * 0.5 + 1.29)
	tray_lip.rotation = Vector3(0.0, 0.0, PI * 0.5)
	root.add_child(tray_lip)

	for s in range(6):
		var pad := MeshInstance3D.new()
		var pad_mesh := CylinderMesh.new()
		pad_mesh.top_radius = 0.30
		pad_mesh.bottom_radius = 0.32
		pad_mesh.height = 0.03
		pad_mesh.radial_segments = 24
		pad.mesh = pad_mesh
		var pad_mat := StandardMaterial3D.new()
		pad_mat.albedo_color = Tokens.SEAT_COLORS[s].darkened(0.25)
		pad_mat.roughness = 0.45
		pad.material_override = pad_mat
		var off_pos := SnakesBoardLayout.off_board_position(s, 0.175)
		pad.position = off_pos
		root.add_child(pad)

	# Soft rounded brass edging around the playing surface instead of a sharp trim slab.
	for axis: int in range(2):
		for sign_val: float in [-1.0, 1.0]:
			var trim := MeshInstance3D.new()
			var trim_mesh := CylinderMesh.new()
			trim_mesh.top_radius = 0.032
			trim_mesh.bottom_radius = 0.032
			trim_mesh.height = span + 0.04
			trim_mesh.radial_segments = 10
			trim.mesh = trim_mesh
			trim.material_override = brass_mat
			if axis == 0:
				trim.position = Vector3(0.0, SnakesBoardLayout.BOARD_TOP_Y - 0.004, sign_val * (span * 0.5 + 0.015))
				trim.rotation = Vector3(PI * 0.5, 0.0, 0.0)
			else:
				trim.position = Vector3(sign_val * (span * 0.5 + 0.015), SnakesBoardLayout.BOARD_TOP_Y - 0.004, 0.0)
				trim.rotation = Vector3(0.0, 0.0, PI * 0.5)
			root.add_child(trim)

	# Soft ink numbers (1..100) flat on each tile.
	for sq in range(1, 101):
		var lbl := Label3D.new()
		lbl.text = str(sq)
		lbl.font_size = 40
		lbl.pixel_size = 0.0052
		lbl.modulate = Tokens.TILE_INK if sq != 100 else Tokens.GOAL_INK
		lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		var pos := SnakesBoardLayout.square_world_position(sq, SnakesBoardLayout.BOARD_TOP_Y + 0.012)
		lbl.position = pos + Vector3(-0.30, 0.0, -0.28)
		root.add_child(lbl)

	# 8 Ladders (rounded wooden rails + brass rungs).
	for from_key: Variant in SnakesRules.LADDERS.keys():
		var from_sq := int(from_key)
		var to_sq := int(SnakesRules.LADDERS[from_key])
		_add_ladder(root, from_sq, to_sq, rail_mat, brass_mat)

	# 8 Snakes (single continuous curved tubular bodies with head and eyes).
	var s_idx := 0
	for from_key: Variant in SnakesRules.SNAKES.keys():
		var head_sq := int(from_key)
		var tail_sq := int(SnakesRules.SNAKES[from_key])
		_add_snake(root, head_sq, tail_sq, Tokens.SNAKE_PALETTE[s_idx % Tokens.SNAKE_PALETTE.size()], brass_mat, s_idx)
		s_idx += 1

	return root


static func _add_ladder(
	parent: Node3D,
	from_sq: int,
	to_sq: int,
	rail_mat: StandardMaterial3D,
	rung_mat: StandardMaterial3D,
) -> void:
	var a := SnakesBoardLayout.square_world_position(from_sq, SnakesBoardLayout.BOARD_TOP_Y + 0.06)
	var b := SnakesBoardLayout.square_world_position(to_sq, SnakesBoardLayout.BOARD_TOP_Y + 0.06)
	var dir := b - a
	var length := dir.length()
	if length < 0.05:
		return
	var mid := (a + b) * 0.5
	var flat_dir := Vector3(dir.x, 0.0, dir.z).normalized()
	var side := Vector3(-flat_dir.z, 0.0, flat_dir.x) * 0.22

	var angle_y := atan2(flat_dir.x, flat_dir.z)

	for sign_val: float in [-1.0, 1.0]:
		var rail_pos := mid + side * sign_val
		var rail := MeshInstance3D.new()
		var rail_mesh := CylinderMesh.new()
		rail_mesh.top_radius = 0.032
		rail_mesh.bottom_radius = 0.032
		rail_mesh.height = length
		rail_mesh.radial_segments = 12
		rail.mesh = rail_mesh
		rail.material_override = rail_mat
		rail.position = rail_pos
		rail.rotation = Vector3(PI * 0.5, angle_y, 0.0)
		parent.add_child(rail)
		for end_t: float in [0.0, 1.0]:
			var finial := MeshInstance3D.new()
			var finial_mesh := SphereMesh.new()
			finial_mesh.radius = 0.04
			finial_mesh.height = 0.08
			finial_mesh.radial_segments = 12
			finial_mesh.rings = 8
			finial.mesh = finial_mesh
			finial.material_override = rail_mat
			finial.position = a.lerp(b, end_t) + side * sign_val
			parent.add_child(finial)

	var rung_count := maxi(3, int(round(length / 0.55)))
	for i in range(1, rung_count):
		var t := float(i) / float(rung_count)
		var rung := MeshInstance3D.new()
		var rung_mesh := CylinderMesh.new()
		rung_mesh.top_radius = 0.026
		rung_mesh.bottom_radius = 0.026
		rung_mesh.height = 0.44
		rung_mesh.radial_segments = 12
		rung.mesh = rung_mesh
		rung.material_override = rung_mat
		rung.position = a.lerp(b, t)
		rung.rotation = Vector3(0.0, angle_y, PI * 0.5)
		parent.add_child(rung)


## Returns the exact centreline used to draw the snake, for token slide animations.
static func snake_centerline(head_sq: int, tail_sq: int, seed_idx: int = 0, rings: int = 48) -> Array[Vector3]:
	var head := SnakesBoardLayout.square_world_position(head_sq, SnakesBoardLayout.BOARD_TOP_Y + 0.10)
	var tail := SnakesBoardLayout.square_world_position(tail_sq, SnakesBoardLayout.BOARD_TOP_Y + 0.07)
	var dir := tail - head
	var flat_dir := Vector3(dir.x, 0.0, dir.z).normalized()
	var side := Vector3(-flat_dir.z, 0.0, flat_dir.x)
	var wave_sign := 1.0 if (seed_idx % 2 == 0) else -1.0
	var points: Array[Vector3] = []
	for i in range(rings + 1):
		var t := float(i) / float(rings)
		var wave := sin(t * PI * 3.0) * 0.28 * wave_sign * sin(t * PI)
		var lift := sin(t * PI) * 0.035
		points.append(head.lerp(tail, t) + side * wave + Vector3(0.0, lift, 0.0))
	return points


static func _add_snake(
	parent: Node3D,
	head_sq: int,
	tail_sq: int,
	body_color: Color,
	eye_mat: StandardMaterial3D,
	seed_idx: int,
) -> void:
	var head := SnakesBoardLayout.square_world_position(head_sq, SnakesBoardLayout.BOARD_TOP_Y + 0.10)
	var tail := SnakesBoardLayout.square_world_position(tail_sq, SnakesBoardLayout.BOARD_TOP_Y + 0.07)
	var dir := tail - head
	var length := dir.length()
	if length < 0.05:
		return
	var flat_dir := Vector3(dir.x, 0.0, dir.z).normalized()
	var side := Vector3(-flat_dir.z, 0.0, flat_dir.x)

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = body_color
	body_mat.roughness = 0.28
	body_mat.metallic = 0.14

	# One continuous smoothly-shaded tube along a sinuous curve: no segmented joints.
	var rings := maxi(32, int(round(length * 10.0)))
	var radial := 14
	var centerline := snake_centerline(head_sq, tail_sq, seed_idx, rings)
	var radii: Array[float] = []
	for i in range(rings + 1):
		var t := float(i) / float(rings)
		var taper := lerpf(0.095, 0.036, t)
		var end_round := minf(1.0, minf(t, 1.0 - t) * 18.0)
		radii.append(taper * sqrt(maxf(0.002, end_round)))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring_points: Array[PackedVector3Array] = []
	for i in range(rings + 1):
		var tangent: Vector3
		if i == 0:
			tangent = (centerline[1] - centerline[0]).normalized()
		elif i == rings:
			tangent = (centerline[rings] - centerline[rings - 1]).normalized()
		else:
			tangent = (centerline[i + 1] - centerline[i - 1]).normalized()
		var across := tangent.cross(Vector3.UP)
		if across.length_squared() < 0.0001:
			across = side
		across = across.normalized()
		var up_frame := across.cross(tangent).normalized()
		var ring := PackedVector3Array()
		for j in range(radial):
			var theta := TAU * float(j) / float(radial)
			var offset := (across * cos(theta) + up_frame * sin(theta)) * radii[i]
			ring.append(centerline[i] + offset)
		ring_points.append(ring)

	for i in range(rings):
		for j in range(radial):
			var j2 := (j + 1) % radial
			var a0 := ring_points[i][j]
			var a1 := ring_points[i + 1][j]
			var b0 := ring_points[i][j2]
			var b1 := ring_points[i + 1][j2]
			st.add_vertex(a0)
			st.add_vertex(a1)
			st.add_vertex(b0)
			st.add_vertex(b0)
			st.add_vertex(a1)
			st.add_vertex(b1)
	st.generate_normals()
	var body := MeshInstance3D.new()
	body.mesh = st.commit()
	body.material_override = body_mat
	parent.add_child(body)

	# Rounded snake head with two brass eyes facing forward.
	var head_mesh := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.15
	hs.height = 0.26
	head_mesh.mesh = hs
	head_mesh.material_override = body_mat
	head_mesh.position = head + Vector3(0.0, 0.03, 0.0)
	parent.add_child(head_mesh)

	for sx: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.032
		es.height = 0.064
		es.radial_segments = 12
		es.rings = 8
		eye.mesh = es
		eye.material_override = eye_mat
		eye.position = head + side * (0.07 * sx) - flat_dir * 0.07 + Vector3(0.0, 0.11, 0.0)
		parent.add_child(eye)


static func _build_grid_texture() -> ImageTexture:
	var cell_px := 96
	var size := cell_px * SnakesBoardLayout.GRID_SIZE
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Tokens.TILE_GROUT)

	var stamps := {
		"light": _make_tile_stamp(cell_px, Tokens.TILE_LIGHT),
		"dark": _make_tile_stamp(cell_px, Tokens.TILE_DARK),
		"ladder": _make_tile_stamp(cell_px, Tokens.TILE_LADDER),
		"snake": _make_tile_stamp(cell_px, Tokens.TILE_SNAKE),
		"goal": _make_tile_stamp(cell_px, Tokens.TILE_GOAL),
	}

	for sq in range(1, 101):
		var g := SnakesBoardLayout.square_to_grid(sq)
		var kind := "light" if ((g.x + g.y) % 2 == 0) else "dark"
		if sq == 100:
			kind = "goal"
		elif SnakesRules.LADDERS.has(sq):
			kind = "ladder"
		elif SnakesRules.SNAKES.has(sq):
			kind = "snake"
		img.blend_rect(stamps[kind], Rect2i(0, 0, cell_px, cell_px), Vector2i(g.x * cell_px, g.y * cell_px))

	# Mipmaps keep the checkerboard soft and free of aliasing at oblique camera angles.
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _make_tile_stamp(cell_px: int, base_col: Color) -> Image:
	var stamp := Image.create(cell_px, cell_px, false, Image.FORMAT_RGBA8)
	var center := cell_px * 0.5
	var corner_r := cell_px * 0.10
	var inner := center - 1.5 - corner_r
	for py in range(cell_px):
		for px in range(cell_px):
			var dx := absf(float(px) + 0.5 - center) - inner
			var dy := absf(float(py) + 0.5 - center) - inner
			var dist := Vector2(maxf(dx, 0.0), maxf(dy, 0.0)).length() + minf(maxf(dx, dy), 0.0) - corner_r
			var alpha := clampf(0.5 - dist, 0.0, 1.0)
			if alpha > 0.0:
				var sheen := (1.0 - (float(px) + float(py)) / float(cell_px * 2)) * 0.045
				var col := base_col.lightened(sheen)
				col.a = alpha
				stamp.set_pixel(px, py, col)
	return stamp
