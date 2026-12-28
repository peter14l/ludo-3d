class_name BoardLayout
extends RefCounted
## Pure 15x15 classic Ludo board coordinate layout mapped to 3D world space.
## Center of the board sits at (0, 0, 0); +X is right, +Z is toward the player (Red bottom-left).

const GRID_SIZE := 15
const CELL := 0.72
const BOARD_TOP_Y := 0.18
const TILE_HEIGHT := 0.035
const TRACK_GRID: Array[Vector2i] = [
	# Seat 0 (Red) arm: indices 0..12
	Vector2i(6, 13), Vector2i(6, 12), Vector2i(6, 11), Vector2i(6, 10), Vector2i(6, 9),
	Vector2i(5, 8), Vector2i(4, 8), Vector2i(3, 8), Vector2i(2, 8), Vector2i(1, 8), Vector2i(0, 8),
	Vector2i(0, 7), Vector2i(0, 6),
	# Seat 1 (Green) arm: indices 13..25
	Vector2i(1, 6), Vector2i(2, 6), Vector2i(3, 6), Vector2i(4, 6), Vector2i(5, 6),
	Vector2i(6, 5), Vector2i(6, 4), Vector2i(6, 3), Vector2i(6, 2), Vector2i(6, 1), Vector2i(6, 0),
	Vector2i(7, 0), Vector2i(8, 0),
	# Seat 2 (Yellow) arm: indices 26..38
	Vector2i(8, 1), Vector2i(8, 2), Vector2i(8, 3), Vector2i(8, 4), Vector2i(8, 5),
	Vector2i(9, 6), Vector2i(10, 6), Vector2i(11, 6), Vector2i(12, 6), Vector2i(13, 6), Vector2i(14, 6),
	Vector2i(14, 7), Vector2i(14, 8),
	# Seat 3 (Blue) arm: indices 39..51
	Vector2i(13, 8), Vector2i(12, 8), Vector2i(11, 8), Vector2i(10, 8), Vector2i(9, 8),
	Vector2i(8, 9), Vector2i(8, 10), Vector2i(8, 11), Vector2i(8, 12), Vector2i(8, 13), Vector2i(8, 14),
	Vector2i(7, 14), Vector2i(6, 14),
]

const HOME_COLUMNS: Array = [
	[Vector2i(7, 13), Vector2i(7, 12), Vector2i(7, 11), Vector2i(7, 10), Vector2i(7, 9)],
	[Vector2i(1, 7), Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 7), Vector2i(5, 7)],
	[Vector2i(7, 1), Vector2i(7, 2), Vector2i(7, 3), Vector2i(7, 4), Vector2i(7, 5)],
	[Vector2i(13, 7), Vector2i(12, 7), Vector2i(11, 7), Vector2i(10, 7), Vector2i(9, 7)],
]

# Center of each 6x6 corner yard in grid coordinates.
const YARD_CENTERS: Array[Vector2] = [
	Vector2(2.5, 11.5),  # Seat 0 Red (bottom-left)
	Vector2(2.5, 2.5),   # Seat 1 Green (top-left)
	Vector2(11.5, 2.5),  # Seat 2 Yellow (top-right)
	Vector2(11.5, 11.5), # Seat 3 Blue (bottom-right)
]

const YARD_OFFSETS: Array[Vector2] = [
	Vector2(-1.05, -1.05),
	Vector2(1.05, -1.05),
	Vector2(-1.05, 1.05),
	Vector2(1.05, 1.05),
]

const HOME_OFFSETS: Array[Vector2] = [
	Vector2(-0.22, 0.56), # Seat 0 Red (bottom triangle)
	Vector2(-0.56, -0.22), # Seat 1 Green (left triangle)
	Vector2(0.22, -0.56),  # Seat 2 Yellow (top triangle)
	Vector2(0.56, 0.22),   # Seat 3 Blue (right triangle)
]


static func board_span() -> float:
	return float(GRID_SIZE) * CELL


static func grid_to_world(grid: Vector2, y: float = BOARD_TOP_Y) -> Vector3:
	var half := float(GRID_SIZE - 1) * 0.5
	return Vector3((grid.x - half) * CELL, y, (grid.y - half) * CELL)


static func track_position(square: int, y: float = BOARD_TOP_Y) -> Vector3:
	var idx := posmod(square, TRACK_GRID.size())
	var cell := TRACK_GRID[idx]
	return grid_to_world(Vector2(cell.x, cell.y), y)


static func home_column_position(seat: int, step_index: int, y: float = BOARD_TOP_Y) -> Vector3:
	var col: Array = HOME_COLUMNS[seat]
	var cell: Vector2i = col[clampi(step_index, 0, col.size() - 1)]
	return grid_to_world(Vector2(cell.x, cell.y), y)


static func yard_position(seat: int, token_index: int, y: float = BOARD_TOP_Y) -> Vector3:
	var center := YARD_CENTERS[seat]
	var off := YARD_OFFSETS[token_index]
	return grid_to_world(center + off, y)


static func home_position(seat: int, token_index: int, y: float = BOARD_TOP_Y + 0.04) -> Vector3:
	var base := HOME_OFFSETS[seat] * CELL
	var perp := Vector2(-base.y, base.x).normalized()
	var spread := (float(token_index) - 1.5) * (CELL * 0.24)
	return Vector3(base.x + perp.x * spread, y, base.y + perp.y * spread)


static func token_world_position(seat: int, token_index: int, progress: int) -> Vector3:
	if progress == LudoRules.YARD:
		return yard_position(seat, token_index)
	if progress == LudoRules.HOME:
		return home_position(seat, token_index)
	if progress > LudoRules.MAIN_LAST:
		return home_column_position(seat, progress - LudoRules.MAIN_LAST - 1)
	var sq := LudoRules.board_square(seat, progress)
	return track_position(sq)
