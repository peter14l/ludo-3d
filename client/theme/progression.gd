class_name Progression
extends RefCounted
## Pure virtual (non-monetary) progression system: play coins, XP, levels, and cosmetic unlocks.
## No stakes, entry fees, or cash prizes (per AGENTS.md).

const XP_PER_LEVEL := 200
const PROGRESS_PATH := "user://progress.cfg"

const BOARD_COSTS := {
	"walnut": 0,
	"ivory": 150,
	"obsidian": 300,
}

const PAWN_COSTS := {
	"heirloom": 0,
	"wood": 100,
	"metal": 250,
}


static func rank_reward(rank_index: int) -> Dictionary:
	## rank_index: 0 = 1st, 1 = 2nd, 2 = 3rd, 3+ = participation.
	match rank_index:
		0: return {"coins": 100, "xp": 120}
		1: return {"coins": 60, "xp": 80}
		2: return {"coins": 35, "xp": 50}
		_: return {"coins": 15, "xp": 25}


static func calculate_match_reward(rank_index: int, captures: int, sixes: int) -> Dictionary:
	var base := rank_reward(rank_index)
	var bonus_coins := maxi(0, captures) * 10 + maxi(0, sixes) * 15
	return {
		"coins": int(base["coins"]) + bonus_coins,
		"xp": int(base["xp"]),
		"rank_coins": int(base["coins"]),
		"bonus_coins": bonus_coins,
	}


static func level_for_xp(total_xp: int) -> int:
	return 1 + int(maxi(0, total_xp) / XP_PER_LEVEL)


static func xp_into_level(total_xp: int) -> int:
	return maxi(0, total_xp) % XP_PER_LEVEL


static func apply_reward(profile: Dictionary, reward: Dictionary) -> Dictionary:
	var old_xp := int(profile.get("xp", 0))
	var old_level := level_for_xp(old_xp)
	var new_xp := old_xp + int(reward.get("xp", 0))
	var new_level := level_for_xp(new_xp)
	var new_coins := int(profile.get("coins", 0)) + int(reward.get("coins", 0))
	var wins := int(profile.get("wins", 0))
	if bool(reward.get("won", false)):
		wins += 1
	profile["xp"] = new_xp
	profile["coins"] = new_coins
	profile["wins"] = wins
	return {
		"old_level": old_level,
		"new_level": new_level,
		"leveled_up": new_level > old_level,
		"xp_in_level": xp_into_level(new_xp),
		"coins": new_coins,
	}


static func is_unlocked(profile: Dictionary, kind: String, item_id: String) -> bool:
	var costs := BOARD_COSTS if kind == "board" else PAWN_COSTS
	if int(costs.get(item_id, 0)) == 0:
		return true
	var key := "unlocked_boards" if kind == "board" else "unlocked_pawns"
	var list: Array = profile.get(key, [])
	return list.has(item_id)


static func cost_for(kind: String, item_id: String) -> int:
	var costs := BOARD_COSTS if kind == "board" else PAWN_COSTS
	return int(costs.get(item_id, 0))


static func try_unlock(profile: Dictionary, kind: String, item_id: String) -> bool:
	if is_unlocked(profile, kind, item_id):
		return true
	var cost := cost_for(kind, item_id)
	var coins := int(profile.get("coins", 0))
	if coins < cost:
		return false
	profile["coins"] = coins - cost
	var key := "unlocked_boards" if kind == "board" else "unlocked_pawns"
	var list: Array = profile.get(key, [])
	if not list.has(item_id):
		list.append(item_id)
	profile[key] = list
	return true


static func _fresh_profile() -> Dictionary:
	return {
		"coins": 0,
		"xp": 0,
		"wins": 0,
		"unlocked_boards": ["walnut"],
		"unlocked_pawns": ["heirloom"],
	}


static func _read_section(cfg: ConfigFile, section: String, profile: Dictionary) -> void:
	profile["coins"] = maxi(0, int(cfg.get_value(section, "coins", 0)))
	profile["xp"] = maxi(0, int(cfg.get_value(section, "xp", 0)))
	profile["wins"] = maxi(0, int(cfg.get_value(section, "wins", 0)))
	var b_val: Variant = cfg.get_value(section, "unlocked_boards", ["walnut"])
	var p_val: Variant = cfg.get_value(section, "unlocked_pawns", ["heirloom"])
	if b_val is Array:
		profile["unlocked_boards"] = b_val
	if p_val is Array:
		profile["unlocked_pawns"] = p_val


static func load_profile() -> Dictionary:
	var profile := _fresh_profile()
	var cfg := ConfigFile.new()
	if cfg.load(PROGRESS_PATH) == OK:
		_read_section(cfg, "progress", profile)
	elif cfg.load("user://settings.cfg") == OK and cfg.has_section("progress"):
		# Migrate legacy progression stored alongside preferences.
		_read_section(cfg, "progress", profile)
		save_profile(profile)
	return profile


static func save_profile(profile: Dictionary) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "coins", int(profile.get("coins", 0)))
	cfg.set_value("progress", "xp", int(profile.get("xp", 0)))
	cfg.set_value("progress", "wins", int(profile.get("wins", 0)))
	cfg.set_value("progress", "unlocked_boards", profile.get("unlocked_boards", ["walnut"]))
	cfg.set_value("progress", "unlocked_pawns", profile.get("unlocked_pawns", ["heirloom"]))
	cfg.save(PROGRESS_PATH)


static func reset_profile() -> Dictionary:
	var fresh := _fresh_profile()
	save_profile(fresh)
	return fresh
