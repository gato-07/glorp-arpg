class_name PlaceNode
extends Area2D
## Base de lo que se usa en el mundo con E o con un clic y no es un WorldInteractable: sprite
## animado, halo, nombre al acercarse y aviso con el texto que toque en cada momento.

const PROMPT_DIST: float = 36.0
const CLICK_DIST: float = 56.0
const NAME_DIST: float = 100.0
const TEXT_EVERY: float = 0.15

## Player._try_interact y varias pruebas miran estos dos campos en todo el grupo "interactables".
var kind: int = -1
var opened: bool = false

var accent: Color = Color("#42F5E6")
var title: String = ""
var frames: Array[Texture2D] = []
var fps: float = 6.0
var halo: float = 15.0

var _sprite: Sprite2D = null
var _name_label: Label = null
var _panel: PanelContainer = null
var _label: Label = null
var _time: float = 0.0
var _text_left: float = 0.0
var _usable: bool = true


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	monitoring = false
	monitorable = false
	input_pickable = true
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 16.0
	col.shape = shape
	col.position = Vector2(0.0, -10.0)
	add_child(col)
	_name_label = _make_label(accent)
	_name_label.size = Vector2(180.0, 10.0)
	_name_label.modulate.a = 0.0
	_name_label.z_index = 25
	add_child(_name_label)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.z_index = 26
	_panel.visible = false
	add_child(_panel)
	_label = _make_label(Color("#EAFDFB"))
	_panel.add_child(_label)
	input_event.connect(_on_input_event)
	_time = randf_range(0.0, TAU)
	refresh_look()
	set_usable(_usable)


func is_npc() -> bool:
	return false


func _make_label(color: Color) -> Label:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 7)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
	l.add_theme_constant_override("outline_size", 3)
	return l


## Aplica frames, title y accent tras cambiarlos.
func refresh_look() -> void:
	if _sprite == null:
		return
	var h: float = 24.0
	if not frames.is_empty():
		_sprite.texture = frames[0]
		h = float(frames[0].get_height())
	_sprite.offset = Vector2(0.0, -h * 0.5 + 3.0)
	_name_label.text = title
	_name_label.add_theme_color_override("font_color", accent)
	_name_label.position = Vector2(-90.0, -h - 8.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.10, 0.90)
	style.border_color = accent
	style.set_border_width_all(1)
	style.set_corner_radius_all(2)
	style.content_margin_left = 4.0
	style.content_margin_right = 4.0
	style.content_margin_top = 1.0
	style.content_margin_bottom = 1.0
	_panel.add_theme_stylebox_override("panel", style)
	_text_left = 0.0
	queue_redraw()


## Fuera del grupo no roba la tecla E a lo que tenga al lado.
func set_usable(on: bool) -> void:
	_usable = on
	if on and not is_in_group("interactables"):
		add_to_group("interactables")
	elif not on and is_in_group("interactables"):
		remove_from_group("interactables")


## Texto del aviso para quien está delante; "" = sin aviso.
func prompt_text(_player: Node2D) -> String:
	return ""


func activate(_player: Node2D) -> void:
	pass


func shows_name() -> bool:
	return true


func _process(delta: float) -> void:
	_time += delta
	if frames.size() > 1:
		var tex: Texture2D = frames[int(_time * fps) % frames.size()]
		if _sprite.texture != tex:
			_sprite.texture = tex
	var player: Node2D = Targets.local(get_tree())
	var dist: float = global_position.distance_to(player.global_position) if player != null else INF
	if dist < 480.0:
		queue_redraw()
	_name_label.modulate.a = move_toward(_name_label.modulate.a, 1.0 if dist <= NAME_DIST and shows_name() else 0.0, delta * 5.0)
	_text_left -= delta
	if _text_left > 0.0:
		return
	_text_left = TEXT_EVERY
	var text: String = prompt_text(player) if dist <= PROMPT_DIST else ""
	_panel.visible = text != ""
	if text != "" and _label.text != text:
		_label.text = text
		_panel.reset_size()
		var sz: Vector2 = _panel.get_combined_minimum_size()
		_panel.position = Vector2(-roundf(sz.x * 0.5), _name_label.position.y - sz.y - 1.0)


func _draw() -> void:
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, halo * 0.9, Color(0.0, 0.0, 0.0, 0.30))
	if _usable:
		draw_circle(Vector2.ZERO, halo, Color(accent, 0.16 + 0.08 * sin(_time * 3.0)))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _on_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not _usable or mb == null or mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
		return
	var player: Node2D = Targets.local(get_tree())
	if player != null and global_position.distance_to(player.global_position) <= CLICK_DIST:
		activate(player)
		get_viewport().set_input_as_handled()
