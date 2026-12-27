class_name HeroPainter
extends RefCounted
## Dibuja un HeroLook en una HeroPose. Orden de capas: espalda, brazo trasero, piernas, torso,
## cabeza, brazo delantero, contorno y, por último, los brillos (sin contorno).

const W: int = HeroArt.W
const H: int = HeroArt.H
const CX: int = HeroArt.CX
const GROUND: int = HeroArt.GROUND
const HEAD_Y: int = 9
const CHEST_Y: int = 16
const HIP_Y: int = 23

enum Outfit { PLATE, ROBE, LEATHER, COAT, SHADOW, FURS, WORK, GALA }
enum Gear { HELM, NONE, HOOD, WITCH, TOPHAT, GOGGLES, HORNS, PLAGUE, CROWN, DIVER }
enum Cape { LONG, NONE, HALF, TORN, SCARF, PACK, WINGS }


static func shoulder(p: HeroPose, front: bool) -> Vector2i:
	return Vector2i((20 if front else 11) + p.lean, CHEST_Y + 1 + p.body)


static func paint(k: HeroLook, p: HeroPose) -> Image:
	var img: Image = PixelBrush.canvas(W, H)
	_back_item(img, k, p)
	_arm(img, k, p, false)
	_legs(img, k, p)
	_torso(img, k, p)
	if k.cape == Cape.HALF:
		_pelisse(img, k, p)
	_head(img, k, p)
	_arm(img, k, p, true)
	img.fill_rect(Rect2i(0, GROUND, W, H - GROUND), Color.TRANSPARENT)
	if p.turn != 0:
		img = _lay_down(img, p.drop)
	PixelBrush.outline(img)
	if p.turn == 0:
		_glow(img, k, p)
	return img


# --- Espalda ------------------------------------------------------------------

static func _back_item(img: Image, k: HeroLook, p: HeroPose) -> void:
	var top: int = CHEST_Y + p.body
	var x: int = CX + p.lean
	match k.cape:
		Cape.LONG, Cape.TORN:
			_cloak(img, k, p)
		Cape.SCARF:
			# Dos colas que ondean desfasadas
			for tail: int in range(2):
				var prev := Vector2(x - 3, top + tail)
				for i: int in range(1, 7 - tail):
					var t: float = float(i)
					var q := Vector2(float(x) - 3.0 - t * 1.2 + p.sway * t * 0.16, float(top + tail) + t * (1.25 - 0.12 * p.lift) - absf(p.sway) * t * 0.10 + sin(t * 1.4 + p.sway) * 0.7)
					PixelBrush.line(img, prev, q, k.cloth[1 + (i + tail) % 2], 2)
					prev = q
		Cape.PACK:
			PixelBrush.rect(img, x - 9, top + 1, 5, 7, k.trim[0])
			PixelBrush.rect(img, x - 8, top + 1, 3, 6, HeroArt.STEEL[1])
			PixelBrush.rect(img, x - 8, top + 1, 1, 6, HeroArt.STEEL[2])
			PixelBrush.rect(img, x - 9, top + 4, 5, 1, k.trim[2])
			PixelBrush.line(img, Vector2(x - 7, top), Vector2(x - 7, top - 4), k.trim[1])
			PixelBrush.rect(img, x - 8, top - 5, 3, 2, k.eye)
			PixelBrush.px(img, x - 7, top - 5, Color.WHITE)
		Cape.WINGS:
			for side: int in [-1, 1]:
				var root := Vector2(x + side * 3, top + 2)
				for i: int in range(3):
					var tip: Vector2 = root + Vector2(float(side) * (8.0 - float(i) * 1.6), -5.0 + float(i) * 3.6 - p.lift * 0.5 + absf(p.sway) * 0.5)
					tip.x += p.sway * 0.35
					PixelBrush.line(img, root, tip, k.trim[1 if i % 2 == 0 else 2], 2 if i < 2 else 1)
					PixelBrush.px(img, roundi(tip.x), roundi(tip.y), k.trim[3])


static func _cloak(img: Image, k: HeroLook, p: HeroPose) -> void:
	var top: int = CHEST_Y + p.body
	var length: int = mini(11 - roundi(p.lift * 0.6), GROUND - 1 - top)
	for i: int in range(length + 1):
		var t: float = float(i) / float(maxi(1, length))
		var mid: float = float(CX + p.lean) + p.sway * pow(t, 1.4)
		var half: float = 6.0 + 3.0 * t + p.lift * 0.22 * t
		var y: int = top + i
		var x0: int = roundi(mid - half)
		var x1: int = roundi(mid + half) - 1
		for x: int in range(x0, x1 + 1):
			if k.cape == Cape.TORN and i > length - 4 and posmod(x * 7 + 3, 5) < i - length + 3:
				continue
			var fold: int = posmod(x - roundi(mid), 5)
			var c: Color = k.cloth[1]
			if x == x0 or i == length or fold == 0:
				c = k.cloth[0]
			elif x == x0 + 1 or (fold == 2 and t < 0.75):
				c = k.cloth[2]
			PixelBrush.px(img, x, y, c)
	if k.cape == Cape.LONG:
		var hem: int = top + length - 1
		for side: int in [-1, 1]:
			PixelBrush.px(img, roundi(float(CX + p.lean) + p.sway + float(side) * (7.0 if side > 0 else 7.6)), hem, k.trim[1])


# Media capa: cae por delante del hombro trasero y tapa ese brazo.
static func _pelisse(img: Image, k: HeroLook, p: HeroPose) -> void:
	var top: int = CHEST_Y + p.body
	for i: int in range(10):
		var t: float = float(i) / 9.0
		var x0: int = roundi(float(9 + p.lean) - t * 1.5 + p.sway * t * 0.7)
		var w: int = 6 - (1 if i > 6 else 0)
		PixelBrush.rect(img, x0, top + i, w, 1, k.cloth[1] if i < 9 else k.trim[1])
		PixelBrush.px(img, x0 + 1, top + i, k.cloth[2] if i < 9 else k.trim[3])
		PixelBrush.px(img, x0 + w - 1, top + i, k.cloth[0] if i < 9 else k.trim[0])
	PixelBrush.line(img, Vector2(9 + p.lean, top), Vector2(18 + p.lean, top), k.trim[1])


# --- Piernas ------------------------------------------------------------------

static func _legs(img: Image, k: HeroLook, p: HeroPose) -> void:
	var cover: Array[Color] = HeroArt.DARK
	var boot: Array[Color] = HeroArt.LEATHER
	match k.outfit:
		Outfit.PLATE:
			cover = HeroArt.STEEL
		Outfit.FURS:
			cover = k.skin
		Outfit.WORK:
			cover = k.cloth
		Outfit.SHADOW:
			cover = [k.cloth[0].darkened(0.25), k.cloth[0], k.cloth[1], k.cloth[2]]
			boot = HeroArt.DARK
		Outfit.GALA:
			boot = HeroArt.DARK
	var hip: int = HIP_Y + p.body - 1
	if p.kneel:
		# De rodillas: muslo corto y pantorrilla recogida hacia atrás
		for side: int in [0, 1]:
			var kx: int = 13 + side * 5 + p.lean
			PixelBrush.rect(img, kx - 4, GROUND - 2, 5, 2, boot[0])
			PixelBrush.rect(img, kx - 1, GROUND - 3, 4, 3, cover[1])
			PixelBrush.rect(img, kx, GROUND - 3, 2, 1, cover[2])
		return
	if p.sit:
		# Sentado en taburete bajo: muslos adelantados y espinillas cayendo hasta las botas
		for front: bool in [false, true]:
			var f: Vector2i = p.foot_front if front else p.foot_back
			var shade: int = 1 if front else 0
			var hx: int = (16 if front else 14) + p.lean
			var kx: int = (21 if front else 18) + p.lean
			var ky: int = hip + 1
			var fx: int = kx + (1 if front else 0) + f.x
			var fy: int = GROUND - 2 - f.y
			PixelBrush.rect(img, hx - 1, hip, kx - hx + 2, 3, cover[shade])
			PixelBrush.rect(img, hx, hip, kx - hx + 1, 1, cover[mini(3, shade + 1)])
			for y: int in range(ky, fy):
				var t: float = float(y - ky) / float(maxi(1, fy - ky))
				var x: int = roundi(lerpf(float(kx), float(fx), t))
				PixelBrush.rect(img, x - 1, y, 3, 1, cover[shade])
				PixelBrush.px(img, x if front else x - 1, y, cover[mini(3, shade + (1 if t < 0.45 else 0))])
				if k.outfit == Outfit.SHADOW and (y & 1) == 0:
					PixelBrush.rect(img, x - 1, y, 3, 1, HeroArt.LINEN[shade])
				if (k.outfit == Outfit.WORK or k.outfit == Outfit.PLATE) and y == ky + 1:
					PixelBrush.rect(img, x - 1, y, 3, 1, k.trim[1] if k.outfit == Outfit.WORK else cover[2])
			var cuff: Color = k.trim[1]
			if k.outfit == Outfit.FURS:
				cuff = HeroArt.LINEN[1]
			elif k.outfit == Outfit.SHADOW:
				cuff = HeroArt.LINEN[0]
			PixelBrush.rect(img, fx - 1, fy - 1, 3, 1, cuff if front else cuff.darkened(0.25))
			PixelBrush.rect(img, fx - 1, fy, 4, 2, boot[0])
			PixelBrush.rect(img, fx - 1, fy, 3, 1, boot[1 + shade - (0 if front else 1)] if front else boot[0].lightened(0.08))
			if front:
				PixelBrush.px(img, fx, fy, boot[2])
		return
	for front: bool in [false, true]:
		var f: Vector2i = p.foot_front if front else p.foot_back
		var hx: float = (18.0 if front else 13.0) + float(p.lean) * 0.6
		var fx: float = (18.0 if front else 13.0) + float(f.x)
		var fy: int = GROUND - 2 - f.y
		var shade: int = 1 if front else 0
		for y: int in range(hip, fy):
			var t: float = float(y - hip) / float(maxi(1, fy - hip))
			var knee: float = sin(t * PI) * (1.2 if f.y > 0 else 0.4)
			var x: int = roundi(lerpf(hx, fx, t) + knee)
			PixelBrush.rect(img, x - 1, y, 3, 1, cover[shade])
			PixelBrush.px(img, x if front else x - 1, y, cover[mini(3, shade + (1 if t < 0.55 else 0))])
			if k.outfit == Outfit.SHADOW and t > 0.55 and (y & 1) == 0:
				PixelBrush.rect(img, x - 1, y, 3, 1, HeroArt.LINEN[shade])
			if (k.outfit == Outfit.WORK or k.outfit == Outfit.PLATE) and y == hip + int((fy - hip) * 0.5) + 1:
				PixelBrush.rect(img, x - 1, y, 3, 1, k.trim[1] if k.outfit == Outfit.WORK else cover[2])
		var bx: int = roundi(fx)
		var cuff: Color = k.trim[1]
		if k.outfit == Outfit.FURS:
			cuff = HeroArt.LINEN[1]
		elif k.outfit == Outfit.SHADOW:
			cuff = HeroArt.LINEN[0]
		PixelBrush.rect(img, bx - 1, fy - 1, 3, 1, cuff if front else cuff.darkened(0.25))
		PixelBrush.rect(img, bx - 1, fy, 4, 2, boot[0])
		PixelBrush.rect(img, bx - 1, fy, 3, 1, boot[1 + shade - (0 if front else 1)] if front else boot[0].lightened(0.08))
		if front:
			PixelBrush.px(img, bx, fy, boot[2])


# --- Torso --------------------------------------------------------------------

static func _torso(img: Image, k: HeroLook, p: HeroPose) -> void:
	var x: int = 12 + p.lean
	var y: int = CHEST_Y + p.body
	match k.outfit:
		Outfit.PLATE:
			_box(img, x, y, 8, 8, HeroArt.STEEL)
			PixelBrush.rect(img, x + 1, y + 1, 3, 1, HeroArt.STEEL[3])
			var short_tabard: bool = p.kneel or p.sit
			PixelBrush.rect(img, x + 3, y + 1, 2, 7 if short_tabard else 9, k.cloth[1])
			PixelBrush.rect(img, x + 3, y + 1, 1, 6, k.cloth[2])
			PixelBrush.rect(img, x + 3, y + (6 if short_tabard else 9), 2, 1, k.trim[1])
			_belt(img, x, y + 5, 8, HeroArt.LEATHER, k.trim, k.eye)
			PixelBrush.rect(img, x + 2, y, 4, 1, k.trim[2])
		Outfit.ROBE:
			_box(img, x, y, 8, 8, k.cloth)
			_skirt(img, p, y + 6, GROUND - 1, 4.0, 6.4, k.cloth, k.trim[1])
			PixelBrush.rect(img, x + 3, y, 2, 6, k.trim[1])
			PixelBrush.rect(img, x + 3, y, 1, 6, k.trim[2])
			PixelBrush.rect(img, x, y + 6, 8, 1, k.trim[0])
			PixelBrush.rect(img, x + 5, y + 6, 1, 4, k.trim[1])
		Outfit.LEATHER:
			_box(img, x, y, 8, 7, HeroArt.LEATHER)
			PixelBrush.rect(img, x, y, 2, 2, k.cloth[1])
			PixelBrush.rect(img, x + 6, y, 2, 2, k.cloth[1])
			PixelBrush.line(img, Vector2(x + 1, y + 1), Vector2(x + 6, y + 5), k.trim[1])
			PixelBrush.px(img, x + 3, y + 3, k.trim[3])
			PixelBrush.rect(img, x, y + 5, 8, 1, HeroArt.DARK[0])
			PixelBrush.rect(img, x + 4, y + 5, 2, 1, k.trim[2])
			_skirt(img, p, y + 6, y + 9, 4.0, 4.6, HeroArt.LEATHER, HeroArt.LEATHER[0])
		Outfit.COAT:
			_skirt(img, p, y + 5, GROUND - 3, 4.2, 6.0, k.cloth, k.cloth[0])
			_box(img, x, y, 8, 7, k.cloth)
			PixelBrush.rect(img, x + 3, y, 3, 6, HeroArt.LINEN[1])
			PixelBrush.rect(img, x + 4, y, 1, 4, k.trim[0])
			PixelBrush.line(img, Vector2(x + 2, y), Vector2(x + 3, y + 5), k.cloth[2])
			PixelBrush.line(img, Vector2(x + 6, y), Vector2(x + 6, y + 5), k.cloth[0])
			PixelBrush.rect(img, x, y + 5, 8, 1, HeroArt.LEATHER[0])
			PixelBrush.rect(img, x + 4, y + 5, 2, 1, k.trim[2])
			# Abertura del abrigo: deja ver las piernas
			if not p.kneel and not p.sit:
				for yy: int in range(y + 7, GROUND - 3):
					PixelBrush.rect(img, x + 4 + p.lean / 2, yy, 2, 1, HeroArt.DARK[0])
		Outfit.SHADOW:
			_box(img, x, y, 8, 8, k.cloth)
			PixelBrush.line(img, Vector2(x + 1, y), Vector2(x + 5, y + 4), k.cloth[0], 2)
			PixelBrush.line(img, Vector2(x + 6, y), Vector2(x + 3, y + 3), k.cloth[3])
			PixelBrush.rect(img, x, y + 5, 8, 2, k.trim[1])
			PixelBrush.rect(img, x, y + 6, 8, 1, k.trim[0])
			var knot := Vector2(x + 1, y + 6)
			PixelBrush.line(img, knot, knot + Vector2(-3.0 + p.sway * 0.7, 4.0 - absf(p.sway) * 0.3), k.trim[2])
		Outfit.FURS:
			_box(img, x, y, 8, 7, k.skin)
			PixelBrush.rect(img, x + 2, y + 3, 4, 1, k.skin[0])
			PixelBrush.rect(img, x + 3, y + 5, 2, 1, k.skin[0])
			PixelBrush.line(img, Vector2(x + 6, y), Vector2(x + 1, y + 5), HeroArt.LEATHER[1])
			_skirt(img, p, y + 6, y + 10, 4.2, 5.0, k.cloth, k.cloth[0])
			PixelBrush.rect(img, x, y + 6, 8, 1, HeroArt.LEATHER[0])
			PixelBrush.rect(img, x + 3, y + 6, 2, 1, k.trim[2])
		Outfit.WORK:
			_box(img, x, y, 8, 8, HeroArt.LINEN)
			PixelBrush.rect(img, x + 1, y + 2, 6, 6, k.cloth[1])
			PixelBrush.rect(img, x + 1, y + 2, 6, 1, k.cloth[2])
			PixelBrush.rect(img, x + 1, y, 1, 2, k.cloth[2])
			PixelBrush.rect(img, x + 6, y, 1, 2, k.cloth[1])
			PixelBrush.px(img, x + 1, y + 2, k.trim[3])
			PixelBrush.px(img, x + 6, y + 2, k.trim[3])
			PixelBrush.rect(img, x + 3, y + 3, 3, 2, k.cloth[0])
			PixelBrush.rect(img, x, y + 6, 8, 1, HeroArt.LEATHER[1])
			PixelBrush.rect(img, x + 6, y + 6, 2, 3, HeroArt.LEATHER[2])
			PixelBrush.px(img, x + 7, y + 5, HeroArt.STEEL[3])
		Outfit.GALA:
			_box(img, x, y, 8, 7, k.cloth)
			_skirt(img, p, y + 6, GROUND - 2, 3.6, 7.0, k.cloth, k.trim[1])
			PixelBrush.rect(img, x + 3, y, 3, 2, HeroArt.LINEN[3])
			PixelBrush.rect(img, x + 4, y + 2, 2, 2, HeroArt.LINEN[2])
			PixelBrush.px(img, x + 4, y, k.trim[2])
			PixelBrush.rect(img, x + 1, y + 5, 6, 1, k.cloth[0])
			PixelBrush.px(img, x + 4, y + 5, k.trim[2])
			PixelBrush.px(img, x + 2, y + 3, k.trim[2])


static func _box(img: Image, x: int, y: int, w: int, h: int, r: Array[Color]) -> void:
	PixelBrush.rect(img, x, y, w, h, r[1])
	PixelBrush.rect(img, x, y, 1, h, r[2])
	PixelBrush.rect(img, x + 1, y + 1, 2, 2, r[2])
	PixelBrush.rect(img, x + w - 1, y, 1, h, r[0])
	PixelBrush.rect(img, x, y + h - 1, w, 1, r[0])


static func _belt(img: Image, x: int, y: int, w: int, r: Array[Color], buckle: Array[Color], gem: Color) -> void:
	PixelBrush.rect(img, x, y, w, 2, r[0])
	PixelBrush.px(img, x + 1, y, r[2])
	PixelBrush.px(img, x + w - 2, y, r[2])
	PixelBrush.rect(img, x + 3, y, 2, 2, buckle[1])
	PixelBrush.px(img, x + 3, y, buckle[3])
	PixelBrush.px(img, x + 4, y + 1, gem)


# Falda acampanada: el bajo sigue a los pies y ondea con la capa.
static func _skirt(img: Image, p: HeroPose, y0: int, y1: int, half_top: float, half_bot: float, r: Array[Color], hem: Color) -> void:
	y1 = mini(y1, GROUND - 1)
	var stride: float = float(p.foot_front.x + p.foot_back.x) * 0.5 + (3.2 if p.sit else 0.0)
	var spread: float = float(absi(p.foot_front.x - p.foot_back.x)) * 0.16
	for y: int in range(y0, y1 + 1):
		var t: float = float(y - y0) / float(maxi(1, y1 - y0))
		var mid: float = lerpf(float(CX + p.lean), float(CX) + stride, t) + p.sway * 0.45 * t * t
		var half: float = lerpf(half_top, half_bot + spread, t)
		var x0: int = roundi(mid - half)
		var x1: int = roundi(mid + half) - 1
		for x: int in range(x0, x1 + 1):
			var fold: int = posmod(roundi(float(x - x0) - t * 1.5), 4)
			var c: Color = r[1]
			if y == y1:
				c = hem
			elif x == x1 or (fold == 3 and t > 0.25):
				c = r[0]
			elif x == x0 + 1 or (fold == 1 and t < 0.8 and x < x0 + 6):
				c = r[2]
			PixelBrush.px(img, x, y, c)


# --- Brazos -------------------------------------------------------------------

static func _arm(img: Image, k: HeroLook, p: HeroPose, front: bool) -> void:
	var s: Vector2i = shoulder(p, front)
	var hand: Vector2i = s + (p.hand_front if front else p.hand_back)
	var sleeve: Array[Color] = k.cloth
	var glove: Array[Color] = k.skin
	match k.outfit:
		Outfit.PLATE:
			sleeve = HeroArt.STEEL
			glove = HeroArt.LEATHER
		Outfit.WORK:
			sleeve = HeroArt.LINEN
			glove = HeroArt.LEATHER
		Outfit.SHADOW:
			glove = HeroArt.DARK
		Outfit.FURS:
			sleeve = k.skin
	var tone: int = 1 if front else 0
	# Codo: el brazo nunca es una vara recta
	var elbow: Vector2 = (Vector2(s) + Vector2(hand)) * 0.5 + Vector2(-0.8 if front else -0.6, 0.8)
	PixelBrush.line(img, Vector2(s), elbow, sleeve[tone], 2)
	PixelBrush.line(img, elbow, Vector2(hand), sleeve[tone], 2)
	PixelBrush.line(img, Vector2(s), elbow, sleeve[tone + 1])
	if k.outfit == Outfit.ROBE or k.outfit == Outfit.GALA:
		var cuff: Color = k.trim[1] if k.outfit == Outfit.ROBE else HeroArt.LINEN[2]
		var back: Vector2 = Vector2(hand) - (Vector2(hand) - elbow).normalized() * 1.2
		PixelBrush.rect(img, roundi(back.x) - 1, roundi(back.y) - 1, 3, 3 if k.outfit == Outfit.ROBE else 2, sleeve[tone])
		PixelBrush.rect(img, roundi(back.x) - 1, roundi(back.y) + 1, 3, 1, cuff)
	elif k.outfit == Outfit.FURS or k.outfit == Outfit.SHADOW:
		var wrist: Vector2 = Vector2(hand) - (Vector2(hand) - elbow).normalized() * 1.5
		PixelBrush.rect(img, roundi(wrist.x), roundi(wrist.y), 2, 1, k.trim[1])
	PixelBrush.rect(img, hand.x, hand.y, 2, 2, glove[1])
	PixelBrush.px(img, hand.x, hand.y, glove[2])
	_pauldron(img, k, p, s, front)


static func _pauldron(img: Image, k: HeroLook, _p: HeroPose, s: Vector2i, front: bool) -> void:
	var x: int = s.x - (0 if front else 2)
	var y: int = s.y - 1
	match k.outfit:
		Outfit.PLATE:
			PixelBrush.rect(img, x, y, 4, 3, HeroArt.STEEL[1])
			PixelBrush.rect(img, x, y, 4, 1, HeroArt.STEEL[2])
			PixelBrush.rect(img, x + (3 if front else 0), y, 1, 3, k.trim[1])
			PixelBrush.px(img, x + (3 if front else 0), y, k.trim[3])
		Outfit.FURS:
			for i: int in range(5):
				PixelBrush.rect(img, x - 1 + i, y - 1 + (i & 1), 1, 3, HeroArt.LINEN[(i * 2) % 3])
		Outfit.COAT:
			PixelBrush.rect(img, x, y, 3, 2, k.cloth[1])
			PixelBrush.rect(img, x, y, 3, 1, k.cloth[2])
			PixelBrush.px(img, x + (2 if front else 0), y + 1, k.trim[2])
		Outfit.GALA, Outfit.ROBE:
			PixelBrush.rect(img, x, y, 3, 2, k.cloth[2 if front else 1])


# --- Cabeza -------------------------------------------------------------------

static func _head(img: Image, k: HeroLook, p: HeroPose) -> void:
	var x: int = 12 + p.lean + p.head.x
	var y: int = HEAD_Y + p.body + p.head.y
	var covered: bool = k.headgear == Gear.HELM or k.headgear == Gear.DIVER
	if k.headgear != Gear.DIVER:
		_hair_back(img, k, p, x, y)
	# Cráneo
	if not covered:
		PixelBrush.rect(img, x + 1, y, 6, 8, k.skin[1])
		PixelBrush.rect(img, x, y + 1, 8, 6, k.skin[1])
		PixelBrush.rect(img, x + 2, y + 7, 5, 1, k.skin[0])
		PixelBrush.rect(img, x, y + 3, 1, 3, k.skin[0])
		PixelBrush.rect(img, x + 3, y + 3, 4, 1, k.skin[2])
		_face(img, k, p, x, y)
		_hair_front(img, k, p, x, y)
	_headgear(img, k, p, x, y)
	if k.cape == Cape.SCARF:
		PixelBrush.rect(img, x, y + 7, 8, 2, k.cloth[1])
		PixelBrush.rect(img, x + 1, y + 7, 5, 1, k.cloth[2])
	elif k.cape != Cape.NONE and k.cape != Cape.PACK and k.cape != Cape.WINGS and k.outfit != Outfit.PLATE:
		PixelBrush.rect(img, x + 1, y + 8, 6, 1, k.cloth[0])
		PixelBrush.px(img, x + 4, y + 8, k.trim[2])


static func _face(img: Image, k: HeroLook, p: HeroPose, x: int, y: int) -> void:
	match k.face:
		1:
			PixelBrush.rect(img, x + 1, y + 6, 7, 2, k.hair[1])
			PixelBrush.rect(img, x + 4, y + 6, 2, 1, k.skin[0])
		2:
			PixelBrush.rect(img, x + 1, y + 6, 7, 2, k.hair[1])
			PixelBrush.rect(img, x + 2, y + 8, 5, 2, k.hair[1])
			PixelBrush.rect(img, x + 3, y + 10, 3, 1, k.hair[0])
			PixelBrush.rect(img, x + 3, y + 7, 1, 3, k.hair[2])
			PixelBrush.rect(img, x + 4, y + 6, 2, 1, k.skin[0])
		3:
			PixelBrush.rect(img, x + 2, y + 6, 6, 1, k.hair[1])
			PixelBrush.px(img, x + 1, y + 7, k.hair[2])
			PixelBrush.px(img, x + 7, y + 7, k.hair[1])
		4:
			PixelBrush.line(img, Vector2(x + 7, y + 3), Vector2(x + 5, y + 7), k.skin[3].lerp(Color("#d05060"), 0.45))
		5:
			PixelBrush.rect(img, x + 1, y + 6, 2, 1, k.trim[1])
			PixelBrush.rect(img, x + 6, y + 6, 2, 1, k.trim[1])
			PixelBrush.px(img, x + 4, y + 3, k.trim[2])
			PixelBrush.px(img, x + 4, y + 7, k.trim[1])
		6:
			PixelBrush.px(img, x + 2, y + 6, k.skin[0])
			PixelBrush.px(img, x + 4, y + 6, k.skin[0])
			PixelBrush.px(img, x + 7, y + 6, k.skin[0])
	for ex: int in [x + 3, x + 6]:
		match p.eyes:
			HeroPose.Eyes.SHUT:
				PixelBrush.rect(img, ex - (1 if ex == x + 3 else 0), y + 5, 2, 1, k.skin[0].darkened(0.25))
			HeroPose.Eyes.PAIN:
				PixelBrush.px(img, ex, y + 4, PixelBrush.INK)
				PixelBrush.px(img, ex + (-1 if ex == x + 3 else 1), y + 5, PixelBrush.INK)
			_:
				PixelBrush.px(img, ex, y + 4, PixelBrush.INK)
				PixelBrush.px(img, ex, y + 5, k.eye)


static func _hair_back(img: Image, k: HeroLook, p: HeroPose, x: int, y: int) -> void:
	var sw: float = float(p.hair) + p.sway * 0.25
	match k.hair_style:
		2: # Melena
			for i: int in range(11):
				var t: float = float(i) / 10.0
				PixelBrush.rect(img, x - 1 + roundi(sw * t * t), y + 1 + i, 8 if i < 8 else 7 - (i - 8) * 2, 1, k.hair[1 if i % 3 != 2 else 0])
		3: # Coleta
			var a := Vector2(x, y + 2)
			for i: int in range(8):
				var t: float = float(i) / 7.0
				PixelBrush.rect(img, roundi(a.x - 1.0 - sin(t * PI) * 2.0 + sw * t * 1.5), y + 2 + i, 2 if i < 6 else 1, 1, k.hair[1 if i % 2 == 0 else 2])
			PixelBrush.rect(img, x - 1, y + 2, 2, 1, k.trim[1])
		5: # Rizos
			for q: Vector2i in [Vector2i(-1, 2), Vector2i(-1, 5), Vector2i(8, 2), Vector2i(1, -1), Vector2i(4, -2), Vector2i(7, -1), Vector2i(-1, 7)]:
				PixelBrush.disc(img, x + q.x + 0.5, y + q.y + 0.5, 1.9, 1.9, k.hair[1])
				PixelBrush.px(img, x + q.x, y + q.y - 1, k.hair[2])
		8: # Trenzas
			for bx: int in [x - 1, x + 7]:
				for i: int in range(8):
					PixelBrush.rect(img, bx + roundi(sw * float(i) / 7.0), y + 4 + i, 2, 1, k.hair[2 if i % 2 == 0 else 0])
				PixelBrush.rect(img, bx + roundi(sw), y + 12, 2, 1, k.trim[1])
		9: # Salvaje
			for i: int in range(5):
				PixelBrush.line(img, Vector2(x + 2, y + 1 + i), Vector2(x - 3 + (i & 1) + roundi(sw * 0.7), y - 1 + i * 3), k.hair[1 + (i & 1)], 2)


static func _hair_front(img: Image, k: HeroLook, p: HeroPose, x: int, y: int) -> void:
	# Con sombrero, capucha o casco solo asoma el pelo de los lados
	var tucked: bool = k.headgear in [Gear.HOOD, Gear.WITCH, Gear.TOPHAT, Gear.PLAGUE]
	var h: Array[Color] = k.hair
	if k.hair_style == 1:
		if not tucked:
			PixelBrush.rect(img, x + 2, y, 3, 1, k.skin[2])
			PixelBrush.rect(img, x, y + 1, 1, 3, h[0].lerp(k.skin[0], 0.5))
		return
	PixelBrush.rect(img, x, y + 1, 1, 5, h[1])
	PixelBrush.rect(img, x + 1, y + 2, 1, 3, h[1])
	if not tucked:
		PixelBrush.rect(img, x + 1, y - 1, 6, 2, h[1])
		PixelBrush.rect(img, x, y, 8, 2, h[1])
		PixelBrush.rect(img, x + 2, y - 1, 3, 1, h[2])
		PixelBrush.rect(img, x + 1, y, 2, 1, h[2])
		PixelBrush.rect(img, x + 1, y + 2, 2, 1, h[1])
		PixelBrush.px(img, x + 6, y + 2, h[1])
	match k.hair_style:
		0:
			if not tucked:
				PixelBrush.px(img, x + 4, y + 2, h[1])
		4:
			if not tucked:
				PixelBrush.rect(img, x, y, 2, 4, h[0].lerp(k.skin[1], 0.45))
				PixelBrush.rect(img, x + 6, y, 2, 2, h[0].lerp(k.skin[1], 0.45))
				for i: int in range(6):
					var hh: int = [2, 4, 5, 5, 4, 2][i]
					PixelBrush.rect(img, x + 1 + i + (p.hair if hh > 3 else 0), y - hh + 1, 1, hh, h[2 if i % 2 == 0 else 1])
		6:
			if not tucked:
				PixelBrush.disc(img, x + 3.0, y - 2.5, 2.4, 2.0, h[1])
				PixelBrush.rect(img, x + 2, y - 4, 2, 1, h[2])
				PixelBrush.rect(img, x + 2, y - 1, 3, 1, k.trim[1])
		7:
			PixelBrush.rect(img, x, y + 2, 2, 6, h[1])
			PixelBrush.rect(img, x + 2, y + 2, 3, 2, h[1])
			PixelBrush.rect(img, x + 2, y + 4, 2, 1, h[2])
			PixelBrush.px(img, x + 7, y + 3, h[1])
			PixelBrush.rect(img, x, y + 6, 1, 2, h[0])
		9:
			if not tucked:
				for i: int in range(4):
					PixelBrush.line(img, Vector2(x + 1 + i * 2, y), Vector2(x - 1 + i * 2 + p.hair, y - 3 + (i & 1)), h[1 + (i & 1)])


static func _headgear(img: Image, k: HeroLook, p: HeroPose, x: int, y: int) -> void:
	var st: Array[Color] = HeroArt.STEEL
	match k.headgear:
		Gear.HELM:
			PixelBrush.rect(img, x + 1, y, 6, 8, st[1])
			PixelBrush.rect(img, x, y + 2, 8, 5, st[1])
			PixelBrush.rect(img, x + 2, y, 4, 1, st[2])
			PixelBrush.rect(img, x + 1, y + 1, 3, 3, st[2])
			PixelBrush.rect(img, x + 2, y + 1, 2, 1, st[3])
			PixelBrush.rect(img, x + 7, y + 2, 1, 5, st[0])
			PixelBrush.rect(img, x + 6, y + 1, 1, 1, st[0])
			PixelBrush.rect(img, x, y + 4, 1, 3, st[0])
			PixelBrush.rect(img, x + 1, y + 7, 6, 1, st[0])
			PixelBrush.rect(img, x + 3, y - 1, 3, 1, k.trim[1])
			PixelBrush.px(img, x + 4, y - 1, k.trim[3])
			PixelBrush.rect(img, x + 4, y, 1, 3, k.trim[1])
			# Rendija con el visor encendido; parpadea apagándose
			PixelBrush.rect(img, x + 1, y + 4, 7, 2, Color("#182029"))
			if p.eyes == HeroPose.Eyes.SHUT:
				PixelBrush.rect(img, x + 3, y + 5, 4, 1, k.eye.darkened(0.55))
			else:
				PixelBrush.rect(img, x + 2, y + 4, 5, 1, k.eye)
				PixelBrush.rect(img, x + 3, y + 4, 2, 1, k.eye.lerp(Color.WHITE, 0.75))
				PixelBrush.px(img, x + 3, y + 5, k.eye.darkened(0.25))
				PixelBrush.px(img, x + 6, y + 5, k.eye.darkened(0.25))
		Gear.HOOD:
			PixelBrush.rect(img, x + 1, y - 2, 5, 1, k.cloth[1])
			PixelBrush.rect(img, x, y - 1, 7, 2, k.cloth[1])
			PixelBrush.rect(img, x - 1, y + 1, 9, 2, k.cloth[1])
			PixelBrush.rect(img, x - 1, y + 3, 2, 5, k.cloth[1])
			PixelBrush.rect(img, x, y + 7, 2, 2, k.cloth[0])
			PixelBrush.rect(img, x + 8, y + 2, 1, 5, k.cloth[0])
			PixelBrush.rect(img, x + 1, y - 1, 3, 1, k.cloth[2])
			PixelBrush.rect(img, x - 1, y + 1, 1, 4, k.cloth[2])
			PixelBrush.rect(img, x + 1, y + 3, 7, 1, k.cloth[0].darkened(0.35))
			PixelBrush.rect(img, x + 2, y + 2, 6, 1, k.trim[1])
			PixelBrush.line(img, Vector2(x, y), Vector2(x - 2 + p.hair, y - 1), k.cloth[0], 2)
		Gear.WITCH:
			PixelBrush.rect(img, x - 3, y + 1, 14, 1, k.cloth[2])
			PixelBrush.rect(img, x - 2, y + 2, 12, 1, k.cloth[0])
			PixelBrush.rect(img, x, y - 1, 8, 2, k.trim[1])
			PixelBrush.px(img, x + 5, y - 1, k.trim[3])
			for i: int in range(5):
				PixelBrush.rect(img, x + 1 - (i / 2) + roundi(float(p.hair) * float(i) * 0.2), y - 2 - i, 6 - i, 1, k.cloth[1])
				PixelBrush.px(img, x + 1 - (i / 2) + roundi(float(p.hair) * float(i) * 0.2), y - 2 - i, k.cloth[2])
			PixelBrush.rect(img, maxi(0, x - 3 + p.hair), y - 5, 2, 1, k.cloth[1])
		Gear.TOPHAT:
			PixelBrush.rect(img, x - 1, y + 1, 10, 1, HeroArt.DARK[2])
			PixelBrush.rect(img, x, y + 2, 8, 1, HeroArt.DARK[0])
			PixelBrush.rect(img, x + 1, y - 5, 6, 6, HeroArt.DARK[1])
			PixelBrush.rect(img, x + 1, y - 5, 6, 1, HeroArt.DARK[2])
			PixelBrush.rect(img, x + 1, y - 4, 1, 4, HeroArt.DARK[3])
			PixelBrush.rect(img, x + 1, y - 1, 6, 1, k.cloth[1])
			PixelBrush.rect(img, x + 5, y - 3, 2, 3, k.trim[1])
			PixelBrush.px(img, x + 5, y - 3, k.trim[3])
		Gear.GOGGLES:
			PixelBrush.rect(img, x, y + 2, 8, 1, HeroArt.LEATHER[0])
			for gx: int in [x + 2, x + 5]:
				PixelBrush.rect(img, gx, y + 1, 3, 3, k.trim[1])
				PixelBrush.px(img, gx, y + 1, k.trim[3])
				PixelBrush.rect(img, gx + 1, y + 2, 1, 1, k.eye.lerp(Color.WHITE, 0.4))
				PixelBrush.px(img, gx + 2, y + 3, k.trim[0])
		Gear.HORNS:
			for side: int in [-1, 1]:
				var hx: int = x + 1 if side < 0 else x + 6
				PixelBrush.rect(img, hx - (1 if side < 0 else 0), y - 1, 2, 2, HeroArt.LINEN[0])
				PixelBrush.rect(img, hx + side * 2 - (1 if side < 0 else 0), y - 2, 2, 2, HeroArt.LINEN[1])
				PixelBrush.rect(img, hx + side * 3, y - 5, 1, 4, HeroArt.LINEN[2])
				PixelBrush.px(img, hx + side * 2, y - 6, HeroArt.LINEN[3])
		Gear.PLAGUE:
			PixelBrush.rect(img, x, y + 1, 8, 6, HeroArt.LEATHER[0])
			PixelBrush.rect(img, x + 1, y - 1, 6, 3, HeroArt.DARK[1])
			PixelBrush.rect(img, x - 1, y + 1, 10, 1, HeroArt.DARK[2])
			PixelBrush.rect(img, x + 1, y + 2, 6, 5, HeroArt.LINEN[1])
			PixelBrush.rect(img, x + 1, y + 2, 6, 1, HeroArt.LINEN[2])
			PixelBrush.line(img, Vector2(x + 5, y + 5), Vector2(x + 10, y + 7), HeroArt.LINEN[1], 2)
			PixelBrush.line(img, Vector2(x + 6, y + 7), Vector2(x + 11, y + 8), HeroArt.LINEN[0])
			for gx: int in [x + 2, x + 6]:
				PixelBrush.rect(img, gx, y + 3, 2, 2, k.trim[0])
				PixelBrush.px(img, gx + (0 if gx == x + 2 else 1), y + 4, k.eye if p.eyes != HeroPose.Eyes.SHUT else HeroArt.DARK[0])
				PixelBrush.px(img, gx + 1, y + 3, k.eye if p.eyes != HeroPose.Eyes.SHUT else HeroArt.DARK[0])
		Gear.CROWN:
			PixelBrush.rect(img, x, y, 8, 2, k.trim[1])
			PixelBrush.rect(img, x, y, 8, 1, k.trim[2])
			for i: int in range(4):
				PixelBrush.rect(img, x + i * 2 + (1 if i > 1 else 0), y - (3 if i in [1, 2] else 2), 1, 3, k.trim[2])
			PixelBrush.px(img, x + 4, y, k.eye)
			PixelBrush.px(img, x + 2, y - 3, k.trim[3])
			PixelBrush.px(img, x + 5, y - 3, k.trim[3])
		Gear.DIVER:
			PixelBrush.blob(img, x + 4.0, y + 3.2, 6.2, 5.8, k.trim)
			PixelBrush.rect(img, x - 1, y + 7, 10, 2, k.trim[0])
			PixelBrush.rect(img, x - 1, y + 7, 10, 1, k.trim[2])
			PixelBrush.disc(img, x + 5.0, y + 3.5, 3.6, 3.4, k.trim[0])
			PixelBrush.disc(img, x + 5.0, y + 3.5, 2.7, 2.5, Color("#16323c"))
			PixelBrush.rect(img, x + 3, y + 2, 2, 1, Color("#5fa6b4"))
			if p.eyes != HeroPose.Eyes.SHUT:
				PixelBrush.px(img, x + 4, y + 4, k.eye)
				PixelBrush.px(img, x + 6, y + 4, k.eye)
			PixelBrush.rect(img, x + 3, y - 4, 2, 2, k.trim[2])


# --- Remates ------------------------------------------------------------------

static func _glow(img: Image, k: HeroLook, p: HeroPose) -> void:
	if p.wind:
		var hue: Array[Color] = [k.eye, k.trim[3], k.eye.darkened(0.2)]
		for i: int in range(3):
			var y: int = 14 + i * 5 + p.foot_back.y
			PixelBrush.rect(img, 0, y, 4 + (i * 3 + p.foot_back.x) % 3, 1, Color(hue[i], 0.75))
	if p.charge <= 0:
		return
	var a: Vector2i = shoulder(p, false) + p.hand_back
	var b: Vector2i = shoulder(p, true) + p.hand_front
	var white: Color = k.eye.lerp(Color.WHITE, 0.7)
	for at: Vector2i in [a, b]:
		var up: int = -1 if p.charge > 1 else 0
		PixelBrush.rect(img, at.x, at.y + up, 2, 2, white)
		if p.charge >= 2:
			for d: Vector2i in [Vector2i(-1, 0), Vector2i(2, 1), Vector2i(0, -1), Vector2i(1, 2)]:
				PixelBrush.px(img, at.x + d.x, at.y + up + d.y, k.eye)
		if p.charge >= 3:
			for d: Vector2i in [Vector2i(0, -3), Vector2i(-3, 0), Vector2i(3, -2), Vector2i(-2, -3)]:
				PixelBrush.px(img, at.x + d.x, at.y + up + d.y, k.trim[3])
	if p.charge >= 3:
		var top := Vector2i(CX + p.lean, 4)
		for d: Vector2i in [Vector2i(-3, 1), Vector2i(3, 1), Vector2i(0, 0)]:
			PixelBrush.px(img, top.x + d.x, top.y + d.y, Color("#c266ff") if d.x == 0 else white)


static func _lay_down(img: Image, drop: int) -> Image:
	img.rotate_90(COUNTERCLOCKWISE)
	var used: Rect2i = img.get_used_rect()
	var out: Image = PixelBrush.canvas(W, H)
	out.blit_rect(img, used, Vector2i(1 + (W - 2 - used.size.x) / 2, GROUND - used.size.y - drop))
	return out
