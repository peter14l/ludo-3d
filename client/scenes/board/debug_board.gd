extends Control
## Flat 2D debug board for playing a full 4-player local match via LocalSession (T-012).

const SEAT_NAMES: Array[String] = ["Red", "Green", "Yellow", "Blue"]

var _session := LocalSession.new([0, 1, 2, 3], false)
var _status_label: Label
var _roll_label: Label
var _roll_button: Button
var _token_buttons: Array[Button] = []
var _info_label: Label


func _ready() -> void:
	_build_ui()
	_session.state_changed.connect(_on_state_changed)
	_session.rolled.connect(_on_rolled)
	_session.moved.connect(_on_moved)
	_session.ended.connect(_on_ended)
	_session.failed.connect(_on_failed)
	_session.start()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Tokens.TABLE
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, Tokens.SPACE * 2)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", Tokens.SPACE * 2)
	margin.add_child(root)

	_status_label = Label.new()
	_status_label.text = "Ludo debug board"
	root.add_child(_status_label)

	_roll_label = Label.new()
	_roll_label.text = "Roll the die"
	root.add_child(_roll_label)

	_roll_button = Button.new()
	_roll_button.text = "Roll the die"
	_roll_button.custom_minimum_size = Vector2(0, Tokens.TOUCH_MIN)
	_roll_button.pressed.connect(func() -> void: _session.roll())
	root.add_child(_roll_button)

	var token_grid := GridContainer.new()
	token_grid.columns = 2
	token_grid.add_theme_constant_override("h_separation", Tokens.SPACE)
	token_grid.add_theme_constant_override("v_separation", Tokens.SPACE)
	root.add_child(token_grid)

	for i in range(4):
		var btn := Button.new()
		btn.text = "Token %d" % (i + 1)
		btn.custom_minimum_size = Vector2(0, Tokens.TOUCH_MIN)
		btn.disabled = true
		var idx := i
		btn.pressed.connect(func() -> void: _session.move(idx))
		token_grid.add_child(btn)
		_token_buttons.append(btn)

	_info_label = Label.new()
	_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_info_label)

	var restart := Button.new()
	restart.text = "New game"
	restart.custom_minimum_size = Vector2(0, Tokens.TOUCH_MIN)
	restart.pressed.connect(func() -> void: _session.start())
	root.add_child(restart)


func _on_state_changed(state: Dictionary) -> void:
	if state.is_empty():
		return
	var turn := int(state["turn"])
	if _session.get_phase() == "ended":
		_roll_button.disabled = true
	else:
		_roll_button.disabled = _session.get_phase() != "await_roll"
		_status_label.text = "%s's turn" % SEAT_NAMES[turn]
	for btn: Button in _token_buttons:
		btn.disabled = true
	var lines: Array[String] = []
	for p: Variant in state["players"]:
		var seat := int(p)
		lines.append("%s: %s" % [SEAT_NAMES[seat], str(state["tokens"][str(seat)])])
	_info_label.text = "\n".join(lines)


func _on_rolled(seat: int, value: int, legal: Array[int]) -> void:
	_roll_label.text = "%s rolled %d" % [SEAT_NAMES[seat], value]
	_roll_button.disabled = true
	var seat_tokens: Array = _session.get_state()["tokens"][str(seat)]
	for i in range(_token_buttons.size()):
		var btn := _token_buttons[i]
		var progress := int(seat_tokens[i])
		var pos_text := "yard" if progress == LudoRules.YARD else ("home" if progress == LudoRules.HOME else str(progress))
		btn.text = "Token %d (%s)" % [i + 1, pos_text]
		btn.disabled = not legal.has(i)


func _on_moved(seat: int, token: int, _path: Array[int], captured: Array[Dictionary]) -> void:
	var note := "%s moved token %d" % [SEAT_NAMES[seat], token + 1]
	if not captured.is_empty():
		note += " (captured %d)" % captured.size()
	_roll_label.text = note


func _on_ended(order: Array[int]) -> void:
	var names: Array[String] = []
	for seat: int in order:
		names.append(SEAT_NAMES[seat])
	_status_label.text = "Game over: %s" % " > ".join(names)


func _on_failed(code: String) -> void:
	_roll_label.text = "Action failed: %s" % code
