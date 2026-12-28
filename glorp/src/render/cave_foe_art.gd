class_name CaveFoeArt
extends RefCounted
## Aspecto propio de los enemigos según la caverna. Solo cambia el dibujo y los colores: el tipo de
## enemigo (IA, daño, botín, códice) es el de siempre. Cada equipo lo deduce de su zona, así que no
## viaja por la red. Posturas como en MinionArt.

const B := preload("res://src/render/pixel_brush.gd")

const ZONES: Dictionary = {"ashen_foundry_cave": "ember", "ashen_foundry_cave2": "ember", "crystal_glacier_cave": "ice"}
## Lienzo de cada dibujo. "_chief" es el guardián de esa especie.
const SPRITES: Dictionary = {
	"spore_crawler_ember": Vector2i(38, 36), "coil_drone_ember": Vector2i(38, 40), "void_acolyte_ember": Vector2i(34, 40),
	"coil_drone_ember_chief": Vector2i(56, 46), "void_acolyte_ember_chief": Vector2i(62, 46),
	"void_acolyte_ice": Vector2i(34, 38), "void_acolyte_ice_chief": Vector2i(62, 46),
}
const SHOTS: Dictionary = {"proj_ember": Vector2i(12, 12), "proj_slag": Vector2i(14, 10), "proj_frost": Vector2i(12, 12)}
## tone: luz, disparo y muerte. tell: aviso en el suelo del guardián. charge: destello al cargar.
const STYLES: Dictionary = {
	"ember": {
		"tone": Color("#ff8a2e"), "tell": Color("#ffb03a"), "charge": Color(2.0, 1.25, 0.7),
		"champion": Color(0.96, 0.92, 0.94), "guardian": Color(0.94, 0.90, 0.88),
		"shots": {"proj_void": "proj_ember", "proj_tech": "proj_slag"},
	},
	"ice": {
		"tone": Color("#6cd2ff"), "tell": Color("#a4ecff"), "charge": Color(0.9, 1.6, 2.1),
		"champion": Color(0.92, 1.02, 1.16), "guardian": Color(0.92, 0.98, 1.06),
		"shots": {"proj_void": "proj_frost"},
	},
}
## Cuánto sube la barra de vida en los dibujos más altos que el normal.
const RAISE: Dictionary = {
	"coil_drone_ember": 5.0, "void_acolyte_ember": 5.0, "void_acolyte_ice": 2.0,
	"coil_drone_ember_chief": 9.0, "void_acolyte_ember_chief": 10.0, "void_acolyte_ice_chief": 9.0,
}

static var _basalt: Array[Color] = [Color("#30272c"), Color("#544648"), Color("#766664"), Color("#a69488")]
static var _iron: Array[Color] = [Color("#3b3a44"), Color("#6c6a76"), Color("#a5a1a8"), Color("#e6dfd8")]
static var _rust: Array[Color] = [Color("#5a2c1e"), Color("#94492a"), Color("#c8703a"), Color("#f0a866")]
static var _leather: Array[Color] = [Color("#45281f"), Color("#744431"), Color("#a0654a"), Color("#cf9870")]
static var _helmet: Array[Color] = [Color("#8a4a12"), Color("#d68a1e"), Color("#f8bf3c"), Color("#fff0a0")]
static var _frost: Array[Color] = [Color("#1d3f7c"), Color("#2e6dba"), Color("#55a6e8"), Color("#aee4ff")]
static var _snow: Array[Color] = [Color("#7ba6d4"), Color("#b4d8f2"), Color("#e4f6ff"), Color("#ffffff")]
static var _rime: Array[Color] = [Color("#4a86c8"), Color("#82bdee"), Color("#c2e8ff"), Color("#f4fcff")]
static var _wood: Array[Color] = [Color("#43342f"), Color("#735743"), Color("#a5835f"), Color("#dcbf92")]
## Lava: honda, viva, caliente, blanca. La segunda, ya apagada.
static var _lava: Array[Color] = [Color("#b8300f"), Color("#ff741a"), Color("#ffc23e"), Color("#fff4bc")]
static var _cold: Array[Color] = [Color("#4a2620"), Color("#7a3a26"), Color("#a45a34"), Color("#c88a5a")]


# --- Qué aspecto toca ---------------------------------------------------------------------

static func has_sprite(id: String) -> bool:
	return SPRITES.has(id) or SHOTS.has(id)


static func style_of(zone_id: String) -> String:
	return str(ZONES.get(zone_id, ""))


## Dibujo de un enemigo en una zona; el suyo de siempre si ahí no tiene otro.
static func sprite_for(enemy_type: String, zone_id: String, guardian: bool = false) -> String:
	var id: String = "%s_%s" % [enemy_type, style_of(zone_id)]
	if guardian and SPRITES.has(id + "_chief"):
		return id + "_chief"
	return id if SPRITES.has(id) else enemy_type


## Colores de un dibujo de este archivo; vacío para los demás.
static func palette(sprite_id: String) -> Dictionary:
	if SPRITES.has(sprite_id):
		return STYLES["ember" if sprite_id.contains("_ember") else "ice"]
	return {}


## Disparo enemigo en una zona: [dibujo, color], o vacío si es el normal. Solo cambia lo que se ve.
static func shot_for(sprite_id: String, zone_id: String) -> Array:
	var style: Dictionary = STYLES.get(style_of(zone_id), {})
	if style.is_empty() or not (style["shots"] as Dictionary).has(sprite_id):
		return []
	return [style["shots"][sprite_id], style["tone"]]


## Dibujos que harán falta en una zona o en las cavernas a las que da paso.
static func needed_near(zone_id: String) -> Array[String]:
	var out: Array[String] = []
	for cave: String in ZONES:
		if cave == zone_id or ZoneRegistry.parent_of(cave) == zone_id:
			for id: String in SPRITES:
				if palette(id) == STYLES[ZONES[cave]] and not out.has(id):
					out.append(id)
	return out


static func base_of(sprite_id: String) -> String:
	return sprite_id.trim_suffix("_chief").trim_suffix("_ember").trim_suffix("_ice")


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_ember", "proj_slag", "proj_frost":
			return _shot(id)
		"spore_crawler_ember":
			return _crater(p)
		"coil_drone_ember":
			return _furnace(p, false)
		"coil_drone_ember_chief":
			return _furnace(p, true)
		"void_acolyte_ember":
			return _stoker(p, false)
		"void_acolyte_ember_chief":
			return _stoker(p, true)
		"void_acolyte_ice":
			return _icebound(p)
	return _hermit(p)


# --- Piezas comunes -----------------------------------------------------------------------

static func _f(p: Dictionary, k: String) -> float:
	return float(p.get(k, 0.0))


static func _heat(p: Dictionary) -> Array[Color]:
	return _cold if _f(p, "dying") > 0.0 else _lava


# Bocanadas que suben; encajan al repetirse la animación.
static func _smoke(img: Image, at: Vector2, t: float, force: float, c: Color = Color("#8d7f82")) -> void:
	for k: int in range(3):
		var v: float = fposmod(t + float(k) / 3.0, 1.0)
		var s: int = 1 + roundi(v * 2.0)
		var x: int = roundi(at.x - v * v * 4.0 * force) - s / 2
		var y: int = roundi(at.y - v * 7.0 * force) - s + 1
		for yy: int in range(y, y + s):
			for xx: int in range(x, x + s):
				if xx >= 0 and yy >= 0 and xx < img.get_width() and yy < img.get_height() and img.get_pixel(xx, yy).a < 0.1:
					img.set_pixel(xx, yy, Color(c.lightened(v * 0.2), 0.75 - v * 0.45))


# Brasas que saltan alrededor de un punto.
static func _embers(img: Image, at: Vector2, t: float, count: int, spread: float, rise: float, hot: Array[Color]) -> void:
	for i: int in range(count):
		var v: float = fposmod(t + float(i) * 0.381, 1.0)
		var side: float = sin(float(i) * 2.4) * spread
		B.px(img, roundi(at.x + side * (0.5 + v)), roundi(at.y - v * rise), hot[2] if v < 0.5 else hot[1])


# Fuego que sale hacia dir, de ancho w en la base.
static func _jet(img: Image, at: Vector2, dir: Vector2, length: float, w: float, hot: Array[Color]) -> void:
	var n: int = maxi(1, roundi(length))
	for i: int in range(n):
		var v: float = float(i) / float(n)
		var r: float = maxf(0.6, w * (1.0 - v))
		B.disc(img, at.x + dir.x * float(i), at.y + dir.y * float(i), r, r, hot[1] if v > 0.55 else hot[2])
	B.disc(img, at.x, at.y, w * 0.6, w * 0.6, hot[3])


# Hábito acampanado; devuelve el centro de cada fila. hem: colores de las dos últimas filas.
static func _robe(img: Image, top: Vector2, rows: int, w0: float, w1: float, lean: float, sway: float, t: float, r: Array[Color], hem: Array[Color], ragged: float) -> PackedFloat32Array:
	var mids := PackedFloat32Array()
	for i: int in range(rows):
		var v: float = float(i) / float(rows - 1)
		var y: int = roundi(top.y + float(i))
		var mid: float = top.x + lean * (1.0 - v) + sway * v * v
		mids.append(mid)
		var half: float = lerpf(w0, w1, v)
		var x0: int = roundi(mid - half)
		var x1: int = roundi(mid + half) - 1
		for x: int in range(x0, x1 + 1):
			var end: float = float(rows) - 1.6 + sin(float(x) * 1.7 + t * TAU * 2.0) * ragged
			if float(i) > end:
				continue
			var c: Color = r[1]
			var fold: int = posmod(roundi(float(x) - mid), 4)
			if x >= x1 - 1 or (fold == 3 and v > 0.3):
				c = r[0]
			elif x <= x0 + 1 or (fold == 1 and v > 0.35 and x < mid):
				c = r[2]
			if float(i) > end - 1.0:
				c = hem[1]
			elif float(i) > end - 2.0:
				c = hem[0]
			B.px(img, x, y, c)
	return mids


# --- Gran Fábrica Fundida -------------------------------------------------------------------

## Reptador: un volcán de basalto con patas, zunchado con un aro de hierro.
static func _crater(p: Dictionary) -> Image:
	var img: Image = B.canvas(38, 36)
	var hot: Array[Color] = _heat(p)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var hop: float = strike * 4.0 + absf(sin(t * TAU)) * move
	var squash: float = wind * 2.2 + hurt - strike * 1.4 + (cos(t * TAU * 2.0) * 0.5 if move > 0.0 else sin(t * TAU) * 0.6)
	var cx: float = 18.0 + _f(p, "lean") - wind * 2.0 + strike * 4.0
	var g: float = 34.0 - hop

	# Patas de roca: rodilla alta y punta, con la junta al rojo
	for side: int in [-1, 1]:
		for i: int in range(2):
			var ph: float = t + (0.5 if (i + (1 if side > 0 else 0)) % 2 == 0 else 0.0)
			var up: float = maxf(0.0, sin(ph * TAU)) * 3.0 * move
			var root := Vector2(cx + float(side) * 5.0, g - 6.0)
			var foot := Vector2(cx + float(side) * (7.0 + float(i) * 5.0) + cos(ph * TAU) * 1.6 * move + hurt * float(side) * 1.5, minf(33.0, g - 1.0 - float(i) * 1.5 - up + strike * 1.5))
			var knee := Vector2(lerpf(root.x, foot.x, 0.65) + float(side), root.y - 2.0 - up * 0.4 + squash * 0.5)
			B.line(img, root, knee, _basalt[1], 2)
			B.line(img, knee, foot, _basalt[2 if side < 0 else 1], 2)
			B.px(img, roundi(knee.x), roundi(knee.y), hot[1])
			B.px(img, roundi(foot.x), roundi(foot.y), _basalt[3])

	B.blob(img, cx, g - 6.0 + squash * 0.4, 7.4, 4.8 - squash * 0.2, _basalt)

	# Cono: filas que se ensanchan, con el canto mellado
	var base_y: float = g - 7.6 + squash * 0.6
	var rows: int = maxi(8, roundi(13.0 - squash * 1.1))
	var tip: float = -strike * 1.5 + wind * 0.8 - hurt * 1.2
	for i: int in range(rows):
		var v: float = float(i) / float(rows - 1)
		var mid: float = cx + tip * v
		var half: float = lerpf(11.4 + squash * 0.5, 4.4, pow(v, 0.75)) + (0.8 if (i * 7) % 3 == 0 else 0.0)
		var y: int = roundi(base_y) - i
		for x: int in range(roundi(mid - half), roundi(mid + half)):
			var u: float = (float(x) + 0.5 - mid) / half
			var k: int = 3 if u < -0.72 and v > 0.25 else (2 if u < -0.18 else (1 if u < 0.62 else 0))
			if (x * 5 + i * 3) % 11 == 0 and k > 0:
				k -= 1
			B.px(img, x, y, _basalt[k])
	# Coladas de lava que bajan del cráter
	for s: Vector3 in [Vector3(-2.6, 0.95, 0.0), Vector3(2.4, 0.70, 0.4), Vector3(0.4, 0.45, 0.7)]:
		var n: int = roundi(float(rows) * s.y)
		for i: int in range(n):
			var v: float = 1.0 - float(i) / float(rows - 1)
			var x: int = roundi(cx + tip * v + s.x * (1.0 + (1.0 - v) * 1.5) + sin(float(i) * 1.3 + s.z * 9.0) * 0.8)
			var y: int = roundi(base_y) - rows + 1 + i
			var pulse: bool = fposmod(float(i) / 6.0 - t * 2.0 + s.z, 1.0) < 0.4
			B.px(img, x, y, hot[2] if pulse or wind > 0.6 else hot[1])
			B.px(img, x + 1, y, hot[1] if pulse or wind > 0.6 else hot[0])
	# Aro de hierro con pernos
	var ring_y: int = roundi(base_y) - 3
	for x: int in range(roundi(cx - 10.0), roundi(cx + 10.0)):
		B.px(img, x, ring_y, _iron[2] if x < cx + 3.0 else _iron[1])
		B.px(img, x, ring_y + 1, _iron[1] if x < cx + 3.0 else _iron[0])
	for bx: int in [-8, -3, 3, 7]:
		B.rect(img, roundi(cx) + bx, ring_y, 2, 2, _iron[3] if bx < 4 else _iron[2])
	# Cráter
	var top := Vector2(cx + tip, base_y - float(rows) + 0.6)
	B.disc(img, top.x, top.y, 5.2, 2.2, _basalt[0])
	B.disc(img, top.x, top.y, 4.2, 1.6, hot[1])
	B.disc(img, top.x, top.y, 2.6 + wind, 1.0 + wind * 0.4, hot[2 if wind < 0.6 else 3])

	# Cara: dos ojos de brasa y una boca de horno
	var ex: int = roundi(cx)
	var ey: int = roundi(g - 6.0 + squash * 0.5)
	var open: int = 2 + roundi(strike * 2.0)
	B.rect(img, ex - 3, ey + 2, 7, open, Color("#2a0c0c"))
	B.rect(img, ex - 2, ey + 2, 5, maxi(1, open - 1), hot[1 if strike < 0.4 else 2])
	for tx: int in [ex - 2, ex, ex + 2]:
		B.px(img, tx, ey + 2, _basalt[3])
	for ox: int in [-5, 3]:
		match int(p.get("eyes", 0)):
			1:
				B.rect(img, ex + ox, ey, 3, 1, _basalt[0])
			2:
				B.px(img, ex + ox, ey - 1, B.INK)
				B.px(img, ex + ox + 1, ey, hot[2])
				B.px(img, ex + ox + 2, ey - 1, B.INK)
			_:
				B.rect(img, ex + ox, ey - 1, 3, 2, B.INK)
				B.rect(img, ex + ox + (1 if ox < 0 else 0), ey - 1, 2, 2, hot[2 if wind + strike < 0.5 else 3])
	B.outline(img)
	if _f(p, "dying") > 0.0:
		_smoke(img, top, t, 1.0)
		return img
	if wind + strike > 0.3:
		_embers(img, top, t, 7, 5.0 + strike * 6.0, 7.0, hot)
	else:
		_smoke(img, top + Vector2(0.0, -1.0), t, 0.9)
		_embers(img, top, t, 2, 3.0, 6.0, hot)
	return img


## Dron: una caldera remachada que vuela a chorro. El capataz lleva casco, foco y dos brazos de tenaza.
static func _furnace(p: Dictionary, chief: bool) -> Image:
	var img: Image = B.canvas(56, 46) if chief else B.canvas(38, 40)
	var hot: Array[Color] = _heat(p)
	var dead: bool = _f(p, "dying") > 0.0
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var cx: float = float(img.get_width()) * 0.5 - 1.0 + _f(p, "lean") - wind * 1.5 - strike * 2.0
	var cy: float = float(img.get_height()) - (14.0 if chief else 12.5) + sin(t * TAU) * 1.2
	var hw: int = 9 if chief else 8
	var hh: int = 8 if chief else 7
	var x0: int = roundi(cx) - hw
	var y0: int = roundi(cy) - hh
	var tilt: float = move * 1.6 + wind * 0.8 - strike * 1.5 - hurt * 2.0

	# Chimeneas
	var pipes: Array[Vector2] = []
	for i: int in range(2 if chief else 1):
		var px0: int = roundi(cx) - 6 + i * 9
		var ph: int = 7 if i == 0 else 5
		if chief:
			px0 = roundi(cx) - 9 + i * 14
			ph = 9 - i * 2
		B.rect(img, px0, y0 - ph, 4, ph + 2, _iron[1])
		B.rect(img, px0, y0 - ph, 1, ph + 2, _iron[2])
		B.rect(img, px0 + 3, y0 - ph, 1, ph + 2, _iron[0])
		B.rect(img, px0 - 1, y0 - ph - 1, 6, 2, _rust[2])
		B.rect(img, px0 + 3, y0 - ph - 1, 2, 2, _rust[1])
		B.rect(img, px0, y0 - ph - 1, 4, 1, hot[1 if wind < 0.5 else 2])
		pipes.append(Vector2(float(px0) + 2.0, float(y0 - ph - 2)))

	# Toberas a los lados, con su chorro hacia abajo
	for side: int in [-1, 1]:
		var n := Vector2(cx - 0.5 + float(side) * float(hw + 2), cy + 1.0 + float(side) * tilt * -0.5)
		if not dead:
			var push: float = 5.0 + sin(t * TAU * 2.0 + float(side)) * 1.4 + move * 1.5
			_jet(img, n + Vector2(0.5, 4.0), Vector2(-move * 0.35 - tilt * 0.05, 1.0), push, 2.2, hot)
		B.rect(img, roundi(n.x) - 1, roundi(n.y) - 3, 4, 7, _iron[1 if side < 0 else 0])
		B.rect(img, roundi(n.x) - 1, roundi(n.y) - 3, 1, 7, _iron[2 if side < 0 else 1])
		B.rect(img, roundi(n.x) - 2, roundi(n.y) + 2, 6, 2, _rust[2 if side < 0 else 1])

	# Gancho de colada (o los brazos del capataz, más abajo)
	if not chief:
		var swing: float = -move * 2.0 + cos(t * TAU) * 0.9 + strike * 2.5 + hurt * 2.0
		var from := Vector2(cx, cy + float(hh))
		var to: Vector2 = from + Vector2(swing, 4.0)
		B.line(img, from, to, _iron[2])
		B.line(img, to, to + Vector2(-2.0, 1.0), _iron[3])
		B.line(img, to + Vector2(-2.0, 1.0), to + Vector2(-2.0, -1.0), _iron[3])

	# Cuerpo: plancha de hierro con costra de basalto en los hombros
	for y: int in range(hh * 2):
		var cut: int = maxi(0, 3 - y) if y < 3 else maxi(0, y - (hh * 2 - 3))
		for x: int in range(cut, hw * 2 - cut):
			var k: int = 2 if x < 4 + cut else (1 if x < hw * 2 - 4 else 0)
			if y < 2:
				k = mini(3, k + 1)
			var crust: bool = y < 4 + (x * 7) % 3 or (x < 2 + y % 3 and y > hh)
			B.px(img, x0 + x, y0 + y, _basalt[k] if crust else _iron[k])
	# Grietas en la costra
	for s: Vector2 in [Vector2(2.0, 3.0), Vector2(float(hw) + 3.0, 2.0)]:
		var a := Vector2(float(x0), float(y0)) + s
		B.line(img, a, a + Vector2(2.0, 1.0), hot[1])
		B.px(img, roundi(a.x) + 3, roundi(a.y), hot[2])
	# Fleje con pernos
	B.rect(img, x0, y0 + hh * 2 - 4, hw * 2, 2, _rust[1])
	B.rect(img, x0, y0 + hh * 2 - 4, hw * 2 - 4, 1, _rust[2])
	for bx: int in range(1, hw * 2 - 1, 4):
		B.px(img, x0 + bx, y0 + hh * 2 - 4, _rust[3])

	# Boca del horno: una reja que se abre al cargar
	var mx: int = roundi(cx + tilt * 0.4) - 4
	var my: int = roundi(cy) - 1
	var mh: int = 5
	B.rect(img, mx - 1, my - 1, 11, mh + 2, _iron[0])
	B.rect(img, mx - 1, my - 1, 11, 1, _iron[3])
	B.rect(img, mx, my, 9, mh, hot[1] if wind < 0.5 else hot[2])
	B.rect(img, mx + 1, my + 2, 7, mh - 2, hot[2] if wind < 0.5 else hot[3])
	if wind < 0.5 and strike < 0.3:
		for bx: int in [2, 6]:
			B.rect(img, mx + bx, my, 1, mh, B.INK)
		if fposmod(t * 2.0, 1.0) < 0.5:
			B.px(img, mx + 4, my + 1, hot[3])
	# Ojos: dos mirillas sobre la boca
	var ey: int = my - 4
	for ox: int in [0, 6]:
		match int(p.get("eyes", 0)):
			1:
				B.rect(img, mx + ox, ey + 1, 3, 1, _basalt[0])
			2:
				B.line(img, Vector2(float(mx + ox), float(ey)), Vector2(float(mx + ox + 2), float(ey + 1)), B.INK)
				B.px(img, mx + ox + 1, ey, hot[2])
			_:
				B.rect(img, mx + ox, ey, 3, 2, B.INK)
				B.rect(img, mx + ox + 1, ey, 2, 2, hot[3] if wind + strike > 0.4 else hot[2])
				if wind > 0.0:
					B.px(img, mx + ox + (2 if ox == 0 else 1), ey, B.INK) # ceño

	if chief:
		# Casco de obra con foco
		var hy: int = y0 + 1
		B.blob(img, cx, float(hy) - 0.5, 8.4, 5.6, _helmet)
		B.rect(img, x0 - 2, hy, hw * 2 + 5, 5, Color.TRANSPARENT)
		_restore_brow(img, x0, hy, hw, hot, mx, ey, p)
		B.rect(img, x0 - 1, hy, hw * 2 + 3, 2, _helmet[2])
		B.rect(img, x0 + 3, hy + 1, hw * 2 - 1, 1, _helmet[1])
		B.rect(img, roundi(cx) - 1, hy - 6, 3, 6, _helmet[3])
		B.rect(img, roundi(cx) + 3, hy - 4, 4, 4, _iron[0])
		B.rect(img, roundi(cx) + 4, hy - 3, 2, 2, hot[3])
		# Brazos: tenaza atrás y mazo de escoria delante
		for side: int in [-1, 1]:
			var fs: float = float(side)
			var sh := Vector2(cx + fs * 10.0, cy - 2.0)
			var rest: Vector2 = sh + Vector2(fs * 6.0, 8.0 + sin(t * TAU + fs) * 0.8)
			var hand: Vector2 = rest.lerp(sh + Vector2(fs * 6.0, -9.0), wind).lerp(sh + Vector2(fs * 5.0 + 4.0, 4.0), strike) + Vector2(fs * 2.0, -4.0) * hurt
			var elbow: Vector2 = (sh + hand) * 0.5 + Vector2(fs * 2.0, 1.0)
			B.line(img, sh, elbow, _iron[1], 2)
			B.line(img, elbow, hand, _iron[2 if side < 0 else 1], 2)
			B.px(img, roundi(elbow.x), roundi(elbow.y), _rust[3])
			if side > 0:
				B.blob(img, hand.x, hand.y, 4.4, 4.0, _basalt)
				B.line(img, hand + Vector2(-2.0, -1.0), hand + Vector2(1.0, 1.0), hot[1 if wind < 0.5 else 2])
				B.px(img, roundi(hand.x) + 1, roundi(hand.y) - 2, hot[2])
			else:
				B.line(img, hand, hand + Vector2(-3.0, 3.0), _iron[3], 2)
				B.line(img, hand, hand + Vector2(2.0, 4.0), _iron[2], 2)
	B.outline(img)

	for at: Vector2 in pipes:
		_smoke(img, at, t, 0.7 if chief else 1.0)
	if dead:
		return img
	if wind > 0.0:
		_embers(img, Vector2(cx, cy), t * 2.0, 6, 12.0, 9.0, hot)
	elif strike > 0.1:
		_jet(img, Vector2(cx + 6.0, cy + 1.0), Vector2(1.0, 0.0), 3.0 + strike * 7.0, 1.6 + strike * 1.8, hot)
	return img


# El casco tapa la frente: se vuelve a pintar la franja de los ojos.
static func _restore_brow(img: Image, x0: int, y0: int, hw: int, hot: Array[Color], mx: int, ey: int, p: Dictionary) -> void:
	B.rect(img, x0, y0, hw * 2, 5, _basalt[1])
	B.rect(img, x0, y0, 3, 5, _basalt[2])
	B.rect(img, x0 + hw * 2 - 3, y0, 3, 5, _basalt[0])
	for ox: int in [0, 6]:
		if int(p.get("eyes", 0)) == 1:
			B.rect(img, mx + ox, ey + 1, 3, 1, _basalt[0])
			continue
		B.rect(img, mx + ox, ey, 3, 2, B.INK)
		if int(p.get("eyes", 0)) == 2:
			B.px(img, mx + ox + 1, ey, hot[2])
		else:
			B.rect(img, mx + ox + 1, ey, 2, 2, hot[3] if _f(p, "wind") + _f(p, "strike") > 0.4 else hot[2])


## Acólito: hábito de costra con el bajo en ascuas y un yelmo de horno. El fogonero lleva caldera a la
## espalda, delantal y pala con brasas.
static func _stoker(p: Dictionary, chief: bool) -> Image:
	var img: Image = B.canvas(62, 46) if chief else B.canvas(34, 40)
	var hot: Array[Color] = _heat(p)
	var dead: bool = _f(p, "dying") > 0.0
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var wave: float = sin(t * TAU)
	var lean: float = _f(p, "lean") + move * 1.5 - wind * 1.2 + strike * 2.0
	var cx: float = float(img.get_width()) * 0.5 - (1.0 if not chief else 2.0)
	var g: float = float(img.get_height()) - 3.0 + wave * 0.8 - strike * 1.2 + wind * 0.8
	var sway: float = -move * 2.6 + cos(t * TAU) * 0.8 + hurt * 2.6 - strike * 2.4
	var rows: int = 17 if chief else 15
	var top := Vector2(cx, g - float(rows))
	var sh := Vector2(cx + lean, top.y + 1.6)
	var pipes: Array[Vector2] = []

	if chief:
		# Caldera a la espalda con dos tubos
		B.blob(img, sh.x - 7.0, sh.y + 4.0, 6.4, 8.0, _rust)
		B.rect(img, roundi(sh.x) - 13, roundi(sh.y) + 1, 9, 1, _iron[2])
		B.rect(img, roundi(sh.x) - 13, roundi(sh.y) + 7, 9, 1, _iron[2])
		B.rect(img, roundi(sh.x) - 11, roundi(sh.y) + 3, 3, 3, hot[2])
		for i: int in range(2):
			var px0: int = roundi(sh.x) - 12 + i * 5
			var ph: int = 13 - i * 3
			B.rect(img, px0, roundi(sh.y) - ph + 1, 3, ph - 3, _iron[1])
			B.rect(img, px0, roundi(sh.y) - ph + 1, 1, ph - 3, _iron[2])
			B.rect(img, px0 - 1, roundi(sh.y) - ph, 5, 2, _iron[3 - i])
			pipes.append(Vector2(float(px0) + 1.0, sh.y - float(ph) - 1.0))

	var w0: float = 5.2 if chief else 4.4
	var mids: PackedFloat32Array = _robe(img, top, rows, w0, 8.2 if chief else 7.4, lean, sway, t, _basalt, [hot[0], hot[1]], 1.3)
	# Grietas que bajan por la costra
	for s: Vector3 in [Vector3(-3.4, 5.0, 11.0), Vector3(3.0, 3.0, 9.0)]:
		for i: int in range(int(s.y), int(s.z)):
			var x: int = roundi(mids[i] + s.x + sin(float(i) * 1.9) * 1.0)
			var bright: bool = fposmod(float(i) / 7.0 - t, 1.0) < 0.4 or wind > 0.5
			B.px(img, x, roundi(top.y) + i, hot[2] if bright else hot[1])
			if i % 3 == 0:
				B.px(img, x + 1, roundi(top.y) + i, hot[0])
	if chief:
		# Delantal de cuero con remaches
		for i: int in range(3, rows - 3):
			var mid: int = roundi(mids[i])
			B.rect(img, mid - 3, roundi(top.y) + i, 7, 1, _leather[1])
			B.px(img, mid - 3, roundi(top.y) + i, _leather[2])
			B.px(img, mid + 3, roundi(top.y) + i, _leather[0])
		B.rect(img, roundi(mids[8]) - 6, roundi(top.y) + 8, 12, 2, _leather[0])
		B.rect(img, roundi(mids[8]) - 1, roundi(top.y) + 8, 3, 2, _helmet[2])

	# Manos al rojo
	var hl: Vector2 = (sh + Vector2(-4.0, 7.0 + wave * 0.6)).lerp(sh + Vector2(-1.0, 2.0), wind).lerp(sh + Vector2(6.0, 3.0), strike) + Vector2(-3.0, -4.0) * hurt
	var hr: Vector2 = (sh + Vector2(6.0, 6.0 - wave * 0.6)).lerp(sh + Vector2(8.0, -3.0), wind).lerp(sh + Vector2(11.0, 1.0), strike) + Vector2(3.0, -4.0) * hurt
	if chief:
		hl = (sh + Vector2(3.0, 9.0)).lerp(sh + Vector2(2.0, 2.0), wind).lerp(sh + Vector2(6.0, 6.0), strike) + Vector2(-3.0, -2.0) * hurt
		hr = (sh + Vector2(9.0, 5.0 + wave * 0.5)).lerp(sh + Vector2(8.0, -5.0), wind).lerp(sh + Vector2(13.0, 4.0), strike) + Vector2(2.0, -3.0) * hurt
		# Pala: mango por las dos manos y hoja con brasas
		var d: Vector2 = (hr - hl).normalized()
		var blade: Vector2 = hr + d * 6.0
		B.line(img, hl - d * 5.0, blade, _wood[2])
		B.line(img, hl - d * 5.0 + Vector2(0.0, 1.0), blade + Vector2(0.0, 1.0), _wood[1])
		for i: int in range(8):
			var row: Vector2 = blade + d * float(i)
			var wide: Vector2 = d.orthogonal() * (3.4 if i < 6 else 2.0)
			B.line(img, row - wide, row + wide, _iron[1 if i > 0 else 0], 2)
			B.line(img, row - wide * 0.6, row + wide * 0.4, _iron[2], 1)
		if strike < 0.3:
			B.disc(img, blade.x + d.x * 3.0, blade.y + d.y * 3.0 - 1.8, 3.0 + wind, 2.0 + wind, hot[1])
			B.disc(img, blade.x + d.x * 3.0 - 0.4, blade.y + d.y * 3.0 - 2.2, 1.8 + wind, 1.2 + wind * 0.8, hot[2 if wind < 0.6 else 3])
	for a: Array in [[sh + Vector2(-4.0, 1.0), hl, 0], [sh + Vector2(4.0, 1.0), hr, 1]]:
		var to: Vector2 = a[1]
		B.line(img, a[0] as Vector2, to, _basalt[int(a[2]) + 1], 3 if chief else 2)
		B.rect(img, roundi(to.x) - 1, roundi(to.y) - 1, 3, 3, _iron[1])
		B.rect(img, roundi(to.x), roundi(to.y) - 1, 2, 2, hot[2])

	# Hombreras de roca
	for side: int in [-1, 1]:
		var at := Vector2(sh.x + float(side) * (6.4 if chief else 5.4), sh.y + 0.6)
		B.blob(img, at.x, at.y, 4.0, 3.2, _basalt, 0.12)
		B.px(img, roundi(at.x + float(side)), roundi(at.y) - 3, _basalt[3 if side < 0 else 2])
		B.line(img, at + Vector2(-1.0, 0.0), at + Vector2(1.0, 1.0), hot[1])

	# Yelmo de horno: caja redondeada, reja ardiendo y su chimenea
	var hd := Vector2(sh.x + 0.5 - hurt, sh.y - 5.0 + hurt * 0.8)
	var hx: int = roundi(hd.x) - 5
	var hy: int = roundi(hd.y) - 5
	if not chief:
		B.rect(img, hx + 1, hy - 5, 4, 6, _iron[1])
		B.rect(img, hx + 1, hy - 5, 1, 6, _iron[2])
		B.rect(img, hx, hy - 6, 6, 2, _rust[2])
		B.rect(img, hx + 1, hy - 6, 4, 1, hot[1])
		pipes.append(Vector2(float(hx) + 3.0, float(hy) - 7.0))
	for y: int in range(10):
		var cut: int = 2 if y == 0 else (1 if y == 1 or y == 9 else 0)
		for x: int in range(cut, 11 - cut):
			B.px(img, hx + x, hy + y, _iron[3 if y < 2 and x < 7 else (2 if x < 3 else (1 if x < 9 else 0))])
	B.rect(img, hx, hy + 3, 11, 1, _rust[2])
	for bx: int in [1, 5, 9]:
		B.px(img, hx + bx, hy + 3, _rust[3])
	B.rect(img, hx + 3, hy + 5, 7, 3, B.INK)
	match int(p.get("eyes", 0)):
		1:
			B.rect(img, hx + 3, hy + 6, 7, 1, hot[0])
		2:
			for ox: int in [3, 7]:
				B.line(img, Vector2(float(hx + ox), float(hy + 5)), Vector2(float(hx + ox + 2), float(hy + 7)), hot[2])
		_:
			B.rect(img, hx + 3, hy + 5, 7, 3, hot[1] if wind + strike < 0.5 else hot[2])
			for ox: int in [4, 8]:
				B.rect(img, hx + ox, hy + 5, 1, 2, hot[3])
			for ox: int in [5, 7]:
				B.rect(img, hx + ox - (0 if ox == 5 else 1), hy + 5, 1, 3, B.INK)
	if chief:
		# Visera levantada y barba de ceniza al rojo
		B.rect(img, hx - 1, hy + 1, 13, 2, _rust[1])
		B.rect(img, hx - 1, hy + 1, 9, 1, _rust[3])
		for i: int in range(5):
			B.rect(img, hx + 3 + i / 2, hy + 9 + i, 6 - i, 1, _iron[2] if i < 3 else hot[1])
	B.outline(img)

	for at: Vector2 in pipes:
		_smoke(img, at, t, 0.7)
	if dead:
		return img
	_embers(img, Vector2(cx + sway, g), t, 3, 7.0, 4.0, hot)
	var tip: Vector2 = hr + Vector2(1.5, -4.0)
	if chief:
		tip = hr + (hr - hl).normalized() * 8.0
	if wind > 0.0:
		if not chief:
			B.disc(img, tip.x, tip.y, 1.4 + wind * 2.4, 1.4 + wind * 2.4, hot[1])
			B.disc(img, tip.x, tip.y, 0.6 + wind * 1.3, 0.6 + wind * 1.3, hot[3])
		_embers(img, tip, t * 2.0, 6, 5.0, 7.0, hot)
	elif strike > 0.1:
		var reach: float = 2.0 + (1.0 - strike) * 5.0
		for i: int in range(10):
			var a: float = float(i) * TAU / 10.0
			B.rect(img, roundi(tip.x + cos(a) * reach), roundi(tip.y + 3.0 + sin(a) * reach), 2 if strike > 0.6 else 1, 1, hot[2 if i % 2 == 0 else 1])
	return img


# --- Sima Cristalina ------------------------------------------------------------------------

# Carámbano hacia abajo, de ancho 2 y punta de 1.
static func _icicle(img: Image, x: int, y: int, length: int) -> void:
	for i: int in range(length):
		B.px(img, x, y + i, _snow[3] if i == 0 else _frost[3])
		if i < length - 2:
			B.px(img, x + 1, y + i, _frost[2])


## Acólito común: hábito azul escarchado, capucha con carámbanos y una esquirla que lo ronda.
static func _icebound(p: Dictionary) -> Image:
	var img: Image = B.canvas(34, 38)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var wave: float = sin(t * TAU)
	var lean: float = _f(p, "lean") + move * 1.5 - wind * 1.2 + strike * 2.0
	var cx: float = 16.0
	var g: float = 34.0 + wave * 0.9 - strike * 1.5 + wind
	var sway: float = -move * 2.6 + cos(t * TAU) + hurt * 2.6 - strike * 2.6
	var top := Vector2(cx, g - 15.0)
	var sh := Vector2(cx + lean, g - 13.4)

	var orbit: float = t * TAU + 0.6
	var shard := Vector2(cx + cos(orbit) * 12.5, g - 12.0 + sin(orbit) * 3.6)
	var calm: bool = wind + strike + hurt <= 0.0
	if calm and sin(orbit) < 0.0:
		_shard(img, shard)

	var mids: PackedFloat32Array = _robe(img, top, 15, 3.8, 7.2, lean, sway, t, _frost, [_frost[2], _rime[2]], 0.8)
	# Escarcha que trepa desde el bajo y estola blanca
	for i: int in range(4, 13):
		var y: int = roundi(top.y) + i
		B.rect(img, roundi(mids[i]), y, 2, 1, _frost[3] if i % 4 != 0 else _frost[0])
		if i > 8:
			for x: int in range(-6, 7):
				if (x * 5 + i * 3) % 11 == 0:
					B.px(img, roundi(mids[i]) + x, y, _rime[1])
	for x: int in [-6, -3, 2, 5]:
		_icicle(img, roundi(mids[14]) + x, roundi(g) - 1, 3 if x % 2 == 0 else 2)

	var hl: Vector2 = (sh + Vector2(-3.0, 6.0 + wave * 0.6)).lerp(sh + Vector2(-2.0, -1.0), wind).lerp(sh + Vector2(4.0, 1.0), strike) + Vector2(-3.0, -4.0) * hurt
	var hr: Vector2 = (sh + Vector2(5.0, 6.0 - wave * 0.6)).lerp(sh + Vector2(6.0, -3.0), wind).lerp(sh + Vector2(9.0, 0.0), strike) + Vector2(3.0, -5.0) * hurt
	for a: Array in [[sh + Vector2(-3.0, 0.0), hl, 0], [sh + Vector2(3.0, 0.0), hr, 1]]:
		var to: Vector2 = a[1]
		B.line(img, a[0] as Vector2, to, _frost[int(a[2]) + 1], 2)
		B.rect(img, roundi(to.x) - 1, roundi(to.y) - 1, 3, 3, _frost[int(a[2])])
		_icicle(img, roundi(to.x) - 1, roundi(to.y) + 2, 3)
		B.rect(img, roundi(to.x), roundi(to.y) - 1, 2, 2, _snow[3])

	B.blob(img, sh.x, sh.y, 6.0, 2.8, _rime)
	_hood(img, Vector2(sh.x + 0.5 - hurt, sh.y - 5.0 + hurt * 0.8), sway, p, dead)
	if calm and sin(orbit) >= 0.0:
		_shard(img, shard)
	B.outline(img, Color("#0e1a3a"))
	_ice_magic(img, hr, t, wind, strike)
	return img


static func _shard(img: Image, at: Vector2) -> void:
	var x: int = roundi(at.x)
	var y: int = roundi(at.y)
	B.rect(img, x, y - 2, 1, 5, _snow[3])
	B.rect(img, x + 1, y - 1, 1, 3, _frost[3])
	B.px(img, x - 1, y, _frost[2])


# Capucha helada: borde de escarcha, carámbanos en la visera y barba corta.
static func _hood(img: Image, hd: Vector2, sway: float, p: Dictionary, dead: bool) -> void:
	var tip: Vector2 = hd + Vector2(-6.0 + sway * 0.4, -4.0 - sway * 0.2 + _f(p, "wind"))
	B.line(img, hd + Vector2(-1.0, -4.0), tip, _frost[2], 2)
	_icicle(img, roundi(tip.x) - 1, roundi(tip.y), 4)
	B.blob(img, hd.x, hd.y, 5.4, 5.2, _frost, 0.1)
	B.line(img, hd + Vector2(-3.0, -4.0), hd + Vector2(2.0, -5.0), _snow[3])
	B.disc(img, hd.x + 0.8, hd.y + 0.8, 3.5, 3.5, Color("#0b1a40"))
	_eyes(img, roundi(hd.x) - 1, roundi(hd.y), p, dead)
	# Barba
	B.rect(img, roundi(hd.x) - 1, roundi(hd.y) + 3, 5, 2, _snow[2])
	B.rect(img, roundi(hd.x), roundi(hd.y) + 5, 3, 1, _snow[1])
	B.px(img, roundi(hd.x) + 1, roundi(hd.y) + 6, _snow[2])
	# Carámbanos de la visera
	for i: int in range(4):
		B.rect(img, roundi(hd.x) + [-3, -1, 2, 4][i], roundi(hd.y) - 3, 1, [4, 2, 1, 3][i], _snow[3])


static func _eyes(img: Image, ex: int, ey: int, p: Dictionary, dead: bool) -> void:
	var glow: Color = Color("#7df0ff") if not dead else Color("#4a7a9c")
	match int(p.get("eyes", 0)):
		1:
			B.rect(img, ex, ey + 1, 4, 1, _frost[1])
		2:
			B.px(img, ex, ey, glow)
			B.px(img, ex + 3, ey + 1, glow)
		_:
			for ox: int in [0, 3]:
				B.rect(img, ex + ox, ey, 1, 2, glow)
				B.px(img, ex + ox, ey, Color.WHITE)


# Cristal que crece en el aviso y estalla en esquirlas al soltarlo.
static func _ice_magic(img: Image, hand: Vector2, t: float, wind: float, strike: float) -> void:
	if wind > 0.0:
		var o: Vector2 = hand + Vector2(1.0, -5.0)
		var r: float = 2.0 + wind * 3.0
		for d: Vector2 in [Vector2(1.0, 0.0), Vector2(0.5, 0.86), Vector2(-0.5, 0.86)]:
			B.line(img, o - d * r, o + d * r, _frost[3])
		B.disc(img, o.x + 0.5, o.y + 0.5, 0.8 + wind * 1.4, 0.8 + wind * 1.4, Color.WHITE)
		for i: int in range(5):
			var a: float = float(i) * TAU / 5.0 + t * 9.0
			B.px(img, roundi(o.x + cos(a) * (9.0 - wind * 3.0)), roundi(o.y + sin(a) * (9.0 - wind * 3.0)), _frost[3])
	elif strike > 0.1:
		var o: Vector2 = hand + Vector2(2.0, 0.0)
		var r: float = 3.0 + (1.0 - strike) * 5.0
		for i: int in range(8):
			var d := Vector2.from_angle(float(i) * TAU / 8.0)
			B.line(img, o + d * (r - 2.0), o + d * r, _snow[3] if i % 2 == 0 else _frost[3])


## Guardián de la Sima: un ermitaño encorvado que se heló donde vivía. Barba larga de hielo, manto
## nevado, el petate a la espalda y un farol de hielo colgando del cayado.
static func _hermit(p: Dictionary) -> Image:
	var img: Image = B.canvas(62, 46)
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var wind: float = _f(p, "wind")
	var strike: float = _f(p, "strike")
	var hurt: float = _f(p, "hurt")
	var dead: bool = _f(p, "dying") > 0.0
	var wave: float = sin(t * TAU)
	var lean: float = _f(p, "lean") + 2.0 + move - wind * 2.6 + strike * 2.4
	var cx: float = 28.0
	var g: float = 44.0
	var dip: float = wave * 0.6 * (1.0 - move) + absf(sin(t * TAU)) * -1.2 * move + wind * -1.0 + strike * 1.6 + hurt
	var sway: float = -move * 1.4 + cos(t * TAU) * 0.5 + hurt * 1.6
	var rows: int = 17
	var top := Vector2(cx, g - 19.0 + dip)
	var sh := Vector2(cx + lean, top.y + 2.0)

	# Botas envueltas en trapos: camina, no flota
	for side: int in [-1, 1]:
		var ph: float = t + (0.5 if side > 0 else 0.0)
		var fx: int = roundi(cx + float(side) * 3.6 + cos(ph * TAU) * 2.4 * move)
		var fy: int = roundi(g - maxf(0.0, sin(ph * TAU)) * 2.6 * move)
		B.rect(img, fx - 2, fy - 4, 4, 4, _wood[1])
		B.rect(img, fx - 2, fy - 3, 4, 1, _snow[1])
		B.rect(img, fx - 2, fy - 1, 6, 2, _wood[0])

	# Petate y cazo a la espalda
	B.blob(img, sh.x - 8.0, sh.y + 3.6, 5.6, 6.6, _wood)
	B.rect(img, roundi(sh.x) - 13, roundi(sh.y) + 3, 9, 1, _wood[0])
	B.blob(img, sh.x - 8.4, sh.y - 3.4, 6.0, 2.6, _frost)
	B.rect(img, roundi(sh.x) - 13, roundi(sh.y) - 6, 9, 1, _snow[3])
	B.rect(img, roundi(sh.x) - 13, roundi(sh.y) + 8, 4, 3, _iron[2])
	for x: int in [-12, -9, -6]:
		_icicle(img, roundi(sh.x) + x, roundi(sh.y) - 1, 4 if x == -9 else 3)

	var mids: PackedFloat32Array = _robe(img, top, rows, 5.4, 8.0, lean, sway, t, _frost, [_frost[2], _rime[2]], 0.7)
	# Remiendo, cuerda y escarcha del bajo
	B.rect(img, roundi(mids[11]) - 6, roundi(top.y) + 10, 4, 4, _frost[0])
	B.rect(img, roundi(mids[11]) - 5, roundi(top.y) + 11, 2, 2, _frost[2])
	for i: int in range(11, rows - 1):
		for x: int in range(-7, 8):
			if (x * 5 + i * 3) % 11 == 0:
				B.px(img, roundi(mids[i]) + x, roundi(top.y) + i, _rime[1])
	B.rect(img, roundi(mids[9]) - 6, roundi(top.y) + 9, 13, 1, _wood[3])
	for x: int in [-7, -3, 2, 6]:
		_icicle(img, roundi(mids[rows - 1]) + x, roundi(top.y) + rows - 2, 3)

	# Cayado con el farol: lo alza al cargar y lo adelanta al soltar
	var hr: Vector2 = (sh + Vector2(10.0, 6.0 + wave * 0.4)).lerp(sh + Vector2(9.0, -1.0), wind).lerp(sh + Vector2(12.0, 5.0), strike) + Vector2(2.0, -3.0) * hurt
	var tilt: float = 0.08 + wind * -0.12 + strike * 0.42 + hurt * 0.3 + move * 0.05 * wave
	var up := Vector2(sin(tilt), -cos(tilt))
	var head: Vector2 = hr + up * 17.0
	var foot: Vector2 = hr - up * 14.0
	foot.y = minf(foot.y, g)
	B.line(img, foot, head, _wood[1], 2)
	B.line(img, foot, head, _wood[2])
	var crook: Vector2 = head + Vector2(5.0, 0.0)
	B.line(img, head, head + Vector2(2.0, -2.0), _wood[2], 2)
	B.line(img, head + Vector2(2.0, -2.0), crook, _wood[2], 2)
	var lamp: Vector2 = crook + Vector2(cos(t * TAU) * 0.8 - move * 0.8 + strike * 1.5, 5.0)
	B.line(img, crook, lamp + Vector2(0.0, -2.0), _iron[2])
	var lx: int = roundi(lamp.x)
	var ly: int = roundi(lamp.y)
	B.rect(img, lx - 3, ly - 2, 7, 8, _iron[1])
	B.rect(img, lx - 2, ly - 3, 5, 1, _snow[3])
	B.rect(img, lx - 2, ly - 1, 5, 6, _frost[2] if not dead else _frost[1])
	if not dead:
		B.rect(img, lx - 1, ly, 3, 4, _frost[3] if wind < 0.5 else Color.WHITE)
		B.rect(img, lx, ly + 1, 1, 2, Color.WHITE)

	# Manto de piel con nieve en los hombros
	B.blob(img, sh.x, sh.y + 1.6, 8.8, 4.6, _wood)
	for i: int in range(6):
		B.rect(img, roundi(sh.x) - 8 + i * 3, roundi(sh.y) + 5 + i % 2, 2, 2, _wood[2 if i < 3 else 1])
	B.blob(img, sh.x - 1.0, sh.y - 0.8, 7.4, 2.2, _snow, 0.2)

	# Brazos
	var hl: Vector2 = (sh + Vector2(1.0, 9.0)).lerp(sh + Vector2(5.0, 1.0), wind).lerp(sh + Vector2(9.0, 3.0), strike) + Vector2(-5.0, -4.0) * hurt
	for a: Array in [[sh + Vector2(-4.0, 3.0), hl, 1], [sh + Vector2(5.0, 3.0), hr, 1]]:
		var to: Vector2 = a[1]
		B.line(img, a[0] as Vector2, to, _frost[int(a[2])], 3)
		B.rect(img, roundi(to.x) - 2, roundi(to.y) - 1, 4, 3, _snow[1])
		B.rect(img, roundi(to.x) - 1, roundi(to.y) - 1, 3, 2, Color("#9cc8e8"))

	# Cabeza hundida entre los hombros: capucha nevada, nariz y barba de hielo hasta la cintura
	var hd := Vector2(sh.x + 2.6 - hurt, sh.y - 4.4 + hurt * 0.8 + wind * -0.6)
	B.blob(img, hd.x, hd.y, 6.6, 6.2, _frost, 0.05)
	B.blob(img, hd.x - 1.4, hd.y - 4.6, 5.0, 2.2, _snow, 0.2)
	B.disc(img, hd.x + 1.6, hd.y + 1.0, 4.4, 4.2, Color("#0b1a40"))
	B.rect(img, roundi(hd.x) - 1, roundi(hd.y) + 1, 6, 3, Color("#5f93c4"))
	B.rect(img, roundi(hd.x) - 1, roundi(hd.y) - 1, 2, 1, _snow[3])
	B.rect(img, roundi(hd.x) + 3, roundi(hd.y) - 1, 2, 1, _snow[3])
	_eyes(img, roundi(hd.x), roundi(hd.y), p, dead)
	B.rect(img, roundi(hd.x) + 2, roundi(hd.y) + 1, 2, 2, Color("#c8e8fa"))
	var blow: float = -move * 1.6 + cos(t * TAU) * 0.6 - strike * 2.0 + hurt * 2.0
	for i: int in range(12):
		var v: float = float(i) / 11.0
		var mid: float = hd.x + 2.0 + blow * v
		var half: float = 3.8 * (1.0 - v * v) + 0.6
		for x: int in range(roundi(mid - half), roundi(mid + half)):
			var strand: int = posmod(x - roundi(mid), 3)
			B.px(img, x, roundi(hd.y) + 3 + i, _rime[3 if strand == 0 else (2 if strand == 1 else 1)])
	for i: int in range(4):
		B.rect(img, roundi(hd.x) + [-3, -1, 2, 5][i], roundi(hd.y) - 3, 1, [4, 1, 1, 3][i], _snow[3])
	B.outline(img, Color("#0e1a3a"))

	if dead:
		return img
	# Vaho y destellos del farol
	var breath: float = fposmod(t * 1.0, 1.0)
	if wind + strike + hurt <= 0.0 and breath < 0.7:
		B.rect(img, roundi(hd.x + 7.0 + breath * 5.0), roundi(hd.y + 3.0 - breath * 2.0), 2, 1, Color(0.85, 0.96, 1.0, 0.7 - breath * 0.7))
	for i: int in range(3):
		var a: float = t * TAU + float(i) * TAU / 3.0
		B.px(img, roundi(lamp.x + cos(a) * 6.0), roundi(lamp.y + 1.0 + sin(a) * 6.0), _snow[3])
	if wind > 0.0:
		var r: float = 4.0 + wind * 4.0
		for i: int in range(6):
			var d := Vector2.from_angle(float(i) * TAU / 6.0 + t)
			B.line(img, lamp + d * (r - 2.0) + Vector2(0.0, 1.0), lamp + d * r + Vector2(0.0, 1.0), _frost[3])
	elif strike > 0.1:
		_ice_magic(img, lamp, t, 0.0, strike)
	return img


# --- Disparos -------------------------------------------------------------------------------

static func _shot(id: String) -> Image:
	var size: Vector2i = SHOTS[id]
	var img: Image = B.canvas(size.x, size.y)
	match id:
		"proj_ember":
			# Carbón encendido: gira, así que es redondo
			B.disc(img, 6.0, 6.0, 4.4, 4.4, _lava[0])
			B.disc(img, 6.0, 6.0, 3.4, 3.4, _lava[1])
			B.disc(img, 6.0, 6.0, 2.0, 2.0, _lava[3])
			for at: Vector2i in [Vector2i(3, 3), Vector2i(8, 4), Vector2i(4, 8)]:
				B.px(img, at.x, at.y, _basalt[0])
		"proj_slag":
			# Goterón de colada, con la cola hacia atrás
			_jet(img, Vector2(9.0, 5.0), Vector2(-1.0, 0.0), 7.0, 3.0, _lava)
			B.disc(img, 9.4, 5.0, 3.0, 3.0, _lava[2])
			B.disc(img, 9.8, 5.0, 1.8, 1.8, _lava[3])
		_:
			# Copo de seis puntas
			for i: int in range(3):
				var d: Vector2 = Vector2.from_angle(float(i) * PI / 3.0) * 4.4
				B.line(img, Vector2(5.5, 5.5) - d, Vector2(5.5, 5.5) + d, _frost[2 if i > 0 else 3])
			B.disc(img, 6.0, 6.0, 2.8, 2.8, _frost[3])
			B.disc(img, 6.0, 6.0, 1.6, 1.6, Color.WHITE)
	B.outline(img, Color("#2a0a0c") if id != "proj_frost" else Color("#0e1a3a"))
	return img
