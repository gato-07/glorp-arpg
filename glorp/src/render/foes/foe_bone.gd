class_name FoeBone
extends RefCounted
## Enemigos del Osario Mecánico (bone_clockwork): hueso marfil, engranajes de latón y brasas
## cálidas de cuerda. Hacen familia con bone_sentinel y boss_bonewright sin repetirlos.

const B := preload("res://src/render/pixel_brush.gd")

const SPRITES: Dictionary = {
	"void_acolyte_bone": Vector2i(36, 38),
	"coil_drone_bone": Vector2i(36, 32),
	"volt_leech_bone": Vector2i(40, 36),
}
const NAMES: Dictionary = {
	"void_acolyte_bone": "Diácono de Cuerda",
	"coil_drone_bone": "Cráneo de Cuerda",
	"volt_leech_bone": "Espinazo de Muelle",
}
const RAISE: Dictionary = {
	"void_acolyte_bone": 2.0,
	"coil_drone_bone": 2.0,
	"volt_leech_bone": 1.0,
}
const SHOTS: Dictionary = {
	"proj_bone_ember": Vector2i(12, 12),
	"proj_bone_cog": Vector2i(14, 12),
}
const STYLE: Dictionary = {
	"tone": Color("#ffb840"),
	"tell": Color("#ffe278"),
	"charge": Color(2.0, 1.45, 0.72),
	"champion": Color(1.0, 0.96, 0.88),
	"guardian": Color(1.0, 0.92, 0.80),
	"shots": {"proj_void": "proj_bone_ember", "proj_tech": "proj_bone_cog"},
}

static var _bone: Array[Color] = [Color("#6e5a50"), Color("#b09a80"), Color("#e2d2ae"), Color("#fff6dc")]
static var _brass: Array[Color] = [Color("#5e3a1e"), Color("#a06a2a"), Color("#dca646"), Color("#ffe69a")]
static var _coat: Array[Color] = [Color("#1c1626"), Color("#33263e"), Color("#523a58"), Color("#7c5a7c")]
static var _steel: Array[Color] = [Color("#282630"), Color("#4e4c5a"), Color("#828090"), Color("#c0bed0")]
static var _amber: Array[Color] = [Color("#9e3e12"), Color("#e87c24"), Color("#ffb840"), Color("#fff4c4")]
static var _cold: Array[Color] = [Color("#3c2e28"), Color("#5a4a40"), Color("#7c6a5c"), Color("#a69482")]


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_bone_ember", "proj_bone_cog":
			return _shot(id)
		"void_acolyte_bone":
			return _acolyte(p)
		"coil_drone_bone":
			return _drone(p)
		"volt_leech_bone":
			return _leech(p)
	return _acolyte(p)


static func _f(p: Dictionary, k: String, def: float = 0.0) -> float:
	return float(p.get(k, def))


static func _clamp_px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 1 and y >= 1 and x < img.get_width() - 1 and y < img.get_height() - 1:
		img.set_pixel(x, y, c)


static func _ember_pal(dead: bool) -> Array[Color]:
	return _cold if dead else _amber


# Rueda dentada pequeña para halos, alas y satélites.
static func _mini_gear(img: Image, at: Vector2, r: float, spin: float, teeth: int, hot: Array[Color], lit: bool) -> void:
	for i: int in range(teeth):
		var a: float = spin + TAU * float(i) / float(teeth)
		var tip: Vector2 = at + Vector2(cos(a), sin(a)) * (r + 1.4)
		B.line(img, at + Vector2(cos(a), sin(a)) * (r * 0.65), tip, _brass[2 if i % 2 == 0 else 1])
	B.blob(img, at.x, at.y, r, r, _brass, 0.1)
	B.disc(img, at.x, at.y, maxf(0.8, r * 0.45), maxf(0.8, r * 0.45), hot[2] if lit else _brass[0])
	if lit:
		_clamp_px(img, roundi(at.x), roundi(at.y), hot[3])


## Diácono de Cuerda (36x38, base en y=35). Levita con estola de relojero, péndulo bajo el
## hábito, cráneo con halo dentado giratorio y llave de cuerda en la mano.
static func _acolyte(p: Dictionary) -> Image:
	var img: Image = B.canvas(36, 38)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var eyes: int = int(p.get("eyes", 0))
	var dead: bool = _f(p, "dying") > 0.0
	var hot: Array[Color] = _ember_pal(dead)
	var wave: float = sin(t * TAU)
	var bob: float = wave * 0.9 - strike * 1.4 + wind * 0.8
	var lean: float = _f(p, "lean") + move * 1.4 - wind * 1.0 + strike * 1.8
	var cx: float = 16.5
	var sway: float = -move * 2.5 + cos(t * TAU) * 1.0 + hurt * 2.4 - strike * 2.2
	var g: float = 33.5 + bob
	var top := Vector2(cx, g - 15.0)
	var sh := Vector2(cx + lean, g - 13.4)

	# Engranaje satélite que lo rodea en reposo
	var orb_a: float = t * TAU + 0.5
	var orb := Vector2(cx + cos(orb_a) * 11.5, g - 13.0 + sin(orb_a) * 3.4)
	var calm: bool = wind + strike + hurt <= 0.0 and not dead
	if calm and sin(orb_a) < 0.0:
		_mini_gear(img, orb, 2.0, t * TAU * 2.0, 6, hot, true)

	# Péndulo de latón colgando bajo la estola
	var pend := Vector2(cx + sway * 0.9 + sin(t * TAU) * 2.0, minf(33.2, g - 0.8))
	B.line(img, Vector2(cx + lean * 0.3, g - 8.0), pend, _brass[1])
	B.disc(img, pend.x, pend.y, 2.0, 2.0, _brass[2])
	_clamp_px(img, roundi(pend.x), roundi(pend.y), hot[3] if not dead else _brass[0])

	# Hábito oscuro de relojero con estola de hueso y remaches de latón
	for i: int in range(14):
		var v: float = float(i) / 13.0
		var y: int = roundi(top.y + float(i))
		var mid: float = cx + lean * (1.0 - v) + sway * v * v
		var half: float = 3.5 + v * 3.4 + wind * 0.5 * v
		var x0: int = roundi(mid - half)
		var x1: int = roundi(mid + half) - 1
		for x: int in range(x0, x1 + 1):
			var rag: float = sin(float(x) * 1.8 + t * TAU * 2.0) * 1.0
			if float(i) > 11.6 + rag:
				continue
			var c: Color = _coat[1]
			var fold: int = posmod(roundi(float(x) - mid), 4)
			if x >= x1 - 1 or (fold == 3 and v > 0.3):
				c = _coat[0]
			elif x <= x0 + 1 or (fold == 1 and v > 0.35 and x < mid):
				c = _coat[2]
			_clamp_px(img, x, y, c)
		if i > 2 and i < 10:
			_clamp_px(img, roundi(mid), y, _bone[2] if i % 2 == 0 else _brass[2])
			_clamp_px(img, roundi(mid) + 1, y, _bone[1] if i % 2 == 0 else _brass[1])

	# Collarín de costillas y latón en los hombros
	B.blob(img, sh.x, sh.y + 0.2, 6.0, 2.8, _brass, 0.08)
	for rx: int in [-4, -2, 0, 2, 4]:
		B.rect(img, roundi(sh.x) + rx, roundi(sh.y) - 1, 1, 3, _bone[3 if rx < 2 else 2])

	# Brazos de hueso con codos de latón y llave de dar cuerda en la mano derecha
	var hl: Vector2 = (sh + Vector2(-3.5, 6.0 + wave * 0.5)).lerp(sh + Vector2(-2.2, -0.5), wind).lerp(sh + Vector2(3.5, 1.5), strike) + Vector2(-2.5, -3.5) * hurt
	var hr: Vector2 = (sh + Vector2(5.2, 5.5 - wave * 0.5)).lerp(sh + Vector2(6.5, -2.5), wind).lerp(sh + Vector2(8.8, 0.5), strike) + Vector2(2.5, -3.5) * hurt
	for a: Array in [[sh + Vector2(-3.5, 0.5), hl, -1], [sh + Vector2(3.8, 0.5), hr, 1]]:
		var from: Vector2 = a[0]
		var to: Vector2 = a[1]
		var mid_a: Vector2 = (from + to) * 0.5 + Vector2(float(int(a[2])) * 1.4, 0.8)
		B.line(img, from, mid_a, _bone[1], 2)
		B.line(img, mid_a, to, _bone[2], 2)
		_clamp_px(img, roundi(mid_a.x), roundi(mid_a.y), _brass[3])
		B.rect(img, roundi(to.x) - 1, roundi(to.y) - 1, 3, 3, _bone[2])
	# Llave de cuerda en la mano derecha
	var key_tip: Vector2 = hr + Vector2(1.8 + strike * 2.0, -4.8 + strike * 3.2)
	key_tip.x = clampf(key_tip.x, 4.0, 30.0)
	key_tip.y = clampf(key_tip.y, 4.0, 30.0)
	B.line(img, hr, key_tip, _brass[2], 1)
	B.disc(img, key_tip.x - 1.2, key_tip.y - 1.0, 1.4, 1.4, _brass[3])
	B.disc(img, key_tip.x + 1.2, key_tip.y - 1.0, 1.4, 1.4, _brass[2])

	# Halo de rueda dentada detrás del cráneo
	var hd := Vector2(sh.x + 0.5 - hurt, sh.y - 5.2 + hurt * 0.8)
	var halo_spin: float = (t + wind * 0.8 + strike * 0.4) * TAU * (0.5 if not dead else 0.0)
	_mini_gear(img, hd + Vector2(-0.5, -1.2), 6.2, halo_spin, 8, hot, wind + strike > 0.35)

	# Contorno oscuro detrás del cráneo para separarlo nítidamente del halo de latón
	B.disc(img, hd.x, hd.y, 5.0, 4.9, B.INK)
	# Cráneo marfil con mitra estrecha de latón y mandíbula articulada
	B.blob(img, hd.x, hd.y, 4.3, 4.2, _bone, 0.14)
	B.rect(img, roundi(hd.x) - 2, roundi(hd.y) + 3 + (1 if hurt > 0.4 or wind > 0.5 else 0), 5, 2, _bone[1])
	B.px(img, roundi(hd.x) - 1, roundi(hd.y) + 3, _bone[3])
	B.px(img, roundi(hd.x) + 1, roundi(hd.y) + 3, _bone[3])
	# Diadema de latón
	B.rect(img, roundi(hd.x) - 4, roundi(hd.y) - 3, 8, 1, _brass[2])
	B.px(img, roundi(hd.x), roundi(hd.y) - 4, _brass[3])
	# Cuencas oculares y brasa interior
	var ex: int = roundi(hd.x) - 2
	var ey: int = roundi(hd.y) - 1
	match eyes:
		1:
			B.rect(img, ex, ey + 1, 5, 1, _bone[0])
		2:
			_clamp_px(img, ex, ey, B.INK)
			_clamp_px(img, ex + 1, ey + 1, hot[2])
			_clamp_px(img, ex + 3, ey + 1, B.INK)
			_clamp_px(img, ex + 4, ey, hot[2])
		_:
			B.rect(img, ex, ey, 2, 2, Color("#1a0f16"))
			B.rect(img, ex + 3, ey, 2, 2, Color("#1a0f16"))
			var eye_c: Color = hot[3] if wind + strike > 0.45 else hot[2]
			_clamp_px(img, ex + 1, ey, eye_c)
			_clamp_px(img, ex + 3, ey, eye_c)

	if calm and sin(orb_a) >= 0.0:
		_mini_gear(img, orb, 2.0, t * TAU * 2.0, 6, hot, true)
	B.outline(img)

	if dead:
		return img
	if wind > 0.0:
		var o: Vector2 = key_tip + Vector2(0.0, -2.0)
		o.x = clampf(o.x, 4.0, 31.0)
		o.y = clampf(o.y, 4.0, 31.0)
		B.disc(img, o.x, o.y, 1.3 + wind * 2.0, 1.3 + wind * 2.0, hot[2])
		B.disc(img, o.x, o.y, 0.5 + wind * 1.0, 0.5 + wind * 1.0, hot[3])
		for i: int in range(5):
			var a: float = float(i) * TAU / 5.0 + t * 9.0
			_clamp_px(img, roundi(o.x + cos(a) * (6.5 - wind * 2.5)), roundi(o.y + sin(a) * (6.5 - wind * 2.5)), hot[3])
	elif strike > 0.1:
		var o := Vector2(minf(hr.x + 2.5, 29.5), hr.y - 1.0)
		var r: float = 2.0 + (1.0 - strike) * 3.6
		for i: int in range(8):
			var a: float = float(i) * TAU / 8.0
			_clamp_px(img, roundi(o.x + cos(a) * r), roundi(o.y + sin(a) * r), hot[3] if i % 2 == 0 else hot[2])
	return img


## Cráneo de Cuerda (36x32). Cráneo marfil en jaula giroscópica de latón, con dos volantes
## dentados laterales, llave de cuerda girando arriba, lupa ocular y mandíbula articulada.
static func _drone(p: Dictionary) -> Image:
	var img: Image = B.canvas(36, 32)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var eyes: int = int(p.get("eyes", 0))
	var dead: bool = _f(p, "dying") > 0.0
	var hot: Array[Color] = _ember_pal(dead)
	var cx: float = 17.5 + _f(p, "lean") - wind * 1.2 - strike * 1.6 + move * 0.5
	var cy: float = 18.2 + sin(t * TAU) * 1.1
	var tilt: float = move * 1.4 + wind * 0.6 - strike * 1.4 - hurt * 1.8

	# Dedos-garra óseos colgando con balanceo
	var swing: float = -move * 2.2 + cos(t * TAU) * 0.9 + strike * 2.4 + hurt * 2.0
	for side: int in [-1, 1]:
		var root := Vector2(cx + float(side) * 3.0, cy + 5.0)
		var mid: Vector2 = root + Vector2(swing * 0.5 + float(side) * 0.8, 2.6)
		var tip: Vector2 = mid + Vector2(swing * 0.4 - float(side) * (1.2 + wind), 2.4)
		B.line(img, root, mid, _bone[1])
		B.line(img, mid, tip, _bone[2])
		_clamp_px(img, roundi(mid.x), roundi(mid.y), _brass[2])

	# Llave de dar cuerda sobre la coronilla: gira ensanchándose y estrechándose
	var top := Vector2(cx + tilt * 0.6, cy - 8.0)
	B.line(img, Vector2(cx, cy - 4.5), top, _brass[1], 2)
	var kw: float = 4.6 * absf(cos(t * TAU * 2.0)) + 1.2
	if dead:
		kw = 2.0
	B.disc(img, top.x - kw * 0.65, top.y - 1.2, maxf(1.2, kw * 0.45), 2.0, _brass[2])
	B.disc(img, top.x + kw * 0.65, top.y - 1.2, maxf(1.2, kw * 0.45), 2.0, _brass[1])
	B.px(img, roundi(top.x), roundi(top.y - 1.0), _brass[3])

	# Dos volantes dentados laterales (engranajes-ala)
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var gpos := Vector2(cx + fs * 8.4, cy - 1.5 + fs * -tilt * 0.5)
		B.line(img, Vector2(cx + fs * 5.0, cy - 1.5), gpos, _steel[2], 2)
		var spin: float = (t * 2.0 * fs) * TAU * (0.0 if dead else 1.0)
		_mini_gear(img, gpos, 3.2, spin, 6, hot, wind + strike > 0.35)

	# Mandíbula articulada que castañetea y se abre al disparar
	var jaw_open: float = wind * 1.6 + strike * 2.6 + absf(sin(t * TAU * 2.0)) * 0.8 * move + hurt * 1.2
	var jy: int = roundi(cy + 4.0 + jaw_open)
	var jx: int = roundi(cx + 0.5 + tilt * 0.3)
	B.rect(img, jx - 3, roundi(cy) + 2, 7, maxi(2, jy - roundi(cy)), Color("#1a0f16"))
	if wind + strike > 0.3 and not dead:
		B.rect(img, jx - 2, roundi(cy) + 3, 5, maxi(1, jy - roundi(cy) - 1), hot[2] if strike < 0.4 else hot[3])
	B.rect(img, jx - 4, jy, 8, 2, _bone[1])
	B.rect(img, jx - 3, jy, 6, 1, _bone[2])
	for tx: int in [-3, -1, 1, 3]:
		_clamp_px(img, jx + tx, jy - 1, _bone[3])

	# Cráneo marfil zunchado con banda de latón
	B.blob(img, cx, cy - 1.0, 5.6, 5.0, _bone, 0.14)
	B.rect(img, roundi(cx) - 5, roundi(cy) - 3, 10, 1, _brass[2])
	_clamp_px(img, roundi(cx) - 3, roundi(cy) - 3, _brass[3])
	_clamp_px(img, roundi(cx) + 3, roundi(cy) - 3, _brass[3])
	# Ojo izquierdo hueco y ojo derecho con lupa de relojero
	var lx: float = cx + 2.0 + tilt * 0.4
	var rx_eye: float = cx - 2.2 + tilt * 0.3
	B.disc(img, rx_eye, cy - 0.5, 1.8, 1.8, Color("#1a0f16"))
	B.disc(img, lx, cy - 0.6, 3.0, 3.0, _brass[1])
	B.disc(img, lx, cy - 0.6, 2.2, 2.2, Color("#1a0f16"))
	match eyes:
		1:
			B.rect(img, roundi(lx) - 2, roundi(cy) - 2, 5, 3, _brass[2])
			B.rect(img, roundi(rx_eye) - 1, roundi(cy) - 1, 3, 1, _bone[0])
		2:
			B.line(img, Vector2(lx - 1.5, cy - 2.0), Vector2(lx + 1.5, cy + 1.0), hot[2])
			B.line(img, Vector2(lx - 1.5, cy + 1.0), Vector2(lx + 1.5, cy - 2.0), hot[2])
			_clamp_px(img, roundi(rx_eye), roundi(cy), hot[1])
		_:
			B.disc(img, lx + 0.3, cy - 0.6, 1.3 + wind * 0.6, 1.3 + wind * 0.6, hot[2] if wind < 0.5 else hot[3])
			_clamp_px(img, roundi(lx), roundi(cy) - 1, Color.WHITE if not dead else hot[2])
			_clamp_px(img, roundi(rx_eye), roundi(cy) - 1, hot[2])
			if wind > 0.0:
				B.line(img, Vector2(lx - 2.5, cy - 3.2), Vector2(lx + 2.2, cy - 2.2), _brass[3])
	B.outline(img)

	if dead:
		return img
	if wind > 0.0:
		for side: int in [-1, 1]:
			var from := Vector2(cx + float(side) * 8.4, cy - 4.5)
			var mid := Vector2(cx + float(side) * 4.0, cy - 7.5 + fposmod(t * 17.0, 2.5))
			B.line(img, from, mid, hot[2])
			B.line(img, mid, Vector2(lx, cy - 2.5), hot[3])
	elif strike > 0.1:
		var m := Vector2(cx + 7.0, cy + 1.5)
		var r: float = 1.4 + strike * 3.8
		for d: Vector2 in [Vector2(1.0, 0.0), Vector2(0.75, 0.65), Vector2(0.75, -0.65), Vector2(0.1, 0.9), Vector2(0.1, -0.9)]:
			var end: Vector2 = m + d * r
			if end.x < 34.5 and end.y > 1.5 and end.y < 30.5:
				B.line(img, m, end, hot[2])
		B.disc(img, m.x, m.y, 1.1 + strike * 0.8, 1.1 + strike * 0.8, hot[3])
	else:
		var a: float = t * TAU
		_clamp_px(img, roundi(cx + cos(a) * 11.5), roundi(cy + sin(a) * 6.5), hot[2])
		_clamp_px(img, roundi(cx - cos(a) * 11.0), roundi(cy - sin(a) * 6.0), _brass[3])
	return img


## Espinazo de Muelle (40x36, base en y=32). Columna vertebral de marfil ensartada en un
## muelle espiral de latón, rematada por una calavera serpentina con mandíbula de bisagra.
static func _leech(p: Dictionary) -> Image:
	var img: Image = B.canvas(40, 36)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var sub: float = _f(p, "sub")
	var flop: float = _f(p, "flop")
	var rise: float = _f(p, "rise")
	var arc: float = _f(p, "arc")
	var lean: float = _f(p, "lean")
	var dead: bool = _f(p, "dying") > 0.0
	var hot: Array[Color] = _ember_pal(dead)
	var wl: float = 32.0
	var wave: float = sin(t * TAU)

	if sub > 0.5:
		# Apófisis vertebrales y dientes de latón cortando la superficie del aceite oscuro
		for k: int in range(8):
			var v: float = float(k) / 7.0
			var q := Vector2(31.0 - v * 21.0, wl - 3.0 + sin(t * TAU - v * 5.0) * 1.6)
			B.disc(img, q.x, q.y, 2.8 - v * 1.3, 1.7 - v * 0.7, Color(_coat[1], 0.52))
			if k % 2 == 0:
				B.rect(img, roundi(q.x), roundi(q.y) - 3, 2, 3, _bone[2] if k < 4 else _brass[2])
		_clamp_px(img, 32, roundi(wl - 4.0 + wave), hot[2])
		_clamp_px(img, 30, roundi(wl - 4.0 + wave), hot[3])
		for side: int in [-1, 1]:
			for k: int in range(6 + roundi(move * 4.0)):
				if (k + int(t * 8.0)) % 4 == 0:
					continue
				var y: float = wl - 2.4 + float(side) * (1.0 + float(k) * 0.38)
				_clamp_px(img, roundi(34.0 - float(k) * 2.4), roundi(y), Color("#d8c8a0", 0.75 - 0.06 * float(k)))
		return img

	var spine: Array[Vector2] = []
	for k: int in range(12):
		var v: float = float(k) / 11.0
		# Al cargar (wind), el muelle se comprime en acordeón más marcado
		var coil_x: float = sin(v * 6.0 + t * TAU) * (1.2 + wind * 1.4)
		var up := Vector2(12.5 + lean * 0.4 + v * 9.0 + coil_x - wind * 2.6 * v, wl - 1.0 - v * (15.5 + wind * 2.2) + hurt * 2.8 * v)
		var fly := Vector2(7.0 + v * 22.0, wl - rise - 6.5 - (v - 0.5) * -arc * 9.5 - sin(v * PI) * 2.6)
		var flat := Vector2(7.0 + lean * 0.6 + v * 21.5, wl - 3.4 - absf(sin(v * 6.0 + t * TAU)) * 1.5)
		var q: Vector2 = up.lerp(fly, clampf(rise / 6.0, 0.0, 1.0)).lerp(flat, flop)
		spine.append(q)

	# Espinas dorsales de hueso a lo largo del lomo
	for k: int in range(1, 10, 2):
		var dir: Vector2 = (spine[k + 1] - spine[k - 1]).normalized()
		var n := Vector2(dir.y, -dir.x)
		var tip: Vector2 = spine[k] + n * (4.4 if k > 2 else 3.4)
		B.line(img, spine[k] + n * 1.2, tip, _bone[2], 1)
		_clamp_px(img, roundi(tip.x), roundi(tip.y), _bone[3])

	# Alternancia de vértebras de marfil y espiras del muelle de latón
	for k: int in range(11):
		var v: float = float(k) / 10.0
		var r: float = 2.1 + sin(v * PI * 0.72) * 2.6 + (0.6 if k % 2 == 0 else 0.0)
		var pal: Array[Color] = _bone if k % 2 == 0 else _brass
		B.blob(img, spine[k].x, spine[k].y, r, r * (0.76 if flop > 0.5 else 1.0), pal, 0.1)
		if k % 2 == 1 and k < 10:
			var lit: bool = wind + strike > 0.35 or fposmod(t * 2.0 - v, 1.0) < 0.3
			_clamp_px(img, roundi(spine[k].x), roundi(spine[k].y), hot[3] if lit else hot[1])

	# Cabeza: cráneo serpentino con bisagra de latón y fauces dentadas
	var m: Vector2 = spine[11]
	var face: Vector2 = (spine[11] - spine[9]).normalized()
	if wind > 0.0 or (rise < 1.0 and flop < 0.5):
		face = Vector2(0.92, -0.25 + wind * 0.35).normalized()
	var up_n := Vector2(face.y, -face.x)
	var jaw_ang: float = 0.28 + wind * 0.35 + strike * 0.55 + hurt * 0.3
	var low_dir: Vector2 = face.rotated(jaw_ang)
	# Mandíbula inferior y dientes
	var jaw_tip: Vector2 = m + low_dir * 5.2 - up_n * 1.2
	B.line(img, m - up_n * 1.2, jaw_tip, _bone[1], 2)
	_clamp_px(img, roundi(m.x + low_dir.x * 3.0), roundi(m.y + low_dir.y * 3.0 - 1.0), _bone[3])
	_clamp_px(img, roundi(jaw_tip.x), roundi(jaw_tip.y - 1.0), _bone[3])
	# Boca interior brillante
	if wind + strike > 0.3 and not dead:
		B.disc(img, m.x + face.x * 2.5, m.y + face.y * 2.5 + 0.8, 1.6, 1.4, hot[2])
	# Cráneo superior y hocico
	B.blob(img, m.x, m.y - 0.6, 3.6, 3.0, _bone, 0.14)
	var snout: Vector2 = m + face * 5.4 + up_n * 0.8
	B.line(img, m + up_n * 0.8, snout, _bone[2], 2)
	_clamp_px(img, roundi(snout.x), roundi(snout.y + 1.0), _bone[3])
	_clamp_px(img, roundi(m.x + face.x * 3.2), roundi(m.y + face.y * 3.2 + 1.0), _bone[3])
	# Bisagra de latón y ojo
	_clamp_px(img, roundi(m.x - 1.0), roundi(m.y + 1.0), _brass[3])
	var eye_pos: Vector2 = m + Vector2(0.8, -1.8)
	if int(p.get("eyes", 0)) == 2:
		_clamp_px(img, roundi(eye_pos.x), roundi(eye_pos.y), B.INK)
	elif int(p.get("eyes", 0)) == 1:
		_clamp_px(img, roundi(eye_pos.x), roundi(eye_pos.y), _bone[0])
	else:
		_clamp_px(img, roundi(eye_pos.x), roundi(eye_pos.y), hot[3] if wind + strike > 0.4 else hot[2])

	if rise < 1.0 and flop < 0.5:
		img.fill_rect(Rect2i(0, roundi(wl), 40, 4), Color.TRANSPARENT)
	B.outline(img)

	if rise < 1.0 and flop < 0.5 and not dead:
		for i: int in range(18):
			if (i + int(t * 8.0)) % 5 == 0:
				continue
			var a: float = float(i) * TAU / 18.0
			_clamp_px(img, roundi(14.0 + cos(a) * 8.5), roundi(wl + sin(a) * 2.0), _brass[2] if i % 3 == 0 else Color("#b8a882"))
	if wind + strike > 0.3 and not dead:
		for i: int in range(4):
			var q: Vector2 = spine[(i * 3 + int(t * 7.0)) % 12]
			var a: float = float(i) * 1.7 + t * 8.0
			var e: Vector2 = q + Vector2(cos(a), sin(a)) * 4.8
			_clamp_px(img, roundi(e.x), roundi(e.y), hot[3])
			_clamp_px(img, roundi(e.x + cos(a + 1.0) * 2.0), roundi(e.y + sin(a + 1.0) * 2.0), hot[2])
	return img


static func _shot(id: String) -> Image:
	var size: Vector2i = SHOTS[id]
	var img: Image = B.canvas(size.x, size.y)
	if id == "proj_bone_ember":
		B.disc(img, 6.0, 6.0, 4.0, 4.0, _amber[0])
		B.disc(img, 6.0, 6.0, 3.0, 3.0, _amber[2])
		B.disc(img, 6.0, 6.0, 1.8, 1.8, _amber[3])
		for pt: Vector2i in [Vector2i(3, 3), Vector2i(8, 3), Vector2i(4, 8), Vector2i(8, 8)]:
			B.px(img, pt.x, pt.y, _bone[3])
	else:
		_mini_gear(img, Vector2(7.0, 5.5), 2.5, 0.3, 6, _amber, true)
	B.outline(img)
	return img
