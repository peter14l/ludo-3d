class_name RulesLegend
extends CanvasLayer
## Compact, visual rules overlay for first-time players (Ludo, Snake & Ladder, Hex Ludo).

signal closed()

const RULES_TEXT := {
	"ludo": "Roll a 6 to leave your yard. Move around the track, turn into your home column, and land exactly on the centre. Captures send rival pieces back to their yard; safe squares hold no captures.",
	"snakes": "Roll a 6 to enter square 1. Climb ladders to jump ahead, avoid snake heads that slide you back, and land exactly on 100 to win. First to finish takes the match.",
	"hex": "Five or six players use the hexagonal board: 72 track squares, 12 per home column, and the same roll-a-6 / exact-finish rules.",
}

var _card: PanelContainer
var _diagram: RulesDiagram
var _title: Label
var _body: Label
var _tabs: Array[Button] = []
var _current_game: String = "ludo"


static func create() -> RulesLegend:
	var legend := RulesLegend.new()
	legend.layer = 9
	legend.visible = false
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.06, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	legend.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	legend.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(440, 0)
	card.add_theme_stylebox_override("panel", MenuWidgets.make_panel_style())
	center.add_child(card)
	legend._card = card

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", Tokens.SPACE)
	card.add_child(col)

	var title := Label.new()
	title.text = "How to play"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Tokens.TEXT_PRIMARY)
	title.add_theme_font_size_override("font_size", 24)
	col.add_child(title)
	legend._title = title

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", Tokens.SPACE)
	col.add_child(tabs)
	for entry: Array in [["ludo", "Ludo"], ["snakes", "Snakes"], ["hex", "Hex Ludo"]]:
		var btn := MenuWidgets.make_icon_button(null, str(entry[1]), 120)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.pressed.connect(func() -> void: legend.show_game(str(entry[0])))
		MenuWidgets.attach_hover_pulse(btn)
		tabs.add_child(btn)
		legend._tabs.append(btn)

	var diagram := RulesDiagram.new()
	diagram.custom_minimum_size = Vector2(0, 180)
	col.add_child(diagram)
	legend._diagram = diagram

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", Tokens.TEXT_SECONDARY)
	body.add_theme_font_size_override("font_size", Tokens.FONT_SMALL)
	col.add_child(body)
	legend._body = body

	var close := MenuWidgets.make_icon_button(null, "Close rules", 140)
	close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close.pressed.connect(func() -> void: legend.hide_legend())
	MenuWidgets.attach_hover_pulse(close)
	col.add_child(close)

	legend.show_game("ludo")
	return legend


func show_game(game_type: String) -> void:
	_current_game = game_type
	var labels := ["Ludo", "Snake & Ladder", "Hex Ludo"]
	var keys := ["ludo", "snakes", "hex"]
	_title.text = "How to play %s" % labels[maxi(0, keys.find(game_type))]
	_body.text = RULES_TEXT.get(game_type, RULES_TEXT["ludo"])
	_diagram.set_game(game_type)
	for i in range(_tabs.size()):
		var active: bool = keys[i] == game_type
		_style_tab(_tabs[i], active)


func _style_tab(btn: Button, active: bool) -> void:
	btn.add_theme_stylebox_override("normal", MenuWidgets.make_button_style(
		Tokens.BUTTON_ACTIVE_BG if active else Tokens.BUTTON_BG,
		Tokens.GOLD if active else Tokens.BUTTON_BORDER,
	))
	btn.add_theme_color_override("font_color", Tokens.INK if active else Tokens.TEXT_PRIMARY)


func show_legend(game_type: String) -> void:
	show_game(game_type)
	visible = true


func hide_legend() -> void:
	visible = false
	closed.emit()


class RulesDiagram extends Control:
	var _game: String = "ludo"

	func set_game(game_type: String) -> void:
		_game = game_type
		queue_redraw()

	func _draw() -> void:
		var rect := Rect2(Vector2(24, 12), size - Vector2(48, 24))
		draw_style_box(MenuWidgets.make_panel_style(Color(0.20, 0.16, 0.12, 0.9), Tokens.COIN_RIM, 10, 0, 0, 2), rect)
		if _game == "snakes":
			var cell := minf(rect.size.x, rect.size.y) / 10.0
			var origin := rect.position + (rect.size - Vector2(cell * 10.0, cell * 10.0)) * 0.5
			for row in range(10):
				for col in range(10):
					var c := Tokens.TILE_LIGHT if (row + col) % 2 == 0 else Tokens.TILE_DARK
					draw_rect(Rect2(origin + Vector2(col * cell, row * cell), Vector2(cell, cell)), c)
			# One ladder and one snake as visual cues.
			draw_line(origin + Vector2(1.5 * cell, 8.5 * cell), origin + Vector2(4.5 * cell, 4.5 * cell), Tokens.COIN_GOLD, 4.0, true)
			draw_line(origin + Vector2(7.5 * cell, 2.5 * cell), origin + Vector2(5.5 * cell, 7.5 * cell), Tokens.SNAKE_PALETTE[0], 5.0, true)
			draw_circle(origin + Vector2(7.5 * cell, 2.5 * cell), 4.0, Tokens.SNAKE_PALETTE[0])
		else:
			var radius := minf(rect.size.x, rect.size.y) * 0.28
			var c := rect.position + rect.size * 0.5
			var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]
			for i in range(4):
				draw_circle(c + corners[i] * radius * 1.4, radius * 0.52, Tokens.SEAT_COLORS[i])
			draw_circle(c, radius * 0.56, Tokens.GOLD)
			draw_arc(c, radius * 0.9, 0.0, TAU, 32, Tokens.CREAM, 3.0, true)
