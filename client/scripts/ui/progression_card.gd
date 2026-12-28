class_name ProgressionCard
extends PanelContainer
## Visual level, XP and coin readout for the home menu; animates on level-up and coin spend.

signal reset_requested()

const BADGE_SIZE := 52.0

var _level_badge: LevelBadge
var _coin_icon: TextureRect
var _coin_label: Label
var _trophy_icon: TextureRect
var _wins_label: Label
var _xp_bar: ProgressBar
var _xp_label: Label
var _coin_tween: Tween
var _xp_tween: Tween
var _reduce_motion: bool = false


static func create(reduce_motion: bool = false) -> ProgressionCard:
	var card := ProgressionCard.new()
	card._reduce_motion = reduce_motion
	card.add_theme_stylebox_override("panel", MenuWidgets.make_panel_style(
		Color(0.10, 0.12, 0.18, 0.88), Color(0.76, 0.62, 0.34, 0.35), 12, 1, Tokens.SPACE
	))
	card.custom_minimum_size = Vector2(0, 92)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", Tokens.SPACE)
	card.add_child(row)

	card._level_badge = LevelBadge.new()
	card._level_badge.custom_minimum_size = Vector2(BADGE_SIZE, BADGE_SIZE)
	row.add_child(card._level_badge)

	var details := VBoxContainer.new()
	details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_theme_constant_override("separation", 3)
	row.add_child(details)

	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", Tokens.SPACE_LG)
	details.add_child(stats_row)

	card._coin_icon = TextureRect.new()
	card._coin_icon.texture = MenuWidgets.make_coin_texture(22)
	card._coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card._coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	card._coin_icon.custom_minimum_size = Vector2(22, 22)
	stats_row.add_child(card._coin_icon)

	card._coin_label = Label.new()
	card._coin_label.add_theme_color_override("font_color", Tokens.COIN_GOLD)
	card._coin_label.add_theme_font_size_override("font_size", Tokens.FONT_MEDIUM)
	stats_row.add_child(card._coin_label)

	card._trophy_icon = TextureRect.new()
	card._trophy_icon.texture = MenuWidgets.make_trophy_texture(20)
	card._trophy_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	card._trophy_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	card._trophy_icon.custom_minimum_size = Vector2(20, 20)
	stats_row.add_child(card._trophy_icon)

	card._wins_label = Label.new()
	card._wins_label.add_theme_color_override("font_color", Tokens.TEXT_SECONDARY)
	card._wins_label.add_theme_font_size_override("font_size", Tokens.FONT_SMALL)
	stats_row.add_child(card._wins_label)

	card._xp_bar = MenuWidgets.make_xp_bar(Tokens.XP_BAR_HEIGHT)
	details.add_child(card._xp_bar)

	card._xp_label = Label.new()
	card._xp_label.add_theme_color_override("font_color", Tokens.TEXT_SECONDARY)
	card._xp_label.add_theme_font_size_override("font_size", Tokens.FONT_SMALL - 2)
	details.add_child(card._xp_label)

	var reset_btn := MenuWidgets.make_icon_button(null, "Reset", 64)
	reset_btn.custom_minimum_size = Vector2(64, Tokens.TOUCH_MIN)
	reset_btn.pressed.connect(func() -> void: card.reset_requested.emit())
	MenuWidgets.attach_hover_pulse(reset_btn, reduce_motion)
	row.add_child(reset_btn)
	return card


func set_reduce_motion(value: bool) -> void:
	_reduce_motion = value


func set_profile(profile: Dictionary, animate: bool = true) -> void:
	var xp := int(profile.get("xp", 0))
	var level := Progression.level_for_xp(xp)
	var into := Progression.xp_into_level(xp)
	var coins := int(profile.get("coins", 0))
	_level_badge.set_level(level)
	_coin_label.text = str(coins)
	_wins_label.text = str(int(profile.get("wins", 0)))
	_xp_label.text = "Level %d · %d / %d XP" % [level, into, Progression.XP_PER_LEVEL]
	var target := float(into)
	if not animate or _reduce_motion:
		_xp_bar.value = target
		return
	if _xp_tween != null and _xp_tween.is_valid():
		_xp_tween.kill()
	_xp_tween = create_tween()
	_xp_tween.tween_property(_xp_bar, "value", 0.0, 0.01)
	_xp_tween.tween_property(_xp_bar, "value", target, Tokens.XP_TWEEN_DURATION)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if target >= float(Progression.XP_PER_LEVEL) - 1.0:
		_level_badge.pulse()


func pulse_coins() -> void:
	if _reduce_motion or not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_property(_coin_icon, "scale", Vector2(1.35, 1.35), Tokens.PULSE_DURATION * 0.4)\
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_coin_icon, "scale", Vector2.ONE, Tokens.PULSE_DURATION * 0.6)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
