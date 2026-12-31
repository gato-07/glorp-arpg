class_name TitleRail
extends Control
## Tubería de la que salen los botones del menú: hierro, collarines de latón y un visor con glorp.

const W: int = 44
const PIPE_X: int = 26

## Centros (y) de los botones que se enganchan
var joints: PackedInt32Array = PackedInt32Array()
var tail: int = 327

var _tex: Texture2D
var _t: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	size = Vector2(float(W), float(tail))
	_tex = ImageTexture.create_from_image(_build())


func _process(delta: float) -> void:
	_t += delta
	if is_visible_in_tree():
		queue_redraw()


func _draw() -> void:
	draw_texture(_tex, Vector2.ZERO)
	# Burbujas que suben por el visor
	for i: int in range(7):
		var y: float = fposmod(float(i) * 47.0 - _t * (16.0 + float(i % 3) * 7.0), float(tail) - 26.0) + 4.0
		if _on_collar(int(y)):
			continue
		var x: float = float(PIPE_X) + 4.0 + float((i * 5) % 4)
		draw_rect(Rect2(x, roundf(y), 2.0, 2.0), Color("#a6ffd0"))


func _on_collar(y: int) -> bool:
	for j: int in joints:
		if absi(y - j) < 11:
			return true
	return false


func _build() -> Image:
	var im: Image = UiArt.blank(W, tail)
	var x0: int = PIPE_X
	UiArt.rect(im, x0 - 1, 0, 14, tail - 12, UiArt.INK)
	for i: int in range(12):
		var col: Color = UiArt.IRON[[1, 2, 4, 3, 0, 0, 0, 0, 2, 2, 1, 0][i]]
		UiArt.rect(im, x0 + i, 0, 1, tail - 13, col)
	UiArt.rect(im, x0 + 4, 0, 4, tail - 16, Color("#1b8f6b"))
	UiArt.rect(im, x0 + 4, 0, 1, tail - 16, Color("#3fd68a"))
	for y: int in range(9, tail - 16, 37):
		UiArt.rect(im, x0 - 2, y, 16, 4, UiArt.INK)
		UiArt.rect(im, x0 - 1, y + 1, 14, 2, UiArt.IRON[3])
	for j: int in joints:
		# Collarín y brazo hacia el botón
		UiArt.rect(im, 0, j - 4, x0, 8, UiArt.INK)
		UiArt.rect(im, 0, j - 3, x0, 6, UiArt.BRASS[1])
		UiArt.rect(im, 0, j - 2, x0, 1, UiArt.BRASS[3])
		UiArt.rect(im, x0 - 3, j - 9, 18, 18, UiArt.INK)
		UiArt.rect(im, x0 - 2, j - 8, 16, 16, UiArt.BRASS[2])
		UiArt.rect(im, x0 - 2, j - 8, 16, 1, UiArt.BRASS[4])
		UiArt.rect(im, x0 - 2, j + 6, 16, 2, UiArt.BRASS[0])
		UiArt.ring(im, Vector2(float(x0) + 6.0, float(j)), 2.0, 5.0, UiArt.BRASS)
		UiArt.disc(im, Vector2(float(x0) + 6.0, float(j)), 2.2, UiArt.TESLA[3])
		for c: Vector2i in [Vector2i(-1, -7), Vector2i(11, -7), Vector2i(-1, 5), Vector2i(11, 5)]:
			UiArt.rivet(im, x0 + c.x, j + c.y)
		# Glorp que se escapa por la junta
		var n: int = 5 + (j * 7) % 9
		UiArt.rect(im, x0 + 9, j + 8, 4, n, UiArt.INK)
		UiArt.rect(im, x0 + 9, j + 6, 3, n + 1, Color("#3fd68a"))
		UiArt.rect(im, x0 + 9, j + 6, 1, n, Color("#c4ffd9"))
	# Tapón del extremo
	UiArt.rect(im, x0 - 4, tail - 18, 20, 9, UiArt.INK)
	UiArt.rect(im, x0 - 3, tail - 17, 18, 7, UiArt.BRASS[2])
	UiArt.rect(im, x0 - 3, tail - 17, 18, 1, UiArt.BRASS[4])
	UiArt.rect(im, x0 - 3, tail - 12, 18, 2, UiArt.BRASS[0])
	UiArt.rect(im, x0 + 4, tail - 9, 4, 6, Color("#3fd68a"))
	UiArt.rect(im, x0 + 5, tail - 3, 2, 2, Color("#1b8f6b"))
	return im
