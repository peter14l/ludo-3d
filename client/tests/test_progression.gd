extends RefCounted
## Unit tests for virtual coin/XP rewards, level-up thresholds, and cosmetic unlocks.


func run() -> Array[String]:
	var failures: Array[String] = []

	var r1 := Progression.calculate_match_reward(0, 2, 3)
	if int(r1["coins"]) != 165 or int(r1["xp"]) != 120:
		failures.append("1st + 2 cap + 3 sixes should be 165 coins / 120 xp, got %s" % str(r1))

	var r2 := Progression.calculate_match_reward(1, 0, 0)
	if int(r2["coins"]) != 60 or int(r2["xp"]) != 80:
		failures.append("2nd should be 60 coins / 80 xp")

	var r3 := Progression.calculate_match_reward(2, 0, 0)
	if int(r3["coins"]) != 35 or int(r3["xp"]) != 50:
		failures.append("3rd should be 35 coins / 50 xp")

	var r4 := Progression.calculate_match_reward(3, 0, 0)
	if int(r4["coins"]) != 15 or int(r4["xp"]) != 25:
		failures.append("4th should be 15 coins / 25 xp")

	var prof := {"coins": 120, "xp": 150, "wins": 0, "unlocked_boards": ["walnut"], "unlocked_pawns": ["heirloom"]}
	var applied := Progression.apply_reward(prof, {"coins": 100, "xp": 120, "won": true})
	if not bool(applied["leveled_up"]) or int(applied["new_level"]) != 2:
		failures.append("150 + 120 XP should level up from 1 to 2")
	if int(applied["xp_in_level"]) != 70:
		failures.append("xp_in_level should be 70, got %d" % int(applied["xp_in_level"]))
	if int(prof["wins"]) != 1:
		failures.append("wins should increment to 1")

	# Unlocks: ivory costs 150 (we now have 220), obsidian costs 300 (too expensive).
	if Progression.try_unlock(prof, "board", "obsidian"):
		failures.append("should not unlock obsidian with 220 coins")
	if not Progression.try_unlock(prof, "board", "ivory"):
		failures.append("should unlock ivory with 220 coins")
	if int(prof["coins"]) != 70:
		failures.append("coins after unlocking ivory should be 70, got %d" % int(prof["coins"]))
	if not Progression.is_unlocked(prof, "board", "ivory"):
		failures.append("ivory should report unlocked")

	return failures
