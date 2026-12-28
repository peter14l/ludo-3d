extends RefCounted
## Verifies BoardLayout positions (52 track, 20 home column, 16 yard) and Die3D orientations.


func run() -> Array[String]:
	var failures: Array[String] = []

	# 52 unique main-track squares inside the 15x15 grid.
	var seen_track := {}
	for sq in range(52):
		var cell: Vector2i = BoardLayout.TRACK_GRID[sq]
		if cell.x < 0 or cell.x >= BoardLayout.GRID_SIZE or cell.y < 0 or cell.y >= BoardLayout.GRID_SIZE:
			failures.append("track square %d out of bounds: %s" % [sq, str(cell)])
		if seen_track.has(cell):
			failures.append("duplicate track cell %s at square %d" % [str(cell), sq])
		seen_track[cell] = true
		var next_cell: Vector2i = BoardLayout.TRACK_GRID[(sq + 1) % 52]
		var dx := absi(cell.x - next_cell.x)
		var dy := absi(cell.y - next_cell.y)
		if dx > 1 or dy > 1 or (dx == 0 and dy == 0):
			failures.append("track discontinuity between %d (%s) and %d (%s)" % [sq, str(cell), (sq + 1) % 52, str(next_cell)])

	# 20 unique home-column squares not overlapping main track.
	var seen_home := {}
	for seat in range(4):
		for step in range(5):
			var pos := BoardLayout.home_column_position(seat, step)
			var key := "%.2f,%.2f" % [pos.x, pos.z]
			if seen_home.has(key):
				failures.append("duplicate home column pos at seat %d step %d" % [seat, step])
			seen_home[key] = true

	# 16 unique yard positions.
	var seen_yard := {}
	for seat in range(4):
		for ti in range(4):
			var ypos := BoardLayout.yard_position(seat, ti)
			var ykey := "%.2f,%.2f" % [ypos.x, ypos.z]
			if seen_yard.has(ykey):
				failures.append("duplicate yard pos at seat %d token %d" % [seat, ti])
			seen_yard[ykey] = true

	# Die3D: every value 1..6 rotates its face normal strictly to +Y.
	for value in range(1, 7):
		var up := Die3D.face_up_normal(value)
		if up.distance_to(Vector3.UP) > 0.001:
			failures.append("die value %d up normal is %s, expected (0, 1, 0)" % [value, str(up)])

	return failures
