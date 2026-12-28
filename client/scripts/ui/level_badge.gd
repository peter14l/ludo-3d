class_name LevelBadge
extends Control
## Circular level emblem that pulses when the player levels up.

var _level: int = 1
var _pulse_scale: float = 1.0


func set_level(level: int) -> void:
	_level = level
	queue_redraw()


func pulse() -> void:
	if not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_property(self, "_pulse_scale", 1.18, Tokens.PULSE_DURATION * 0.4)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_pulse_scale", 1.0, Tokens.PULSE_DURATION * 0.6)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var radius := minf(size.x, size.y) * 0.5 * _pulse_scale
	var c := size * 0.5
	draw_circle(c, radius, Tokens.COIN_RIM)
	draw_circle(c, radius - 3.0, Tokens.GOLD)
	draw_arc(c, radius - 5.0, 0.0, TAU, 32, Tokens.CREAM.lightened(0.1), 1.5, true)
	var font := get_theme_default_font()
	if font == null:
		return
	draw_string(font, c + Vector2(0, 7), str(_level), HORIZONTAL_ALIGNMENT_CENTER, -1, 22, Tokens.INK)
