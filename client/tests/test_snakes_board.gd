extends RefCounted
## Tests 10x10 zig-zag coordinate mapping for Snake & Ladder board.


func run() -> Array[String]:
	var failures: Array[String] = []
	if SnakesBoardLayout.square_to_grid(1) != Vector2i(0, 9):
		failures.append("square 1 should be bottom-left (0, 9)")
	if SnakesBoardLayout.square_to_grid(10) != Vector2i(9, 9):
		failures.append("square 10 should be bottom-right (9, 9)")
	if SnakesBoardLayout.square_to_grid(11) != Vector2i(9, 8):
		failures.append("square 11 should zig-zag to (9, 8)")
	if SnakesBoardLayout.square_to_grid(20) != Vector2i(0, 8):
		failures.append("square 20 should be (0, 8)")
	if SnakesBoardLayout.square_to_grid(100) != Vector2i(0, 0):
		failures.append("square 100 should be top-left (0, 0)")

	var seen := {}
	for sq in range(1, 101):
		var g := SnakesBoardLayout.square_to_grid(sq)
		var key := "%d,%d" % [g.x, g.y]
		if seen.has(key):
			failures.append("duplicate grid coordinate %s for square %d" % [key, sq])
		seen[key] = true
	if seen.size() != 100:
		failures.append("expected 100 unique grid positions, got %d" % seen.size())

	# Smooth board geometry: one continuous tube per snake, antialiased mipmapped tiles.
	var holder := Node3D.new()
	var mat := StandardMaterial3D.new()
	var board := SnakesBoardBuilder.build_board(holder, mat, mat, mat, mat, mat)
	var snake_tubes := 0
	var tiles: ImageTexture = null
	for child: Node in board.get_children():
		if not (child is MeshInstance3D):
			continue
		var mi := child as MeshInstance3D
		if mi.mesh is ArrayMesh and (mi.mesh as ArrayMesh).get_surface_count() > 0:
			snake_tubes += 1
			var arr := (mi.mesh as ArrayMesh).surface_get_arrays(0)
			var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var by_pos := {}
			for i in range(verts.size()):
				var key := "%d,%d,%d" % [roundi(verts[i].x * 10000), roundi(verts[i].y * 10000), roundi(verts[i].z * 10000)]
				if by_pos.has(key):
					if (by_pos[key] as Vector3).dot(norms[i]) < 0.9995:
						failures.append("snake tube has faceted normals at shared vertices")
						break
				else:
					by_pos[key] = norms[i]
		if mi.material_override is StandardMaterial3D:
			var tex := (mi.material_override as StandardMaterial3D).albedo_texture
			if tex != null:
				tiles = tex
	if snake_tubes != 8:
		failures.append("expected 8 continuous snake tube meshes, got %d" % snake_tubes)
	if tiles == null:
		failures.append("missing board grid texture")
	elif tiles.get_width() != 960 or tiles.get_height() != 960:
		failures.append("expected 960x960 board grid texture")
	elif not tiles.get_image().has_mipmaps():
		failures.append("board grid texture should have mipmaps")
	holder.free()

	return failures
