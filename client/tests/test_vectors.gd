extends RefCounted
## Checks the shared vector file is well formed. T-004 adds the rules assertions.


func run() -> Array[String]:
	var failures: Array[String] = []
	var path := ProjectSettings.globalize_path("res://").path_join("../shared/rules-vectors.json")
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.has("cases"):
		return ["cannot read " + path]
	for case: Dictionary in data["cases"]:
		for key: String in ["name", "state", "roll", "legal"]:
			if not case.has(key):
				failures.append("case missing " + key)
	return failures
