class_name FloatingText
extends Node2D

var _label: Label = null
var _elapsed: float = 0.0
var _duration: float = 0.75
var _velocity: Vector2 = Vector2(0.0, -30.0)
var _start_scale: float = 1.18
var _pending_text: String = ""
var _pending_color: Color = Color.WHITE
var _pending_is_crit: bool = false
var _configured: bool = false


func _ready() -> void:
	z_index = 40
	_ensure_label()
	if _configured:
		_apply_visuals()


func setup(text_value: String, color: Color, is_crit: bool = false) -> void:
	_pending_text = text_value
	_pending_color = color
	_pending_is_crit = is_crit
	_configured = true
	_elapsed = 0.0
	_duration = 0.85 if is_crit else 0.75
	var drift_x: float = randf_range(-12.0, 12.0)
	_velocity = Vector2(drift_x, -38.0 if is_crit else -28.0)
	_start_scale = 1.48 if is_crit else 1.18
	scale = Vector2(_start_scale, _start_scale)
	if is_node_ready():
		_ensure_label()
		_apply_visuals()


func _ensure_label() -> void:
	if _label != null:
		return
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_label)


func _apply_visuals() -> void:
	if _label == null:
		return
	_label.text = _pending_text
	_label.add_theme_font_size_override("font_size", 11 if _pending_is_crit else 8)
	_label.add_theme_color_override("font_color", _pending_color)
	_label.add_theme_color_override("font_outline_color", Color(0.04, 0.03, 0.08, 0.96))
	_label.add_theme_constant_override("outline_size", 2)
	_label.reset_size()
	var label_size: Vector2 = _label.get_minimum_size()
	_label.position = Vector2(-label_size.x * 0.5, -label_size.y * 0.5)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return

	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	position += _velocity * delta
	_velocity.y = lerpf(_velocity.y, -8.0, clampf(delta * 3.5, 0.0, 1.0))

	var pop_t: float = clampf(t / 0.18, 0.0, 1.0)
	var cur_scale: float = lerpf(_start_scale, 1.0, pop_t)
	scale = Vector2(cur_scale, cur_scale)

	var fade_start: float = 0.45
	if t > fade_start:
		var fade_t: float = (t - fade_start) / (1.0 - fade_start)
		modulate.a = clampf(1.0 - fade_t, 0.0, 1.0)
