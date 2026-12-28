class_name GameThemes
extends RefCounted
## Live-switchable board and pawn theme presets with ConfigFile persistence.

const SETTINGS_PATH := "user://settings.cfg"

const BOARD_THEMES: Array[Dictionary] = [
	{
		"id": "walnut",
		"label": "Moody Walnut",
		"table_prefix": "walnut",
		"table_tint": Color("4e3c32"),
		"frame_prefix": "walnut",
		"frame_tint": Color("735847"),
		"rail_prefix": "oak",
		"rail_tint": Color("a8906e"),
		"tile_color": Color("c9bea8"),
		"metal": "brass",
		"bg": Color("0a0c10"),
		"ambient": 0.14,
		"spot_energy": 90.0,
		"fog_density": 0.018,
		"exposure": 0.88,
	},
	{
		"id": "ivory",
		"label": "Classic Ivory",
		"table_prefix": "oak",
		"table_tint": Color("9b8366"),
		"frame_prefix": "oak",
		"frame_tint": Color("cbb089"),
		"rail_prefix": "walnut",
		"rail_tint": Color("85654e"),
		"tile_color": Color("efe8da"),
		"metal": "brass",
		"bg": Color("1a1d24"),
		"ambient": 0.28,
		"spot_energy": 105.0,
		"fog_density": 0.008,
		"exposure": 0.96,
	},
	{
		"id": "obsidian",
		"label": "Slate & Obsidian",
		"table_prefix": "walnut",
		"table_tint": Color("2a2f3a"),
		"frame_prefix": "walnut",
		"frame_tint": Color("383f4e"),
		"rail_prefix": "oak",
		"rail_tint": Color("545c6c"),
		"tile_color": Color("a5aebc"),
		"metal": "bronze",
		"bg": Color("07090d"),
		"ambient": 0.12,
		"spot_energy": 98.0,
		"fog_density": 0.022,
		"exposure": 0.90,
	},
]

const PAWN_STYLES: Array[Dictionary] = [
	{"id": "heirloom", "label": "Heirloom Crystal"},
	{"id": "wood", "label": "Turned Wood"},
	{"id": "metal", "label": "Brushed Metal"},
]


static func load_prefs() -> Dictionary:
	var cfg := ConfigFile.new()
	var prefs := {
		"player_name": "You",
		"squircle_size": 1,
		"graphics_tier": -1,
		"board_theme": 0,
		"pawn_style": 0,
		"player_count": 4,
		"vs_bots": true,
		"blocks": false,
		"auto_move": true,
		"game_type": "ludo",
		"server_url": "http://127.0.0.1:7350",
		"server_key": OS.get_environment("NAKAMA_SERVER_KEY").strip_edges(),
		"reduce_motion": false,
		"rules_seen": false,
	}
	if cfg.load(SETTINGS_PATH) == OK:
		prefs["player_name"] = str(cfg.get_value("profile", "player_name", "You")).strip_edges().left(18)
		prefs["squircle_size"] = clampi(int(cfg.get_value("style", "squircle_size", 1)), 0, 2)
		prefs["graphics_tier"] = clampi(int(cfg.get_value("style", "graphics_tier", -1)), -1, 3)
		prefs["board_theme"] = clampi(int(cfg.get_value("style", "board_theme", 0)), 0, BOARD_THEMES.size() - 1)
		prefs["pawn_style"] = clampi(int(cfg.get_value("style", "pawn_style", 0)), 0, PAWN_STYLES.size() - 1)
		prefs["player_count"] = clampi(int(cfg.get_value("game", "player_count", 4)), 2, 6)
		prefs["vs_bots"] = bool(cfg.get_value("game", "vs_bots", true))
		prefs["blocks"] = bool(cfg.get_value("game", "blocks", false))
		prefs["auto_move"] = bool(cfg.get_value("game", "auto_move", true))
		var gt := str(cfg.get_value("game", "game_type", "ludo"))
		prefs["game_type"] = "snakes" if gt == "snakes" else "ludo"
		var url := str(cfg.get_value("online", "server_url", "http://127.0.0.1:7350")).strip_edges().trim_suffix("/")
		prefs["server_url"] = url if url.begins_with("http://") or url.begins_with("https://") else "http://127.0.0.1:7350"
		prefs["server_key"] = str(cfg.get_value("online", "server_key", OS.get_environment("NAKAMA_SERVER_KEY").strip_edges()))
		prefs["reduce_motion"] = bool(cfg.get_value("accessibility", "reduce_motion", false))
		prefs["rules_seen"] = bool(cfg.get_value("accessibility", "rules_seen", false))
	return prefs


static func save_prefs(prefs: Dictionary) -> void:
	var cfg := ConfigFile.new()
	# Keep other sections (such as [progress]) in the shared settings file.
	cfg.load(SETTINGS_PATH)
	cfg.set_value("profile", "player_name", str(prefs.get("player_name", "You")))
	cfg.set_value("style", "squircle_size", int(prefs.get("squircle_size", 1)))
	cfg.set_value("style", "graphics_tier", int(prefs.get("graphics_tier", -1)))
	cfg.set_value("style", "board_theme", int(prefs.get("board_theme", 0)))
	cfg.set_value("style", "pawn_style", int(prefs.get("pawn_style", 0)))
	cfg.set_value("game", "player_count", int(prefs.get("player_count", 4)))
	cfg.set_value("game", "vs_bots", bool(prefs.get("vs_bots", true)))
	cfg.set_value("game", "blocks", bool(prefs.get("blocks", false)))
	cfg.set_value("game", "auto_move", bool(prefs.get("auto_move", true)))
	var gt := "snakes" if str(prefs.get("game_type", "ludo")) == "snakes" else "ludo"
	cfg.set_value("game", "game_type", gt)
	var url := str(prefs.get("server_url", "http://127.0.0.1:7350")).strip_edges().trim_suffix("/")
	cfg.set_value("online", "server_url", url if url.begins_with("http://") or url.begins_with("https://") else "http://127.0.0.1:7350")
	cfg.set_value("online", "server_key", str(prefs.get("server_key", "")))
	cfg.set_value("accessibility", "reduce_motion", bool(prefs.get("reduce_motion", false)))
	cfg.set_value("accessibility", "rules_seen", bool(prefs.get("rules_seen", false)))
	cfg.save(SETTINGS_PATH)
