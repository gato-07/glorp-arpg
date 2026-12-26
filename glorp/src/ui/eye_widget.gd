class_name EyeWidget
extends Control

# Ojo pixelado que sigue el cursor y parpadea de vez en cuando.
var radius: float = 5.0
var iris: Color = Color("#42f5e6")
var openness: float = 0.62
var _t: float = 0.0
var _blink: float = 0.0
var _next: float = 2.5
var _look: Vector2 = Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(2.2, 6.0)
		_blink = 0.18
	_blink = maxf(0.0, _blink - delta)
	var to: Vector2 = get_global_mouse_position() - (global_position + size * 0.5)
	_look = _look.lerp((to / 90.0).limit_length(1.0), clampf(delta * 8.0, 0.0, 1.0))
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = (size * 0.5).round()
	var r: int = int(radius)
	var open: float = openness if _blink <= 0.0 else openness * absf(_blink - 0.09) / 0.09
	for x: int in range(-r, r):
		var fx: float = (float(x) + 0.5) / radius
		var hh: float = roundf(radius * open * sqrt(maxf(0.0, 1.0 - fx * fx)))
		if hh <= 0.0:
			draw_rect(Rect2(c.x + float(x), c.y, 1.0, 1.0), Color("#6b3a88"))
			continue
		draw_rect(Rect2(c.x + float(x), c.y - hh - 1.0, 1.0, 1.0), Color("#6b3a88"))
		draw_rect(Rect2(c.x + float(x), c.y - hh, 1.0, hh * 2.0), Color("#e4d8b8") if absf(fx) < 0.75 else Color("#b98f84"))
	if open < 0.3:
		return
	var ir: float = maxf(1.0, roundf(radius * 0.4))
	var p: Vector2 = (c + Vector2(_look.x * (radius - ir - 1.0), _look.y * radius * 0.2)).round()
	draw_rect(Rect2(p - Vector2(ir, ir), Vector2(ir, ir) * 2.0), iris)
	var pr: float = maxf(0.5, roundf(ir * 0.5))
	draw_rect(Rect2(p.x - pr, p.y - ir, pr * 2.0, ir * 2.0), Color("#0c0a12"))
	draw_rect(Rect2(p.x - ir, p.y - ir, 1.0, 1.0), Color.WHITE)
