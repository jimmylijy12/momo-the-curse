extends Node2D
const BOX_W   : float = 12.0
const BOX_H   : float = 12.0
const DOT_R   : float = 1.5
const BOX_COLOR       := Color(1.0, 1.0, 1.0, 0.75)
const THROW_BOX_COLOR := Color(1.0, 0.7, 0.2, 0.75)  # orange for throw indicator
const LINE_COLOR      := Color(1.0, 1.0, 1.0, 0.3)
enum Mode { HIDDEN, DROP_ONLY, DROP_AND_THROW }
var _mode         : Mode    = Mode.HIDDEN
var _drop_pos     : Vector2 = Vector2.ZERO
var _throw_pos    : Vector2 = Vector2.ZERO
func show_drop(drop_local: Vector2) -> void:
	_mode      = Mode.DROP_ONLY
	_drop_pos  = drop_local
	queue_redraw()
func show_drop_and_throw(drop_local: Vector2, throw_local: Vector2) -> void:
	_mode       = Mode.DROP_AND_THROW
	_drop_pos   = drop_local
	_throw_pos  = throw_local
	queue_redraw()
func hide_indicator() -> void:
	_mode = Mode.HIDDEN
	queue_redraw()
func _draw() -> void:
	if _mode == Mode.HIDDEN: return
	_draw_indicator(_drop_pos, BOX_COLOR)
	if _mode == Mode.DROP_AND_THROW:
		var steps := 6
		for i in range(steps):
			if i % 2 == 0:
				var a := _drop_pos.lerp(_throw_pos, float(i)   / steps)
				var b := _drop_pos.lerp(_throw_pos, float(i+1) / steps)
				draw_line(a, b, LINE_COLOR, 1.0)
		_draw_indicator(_throw_pos, THROW_BOX_COLOR)
func _draw_indicator(center: Vector2, color: Color) -> void:
	var rect := Rect2(center - Vector2(BOX_W, BOX_H) * 0.5, Vector2(BOX_W, BOX_H))
	draw_rect(rect, color, false, 1.5)   # outline only
	draw_circle(center, DOT_R, color)    # centre dot
