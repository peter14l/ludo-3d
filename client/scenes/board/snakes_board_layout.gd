class_name SnakesBoardLayout
extends RefCounted
## Pure 10x10 zig-zag (boustrophedon) Snake & Ladder board coordinate layout.
## Matches the footprint of the classic Ludo board (~10.8 world units) so the
## existing table, frame, lighting, and camera fit seamlessly.

const GRID_SIZE := 10
const CELL := 1.04
const BOARD_TOP_Y := 0.18
const TILE_HEIGHT := 0.035

# Up to 6 seats sharing a single square are arranged in a neat 3x2 ring.
const SHARE_OFFSETS: Array[Vector2] = [
	Vector2(-0.24, -0.18),
	Vector2(0.0, -0.18),
	Vector2(0.24, -0.18),
	Vector2(-0.24, 0.18),
	Vector2(0.0, 0.18),
	Vector2(0.24, 0.18),
]


static func board_span() -> float:
	return float(GRID_SIZE) * CELL


static func square_to_grid(square: int) -> Vector2i:
	var clamped := clampi(square, 1, 100)
	var zero := clamped - 1
	var row_from_bottom := zero / GRID_SIZE
	var col_in_row := zero % GRID_SIZE
	var col := col_in_row if (row_from_bottom % 2 == 0) else (GRID_SIZE - 1 - col_in_row)
	var row := (GRID_SIZE - 1) - row_from_bottom
	return Vector2i(col, row)


static func grid_to_world(grid_pos: Vector2, y: float = BOARD_TOP_Y) -> Vector3:
	var half := float(GRID_SIZE - 1) * 0.5
	return Vector3((grid_pos.x - half) * CELL, y, (grid_pos.y - half) * CELL)


static func square_world_position(square: int, y: float = BOARD_TOP_Y) -> Vector3:
	var g := square_to_grid(square)
	return grid_to_world(Vector2(float(g.x), float(g.y)), y)


static func off_board_position(seat: int, y: float = BOARD_TOP_Y) -> Vector3:
	var half_span := board_span() * 0.5
	var clamped := clampi(seat, 0, 5)
	var x := -3.75 + float(clamped) * 1.5
	var z := half_span + 0.85
	return Vector3(x, y, z)


static func token_world_position(seat: int, square: int, y: float = BOARD_TOP_Y) -> Vector3:
	if square <= 0:
		return off_board_position(seat, y)
	var base := square_world_position(square, y)
	var off := SHARE_OFFSETS[clampi(seat, 0, 5)]
	return base + Vector3(off.x, 0.0, off.y)
