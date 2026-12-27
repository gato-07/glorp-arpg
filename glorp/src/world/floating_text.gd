class_name FloatingText
extends Node2D
## Números de daño y avisos flotantes en pixel art.
## Los grandes y críticos rebotan con más cuerpo; los pequeños salen discretos y con tope.

const GROUP: String = "floating_text"
const MAX_ACTIVE: int = 36

enum Tier { SMALL, NORMAL, BIG, CRIT }

var _label: Label = null
var _elapsed: float = 0.0
var _duration: float = 0.72
var _velocity: Vector2 = Vector2(0.0, -30.0)
var _gravity: float = 0.0
var _exact_pos: Vector2 = Vector2.ZERO
var _tier: int = Tier.NORMAL
var _base_scale: float = 1.0
var _peak_scale: float = 1.2
var _base_alpha: float = 1.0
var _pending_text: String = ""
var _pending_color: Color = Color.WHITE
var _pending_is_crit: bool = false
var _configured: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	EventBus.zone_changed.connect(_on_zone_changed)
	_exact_pos = position
	z_index = 42 if _pending_is_crit else 40
	_ensure_label()
	if _configured:
		_apply_visuals()


func _on_zone_changed(_id: String, _name: String) -> void:
	queue_free()


func _enforce_cap(is_important: bool) -> bool:
	if not is_inside_tree():
		return true
	var nodes: Array[Node] = get_tree().get_nodes_in_group(GROUP)
	var live: int = 0
	var oldest_minor: FloatingText = null
	for n: Node in nodes:
		if n == self or n.is_queued_for_deletion():
			continue
		live += 1
		var ft: FloatingText = n as FloatingText
		if ft != null and ft._tier <= Tier.NORMAL and oldest_minor == null:
			oldest_minor = ft
	if live >= MAX_ACTIVE:
		if is_important and oldest_minor != null:
			oldest_minor.queue_free()
			return true
		if not is_important:
			queue_free()
			return false
	return true


static func _classify_tier(text_value: String, is_crit: bool) -> int:
	if is_crit:
		return Tier.CRIT
	if text_value.begins_with("¡"):
		return Tier.BIG
	var digits: String = ""
	for i: int in range(text_value.length()):
		var ch: String = text_value.substr(i, 1)
		if ch >= "0" and ch <= "9":
			digits += ch
	if digits == "":
		return Tier.NORMAL
	var val: int = int(digits)
	if val >= 55:
		return Tier.BIG
	if val < 15:
		return Tier.SMALL
	return Tier.NORMAL


func setup(text_value: String, color: Color, is_crit: bool = false) -> void:
	_pending_text = text_value
	_pending_color = color
	_pending_is_crit = is_crit
	_tier = _classify_tier(text_value, is_crit)
	_configured = true
	_elapsed = 0.0
	_exact_pos = position

	if not _enforce_cap(_tier >= Tier.BIG):
		return

	match _tier:
		Tier.CRIT:
			_duration = 0.92
			_velocity = Vector2(randf_range(-18.0, 18.0), -76.0)
			_gravity = 150.0
			_base_scale = 1.05
			_peak_scale = 1.85
			_base_alpha = 1.0
			z_index = 44
		Tier.BIG:
			_duration = 0.80
			_velocity = Vector2(randf_range(-15.0, 15.0), -56.0)
			_gravity = 115.0
			_base_scale = 1.0
			_peak_scale = 1.48
			_base_alpha = 1.0
			z_index = 42
		Tier.SMALL:
			_duration = 0.50
			_velocity = Vector2(randf_range(-20.0, 20.0), -22.0)
			_gravity = 18.0
			_base_scale = 0.86
			_peak_scale = 0.96
			_base_alpha = 0.82
			z_index = 39
		_:
			_duration = 0.66
			_velocity = Vector2(randf_range(-12.0, 12.0), -30.0)
			_gravity = 24.0
			_base_scale = 0.96
			_peak_scale = 1.18
			_base_alpha = 0.95
			z_index = 40

	scale = Vector2(_peak_scale, _peak_scale)
	modulate.a = _base_alpha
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
	var fsize: int = 8
	var outline: int = 2
	match _tier:
		Tier.CRIT:
			fsize = 13
			outline = 3
		Tier.BIG:
			fsize = 10
			outline = 2
		Tier.SMALL:
			fsize = 7
			outline = 1
	_label.add_theme_font_size_override("font_size", fsize)
	_label.add_theme_color_override("font_color", _pending_color)
	_label.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.09, 0.96))
	_label.add_theme_constant_override("outline_size", outline)
	_label.reset_size()
	var label_size: Vector2 = _label.get_minimum_size()
	_label.position = Vector2(-roundf(label_size.x * 0.5), -roundf(label_size.y * 0.5))


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _duration:
		queue_free()
		return

	var t: float = clampf(_elapsed / _duration, 0.0, 1.0)
	_velocity.y += _gravity * delta
	if _gravity <= 30.0:
		_velocity.y = lerpf(_velocity.y, -8.0, clampf(delta * 3.5, 0.0, 1.0))
	_velocity.x *= maxf(0.0, 1.0 - 2.6 * delta)
	_exact_pos += _velocity * delta
	position = _exact_pos.round()

	# Rebote elástico en críticos y números grandes
	var cur_scale: float = _base_scale
	if _tier >= Tier.BIG:
		if t < 0.14:
			cur_scale = lerpf(_peak_scale, _base_scale * 0.90, t / 0.14)
		elif t < 0.28:
			cur_scale = lerpf(_base_scale * 0.90, _base_scale * 1.12, (t - 0.14) / 0.14)
		elif t < 0.42:
			cur_scale = lerpf(_base_scale * 1.12, _base_scale, (t - 0.28) / 0.14)
	else:
		cur_scale = lerpf(_peak_scale, _base_scale, clampf(t / 0.18, 0.0, 1.0))
	scale = Vector2(cur_scale, cur_scale)

	var fade_start: float = 0.52 if _tier >= Tier.BIG else 0.40
	if t > fade_start:
		var fade_t: float = (t - fade_start) / (1.0 - fade_start)
		modulate.a = clampf(_base_alpha * (1.0 - fade_t), 0.0, 1.0)
