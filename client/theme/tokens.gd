class_name Tokens
## Design tokens. Keep in step with docs/DESIGN.md.

const TABLE := Color("1f2a44")
const BOARD := Color("f4f6f8")
const INK := Color("171c28")
const GOLD := Color("f2b21b")
const SUBTLE := Color("d2d7e2")
const CREAM := Color("f4efe5")
const TILE_LIGHT := Color("e6dec8")
const TILE_DARK := Color("c9b997")
const TILE_LADDER := Color("b8d2b2")
const TILE_SNAKE := Color("dbb0a8")
const TILE_GOAL := Color("f2c94c")
const TILE_GROUT := Color("806c52")
const TILE_INK := Color("3b2e20")
const GOAL_INK := Color("5c3d00")
const SNAKE_PALETTE: Array[Color] = [
	Color("2c6e49"),
	Color("9e2a2b"),
	Color("3b5249"),
	Color("b5651d"),
	Color("264653"),
	Color("7f2b3a"),
	Color("3c6e71"),
	Color("6d2e46"),
]
const SEAT_COLORS: Array[Color] = [
	Color("c83c32"), # 0 Red
	Color("1f7a52"), # 1 Green
	Color("f2b21b"), # 2 Yellow
	Color("2860c4"), # 3 Blue
	Color("7e4bc4"), # 4 Purple
	Color("1f9aa3"), # 5 Teal
]

const PANEL_BG := Color("12141f", 0.92)
const PANEL_BORDER := Color("c29e57", 0.45)
const TEXT_PRIMARY := Color("f4efe5")
const TEXT_SECONDARY := Color("b8bfd0")
const BUTTON_BG := Color(0.14, 0.17, 0.24, 0.92)
const BUTTON_BORDER := Color(1, 1, 1, 0.14)
const BUTTON_ACTIVE_BG := Color("e8dcc4")
const COIN_GOLD := Color("f6c445")
const COIN_RIM := Color("c98b18")
const XP_TRACK := Color("2a2f3d")
const XP_FILL := Color("f2b21b")
const TURN_TIMER_HEIGHT := 6
const TURN_TIMEOUT_SEC := 20.0

const SPACE := 8
const SPACE_LG := 16
const RADIUS := 16
const TOUCH_MIN := 48
const FONT_SMALL := 14
const FONT_MEDIUM := 18
const FONT_TITLE := 32
const XP_BAR_HEIGHT := 12
const XP_TWEEN_DURATION := 0.85
const PULSE_DURATION := 0.45
