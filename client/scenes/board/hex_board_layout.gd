class_name HexBoardLayout
extends RefCounted
## Pure 6-arm hexagonal Ludo board layout (78 main track, 30 home column, 24 yard nests).
## Exact same 13 squares/arm rhythm as classic Ludo, spaced evenly at 60-degree intervals.

const ARM_COUNT := 6
const BOARD_TOP_Y := 0.18
const TILE_SIZE := 0.56
const LANE_OFFSET := 0.64
const STEP := 0.64
const INNER_R := 1.85
const YARD_R := 4.45
const BOARD_RADIUS := 6.05


static func arm_angle(seat: int) -> float:
	# Seat 0 (Red) points toward the player (+Z / 90 deg), clockwise around the board.
	return deg_to_rad(90.0 + float(seat) * 60.0)


static func arm_dir(seat: int) -> Vector2:
	var a := arm_angle(seat)
	return Vector2(cos(a), sin(a))


static func arm_perp(seat: int) -> Vector2:
	var d := arm_dir(seat)
	return Vector2(-d.y, d.x)


static func _arm_point(seat: int, radial_step: int, lane: float, y: float) -> Vector3:
	var r := INNER_R + float(radial_step) * STEP
	var p := arm_dir(seat) * r + arm_perp(seat) * (lane * LANE_OFFSET)
	return Vector3(p.x, y, p.y)


static func arm_rotation_y(seat: int) -> float:
	return -arm_angle(seat)


static func track_position(square: int, y: float = BOARD_TOP_Y) -> Vector3:
	var idx := posmod(square, LudoRules.HEX_TRACK_LENGTH)
	var arm := int(idx / 13)
	var local := idx % 13
	var next_arm := (arm + 1) % ARM_COUNT
	if local <= 4:
		# 0..4: inward along own arm's clockwise-facing lane (+1, facing next_arm)
		return _arm_point(arm, 4 - local, 1.0, y)
	if local <= 10:
		# 5..10: outward along next_arm's counter-clockwise-facing lane (-1, facing arm)
		return _arm_point(next_arm, local - 5, -1.0, y)
	if local == 11:
		# 11: tip center square right before home column
		return _arm_point(next_arm, 5, 0.0, y)
	# 12: tip corner square feeding into next_arm's start square (0)
	return _arm_point(next_arm, 5, 1.0, y)


static func track_rotation_y(square: int) -> float:
	var idx := posmod(square, LudoRules.HEX_TRACK_LENGTH)
	var arm := int(idx / 13)
	var local := idx % 13
	var use_arm := arm if local <= 4 else (arm + 1) % ARM_COUNT
	return arm_rotation_y(use_arm)


static func home_column_position(seat: int, step_index: int, y: float = BOARD_TOP_Y) -> Vector3:
	# 5 squares straight inward down the middle lane (lane = 0).
	var clamped := clampi(step_index, 0, 4)
	return _arm_point(seat, 4 - clamped, 0.0, y)


static func yard_center(seat: int, y: float = BOARD_TOP_Y) -> Vector3:
	var a := arm_angle(seat) - deg_to_rad(30.0)
	return Vector3(cos(a) * YARD_R, y, sin(a) * YARD_R)


static func yard_position(seat: int, token_index: int, y: float = BOARD_TOP_Y) -> Vector3:
	var a := arm_angle(seat) - deg_to_rad(30.0)
	var d := Vector2(cos(a), sin(a))
	var p := Vector2(-d.y, d.x)
	var offsets := [
		Vector2(-0.46, -0.46),
		Vector2(0.46, -0.46),
		Vector2(-0.46, 0.46),
		Vector2(0.46, 0.46),
	]
	var off: Vector2 = offsets[clampi(token_index, 0, 3)]
	var center := Vector2(d.x * YARD_R, d.y * YARD_R)
	var pt := center + d * off.y + p * off.x
	return Vector3(pt.x, y, pt.y)


static func home_position(seat: int, token_index: int, y: float = BOARD_TOP_Y + 0.04) -> Vector3:
	var d := arm_dir(seat)
	var p := arm_perp(seat)
	var spread := (float(token_index) - 1.5) * 0.24
	var pt := d * 1.12 + p * spread
	return Vector3(pt.x, y, pt.y)


static func token_world_position(seat: int, token_index: int, progress: int) -> Vector3:
	if progress == LudoRules.YARD:
		return yard_position(seat, token_index)
	if progress == LudoRules.HEX_HOME:
		return home_position(seat, token_index)
	if progress > LudoRules.HEX_MAIN_LAST:
		return home_column_position(seat, progress - LudoRules.HEX_MAIN_LAST - 1)
	var sq := LudoRules.board_square(seat, progress, true)
	return track_position(sq)
