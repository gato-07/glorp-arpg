class_name FoeSpore
extends RefCounted
## Enemigos del Páramo de Esporas: hongos, musgo, raíces y esporas luminosas.
## Posturas `p` iguales a MinionArt (void_acolyte y coil_drone).

const B := preload("res://src/render/pixel_brush.gd")

const SPRITES: Dictionary = {
	"void_acolyte_spore": Vector2i(36, 40),
	"coil_drone_spore": Vector2i(36, 36),
}
const NAMES: Dictionary = {
	"void_acolyte_spore": "Micelita del Páramo",
	"coil_drone_spore": "Esporón Flotante",
}
const RAISE: Dictionary = {
	"void_acolyte_spore": 4.0,
	"coil_drone_spore": 3.0,
}
const SHOTS: Dictionary = {
	"proj_spore": Vector2i(12, 12),
	"proj_pollen": Vector2i(14, 10),
}
const STYLE: Dictionary = {
	"tone": Color("#b8f04a"),
	"tell": Color("#dcff7a"),
	"charge": Color(1.3, 2.0, 0.75),
	"champion": Color(0.90, 1.06, 0.90),
	"guardian": Color(0.96, 1.02, 0.86),
	"shots": {"proj_void": "proj_spore", "proj_tech": "proj_pollen"},
}

static var _moss: Array[Color] = [Color("#1c3832"), Color("#2f6350"), Color("#56966e"), Color("#92d49a")]
static var _cap: Array[Color] = [Color("#6e2e16"), Color("#b8541c"), Color("#e8842e"), Color("#ffc458")]
static var _gill: Array[Color] = [Color("#4e3e34"), Color("#846e58"), Color("#ba9f7e"), Color("#ecd8b4")]
static var _wood: Array[Color] = [Color("#36251d"), Color("#604330"), Color("#8f6848"), Color("#c49a70")]
static var _spore: Array[Color] = [Color("#547e1c"), Color("#98cc30"), Color("#d6f560"), Color("#f8ffc8")]
static var _dull: Array[Color] = [Color("#3a4636"), Color("#5c6c52"), Color("#829274"), Color("#a6b498")]
static var _brass: Array[Color] = [Color("#4b3e22"), Color("#826c34"), Color("#b89c4e"), Color("#e6d084")]


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_spore", "proj_pollen":
			return _shot(id)
		"void_acolyte_spore":
			return _mycelite(p)
		"coil_drone_spore":
			return _puffball(p)
	return _mycelite(p)


static func _f(p: Dictionary, k: String) -> float:
	return float(p.get(k, 0.0))


static func _glow(p: Dictionary) -> Array[Color]:
	return _dull if _f(p, "dying") > 0.0 else _spore


static func _mote(img: Image, at: Vector2, c: Color, core: Color) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	B.rect(img, x - 1, y, 3, 1, c)
	B.rect(img, x, y - 1, 1, 3, c)
	B.px(img, x, y, core)


## Acólito fúngico: hábito de musgo y raíces coronado por un gran sombrero de seta con láminas.
static func _mycelite(p: Dictionary) -> Image:
	var img: Image = B.canvas(36, 40)
	var sp: Array[Color] = _glow(p)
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
	var g: float = 35.0 + bob
	var sway: float = -move * 2.4 + cos(t * TAU) * 1.0 + hurt * 2.2 - strike * 2.4
	var rows: int = 15
	var top := Vector2(cx, g - float(rows))
	var sh := Vector2(cx + lean, top.y + 1.6)

	# Espora orbitando alrededor
	var orbit: float = t * TAU + 0.5
	var orb := Vector2(cx + cos(orbit) * 11.5, g - 13.0 + sin(orbit) * 3.2)
	var calm: bool = wind + strike + hurt <= 0.0 and not dead
	if calm and sin(orbit) < 0.0:
		_mote(img, orb, sp[1], sp[3])

	# Raíces colgando por debajo del hábito
	for side: int in [-4, -1, 2, 5]:
		var rx0: float = cx + sway * 0.8 + float(side)
		var ry0: float = g - 3.5
		var rx1: float = rx0 + sway * 0.35 + sin(t * TAU + float(side)) * 0.9
		var ry1: float = minf(36.5, ry0 + 3.0 + float(absi(side) % 2))
		B.line(img, Vector2(rx0, ry0), Vector2(rx1, ry1), _wood[1 if side < 1 else 0])
		B.px(img, roundi(rx1), roundi(ry1), _wood[2])

	# Túnica de musgo con jirones y vetas de micelio
	var mids := PackedFloat32Array()
	for i: int in range(rows):
		var v: float = float(i) / float(rows - 1)
		var y: int = roundi(top.y + float(i))
		var mid: float = top.x + lean * (1.0 - v) + sway * v * v
		mids.append(mid)
		var half: float = lerpf(3.8, 7.4 + wind * 0.5, v)
		var x0: int = roundi(mid - half)
		var x1: int = roundi(mid + half) - 1
		for x: int in range(x0, x1 + 1):
			var rag: float = sin(float(x) * 1.9 + t * TAU * 2.0) * 1.2
			if float(i) > float(rows) - 1.8 + rag:
				continue
			var fold: int = posmod(roundi(float(x) - mid), 4)
			var c: Color = _moss[1]
			if x >= x1 - 1 or (fold == 3 and v > 0.25):
				c = _moss[0]
			elif x <= x0 + 1 or (fold == 1 and v > 0.3 and x < mid):
				c = _moss[2]
			if float(i) > float(rows) - 3.0 + rag:
				c = _wood[1] if x > mid else _moss[0]
			B.px(img, x, y, c)
		# Cordón central de micelio
		if i > 2 and i < rows - 2:
			B.px(img, roundi(mid + 0.5), y, _gill[2] if i % 3 != 0 else _moss[0])
			if i % 4 == 1:
				B.px(img, roundi(mid - 2.5), y, sp[2] if wind > 0.4 else _moss[3])

	# Mangas de musgo y manos de raíz
	var hl: Vector2 = (sh + Vector2(-4.0, 6.0 + wave * 0.6)).lerp(sh + Vector2(-2.0, -0.5), wind).lerp(sh + Vector2(4.0, 1.5), strike) + Vector2(-2.5, -3.5) * hurt
	var hr: Vector2 = (sh + Vector2(5.0, 5.5 - wave * 0.6)).lerp(sh + Vector2(6.5, -2.5), wind).lerp(sh + Vector2(9.5, 0.5), strike) + Vector2(2.5, -4.0) * hurt
	for a: Array in [[sh + Vector2(-3.5, 0.5), hl, 0], [sh + Vector2(3.5, 0.5), hr, 1]]:
		var to: Vector2 = a[1]
		B.line(img, a[0] as Vector2, to, _moss[int(a[2]) + 1], 2)
		B.rect(img, roundi(to.x) - 1, roundi(to.y) - 1, 3, 3, _wood[1])
		B.rect(img, roundi(to.x), roundi(to.y) - 1, 2, 2, sp[2] if wind + strike > 0.3 else _gill[2])

	# Cuello de micelio y sombra bajo el sombrero
	B.blob(img, sh.x, sh.y + 0.2, 5.4, 2.5, _moss)
	var hd := Vector2(sh.x + 0.4 - hurt * 0.8, sh.y - 4.4 + hurt * 0.6)
	B.blob(img, hd.x, hd.y + 1.0, 3.8, 3.6, _gill)
	B.disc(img, hd.x + 0.6, hd.y + 1.3, 3.3, 2.8, Color("#0f1a16"))

	# Ojos luminosos bajo las láminas
	var ex: int = roundi(hd.x) - 1
	var ey: int = roundi(hd.y) + 1
	match eyes:
		1:
			B.rect(img, ex, ey + 1, 4, 1, sp[0])
		2:
			B.px(img, ex, ey, sp[3])
			B.px(img, ex + 3, ey + 1, sp[3])
		_:
			var hot: Color = sp[3] if wind + strike > 0.4 else sp[2]
			B.rect(img, ex, ey, 1, 2, hot)
			B.rect(img, ex + 3, ey, 1, 2, hot)
			B.px(img, ex, ey, Color.WHITE if not dead else sp[3])
			B.px(img, ex + 3, ey, Color.WHITE if not dead else sp[3])

	# Gran sombrero de seta asimétrico (silueta fúngica inconfundible)
	var cap_tilt: float = -strike * 1.4 + wind * 0.8 - hurt * 1.2 + sway * 0.25
	var cap_c := Vector2(hd.x - 0.6 + cap_tilt, hd.y - 3.6 + wind * 0.5 - strike * 0.6)
	# Láminas inferiores
	B.blob(img, cap_c.x + 0.5, cap_c.y + 2.8, 8.6, 2.4, _gill)
	for gx: int in [-6, -3, 0, 3, 6]:
		B.px(img, roundi(cap_c.x) + gx, roundi(cap_c.y) + 4, _gill[0])
	# Cúpula del sombrero, con punta ligeramente ladeada
	B.blob(img, cap_c.x, cap_c.y, 9.6, 4.6, _cap)
	B.blob(img, cap_c.x - 1.5, cap_c.y - 2.6, 5.2, 3.0, _cap, 0.12)
	# Honguito secundario brotando del borde izquierdo
	B.blob(img, cap_c.x - 6.8, cap_c.y - 1.6, 2.4, 1.8, _cap, 0.18)
	B.px(img, roundi(cap_c.x) - 7, roundi(cap_c.y) - 2, sp[3])
	# Lunares bioluminiscentes sobre el sombrero
	var lit: bool = wind > 0.5 or strike > 0.25
	for s: Vector3 in [Vector3(-4.2, -1.6, 1.5), Vector3(1.2, -2.4, 1.6), Vector3(5.4, -0.4, 1.2), Vector3(-1.4, 0.8, 1.1)]:
		B.disc(img, cap_c.x + s.x, cap_c.y + s.y, s.z, s.z * 0.85, sp[3] if lit else sp[2])
		B.px(img, roundi(cap_c.x + s.x - 0.5), roundi(cap_c.y + s.y - 0.5), sp[3])

	if calm and sin(orbit) >= 0.0:
		_mote(img, orb, sp[1], sp[3])
	B.outline(img)

	if dead:
		return img
	# Conjuro de esporas
	if wind > 0.0:
		var o: Vector2 = hr + Vector2(1.0, -3.5)
		B.disc(img, o.x, o.y, 1.2 + wind * 2.0, 1.2 + wind * 2.0, sp[1])
		B.disc(img, o.x, o.y, 0.5 + wind * 1.0, 0.5 + wind * 1.0, sp[3])
		for i: int in range(6):
			var a: float = float(i) * TAU / 6.0 + t * 8.0
			var r: float = 6.5 - wind * 3.0
			B.px(img, roundi(o.x + cos(a) * r), roundi(o.y + sin(a) * r), sp[2 if i % 2 == 0 else 3])
	elif strike > 0.1:
		var o: Vector2 = hr + Vector2(1.5, 0.0)
		var r: float = 2.0 + (1.0 - strike) * 4.2
		for i: int in range(10):
			var a: float = float(i) * TAU / 10.0
			B.px(img, roundi(o.x + cos(a) * r), roundi(o.y + sin(a) * r), sp[3] if i % 2 == 0 else sp[1])
	return img


## Dron fúngico: globo-seta medusa con sombrero abombado, respiraderos laterales y tentáculos de micelio.
static func _puffball(p: Dictionary) -> Image:
	var img: Image = B.canvas(36, 36)
	var sp: Array[Color] = _glow(p)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var eyes: int = int(p.get("eyes", 0))
	var pulse: float = sin(t * TAU)
	var cx: float = 17.5 + _f(p, "lean") * 0.75 - wind * 1.3 - strike * 1.8 + move * 0.5
	var cy: float = 19.5 + pulse * 1.2
	var tilt: float = move * 1.5 + wind * 0.7 - strike * 1.4 - hurt * 1.8

	# Tentáculos de micelio colgando por debajo (reemplazan las garras metálicas)
	var swing: float = -move * 2.2 + cos(t * TAU) * 1.0 + strike * 2.2 + hurt * 2.0
	for i: int in range(3):
		var ox: float = float(i - 1) * 4.2
		var root := Vector2(cx + ox, cy + 4.8)
		var mid := Vector2(root.x + swing * 0.55 + sin(t * TAU + float(i) * 2.0) * 1.0, root.y + 3.6)
		var tip := Vector2(mid.x + swing * 0.5 - float(i - 1) * (0.6 + wind * 0.8), minf(33.0, mid.y + 3.8))
		B.line(img, root, mid, _gill[1 if i != 1 else 2], 2)
		B.line(img, mid, tip, _moss[2 if i == 1 else 1])
		B.px(img, roundi(tip.x), roundi(tip.y), sp[2])

	# Corona de setitas y pétalos fúngicos que aletean encima (en lugar de hélice)
	var crown := Vector2(cx + tilt * 0.5, cy - 7.8)
	var flap: float = absf(cos(t * TAU * 2.0 + 0.2)) * (0.25 if dead else 1.0)
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var petal := crown + Vector2(fs * (4.4 + flap * 3.0), -1.2 - flap * 1.4 - fs * tilt * 0.25)
		B.line(img, crown + Vector2(fs * 1.5, 0.5), petal, _moss[2 if side < 0 else 1], 2)
		B.blob(img, petal.x, petal.y, 2.2, 1.5, _cap, 0.15 if side < 0 else 0.0)
		B.px(img, roundi(petal.x), roundi(petal.y), sp[3] if flap > 0.5 else sp[2])
	B.blob(img, crown.x, crown.y - 1.4, 2.8, 2.2, _cap, 0.18)
	B.px(img, roundi(crown.x), roundi(crown.y) - 2, sp[3])

	# Respiraderos fúngicos a los lados (toberas de esporas)
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var pod := Vector2(cx + fs * 7.8, cy - 0.5 + fs * -tilt * 0.45)
		B.blob(img, pod.x, pod.y, 3.0, 2.6, _moss)
		B.disc(img, pod.x + fs * 0.8, pod.y, 1.4, 1.4, _wood[0])
		B.px(img, roundi(pod.x + fs), roundi(pod.y), sp[3] if wind > 0.4 else sp[2])

	# Cuerpo principal: saco de esporas verde musgo con sombrero acanalado encima
	var swell: float = wind * 0.9 - strike * 0.6 + pulse * 0.25
	B.blob(img, cx, cy + 1.0, 6.4 + swell, 5.4 - swell * 0.3, _moss)
	B.blob(img, cx, cy - 3.6, 8.2 + swell * 0.5, 4.4, _cap)
	# Faldón de láminas entre el sombrero y el cuerpo
	B.rect(img, roundi(cx) - 6, roundi(cy) - 1, 12, 2, _gill[2])
	for gx: int in range(-5, 6, 2):
		B.px(img, roundi(cx) + gx, roundi(cy), _gill[0])
	# Manchas luminosas en la cúpula
	for s: Vector2 in [Vector2(-4.0, -4.6), Vector2(1.4, -5.6), Vector2(4.6, -3.6)]:
		B.disc(img, cx + s.x, cy + s.y, 1.3, 1.1, sp[3] if wind + strike > 0.4 else sp[2])

	# Ojo central enmarcado en bronce musgoso
	var lx: float = cx + 1.0 + tilt * 0.45
	var ly: float = cy + 2.2
	B.disc(img, lx, ly, 3.6, 3.2, _brass[0])
	B.disc(img, lx, ly, 2.7, 2.4, _moss[0] if dead else Color("#18361c").lerp(sp[2], wind * 0.35))
	var pupil := Vector2(lx + 0.5 + move * 0.4, ly)
	match eyes:
		1:
			B.rect(img, roundi(lx) - 3, roundi(ly) - 2, 6, 4, _moss[1])
			B.rect(img, roundi(lx) - 3, roundi(ly) + 1, 6, 1, _moss[0])
		2:
			B.line(img, pupil + Vector2(-2.0, -1.5), pupil + Vector2(1.0, 1.5), sp[2] if not dead else Color("#c85058"))
			B.line(img, pupil + Vector2(-2.0, 1.5), pupil + Vector2(1.0, -1.5), sp[2] if not dead else Color("#c85058"))
		_:
			B.disc(img, pupil.x, pupil.y, 1.4 + wind * 0.7, 1.3 + wind * 0.6, sp[2])
			B.rect(img, roundi(pupil.x) - 1, roundi(pupil.y) - 1, 1 + roundi(wind), 1 + roundi(wind), sp[3])
			if wind > 0.0:
				B.line(img, Vector2(lx - 2.6, ly - 2.6), Vector2(lx + 2.4, ly - 1.6), _brass[2])
	B.outline(img)

	if dead:
		return img
	# Esporas que flotan alrededor
	for i: int in range(3):
		var a: float = t * TAU + float(i) * TAU / 3.0
		B.px(img, roundi(cx + cos(a) * 11.0), roundi(cy + sin(a) * 7.5), sp[2 if i % 2 == 0 else 3])
	if wind > 0.0:
		for side: int in [-1, 1]:
			var from := Vector2(cx + float(side) * 9.0, cy - 1.5)
			var mid := Vector2(cx + float(side) * 5.0, cy - 5.5 + fposmod(t * 17.0, 2.5))
			B.line(img, from, mid, sp[2])
			B.px(img, roundi(mid.x), roundi(mid.y), sp[3])
	elif strike > 0.1:
		var m := Vector2(cx + 8.0, cy + 1.5)
		var r: float = 1.5 + strike * 3.2
		for d: Vector2 in [Vector2(1.0, 0.0), Vector2(0.7, 0.7), Vector2(0.7, -0.7), Vector2(0.2, 1.0), Vector2(0.2, -1.0)]:
			B.line(img, m, m + d * r, sp[2])
		B.disc(img, m.x + 0.5, m.y, 1.1 + strike * 0.8, 1.1 + strike * 0.8, sp[3])
	return img


static func _shot(id: String) -> Image:
	var size: Vector2i = SHOTS[id]
	var img: Image = B.canvas(size.x, size.y)
	if id == "proj_spore":
		B.disc(img, 6.0, 6.0, 4.2, 4.2, _spore[0])
		B.disc(img, 6.0, 6.0, 3.2, 3.2, _spore[1])
		B.disc(img, 5.6, 5.6, 2.0, 2.0, _spore[3])
		for q: Vector2i in [Vector2i(2, 5), Vector2i(9, 4), Vector2i(6, 9)]:
			B.px(img, q.x, q.y, _spore[2])
	else:
		# Nube de polen impulsada hacia delante
		B.disc(img, 5.0, 5.0, 3.2, 2.0, _spore[0])
		B.disc(img, 8.6, 5.0, 3.4, 2.8, _spore[1])
		B.disc(img, 9.4, 4.8, 2.2, 1.8, _spore[2])
		B.disc(img, 10.0, 4.6, 1.2, 1.0, _spore[3])
		B.px(img, 2, 4, _spore[2])
		B.px(img, 3, 6, _spore[1])
	B.outline(img)
	return img
