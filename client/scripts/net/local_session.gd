class_name LocalSession
extends RefCounted
## Offline / pass-and-play session implementing the interface from docs/BLUEPRINT.md.

signal state_changed(state: Dictionary)
signal rolled(seat: int, value: int, legal: Array[int])
signal moved(seat: int, token: int, path: Array[int], captured: Array[Dictionary])
signal ended(order: Array[int])
signal failed(code: String)

var _state: Dictionary = {}
var _phase: String = "lobby"
var _last_roll: int = 0
var _last_legal: Array[int] = []
var _players: Array[int] = [0, 1, 2, 3]
var _blocks: bool = false
var _game_type: String = "ludo"
var _rng := RandomNumberGenerator.new()
var _scripted_rolls: Array[int] = []


func _init(players: Array[int] = [0, 1, 2, 3], blocks: bool = false, game_type: String = "ludo") -> void:
	_players = players.duplicate()
	_blocks = blocks
	_game_type = "snakes" if game_type == "snakes" else "ludo"
	_rng.randomize()


func get_game_type() -> String:
	return _game_type


func set_scripted_rolls(rolls: Array[int]) -> void:
	_scripted_rolls = rolls.duplicate()


func get_state() -> Dictionary:
	return _state


func get_phase() -> String:
	return _phase


func get_last_roll() -> int:
	return _last_roll


func get_legal_moves() -> Array[int]:
	return _last_legal.duplicate()


func start() -> void:
	if _game_type == "snakes":
		_state = SnakesRules.create_state(_players)
	else:
		_state = LudoRules.create_state(_players, _blocks)
	_phase = "await_roll"
	_last_roll = 0
	_last_legal = []
	state_changed.emit(_state)


func roll() -> void:
	if _phase != "await_roll":
		failed.emit("bad_request")
		return
	var seat := int(_state["turn"])
	var value := int(_scripted_rolls.pop_front()) if not _scripted_rolls.is_empty() else _rng.randi_range(1, 6)

	if _game_type == "snakes":
		var legal_s := SnakesRules.legal_moves(_state, value)
		_last_roll = value
		_last_legal = []
		rolled.emit(seat, value, legal_s)
		var res_s := SnakesRules.apply_turn(_state, value)
		_state = res_s["state"]
		var path_s: Array[int] = res_s["path"]
		if not path_s.is_empty():
			var empty_cap: Array[Dictionary] = []
			moved.emit(seat, 0, path_s, empty_cap)
		if SnakesRules.is_game_over(_state):
			_phase = "ended"
			state_changed.emit(_state)
			var order_s: Array[int] = []
			for s_val: Variant in _state["finished"]:
				order_s.append(int(s_val))
			ended.emit(order_s)
		else:
			_phase = "await_roll"
			state_changed.emit(_state)
		return

	var legal := LudoRules.legal_moves(_state, value)
	_last_roll = value
	_last_legal = legal.duplicate()
	rolled.emit(seat, value, legal)

	if legal.is_empty():
		var res := LudoRules.apply_turn(_state, value, -1)
		_state = res["state"]
		_last_legal = []
		_phase = "ended" if LudoRules.is_game_over(_state) else "await_roll"
		state_changed.emit(_state)
		if _phase == "ended":
			var order: Array[int] = []
			for s: Variant in _state["finished"]:
				order.append(int(s))
			ended.emit(order)
	else:
		_phase = "await_move"


func move(token: int) -> void:
	if _phase != "await_move":
		failed.emit("bad_request")
		return
	if not _last_legal.has(token):
		failed.emit("bad_request")
		return
	var seat := int(_state["turn"])
	var res := LudoRules.apply_turn(_state, _last_roll, token)
	_state = res["state"]
	var path: Array[int] = res["path"]
	var captured: Array[Dictionary] = res["captured"]
	_last_legal = []
	moved.emit(seat, token, path, captured)
	if LudoRules.is_game_over(_state):
		_phase = "ended"
		state_changed.emit(_state)
		var order: Array[int] = []
		for s: Variant in _state["finished"]:
			order.append(int(s))
		ended.emit(order)
	else:
		_phase = "await_roll"
		state_changed.emit(_state)


func leave() -> void:
	_phase = "lobby"
	_state = {}
	_last_roll = 0
	_last_legal = []
	state_changed.emit(_state)
