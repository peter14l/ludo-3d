extends Control
## Placeholder start scene, replaced by the Home screen in T-031.


func _ready() -> void:
	var background := ColorRect.new()
	background.color = preload("res://theme/tokens.gd").TABLE
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var label := Label.new()
	label.text = "Ludo %s" % ProjectSettings.get_setting("application/config/version")
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
