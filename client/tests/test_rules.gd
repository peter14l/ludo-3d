extends RefCounted
## Unit tests for LudoRules state model, square mapping, safe squares and end conditions.


func run() -> Array[String]:
	var failures: Array[String] = []

	# Square mapping for all four seats.
	if LudoRules.board_square(0, 0) != 0:
		failures.append("seat 0 start should be 0")
	if LudoRules.board_square(1, 0) != 13:
		failures.append("seat 1 start should be 13")
	if LudoRules.board_square(2, 0) != 26:
		failures.append("seat 2 start should be 26")
	if LudoRules.board_square(3, 0) != 39:
		failures.append("seat 3 start should be 39")
	if LudoRules.board_square(2, 30) != 4:
		failures.append("seat 2 progress 30 should wrap to 4")
	if LudoRules.board_square(0, -1) != -1:
		failures.append("yard should map to -1")
	if LudoRules.board_square(0, 51) != -1:
		failures.append("home column should map to -1")

	# Safe squares.
	for sq: int in [0, 8, 13, 21, 26, 34, 39, 47]:
		if not LudoRules.is_safe_square(sq):
			failures.append("square %d should be safe" % sq)
	if LudoRules.is_safe_square(1) or LudoRules.is_safe_square(30):
		failures.append("non-safe square reported as safe")

	# State creation does not mutate inputs.
	var players: Array[int] = [0, 2]
	var state := LudoRules.create_state(players, true)
	players.append(3)
	if state["players"].size() != 2:
		failures.append("create_state should duplicate players array")
	if not bool(state["blocks"]):
		failures.append("create_state should preserve blocks flag")
	if LudoRules.is_game_over(state):
		failures.append("fresh game should not be over")

	# Capture returns path and captured metadata and does not mutate original state.
	var cap_state := {
		"players": [0, 2],
		"turn": 0,
		"tokens": {"0": [28, -1, -1, -1], "2": [4, -1, -1, -1]},
		"sixes": 0,
		"blocks": false,
		"finished": [],
	}
	var res := LudoRules.apply_turn(cap_state, 2, 0)
	if res["path"] != [29, 30]:
		failures.append("expected path [29, 30], got %s" % str(res["path"]))
	if res["captured"].size() != 1 or int(res["captured"][0]["seat"]) != 2:
		failures.append("expected capture of seat 2, got %s" % str(res["captured"]))
	if int(cap_state["tokens"]["2"][0]) != 4:
		failures.append("apply_turn mutated input state")

	return failures
