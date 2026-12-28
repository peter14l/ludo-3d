class_name SnakesRules
extends RefCounted
## Pure Snake & Ladder rules supporting 2 to 6 players on a fixed 10x10 board.
## No nodes, randomness, network or clock; die value is an input.

const OFF_BOARD := 0
const GOAL := 100

const LADDERS: Dictionary = {
	4: 14,
	9: 31,
	20: 38,
	28: 84,
	40: 59,
	51: 67,
	63: 81,
	71: 91,
}

const SNAKES: Dictionary = {
	17: 7,
	54: 34,
	62: 19,
	64: 60,
	87: 24,
	93: 73,
	95: 75,
	99: 78,
}


static func create_state(players: Array[int]) -> Dictionary:
	var tokens := {}
	for seat: int in players:
		tokens[str(seat)] = [OFF_BOARD]
	return {
		"players": players.duplicate(),
		"turn": players[0] if not players.is_empty() else 0,
		"tokens": tokens,
		"finished": [],
	}


static func is_game_over(state: Dictionary) -> bool:
	var players: Array = state.get("players", [])
	var finished: Array = state.get("finished", [])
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
	return {
		"players": players_copy,
		"turn": int(state["turn"]),
		"tokens": tokens_copy,
		"finished": finished_copy,
	}


static func _next_seat(players: Array, current: int) -> int:
	if players.is_empty():
		return current
	var idx := -1
	for i in range(players.size()):
		if int(players[i]) == current:
			idx = i
			break
	if idx == -1:
		return current
	return int(players[(idx + 1) % players.size()])


static func _build_finished_order(state: Dictionary, winner: int) -> Array[int]:
	var others: Array[Dictionary] = []
	var players: Array = state["players"]
	var tokens: Dictionary = state["tokens"]
	for i in range(players.size()):
		var s := int(players[i])
		if s == winner:
			continue
		var arr: Array = tokens.get(str(s), [OFF_BOARD])
		var pos := int(arr[0]) if not arr.is_empty() else OFF_BOARD
		others.append({"seat": s, "pos": pos, "order": i})
	others.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a["pos"])
		var pb := int(b["pos"])
		if pb != pa:
			return pb < pa
		return int(a["order"]) < int(b["order"])
	)
	var finished: Array[int] = [winner]
	for item: Dictionary in others:
		finished.append(int(item["seat"]))
	return finished


static func legal_moves(state: Dictionary, roll: int) -> Array[int]:
	var legal: Array[int] = []
	if is_game_over(state):
		return legal
	var seat := int(state["turn"])
	var tokens: Dictionary = state["tokens"]
	var seat_tokens: Array = tokens.get(str(seat), [])
	if seat_tokens.is_empty():
		return legal
	var pos := int(seat_tokens[0])
	if pos == OFF_BOARD:
		if roll == 6:
			legal.append(0)
		return legal
	if pos + roll <= GOAL:
		legal.append(0)
	return legal


static func apply_turn(state: Dictionary, roll: int) -> Dictionary:
	var next := _copy_state(state)
	var path: Array[int] = []
	var jump := ""
	if is_game_over(next):
		return {"state": next, "path": path, "jump": jump}

	var seat := int(next["turn"])
	var tokens: Dictionary = next["tokens"]
	var seat_tokens: Array = tokens[str(seat)]
	var pos := int(seat_tokens[0]) if not seat_tokens.is_empty() else OFF_BOARD

	if pos == OFF_BOARD:
		if roll == 6:
			seat_tokens[0] = 1
			path.append(1)
	elif pos + roll <= GOAL:
		var target := pos + roll
		for step in range(pos + 1, target + 1):
			path.append(step)
		if LADDERS.has(target):
			target = int(LADDERS[target])
			path.append(target)
			jump = "ladder"
		elif SNAKES.has(target):
			target = int(SNAKES[target])
			path.append(target)
			jump = "snake"
		seat_tokens[0] = target

	if int(seat_tokens[0]) == GOAL:
		next["finished"] = _build_finished_order(next, seat)
		return {"state": next, "path": path, "jump": jump}

	if roll != 6:
		next["turn"] = _next_seat(next["players"], seat)
	return {"state": next, "path": path, "jump": jump}
