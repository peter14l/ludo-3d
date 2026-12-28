class_name LudoRules
extends RefCounted
## Pure Ludo rules supporting both classic 4-seat (52-square cross)
## and 6-seat (78-square hexagonal) boards.
## No nodes, randomness, network or clock; die value is an input.

const TRACK_LENGTH := 52
const MAIN_LAST := 50
const HOME := 56
const HEX_TRACK_LENGTH := 78
const HEX_MAIN_LAST := 76
const HEX_HOME := 82
const YARD := -1
const TOKENS_PER_SEAT := 4
const SAFE_SQUARES: Array[int] = [0, 8, 13, 21, 26, 34, 39, 47]
const HEX_SAFE_SQUARES: Array[int] = [0, 8, 13, 21, 26, 34, 39, 47, 52, 60, 65, 73]


static func is_hex_state(state: Dictionary) -> bool:
	if str(state.get("mode", "")) == "hex":
		return true
	var players: Array = state.get("players", [])
	if players.size() > 4:
		return true
	for p: Variant in players:
		if int(p) >= 4:
			return true
	return false


static func track_length_for(state: Dictionary) -> int:
	return HEX_TRACK_LENGTH if is_hex_state(state) else TRACK_LENGTH


static func main_last_for(state: Dictionary) -> int:
	return HEX_MAIN_LAST if is_hex_state(state) else MAIN_LAST


static func home_for(state: Dictionary) -> int:
	return HEX_HOME if is_hex_state(state) else HOME


static func create_state(players: Array[int], blocks: bool = false) -> Dictionary:
	var tokens := {}
	var use_hex := players.size() > 4
	for seat: int in players:
		tokens[str(seat)] = [YARD, YARD, YARD, YARD]
		if seat >= 4:
			use_hex = true
	var st := {
		"players": players.duplicate(),
		"turn": players[0] if not players.is_empty() else 0,
		"tokens": tokens,
		"sixes": 0,
		"blocks": blocks,
		"finished": [],
	}
	if use_hex:
		st["mode"] = "hex"
	return st


static func board_square(seat: int, progress: int, hex_mode: bool = false) -> int:
	var main_last := HEX_MAIN_LAST if hex_mode else MAIN_LAST
	var track_len := HEX_TRACK_LENGTH if hex_mode else TRACK_LENGTH
	if progress < 0 or progress > main_last:
		return -1
	return (seat * 13 + progress) % track_len


static func is_safe_square(square: int, hex_mode: bool = false) -> bool:
	return HEX_SAFE_SQUARES.has(square) if hex_mode else SAFE_SQUARES.has(square)


static func is_game_over(state: Dictionary) -> bool:
	var players: Array = state["players"]
	var finished: Array = state["finished"]
	return players.size() > 0 and finished.size() >= players.size()


static func _copy_state(state: Dictionary) -> Dictionary:
	var players_copy: Array[int] = []
	for p: Variant in state["players"]:
		players_copy.append(int(p))
	var tokens_copy := {}
	var tokens: Dictionary = state["tokens"]
	for key: Variant in tokens.keys():
		var arr: Array[int] = []
		for val: Variant in tokens[key]:
			arr.append(int(val))
		tokens_copy[str(key)] = arr
	var finished_copy: Array[int] = []
	for f: Variant in state["finished"]:
		finished_copy.append(int(f))
	var copy := {
		"players": players_copy,
		"turn": int(state["turn"]),
		"tokens": tokens_copy,
		"sixes": int(state["sixes"]),
		"blocks": bool(state["blocks"]),
		"finished": finished_copy,
	}
	if state.has("mode"):
		copy["mode"] = str(state["mode"])
	return copy


static func _opponent_block_squares(state: Dictionary, seat: int, hex_mode: bool) -> Array[int]:
	var result: Array[int] = []
	if not bool(state["blocks"]):
		return result
	var tokens: Dictionary = state["tokens"]
	for p: Variant in state["players"]:
		var other := int(p)
		if other == seat:
			continue
		var counts := {}
		var other_tokens: Array = tokens[str(other)]
		for val: Variant in other_tokens:
			var sq := board_square(other, int(val), hex_mode)
			if sq < 0:
				continue
			counts[sq] = int(counts.get(sq, 0)) + 1
		for sq_key: Variant in counts.keys():
			if int(counts[sq_key]) >= 2 and not result.has(int(sq_key)):
				result.append(int(sq_key))
	return result


static func legal_moves(state: Dictionary, roll: int) -> Array[int]:
	var legal: Array[int] = []
	if is_game_over(state):
		return legal
	var next_sixes := int(state["sixes"]) + 1 if roll == 6 else 0
	if next_sixes >= 3:
		return legal
	var hex_mode := is_hex_state(state)
	var main_last := HEX_MAIN_LAST if hex_mode else MAIN_LAST
	var home_val := HEX_HOME if hex_mode else HOME
	var seat := int(state["turn"])
	var seat_tokens: Array = state["tokens"][str(seat)]
	var blocked := _opponent_block_squares(state, seat, hex_mode)
	for i in range(seat_tokens.size()):
		var progress := int(seat_tokens[i])
		if progress == home_val:
			continue
		if progress == YARD:
			if roll != 6:
				continue
			var entry_sq := board_square(seat, 0, hex_mode)
			if not blocked.has(entry_sq):
				legal.append(i)
			continue
		var target := progress + roll
		if target > home_val:
			continue
		if not blocked.is_empty():
			var is_blocked := false
			var check_end := mini(target, main_last)
			for step in range(progress + 1, check_end + 1):
				if blocked.has(board_square(seat, step, hex_mode)):
					is_blocked = true
					break
			if is_blocked:
				continue
		legal.append(i)
	return legal


static func _next_unfinished_seat(players: Array, finished: Array, current: int) -> int:
	if players.is_empty():
		return current
	var idx := -1
	for i in range(players.size()):
		if int(players[i]) == current:
			idx = i
			break
	if idx == -1:
		return current
	for offset in range(1, players.size() + 1):
		var candidate := int(players[(idx + offset) % players.size()])
		if not finished.has(candidate):
			return candidate
	return current


static func _all_home(seat_tokens: Array, home_val: int) -> bool:
	for val: Variant in seat_tokens:
		if int(val) != home_val:
			return false
	return true


static func apply_turn(state: Dictionary, roll: int, token_index: int = -1) -> Dictionary:
	var next := _copy_state(state)
	var path: Array[int] = []
	var captured: Array[Dictionary] = []
	if is_game_over(next):
		return {"state": next, "path": path, "captured": captured}

	var hex_mode := is_hex_state(next)
	var home_val := HEX_HOME if hex_mode else HOME
	var seat := int(next["turn"])
	var next_sixes := int(next["sixes"]) + 1 if roll == 6 else 0
	if next_sixes >= 3:
		next["sixes"] = 0
		next["turn"] = _next_unfinished_seat(next["players"], next["finished"], seat)
		return {"state": next, "path": path, "captured": captured}

	next["sixes"] = next_sixes
	var legal := legal_moves(state, roll)
	if legal.is_empty():
		if roll != 6:
			next["sixes"] = 0
			next["turn"] = _next_unfinished_seat(next["players"], next["finished"], seat)
		return {"state": next, "path": path, "captured": captured}

	if not legal.has(token_index):
		return {"state": next, "path": path, "captured": captured}

	var tokens: Dictionary = next["tokens"]
	var seat_tokens: Array = tokens[str(seat)]
	var old_progress := int(seat_tokens[token_index])
	var new_progress := 0 if old_progress == YARD else old_progress + roll
	seat_tokens[token_index] = new_progress

	if old_progress == YARD:
		path.append(0)
	else:
		for step in range(old_progress + 1, new_progress + 1):
			path.append(step)

	var captured_any := false
	var landed_sq := board_square(seat, new_progress, hex_mode)
	if landed_sq >= 0 and not is_safe_square(landed_sq, hex_mode):
		for p: Variant in next["players"]:
			var other := int(p)
			if other == seat:
				continue
			var other_tokens: Array = tokens[str(other)]
			for ti in range(other_tokens.size()):
				if board_square(other, int(other_tokens[ti]), hex_mode) == landed_sq:
					other_tokens[ti] = YARD
					captured_any = true
					captured.append({"seat": other, "token": ti})

	var finished: Array = next["finished"]
	if _all_home(seat_tokens, home_val) and not finished.has(seat):
		finished.append(seat)
		var unfinished: Array[int] = []
		for p: Variant in next["players"]:
			var candidate := int(p)
			if not finished.has(candidate):
				unfinished.append(candidate)
		if unfinished.size() == 1:
			finished.append(unfinished[0])

	var seat_finished := finished.has(seat)
	var reached_home := new_progress == home_val
	var keep_turn := (roll == 6 or captured_any or reached_home) and not seat_finished
	if not keep_turn and not is_game_over(next):
		next["sixes"] = 0
		next["turn"] = _next_unfinished_seat(next["players"], finished, seat)

	return {"state": next, "path": path, "captured": captured}
