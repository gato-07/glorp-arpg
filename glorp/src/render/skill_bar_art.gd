class_name SkillBarArt
extends RefCounted
## Bandeja de la barra extra: una repisa de hierro y latón atornillada a la crestería de la consola.

const SIZE := Vector2i(158, 30)
## Esquina de la primera casilla dentro de la bandeja, lado y separación.
const FIRST := Vector2(9.0, 4.0)
const SLOT: float = 22.0
const GAP: float = 2.0

static var _tray: Texture2D = null


static func slot_rect(i: int) -> Rect2:
	return Rect2(FIRST + Vector2(float(i) * (SLOT + GAP), 0.0), Vector2(SLOT, SLOT))


static func tray() -> Texture2D:
	if _tray != null:
		return _tray
	var im: Image = UiArt.blank(SIZE.x, SIZE.y)
	var w: int = SIZE.x
	var brass: Array[Color] = UiArt.BRASS
	var iron: Array[Color] = UiArt.IRON
	UiArt.rect(im, 4, 1, w - 8, 27, iron[0])
	for x: int in range(6, w - 6):
		for y: int in range(4, 26):
			if (x + y) % 6 == 0 or (x - y + 600) % 6 == 0:
				UiArt.px(im, x, y, iron[1])
	UiArt.rect(im, 4, 1, w - 8, 1, iron[3])
	UiArt.rect(im, 4, 2, w - 8, 1, brass[3])
	UiArt.rect(im, 4, 3, w - 8, 1, brass[1])
	UiArt.rect(im, 4, 26, w - 8, 1, brass[2])
	UiArt.rect(im, 4, 27, w - 8, 1, brass[1])
	# Montantes de latón a los lados, con su remache
	for x: int in [2, w - 7]:
		UiArt.rect(im, x, 0, 5, 30, brass[1])
		UiArt.rect(im, x, 0, 1, 30, brass[3])
		UiArt.rect(im, x + 1, 0, 1, 30, brass[2])
		UiArt.rect(im, x, 0, 5, 1, brass[4])
		UiArt.px(im, x + 2, 8, iron[0])
		UiArt.px(im, x + 2, 20, iron[0])
	UiArt.outline(im)
	_tray = ImageTexture.create_from_image(im)
	return _tray
