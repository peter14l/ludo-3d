extends RefCounted
## Tests for procedural menu icons, progression card, and visual rules legend.


func run() -> Array[String]:
	var failures: Array[String] = []
	var coin := MenuWidgets.make_coin_texture(24)
	var trophy := MenuWidgets.make_trophy_texture(20)
	if coin.get_width() != 24 or coin.get_height() != 24:
		failures.append("coin icon size mismatch")
	if trophy.get_width() != 20 or trophy.get_height() != 20:
		failures.append("trophy icon size mismatch")

	var legend := RulesLegend.create()
	for key: String in ["ludo", "snakes", "hex"]:
		legend.show_game(key)
		if legend._body.text.is_empty():
			failures.append("rules legend missing text for %s" % key)
	legend.free()

	var card := ProgressionCard.create(false)
	card.set_profile({"coins": 120, "xp": 250, "wins": 3}, false)
	if int(card._level_badge._level) != 2:
		failures.append("250 XP should show level 2 on the progression card")
	if card._coin_label.text != "120":
		failures.append("progression card coin readout should show 120")
	card.set_reduce_motion(true)
	card.pulse_coins()
	card.free()
	return failures
