extends RefCounted
## Guards against parse errors in the main board script (headless tests do not instantiate it).


func run() -> Array[String]:
	var failures: Array[String] = []
	var paths := [
		"res://scenes/board/ludo_board_3d.gd",
		"res://scenes/board/snakes_board_builder.gd",
		"res://scripts/net/online_session.gd",
		"res://scripts/ui/menu_widgets.gd",
		"res://scripts/ui/progression_card.gd",
		"res://scripts/ui/rules_legend.gd",
	]
	for path: String in paths:
		var script: GDScript = load(path) as GDScript
		if script == null or not script.can_instantiate():
			failures.append("%s failed to compile" % path)
	return failures
