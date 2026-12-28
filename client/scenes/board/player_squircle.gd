class_name PlayerSquircle
extends VBoxContainer
## Razor-sharp anti-aliased squircle player card (avatar/video slot, seat ring, name, mic badge, reaction bubble).
## Uses StyleBoxFlat anti-aliasing directly (no jagged CLIP_CHILDREN_AND_DRAW mask).

const SIZES: Array[int] = [96, 136, 184]
const RADII: Array[int] = [24, 34, 46]

const SQUIRCLE_SHADER := """
shader_type canvas_item;
uniform float radius_norm : hint_range(0.0, 0.5) = 0.24;
uniform float tex_aspect : hint_range(0.25, 4.0) = 1.7778;
void fragment() {
	float a = clamp(tex_aspect, 0.25, 4.0);
	vec2 uv = UV;
	if (a > 1.0) {
		uv.x = (uv.x - 0.5) / a + 0.5;
	} else {
		uv.y = (uv.y - 0.5) * a + 0.5;
	}
	vec4 tex = texture(TEXTURE, clamp(uv, vec2(0.0), vec2(1.0)));
	vec2 p = UV - vec2(0.5);
	vec2 half_size = vec2(0.5 - radius_norm);
	vec2 q = abs(p) - half_size;
	float dist = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - radius_norm;
	float alpha = 1.0 - smoothstep(-0.008, 0.008, dist);
	COLOR = vec4(tex.rgb, tex.a * alpha);
}
"""

var seat: int = 0
var _frame: PanelContainer
var _monogram: Label
var _shape_badge: Label
var _name_panel: PanelContainer
var _name_label: Label
var _mic_pill: PanelContainer
var _reaction_panel: PanelContainer
var _reaction_label: Label
var _reaction_tween: Tween
var _size_tier: int = 1
var _is_active: bool = false
var _is_speaking: bool = false
var _cached_state_key: String = ""
var _video_rect: TextureRect


func _make_aa_style(
	bg: Color,
	border: Color,
	border_w: int,
	radius: int,
	pad_x: int = 0,
	pad_y: int = 0,
	shadow_sz: int = 0
) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.border_color = border
	st.border_width_left = border_w
	st.border_width_right = border_w
	st.border_width_top = border_w
	st.border_width_bottom = border_w
	st.corner_radius_top_left = radius
	st.corner_radius_top_right = radius
	st.corner_radius_bottom_left = radius
	st.corner_radius_bottom_right = radius
	st.corner_detail = 12
	st.anti_aliasing = true
	st.anti_aliasing_size = 1.6
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	if shadow_sz > 0 and not OS.has_feature("web"):
		st.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
		st.shadow_size = shadow_sz
		st.shadow_offset = Vector2(0, 4)
	return st


func setup(p_seat: int, shape: String, seat_color: Color) -> void:
	seat = p_seat
	add_theme_constant_override("separation", 6)
	alignment = BoxContainer.ALIGNMENT_CENTER

	# Floating reaction bubble (smoothly anti-aliased pill).
	_reaction_panel = PanelContainer.new()
	_reaction_panel.visible = false
	_reaction_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_reaction_panel.add_theme_stylebox_override(
		"panel",
		_make_aa_style(Color(0.08, 0.10, 0.16, 0.96), seat_color, 2, 12, 12, 5, 6)
	)
	add_child(_reaction_panel)

	_reaction_label = Label.new()
	_reaction_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reaction_label.add_theme_color_override("font_color", Color("f4efe5"))
	_reaction_label.add_theme_font_size_override("font_size", 14)
	_reaction_panel.add_child(_reaction_label)

	# Smooth rounded squircle avatar/video container (NO clip_children stair-stepping).
	_frame = PanelContainer.new()
	_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_frame)

	var inner := MarginContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		inner.add_theme_constant_override(side, 3)
	_frame.add_child(inner)

	_video_rect = TextureRect.new()
	_video_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_video_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_video_rect.visible = false
	var shader := Shader.new()
	shader.code = SQUIRCLE_SHADER
	var smat := ShaderMaterial.new()
	smat.shader = shader
	smat.set_shader_parameter("radius_norm", 0.24)
	_video_rect.material = smat
	inner.add_child(_video_rect)

	_monogram = Label.new()
	_monogram.set_anchors_preset(Control.PRESET_FULL_RECT)
	_monogram.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_monogram.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_monogram.add_theme_color_override("font_color", Color("f4efe5"))
	_monogram.text = "?"
	inner.add_child(_monogram)

	var badges := Control.new()
	badges.set_anchors_preset(Control.PRESET_FULL_RECT)
	badges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(badges)

	_shape_badge = Label.new()
	_shape_badge.text = shape
	_shape_badge.add_theme_color_override("font_color", seat_color.lightened(0.32))
	_shape_badge.add_theme_font_size_override("font_size", 14)
	badges.add_child(_shape_badge)

	_mic_pill = PanelContainer.new()
	_mic_pill.visible = false
	_mic_pill.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_mic_pill.offset_left = -36
	_mic_pill.offset_top = -20
	_mic_pill.add_theme_stylebox_override(
		"panel",
		_make_aa_style(Color("1f7a52"), Color("6ce0aa"), 1, 7, 5, 1, 0)
	)
	var mic_lbl := Label.new()
	mic_lbl.text = "MIC"
	mic_lbl.add_theme_color_override("font_color", Color.WHITE)
	mic_lbl.add_theme_font_size_override("font_size", 9)
	_mic_pill.add_child(mic_lbl)
	badges.add_child(_mic_pill)

	# Crisp name pill underneath so text stays razor sharp over any wood grain or fog.
	_name_panel = PanelContainer.new()
	_name_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_name_panel.add_theme_stylebox_override(
		"panel",
		_make_aa_style(Color(0.07, 0.08, 0.12, 0.86), Color(1, 1, 1, 0.14), 1, 9, 10, 3, 4)
	)
	add_child(_name_panel)

	_name_label = Label.new()
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.add_theme_color_override("font_color", Color("f4efe5"))
	_name_label.add_theme_font_size_override("font_size", 13)
	_name_label.text = ""
	_name_panel.add_child(_name_label)

	set_size_tier(1)
	set_active(false)


func set_player_name(display_name: String) -> void:
	var clean := display_name.strip_edges()
	if clean.is_empty():
		clean = "Player"
	_name_label.text = clean.left(14)
	var parts := clean.split(" ", false)
	var initials := ""
	if parts.size() >= 2:
		initials = (parts[0].left(1) + parts[1].left(1)).to_upper()
	else:
		initials = clean.left(2).to_upper()
	_monogram.text = initials


func set_mic_active(active: bool) -> void:
	if _mic_pill != null:
		_mic_pill.visible = active


func set_size_tier(tier: int) -> void:
	_size_tier = clampi(tier, 0, SIZES.size() - 1)
	var px := SIZES[_size_tier]
	_frame.custom_minimum_size = Vector2(px, px)
	_monogram.add_theme_font_size_override("font_size", int(round(px * 0.36)))
	_update_frame_style()


func total_height_estimate() -> float:
	return float(SIZES[_size_tier]) + 56.0


func total_width_estimate() -> float:
	return maxf(float(SIZES[_size_tier]), 108.0) + 12.0


func set_active(active: bool) -> void:
	_is_active = active
	_update_frame_style()


func set_speaking(speaking: bool) -> void:
	_is_speaking = speaking
	_update_frame_style()


func set_video_texture(tex: Texture2D, mirrored: bool = false) -> void:
	if _video_rect == null:
		return
	_video_rect.texture = tex
	_video_rect.flip_h = mirrored
	if tex != null and _video_rect.material is ShaderMaterial:
		var tw := float(tex.get_width())
		var th := float(tex.get_height())
		if tw > 16.0 and th > 16.0:
			(_video_rect.material as ShaderMaterial).set_shader_parameter("tex_aspect", clampf(tw / th, 0.25, 4.0))
	_video_rect.visible = tex != null
	if _monogram != null:
		_monogram.visible = tex == null


func _process(_delta: float) -> void:
	if _video_rect != null and _video_rect.visible and _video_rect.texture != null and _video_rect.material is ShaderMaterial:
		var tw := float(_video_rect.texture.get_width())
		var th := float(_video_rect.texture.get_height())
		if tw > 16.0 and th > 16.0:
			(_video_rect.material as ShaderMaterial).set_shader_parameter("tex_aspect", clampf(tw / th, 0.25, 4.0))


func _update_frame_style() -> void:
	var key := "%d:%s:%s" % [_size_tier, str(_is_active), str(_is_speaking)]
	if key == _cached_state_key:
		return
	_cached_state_key = key
	var seat_color: Color = Tokens.SEAT_COLORS[clampi(seat, 0, Tokens.SEAT_COLORS.size() - 1)]
	var r := RADII[_size_tier]
	var border_col := seat_color.lightened(0.10)
	var border_w := 2
	if _is_speaking:
		border_col = Color("4ee69f")
		border_w = 4
	elif _is_active:
		border_col = Color("f2b21b")
		border_w = 3
	_frame.add_theme_stylebox_override(
		"panel",
		_make_aa_style(
			seat_color.darkened(0.50),
			border_col,
			border_w,
			r,
			0,
			0,
			10
		)
	)


func show_reaction(text: String) -> void:
	if _reaction_tween != null and _reaction_tween.is_valid():
		_reaction_tween.kill()
	_reaction_label.text = text
	_reaction_panel.visible = true
	_reaction_panel.modulate = Color(1, 1, 1, 1)
	_reaction_tween = create_tween()
	_reaction_tween.tween_interval(1.9)
	_reaction_tween.tween_property(_reaction_panel, "modulate:a", 0.0, 0.45)
	_reaction_tween.tween_callback(func() -> void: _reaction_panel.visible = false)
