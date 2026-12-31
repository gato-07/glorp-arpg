class_name PanelButtonFx
extends Control
## Respuesta de los botones de UiTheme: sonido y, solo en los importantes, destello y chispas al pulsar.
## En reposo no procesa ni dibuja nada. Es un hijo interno: no aparece en get_children().

const META: StringName = &"panel_fx"
const FLASH_TIME: float = 0.16
const SPARKS: int = 5

var level: int = UiTheme.ButtonLevel.QUIET
var _flash: float = 0.0
var _bits: Array[Dictionary] = []


static func attach(btn: Button, button_level: int) -> void:
	var fx: PanelButtonFx = of(btn)
	if fx == null:
		if button_level == UiTheme.ButtonLevel.QUIET:
			return
		fx = PanelButtonFx.new()
		btn.set_meta(META, fx)
		btn.add_child(fx, false, Node.INTERNAL_MODE_BACK)
		fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.mouse_entered.connect(fx._on_hover)
		btn.focus_entered.connect(fx._on_hover)
		btn.button_down.connect(fx._on_down)
		btn.pressed.connect(fx._on_pressed)
	fx.level = button_level


static func of(btn: Button) -> PanelButtonFx:
	return btn.get_meta(META) as PanelButtonFx if btn.has_meta(META) else null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	set_process(false)


func is_resting() -> bool:
	return not is_processing() and _bits.is_empty() and _flash <= 0.0


func _button() -> Button:
	return get_parent() as Button


func _on_hover() -> void:
	if level == UiTheme.ButtonLevel.IMPORTANT and not _button().disabled:
		TitleButton.tick()


func _on_down() -> void:
	if level != UiTheme.ButtonLevel.IMPORTANT:
		return
	_flash = 1.0
	_bits.clear()
	for i: int in range(SPARKS):
		_bits.append({
			"p": Vector2(randf_range(0.15, 0.85) * size.x, size.y - 2.0),
			"v": Vector2(randf_range(-34.0, 34.0), randf_range(-58.0, -20.0)),
			"life": randf_range(0.22, 0.38),
			"goo": i % 2 == 0,
		})
	set_process(true)
	queue_redraw()


func _on_pressed() -> void:
	if level != UiTheme.ButtonLevel.QUIET:
		UiTheme.click_if_silent.call_deferred(level)


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta / FLASH_TIME)
	for i: int in range(_bits.size() - 1, -1, -1):
		var b: Dictionary = _bits[i]
		b["life"] = float(b["life"]) - delta
		b["v"] = (b["v"] as Vector2) + Vector2(0.0, 260.0 * delta)
		b["p"] = (b["p"] as Vector2) + (b["v"] as Vector2) * delta
		if float(b["life"]) <= 0.0:
			_bits.remove_at(i)
	if _bits.is_empty() and _flash <= 0.0:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if _flash > 0.0:
		draw_rect(Rect2(3.0, 3.0, size.x - 6.0, size.y - 6.0), Color(0.55, 1.0, 0.80, 0.30 * _flash))
	for b: Dictionary in _bits:
		draw_rect(Rect2((b["p"] as Vector2).round(), Vector2(2.0, 2.0)), TitleButton.GOO[1] if bool(b["goo"]) else UiTheme.TESLA_CYAN)
