class_name FoeMarsh
extends RefCounted
## Enemigos de la Ciénaga Voltaica (volt_marsh): barro, juncos, cobre patinado y bombillas de
## electricidad verde lima. Sin setas.

const B := preload("res://src/render/pixel_brush.gd")

const SPRITES: Dictionary = {
	"spore_crawler_marsh": Vector2i(38, 36),
	"coil_drone_marsh": Vector2i(38, 38),
	"void_acolyte_marsh": Vector2i(36, 40),
}
const NAMES: Dictionary = {
	"spore_crawler_marsh": "Sapo de Junco",
	"coil_drone_marsh": "Bombilla de Ciénaga",
	"void_acolyte_marsh": "Junquero Voltaico",
}
const RAISE: Dictionary = {
	"spore_crawler_marsh": 1.0,
	"coil_drone_marsh": 4.0,
	"void_acolyte_marsh": 5.0,
}
const SHOTS: Dictionary = {
	"proj_marsh_orb": Vector2i(12, 12),
	"proj_marsh_arc": Vector2i(14, 10),
}
const STYLE: Dictionary = {
	"tone": Color("#c8f046"),
	"tell": Color("#e8ff80"),
	"charge": Color(1.4, 2.1, 0.7),
	"champion": Color(0.92, 1.06, 0.88),
	"guardian": Color(0.96, 1.04, 0.86),
	"shots": {"proj_void": "proj_marsh_orb", "proj_tech": "proj_marsh_arc"},
}

static var _mud: Array[Color] = [Color("#243025"), Color("#42563c"), Color("#667e56"), Color("#94ac7c")]
static var _reed: Array[Color] = [Color("#244024"), Color("#4b7a36"), Color("#7eb048"), Color("#b8de6c")]
static var _bark: Array[Color] = [Color("#36261a"), Color("#62462c"), Color("#946c44"), Color("#c89a66")]
static var _patina: Array[Color] = [Color("#224640"), Color("#3c7468"), Color("#66a692"), Color("#9cd4bc")]
static var _copper: Array[Color] = [Color("#5c341a"), Color("#a05e2e"), Color("#d88e48"), Color("#f8c67c")]
static var _volt: Array[Color] = [Color("#52741c"), Color("#94c82e"), Color("#c8f046"), Color("#f6ffd0")]
static var _dull: Array[Color] = [Color("#2d3a24"), Color("#4a5c3a"), Color("#6c8056"), Color("#90a47a")]


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_marsh_orb", "proj_marsh_arc":
			return _shot(id)
		"spore_crawler_marsh":
			return _reed_toad(p)
		"coil_drone_marsh":
			return _bog_bulb(p)
		"void_acolyte_marsh":
			return _reed_shaman(p)
	return _reed_toad(p)


static func _f(p: Dictionary, k: String) -> float:
	return float(p.get(k, 0.0))


static func _zap(p: Dictionary) -> Array[Color]:
	return _dull if _f(p, "dying") > 0.0 else _volt


static func _cattail(img: Image, base: Vector2, top: Vector2, lit: bool, v: Array[Color]) -> void:
	B.line(img, base, top, _reed[1], 1)
	var d: Vector2 = (top - base).normalized()
	var head: Vector2 = top - d * 3.0
	B.line(img, head, top - d * 0.6, _bark[1], 2)
	B.px(img, roundi(head.x), roundi(head.y), _bark[2])
	B.px(img, roundi(top.x), roundi(top.y), v[3] if lit else v[2])


static func _arc(img: Image, a: Vector2, b: Vector2, seed_val: int, c: Color) -> void:
	var prev: Vector2 = a
	for i: int in range(1, 4):
		var u: float = float(i) / 3.0
		var q: Vector2 = a.lerp(b, u)
		if i < 3:
			q += Vector2(float((seed_val * 7 + i * 5) % 5 - 2), float((seed_val * 3 + i * 7) % 3 - 1))
		B.line(img, prev, q, c)
		prev = q


## Reptador: sapo-barro de ciénaga con juncos en el lomo y una bombilla voltaica incrustada.
static func _reed_toad(p: Dictionary) -> Image:
	var img: Image = B.canvas(38, 36)
	var v: Array[Color] = _zap(p)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var eyes: int = int(p.get("eyes", 0))
	var hop: float = strike * 4.0 + absf(sin(t * TAU)) * move
	var squash: float = wind * 2.0 + hurt * 0.9 - strike * 1.4 + (cos(t * TAU * 2.0) * 0.45 if move > 0.0 else sin(t * TAU) * 0.45)
	var cx: float = 18.0 + _f(p, "lean") * 0.8 - wind * 1.8 + strike * 3.6
	var g: float = 33.0 - hop
	var hot: bool = (wind > 0.5 or strike > 0.25) and not dead

	# Juncos traseros que brotan del lomo de barro (se balancean)
	var sw: float = sin(t * TAU) * 1.2 - strike * 2.4 + wind * 1.2 - hurt * 1.8
	var back_y: float = g - 11.5 + squash * 0.7
	_cattail(img, Vector2(cx - 6.0, back_y + 1.0), Vector2(cx - 9.0 + sw, maxf(3.0, back_y - 9.5)), hot, v)
	_cattail(img, Vector2(cx + 5.0, back_y + 1.0), Vector2(cx + 8.5 + sw, maxf(3.0, back_y - 8.5)), hot, v)
	_cattail(img, Vector2(cx - 2.0, back_y), Vector2(cx - 3.5 + sw * 1.1, maxf(2.5, back_y - 10.5)), hot or fposmod(t * 2.0, 1.0) < 0.4, v)

	# Patas palmeadas de barro (cuatro puntos de apoyo en trote)
	for side: int in [-1, 1]:
		for i: int in range(2):
			var ph: float = t + (0.5 if (i + (1 if side > 0 else 0)) % 2 == 0 else 0.0)
			var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
			var root := Vector2(cx + float(side) * 5.2, g - 6.0 + squash * 0.3)
			var foot := Vector2(
				cx + float(side) * (7.2 + float(i) * 4.4) + cos(ph * TAU) * 1.6 * move + hurt * float(side) * 1.2,
				minf(32.0, g - 1.0 - float(i) * 1.3 - up + strike * 1.2)
			)
			var knee := Vector2(lerpf(root.x, foot.x, 0.55) + float(side) * 1.6, root.y - 2.2 - up * 0.4 + squash * 0.4)
			B.line(img, root, knee, _mud[1], 2)
			B.line(img, knee, foot, _mud[2 if side < 0 else 1], 2)
			B.rect(img, roundi(foot.x) - 1, roundi(foot.y) - 1, 3, 2, _mud[0])

	# Cuerpo ancho de anfibio fangoso con musgo en los hombros
	var by: float = g - 7.8 + squash * 0.5
	B.blob(img, cx, by, 9.2 + squash * 0.4, 5.8 - squash * 0.3, _mud)
	B.blob(img, cx - 1.0, by - 2.8, 7.6 + squash * 0.3, 2.6, _reed)

	# Bombilla voltaica encajada en el casquillo de cobre sobre el lomo
	var bulb := Vector2(cx + 1.0 - strike * 0.8, by - 7.2 + squash * 0.5)
	B.rect(img, roundi(bulb.x) - 2, roundi(bulb.y) + 2, 5, 3, _copper[1])
	B.rect(img, roundi(bulb.x) - 2, roundi(bulb.y) + 2, 5, 1, _copper[3])
	B.blob(img, bulb.x, bulb.y - 0.5, 3.8 + wind * 0.5, 4.2 + wind * 0.4, v, 0.15 if hot else 0.0)
	B.disc(img, bulb.x, bulb.y - 0.8, 1.4 + wind * 0.6, 2.0 + wind * 0.5, v[3])

	# Ojos saltones de sapo y boca ancha con saco voltaico
	var ex: int = roundi(cx)
	var ey: int = roundi(by) - 1
	for ox: int in [-5, 3]:
		B.blob(img, float(ex + ox) + 1.0, float(ey) - 1.0, 2.6, 2.4, _reed)
		match eyes:
			1:
				B.rect(img, ex + ox, ey - 1, 3, 1, _mud[0])
			2:
				B.px(img, ex + ox, ey - 2, B.INK)
				B.px(img, ex + ox + 1, ey - 1, v[2])
				B.px(img, ex + ox + 2, ey - 2, B.INK)
			_:
				B.rect(img, ex + ox, ey - 2, 2, 2, v[3] if hot else v[2])
				B.px(img, ex + ox + 1, ey - 1, B.INK)
	var open: int = 2 + roundi(strike * 3.0) + (1 if hurt > 0.7 else 0)
	B.rect(img, ex - 4, ey + 2, 9, open, Color("#182414"))
	B.rect(img, ex - 3, ey + 2, 7, maxi(1, open - 1), v[1 if not hot else 2])
	for tx: int in [ex - 3, ex, ex + 3]:
		B.px(img, tx, ey + 2, v[3])

	B.outline(img)
	if dead:
		return img
	if wind + strike > 0.3:
		_arc(img, bulb + Vector2(-3.0, -2.0), Vector2(cx - 8.5 + sw, back_y - 9.0), roundi(t * 10.0), v[3])
		_arc(img, bulb + Vector2(3.0, -2.0), Vector2(cx + 8.0 + sw, back_y - 8.5), roundi(t * 10.0) + 2, v[2])
	elif fposmod(t * 2.0, 1.0) < 0.5:
		B.px(img, roundi(bulb.x) - 4, roundi(bulb.y) - 3, v[3])
		B.px(img, roundi(bulb.x) + 4, roundi(bulb.y) - 2, v[2])
	return img


## Dron: bombilla gigante de ciénaga con casquillo de cobre patinado, pararrayos y cables sueltos.
static func _bog_bulb(p: Dictionary) -> Image:
	var img: Image = B.canvas(38, 38)
	var v: Array[Color] = _zap(p)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var eyes: int = int(p.get("eyes", 0))
	var wave: float = sin(t * TAU)
	var cx: float = 18.5 + _f(p, "lean") * 0.75 - wind * 1.4 - strike * 1.8 + move * 0.5
	var cy: float = 21.5 + wave * 1.0
	var tilt: float = move * 1.5 + wind * 0.7 - strike * 1.4 - hurt * 1.8

	# Cables pelados y raíces de barro colgando por debajo
	var swing: float = -move * 2.2 + cos(t * TAU) * 0.9 + strike * 2.4 + hurt * 2.0
	for i: int in range(3):
		var ox: float = float(i - 1) * 3.8
		var root := Vector2(cx + ox, cy + 6.0)
		var mid := Vector2(root.x + swing * 0.5 + sin(t * TAU + float(i) * 1.8) * 1.0, root.y + 3.0)
		var tip := Vector2(mid.x + swing * 0.5, minf(34.5, mid.y + 3.0))
		B.line(img, root, mid, _copper[1] if i != 1 else _mud[1])
		B.line(img, mid, tip, _copper[2] if i != 1 else _reed[1])
		if not dead and (i + roundi(t * 8.0)) % 2 == 0:
			B.px(img, roundi(tip.x), roundi(tip.y), v[3])

	# Casquillo superior de cobre patinado y dos antenas pararrayos torcidas
	var cap_c := Vector2(cx + tilt * 0.45, cy - 8.0)
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var base := cap_c + Vector2(fs * 2.5, -2.0)
		var mid := base + Vector2(fs * 3.2, -2.6)
		var tip := mid + Vector2(fs * 2.4, -2.0 + fs * -tilt * 0.25)
		tip.y = maxf(3.0, tip.y)
		B.line(img, base, mid, _copper[2 if side < 0 else 1])
		B.line(img, mid, tip, _patina[2])
		B.disc(img, tip.x, tip.y, 1.3, 1.3, v[3] if wind > 0.3 else _copper[3])
	B.rect(img, roundi(cap_c.x) - 4, roundi(cap_c.y) - 2, 8, 5, _patina[1])
	B.rect(img, roundi(cap_c.x) - 4, roundi(cap_c.y) - 2, 2, 5, _patina[2])
	B.rect(img, roundi(cap_c.x) + 2, roundi(cap_c.y) - 2, 2, 5, _patina[0])
	B.rect(img, roundi(cap_c.x) - 5, roundi(cap_c.y) + 1, 10, 2, _copper[2])
	B.rect(img, roundi(cap_c.x) + 2, roundi(cap_c.y) + 1, 3, 2, _copper[0])

	# Aletas de juncos pegadas a los costados de la bombilla
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var rx: float = cx + fs * 7.8
		B.line(img, Vector2(rx, cy + 3.0), Vector2(rx + fs * 3.0, cy - 4.0 + fs * -tilt * 0.4), _reed[2 if side < 0 else 1], 2)
		B.px(img, roundi(rx + fs * 3.0), roundi(cy - 4.5), _bark[2])

	# Ampolla de vidrio de la bombilla (forma de pera luminosa)
	var swell: float = wind * 0.6 - strike * 0.4
	B.blob(img, cx, cy + 0.8, 7.2 + swell, 6.8 + swell * 0.5, v, 0.15 if wind + strike > 0.4 else 0.0)
	B.blob(img, cx, cy - 4.0, 4.4, 2.8, v)
	# Costras de barro y musgo en el borde inferior de la bombilla
	B.blob(img, cx - 2.0, cy + 5.2, 5.2, 2.2, _mud)
	B.px(img, roundi(cx) - 4, roundi(cy) + 4, _reed[2])
	B.px(img, roundi(cx) + 3, roundi(cy) + 5, _reed[1])
	# Reflejo del vidrio arriba a la izquierda
	B.line(img, Vector2(cx - 4.5, cy - 2.5), Vector2(cx - 3.0, cy - 4.5), v[3])

	# Filamento-ojo en el centro del vidrio
	var lx: float = cx + 0.8 + tilt * 0.4
	var ly: float = cy + 0.2
	B.disc(img, lx, ly, 3.3, 3.1, Color("#1c2e14") if not dead else Color("#1c2218"))
	var pupil := Vector2(lx + 0.4 + move * 0.4, ly)
	match eyes:
		1:
			B.rect(img, roundi(lx) - 3, roundi(ly), 6, 1, v[1])
		2:
			B.line(img, pupil + Vector2(-2.0, -2.0), pupil + Vector2(1.0, 1.0), v[3] if not dead else Color("#c85058"))
			B.line(img, pupil + Vector2(-2.0, 1.0), pupil + Vector2(1.0, -2.0), v[3] if not dead else Color("#c85058"))
		_:
			# Filamento en zigzag brillante
			B.line(img, Vector2(lx - 2.0, ly + 1.5), Vector2(lx - 0.5, ly - 1.5), v[2])
			B.line(img, Vector2(lx - 0.5, ly - 1.5), Vector2(lx + 1.0, ly + 1.5), v[2])
			B.line(img, Vector2(lx + 1.0, ly + 1.5), Vector2(lx + 2.2, ly - 1.2), v[2])
			B.disc(img, pupil.x, pupil.y, 1.3 + wind * 0.7, 1.3 + wind * 0.7, v[3])

	B.outline(img)
	if dead:
		return img

	# Chispas eléctricas verde lima entre las antenas y al disparar
	if fposmod(t * 2.0, 1.0) < 0.65 or wind > 0.0:
		_arc(img, cap_c + Vector2(-7.5, -6.2), cap_c + Vector2(7.5, -6.2), roundi(t * 12.0), v[3])
	if wind > 0.0:
		for side: int in [-1, 1]:
			_arc(img, cap_c + Vector2(float(side) * 7.5, -5.8), Vector2(lx, ly - 2.0), roundi(t * 15.0) + side, v[2])
	elif strike > 0.1:
		var m := Vector2(cx + 8.5, cy)
		var r: float = 1.6 + strike * 3.8
		for i: int in range(4):
			var d := Vector2.from_angle(lerpf(-0.9, 0.9, float(i) / 3.0))
			_arc(img, m, m + d * r, i + roundi(t * 10.0), v[3] if i % 2 == 0 else v[2])
		B.disc(img, m.x + 0.5, m.y, 1.1 + strike * 0.8, 1.1 + strike * 0.8, v[3])
	return img


## Acólito: junquero voltaico con manto de barro y musgo, tocado de juncos y bombilla flotante.
static func _reed_shaman(p: Dictionary) -> Image:
	var img: Image = B.canvas(36, 40)
	var v: Array[Color] = _zap(p)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var eyes: int = int(p.get("eyes", 0))
	var wave: float = sin(t * TAU)
	var bob: float = wave * 0.9 - strike * 1.4 + wind * 0.8
	var lean: float = _f(p, "lean") * 0.75 + move * 1.4 - wind * 1.2 + strike * 1.8
	var cx: float = 17.5
	var g: float = 36.0 + bob
	var sway: float = -move * 2.4 + cos(t * TAU) * 1.0 + hurt * 2.2 - strike * 2.4
	var rows: int = 16
	var top := Vector2(cx, g - float(rows))
	var sh := Vector2(cx + lean, top.y + 1.6)

	# Pequeña bombilla-luciérnaga orbitando
	var orbit: float = t * TAU + 0.5
	var orb := Vector2(cx + cos(orbit) * 11.5, g - 14.0 + sin(orbit) * 3.2)
	var calm: bool = wind + strike + hurt <= 0.0 and not dead
	if calm and sin(orbit) < 0.0:
		_mini_bulb(img, orb, v)

	# Túnica de barro y juncos trenzados, con bajo empapado y deshilachado
	for i: int in range(rows):
		var u: float = float(i) / float(rows - 1)
		var y: int = roundi(top.y + float(i))
		var mid: float = top.x + lean * (1.0 - u) + sway * u * u
		var half: float = lerpf(3.8, 7.6 + wind * 0.5, u)
		var x0: int = roundi(mid - half)
		var x1: int = roundi(mid + half) - 1
		for x: int in range(x0, x1 + 1):
			var rag: float = sin(float(x) * 2.1 + t * TAU * 2.0) * 1.3
			if float(i) > float(rows) - 1.8 + rag:
				continue
			var strip: int = posmod(roundi(float(x) - mid), 3)
			var c: Color = _mud[1]
			if x >= x1 - 1:
				c = _mud[0]
			elif strip == 0 and u > 0.2:
				c = _reed[2 if x < mid else 1]
			elif x <= x0 + 1:
				c = _mud[2]
			if float(i) > float(rows) - 3.0 + rag:
				c = _mud[0] if x > mid else _patina[0]
			B.px(img, x, y, c)
		if i > 2 and i < rows - 2:
			B.px(img, roundi(mid + 0.5), y, _copper[2] if i % 3 != 0 else _mud[0])

	# Brazos envueltos en cobre patinado y juncos
	var hl: Vector2 = (sh + Vector2(-4.5, 6.0 + wave * 0.6)).lerp(sh + Vector2(-2.0, -0.5), wind).lerp(sh + Vector2(4.0, 1.5), strike) + Vector2(-2.5, -3.5) * hurt
	var hr: Vector2 = (sh + Vector2(5.5, 5.5 - wave * 0.6)).lerp(sh + Vector2(6.5, -2.5), wind).lerp(sh + Vector2(9.5, 0.5), strike) + Vector2(2.5, -4.0) * hurt
	for a: Array in [[sh + Vector2(-3.5, 0.5), hl, 0], [sh + Vector2(3.5, 0.5), hr, 1]]:
		var to: Vector2 = a[1]
		B.line(img, a[0] as Vector2, to, _mud[int(a[2]) + 1], 2)
		B.rect(img, roundi(to.x) - 1, roundi(to.y) - 1, 3, 3, _patina[1])
		B.rect(img, roundi(to.x) - 1, roundi(to.y) + 1, 3, 1, _copper[2])
		B.rect(img, roundi(to.x), roundi(to.y) - 1, 2, 2, v[2])

	# Hombros de musgo y corona de juncos erizados (silueta propia, nada de seta)
	B.blob(img, sh.x, sh.y, 5.8, 2.6, _reed)
	var hd := Vector2(sh.x + 0.4 - hurt * 0.8, sh.y - 5.0 + hurt * 0.6)
	var sw: float = sway * 0.35
	_cattail(img, hd + Vector2(-4.0, -1.0), hd + Vector2(-7.5 + sw, -9.0), wind > 0.4, v)
	_cattail(img, hd + Vector2(3.5, -1.5), hd + Vector2(6.8 + sw, -8.5), wind > 0.4, v)
	_cattail(img, hd + Vector2(-0.5, -3.5), hd + Vector2(-1.5 + sw, -10.5), true if not dead else false, v)

	# Capucha picuda de juncos y barro con máscara oscura y ojos lima
	B.blob(img, hd.x, hd.y, 4.8, 4.8, _mud)
	B.line(img, hd + Vector2(-4.0, -1.0), hd + Vector2(0.0, -6.0), _reed[2], 2)
	B.line(img, hd + Vector2(4.0, -1.0), hd + Vector2(0.0, -6.0), _reed[1], 2)
	B.disc(img, hd.x + 0.6, hd.y + 0.8, 3.1, 3.2, Color("#0e1a12"))
	var ex: int = roundi(hd.x) - 1
	var ey: int = roundi(hd.y)
	match eyes:
		1:
			B.rect(img, ex, ey + 1, 4, 1, v[0])
		2:
			B.px(img, ex, ey, v[3])
			B.px(img, ex + 3, ey + 1, v[3])
		_:
			var ec: Color = v[3] if wind + strike > 0.4 else v[2]
			B.rect(img, ex, ey, 1, 2, ec)
			B.rect(img, ex + 3, ey, 1, 2, ec)
			B.px(img, ex, ey, v[3])
			B.px(img, ex + 3, ey, v[3])

	if calm and sin(orbit) >= 0.0:
		_mini_bulb(img, orb, v)
	B.outline(img)

	if dead:
		return img
	if wind > 0.0:
		var o: Vector2 = hr + Vector2(1.0, -3.8)
		B.disc(img, o.x, o.y, 1.2 + wind * 2.1, 1.2 + wind * 2.1, v[1])
		B.disc(img, o.x, o.y, 0.5 + wind * 1.0, 0.5 + wind * 1.0, v[3])
		for i: int in range(5):
			var a: float = float(i) * TAU / 5.0 + t * 9.0
			var r: float = 6.5 - wind * 2.8
			B.line(img, o + Vector2(cos(a), sin(a)) * (r * 0.5), o + Vector2(cos(a), sin(a)) * r, v[2])
	elif strike > 0.1:
		var o: Vector2 = hr + Vector2(1.5, 0.0)
		var r: float = 2.2 + (1.0 - strike) * 4.2
		for i: int in range(6):
			var a: float = float(i) * TAU / 6.0
			_arc(img, o, o + Vector2(cos(a), sin(a)) * r, i + roundi(t * 8.0), v[3] if i % 2 == 0 else v[2])
	return img


static func _mini_bulb(img: Image, at: Vector2, v: Array[Color]) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	B.px(img, x, y - 2, _copper[2])
	B.rect(img, x - 1, y - 1, 3, 3, v[1])
	B.px(img, x, y, v[3])


static func _shot(id: String) -> Image:
	var size: Vector2i = SHOTS[id]
	var img: Image = B.canvas(size.x, size.y)
	if id == "proj_marsh_orb":
		B.disc(img, 6.0, 6.0, 4.0, 4.0, _volt[0])
		B.disc(img, 6.0, 6.0, 3.0, 3.0, _volt[2])
		B.disc(img, 5.6, 5.6, 1.7, 1.7, _volt[3])
		B.px(img, 2, 3, _volt[2])
		B.px(img, 9, 8, _volt[2])
	else:
		# Rayo verde lima en zigzag
		B.line(img, Vector2(2.0, 5.0), Vector2(5.0, 3.0), _volt[1], 2)
		B.line(img, Vector2(5.0, 3.0), Vector2(8.0, 6.0), _volt[2], 2)
		B.line(img, Vector2(8.0, 6.0), Vector2(11.0, 4.0), _volt[3], 2)
		B.px(img, 12, 4, _volt[3])
	B.outline(img)
	return img
