extends RefCounted
## Verifies progression lives in user://progress.cfg, migrates from settings.cfg, and survives prefs saves.

const SETTINGS_PATH := "user://settings.cfg"
const PROGRESS_PATH := "user://progress.cfg"


func run() -> Array[String]:
	var failures: Array[String] = []
	var had_file := FileAccess.file_exists(SETTINGS_PATH)
	var backup := FileAccess.get_file_as_bytes(SETTINGS_PATH) if had_file else PackedByteArray()
	var had_prog := FileAccess.file_exists(PROGRESS_PATH)
	var prog_backup := FileAccess.get_file_as_bytes(PROGRESS_PATH) if had_prog else PackedByteArray()

	# Legacy migration: a [progress] section in settings.cfg moves to progress.cfg.
	var legacy := ConfigFile.new()
	legacy.load(SETTINGS_PATH)
	legacy.set_value("progress", "coins", 77)
	legacy.save(SETTINGS_PATH)
	if FileAccess.file_exists(PROGRESS_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROGRESS_PATH))
	if int(Progression.load_profile()["coins"]) != 77:
		failures.append("legacy progression did not migrate")

	var profile := Progression.load_profile()
	profile["coins"] = 220
	profile["xp"] = 150
	profile["wins"] = 3
	profile["unlocked_boards"] = ["walnut", "ivory"]
	profile["unlocked_pawns"] = ["heirloom", "wood"]
	Progression.save_profile(profile)

	var prefs := GameThemes.load_prefs()
	prefs["player_name"] = "Tester"
	prefs["board_theme"] = 1
	GameThemes.save_prefs(prefs)

	var reloaded := Progression.load_profile()
	if int(reloaded["coins"]) != 220:
		failures.append("saving prefs wiped coins")
	if int(reloaded["xp"]) != 150:
		failures.append("saving prefs wiped xp")
	if int(reloaded["wins"]) != 3:
		failures.append("saving prefs wiped wins")
	if not (reloaded["unlocked_boards"] as Array).has("ivory"):
		failures.append("saving prefs wiped board unlocks")
	if not (reloaded["unlocked_pawns"] as Array).has("wood"):
		failures.append("saving prefs wiped pawn unlocks")

	var reloaded_prefs := GameThemes.load_prefs()
	if str(reloaded_prefs["player_name"]) != "Tester":
		failures.append("saving profile wiped player name")
	if int(reloaded_prefs["board_theme"]) != 1:
		failures.append("saving profile wiped board theme")

	Progression.save_profile(reloaded)
	var final_prefs := GameThemes.load_prefs()
	if str(final_prefs["player_name"]) != "Tester" or int(final_prefs["board_theme"]) != 1:
		failures.append("second profile save wiped prefs")
	if int(Progression.reset_profile()["coins"]) != 0:
		failures.append("reset_profile did not clear coins")

	if had_file:
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
		f.store_buffer(backup)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS_PATH))
	if had_prog:
		var pf := FileAccess.open(PROGRESS_PATH, FileAccess.WRITE)
		pf.store_buffer(prog_backup)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(PROGRESS_PATH))
	return failures
