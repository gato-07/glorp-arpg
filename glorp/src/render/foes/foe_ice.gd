class_name FoeIce
extends RefCounted
## Enemigos de la Sima Cristalina (familia de void_acolyte_ice en CaveFoeArt, sin repetirlo).
## Cristal anguloso, nieve, carámbanos y destello azul helado; sin setas.

const B := preload("res://src/render/pixel_brush.gd")

const SPRITES: Dictionary = {
	"spore_crawler_ice": Vector2i(38, 36),
	"coil_drone_ice": Vector2i(38, 36),
}
const NAMES: Dictionary = {
	"spore_crawler_ice": "Rastrero de Escarcha",
	"coil_drone_ice": "Prisma del Glaciar",
}
const RAISE: Dictionary = {
	"spore_crawler_ice": 1.0,
	"coil_drone_ice": 4.0,
}
const SHOTS: Dictionary = {
	"proj_icicle": Vector2i(14, 10),
}
const STYLE: Dictionary = {
	"tone": Color("#6cd2ff"),
	"tell": Color("#a4ecff"),
	"charge": Color(0.9, 1.6, 2.1),
	"champion": Color(0.92, 1.02, 1.16),
	"guardian": Color(0.92, 0.98, 1.06),
	"shots": {"proj_void": "proj_frost", "proj_tech": "proj_icicle"},
}

const ICE_INK: Color = Color("#0e1a3a")

static var _frost: Array[Color] = [Color("#1d3f7c"), Color("#2e6dba"), Color("#55a6e8"), Color("#aee4ff")]
static var _snow: Array[Color] = [Color("#7ba6d4"), Color("#b4d8f2"), Color("#e4f6ff"), Color("#ffffff")]
static var _rime: Array[Color] = [Color("#4a86c8"), Color("#82bdee"), Color("#c2e8ff"), Color("#f4fcff")]
static var _rock: Array[Color] = [Color("#1a2c4f"), Color("#2d4a7a"), Color("#4b73a8"), Color("#7ea6d6")]


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_icicle":
			return _shot_icicle()
		"spore_crawler_ice":
			return _frost_mite(p)
		"coil_drone_ice":
			return _glacier_prism(p)
	return _frost_mite(p)


static func _f(p: Dictionary, k: String) -> float:
	return float(p.get(k, 0.0))


# Aguja de cristal hacia arriba, con arista clara a la izquierda y cara oscura a la derecha.
static func _spire(img: Image, base: Vector2, h: int, half_w: float, tilt: float, bright: bool) -> void:
	for i: int in range(h):
		var v: float = float(i) / float(maxi(1, h - 1))
		var mid: float = base.x + tilt * v
		var hw: float = maxf(0.5, half_w * (1.0 - v * 0.88))
		var y: int = roundi(base.y) - i
		var x0: int = roundi(mid - hw)
		var x1: int = roundi(mid + hw)
		for x: int in range(x0, x1 + 1):
			var c: Color = _frost[1]
			if x == x0 or (x < roundi(mid) and v > 0.35):
				c = _snow[3] if bright else _rime[2]
			elif x < roundi(mid):
				c = _frost[3] if bright else _frost[2]
			elif x == x1:
				c = _frost[0]
			B.px(img, x, y, c)
	B.px(img, roundi(base.x + tilt), roundi(base.y) - h, _snow[3])


static func _icicle(img: Image, x: int, y: int, length: int) -> void:
	for i: int in range(length):
		B.px(img, x, y + i, _snow[3] if i == 0 else _frost[3])
		if i < length - 2:
			B.px(img, x + 1, y + i, _frost[2])


## Reptador de hielo: ácaro glacial con cuatro patas de carámbano y tres crestas de cristal.
static func _frost_mite(p: Dictionary) -> Image:
	var img: Image = B.canvas(38, 36)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var eyes: int = int(p.get("eyes", 0))
	var hop: float = strike * 3.8 + absf(sin(t * TAU)) * move
	var squash: float = wind * 2.0 + hurt * 0.9 - strike * 1.4 + (cos(t * TAU * 2.0) * 0.45 if move > 0.0 else sin(t * TAU) * 0.5)
	var cx: float = 18.0 + _f(p, "lean") * 0.8 - wind * 1.8 + strike * 3.5
	var g: float = 33.0 - hop
	var hot: bool = (wind > 0.5 or strike > 0.25) and not dead

	# Patas quebradas de hielo: rodilla afilada y uña blanca
	for side: int in [-1, 1]:
		for i: int in range(2):
			var ph: float = t + (0.5 if (i + (1 if side > 0 else 0)) % 2 == 0 else 0.0)
			var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
			var root := Vector2(cx + float(side) * 5.0, g - 6.5 + squash * 0.3)
			var foot := Vector2(
				cx + float(side) * (6.8 + float(i) * 4.6) + cos(ph * TAU) * 1.6 * move + hurt * float(side) * 1.2,
				minf(32.0, g - 1.0 - float(i) * 1.4 - up + strike * 1.2)
			)
			var knee := Vector2(lerpf(root.x, foot.x, 0.58) + float(side) * 1.4, root.y - 2.4 - up * 0.4 + squash * 0.4)
			B.line(img, root, knee, _frost[1], 2)
			B.line(img, knee, foot, _frost[2 if side < 0 else 1], 2)
			B.px(img, roundi(knee.x), roundi(knee.y), _snow[3])
			B.px(img, roundi(foot.x), roundi(foot.y), _rime[2])

	# Cuerpo bajo de roca helada
	var by: float = g - 7.0 + squash * 0.5
	B.blob(img, cx, by, 8.2 + squash * 0.3, 5.2 - squash * 0.25, _rock)

	# Cresta de tres agujas de cristal (nada de sombrero redondo)
	var tip: float = -strike * 1.8 + wind * 1.0 - hurt * 1.4
	var ridge_y: float = by - 2.4 + squash * 0.4
	_spire(img, Vector2(cx - 5.4, ridge_y + 1.0), maxi(6, roundi(9.5 - squash * 0.8)), 3.2, tip - 2.4, hot)
	_spire(img, Vector2(cx + 4.8, ridge_y + 1.2), maxi(6, roundi(8.5 - squash * 0.8)), 3.0, tip + 2.2, hot)
	_spire(img, Vector2(cx - 0.3, ridge_y), maxi(8, roundi(13.5 - squash * 1.1)), 4.6, tip, hot)

	# Costra de nieve en la base de las agujas
	B.blob(img, cx - 0.6, ridge_y + 0.6, 8.6 + squash * 0.3, 2.2, _snow, 0.1)
	for ix: int in [-6, -2, 3, 6]:
		B.px(img, roundi(cx) + ix, roundi(ridge_y) + 2, _rime[2])

	# Cara: cuenca helada oscura, ojos azul hielo y mandíbula con colmillos de escarcha
	var ex: int = roundi(cx)
	var ey: int = roundi(by)
	B.rect(img, ex - 6, ey - 1, 13, 3, Color("#0b1a40"))
	var open: int = 2 + roundi(strike * 2.5) + (1 if hurt > 0.7 else 0)
	B.rect(img, ex - 3, ey + 2, 7, open, Color("#0b1a40"))
	for tx: int in [ex - 2, ex, ex + 2]:
		B.px(img, tx, ey + 2, _snow[3])
	if open > 2:
		B.rect(img, ex - 2, ey + 1 + open, 5, 1, _frost[3] if not dead else _frost[1])
		B.px(img, ex - 1, ey + open, _snow[3])
		B.px(img, ex + 1, ey + open, _snow[3])

	var glow: Color = Color("#7df0ff") if not dead else Color("#4a7a9c")
	for ox: int in [-4, 2]:
		match eyes:
			1:
				B.rect(img, ex + ox, ey, 3, 1, _frost[1])
			2:
				B.px(img, ex + ox, ey - 1, ICE_INK)
				B.px(img, ex + ox + 1, ey, glow)
				B.px(img, ex + ox + 2, ey - 1, ICE_INK)
			_:
				B.rect(img, ex + ox, ey - 1, 2, 2, _snow[3] if hot else glow)
				B.px(img, ex + ox, ey - 1, Color.WHITE if not dead else _rime[1])

	B.outline(img, ICE_INK)
	if dead:
		return img
	# Destellos de escarcha en las puntas
	if wind + strike > 0.25:
		for i: int in range(6):
			var a: float = float(i) * TAU / 6.0 + t * 5.0
			B.px(img, roundi(cx + cos(a) * (9.5 + strike * 3.0)), roundi(ridge_y - 4.0 + sin(a) * 6.5), _snow[3] if i % 2 == 0 else _frost[3])
	else:
		var a: float = t * TAU
		B.px(img, roundi(cx - 1.0 + cos(a) * 8.0), roundi(ridge_y - 7.0 + sin(a) * 2.5), _snow[3])
	return img


## Dron glacial: prisma octaédrico flotante con carámbanos debajo, esquirlas escolta y estrella helada arriba.
static func _glacier_prism(p: Dictionary) -> Image:
	var img: Image = B.canvas(38, 36)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var eyes: int = int(p.get("eyes", 0))
	var wave: float = sin(t * TAU)
	var cx: float = 18.5 + _f(p, "lean") * 0.75 - wind * 1.4 - strike * 1.8 + move * 0.5
	var cy: float = 18.5 + wave * 1.2
	var tilt: float = move * 1.5 + wind * 0.8 - strike * 1.4 - hurt * 1.8
	var glow: Color = Color("#7df0ff") if not dead else Color("#4a7a9c")

	# Carámbanos colgantes bajo el prisma (en lugar de garras metálicas)
	var swing: float = -move * 1.6 + cos(t * TAU) * 0.6 + strike * 1.8 + hurt * 1.5
	for i: int in range(3):
		var ox: int = (i - 1) * 4
		var len_ic: int = 7 if i == 1 else 5
		_icicle(img, roundi(cx + swing * 0.35) + ox, roundi(cy + 6.5 - float(absi(i - 1))), len_ic)

	# Estrella de escarcha giratoria sobre la cúspide
	var top := Vector2(cx + tilt * 0.55, cy - 10.6)
	B.line(img, Vector2(cx, cy - 7.0), top + Vector2(0.0, 1.5), _rime[2])
	var spin: float = 0.0 if dead else t * TAU
	var span: float = 4.0 + wind * 1.1
	for i: int in range(3):
		var a: float = spin + float(i) * PI / 3.0
		var d := Vector2(cos(a) * span, sin(a) * span * 0.52)
		B.line(img, top - d, top + d, _snow[3] if i == 0 else _frost[3])
	B.rect(img, roundi(top.x) - 1, roundi(top.y) - 1, 2, 2, Color.WHITE if not dead else _rime[1])

	# Dos esquirlas flotantes a los lados (escoltas del prisma)
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var bob_s: float = sin(t * TAU + fs * 1.4) * 1.4
		var sx: int = roundi(cx + fs * (10.2 + hurt * 1.5 - wind * 0.6))
		var sy: int = roundi(cy + bob_s + fs * -tilt * 0.5)
		B.rect(img, sx, sy - 3, 2, 7, _frost[2 if side < 0 else 1])
		B.rect(img, sx - 1, sy - 1, 1, 3, _snow[3] if side < 0 else _frost[3])
		B.rect(img, sx + 2, sy - 1, 1, 3, _frost[0])
		B.px(img, sx, sy - 4, _snow[3])
		B.px(img, sx + 1, sy + 4, _frost[2])

	# Cuerpo principal: rombo octaédrico tallado en hielo puro
	var h_top: int = 8
	var h_bot: int = 7
	for dy: int in range(-h_top, h_bot + 1):
		var frac: float = absf(float(dy)) / float(h_top if dy < 0 else h_bot)
		var half: float = maxf(0.6, (7.6 + wind * 0.5) * (1.0 - frac * 0.86))
		var y: int = roundi(cy) + dy
		var x0: int = roundi(cx - half)
		var x1: int = roundi(cx + half)
		for x: int in range(x0, x1 + 1):
			var c: Color = _frost[1]
			if dy < 0:
				c = _snow[3] if x <= x0 + 1 else (_rime[2] if float(x) < cx else _frost[2])
			else:
				c = _frost[2] if float(x) < cx - 1.0 else (_frost[1] if float(x) < cx + 2.0 else _frost[0])
			if dy == 0 or dy == 1:
				# Cinturón ecuatorial de roca helada
				c = _rock[2] if float(x) < cx - 1.0 else (_rock[1] if float(x) < cx + 3.0 else _rock[0])
			B.px(img, x, y, c)

	# Ribete de nieve en el hombro superior
	B.line(img, Vector2(cx - 4.0, cy - 3.5), Vector2(cx, cy - 7.5), _snow[3])
	B.line(img, Vector2(cx, cy - 7.5), Vector2(cx + 3.5, cy - 4.0), _rime[2])

	# Ojo-núcleo cristalino en el centro
	var lx: float = cx + 0.8 + tilt * 0.4
	var ly: float = cy - 0.5
	B.disc(img, lx, ly, 3.6, 3.4, Color("#0b1a40"))
	B.disc(img, lx, ly, 2.7, 2.5, _frost[1].lerp(Color.WHITE, wind * 0.4) if not dead else Color("#1e304c"))
	var pupil := Vector2(lx + 0.4 + move * 0.3, ly)
	match eyes:
		1:
			B.rect(img, roundi(lx) - 3, roundi(ly) - 1, 6, 3, _rime[1])
			B.rect(img, roundi(lx) - 3, roundi(ly) + 1, 6, 1, _frost[0])
		2:
			B.line(img, pupil + Vector2(-2.0, -2.0), pupil + Vector2(1.0, 1.0), glow)
			B.line(img, pupil + Vector2(-2.0, 1.0), pupil + Vector2(1.0, -2.0), glow)
		_:
			B.disc(img, pupil.x, pupil.y, 1.5 + wind * 0.7, 1.5 + wind * 0.7, glow)
			B.rect(img, roundi(pupil.x) - 1, roundi(pupil.y) - 1, 1 + roundi(wind), 1 + roundi(wind), Color.WHITE if not dead else _rime[1])
			if wind > 0.0:
				B.line(img, Vector2(lx - 2.8, ly - 3.0), Vector2(lx + 2.4, ly - 1.8), _snow[3])

	B.outline(img, ICE_INK)
	if dead:
		return img

	# Partículas de escarcha y magia de ataque
	for i: int in range(2):
		var a: float = t * TAU + PI * float(i)
		B.px(img, roundi(cx + cos(a) * 12.5), roundi(cy + sin(a) * 8.0), _snow[3])
	if wind > 0.0:
		for side: int in [-1, 1]:
			var from := Vector2(cx + float(side) * 9.5, cy)
			var mid := Vector2(cx + float(side) * 5.8, cy - 2.0 + fposmod(t * 19.0, 2.5))
			B.line(img, from, mid, _frost[3])
			B.line(img, mid, Vector2(lx + float(side) * 2.5, ly), Color.WHITE)
	elif strike > 0.1:
		var m := Vector2(cx + 8.5, cy)
		var r: float = 1.6 + strike * 3.6
		for d: Vector2 in [Vector2(1.0, 0.0), Vector2(0.7, 0.7), Vector2(0.7, -0.7), Vector2(0.0, 1.0), Vector2(0.0, -1.0)]:
			B.line(img, m, m + d * r, _frost[3])
		B.disc(img, m.x + 0.5, m.y, 1.0 + strike * 0.9, 1.0 + strike * 0.9, Color.WHITE)
	return img


static func _shot_icicle() -> Image:
	var img: Image = B.canvas(14, 10)
	# Dardo de carámbano con estela de escarcha hacia atrás
	B.line(img, Vector2(2.0, 5.0), Vector2(11.0, 5.0), _frost[2], 3)
	B.line(img, Vector2(3.0, 4.0), Vector2(11.0, 4.0), _snow[3])
	B.line(img, Vector2(5.0, 6.0), Vector2(10.0, 6.0), _frost[0])
	B.px(img, 12, 5, Color.WHITE)
	B.px(img, 2, 3, _frost[3])
	B.px(img, 3, 7, _frost[3])
	B.outline(img, ICE_INK)
	return img
