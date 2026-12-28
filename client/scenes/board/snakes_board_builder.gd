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
	surface_mat.roughness = 0.38
	surface_mat.metallic = 0.04
	surface.material_override = surface_mat
	root.add_child(surface)

	# Raised bevelled corner brass caps to echo the heirloom Ludo frame.
	var corner_off := span * 0.5 + 0.36
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var cap := MeshInstance3D.new()
			var cap_mesh := BoxMesh.new()
			cap_mesh.size = Vector3(0.28, 0.38, 0.28)
			cap.mesh = cap_mesh
			cap.material_override = brass_mat
			cap.position = Vector3(sx * corner_off, 0.02, sz * corner_off)
			root.add_child(cap)

	# Off-board waiting tray bar along the bottom edge (for pawns waiting for a 6).
	var tray := MeshInstance3D.new()
	var tray_mesh := BoxMesh.new()
	tray_mesh.size = Vector3(9.4, 0.14, 0.92)
	tray.mesh = tray_mesh
	tray.material_override = rail_mat
	tray.position = Vector3(0.0, 0.10, span * 0.5 + 0.85)
	root.add_child(tray)

	for s in range(6):
		var pad := MeshInstance3D.new()
		var pad_mesh := CylinderMesh.new()
		pad_mesh.top_radius = 0.30
		pad_mesh.bottom_radius = 0.32
		pad_mesh.height = 0.03
		pad.mesh = pad_mesh
		var pad_mat := StandardMaterial3D.new()
		pad_mat.albedo_color = Tokens.SEAT_COLORS[s].darkened(0.25)
		pad_mat.roughness = 0.45
		pad.material_override = pad_mat
		var off_pos := SnakesBoardLayout.off_board_position(s, 0.175)
		pad.position = off_pos
		root.add_child(pad)

	# Subtle brass border trim between the two tile styles (keeps refs used).
	var trim := MeshInstance3D.new()
	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(span + 0.16, 0.04, span + 0.16)
	trim.mesh = trim_mesh
	trim.material_override = alt_mat if cream_mat == null else brass_mat
	trim.position = Vector3(0.0, SnakesBoardLayout.BOARD_TOP_Y - 0.02, 0.0)
	root.add_child(trim)

	# Crisp square numbers (1..100) flat on each tile.
	for sq in range(1, 101):
		var lbl := Label3D.new()
		lbl.text = str(sq)
		lbl.font_size = 42
		lbl.pixel_size = 0.0055
		lbl.modulate = Color("231c14") if sq != 100 else Color("5c3d00")
		lbl.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		var pos := SnakesBoardLayout.square_world_position(sq, SnakesBoardLayout.BOARD_TOP_Y + 0.012)
		lbl.position = pos + Vector3(-0.30, 0.0, -0.28)
		root.add_child(lbl)

	# 8 Ladders (wooden rails + brass rungs).
	for from_key: Variant in SnakesRules.LADDERS.keys():
		var from_sq := int(from_key)
		var to_sq := int(SnakesRules.LADDERS[from_key])
		_add_ladder(root, from_sq, to_sq, rail_mat, brass_mat)

	# 8 Snakes (curved jade/crimson tubular bodies with head and eyes).
	var snake_palette: Array[Color] = [
		Color("2c6e49"),
		Color("9e2a2b"),
		Color("3b5249"),
		Color("b5651d"),
		Color("264653"),
		Color("7f2b3a"),
		Color("3c6e71"),
		Color("6d2e46"),
	]
	var s_idx := 0
	for from_key: Variant in SnakesRules.SNAKES.keys():
		var head_sq := int(from_key)
		var tail_sq := int(SnakesRules.SNAKES[from_key])
		_add_snake(root, head_sq, tail_sq, snake_palette[s_idx % snake_palette.size()], brass_mat, s_idx)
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
		var rail := MeshInstance3D.new()
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(0.055, 0.055, length)
		rail.mesh = rail_mesh
		rail.material_override = rail_mat
		rail.position = mid + side * sign_val
		rail.rotation = Vector3(0.0, angle_y, 0.0)
		parent.add_child(rail)

	var rung_count := maxi(3, int(round(length / 0.55)))
	for i in range(1, rung_count):
		var t := float(i) / float(rung_count)
		var rung_pos := a.lerp(b, t)
		var rung := MeshInstance3D.new()
		var rung_mesh := CylinderMesh.new()
		rung_mesh.top_radius = 0.025
		rung_mesh.bottom_radius = 0.025
		rung_mesh.height = 0.44
		rung.mesh = rung_mesh
		rung.material_override = rung_mat
		rung.position = rung_pos
		rung.rotation = Vector3(0.0, angle_y, PI * 0.5)
		parent.add_child(rung)


static func _add_snake(
	parent: Node3D,
	head_sq: int,
	tail_sq: int,
	body_color: Color,
	eye_mat: StandardMaterial3D,
	seed_idx: int,
) -> void:
	var head := SnakesBoardLayout.square_world_position(head_sq, SnakesBoardLayout.BOARD_TOP_Y + 0.09)
	var tail := SnakesBoardLayout.square_world_position(tail_sq, SnakesBoardLayout.BOARD_TOP_Y + 0.07)
	var dir := tail - head
	var length := dir.length()
	if length < 0.05:
		return
	var flat_dir := Vector3(dir.x, 0.0, dir.z).normalized()
	var side := Vector3(-flat_dir.z, 0.0, flat_dir.x)
	var wave_sign := 1.0 if (seed_idx % 2 == 0) else -1.0

	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = body_color
	body_mat.roughness = 0.34
	body_mat.metallic = 0.16

	var segments := maxi(8, int(round(length * 3.0)))
	var prev := head
	for i in range(1, segments + 1):
		var t := float(i) / float(segments)
		var wave := sin(t * PI * 3.0) * 0.28 * wave_sign * sin(t * PI)
		var pt := head.lerp(tail, t) + side * wave
		var seg_vec := pt - prev
		var seg_len := seg_vec.length()
		if seg_len > 0.01:
			var radius := lerpf(0.095, 0.036, t)
			var cyl := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = radius * 0.94
			mesh.bottom_radius = radius
			mesh.height = seg_len + 0.04
			cyl.mesh = mesh
			cyl.material_override = body_mat
			cyl.position = (prev + pt) * 0.5
			var seg_dir := seg_vec.normalized()
			var angle_y := atan2(seg_dir.x, seg_dir.z)
			cyl.rotation = Vector3(PI * 0.5, angle_y, 0.0)
			parent.add_child(cyl)
		prev = pt

	# Snake head sphere with two brass eyes.
	var head_mesh := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.145
	hs.height = 0.24
	head_mesh.mesh = hs
	head_mesh.material_override = body_mat
	head_mesh.position = head + Vector3(0.0, 0.03, 0.0)
	parent.add_child(head_mesh)

	for sx: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.032
		es.height = 0.064
		eye.mesh = es
		eye.material_override = eye_mat
		eye.position = head + side * (0.065 * sx) + flat_dir * 0.07 + Vector3(0.0, 0.10, 0.0)
		parent.add_child(eye)


static func _build_grid_texture() -> ImageTexture:
	var cell_px := 64
	var size := cell_px * SnakesBoardLayout.GRID_SIZE
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)

	var light_tile := Color("e6dec8")
	var dark_tile := Color("c9b997")
	var ladder_tile := Color("b8d2b2")
	var snake_tile := Color("dbb0a8")
	var goal_tile := Color("f2c94c")
	var border_col := Color("6d5a42")

	for sq in range(1, 101):
		var g := SnakesBoardLayout.square_to_grid(sq)
		var base_col := light_tile if ((g.x + g.y) % 2 == 0) else dark_tile
		if sq == 100:
			base_col = goal_tile
		elif SnakesRules.LADDERS.has(sq):
			base_col = ladder_tile
		elif SnakesRules.SNAKES.has(sq):
			base_col = snake_tile

		var x0 := g.x * cell_px
		var y0 := g.y * cell_px
		img.fill_rect(Rect2i(x0, y0, cell_px, cell_px), border_col)
		img.fill_rect(Rect2i(x0 + 2, y0 + 2, cell_px - 4, cell_px - 4), base_col)

	return ImageTexture.create_from_image(img)
