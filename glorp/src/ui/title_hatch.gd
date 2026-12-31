class_name TitleHatch
extends Control
## Compuerta que cuelga de cadenas y entrega los paneles de la portada: baja cerrada, se abre y al
## cerrar se los lleva arriba. El panel manda: esto solo se dibuja encima.

signal delivered()

const DROP_TIME: float = 0.18
const OPEN_TIME: float = 0.20
const LIFT_TIME: float = 0.22

static var _chain: Texture2D

var _rect: Rect2
var _panel: Control
var _shut: float = 0.0:
	set(v):
		_shut = v
		queue_redraw()
var _lift: float = 0.0:
	set(v):
		_lift = v
		queue_redraw()
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 12
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func is_playing() -> bool:
	return _tween != null and _tween.is_running()


func deliver(panel: Control, rect: Rect2) -> void:
	_drop_panel()
	_panel = panel
	_rect = rect
	panel.modulate.a = 0.0
	modulate.a = 1.0
	_shut = 1.0
	_tween = create_tween()
	if CameraDirector.is_enabled():
		_lift = 1.0
		_tween.tween_property(self, "_lift", 0.0, DROP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		_lift = 0.0
		modulate.a = 0.0
		_tween.tween_property(self, "modulate:a", 1.0, DROP_TIME * 0.6)
	_tween.tween_callback(_show_panel)
	_tween.tween_property(self, "_shut", 0.0, OPEN_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT).set_delay(0.03)


func take_away(rect: Rect2) -> void:
	_drop_panel()
	_rect = rect
	modulate.a = 1.0
	_shut = 1.0
	_lift = 0.0
	_tween = create_tween()
	if CameraDirector.is_enabled():
		_tween.tween_property(self, "_lift", 1.0, LIFT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.03)
	else:
		_tween.tween_property(self, "modulate:a", 0.0, LIFT_TIME)
	_tween.tween_property(self, "_shut", 0.0, 0.0)


func _show_panel() -> void:
	if is_instance_valid(_panel):
		_panel.modulate.a = 1.0
		delivered.emit()


func _drop_panel() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_show_panel()
	_panel = null


func _draw() -> void:
	if _shut <= 0.0:
		return
	var r: Rect2 = _rect
	r.position.y -= roundf(_lift * r.end.y)
	draw_chains(self, r)
	draw_rect(r.grow(2.0), Color(UiArt.INK, clampf(_shut * 4.0, 0.0, 1.0)), false, 2.0)
	TitleWipe.draw_leaves(self, r, _shut, _shut * 1.6)


static func draw_chains(on: CanvasItem, r: Rect2, from_y: float = 0.0) -> void:
	if _chain == null:
		var im: Image = UiArt.blank(8, 12)
		for y: int in range(12):
			var link: int = y % 12
			if link < 8:
				var hw: int = 3 if link in [0, 7] else 4
				UiArt.rect(im, 4 - hw, y, hw * 2, 1, UiArt.INK)
				if link in [1, 6]:
					UiArt.rect(im, 2, y, 4, 1, UiArt.BRASS[2])
				elif link not in [0, 7]:
					UiArt.rect(im, 1, y, 2, 1, UiArt.BRASS[3])
					UiArt.rect(im, 5, y, 2, 1, UiArt.BRASS[1])
			else:
				UiArt.rect(im, 2, y, 4, 1, UiArt.INK)
				UiArt.rect(im, 3, y, 2, 1, UiArt.IRON[4])
		_chain = ImageTexture.create_from_image(im)
	for x: float in [r.position.x + 26.0, r.end.x - 34.0]:
		var y: float = r.position.y - 12.0
		while y > from_y - 12.0:
			on.draw_texture(_chain, Vector2(x, y).round())
			y -= 12.0
