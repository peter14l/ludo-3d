extends RefCounted
## One unit test per bot priority from docs/RULES.md.


func run() -> Array[String]:
	var failures: Array[String] = []

	# Empty legal moves returns -1.
	var empty_state := LudoRules.create_state([0, 2])
	if LudoBot.choose_move(empty_state, 3) != -1:
		failures.append("expected -1 when no legal moves")

	# 1. Capture beats reaching home / leaving yard.
	var capture_state := {
		"players": [0, 2],
		"turn": 0,
		"tokens": {"0": [54, 28, -1, 10], "2": [4, -1, -1, -1]},
		"sixes": 0,
		"blocks": false,
		"finished": [],
	}
	if LudoBot.choose_move(capture_state, 2) != 1:
		failures.append("expected token 1 (capture)")

	# 2. Reach home beats leaving yard / safe square / furthest.
	var home_state := {
		"players": [0, 2],
		"turn": 0,
		"tokens": {"0": [50, -1, 2, 40], "2": [-1, -1, -1, -1]},
		"sixes": 0,
		"blocks": false,
		"finished": [],
	}
	if LudoBot.choose_move(home_state, 6) != 0:
		failures.append("expected token 0 (reach home)")

	# 3. Leave yard beats safe square / home column / furthest.
	var yard_state := {
		"players": [0, 2],
		"turn": 0,
		"tokens": {"0": [2, 45, -1, 10], "2": [-1, -1, -1, -1]},
		"sixes": 0,
		"blocks": false,
		"finished": [],
	}
	if LudoBot.choose_move(yard_state, 6) != 2:
		failures.append("expected token 2 (leave yard)")

	# 4. Safe square / home column beats advancing furthest non-safe token.
	var safe_state := {
		"players": [0, 2],
		"turn": 0,
		"tokens": {"0": [6, 30, -1, -1], "2": [-1, -1, -1, -1]},
		"sixes": 0,
		"blocks": false,
		"finished": [],
	}
	if LudoBot.choose_move(safe_state, 2) != 0:
		failures.append("expected token 0 (land on safe square 8)")

	var col_state := {
		"players": [0, 2],
		"turn": 0,
		"tokens": {"0": [50, 30, -1, -1], "2": [-1, -1, -1, -1]},
		"sixes": 0,
		"blocks": false,
		"finished": [],
	}
	if LudoBot.choose_move(col_state, 2) != 0:
		failures.append("expected token 0 (enter home column)")

	# 5. Furthest token when none of 1-4 apply.
	var furthest_state := {
		"players": [0, 2],
		"turn": 0,
		"tokens": {"0": [10, 20, 15, -1], "2": [-1, -1, -1, -1]},
		"sixes": 0,
		"blocks": false,
		"finished": [],
	}
	if LudoBot.choose_move(furthest_state, 1) != 1:
		failures.append("expected token 1 (furthest)")

	return failures
