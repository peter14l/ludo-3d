class_name LudoBot
extends RefCounted
## Pure bot decision logic. Priority from docs/RULES.md:
## 1. capture, 2. reach home, 3. leave yard, 4. safe square or home column, 5. furthest token.


static func choose_move(state: Dictionary, roll: int, legal: Array[int] = []) -> int:
	var candidates := legal if not legal.is_empty() else LudoRules.legal_moves(state, roll)
	if candidates.is_empty():
		return -1
	if candidates.size() == 1:
		return candidates[0]

	var seat := int(state["turn"])
	var seat_tokens: Array = state["tokens"][str(seat)]

	# 1. Capture
	for token_idx: int in candidates:
		var res := LudoRules.apply_turn(state, roll, token_idx)
		if not (res["captured"] as Array).is_empty():
			return token_idx

	# 2. Reach home
	var home_val := LudoRules.home_for(state)
	for token_idx: int in candidates:
		var progress := int(seat_tokens[token_idx])
		if progress >= 0 and progress + roll == home_val:
			return token_idx

	# 3. Leave the yard
	for token_idx: int in candidates:
		if int(seat_tokens[token_idx]) == LudoRules.YARD:
			return token_idx

	# 4. Safe square or home column
	var hex_mode := LudoRules.is_hex_state(state)
	var main_last := LudoRules.main_last_for(state)
	for token_idx: int in candidates:
		var progress := int(seat_tokens[token_idx])
		var target := 0 if progress == LudoRules.YARD else progress + roll
		if target > main_last:
			return token_idx
		if LudoRules.is_safe_square(LudoRules.board_square(seat, target, hex_mode), hex_mode):
			return token_idx

	# 5. Advance the furthest token
	var best_idx := candidates[0]
	var best_progress := int(seat_tokens[best_idx])
	for token_idx: int in candidates:
		var progress := int(seat_tokens[token_idx])
		if progress > best_progress:
			best_progress = progress
			best_idx = token_idx
	return best_idx
