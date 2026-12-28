extends RefCounted
## Tests for OnlineSession URL/code validation, packet decoding, reconnect state, and BoardEventQueue.


static func _envelope(op: int, payload: Dictionary) -> String:
	var data := Marshalls.utf8_to_base64(JSON.stringify(payload))
	return JSON.stringify({"match_data": {"op_code": str(op), "data": data}})


func run() -> Array[String]:
	var failures: Array[String] = []

	if OnlineSession.normalise_url("  https://example.com:7350/  ") != "https://example.com:7350":
		failures.append("normalise_url should trim whitespace and trailing slash")
	if not OnlineSession.normalise_url("http://127.0.0.1:7350").begins_with("http://"):
		failures.append("normalise_url should accept http")
	if not OnlineSession.normalise_url("https://ludo.example").begins_with("https://"):
		failures.append("normalise_url should accept https")
	if not OnlineSession.normalise_url("ftp://example.com").is_empty():
		failures.append("normalise_url should reject non-http schemes")
	if not OnlineSession.is_valid_room_code("me69q3"):
		failures.append("is_valid_room_code should accept lowercase valid code")
	if OnlineSession.is_valid_room_code("ME69Q1") or OnlineSession.is_valid_room_code("ME0Q3") or OnlineSession.is_valid_room_code("BAD"):
		failures.append("is_valid_room_code should reject ambiguous characters and wrong length")

	# BoardEventQueue: one event at a time, ordered by seq, stale snapshots dropped.
	var q := BoardEventQueue.new()
	q.push("state", {"seq": 3, "turn": 0})
	q.push("rolled", {"seq": 4, "seat": 0, "value": 6})
	q.push("state", {"seq": 2, "turn": 1})
	q.push("moved", {"seq": 5, "path": [1]})
	if q.size() != 3:
		failures.append("queue should drop stale seq=2 event, size=%d" % q.size())
	q.set_animating(true)
	if not q.pop().is_empty():
		failures.append("queue should not drain while animating")
	q.set_animating(false)
	var ev1 := q.pop()
	if str(ev1["kind"]) != "state" or int(ev1["seq"]) != 3:
		failures.append("first queued event should be seq=3 state")
	q.push("state", {"seq": 3, "turn": 9})
	if q.size() != 2:
		failures.append("duplicate/stale seq should be ignored after draining")

	# OnlineSession packet handling without a live socket.
	var session := OnlineSession.new()
	var seen_rolled: Array[int] = []
	var seen_moved: Array[int] = [0]
	var seen_failed: Array[String] = [""]
	session.rolled.connect(func(seat: int, value: int, _legal: Array[int]) -> void:
		seen_rolled.append(seat)
		seen_rolled.append(value)
	)
	session.moved.connect(func(_seat: int, _tok: int, _path: Array[int], _captured: Array[Dictionary]) -> void:
		seen_moved[0] += 1
	)
	session.failed.connect(func(code: String) -> void: seen_failed[0] = code)

	session._handle_ws_packet(_envelope(OnlineSession.OP_SNAPSHOT, {
		"seq": 7, "phase": "await_roll", "game": "snakes", "host": "u1",
		"seats": [{"userId": "u1", "seat": 0}],
		"state": {"turn": 0, "tokens": {"0": [0]}, "finished": []},
	}))
	if session.get_event_seq() != 7 or session.get_game_type() != "snakes":
		failures.append("snapshot should update seq and game type")
	session._handle_ws_packet(_envelope(OnlineSession.OP_ROLLED, {
		"seq": 8, "seat": 0, "value": 6, "legal": [0],
	}))
	session._handle_ws_packet(_envelope(OnlineSession.OP_MOVED, {
		"seq": 9, "seat": 0, "token": 0, "path": [1], "captured": [],
	}))
	if seen_rolled != [0, 6] or seen_moved[0] != 1:
		failures.append("rolled/moved signals not decoded: %s / %d" % [str(seen_rolled), seen_moved[0]])
	session._handle_ws_packet(_envelope(OnlineSession.OP_ERROR, {"code": "not_your_turn"}))
	if seen_failed[0] != "not_your_turn":
		failures.append("OP_ERROR should emit failed with the server code")

	session.clear_saved_session()
	if session.has_saved_session():
		failures.append("clear_saved_session should leave no cached session")
	session.free()
	return failures
