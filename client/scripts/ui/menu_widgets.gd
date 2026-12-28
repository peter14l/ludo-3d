class_name MenuWidgets
extends RefCounted
## Small procedural icons and styled controls for the home menu, with no external assets.

static func make_panel_style(
	bg: Color = Tokens.PANEL_BG,
	border: Color = Tokens.PANEL_BORDER,
	radius: int = Tokens.RADIUS,
	pad_x: int = Tokens.SPACE_LG,
	pad_y: int = Tokens.SPACE,
	border_width: int = 1,
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 12
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.6
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_button_style(bg: Color, border: Color, radius: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(Tokens.SPACE)
	return sb


static func make_coin_texture(size: int = 28) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(size - 1) * 0.5
	var r := c - 1.0
	for y in range(size):
		for x in range(size):
			var d := Vector2(float(x) - c, float(y) - c).length()
			if d > r:
				continue
			var col := Tokens.COIN_GOLD
			if d > r - 2.0:
				col = Tokens.COIN_RIM
			else:
				var shine := clampf(1.0 - Vector2(float(x) - c + r * 0.35, float(y) - c + r * 0.35).length() / (r * 1.6), 0.0, 1.0)
				col = col.lightened(shine * 0.28)
			# Four-point star emblem (virtual play-token mark, not a cash symbol).
			var sx := absf(float(x) - c)
			var sy := absf(float(y) - c)
			if (sx < 1.4 and sy < r * 0.48) or (sy < 1.4 and sx < r * 0.48):
				col = Tokens.COIN_RIM
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


static func make_trophy_texture(size: int = 24) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := float(size - 1) * 0.5
	for y in range(size):
		for x in range(size):
			var dx := float(x) - c
			var dy := float(y) - c
			var cup := dx * dx / (c * 0.56 * c * 0.56) + (dy + c * 0.22) * (dy + c * 0.22) / (c * 0.42 * c * 0.42)
			var stem := absf(dx) < 1.4 and dy > c * 0.05 and dy < c * 0.58
			var base := absf(dx) < c * 0.42 and dy > c * 0.55 and dy < c * 0.72
			if (cup < 1.0 and dy < c * 0.24) or stem or base:
				img.set_pixel(x, y, Tokens.GOLD if dy < c * 0.24 else Tokens.COIN_RIM)
	return ImageTexture.create_from_image(img)


static func make_xp_bar(height: int = Tokens.XP_BAR_HEIGHT) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = float(Progression.XP_PER_LEVEL)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.add_theme_stylebox_override("background", make_button_style(Tokens.XP_TRACK, Tokens.XP_TRACK.darkened(0.25), height / 2))
	bar.add_theme_stylebox_override("fill", make_button_style(Tokens.XP_FILL, Tokens.GOLD, height / 2))
	return bar


static func make_icon_button(icon: Texture2D, caption: String, min_width: float = 0.0) -> Button:
	var btn := Button.new()
	btn.text = caption
	btn.icon = icon
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(min_width, Tokens.TOUCH_MIN)
	btn.add_theme_font_size_override("font_size", Tokens.FONT_SMALL)
	btn.add_theme_color_override("font_color", Tokens.TEXT_PRIMARY)
	btn.add_theme_stylebox_override("normal", make_button_style(Tokens.BUTTON_BG, Tokens.BUTTON_BORDER))
	btn.add_theme_stylebox_override("hover", make_button_style(Tokens.BUTTON_BG.lightened(0.10), Tokens.GOLD))
	btn.add_theme_stylebox_override("pressed", make_button_style(Tokens.BUTTON_ACTIVE_BG, Tokens.GOLD))
	btn.add_theme_stylebox_override("focus", make_button_style(Tokens.BUTTON_BG, Tokens.GOLD))
	btn.add_theme_stylebox_override("disabled", make_button_style(Tokens.BUTTON_BG.darkened(0.3), Tokens.BUTTON_BORDER))
	return btn


static func attach_hover_pulse(btn: Button, reduce_motion: bool = false) -> void:
	if reduce_motion:
		return
	btn.resized.connect(func() -> void: btn.pivot_offset = btn.size * 0.5)
	btn.mouse_entered.connect(func() -> void:
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.035, 1.035), Tokens.PULSE_DURATION * 0.6)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		var tw := btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, Tokens.PULSE_DURATION * 0.6)\
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
