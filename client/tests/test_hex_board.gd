extends RefCounted
## Verifies 6-player hexagonal board coordinates and hex rules engine.


func run() -> Array[String]:
	var failures: Array[String] = []

	# 78 unique main-track positions AND every consecutive step is strictly adjacent (no cross-arm jumps!).
	var seen_track := {}
	for sq in range(78):
		var pos := HexBoardLayout.track_position(sq)
		var key := "%.2f,%.2f" % [pos.x, pos.z]
		if seen_track.has(key):
			failures.append("duplicate hex track position at square %d: %s" % [sq, key])
		seen_track[key] = true
		var next_pos := HexBoardLayout.track_position((sq + 1) % 78)
		var step_dist := pos.distance_to(next_pos)
		if step_dist > 1.05:
			failures.append("hex track jump between %d and %d: %.2f units" % [sq, (sq + 1) % 78, step_dist])

	# 30 unique home-column positions (6 seats x 5 steps).
	var seen_home := {}
	for seat in range(6):
		for step in range(5):
			var pos := HexBoardLayout.home_column_position(seat, step)
			var key := "%.2f,%.2f" % [pos.x, pos.z]
			if seen_home.has(key):
				failures.append("duplicate hex home position at seat %d step %d" % [seat, step])
			seen_home[key] = true

	# 24 unique yard positions (6 seats x 4 tokens).
	var seen_yard := {}
	for seat in range(6):
		for ti in range(4):
			var pos := HexBoardLayout.yard_position(seat, ti)
			var key := "%.2f,%.2f" % [pos.x, pos.z]
			if seen_yard.has(key):
				failures.append("duplicate hex yard position at seat %d token %d" % [seat, ti])
			seen_yard[key] = true

	# Hex rules: 6 players, start squares spaced by 13, exact home at 82.
	var state := LudoRules.create_state([0, 1, 2, 3, 4, 5], false)
	if not LudoRules.is_hex_state(state):
		failures.append("6-player state should enable hex mode")
	if LudoRules.board_square(5, 0, true) != 65:
		failures.append("seat 5 hex start should be 65")
	if LudoRules.board_square(5, 13, true) != 0:
		failures.append("seat 5 progress 13 should wrap to 0 in hex mode")

	return failures
