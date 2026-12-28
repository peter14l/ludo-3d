extends RefCounted
## Verifies shared/rules-vectors.json against LudoRules.


func _ints(values: Array) -> Array[int]:
	var out: Array[int] = []
	for v: Variant in values:
		out.append(int(v))
	return out


func _normalize_tokens(tokens: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in tokens.keys():
		out[str(k)] = _ints(tokens[k])
	return out


func run() -> Array[String]:
	var failures: Array[String] = []
	var path := ProjectSettings.globalize_path("res://").path_join("../shared/rules-vectors.json")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.has("cases"):
		return ["cannot read " + path]

	for case_data: Dictionary in data["cases"]:
		var name := str(case_data.get("name", "<unnamed>"))
		for key: String in ["name", "state", "roll", "legal"]:
			if not case_data.has(key):
				failures.append("%s: missing %s" % [name, key])
				continue
		var state: Dictionary = case_data["state"]
		var roll := int(case_data["roll"])
		var expected_legal := _ints(case_data["legal"])
		var actual_legal := LudoRules.legal_moves(state, roll)
		if actual_legal != expected_legal:
			failures.append("%s: legal got %s expected %s" % [name, str(actual_legal), str(expected_legal)])

		if case_data.has("after"):
			var move_idx := int(case_data.get("move", -1))
			var result := LudoRules.apply_turn(state, roll, move_idx)
			var after_state: Dictionary = result["state"]
			var expected_after: Dictionary = case_data["after"]
			for k: Variant in expected_after.keys():
				var key := str(k)
				if key == "tokens":
					var exp_tokens := _normalize_tokens(expected_after["tokens"])
					var act_tokens := _normalize_tokens(after_state["tokens"])
					if act_tokens != exp_tokens:
						failures.append("%s: tokens got %s expected %s" % [name, str(act_tokens), str(exp_tokens)])
				elif key == "finished":
					var exp_fin := _ints(expected_after["finished"])
					var act_fin := _ints(after_state["finished"])
					if act_fin != exp_fin:
						failures.append("%s: finished got %s expected %s" % [name, str(act_fin), str(exp_fin)])
				else:
					if int(after_state[key]) != int(expected_after[key]):
						failures.append("%s: %s got %s expected %s" % [name, key, str(after_state[key]), str(expected_after[key])])
	return failures
