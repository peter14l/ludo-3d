extends RefCounted
## Tests pure Snake & Ladder rules against shared/snakes-vectors.json.


func run() -> Array[String]:
	var failures: Array[String] = []
	var st6 := SnakesRules.create_state([0, 1, 2, 3, 4, 5])
	if (st6["players"] as Array).size() != 6:
		failures.append("expected 6 players in snakes state")
	for seat in range(6):
		var arr: Array = st6["tokens"][str(seat)]
		if arr.size() != 1 or int(arr[0]) != SnakesRules.OFF_BOARD:
			failures.append("seat %d should start with 1 token at 0" % seat)

	var vec_path := ProjectSettings.globalize_path("res://").path_join("../shared/snakes-vectors.json")
	var text := FileAccess.get_file_as_string(vec_path)
	if text.is_empty():
		failures.append("could not read shared/snakes-vectors.json")
		return failures
	var parsed: Variant = JSON.parse_string(text)
	if not (parsed is Dictionary):
		failures.append("invalid JSON in shared/snakes-vectors.json")
		return failures

	var cases: Array = parsed.get("cases", [])
	for c_var: Variant in cases:
		var c: Dictionary = c_var
		var name := str(c.get("name", "unnamed"))
		var res := SnakesRules.apply_turn(c["state"], int(c["roll"]))
		var path: Array[int] = res["path"]
		var exp_path: Array[int] = []
		for pv: Variant in c["path"]:
			exp_path.append(int(pv))
		if path != exp_path:
			failures.append("%s: path got %s expected %s" % [name, str(path), str(exp_path)])
		if str(res["jump"]) != str(c["jump"]):
			failures.append("%s: jump got '%s' expected '%s'" % [name, str(res["jump"]), str(c["jump"])])
		var after: Dictionary = c["after"]
		var next_state: Dictionary = res["state"]
		if after.has("turn") and int(next_state["turn"]) != int(after["turn"]):
			failures.append("%s: turn got %d expected %d" % [name, int(next_state["turn"]), int(after["turn"])])
		if after.has("finished"):
			var got_fin: Array[int] = []
			for fv: Variant in next_state["finished"]:
				got_fin.append(int(fv))
			var exp_fin: Array[int] = []
			for fv: Variant in after["finished"]:
				exp_fin.append(int(fv))
			if got_fin != exp_fin:
				failures.append("%s: finished got %s expected %s" % [name, str(got_fin), str(exp_fin)])

	# Test LocalSession offline flow in snakes mode.
	var sess := LocalSession.new([0, 2], false, "snakes")
	sess.set_scripted_rolls([3, 6, 3])
	sess.start()
	sess.roll() # seat 0 rolls 3 -> stays 0, passes to seat 2
	if int(sess.get_state()["turn"]) != 2:
		failures.append("session snakes: seat 0 roll 3 should pass turn to 2")
	sess.roll() # seat 2 rolls 6 -> enters 1, keeps turn
	if int(sess.get_state()["tokens"]["2"][0]) != 1 or int(sess.get_state()["turn"]) != 2:
		failures.append("session snakes: seat 2 roll 6 should enter 1 and keep turn")
	sess.roll() # seat 2 rolls 3 -> lands 4, climbs ladder to 14, passes to seat 0
	if int(sess.get_state()["tokens"]["2"][0]) != 14 or int(sess.get_state()["turn"]) != 0:
		failures.append("session snakes: seat 2 should climb ladder 4->14 and pass to 0")

	return failures
