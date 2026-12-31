class_name FoeHive
extends RefCounted
## Habitantes de la Colmena de Ámbar: cera, miel y quitina. Posturas como en MinionArt.

const B := preload("res://src/render/pixel_brush.gd")
const K := preload("res://src/render/foes/foe_kit.gd")

const SPRITES: Dictionary = {
	"amber_wasp_hive": Vector2i(42, 36), "spore_crawler_hive": Vector2i(50, 32),
	"bone_sentinel_hive": Vector2i(48, 46), "void_acolyte_hive": Vector2i(34, 42),
}
const NAMES: Dictionary = {
	"amber_wasp_hive": "Avispa de Ámbar", "spore_crawler_hive": "Oruga de Panal",
	"bone_sentinel_hive": "Guardia de Cera", "void_acolyte_hive": "Cirio Goteante",
}
const RAISE: Dictionary = {"bone_sentinel_hive": 3.0, "void_acolyte_hive": 9.0}
const SHOTS: Dictionary = {"proj_honey": Vector2i(12, 12)}
const STYLE: Dictionary = {
	"tone": Color("#ffb52e"), "tell": Color("#ffd257"), "charge": Color(2.0, 1.5, 0.6),
	"champion": Color(0.92, 0.98, 1.16), "guardian": Color(1.10, 0.96, 0.84),
	"shots": {"proj_void": "proj_honey", "proj_tech": "proj_honey"},
}

static var _honey: Array[Color] = [Color("#8a3c0a"), Color("#d87c14"), Color("#ffb52e"), Color("#ffec9a")]
static var _wax: Array[Color] = [Color("#9a6a30"), Color("#dcae5c"), Color("#f7dc98"), Color("#fff8d8")]
static var _shell: Array[Color] = [Color("#241720"), Color("#43282c"), Color("#6e4038"), Color("#a8705a")]
static var _grub: Array[Color] = [Color("#a06a4c"), Color("#dba878"), Color("#f6d6a4"), Color("#fff4d6")]
static var _wing: Color = Color(0.86, 0.96, 1.0, 0.72)


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_honey":
			return _drop()
		"amber_wasp_hive":
			return _wasp(p)
		"spore_crawler_hive":
			return _caterpillar(p)
		"bone_sentinel_hive":
			return _guard(p)
	return _candle(p)


static func _drop() -> Image:
	var img: Image = B.canvas(12, 12)
	B.blob(img, 6.0, 6.0, 4.6, 4.6, _honey, 0.1)
	for a: float in [0.4, 2.5, 4.6]:
		B.rect(img, roundi(5.5 + cos(a) * 4.4) - 1, roundi(5.5 + sin(a) * 4.4) - 1, 2, 2, _honey[1])
	B.rect(img, 4, 3, 2, 2, Color.WHITE)
	B.outline(img, Color("#5a2208"))
	return img


## Hexágono de panal relleno.
static func _hex(img: Image, at: Vector2, r: float, fill: Color, rim: Color) -> void:
	var pts := PackedVector2Array()
	for i: int in range(6):
		pts.append(at + Vector2.from_angle(float(i) * TAU / 6.0 + PI / 6.0) * r)
	K.poly(img, pts, rim)
	for i: int in range(6):
		pts[i] = at + (pts[i] - at) * maxf(0.0, (r - 1.4) / r)
	K.poly(img, pts, fill)


## Cintura finísima, abdomen a rayas y aguijón. Al avisar lo encoge bajo el cuerpo; al picar, por delante.
static func _wasp(p: Dictionary) -> Image:
	var img: Image = B.canvas(42, 36)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var dead: bool = K.f(p, "dying") > 0.0
	var c := Vector2(21.0 + K.f(p, "lean") - wind * 2.0 + strike * 2.0, 17.0 + sin(t * TAU) * 1.4 - wind * 2.0 + strike * 2.0 + (8.0 if dead else 0.0))
	# Alas: dos pares que baten
	var beat: float = sin(t * TAU * 2.0 + 0.6)
	for i: int in range(2):
		var root: Vector2 = c + Vector2(-1.0 - float(i) * 2.0, -4.0)
		var way := Vector2(-0.75 - float(i) * 0.45 - move * 0.2, -1.0 + beat * 0.75 * (1.0 if i == 0 else -0.8) + strike * 0.7 + hurt * 0.5).normalized()
		if dead:
			way = Vector2(-1.0, 0.1 + float(i) * 0.4).normalized()
		var side: Vector2 = way.orthogonal()
		var long: float = 15.0 - float(i) * 4.0
		K.poly(img, PackedVector2Array([root, root + way * long * 0.55 + side * 3.4, root + way * long, root + way * long * 0.6 - side * 2.6]), Color(_wing, 0.72 if i == 0 else 0.5))
		B.line(img, root, root + way * long * 0.85, Color(1.0, 1.0, 1.0, 0.9))
	# Abdomen: cinco anillos que se curvan
	var hang: Array[Vector2] = []
	for k: int in range(6):
		var v: float = float(k) / 5.0
		var rest: Vector2 = c + Vector2(-5.0 - v * 8.0 + v * v * 3.0, 1.0 + v * 10.0)
		var coil: Vector2 = c + Vector2(-5.0 - sin(v * PI) * 5.0 + v * 6.0, 2.0 + v * 9.0)
		var stab: Vector2 = c + Vector2(-5.0 + v * 15.0 - sin(v * PI) * 3.0, 3.0 + sin(v * PI * 0.7) * 8.0)
		hang.append(rest.lerp(coil, wind).lerp(stab, strike))
	var tip: Vector2 = hang[5]
	var out: Vector2 = (hang[5] - hang[4]).normalized()
	B.line(img, tip, tip + out * (5.0 + strike * 3.0), _shell[0], 2)
	B.line(img, tip + out * 3.0, tip + out * (7.0 + strike * 3.0), Color("#fff4d0") if wind + strike > 0.3 else _shell[3])
	for k: int in range(5, -1, -1):
		var r: float = [2.2, 4.0, 4.8, 4.4, 3.4, 2.0][k]
		B.blob(img, hang[k].x, hang[k].y, r, r, _honey if k % 2 == 1 else _shell, 0.10)
	# Tórax peludo, patas colgando y cabeza en cuña
	for i: int in range(3):
		var root: Vector2 = c + Vector2(-2.0 + float(i) * 2.4, 3.0)
		var sway: float = sin(t * TAU + float(i)) * 0.8 - move * 1.6 + strike * 2.0
		B.line(img, root, root + Vector2(1.0 + sway * 0.4, 4.0), _shell[1])
		B.line(img, root + Vector2(1.0 + sway * 0.4, 4.0), root + Vector2(-1.0 + sway, 8.0), _shell[2])
	B.blob(img, c.x, c.y, 5.6, 5.0, _honey, 0.06)
	B.rect(img, roundi(c.x) - 1, roundi(c.y) - 5, 2, 9, _shell[1])
	for x: int in range(-4, 5, 2):
		B.px(img, roundi(c.x) + x, roundi(c.y - 5.0 + absf(float(x)) * 0.3), _honey[3])
	var hd: Vector2 = c + Vector2(7.5 - hurt * 2.0, 0.5 + wind * 1.0 + strike)
	B.blob(img, hd.x, hd.y, 4.6, 4.4, _shell, 0.16)
	B.line(img, hd + Vector2(1.0, 3.0), hd + Vector2(4.0, 5.0 + strike), _honey[2])
	B.line(img, hd + Vector2(-1.0, 3.5), hd + Vector2(1.0, 6.0 + strike), _honey[2])
	for i: int in range(2):
		var a: Vector2 = hd + Vector2(float(i) * 2.0, -4.0)
		B.line(img, a, a + Vector2(3.0, -4.0 + sin(t * TAU + float(i)) * 0.8), _shell[1])
		B.rect(img, roundi(a.x + 3.0), roundi(a.y - 4.0 + sin(t * TAU + float(i)) * 0.8), 2, 2, _honey[2])
	var ex: int = roundi(hd.x)
	var ey: int = roundi(hd.y) - 2
	match int(p.get("eyes", 0)):
		1:
			B.rect(img, ex, ey + 1, 4, 1, _shell[3])
		2:
			B.line(img, Vector2(ex, ey), Vector2(ex + 3, ey + 2), _honey[3])
			B.line(img, Vector2(ex, ey + 2), Vector2(ex + 3, ey), _honey[3])
		_:
			B.rect(img, ex, ey, 4, 3, _honey[2] if wind + strike < 0.4 else Color("#ff6a3a"))
			B.rect(img, ex, ey, 2, 1, Color.WHITE)
			B.px(img, ex, ey - 1, B.INK)
	B.outline(img)
	if wind > 0.5:
		var glint: Vector2 = tip + out * 7.0
		for q: Vector2 in [Vector2(2.0, 0.0), Vector2(-2.0, 0.0), Vector2(0.0, 2.0), Vector2(0.0, -2.0)]:
			B.px(img, roundi(glint.x + q.x), roundi(glint.y + q.y), Color.WHITE)
	elif strike > 0.6:
		for i: int in range(3):
			B.line(img, c + Vector2(-14.0 - float(i), -6.0 + float(i) * 4.0), c + Vector2(-9.0 - float(i), -5.0 + float(i) * 4.0), _honey[3])
	return img


## Larva gorda que avanza a pliegues, con un casco de panal y mandíbulas.
static func _caterpillar(p: Dictionary) -> Image:
	var img: Image = B.canvas(50, 32)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var dead: bool = K.f(p, "dying") > 0.0
	var g: float = 30.0
	var bunch: float = (0.5 + 0.5 * cos(t * TAU)) * move
	var x0: float = 7.0 + K.f(p, "lean") + bunch * 3.0 + wind * 3.0 + strike * 2.0
	var x1: float = 32.0 + K.f(p, "lean") - bunch * 1.0 - wind * 5.0 + strike * 5.0
	var spine: Array[Vector2] = []
	for k: int in range(6):
		var v: float = float(k) / 5.0
		var arch: float = sin(v * PI) * (bunch * 7.0 + wind * 7.0) + sin(t * TAU - v * 4.0) * 0.8
		var rear: float = v * v * (wind * 5.0 + 2.0 + strike * 2.0) - hurt * v * 2.0
		spine.append(Vector2(lerpf(x0, x1, v), g - 6.0 - arch - rear))
	for k: int in range(6):
		# Patitas rechonchas
		if k < 5:
			B.rect(img, roundi(spine[k].x) - 1, roundi(minf(spine[k].y + 4.0, g - 3.0)), 3, 3, _grub[0])
	for k: int in range(6):
		var r: float = [3.6, 5.0, 5.8, 6.0, 5.6, 5.2][k]
		B.blob(img, spine[k].x, spine[k].y, r, r * (1.0 - hurt * 0.1), _grub, 0.04)
		B.px(img, roundi(spine[k].x), roundi(spine[k].y + r * 0.3), _honey[1])
		if k > 0 and k < 5:
			# Celda de cera pegada al lomo: la miel le brilla dentro
			var lit: bool = wind > 0.5 or fposmod(t - float(k) * 0.2, 1.0) < 0.4
			_hex(img, spine[k] + Vector2(-0.5, -r * 0.75), 3.4, _honey[2 if lit else 1] if not dead else _wax[0], _wax[2])
	# Cabeza
	var hd: Vector2 = spine[5] + Vector2(3.0, 0.0)
	B.blob(img, hd.x, hd.y, 5.6, 5.4, _honey, 0.04)
	K.poly(img, PackedVector2Array([hd + Vector2(-6.0, -2.0), hd + Vector2(-3.0, -7.0), hd + Vector2(3.0, -7.0), hd + Vector2(6.0, -2.0)]), _wax[2])
	B.line(img, hd + Vector2(-6.0, -2.0), hd + Vector2(5.0, -2.0), _wax[0])
	B.line(img, hd + Vector2(-3.0, -6.0), hd + Vector2(2.0, -6.0), _wax[3])
	for i: int in range(2):
		B.line(img, hd + Vector2(-1.0 + float(i) * 3.0, -7.0), hd + Vector2(-3.0 + float(i) * 6.0, -10.0 + sin(t * TAU + float(i)) * 0.7), _shell[2])
	var gape: float = 1.0 + wind * 2.4 - strike * 0.6
	for s: float in [-1.0, 1.0]:
		var jaw: Vector2 = hd + Vector2(4.0, 2.0)
		B.line(img, jaw, jaw + Vector2(3.0, s * gape), _shell[1], 2)
		B.line(img, jaw + Vector2(3.0, s * gape), jaw + Vector2(5.0, s * maxf(0.0, gape - 1.6)), _shell[3])
	K.eyes(img, roundi(hd.x) - 1, roundi(hd.y) - 1, 4, int(p.get("eyes", 0)), Color("#3a1a10") if wind + strike < 0.4 else Color("#ff6a3a"), _honey[0], wind + strike > 0.4)
	if int(p.get("eyes", 0)) == 0:
		B.px(img, roundi(hd.x) - 1, roundi(hd.y) - 1, Color.WHITE)
		B.px(img, roundi(hd.x) + 3, roundi(hd.y) - 1, Color.WHITE)
	img.fill_rect(Rect2i(0, 30, 50, 2), Color.TRANSPARENT)
	B.outline(img)
	if strike > 0.5:
		for q: Vector2 in [Vector2(9.0, -3.0), Vector2(10.0, 1.0), Vector2(9.0, 5.0)]:
			B.line(img, hd + q * 0.9, hd + q * 1.15, _honey[3])
	return img


## Abejorro blindado en pie: escudo de celda de cera y un palo de miel por maza.
static func _guard(p: Dictionary) -> Image:
	var img: Image = B.canvas(48, 46)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var open: float = K.f(p, "open")
	var block: float = K.f(p, "block")
	var dead: bool = K.f(p, "dying") > 0.0
	var g: float = 44.0
	var cx: float = 21.0 + K.f(p, "lean") - wind * 2.0 + strike * 4.0 + sin(t * TAU) * 0.6 * move
	var dy: float = -absf(cos(t * TAU)) * move + wind + strike * 2.0 + open * 3.0 + sin(t * TAU) * 0.6 * (1.0 - move) + hurt

	# Alitas inútiles a la espalda
	for i: int in range(2):
		var a: float = -2.5 - float(i) * 0.5 + sin(t * TAU * 2.0) * (0.18 if not dead else 0.0) + open * 0.5
		var root := Vector2(cx - 6.0, 20.0 + dy)
		var way := Vector2.from_angle(a)
		K.poly(img, PackedVector2Array([root, root + way * 8.0 + way.orthogonal() * 3.0, root + way * 13.0, root + way * 7.0 - way.orthogonal() * 3.0]), Color(_wing, 0.75))
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var ph: float = t + (0.5 if side > 0 else 0.0)
		var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
		var foot := Vector2(21.0 + fs * (5.0 + strike * 2.0 + open) + cos(ph * TAU) * 2.0 * move, g - 2.0 - up)
		B.line(img, Vector2(cx + fs * 3.0, 33.0 + dy), foot, _shell[1], 3)
		B.rect(img, roundi(foot.x) - 3, roundi(foot.y) - 1, 7, 3, _shell[2])

	# Palo de miel: mango y tambor estriado que gotea
	var sr := Vector2(cx - 8.0, 22.0 + dy)
	var hand: Vector2 = sr + Vector2(-2.0, 8.0).lerp(Vector2(-3.0, -8.0), wind).lerp(Vector2(17.0, 8.0), strike).lerp(Vector2(4.0, 13.0), open) + Vector2(-2.0, -4.0) * hurt
	var d := Vector2.from_angle(lerpf(lerpf(lerpf(-2.0, -1.7, wind), 0.6, strike), 0.9, open))
	var n: Vector2 = d.orthogonal()
	B.line(img, hand - d * 5.0, hand + d * 7.0, _wax[0], 2)
	for k: int in range(5):
		var q: Vector2 = hand + d * (6.0 + float(k) * 2.0)
		var r: float = [3.0, 4.6, 5.2, 4.6, 3.0][k]
		B.line(img, q - n * r, q + n * r, _honey[2] if k % 2 == 0 else _wax[1], 2)
		B.px(img, roundi(q.x - n.x * r * 0.5), roundi(q.y - n.y * r * 0.5), _honey[3])
	if not dead:
		var end: Vector2 = hand + d * 10.0 + Vector2(0.0, 4.0)
		var fall: float = fposmod(t, 1.0)
		B.rect(img, roundi(end.x), roundi(end.y + fall * 7.0), 1, 2, _honey[2])
	B.line(img, sr, hand, _shell[1], 3)
	B.rect(img, roundi(hand.x) - 1, roundi(hand.y) - 1, 4, 4, _shell[2])

	# Cuerpo redondo a rayas y cuello de pelusa
	B.blob(img, cx, 27.0 + dy, 9.6, 9.6, _honey)
	for y: int in range(17, 37):
		var v: float = (float(y) + 0.5 - 27.0) / 9.6
		if absf(v) >= 1.0 or posmod(y - 21, 6) > 2:
			continue
		var half: float = 9.6 * sqrt(1.0 - v * v)
		for x: int in range(roundi(cx - half), roundi(cx + half)):
			B.px(img, x, y + roundi(dy), _shell[2 if float(x) < cx - half * 0.4 else (1 if float(x) < cx + half * 0.5 else 0)])
	B.blob(img, cx, 18.5 + dy, 8.4, 3.2, _wax)
	for x: int in range(-7, 8, 2):
		B.rect(img, roundi(cx) + x, roundi(20.5 + dy), 1, 2, _wax[2 if x < 2 else 1])
	if open > 0.5:
		B.disc(img, cx, 27.0 + dy, 3.4, 3.4, _honey[3])

	# Cabeza con casco de cera de pico
	var hd := Vector2(cx + 1.5 - hurt * 1.5 + open * 2.5, 12.0 + dy + open * 1.5 - strike)
	B.blob(img, hd.x, hd.y, 6.0, 5.6, _shell, 0.12)
	K.poly(img, PackedVector2Array([hd + Vector2(-7.0, -1.0), hd + Vector2(-5.0, -6.0), hd + Vector2(0.0, -10.0), hd + Vector2(5.0, -6.0), hd + Vector2(7.0, -1.0)]), _wax[1])
	K.poly(img, PackedVector2Array([hd + Vector2(-6.0, -2.0), hd + Vector2(-4.0, -6.0), hd + Vector2(0.0, -9.0), hd + Vector2(0.0, -2.0)]), _wax[2])
	B.line(img, hd + Vector2(-7.0, -1.0), hd + Vector2(6.0, -1.0), _honey[1], 2)
	for i: int in range(2):
		B.line(img, hd + Vector2(-3.0 + float(i) * 6.0, -6.0), hd + Vector2(-6.0 + float(i) * 12.0, -11.0 + sin(t * TAU) * 0.6), _shell[1])
		B.rect(img, roundi(hd.x) - 7 + i * 12, roundi(hd.y - 12.0 + sin(t * TAU) * 0.6), 2, 2, _honey[2])
	K.eyes(img, roundi(hd.x) - 2, roundi(hd.y) + 1, 5, int(p.get("eyes", 0)), _honey[2] if not dead else _wax[0], _shell[3], wind > 0.0)
	B.line(img, hd + Vector2(0.0, 5.0), hd + Vector2(3.0, 5.0 + strike), _wax[2])

	# Escudo: una celda gruesa llena de miel
	var sh: Vector2 = Vector2(cx + 11.0, 27.0 + dy) + Vector2(-9.0, 5.0) * wind * 0.6 + Vector2(-16.0, 5.0) * strike + Vector2(-13.0, 9.0) * open - Vector2(3.0, 0.0) * block
	sh.y = minf(sh.y, g - 9.0)
	var wide: float = lerpf(0.62, 0.86, 1.0 - open)
	for ring: Array in [[11.0, _wax[0]], [10.0, _wax[2]], [7.4, _honey[1]], [6.0, _honey[2] if block < 0.5 else Color.WHITE]]:
		var pts := PackedVector2Array()
		for i: int in range(6):
			var q: Vector2 = Vector2.from_angle(float(i) * TAU / 6.0 + PI / 6.0) * float(ring[0])
			pts.append(sh + Vector2(q.x * wide, q.y))
		K.poly(img, pts, ring[1])
	B.line(img, sh + Vector2(-3.0, -2.0), sh + Vector2(-1.0, -4.0), _honey[3])
	B.rect(img, roundi(sh.x) + 1, roundi(sh.y) + 1, 2, 2, _honey[0]) # algo atrapado dentro
	B.outline(img)
	if strike > 0.6:
		for i: int in range(9):
			var a: float = lerpf(-1.9, 0.6, float(i) / 8.0)
			B.rect(img, roundi(cx + 2.0 + cos(a) * 19.0), roundi(22.0 + dy + sin(a) * 18.0), 2 if i > 4 else 1, 1, _honey[3] if i % 2 == 0 else Color.WHITE)
	if block > 0.4:
		for q: Vector2 in [Vector2(1.0, -0.6), Vector2(1.2, 0.1), Vector2(0.9, 0.7)]:
			B.line(img, sh + q * 8.0, sh + q * 11.0, _wax[3])
	if open > 0.5 and not dead:
		K.dizzy(img, hd + Vector2(0.0, -10.0), t, _honey[3])
	return img


## Vela gorda que flota derretida: la cera le cuelga como un hábito y la llama le hace de cabeza.
static func _candle(p: Dictionary) -> Image:
	var img: Image = B.canvas(34, 42)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var dead: bool = K.f(p, "dying") > 0.0
	var wave: float = sin(t * TAU)
	var lean: float = K.f(p, "lean") + move * 1.5 - wind * 1.2 + strike * 2.0
	var cx: float = 16.0
	var g: float = 38.0 + wave * 0.9 - strike * 1.5 + wind
	var sway: float = -move * 2.4 + cos(t * TAU) * 0.8 + hurt * 2.4 - strike * 2.4
	# Goterones: columnas de largo distinto que cuelgan bajo el cuerpo
	for x: int in range(-8, 9):
		var long: float = 4.0 + 4.0 * absf(sin(float(x) * 1.15)) + sin(t * TAU + float(x)) * 0.8
		if absi(x) > 6:
			long -= 4.0
		var top: float = g - 9.0
		for i: int in range(roundi(long)):
			var c: Color = _wax[3 if x < -5 else (2 if x < 0 else (1 if x < 6 else 0))]
			if i >= roundi(long) - 2:
				c = _honey[2]
			B.px(img, roundi(cx + float(x) + sway * (float(i) / 9.0)), roundi(top) + i, c)
	# Cuerpo de cirio: cilindro que se ensancha abajo
	for i: int in range(18):
		var v: float = float(i) / 17.0
		var mid: float = cx + lean * (1.0 - v)
		var half: float = 5.0 + v * v * 3.6 + (0.7 if (i * 5) % 7 < 2 else 0.0)
		for x: int in range(roundi(mid - half), roundi(mid + half) + 1):
			var u: float = (float(x) - mid) / half
			B.px(img, x, roundi(g - 26.0) + i, _wax[3 if u < -0.62 else (2 if u < 0.12 else (1 if u < 0.72 else 0))])
	# Churretes de miel por delante
	for s: Vector3 in [Vector3(-3.0, 7.0, 0.0), Vector3(1.0, 4.0, 0.3), Vector3(4.0, 9.0, 0.6)]:
		var n: int = roundi(s.y + fposmod(t + s.z, 1.0) * 3.0)
		B.rect(img, roundi(cx + lean * 0.8 + s.x), roundi(g - 26.0), 2, n, _honey[2])
		B.px(img, roundi(cx + lean * 0.8 + s.x), roundi(g - 26.0) + n, _honey[3])
	# Brazos de cera con llamita en cada mano
	var sh := Vector2(cx + lean, g - 18.0)
	var hl: Vector2 = (sh + Vector2(-8.0, 6.0 + wave * 0.6)).lerp(sh + Vector2(-5.0, 0.0), wind).lerp(sh + Vector2(5.0, 1.0), strike) + Vector2(-2.0, -4.0) * hurt
	var hr: Vector2 = (sh + Vector2(9.0, 6.0 - wave * 0.6)).lerp(sh + Vector2(9.0, -4.0), wind).lerp(sh + Vector2(12.0, 0.0), strike) + Vector2(2.0, -5.0) * hurt
	for a: Array in [[sh + Vector2(-5.0, 0.0), hl, 2], [sh + Vector2(5.0, 0.0), hr, 1]]:
		B.line(img, a[0] as Vector2, a[1] as Vector2, _wax[int(a[2])], 3)
		B.rect(img, roundi((a[1] as Vector2).x) - 1, roundi((a[1] as Vector2).y) - 1, 3, 3, _honey[1])
	# Cara hundida en la cera
	var fx: int = roundi(cx + lean) - 2
	var fy: int = roundi(g - 20.0)
	match int(p.get("eyes", 0)):
		1:
			B.rect(img, fx - 1, fy + 1, 2, 1, _wax[0])
			B.rect(img, fx + 4, fy + 1, 2, 1, _wax[0])
		2:
			for ox: int in [-1, 4]:
				B.px(img, fx + ox, fy, _shell[1])
				B.px(img, fx + ox + 1, fy + 1, _shell[1])
		_:
			for ox: int in [-1, 4]:
				B.rect(img, fx + ox, fy, 2, 3, _shell[1])
				B.px(img, fx + ox, fy + 1, _honey[2] if wind + strike < 0.4 else Color.WHITE)
	B.rect(img, fx + 1, fy + 5, 3, 1 + roundi(strike * 2.0 + wind), _shell[1])
	# Boca de la vela, mecha
	var mouth := Vector2(cx + lean, g - 26.0)
	B.disc(img, mouth.x, mouth.y, 5.4, 1.8, _wax[3])
	B.disc(img, mouth.x, mouth.y, 3.6, 1.0, _honey[2])
	B.line(img, mouth, mouth + Vector2(0.0, -3.0), _shell[0])
	B.outline(img)
	if dead:
		for i: int in range(3):
			B.px(img, roundi(mouth.x + sin(float(i) * 2.0)), roundi(mouth.y) - 4 - i * 2, Color(0.7, 0.66, 0.66, 0.8))
		return img
	# Llama
	var tall: float = 8.0 + sin(t * TAU * 2.0) * 1.0 + wind * 3.0 - hurt * 4.0
	for i: int in range(roundi(tall)):
		var v: float = float(i) / tall
		var r: float = (3.4 + wind) * sin(clampf(1.0 - v, 0.0, 1.0) * PI * 0.62)
		B.disc(img, mouth.x - (move * 3.0 + sin(t * TAU + v * 3.0)) * v, mouth.y - 3.0 - float(i), r, 1.0, _honey[1] if v > 0.7 else _honey[2])
		B.disc(img, mouth.x - (move * 3.0 + sin(t * TAU + v * 3.0)) * v, mouth.y - 2.0 - float(i) * 0.6, r * 0.5, 1.0, _honey[3])
	for q: Vector2 in [hl, hr]:
		B.rect(img, roundi(q.x), roundi(q.y) - 4, 1, 2, _honey[2])
	if wind > 0.0:
		var o: Vector2 = hr + Vector2(1.0, -5.0)
		B.blob(img, o.x, o.y, 1.4 + wind * 2.6, 1.4 + wind * 2.6, _honey, 0.2)
	elif strike > 0.1:
		var o: Vector2 = hr + Vector2(1.0, 0.0)
		for i: int in range(8):
			var a: float = float(i) * TAU / 8.0
			B.px(img, roundi(o.x + cos(a) * (2.0 + (1.0 - strike) * 4.0)), roundi(o.y + sin(a) * (2.0 + (1.0 - strike) * 4.0)), _honey[3 if i % 2 == 0 else 2])
	return img
