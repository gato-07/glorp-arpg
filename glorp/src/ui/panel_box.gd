class_name PanelBox
extends StyleBox
## Caja de PanelFrameArt con lo que el arte no lleva: un velo de color de estado y un filete de acento.
## Los márgenes interiores son los de aquí, no los del arte.

const REACH: float = 8.0 # lo más que sobresale el arte

var base: StyleBox
var tint: Color = Color.TRANSPARENT
var mark: Color = Color.TRANSPARENT
var inset: float = 2.0


static func wrap(art: StyleBox, pad_l: float, pad_t: float, pad_r: float, pad_b: float) -> PanelBox:
	var box := PanelBox.new()
	box.base = art
	box.set_pads(pad_l, pad_t, pad_r, pad_b)
	return box


func set_pads(pad_l: float, pad_t: float, pad_r: float, pad_b: float) -> void:
	content_margin_left = pad_l
	content_margin_top = pad_t
	content_margin_right = pad_r
	content_margin_bottom = pad_b


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	if base != null:
		base.draw(to_canvas_item, rect)
	if tint.a > 0.0:
		RenderingServer.canvas_item_add_rect(to_canvas_item, rect.grow(-inset), tint)
	if mark.a > 0.0:
		RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(rect.position.x + 5.0, rect.end.y - 3.0, rect.size.x - 10.0, 1.0), mark)


func _get_draw_rect(rect: Rect2) -> Rect2:
	return rect.grow(REACH)
