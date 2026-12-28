class_name ConfettiOverlay
extends CanvasLayer
## Dual-side celebratory confetti cannons using CPUParticles2D (smooth on desktop, mobile & Web).

var _left: CPUParticles2D
var _right: CPUParticles2D


func _ready() -> void:
	layer = 10
	_left = _make_cannon(Vector2(0.0, 0.0), Vector2(0.62, -0.82))
	_right = _make_cannon(Vector2(0.0, 0.0), Vector2(-0.62, -0.82))
	add_child(_left)
	add_child(_right)
	_reposition()
	get_viewport().size_changed.connect(_reposition)


func _reposition() -> void:
	var vp := get_viewport().get_visible_rect().size
	if _left != null:
		_left.position = Vector2(vp.x * 0.08, vp.y * 0.78)
	if _right != null:
		_right.position = Vector2(vp.x * 0.92, vp.y * 0.78)


func _make_cannon(pos: Vector2, dir: Vector2) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = false
	p.one_shot = true
	p.amount = 52
	p.lifetime = 2.6
	p.explosiveness = 0.92
	p.direction = dir.normalized()
	p.spread = 36.0
	p.gravity = Vector2(0.0, 420.0)
	p.initial_velocity_min = 380.0
	p.initial_velocity_max = 680.0
	p.angular_velocity_min = -280.0
	p.angular_velocity_max = 280.0
	p.scale_amount_min = 6.0
	p.scale_amount_max = 11.0
	p.damping_min = 12.0
	p.damping_max = 28.0

	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	grad.colors = PackedColorArray([
		Tokens.GOLD,
		Tokens.SEAT_COLORS[0],
		Tokens.SEAT_COLORS[1],
		Tokens.SEAT_COLORS[3],
		Tokens.SEAT_COLORS[4],
		Tokens.CREAM,
	])
	p.color_initial_ramp = grad
	return p


func burst(reduce_motion: bool = false) -> void:
	if reduce_motion:
		return
	_reposition()
	_left.restart()
	_right.restart()
