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

	return failures
