extends SceneTree
## Runs every res://tests/test_*.gd. Each provides run() -> Array[String] of failures.


func _init() -> void:
	var failures: Array[String] = []
	var count := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script: GDScript = load("res://tests/" + file)
		if script == null or not script.can_instantiate():
			failures.append("%s: failed to load" % file)
			continue
		count += 1
		for failure: String in script.new().run():
			failures.append("%s: %s" % [file, failure])
	if count == 0:
		failures.append("no tests found")
	for failure in failures:
		printerr(failure)
	print("%d test files, %d failures" % [count, failures.size()])
	quit(0 if failures.is_empty() else 1)
