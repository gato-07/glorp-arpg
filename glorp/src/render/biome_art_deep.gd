class_name BiomeArtDeep
extends RefCounted
## Variantes de props lejanos y subterráneos (ver PropVariants): dunas, colmena, archivo, cavernas y
## fábrica. Se dibuja en varios hilos: aquí no hay variables estáticas. Luz de arriba a la izquierda.
## Una rampa de aquí es [fondo, sombra, medio, luz, brillo]. El pie cae a FOOT px del borde inferior.

const FOOT: float = 4.0


static func register_variants() -> void:
	_register_dunes()
	_register_hive()
	_register_archive()
	_register_caves()
	_register_factory()


# --- Herramientas --------------------------------------------------------------------------

static func _r5(mid: Color, depth: float = 1.0) -> Array[Color]:
	return [
		mid.darkened(0.62 * depth).lerp(Color("#1c1236"), 0.24),
		mid.darkened(0.36 * depth).lerp(Color("#2a1b4a"), 0.16),
		mid,
		mid.lightened(0.24 * depth).lerp(Color("#fff2c8"), 0.10),
		mid.lightened(0.52 * depth).lerp(Color("#fffbe8"), 0.22),
	]


static func _pulse(f: int, count: int = 6) -> float:
	return 0.5 - 0.5 * cos(TAU * float(f) / float(count))


static func _pick(r: Array[Color], k: int) -> Color:
	return r[clampi(k, 0, 4)]


static func _line(img: Image, x0: float, y0: float, x1: float, y1: float, c: Color, thick: int = 1) -> void:
	PixelBrush.line(img, Vector2(x0, y0), Vector2(x1, y1), c, thick)


static func _path(img: Image, pts: Array[Vector2], c: Color, thick: int = 1) -> void:
	for i: int in range(pts.size() - 1):
		PixelBrush.line(img, pts[i], pts[i + 1], c, thick)


## Grieta con relieve: trazo oscuro y su labio claro debajo a la derecha.
static func _crack(img: Image, pts: Array[Vector2], r: Array[Color]) -> void:
	for i: int in range(pts.size() - 1):
		PixelBrush.line(img, pts[i] + Vector2(1, 0), pts[i + 1] + Vector2(1, 0), r[3])
	_path(img, pts, r[0])


static func _face(img: Image, pts: Array[Vector2], c: Color) -> void:
	BiomeKit.poly(img, PackedVector2Array(pts), c)


## Una fila de un cuerpo redondo: luz a la izquierda, sombra propia a la derecha. `k` sube o baja el tono.
static func _span(img: Image, x: int, y: int, w: int, r: Array[Color], k: int = 0) -> void:
	if w <= 0:
		return
	PixelBrush.rect(img, x, y, w, 1, _pick(r, 2 + k))
	PixelBrush.rect(img, x, y, maxi(1, w * 34 / 100), 1, _pick(r, 3 + k))
	if w >= 6:
		PixelBrush.rect(img, x + maxi(1, w / 8), y, maxi(1, w / 12), 1, _pick(r, 4 + k))
	if w >= 3:
		var d: int = maxi(1, w * 36 / 100)
		PixelBrush.rect(img, x + w - d, y, d, 1, _pick(r, 1 + k))
	if w >= 7:
		var e: int = maxi(1, w * 13 / 100)
		PixelBrush.rect(img, x + w - e, y, e, 1, _pick(r, k))


## Cuerpo de revolución: cada clave es (fila, centro, medio ancho). Lo que se abre hacia abajo recibe luz.
static func _lathe(img: Image, keys: Array[Vector3], r: Array[Color], tone: int = 0) -> void:
	for i: int in range(keys.size() - 1):
		var a: Vector3 = keys[i]
		var b: Vector3 = keys[i + 1]
		var tall: float = maxf(1.0, b.x - a.x)
		var slope: float = (b.z - a.z) / tall
		var k: int = tone + (1 if slope > 0.9 else (-1 if slope < -0.7 else 0))
		for y: int in range(roundi(a.x), roundi(b.x)):
			var t: float = (float(y) - a.x) / tall
			var half: float = lerpf(a.z, b.z, t)
			_span(img, roundi(lerpf(a.y, b.y, t) - half), y, maxi(1, roundi(half * 2.0)), r, k)


## Montículo al pie (arena, cera, roca): loma principal, otra delante y ondas.
static func _mound(img: Image, cx: float, cy: float, rx: float, ry: float, mid: Color) -> void:
	var r: Array[Color] = PixelBrush.ramp(mid, 0.8)
	cy = minf(cy, float(img.get_height()) - 1.0 - ry)
	PixelBrush.blob(img, cx, cy, rx, ry, r)
	PixelBrush.blob(img, cx - rx * 0.34, cy + ry * 0.12, rx * 0.52, ry * 0.62, r, 0.18)
	PixelBrush.rect(img, roundi(cx + rx * 0.15), roundi(cy + ry * 0.25), roundi(rx * 0.4), 1, r[0])
	PixelBrush.rect(img, roundi(cx - rx * 0.1), roundi(cy - ry * 0.35), roundi(rx * 0.35), 1, r[3])


## Prisma facetado de `foot` a `tip`: cara clara, arista viva, cara oscura y punta tallada. `shine` es la
## altura (0..1) del destello que lo recorre; negativa, sin destello.
static func _prism(img: Image, foot: Vector2, tip: Vector2, w: float, r: Array[Color], shine: float = -1.0, blunt: float = 0.72) -> void:
	var n: int = maxi(1, roundi(foot.y - tip.y))
	for i: int in range(n + 1):
		var t: float = float(i) / float(n)
		var c: Vector2 = foot.lerp(tip, t)
		var body: float = w * (0.86 + 0.14 * t)
		if t > blunt:
			body *= maxf(0.0, (1.0 - t) / (1.0 - blunt))
		var full: int = maxi(1, roundi(body))
		var x: int = roundi(c.x - w * 0.5 + (w - body) * 0.30)
		var lit: int = maxi(1, roundi(body * 0.42))
		var up: int = 1 if shine >= 0.0 and absf(t - shine) < 0.09 else 0
		PixelBrush.rect(img, x, roundi(c.y), full, 1, _pick(r, 1 + up))
		PixelBrush.rect(img, x, roundi(c.y), lit, 1, _pick(r, 3 + up))
		if t > blunt:
			PixelBrush.rect(img, x + lit / 2, roundi(c.y), maxi(1, lit - lit / 2), 1, r[4])
		if full >= 4:
			PixelBrush.px(img, x + lit, roundi(c.y), _pick(r, (3 if t > blunt else 2) + up))
			PixelBrush.px(img, x + full - 1, roundi(c.y), _pick(r, up))
		if full >= 6 and t > 0.08 and t < blunt:
			PixelBrush.px(img, x + 1, roundi(c.y), _pick(r, 4))


static func _done(img: Image) -> Image:
	PixelBrush.outline(img)
	return img


# --- Dunas de Vidrio -----------------------------------------------------------------------

const GLASS5: Array[Color] = [Color("#0f3a48"), Color("#17626c"), Color("#2fa8a4"), Color("#7cf0e4"), Color("#e0fff8")]
const CRUST5: Array[Color] = [Color("#2e2a3c"), Color("#4c4452"), Color("#77666a"), Color("#a48c84"), Color("#d6bea6")]


static func _register_dunes() -> void:
	PropVariants.register("prop_fulgurite", 4, _fulgurite, {"frames": 6, "tone": 0.0, "foot": FOOT, "tall": true, "low": 2, "each": [
		{"size": Vector2i(40, 58), "light": Vector2(19, 26), "shadow": Vector2(1.5, 0.95)},
		{"size": Vector2i(46, 44), "light": Vector2(24, 10), "shadow": Vector2(1.9, 0.95)},
		{"size": Vector2i(38, 30), "light": Vector2(14, 14), "shadow": Vector2(1.6, 0.95)},
		{"size": Vector2i(44, 50), "light": Vector2(22, 30), "shadow": Vector2(1.8, 0.95)},
	]})
	PropVariants.register("prop_glass_shard", 4, _glass_shard, {"frames": 6, "tone": 0.0, "foot": FOOT})
	PropVariants.register("prop_dune_column", 4, _dune_column, {"foot": FOOT, "tall": true, "low": 2, "each": [
		{"size": Vector2i(32, 68), "shadow": Vector2(1.4, 1.0)}, {"size": Vector2i(36, 50), "shadow": Vector2(1.5, 1.0)},
		{"size": Vector2i(48, 28), "shadow": Vector2(2.0, 0.95)}, {"size": Vector2i(34, 62), "shadow": Vector2(1.4, 1.0)},
	]})
	PropVariants.register("prop_glass_lamp", 3, _glass_lamp, {"frames": 6, "tone": 0.0, "foot": FOOT, "weights": [2.0, 1.0, 1.0], "each": [
		{"light": Vector2(12, 13)}, {"light": Vector2(21, 19)}, {"light": Vector2(12, 11)},
	]})
	PropVariants.register("prop_dune_statue", 2, _dune_statue, {"foot": FOOT, "tall": true, "each": [{"size": Vector2i(48, 54)}, {"size": Vector2i(42, 50)}]})
	PropVariants.register("prop_buried_arch", 2, _buried_arch, {"foot": FOOT, "tall": true, "size": Vector2i(68, 62)})


## Rayo hecho piedra: corteza de arena fundida, con el vidrio vivo asomando por la herida.
static func _bolt_arm(img: Image, pts: Array[Vector2], w0: float, w1: float) -> void:
	var n: int = pts.size() - 1
	var shell: Array[Color] = [CRUST5[0], CRUST5[1], CRUST5[2], CRUST5[3]]
	for i: int in range(n):
		var a: float = lerpf(w0, w1, float(i) / float(n))
		var b: float = lerpf(w0, w1, float(i + 1) / float(n))
		BiomeKit.taper(img, pts[i], pts[i + 1], a, b, shell)
	for i: int in range(n):
		var w: float = lerpf(w0, w1, (float(i) + 0.5) / float(n))
		if w >= 3.5:
			PixelBrush.line(img, pts[i], pts[i + 1], GLASS5[1], 2)
		PixelBrush.line(img, pts[i], pts[i + 1], GLASS5[2] if w >= 2.5 else GLASS5[3])
		# Púa de vidrio en cada quiebro
		if i > 0 and w >= 2.5:
			var side: float = 1.0 if i % 2 == 0 else -1.0
			PixelBrush.line(img, pts[i] + Vector2(side * w * 0.5, 0), pts[i] + Vector2(side * (w * 0.5 + 3.0), -3), GLASS5[3])


static func _bolt_run(img: Image, pts: Array[Vector2], at: float) -> void:
	var s: float = clampf(at, 0.0, 0.999) * float(pts.size() - 1)
	var k: int = int(s)
	var p: Vector2 = pts[k].lerp(pts[k + 1], s - float(k))
	PixelBrush.disc(img, p.x + 0.5, p.y + 0.5, 1.8, 2.4, GLASS5[4])
	PixelBrush.line(img, p, pts[k].lerp(pts[k + 1], maxf(0.0, s - float(k) - 0.6)), GLASS5[3])


static func _fulgurite(v: int, f: int) -> Image:
	var run: float = float(f) / 5.0
	if v == 1:
		# Arco: el rayo rebotó y volvió a clavarse
		var img: Image = PixelBrush.canvas(46, 44)
		var arc: Array[Vector2] = [Vector2(8, 38), Vector2(11, 27), Vector2(8, 18), Vector2(16, 9), Vector2(24, 11), Vector2(32, 7), Vector2(37, 18), Vector2(34, 27), Vector2(38, 38)]
		_bolt_arm(img, [Vector2(16, 9), Vector2(13, 5), Vector2(15, 1)], 3.0, 1.0)
		_bolt_arm(img, [Vector2(32, 7), Vector2(38, 4), Vector2(41, 1)], 3.0, 1.0)
		_bolt_arm(img, [Vector2(37, 18), Vector2(42, 15), Vector2(43, 9)], 2.5, 1.0)
		_bolt_arm(img, arc, 7.0, 6.0)
		_bolt_run(img, arc, run)
		_mound(img, 9.0, 38.5, 8.5, 3.6, FarProps.SAND)
		_mound(img, 37.0, 38.5, 8.0, 3.4, FarProps.SAND)
		_prism(img, Vector2(19, 40), Vector2(22, 33), 3.0, GLASS5)
		return _done(img)
	if v == 2:
		# Tocón hueco, con el trozo que se le cayó
		var img: Image = PixelBrush.canvas(38, 30)
		_bolt_arm(img, [Vector2(15, 25), Vector2(12, 17), Vector2(15, 9)], 13.0, 9.0)
		_face(img, [Vector2(10, 11), Vector2(12, 4), Vector2(14, 8), Vector2(17, 3), Vector2(20, 10), Vector2(15, 13)], CRUST5[2])
		_line(img, 11, 9, 12, 5, CRUST5[4])
		PixelBrush.disc(img, 15.0, 10.5, 3.6, 2.4, GLASS5[0])
		PixelBrush.disc(img, 15.0, 11.0, 2.6, 1.6, GLASS5[3].lerp(GLASS5[4], _pulse(f)))
		_line(img, 13, 14, 12, 18, GLASS5[3])
		_line(img, 12, 18, 14, 23, GLASS5[2])
		_bolt_arm(img, [Vector2(23, 25), Vector2(28, 22), Vector2(35, 23)], 6.0, 3.0)
		_line(img, 28, 22, 30, 17, CRUST5[2], 2)
		PixelBrush.disc(img, 23.0, 25.0, 2.0, 2.2, GLASS5[1])
		PixelBrush.px(img, 22, 24, GLASS5[3])
		_mound(img, 14.0, 25.5, 12.0, 3.2, FarProps.SAND)
		return _done(img)
	if v == 3:
		# Garra: tres ramas de un mismo cráter
		var img: Image = PixelBrush.canvas(44, 50)
		var mid: Array[Vector2] = [Vector2(22, 44), Vector2(25, 34), Vector2(20, 25), Vector2(24, 15), Vector2(21, 2)]
		var left: Array[Vector2] = [Vector2(16, 44), Vector2(9, 35), Vector2(10, 26), Vector2(4, 18), Vector2(5, 9)]
		var right: Array[Vector2] = [Vector2(28, 44), Vector2(35, 37), Vector2(33, 28), Vector2(39, 20), Vector2(38, 12)]
		_bolt_arm(img, [Vector2(24, 15), Vector2(29, 11), Vector2(30, 5)], 2.6, 1.0)
		_bolt_arm(img, mid, 8.0, 2.0)
		_bolt_arm(img, left, 6.5, 1.6)
		_bolt_arm(img, right, 6.5, 1.6)
		_bolt_run(img, [mid, left, right][f % 3], 0.25 + 0.6 * run)
		_mound(img, 22.0, 44.0, 19.0, 4.4, FarProps.SAND)
		PixelBrush.disc(img, 22.0, 43.5, 9.0, 2.0, GLASS5[1])
		PixelBrush.disc(img, 21.0, 43.2, 6.0, 1.1, GLASS5[2].lerp(GLASS5[3], _pulse(f)))
		return _done(img)
	# Árbol del rayo: tronco quebrado con copa de ramas
	var img: Image = PixelBrush.canvas(40, 58)
	var trunk: Array[Vector2] = [Vector2(18, 52), Vector2(23, 42), Vector2(16, 33), Vector2(21, 22), Vector2(17, 13), Vector2(20, 2)]
	_bolt_arm(img, [Vector2(23, 42), Vector2(31, 35), Vector2(30, 27), Vector2(36, 20)], 5.0, 1.2)
	_bolt_arm(img, [Vector2(30, 27), Vector2(26, 21)], 2.0, 1.0)
	_bolt_arm(img, [Vector2(16, 33), Vector2(8, 27), Vector2(9, 18), Vector2(3, 11)], 5.0, 1.2)
	_bolt_arm(img, [Vector2(21, 22), Vector2(28, 14), Vector2(28, 6)], 3.6, 1.0)
	_bolt_arm(img, [Vector2(17, 13), Vector2(11, 8), Vector2(11, 3)], 2.6, 1.0)
	_bolt_arm(img, trunk, 9.0, 2.0)
	_bolt_run(img, trunk, run)
	_mound(img, 19.0, 52.0, 13.5, 4.2, FarProps.SAND)
	_prism(img, Vector2(29, 53), Vector2(32, 45), 3.0, GLASS5)
	_prism(img, Vector2(9, 54), Vector2(7, 48), 3.0, GLASS5)
	return _done(img)


static func _glass_shard(v: int, f: int) -> Image:
	var s: float = float(f) / 5.0
	match v:
		1:
			# Monolito vencido, rajado de arriba abajo
			var img: Image = PixelBrush.canvas(34, 44)
			_prism(img, Vector2(24, 38), Vector2(31, 24), 6.0, GLASS5, fposmod(s + 0.4, 1.0))
			_prism(img, Vector2(14, 40), Vector2(21, 3), 13.0, GLASS5, s, 0.66)
			_crack(img, [Vector2(14, 35), Vector2(18, 29), Vector2(16, 23), Vector2(21, 16)], GLASS5)
			_line(img, 18, 29, 21, 27, GLASS5[0])
			_prism(img, Vector2(7, 40), Vector2(4, 28), 5.0, GLASS5, fposmod(s + 0.7, 1.0))
			_mound(img, 16.0, 39.0, 14.0, 3.4, FarProps.SAND)
			return _done(img)
		2:
			# Lo partieron: tocón mellado y la mitad de arriba por el suelo
			var img: Image = PixelBrush.canvas(44, 32)
			_face(img, [Vector2(9, 28), Vector2(8, 13), Vector2(12, 16), Vector2(15, 5), Vector2(19, 13), Vector2(23, 9), Vector2(25, 28)], GLASS5[1])
			_face(img, [Vector2(9, 28), Vector2(8, 13), Vector2(12, 16), Vector2(15, 5), Vector2(16, 28)], GLASS5[2])
			_face(img, [Vector2(9, 28), Vector2(8, 13), Vector2(11, 15), Vector2(12, 28)], GLASS5[3])
			_line(img, 15, 6, 16, 25, GLASS5[4] if f < 3 else GLASS5[3])
			_line(img, 23, 10, 24, 24, GLASS5[0])
			_crack(img, [Vector2(19, 14), Vector2(18, 19), Vector2(21, 23)], GLASS5)
			_face(img, [Vector2(27, 28), Vector2(29, 20), Vector2(42, 25), Vector2(38, 29)], GLASS5[1])
			_face(img, [Vector2(28, 24), Vector2(29, 20), Vector2(42, 25), Vector2(38, 26)], GLASS5[3])
			_line(img, 29, 20, 40, 24, GLASS5[4] if f == 3 or f == 4 else GLASS5[3])
			_face(img, [Vector2(1, 28), Vector2(3, 22), Vector2(8, 27), Vector2(6, 30)], GLASS5[2])
			_line(img, 3, 22, 7, 26, GLASS5[4])
			_mound(img, 18.0, 28.0, 13.0, 2.8, FarProps.SAND)
			return _done(img)
		3:
			# Salpicadura: la arena saltó y se heló en corona, con el centro aún vivo
			var img: Image = PixelBrush.canvas(42, 40)
			var g4: Array[Color] = [GLASS5[1], GLASS5[2], GLASS5[3], GLASS5[4]]
			var d4: Array[Color] = [GLASS5[0], GLASS5[1], GLASS5[2], GLASS5[3]]
			for b: Array in [[17, 31, 13, 16, 20, 3, 6], [25, 31, 31, 17, 27, 7, 6], [32, 32, 40, 24, 38, 13, 6]]:
				BiomeKit.blade(img, Vector2(b[0], b[1]), Vector2(b[2], b[3]), Vector2(b[4], b[5]), b[6], 1.0, d4)
			for b: Array in [[10, 32, 2, 22, 5, 9, 7], [15, 34, 8, 25, 14, 15, 6], [28, 34, 35, 27, 31, 21, 5]]:
				BiomeKit.blade(img, Vector2(b[0], b[1]), Vector2(b[2], b[3]), Vector2(b[4], b[5]), b[6], 1.0, g4)
			_mound(img, 21.0, 35.0, 16.0, 3.4, FarProps.SAND)
			PixelBrush.disc(img, 21.0, 33.6, 9.0, 2.0, GLASS5[1])
			PixelBrush.disc(img, 20.5, 33.4, 6.0, 1.2, GLASS5[2].lerp(GLASS5[4], _pulse(f)))
			return _done(img)
	# Corona de agujas
	var img: Image = PixelBrush.canvas(36, 38)
	_prism(img, Vector2(22, 32), Vector2(27, 9), 6.0, GLASS5, fposmod(s + 0.5, 1.0))
	_prism(img, Vector2(12, 32), Vector2(8, 12), 6.0, GLASS5, fposmod(s + 0.25, 1.0))
	_prism(img, Vector2(27, 33), Vector2(34, 20), 5.0, GLASS5, fposmod(s + 0.8, 1.0))
	_prism(img, Vector2(7, 33), Vector2(1, 23), 4.0, GLASS5, fposmod(s + 0.6, 1.0))
	_prism(img, Vector2(17, 34), Vector2(18, 2), 9.0, GLASS5, s, 0.70)
	_mound(img, 17.5, 33.5, 14.0, 3.0, FarProps.SAND)
	_prism(img, Vector2(23, 35), Vector2(25, 28), 4.0, GLASS5)
	return _done(img)


## Tramo de fuste acanalado entre dos filas; (cx, medio ancho) arriba y abajo.
static func _fluted(img: Image, y0: int, y1: int, cx0: float, cx1: float, half: float, r: Array[Color]) -> void:
	_lathe(img, [Vector3(y0, cx0, half), Vector3(y1, cx1, half)], r)
	for k: float in [-0.52, -0.08, 0.34, 0.70]:
		var c: Color = r[1] if k < 0.0 else r[0]
		_line(img, cx0 + half * k, y0, cx1 + half * k, y1 - 1, c)


static func _joint(img: Image, cx: float, y: int, half: float, r: Array[Color]) -> void:
	PixelBrush.rect(img, roundi(cx - half), y, roundi(half * 2.0), 1, r[0])
	PixelBrush.rect(img, roundi(cx - half), y + 1, roundi(half * 1.3), 1, r[3])


static func _dune_column(v: int, _f: int) -> Image:
	var r: Array[Color] = _r5(FarProps.STONE)
	match v:
		1:
			# Partida y vencida, con el vidrio creciendo en la herida
			var img: Image = PixelBrush.canvas(36, 50)
			_fluted(img, 13, 44, 21.0, 14.0, 7.5, r)
			for i: int in range(14):
				PixelBrush.rect(img, 12, 12 + i, maxi(0, 17 - i * 2), 1, Color.TRANSPARENT)
			_line(img, 13, 25, 28, 13, r[4])
			_joint(img, 16.0, 34, 7.5, r)
			_prism(img, Vector2(20, 22), Vector2(15, 6), 5.0, GLASS5)
			_prism(img, Vector2(24, 20), Vector2(27, 4), 6.0, GLASS5)
			_prism(img, Vector2(17, 25), Vector2(9, 16), 4.0, GLASS5)
			_crack(img, [Vector2(20, 23), Vector2(17, 28), Vector2(19, 33)], r)
			_lathe(img, [Vector3(41, 14, 10), Vector3(45, 14, 10)], r)
			PixelBrush.rect(img, 4, 41, 16, 1, r[4])
			# El trozo de capitel que se cayó
			_face(img, [Vector2(25, 45), Vector2(25, 38), Vector2(33, 36), Vector2(35, 45)], r[1])
			_face(img, [Vector2(25, 41), Vector2(25, 38), Vector2(33, 36), Vector2(34, 39)], r[3])
			_mound(img, 17.0, 45.0, 15.5, 3.6, FarProps.SAND)
			return _done(img)
		2:
			# Tambores caídos, medio tragados por la arena
			var img: Image = PixelBrush.canvas(48, 28)
			for d: Array in [[30.0, 11.0, 14, 7.0], [17.0, 13.0, 11, 7.5]]:
				var x: int = int(d[0])
				var h: float = d[3]
				for i: int in range(int(h * 2.0)):
					var u: float = float(i) / (h * 2.0)
					var c: Color = r[4] if i == 1 else (r[3] if u < 0.3 else (r[2] if u < 0.6 else r[1]))
					if i % 4 == 3:
						c = r[1] if u < 0.6 else r[0]
					PixelBrush.rect(img, x, roundi(float(d[1]) - h) + i, int(d[2]), 1, c)
				PixelBrush.disc(img, float(x), d[1], 4.4, h, r[1])
				PixelBrush.disc(img, float(x) - 0.4, float(d[1]) - 0.4, 3.4, h - 1.4, r[2])
				PixelBrush.disc(img, float(x), float(d[1]) + 0.5, 1.6, 2.4, r[0])
				_line(img, float(x) - 3.0, float(d[1]) - 4.0, float(x) - 1.0, float(d[1]) - 6.0, r[4])
			_crack(img, [Vector2(37, 4), Vector2(35, 9), Vector2(38, 15)], r)
			_prism(img, Vector2(29, 21), Vector2(31, 13), 4.0, GLASS5)
			_face(img, [Vector2(3, 23), Vector2(4, 16), Vector2(10, 17), Vector2(12, 23)], r[1])
			_face(img, [Vector2(4, 18), Vector2(4, 16), Vector2(10, 17), Vector2(9, 19)], r[4])
			_mound(img, 25.0, 22.5, 21.5, 3.6, FarProps.SAND)
			return _done(img)
		3:
			# Cortada en dos: el vidrio sostiene la mitad de arriba
			var img: Image = PixelBrush.canvas(34, 62)
			_fluted(img, 38, 57, 16.0, 16.0, 7.5, r)
			for i: int in range(5):
				PixelBrush.rect(img, 9 + i * 3, 38, 2, 1 + (i * 5) % 4, Color.TRANSPARENT)
			_prism(img, Vector2(20, 42), Vector2(23, 22), 5.0, GLASS5, -1.0, 0.9)
			_prism(img, Vector2(12, 42), Vector2(11, 20), 5.0, GLASS5, -1.0, 0.9)
			_prism(img, Vector2(16, 43), Vector2(17, 20), 6.0, GLASS5, 0.5, 0.9)
			_fluted(img, 10, 30, 19.0, 17.0, 7.5, r)
			for i: int in range(5):
				PixelBrush.rect(img, 10 + i * 3, 30, 2, 1 + (i * 7) % 4, r[1] if i < 3 else r[0])
			_lathe(img, [Vector3(4, 19, 11), Vector3(7, 19, 11), Vector3(11, 19, 7.5)], r)
			PixelBrush.rect(img, 8, 4, 20, 1, r[4])
			_crack(img, [Vector2(22, 7), Vector2(20, 14), Vector2(22, 20)], r)
			_joint(img, 16.0, 49, 7.5, r)
			_mound(img, 16.5, 57.0, 14.0, 3.8, FarProps.SAND)
			_prism(img, Vector2(28, 58), Vector2(31, 48), 4.0, GLASS5)
			return _done(img)
	# Entera, con capitel de volutas y un resto de dintel encima
	var img: Image = PixelBrush.canvas(32, 68)
	_fluted(img, 17, 58, 16.0, 16.0, 7.0, r)
	_joint(img, 16.0, 31, 7.0, r)
	_joint(img, 16.0, 45, 7.0, r)
	_lathe(img, [Vector3(11, 16, 11), Vector3(14, 16, 11), Vector3(18, 16, 7)], r)
	PixelBrush.rect(img, 5, 11, 20, 1, r[4])
	for x: float in [7.0, 25.0]:
		PixelBrush.blob(img, x, 15.0, 3.4, 3.4, [r[1], r[2], r[3], r[4]])
		PixelBrush.rect(img, roundi(x) - 1, 14, 2, 2, r[0])
	_face(img, [Vector2(3, 11), Vector2(4, 4), Vector2(12, 3), Vector2(15, 6), Vector2(21, 2), Vector2(27, 5), Vector2(28, 11)], r[2])
	_face(img, [Vector2(20, 11), Vector2(21, 2), Vector2(27, 5), Vector2(28, 11)], r[1])
	_path(img, [Vector2(4, 4), Vector2(12, 3), Vector2(15, 6), Vector2(21, 2), Vector2(26, 4)], r[4])
	for x: int in range(6, 27, 4):
		PixelBrush.rect(img, x, 8, 2, 2, r[0])
	_crack(img, [Vector2(20, 21), Vector2(17, 27), Vector2(20, 33), Vector2(18, 38)], r)
	_line(img, 12, 47, 14, 54, GLASS5[2])
	_line(img, 14, 50, 17, 53, GLASS5[3])
	_lathe(img, [Vector3(55, 16, 9), Vector3(58, 16, 9), Vector3(59, 16, 11), Vector3(63, 16, 11)], r)
	PixelBrush.rect(img, 6, 59, 14, 1, r[4])
	_mound(img, 15.0, 63.0, 14.0, 3.6, FarProps.SAND)
	return _done(img)


static func _globe(img: Image, cx: float, cy: float, rad: float, g: float) -> void:
	PixelBrush.blob(img, cx, cy, rad, rad * 1.1, [GLASS5[1], GLASS5[2], GLASS5[3], GLASS5[4]], 0.10 + g * 0.2)
	PixelBrush.disc(img, cx, cy + 0.6, rad * 0.36 + g * 0.5, rad * 0.5 + g * 0.5, GLASS5[4])


static func _glass_lamp(v: int, f: int) -> Image:
	var iron: Array[Color] = _r5(Color("#6e5a5c"))
	var g: float = _pulse(f)
	if v == 1:
		# El poste cedió y el globo cuelga de la cadena
		var img: Image = PixelBrush.canvas(28, 42)
		var i4: Array[Color] = [iron[0], iron[1], iron[2], iron[3]]
		BiomeKit.blade(img, Vector2(7, 37), Vector2(6, 10), Vector2(20, 6), 4.0, 2.2, i4)
		BiomeKit.blade(img, Vector2(8, 22), Vector2(12, 18), Vector2(12, 11), 1.6, 1.0, i4)
		_line(img, 20, 6, 21, 3, iron[3])
		var sway: int = [0, 0, 1, 1, 0, 0][f]
		for y: int in range(7, 13):
			PixelBrush.px(img, 20 + sway * (y - 6) / 6, y, iron[3] if y % 2 == 0 else iron[1])
		_globe(img, 20.5 + float(sway), 19.0, 5.6, g)
		PixelBrush.rect(img, 17 + sway, 12, 7, 2, iron[2])
		PixelBrush.rect(img, 17 + sway, 12, 4, 1, iron[4])
		PixelBrush.rect(img, 18 + sway, 25, 5, 2, iron[1])
		_line(img, 22 + sway, 15, 19 + sway, 19, GLASS5[1])
		_mound(img, 9.0, 37.0, 8.0, 3.4, FarProps.SAND)
		_prism(img, Vector2(18, 39), Vector2(20, 34), 3.0, GLASS5)
		return _done(img)
	if v == 2:
		# Pebetero de piedra: una llama de vidrio entre dos garras
		var img: Image = PixelBrush.canvas(24, 38)
		var r: Array[Color] = _r5(FarProps.STONE)
		_lathe(img, [Vector3(18, 12, 8), Vector3(21, 12, 8), Vector3(24, 12, 4), Vector3(29, 12, 4), Vector3(33, 12, 8), Vector3(35, 12, 8)], r)
		PixelBrush.rect(img, 4, 18, 14, 1, r[4])
		for x: int in [6, 10, 14]:
			PixelBrush.rect(img, x, 20, 2, 1, r[0])
		_prism(img, Vector2(8, 18), Vector2(5, 9), 4.0, GLASS5)
		_prism(img, Vector2(16, 18), Vector2(19, 8), 4.0, GLASS5)
		_prism(img, Vector2(12, 18), Vector2(12, 2), 7.0, GLASS5, float(f) / 5.0, 0.5)
		PixelBrush.disc(img, 12.0, 12.5, 1.6 + g * 0.6, 3.0 + g, GLASS5[4])
		_crack(img, [Vector2(14, 24), Vector2(12, 27), Vector2(14, 31)], r)
		_mound(img, 12.0, 34.5, 10.0, 2.6, FarProps.SAND)
		return _done(img)
	# Farol de forja sobre trípode, con jaula
	var img: Image = PixelBrush.canvas(24, 50)
	_lathe(img, [Vector3(23, 12, 1.5), Vector3(40, 12, 1.5)], iron)
	for y: int in [27, 34]:
		PixelBrush.rect(img, 9, y, 6, 2, iron[2])
		PixelBrush.rect(img, 9, y, 4, 1, iron[4])
	_line(img, 11, 38, 4, 46, iron[3], 2)
	_line(img, 13, 38, 20, 46, iron[1], 2)
	_line(img, 12, 38, 12, 46, iron[2], 2)
	_globe(img, 12.0, 13.5, 7.0, g)
	for x: float in [5.0, 19.0]:
		_line(img, 12, 5, x, 10, iron[2])
		_line(img, x, 10, x, 17, iron[3] if x < 12.0 else iron[1])
		_line(img, x, 17, 12, 22, iron[2])
	_line(img, 12, 6, 12, 9, iron[1])
	_lathe(img, [Vector3(20, 12, 5), Vector3(22, 12, 5), Vector3(24, 12, 2)], iron)
	_lathe(img, [Vector3(1, 12, 0.6), Vector3(4, 12, 2), Vector3(6, 12, 5), Vector3(7, 12, 5)], iron)
	PixelBrush.rect(img, 2, 46, 4, 2, iron[1])
	PixelBrush.rect(img, 18, 46, 4, 2, iron[0])
	return _done(img)


static func _dune_statue(v: int, _f: int) -> Image:
	var r: Array[Color] = _r5(FarProps.STONE)
	var r4: Array[Color] = [r[1], r[2], r[3], r[4]]
	if v == 1:
		# Una mano colosal que aún sostiene su esquirla
		var img: Image = PixelBrush.canvas(42, 50)
		_prism(img, Vector2(22, 24), Vector2(23, 2), 8.0, GLASS5, 0.6)
		BiomeKit.blade(img, Vector2(28, 28), Vector2(36, 20), Vector2(30, 11), 7.0, 5.0, r4)
		_lathe(img, [Vector3(24, 20, 11), Vector3(34, 20, 11), Vector3(38, 20, 8), Vector3(46, 20, 8)], r)
		for d: Array in [[11, 27, 8, 13], [17, 26, 15, 10], [23, 26, 23, 12]]:
			BiomeKit.blade(img, Vector2(d[0], d[1]), Vector2(int(d[2]) - 3, 20), Vector2(d[2], d[3]), 6.0, 5.0, r4)
			_line(img, d[2] - 2, 18, int(d[2]) + 2, 19, r[1])
		BiomeKit.blade(img, Vector2(10, 35), Vector2(3, 31), Vector2(4, 22), 7.0, 5.0, r4)
		_crack(img, [Vector2(25, 30), Vector2(21, 34), Vector2(24, 40)], r)
		PixelBrush.rect(img, 12, 38, 16, 3, r[1])
		PixelBrush.rect(img, 12, 38, 12, 1, r[4])
		_mound(img, 20.0, 45.5, 18.0, 4.0, FarProps.SAND)
		return _done(img)
	# Cabeza de rey enterrada hasta la boca: corona rota, un ojo de vidrio y el otro vacío
	var img: Image = PixelBrush.canvas(48, 54)
	for d: Array in [[9, 7], [17, 3], [25, 0], [33, 9], [39, 12]]:
		var x: int = d[0]
		_face(img, [Vector2(x - 3, 19), Vector2(x, d[1]), Vector2(x + 4, 19)], r[2] if x < 26 else r[1])
		_line(img, x - 2, 17, x, int(d[1]) + 1, r[4])
	_lathe(img, [Vector3(20, 24, 15), Vector3(26, 24, 17), Vector3(36, 24, 16), Vector3(50, 24, 11)], r)
	_lathe(img, [Vector3(15, 24, 18), Vector3(21, 24, 17)], r)
	PixelBrush.rect(img, 6, 15, 30, 1, r[4])
	PixelBrush.rect(img, 7, 21, 34, 1, r[0])
	for x: int in range(9, 41, 6):
		PixelBrush.rect(img, x, 17, 2, 3, r[0])
	# Cuencas hundidas bajo la ceja, nariz larga y boca apretada
	_face(img, [Vector2(10, 27), Vector2(21, 30), Vector2(20, 35), Vector2(13, 35)], r[0])
	_face(img, [Vector2(38, 27), Vector2(27, 30), Vector2(28, 35), Vector2(35, 35)], r[0])
	_line(img, 10, 25, 21, 28, r[4], 2)
	_line(img, 38, 25, 27, 28, r[3], 2)
	PixelBrush.rect(img, 14, 31, 4, 3, GLASS5[2])
	PixelBrush.rect(img, 15, 31, 2, 2, GLASS5[4])
	_face(img, [Vector2(22, 27), Vector2(26, 27), Vector2(28, 42), Vector2(20, 42)], r[3])
	_face(img, [Vector2(25, 27), Vector2(27, 27), Vector2(30, 42), Vector2(26, 42)], r[1])
	_line(img, 22, 28, 21, 40, r[4])
	PixelBrush.rect(img, 20, 42, 9, 1, r[0])
	_line(img, 15, 36, 18, 41, r[2])
	PixelBrush.rect(img, 17, 45, 14, 1, r[0])
	PixelBrush.rect(img, 18, 46, 9, 1, r[4])
	_crack(img, [Vector2(33, 16), Vector2(30, 22), Vector2(34, 28), Vector2(32, 38), Vector2(35, 43)], r)
	_mound(img, 24.0, 49.0, 22.0, 4.4, FarProps.SAND)
	_prism(img, Vector2(39, 50), Vector2(44, 37), 5.0, GLASS5)
	return _done(img)


static func _buried_arch(v: int, _f: int) -> Image:
	var img: Image = PixelBrush.canvas(68, 62)
	var r: Array[Color] = _r5(FarProps.STONE)
	var c := Vector2(34, 32)
	# Dovelas de medio punto; las que faltan las suple el vidrio
	for i: int in range(13):
		var gone: bool = i == 6 if v == 0 else (i >= 6 and i <= 9)
		if gone:
			continue
		var a0: float = PI + PI * float(i) / 13.0
		var a1: float = PI + PI * float(i + 1) / 13.0
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var out: float = 28.0 + (1.5 if i % 2 == 0 else 0.0)
		_face(img, [c + d0 * 18.0, c + d0 * out, c + d1 * out, c + d1 * 18.0], r[3] if i < 5 else (r[2] if i < 9 else r[1]))
		_line(img, c.x + d0.x * out, c.y + d0.y * out, c.x + d1.x * out, c.y + d1.y * out, r[4] if i < 8 else r[3])
		_line(img, c.x + d0.x * 18.0, c.y + d0.y * 18.0, c.x + d1.x * 18.0, c.y + d1.y * 18.0, r[0])
		_line(img, c.x + d0.x * 18.0, c.y + d0.y * 18.0, c.x + d0.x * (out - 1.0), c.y + d0.y * (out - 1.0), r[0])
		var m: Vector2 = c + (d0 + d1) * 11.5
		PixelBrush.rect(img, roundi(m.x) - 1, roundi(m.y) - 1, 2, 2, r[1])
	for s: int in [0, 1]:
		var x: float = 11.0 + float(s) * 46.0
		_lathe(img, [Vector3(34, x, 5.5), Vector3(56, x, 5.5)], r)
		_lathe(img, [Vector3(31, x, 7.5), Vector3(34, x, 7.5), Vector3(36, x, 5.5)], r)
		PixelBrush.rect(img, roundi(x) - 7, 31, 11, 1, r[4])
		_joint(img, x, 44, 5.5, r)
		for y: int in [38, 48]:
			PixelBrush.rect(img, roundi(x) - 2, y, 1, 4, r[0])
			PixelBrush.rect(img, roundi(x) + 1, y, 1, 4, r[0])
	if v == 0:
		_prism(img, Vector2(34, 17), Vector2(34, 0), 7.0, GLASS5, 0.4, 0.55)
		_prism(img, Vector2(31, 15), Vector2(27, 3), 4.0, GLASS5)
		_prism(img, Vector2(37, 15), Vector2(41, 4), 4.0, GLASS5)
	else:
		# Media vuelta caída: las piedras yacen al pie y las agujas buscan el hueco
		_prism(img, Vector2(57, 33), Vector2(50, 7), 7.0, GLASS5, 0.5)
		_prism(img, Vector2(60, 33), Vector2(62, 14), 5.0, GLASS5)
		_prism(img, Vector2(33, 13), Vector2(41, 6), 4.0, GLASS5)
		_face(img, [Vector2(40, 57), Vector2(39, 50), Vector2(46, 47), Vector2(50, 57)], r[1])
		_face(img, [Vector2(39, 52), Vector2(39, 50), Vector2(46, 47), Vector2(48, 51)], r[4])
	_crack(img, [Vector2(13, 36), Vector2(10, 41), Vector2(13, 47)], r)
	_mound(img, 11.0, 56.5, 10.5, 4.0, FarProps.SAND)
	_mound(img, 57.0, 56.5, 10.0, 4.4, FarProps.SAND)
	return _done(img)


# --- Colmena de Ámbar ----------------------------------------------------------------------

const HONEY5: Array[Color] = [Color("#4a2008"), Color("#8a4206"), Color("#ee8e10"), Color("#ffc040"), Color("#fff0b0")]
const GRUB5: Array[Color] = [Color("#5a3428"), Color("#9c7050"), Color("#d2b07c"), Color("#ecd8a8"), Color("#fff6d8")]


static func _register_hive() -> void:
	PropVariants.register("prop_larva_cell", 4, _larva_cell, {"frames": 6, "foot": FOOT, "tall": true, "low": 1, "each": [
		{"size": Vector2i(40, 38), "shadow": Vector2(1.5, 0.95)}, {"size": Vector2i(28, 36)}, {"size": Vector2i(34, 34)}, {"size": Vector2i(32, 48)},
	]})
	PropVariants.register("prop_wax_pillar", 4, _wax_pillar, {"frames": 6, "foot": FOOT, "tall": true, "low": 1, "each": [
		{"size": Vector2i(32, 62)}, {"size": Vector2i(34, 42)}, {"size": Vector2i(36, 66)}, {"size": Vector2i(40, 52)},
	]})
	PropVariants.register("prop_honey_pot", 4, _honey_pot, {"frames": 6, "foot": FOOT})
	PropVariants.register("prop_amber_block", 4, _amber_block, {"frames": 6, "tone": 0.0, "foot": FOOT, "tall": true, "low": 3, "each": [
		{"size": Vector2i(34, 48), "light": Vector2(17, 24)}, {"size": Vector2i(36, 40), "light": Vector2(16, 20)}, {"size": Vector2i(42, 44), "light": Vector2(21, 22)}, {"size": Vector2i(34, 36), "light": Vector2(16, 20)},
	]})
	PropVariants.register("prop_wax_candles", 2, _wax_candles, {"frames": 4, "tone": 0.0, "foot": FOOT, "each": [
		{"light": Vector2(16, 9)}, {"light": Vector2(16, 12)},
	]})
	PropVariants.register("prop_comb_arch", 2, _comb_arch, {"foot": FOOT, "tall": true, "size": Vector2i(70, 64)})


## Celdilla de cera con su grosor: canto claro arriba a la izquierda y hueco hundido.
static func _cell(img: Image, cx: int, cy: int, rad: int, r: Array[Color], fill: Color) -> void:
	FarProps._hexagon(img, cx + 1, cy + 1, rad, r[0])
	FarProps._hexagon(img, cx, cy, rad, r[1])
	FarProps._hexagon(img, cx - 1, cy - 1, rad - 1, r[3])
	FarProps._hexagon(img, cx, cy, rad - 1, r[2])
	FarProps._hexagon(img, cx, cy, rad - 2, r[0])
	FarProps._hexagon(img, cx + 1, cy + 1, rad - 3, fill)


## Chorretón de miel de `y` a `y + tall`, con su gota.
static func _drip(img: Image, x: int, y: int, tall: int, w: int = 2) -> void:
	PixelBrush.rect(img, x, y, w, tall, HONEY5[2])
	PixelBrush.rect(img, x, y, 1, tall, HONEY5[3])
	PixelBrush.disc(img, float(x) + float(w) * 0.5, float(y + tall), float(w) * 0.5 + 0.7, 1.8, HONEY5[2])
	PixelBrush.px(img, x, y + tall - 1, HONEY5[4])


## Chorro de cera seca: claro por la izquierda, con su sombra al borde.
static func _run_wax(img: Image, x: int, y: int, tall: int, r: Array[Color], w: int = 2) -> void:
	PixelBrush.rect(img, x + w, y + 1, 1, tall, r[1])
	PixelBrush.rect(img, x, y, w, tall, r[3])
	PixelBrush.rect(img, x, y, 1, maxi(1, tall - 2), r[4])
	PixelBrush.rect(img, x, y + tall, w, 1, r[1])


## Larva de verdad: segmentos, cabeza dura, mandíbulas y demasiados ojos. `pts` va de la cola a la cabeza.
static func _grub(img: Image, pts: Array[Vector2], w0: float, w1: float, blink: bool) -> void:
	var r: Array[Color] = [GRUB5[1], GRUB5[2], GRUB5[3], GRUB5[4]]
	var n: int = pts.size()
	for i: int in range(n):
		var w: float = lerpf(w0, w1, float(i) / float(maxi(1, n - 1)))
		PixelBrush.disc(img, pts[i].x + 0.5, pts[i].y + 0.8, w + 0.4, w * 0.72 + 0.4, GRUB5[0])
		PixelBrush.blob(img, pts[i].x, pts[i].y, w, w * 0.72, r, 0.08)
	var h: Vector2 = pts[n - 1] + Vector2(0, -w1 * 0.75)
	PixelBrush.blob(img, h.x, h.y, w1 * 0.82, w1 * 0.70, [Color("#3c1608"), Color("#7a3010"), Color("#a84c18"), Color("#d88030")])
	var hx: int = roundi(h.x)
	var hy: int = roundi(h.y)
	for d: int in [-2, 1]:
		PixelBrush.rect(img, hx + d, hy + 2, 1, 2, PixelBrush.INK)
		if not blink:
			PixelBrush.px(img, hx + d, hy, Color("#ffe27a"))
	if not blink:
		PixelBrush.px(img, hx - 1, hy - 1, Color("#ffb52e"))
		PixelBrush.px(img, hx, hy - 1, Color("#ffb52e"))


static func _larva_cell(v: int, f: int) -> Image:
	var r: Array[Color] = _r5(FarProps.WAX)
	var g: float = _pulse(f)
	var dark: Color = Color("#3a1a0a")
	match v:
		1:
			# Sellada: el opérculo de seda se hincha y dentro se mueve algo
			var img: Image = PixelBrush.canvas(28, 36)
			_mound(img, 14.0, 31.5, 11.5, 3.4, FarProps.WAX.darkened(0.12))
			_cell(img, 14, 17, 12, r, dark)
			PixelBrush.blob(img, 14.5, 17.5, 8.6 + g, 9.6 + g, [Color("#8a5a2c"), Color("#c49858"), Color("#e0c084"), Color("#f8e8bc")])
			PixelBrush.disc(img, 15.0, 19.0, 4.2 + g * 0.8, 5.4 + g * 0.6, Color("#a8743c"))
			_path(img, [Vector2(12, 22), Vector2(15, 20), Vector2(14, 16), Vector2(17, 14)], Color("#6a3c1c"), 2)
			_path(img, [Vector2(8, 13), Vector2(11, 10), Vector2(16, 9)], Color("#f8e8bc"))
			_line(img, 20, 13, 21, 20, Color("#c49858"))
			_run_wax(img, 5, 22, 6, r)
			_run_wax(img, 21, 24, 5, r)
			return _done(img)
		2:
			# Reventada desde dentro: lo que había ya no está
			var img: Image = PixelBrush.canvas(34, 34)
			_mound(img, 17.0, 29.0, 14.0, 3.6, FarProps.WAX.darkened(0.12))
			_cell(img, 16, 17, 12, r, dark)
			for t: Array in [[Vector2(14, 0), Vector2(22, 0), Vector2(18, 9)], [Vector2(24, 4), Vector2(30, 12), Vector2(23, 12)]]:
				_face(img, [t[0], t[1], t[2]], Color.TRANSPARENT)
			# Labios de cera doblados hacia fuera
			_face(img, [Vector2(5, 12), Vector2(1, 5), Vector2(9, 8)], r[3])
			_line(img, 1, 5, 6, 11, r[4])
			_face(img, [Vector2(24, 13), Vector2(32, 9), Vector2(27, 18)], r[2])
			_line(img, 25, 13, 31, 9, r[4])
			_path(img, [Vector2(10, 14), Vector2(14, 19), Vector2(12, 24)], Color("#e0c084"))
			_path(img, [Vector2(21, 13), Vector2(18, 18), Vector2(21, 23)], Color("#c49858"))
			PixelBrush.disc(img, 16.5, 25.0, 6.0, 2.0, HONEY5[1])
			PixelBrush.disc(img, 16.0, 24.8, 4.0, 1.1, HONEY5[2].lerp(HONEY5[3], g))
			_drip(img, 15, 25, 2 + [0, 1, 2, 3, 3, 1][f], 2)
			# La muda, tirada al pie
			PixelBrush.blob(img, 27.0, 29.0, 4.6, 2.4, [GRUB5[1], GRUB5[2], GRUB5[3], GRUB5[4]])
			for x: int in [25, 28]:
				PixelBrush.rect(img, x, 27, 1, 4, GRUB5[1])
			return _done(img)
		3:
			# Panal de cría en pie: cuatro celdas, dos habitadas
			var img: Image = PixelBrush.canvas(32, 48)
			_mound(img, 16.0, 43.0, 13.0, 3.6, FarProps.WAX.darkened(0.12))
			_face(img, [Vector2(7, 43), Vector2(5, 24), Vector2(12, 4), Vector2(22, 6), Vector2(27, 26), Vector2(25, 43)], r[1])
			for c: Vector3i in [Vector3i(16, 9, 0), Vector3i(10, 20, 1), Vector3i(22, 21, 2), Vector3i(11, 34, 3), Vector3i(22, 35, 4)]:
				_cell(img, c.x, c.y, 7, r, dark if c.z != 4 else HONEY5[2])
			_grub(img, [Vector2(8, 24), Vector2(9, 21.5)], 3.2 + g * 0.4, 3.0, f == 3)
			# La vecina ya se fue: quedan los hilos
			_path(img, [Vector2(19, 18), Vector2(23, 21), Vector2(26, 19)], Color("#e0c084"))
			_line(img, 23, 21, 22, 26, Color("#c49858"))
			PixelBrush.blob(img, 11.5, 35.0, 4.2, 5.0, [Color("#8a5a2c"), Color("#c49858"), Color("#e0c084"), Color("#f8e8bc")])
			PixelBrush.rect(img, 21, 32, 2, 2, HONEY5[4])
			_drip(img, 22, 39, 2 + f % 4)
			_drip(img, 16, 13, 3 + g_int(f, 3))
			return _done(img)
	# Tres celdas soldadas: en la grande, la cría respira
	var img: Image = PixelBrush.canvas(40, 38)
	_mound(img, 20.0, 33.0, 16.0, 3.6, FarProps.WAX.darkened(0.12))
	_cell(img, 32, 25, 7, r, HONEY5[2])
	PixelBrush.rect(img, 30, 22, 3, 1, HONEY5[4])
	_cell(img, 31, 12, 6, r, dark)
	_cell(img, 15, 17, 14, r, dark)
	FarProps._hexagon(img, 16, 18, 9, Color("#5a2c10"))
	_grub(img, [Vector2(20, 25), Vector2(16, 25.5), Vector2(12.5, 22.5), Vector2(13, 18), Vector2(16, 14.5)], 4.2 + g * 0.6, 4.6 + g * 0.3, f == 3)
	_run_wax(img, 4, 24, 7, r)
	_drip(img, 32, 29, 1 + g_int(f, 3))
	return _done(img)


## 0..top, subiendo y bajando con los seis fotogramas.
static func g_int(f: int, top: int) -> int:
	return roundi(_pulse(f) * float(top))


static func _wax_pillar(v: int, f: int) -> Image:
	var r: Array[Color] = _r5(FarProps.WAX)
	var base: Color = FarProps.WAX.darkened(0.12)
	var dark: Color = Color("#3a1a0a")
	match v:
		1:
			# Partida: el corazón era de miel y sigue manando
			var img: Image = PixelBrush.canvas(34, 42)
			_mound(img, 17.0, 37.0, 14.0, 4.0, base)
			_lathe(img, [Vector3(13, 16, 9), Vector3(22, 16, 8), Vector3(29, 16, 9), Vector3(36, 17, 12)], r)
			_face(img, [Vector2(7, 15), Vector2(8, 10), Vector2(11, 13), Vector2(14, 10), Vector2(17, 11), Vector2(20, 1), Vector2(23, 5), Vector2(25, 15)], r[2])
			_face(img, [Vector2(19, 12), Vector2(21, 2), Vector2(23, 5), Vector2(25, 15), Vector2(20, 15)], r[1])
			_line(img, 8, 11, 8, 15, r[4])
			_line(img, 20, 2, 17, 11, r[4])
			PixelBrush.disc(img, 15.5, 14.5, 6.0, 2.4, r[0])
			PixelBrush.disc(img, 15.5, 14.8, 5.0, 1.7, HONEY5[2])
			PixelBrush.rect(img, 12, 14, 4, 1, HONEY5[4])
			_drip(img, 11, 15, 14 + g_int(f, 6), 5)
			PixelBrush.rect(img, 12, 16, 1, 12, HONEY5[4])
			_drip(img, 17, 15, 6 + g_int((f + 2) % 6, 3), 2)
			_run_wax(img, 22, 17, 9, r)
			PixelBrush.disc(img, 13.0, 37.5, 6.0, 1.8, HONEY5[2])
			PixelBrush.rect(img, 10, 37, 4, 1, HONEY5[4])
			_lathe(img, [Vector3(31, 28, 2), Vector3(33, 28, 4), Vector3(38, 28, 4)], r)
			return _done(img)
		2:
			# Reloj de arena: estalactita y estalagmita que por fin se tocaron
			var img: Image = PixelBrush.canvas(36, 66)
			_mound(img, 18.0, 61.0, 15.0, 4.0, base)
			_lathe(img, [Vector3(4, 18, 15), Vector3(9, 18, 14), Vector3(16, 17, 9), Vector3(25, 18, 5), Vector3(33, 18, 3.5), Vector3(41, 18, 5), Vector3(50, 19, 9), Vector3(60, 18, 13)], r)
			PixelBrush.blob(img, 18.0, 5.0, 15.0, 3.6, [r[1], r[2], r[3], r[4]], 0.3)
			for d: Vector3i in [Vector3i(4, 7, 12), Vector3i(8, 9, 17), Vector3i(24, 9, 15), Vector3i(29, 7, 10), Vector3i(20, 12, 9)]:
				_run_wax(img, d.x, d.y, d.z, r)
			for d: Vector3i in [Vector3i(12, 46, 9), Vector3i(24, 49, 8)]:
				_run_wax(img, d.x, d.y, d.z, r)
			_cell(img, 18, 53, 5, r, HONEY5[2])
			PixelBrush.px(img, 17, 51, HONEY5[4])
			_drip(img, 15, 9, 7 + f * 5, 2)
			return _done(img)
		3:
			# Tres columnas fundidas en una, a distinta altura
			var img: Image = PixelBrush.canvas(40, 52)
			_mound(img, 20.0, 47.0, 16.5, 4.0, base)
			_lathe(img, [Vector3(20, 31, 5), Vector3(30, 31, 4.5), Vector3(46, 31, 7)], r)
			PixelBrush.blob(img, 31.0, 20.0, 5.6, 2.4, [r[1], r[2], r[3], r[4]], 0.3)
			_lathe(img, [Vector3(6, 20, 6.5), Vector3(18, 19, 6), Vector3(32, 20, 7), Vector3(47, 20, 9)], r)
			PixelBrush.blob(img, 20.0, 6.0, 7.4, 3.0, [r[1], r[2], r[3], r[4]], 0.3)
			_lathe(img, [Vector3(27, 9, 5), Vector3(36, 9, 5), Vector3(47, 9, 7)], r)
			PixelBrush.blob(img, 9.0, 27.0, 5.8, 2.6, [r[1], r[2], r[3], r[4]], 0.3)
			for d: Vector3i in [Vector3i(14, 8, 9), Vector3i(23, 8, 14), Vector3i(5, 29, 8), Vector3i(11, 29, 5), Vector3i(33, 22, 9), Vector3i(27, 22, 5)]:
				_run_wax(img, d.x, d.y, d.z, r)
			_cell(img, 19, 32, 6, r, dark)
			_cell(img, 25, 40, 5, r, HONEY5[2])
			_drip(img, 18, 8, 6 + f * 2, 2)
			_drip(img, 25, 43, 1 + g_int(f, 3))
			return _done(img)
	# Columna retorcida con el panal asomando bajo la cera
	var img: Image = PixelBrush.canvas(32, 62)
	_mound(img, 16.0, 57.0, 13.5, 4.0, base)
	_lathe(img, [Vector3(6, 17, 8), Vector3(12, 16, 7), Vector3(21, 14, 8), Vector3(29, 17, 7), Vector3(38, 18, 8), Vector3(46, 15, 8), Vector3(57, 16, 11)], r)
	for t: Array in [[8, 25, 22, 17], [10, 42, 26, 34], [8, 55, 23, 48]]:
		_line(img, t[0], t[1], t[2], t[3], r[1])
		_line(img, t[0], int(t[1]) + 1, int(t[2]) - 5, int(t[3]) + 4, r[4])
	PixelBrush.blob(img, 17.0, 6.0, 9.4, 3.8, [r[1], r[2], r[3], r[4]], 0.3)
	PixelBrush.blob(img, 15.0, 3.4, 4.0, 2.2, [r[1], r[2], r[3], r[4]], 0.3)
	_cell(img, 13, 31, 5, r, dark)
	_cell(img, 20, 37, 5, r, HONEY5[1])
	_cell(img, 12, 40, 4, r, dark)
	for d: Vector3i in [Vector3i(8, 8, 13), Vector3i(12, 9, 7), Vector3i(22, 8, 17), Vector3i(25, 7, 8), Vector3i(8, 46, 6)]:
		_run_wax(img, d.x, d.y, d.z, r)
	_drip(img, 17, 8, 5 + f * 6, 2)
	return _done(img)


static func _honey_pot(v: int, f: int) -> Image:
	var r: Array[Color] = _r5(Color("#9a5a2c"))
	var wax: Array[Color] = _r5(FarProps.WAX)
	var long: int = [7, 8, 10, 11, 12, 9][f]
	match v:
		1:
			# Volcada: se vacía desde hace años
			var img: Image = PixelBrush.canvas(42, 30)
			PixelBrush.disc(img, 29.0, 25.0, 11.0, 3.0, HONEY5[1])
			PixelBrush.disc(img, 29.0, 24.6, 9.6, 2.2, HONEY5[2])
			PixelBrush.rect(img, 25 + f % 3, 24, 6, 1, HONEY5[4])
			PixelBrush.blob(img, 14.0, 17.0, 12.0, 9.5, [r[0], r[1], r[2], r[3]])
			for x: int in [8, 13, 18]:
				_line(img, x, 9, x - 1, 25, r[1])
				_line(img, x + 1, 10, x, 16, r[4])
			_lathe(img, [Vector3(9, 25, 2.5), Vector3(25, 26, 2.5)], r)
			PixelBrush.disc(img, 27.5, 17.0, 3.4, 8.0, r[1])
			PixelBrush.disc(img, 28.0, 17.0, 2.4, 6.4, r[0])
			PixelBrush.disc(img, 28.0, 20.0, 2.2, 3.6, HONEY5[2])
			_drip(img, 28, 20, 3, 3)
			PixelBrush.rect(img, 29, 18, 1, 3, HONEY5[4])
			_crack(img, [Vector2(7, 12), Vector2(10, 17), Vector2(7, 21)], r)
			return _done(img)
		2:
			# Rota: la miel conserva la forma de la tinaja
			var img: Image = PixelBrush.canvas(36, 36)
			_mound(img, 17.0, 31.0, 14.0, 3.2, FarProps.HONEY_D)
			_lathe(img, [Vector3(4, 18, 7), Vector3(6, 18, 7), Vector3(7, 18, 5), Vector3(11, 18, 5), Vector3(17, 18, 10), Vector3(25, 18, 10), Vector3(31, 18, 7)], HONEY5)
			PixelBrush.rect(img, 12, 15, 2, 6, HONEY5[4])
			PixelBrush.rect(img, 12, 4, 7, 1, HONEY5[4])
			_face(img, [Vector2(7, 14), Vector2(12, 17), Vector2(10, 21), Vector2(17, 23), Vector2(22, 19), Vector2(24, 24), Vector2(29, 17), Vector2(29, 25), Vector2(25, 32), Vector2(11, 32), Vector2(7, 25)], r[2])
			_face(img, [Vector2(22, 19), Vector2(24, 24), Vector2(29, 17), Vector2(29, 25), Vector2(25, 32), Vector2(20, 32)], r[1])
			_path(img, [Vector2(7, 14), Vector2(12, 17), Vector2(10, 21), Vector2(17, 23), Vector2(22, 19), Vector2(24, 24), Vector2(28, 18)], r[4])
			PixelBrush.rect(img, 10, 26, 12, 1, r[0])
			PixelBrush.rect(img, 10, 27, 8, 1, r[3])
			_drip(img, 14, 21, 2 + g_int(f, 4), 2)
			_face(img, [Vector2(27, 33), Vector2(29, 26), Vector2(35, 29), Vector2(34, 33)], r[1])
			_line(img, 29, 26, 34, 29, r[4])
			_face(img, [Vector2(1, 33), Vector2(2, 28), Vector2(6, 30), Vector2(7, 33)], r[2])
			return _done(img)
		3:
			# Provisión real: tres tinajas lacradas con cera
			var img: Image = PixelBrush.canvas(40, 46)
			for p: Array in [[20.0, 7, 8.0], [11.0, 23, 8.5], [28.5, 25, 8.0]]:
				var x: float = p[0]
				var y: int = p[1]
				var w: float = p[2]
				_lathe(img, [Vector3(y, x, w * 0.55), Vector3(y + 3, x, w * 0.55), Vector3(y + 8, x, w), Vector3(y + 13, x, w), Vector3(y + 18, x, w * 0.66)], r)
				PixelBrush.rect(img, roundi(x - w), y + 10, roundi(w * 2.0) - 1, 1, r[0])
				PixelBrush.rect(img, roundi(x - w), y + 11, roundi(w * 1.2), 1, r[3])
				PixelBrush.blob(img, x, float(y), w * 0.72, 2.8, [wax[1], wax[2], wax[3], wax[4]], 0.3)
				_run_wax(img, roundi(x - w * 0.5), y + 1, 5, wax)
				_run_wax(img, roundi(x + w * 0.25), y + 1, 3, wax)
			_drip(img, 21, 10, long - 3, 2)
			_crack(img, [Vector2(31, 33), Vector2(28, 37), Vector2(31, 41)], r)
			PixelBrush.rect(img, 30, 41, 3, 2, HONEY5[2])
			return _done(img)
	# Ánfora de asas con relieve de panal, que rebosa
	var img: Image = PixelBrush.canvas(32, 38)
	for s: int in [-1, 1]:
		_path(img, [Vector2(16 + s * 6, 8), Vector2(16 + s * 12, 10), Vector2(16 + s * 13, 15), Vector2(16 + s * 9, 19)], r[3] if s < 0 else r[1], 2)
	_lathe(img, [Vector3(9, 16, 5.5), Vector3(12, 16, 6), Vector3(18, 16, 11), Vector3(25, 16, 11), Vector3(32, 16, 6), Vector3(35, 16, 7.5), Vector3(37, 16, 7.5)], r)
	_lathe(img, [Vector3(5, 16, 8), Vector3(9, 16, 7)], r)
	PixelBrush.disc(img, 16.0, 5.4, 7.6, 2.4, r[3])
	PixelBrush.disc(img, 16.0, 5.6, 6.0, 1.7, HONEY5[2])
	PixelBrush.rect(img, 12, 5, 5, 1, HONEY5[4])
	PixelBrush.rect(img, 6, 19, 21, 1, r[0])
	for x: int in range(6, 25, 4):
		_line(img, x, 24, x + 2, 21, r[4] if x < 14 else r[3])
		_line(img, x + 2, 21, x + 4, 24, r[0])
	PixelBrush.rect(img, 6, 26, 14, 1, r[3])
	PixelBrush.rect(img, 6, 27, 19, 1, r[0])
	_drip(img, 11, 6, long + 6, 3)
	_drip(img, 19, 6, 5 + g_int(f, 2), 2)
	return _done(img)


## Pieza de ámbar tallada: `pts` en orden, con la cara de luz a la izquierda y el canto en sombra a la derecha.
static func _amber_gem(img: Image, outer: Array[Vector2], lit: Array[Vector2], shade: Array[Vector2], g: float) -> void:
	_face(img, outer, Color("#c8700c").lerp(Color("#e48e1c"), g))
	_face(img, lit, Color("#f0a834").lerp(Color("#ffc450"), g))
	_face(img, shade, HONEY5[1])


static func _amber_block(v: int, f: int) -> Image:
	var g: float = _pulse(f)
	var ink: Color = Color("#4a1e08")
	var iron: Color = Color("#6a3410")
	match v:
		1:
			# Un caballero que llegó hasta aquí: yelmo y espada en la resina
			var img: Image = PixelBrush.canvas(36, 40)
			_mound(img, 18.0, 35.5, 16.0, 3.0, FarProps.HONEY_D)
			_amber_gem(img, [Vector2(4, 35), Vector2(2, 18), Vector2(8, 6), Vector2(20, 2), Vector2(31, 9), Vector2(33, 25), Vector2(29, 36)], [Vector2(4, 35), Vector2(2, 18), Vector2(8, 6), Vector2(11, 9), Vector2(7, 19), Vector2(8, 35)], [Vector2(29, 36), Vector2(33, 25), Vector2(31, 9), Vector2(28, 12), Vector2(27, 25), Vector2(22, 36)], g)
			_line(img, 8, 6, 20, 2, HONEY5[4])
			_line(img, 11, 9, 20, 6, HONEY5[3])
			_line(img, 20, 6, 28, 12, HONEY5[3])
			PixelBrush.blob(img, 15.0, 17.5, 5.0, 6.0, [ink, ink, iron, Color("#a05818")])
			PixelBrush.rect(img, 11, 17, 8, 2, HONEY5[3])
			PixelBrush.rect(img, 15, 15, 1, 8, ink)
			_line(img, 11, 25, 20, 24, ink, 3)
			_line(img, 24, 10, 23, 28, ink, 2)
			_line(img, 24, 11, 23, 23, Color("#a05818"))
			PixelBrush.rect(img, 20, 25, 7, 2, ink)
			_amber_dots(img, [Vector2(13, 11), Vector2(19, 31), Vector2(9, 24)], f)
			_crack(img, [Vector2(29, 11), Vector2(26, 16), Vector2(29, 20)], HONEY5)
			return _done(img)
		2:
			# Drusa de tres piezas
			var img: Image = PixelBrush.canvas(42, 44)
			_mound(img, 21.0, 39.0, 18.0, 3.4, FarProps.HONEY_D)
			var tone: Array[Color] = [HONEY5[0], HONEY5[1], HONEY5[2].lerp(HONEY5[3], g * 0.4), HONEY5[3], HONEY5[4]]
			_prism(img, Vector2(31, 38), Vector2(37, 14), 9.0, tone, float(f) / 5.0)
			_prism(img, Vector2(10, 38), Vector2(5, 17), 8.0, tone, fposmod(float(f) / 5.0 + 0.4, 1.0))
			_prism(img, Vector2(20, 40), Vector2(22, 2), 15.0, tone, -1.0, 0.74)
			# Una libélula de cuando había libélulas
			_line(img, 21, 19, 21, 30, ink, 2)
			PixelBrush.rect(img, 20, 17, 3, 3, ink)
			for s: int in [-1, 1]:
				_line(img, 21, 21, 21 + s * 6, 17, iron, 2)
				_line(img, 21, 24, 21 + s * 5, 26, iron, 2)
			_prism(img, Vector2(30, 41), Vector2(32, 31), 5.0, tone)
			_amber_dots(img, [Vector2(18, 14), Vector2(24, 34), Vector2(33, 26)], f)
			return _done(img)
		3:
			# Cascada endurecida sobre una roca: goteó hasta hacerse piedra
			var img: Image = PixelBrush.canvas(34, 36)
			var rock: Array[Color] = _r5(Color("#6a4a34"))
			_face(img, [Vector2(3, 33), Vector2(5, 19), Vector2(12, 11), Vector2(24, 12), Vector2(30, 21), Vector2(31, 33)], rock[2])
			_face(img, [Vector2(22, 33), Vector2(24, 12), Vector2(30, 21), Vector2(31, 33)], rock[1])
			_line(img, 5, 20, 11, 12, rock[4])
			var tone: Array[Color] = [Color("#c8700c"), Color("#e48e1c"), HONEY5[3], HONEY5[4]]
			PixelBrush.blob(img, 17.0, 11.0, 11.5, 7.0, [HONEY5[1], tone[0].lerp(tone[1], g), HONEY5[3], HONEY5[4]], 0.1)
			for d: Vector3i in [Vector3i(6, 12, 9), Vector3i(11, 14, 15), Vector3i(17, 14, 11), Vector3i(23, 13, 17)]:
				PixelBrush.rect(img, d.x, d.y, 4, d.z, tone[0].lerp(tone[1], g))
				PixelBrush.rect(img, d.x, d.y, 1, d.z, HONEY5[3])
				PixelBrush.rect(img, d.x + 3, d.y, 1, d.z, HONEY5[1])
				PixelBrush.disc(img, float(d.x) + 2.0, float(d.y + d.z), 2.4, 2.4, tone[1])
				PixelBrush.px(img, d.x + 1, d.y + d.z - 1, HONEY5[4])
			# Un cráneo pequeño que se quedó mirando
			PixelBrush.blob(img, 17.0, 11.5, 6.4, 5.6, [iron, Color("#9a5418"), Color("#d89848"), Color("#f8dc98")])
			PixelBrush.rect(img, 14, 15, 7, 4, Color("#b87830"))
			for x: int in [13, 18]:
				PixelBrush.rect(img, x, 11, 3, 4, ink)
			for x: int in [14, 16, 18, 20]:
				PixelBrush.rect(img, x, 17, 1, 2, ink)
			_amber_dots(img, [Vector2(10, 9), Vector2(24, 11)], f)
			return _done(img)
	# Monolito con una avispa del tamaño de un perro
	var img: Image = PixelBrush.canvas(34, 48)
	_mound(img, 17.0, 43.5, 15.0, 3.0, FarProps.HONEY_D)
	_amber_gem(img, [Vector2(5, 44), Vector2(3, 24), Vector2(9, 7), Vector2(18, 1), Vector2(28, 11), Vector2(31, 30), Vector2(28, 44)], [Vector2(5, 44), Vector2(3, 24), Vector2(9, 7), Vector2(12, 11), Vector2(8, 25), Vector2(9, 44)], [Vector2(28, 44), Vector2(31, 30), Vector2(28, 11), Vector2(25, 15), Vector2(26, 30), Vector2(22, 44)], g)
	_line(img, 9, 7, 18, 1, HONEY5[4])
	_line(img, 12, 11, 18, 6, HONEY5[3])
	_line(img, 18, 6, 25, 15, HONEY5[3])
	_line(img, 18, 2, 18, 6, HONEY5[4])
	for s: int in [-1, 1]:
		_line(img, 17, 20, 17 + s * 7, 14, iron, 2)
		_line(img, 17, 22, 17 + s * 6, 21, iron)
		_line(img, 17, 25, 17 + s * 6, 30, ink)
		_line(img, 17, 24, 17 + s * 7, 25, ink)
	PixelBrush.disc(img, 17.0, 17.0, 2.8, 2.4, ink)
	PixelBrush.disc(img, 17.0, 22.0, 2.4, 2.6, ink)
	PixelBrush.disc(img, 17.0, 29.5, 3.4, 5.4, ink)
	for y: int in [27, 30, 33]:
		PixelBrush.rect(img, 15, y, 5, 1, HONEY5[2])
	_line(img, 17, 34, 17, 38, ink)
	PixelBrush.px(img, 16, 16, HONEY5[4])
	PixelBrush.px(img, 18, 16, HONEY5[4])
	_amber_dots(img, [Vector2(13, 12), Vector2(22, 36), Vector2(12, 34), Vector2(21, 12)], f)
	_crack(img, [Vector2(6, 38), Vector2(10, 34), Vector2(9, 29)], HONEY5)
	return _done(img)


static func _amber_dots(img: Image, at: Array[Vector2], f: int) -> void:
	for i: int in range(at.size()):
		PixelBrush.px(img, roundi(at[i].x), roundi(at[i].y) - (f + i) % 3, HONEY5[4])


static func _candle_flame(img: Image, x: int, y: int, tall: int, lean: int) -> void:
	PixelBrush.disc(img, float(x) + 0.5, float(y) - float(tall) * 0.4, 1.9, float(tall) * 0.5, HONEY5[2])
	PixelBrush.rect(img, x, y - tall + 2, 1, tall - 2, Color("#fff0b0"))
	PixelBrush.px(img, x + lean, y - tall - 1, HONEY5[3])


static func _wax_candles(v: int, f: int) -> Image:
	var r: Array[Color] = _r5(Color("#d8b070"))
	var list: Array = []
	var img: Image
	if v == 1:
		# Cirios sobre un cráneo de escarabajo, chorreando por las cuencas
		img = PixelBrush.canvas(32, 42)
		var b: Array[Color] = _r5(Color("#b48a58"))
		_mound(img, 16.0, 37.5, 13.0, 3.0, FarProps.WAX.darkened(0.12))
		PixelBrush.blob(img, 16.0, 28.0, 11.5, 8.0, [b[0], b[1], b[2], b[3]])
		PixelBrush.disc(img, 11.0, 31.0, 2.8, 2.6, b[0])
		PixelBrush.disc(img, 21.0, 31.0, 2.8, 2.6, b[0])
		_path(img, [Vector2(11, 36), Vector2(8, 39), Vector2(11, 41)], b[3], 2)
		_path(img, [Vector2(20, 36), Vector2(23, 39), Vector2(20, 41)], b[1], 2)
		list = [[6, 20, 4, 8], [22, 18, 4, 9], [13, 13, 6, 12]]
	else:
		# Altar de cirios derretidos unos sobre otros
		img = PixelBrush.canvas(34, 42)
		PixelBrush.blob(img, 17.0, 37.0, 15.0, 3.8, [r[1], r[2], r[3], r[4]])
		PixelBrush.blob(img, 17.0, 32.0, 11.0, 4.0, [r[1], r[2], r[3], r[4]])
		list = [[3, 25, 4, 11], [26, 23, 5, 12], [8, 18, 5, 15], [21, 15, 5, 17], [14, 10, 6, 22]]
	for i: int in range(list.size()):
		var c: Array = list[i]
		var x: int = c[0]
		var y: int = c[1]
		var w: int = c[2]
		for k: int in range(int(c[3])):
			_span(img, x, y + k, w, r)
		PixelBrush.rect(img, x, y, w, 1, r[4])
		_run_wax(img, x + w - 2, y, 4 + i % 3 * 2, r, 1)
		_run_wax(img, x - 1, y + 1, 3 + (i * 2) % 5, r, 1)
		PixelBrush.rect(img, x + w / 2, y - 1, 1, 1, PixelBrush.INK)
		_candle_flame(img, x + w / 2, y - 1, 5 + (f + i) % 3, (f + i) % 2)
	return _done(img)


static func _comb_arch(v: int, _f: int) -> Image:
	var img: Image = PixelBrush.canvas(70, 64)
	var r: Array[Color] = _r5(FarProps.WAX)
	var s: Array[Color] = [r[0], r[0], r[1], r[2], r[3]]
	var dark: Color = Color("#3a1a0a")
	_mound(img, 11.0, 59.0, 10.5, 3.6, FarProps.WAX.darkened(0.12))
	_mound(img, 59.0, 59.0, 10.0, 3.6, FarProps.WAX.darkened(0.12))
	var back: Array[Vector2i] = [Vector2i(6, 52), Vector2i(5, 38), Vector2i(8, 23), Vector2i(17, 11), Vector2i(64, 52), Vector2i(65, 38), Vector2i(62, 23), Vector2i(53, 11)]
	for c: Vector2i in back:
		_cell(img, c.x, c.y, 6, r if c.x < 35 else s, dark)
	var i: int = 0
	for c: Vector2i in [Vector2i(13, 45), Vector2i(12, 31), Vector2i(18, 19), Vector2i(28, 10), Vector2i(13, 56), Vector2i(57, 45), Vector2i(58, 31), Vector2i(52, 19), Vector2i(42, 10), Vector2i(57, 56), Vector2i(35, 7)]:
		if v == 1 and c.x > 20 and c.x < 45:
			i += 1
			continue
		_cell(img, c.x, c.y, 8 if i % 4 != 3 else 7, r if c.x < 36 else s, HONEY5[2] if i % 3 == 0 else (dark if i % 3 == 1 else HONEY5[1]))
		if i % 3 == 0:
			PixelBrush.rect(img, c.x - 2, c.y - 3, 3, 2, HONEY5[4])
		i += 1
	if v == 0:
		for d: Vector3i in [Vector3i(24, 18, 7), Vector3i(31, 15, 5), Vector3i(35, 15, 12), Vector3i(44, 18, 6)]:
			_drip(img, d.x, d.y, d.z)
		PixelBrush.blob(img, 35.0, 3.0, 9.0, 2.6, [r[1], r[2], r[3], r[4]], 0.3)
	else:
		# La clave se hundió: cuelgan los restos
		_drip(img, 21, 27, 9)
		_drip(img, 49, 27, 6)
		_run_wax(img, 24, 21, 10, r, 3)
		_run_wax(img, 44, 20, 7, r, 3)
		_cell(img, 27, 57, 5, r, dark)
		_cell(img, 36, 58, 4, r, HONEY5[2])
	for d: Vector3i in [Vector3i(5, 58, 2), Vector3i(8, 45, 5), Vector3i(63, 44, 6), Vector3i(20, 50, 7)]:
		_run_wax(img, d.x, d.y, d.z, r)
	return _done(img)


# --- Archivo sin Fondo ---------------------------------------------------------------------

const PAPER5: Array[Color] = [Color("#5e4c48"), Color("#9c8468"), Color("#d0c098"), Color("#ece0bc"), Color("#fffbe8")]
const INK5: Array[Color] = [Color("#0c0f22"), Color("#1c2248"), Color("#2c3876"), Color("#5468c0"), Color("#a8b8ff")]
const WAX_RED: Color = Color("#a8323e")


static func _register_archive() -> void:
	PropVariants.register("prop_book_tower", 5, _book_tower, {"flip": true, "foot": FOOT, "tall": true, "low": 1, "weights": [1.0, 1.0, 1.0, 1.0, 0.7], "each": [
		{"size": Vector2i(34, 66)}, {"size": Vector2i(44, 36), "shadow": Vector2(1.9, 0.95)}, {"size": Vector2i(46, 54), "shadow": Vector2(2.0, 0.95), "foot": 6.0},
		{"size": Vector2i(36, 58), "foot": 6.0}, {"size": Vector2i(38, 48)},
	]})
	PropVariants.register("prop_scroll_heap", 4, _scroll_heap, {"foot": FOOT, "tall": true, "each": [
		{"size": Vector2i(42, 34)}, {"size": Vector2i(42, 36)}, {"size": Vector2i(32, 46), "foot": 6.0}, {"size": Vector2i(36, 50), "foot": 5.0},
	]})
	PropVariants.register("prop_ink_well", 4, _ink_well, {"frames": 6, "foot": FOOT, "tall": true, "low": 1, "each": [
		{"size": Vector2i(34, 46), "light": Vector2(15, 26)}, {"size": Vector2i(46, 34), "light": Vector2(27, 21)},
		{"size": Vector2i(30, 44), "light": Vector2(14, 26), "foot": 5.0}, {"size": Vector2i(38, 52), "light": Vector2(16, 20), "foot": 6.0},
	]})
	PropVariants.register("prop_paper_lantern", 3, _paper_lantern, {"frames": 6, "tone": 0.0, "foot": FOOT, "weights": [2.0, 1.0, 1.0], "each": [
		{"light": Vector2(18, 21), "foot": 6.0}, {"light": Vector2(26, 24), "foot": 6.0}, {"light": Vector2(20, 24), "foot": 5.0},
	]})
	PropVariants.register("prop_lectern", 3, _lectern, {"frames": 4, "foot": FOOT, "each": [{"foot": 6.0}, {}, {"foot": 5.0}]})
	PropVariants.register("prop_ladder_shelf", 2, _ladder_shelf, {"foot": FOOT, "tall": true, "size": Vector2i(64, 72)})


## Tomo tumbado visto desde arriba: tapa, lomo con nervios de latón o canto de hojas (`leaf`).
static func _tome(img: Image, x: int, y: int, w: int, h: int, c: Color, leaf: bool = false) -> void:
	var r: Array[Color] = _r5(c)
	# La tapa asoma en perspectiva
	PixelBrush.rect(img, x + 1, y, w - 2, 1, r[4])
	PixelBrush.rect(img, x, y + 1, w, 1, r[3])
	var top: int = y + 2
	if leaf:
		PixelBrush.rect(img, x, top, w, h, PAPER5[2])
		PixelBrush.rect(img, x + w * 2 / 3, top, w - w * 2 / 3, h, PAPER5[1])
		for i: int in range(1, h - 1, 2):
			PixelBrush.rect(img, x + 1, top + i, w - 3, 1, PAPER5[1] if i % 4 == 1 else PAPER5[3])
		PixelBrush.rect(img, x, top, 2, h, r[3])
		PixelBrush.rect(img, x, top + h - 1, w, 1, r[1])
		PixelBrush.rect(img, x, top, w, 1, PAPER5[0])
		return
	PixelBrush.rect(img, x, top, w, h, r[2])
	PixelBrush.rect(img, x, top, 2, h, r[3])
	PixelBrush.rect(img, x + w * 2 / 3, top, w - w * 2 / 3, h, r[1])
	PixelBrush.rect(img, x, top + h - 1, w, 1, r[0])
	for k: int in [w / 5, w * 4 / 5]:
		PixelBrush.rect(img, x + k, top, 1, h - 1, Color("#e8c878") if k < w / 2 else FarProps.BRASS)
	if w >= 14 and h >= 3:
		PixelBrush.rect(img, x + w / 2 - 2, top + h / 2 - 1, 4, 1, Color("#e8c878"))


## Tomo de pie apoyado, con el lomo hacia fuera y vencido `lean` píxeles en lo alto.
static func _standing(img: Image, x: int, y: int, w: int, h: int, c: Color, lean: int = 0) -> void:
	var r: Array[Color] = _r5(c)
	for i: int in range(h):
		var sx: int = x + roundi(float(lean) * (1.0 - float(i) / float(h)))
		_span(img, sx, y + i, w, r)
		if i == 3 or i == h - 5:
			PixelBrush.rect(img, sx, y + i, w, 1, FarProps.BRASS)
	PixelBrush.rect(img, x + lean, y, w, 1, r[4])


## Libro abierto boca arriba, centrado en (cx, y).
static func _open_book(img: Image, cx: int, y: int, half: int) -> void:
	_face(img, [Vector2(cx, y), Vector2(cx - half, y - 4), Vector2(cx - half, y), Vector2(cx, y + 4)], PAPER5[3])
	_face(img, [Vector2(cx, y), Vector2(cx + half, y - 4), Vector2(cx + half, y), Vector2(cx, y + 4)], PAPER5[2])
	_line(img, cx - half, y - 4, cx, y, PAPER5[4])
	_line(img, cx - half, y + 1, cx, y + 5, Color("#5c2430"))
	_line(img, cx, y + 5, cx + half, y + 1, Color("#3c1828"))
	_line(img, cx, y, cx, y + 4, PAPER5[0])
	for i: int in range(2):
		_line(img, cx - half + 2, y - 1 + i * 2 - 1, cx - 2, y + 1 + i, INK5[3])
		_line(img, cx + 2, y + 1 + i, cx + half - 3, y - 2 + i * 2, INK5[2])


static func _sheet(img: Image, x: int, y: int, w: int) -> void:
	_face(img, [Vector2(x, y), Vector2(x + w, y - 1), Vector2(x + w + 2, y + 3), Vector2(x + 2, y + 4)], PAPER5[2])
	_line(img, x, y, x + w, y - 1, PAPER5[4])
	_line(img, x + 3, y + 2, x + w - 1, y + 1, PAPER5[1])


static func _book_tower(v: int, _f: int) -> Image:
	var c: Array[Color] = FarProps.COVERS
	match v:
		1:
			# Se vino abajo: el resto de la pila, y lo demás por el suelo
			var img: Image = PixelBrush.canvas(44, 36)
			_sheet(img, 2, 29, 7)
			_sheet(img, 32, 31, 7)
			_standing(img, 27, 13, 6, 18, c[3], 5)
			_standing(img, 34, 17, 5, 15, c[4], 4)
			_tome(img, 7, 27, 23, 4, c[1])
			_tome(img, 9, 21, 20, 4, c[0], true)
			_tome(img, 7, 15, 19, 4, c[2])
			_open_book(img, 16, 11, 9)
			_line(img, 12, 14, 12, 21, WAX_RED)
			PixelBrush.rect(img, 11, 21, 2, 2, WAX_RED.lightened(0.2))
			return _done(img)
		2:
			# Dos torres que se sostienen la una a la otra
			var img: Image = PixelBrush.canvas(46, 54)
			var y: int = 49
			for t: Array in [[25, 18, 4, 2, false], [27, 17, 5, 0, true], [25, 18, 4, 4, false], [28, 15, 4, 3, false], [27, 16, 4, 1, true]]:
				y -= int(t[2]) + 2
				_tome(img, t[0], y, t[1], t[2], c[t[3]], t[4])
			_standing(img, 33, y - 13, 6, 14, c[0], -4)
			y = 50
			for t: Array in [[3, 21, 5, 0, false], [5, 18, 4, 3, true], [3, 19, 4, 1, false], [6, 17, 4, 4, false], [4, 18, 5, 2, true], [7, 16, 4, 0, false], [9, 15, 4, 3, false]]:
				y -= int(t[2]) + 2
				_tome(img, t[0], y, t[1], t[2], c[t[3]], t[4])
			_sheet(img, 13, y - 2, 6)
			_line(img, 20, 20, 21, 28, WAX_RED)
			return _done(img)
		3:
			# Escalera de caracol: cada tomo gira un poco sobre el de abajo
			var img: Image = PixelBrush.canvas(36, 58)
			var y: int = 53
			for i: int in range(9):
				var turn: float = float(i) * 0.75
				var w: int = roundi(20.0 - 5.0 * absf(sin(turn)) - float(i) * 0.4)
				var h: int = 4 if i % 3 != 0 else 3
				y -= h + 2
				_tome(img, roundi(18.0 + sin(turn) * 6.0 - float(w) * 0.5), y, w, h, c[(i * 2 + 1) % 5], i % 3 == 1)
			_prism(img, Vector2(19, y), Vector2(21, y - 6), 2.0, PAPER5)
			_sheet(img, 3, 50, 6)
			return _done(img)
		4:
			# Un solo tomo, colosal, cerrado con cadenas por algo sería
			var img: Image = PixelBrush.canvas(38, 48)
			var r: Array[Color] = _r5(Color("#2f5a54"))
			var brass: Array[Color] = _r5(FarProps.BRASS)
			_face(img, [Vector2(28, 7), Vector2(34, 4), Vector2(34, 40), Vector2(28, 44)], PAPER5[1])
			for x: int in [29, 31, 33]:
				_line(img, x, 7, x, 42 - (x - 28) / 2, PAPER5[2] if x == 29 else PAPER5[0])
			_face(img, [Vector2(5, 7), Vector2(11, 3), Vector2(35, 3), Vector2(29, 7)], r[3])
			_line(img, 11, 3, 34, 3, r[4])
			PixelBrush.rect(img, 5, 7, 24, 37, r[2])
			PixelBrush.rect(img, 5, 7, 4, 37, r[3])
			PixelBrush.rect(img, 6, 7, 1, 37, r[4])
			PixelBrush.rect(img, 9, 7, 1, 37, r[0])
			PixelBrush.rect(img, 23, 8, 6, 36, r[1])
			for p: Vector2i in [Vector2i(10, 7), Vector2i(25, 7), Vector2i(10, 40), Vector2i(25, 40)]:
				PixelBrush.rect(img, p.x, p.y, 4, 4, brass[2])
				PixelBrush.rect(img, p.x, p.y, 4, 1, brass[4])
			# Emblema: torre de archivo dentro de un rombo (nada de ojos, que esos muerden)
			_face(img, [Vector2(19, 11), Vector2(25, 19), Vector2(19, 27), Vector2(13, 19)], brass[1])
			_face(img, [Vector2(19, 13), Vector2(23, 19), Vector2(19, 25), Vector2(15, 19)], r[0])
			_path(img, [Vector2(13, 19), Vector2(19, 11), Vector2(24, 18)], brass[4])
			PixelBrush.rect(img, 18, 16, 2, 6, brass[3])
			PixelBrush.rect(img, 17, 21, 4, 1, brass[2])
			for y: int in range(29, 35):
				for x: int in range(4, 35):
					if y - 29 == (x - 4) / 12 + (1 if x % 4 < 2 else 0):
						PixelBrush.rect(img, x, y, 1, 2, Color("#b4b0b8") if x % 4 < 2 else Color("#5c5866"))
			PixelBrush.rect(img, 17, 30, 5, 6, brass[2])
			PixelBrush.rect(img, 17, 30, 5, 1, brass[4])
			PixelBrush.rect(img, 19, 32, 1, 2, brass[0])
			_tome(img, 2, 41, 14, 3, c[1])
			_sheet(img, 24, 43, 8)
			return _done(img)
	# Torre altísima que se tuerce y no se cae por educación
	var img: Image = PixelBrush.canvas(34, 66)
	var y: int = 62
	for t: Array in [[5, 24, 5, 1, false], [7, 21, 4, 0, true], [5, 22, 4, 3, false], [8, 19, 4, 4, false], [9, 19, 5, 2, true], [7, 18, 4, 0, false], [10, 18, 4, 1, false], [12, 16, 4, 3, true], [11, 15, 3, 4, false]]:
		y -= int(t[2]) + 2
		_tome(img, t[0], y, t[1], t[2], c[t[3]], t[4])
	_open_book(img, 18, y - 3, 10)
	_line(img, 25, 33, 25, 41, WAX_RED)
	PixelBrush.rect(img, 24, 41, 2, 2, WAX_RED.lightened(0.2))
	_line(img, 6, 57, 4, 62, PAPER5[2], 2)
	return _done(img)


## Pergamino enrollado tumbado: cilindro con su espiral en el extremo izquierdo y cinta lacrada.
static func _roll(img: Image, x: int, y: int, w: int, rad: int, seal: Color, cut: int = 0) -> void:
	var h: int = rad * 2 + 1
	for i: int in range(h):
		var u: float = float(i) / float(h)
		var tone: Color = PAPER5[4] if i == 1 else (PAPER5[3] if u < 0.35 else (PAPER5[2] if u < 0.68 else PAPER5[1]))
		PixelBrush.rect(img, x, y + i, w - (i * 7 + cut) % 3, 1, tone)
	PixelBrush.rect(img, x, y + h - 1, w - 1, 1, PAPER5[0])
	PixelBrush.disc(img, float(x) + 0.5, float(y + rad) + 0.5, float(rad) * 0.75 + 0.6, float(rad) + 0.7, PAPER5[1])
	PixelBrush.disc(img, float(x) + 0.5, float(y + rad) + 0.5, float(rad) * 0.55 + 0.3, float(rad) - 0.1, PAPER5[3])
	PixelBrush.rect(img, x, y + rad, 1 if rad < 3 else 2, 1 if rad < 3 else 2, PAPER5[0])
	PixelBrush.rect(img, x + w / 2, y, 2, h, seal.darkened(0.25))
	PixelBrush.rect(img, x + w / 2, y, 2, 2, seal)
	PixelBrush.rect(img, x + w / 2 - 1, y + rad - 1, 4, 3, seal)
	PixelBrush.px(img, x + w / 2 - 1, y + rad - 1, seal.lightened(0.45))


static func _scribble(img: Image, x: int, y: int, w: int, rows: int) -> void:
	for i: int in range(rows):
		PixelBrush.rect(img, x, y + i * 3, w - (i * 5) % 4, 1, INK5[3] if i % 3 != 2 else INK5[2])


static func _scroll_heap(v: int, _f: int) -> Image:
	var blue: Color = Color("#3c5890")
	match v:
		1:
			# Uno se desenrolló y nadie encuentra el final
			var img: Image = PixelBrush.canvas(42, 36)
			_roll(img, 5, 25, 24, 3, WAX_RED)
			_roll(img, 9, 18, 21, 3, blue, 1)
			_face(img, [Vector2(16, 8), Vector2(28, 8), Vector2(31, 18), Vector2(30, 26), Vector2(38, 32), Vector2(25, 33), Vector2(18, 26), Vector2(19, 18)], PAPER5[2])
			_face(img, [Vector2(16, 8), Vector2(20, 8), Vector2(23, 18), Vector2(22, 26), Vector2(29, 33), Vector2(25, 33), Vector2(18, 26), Vector2(19, 18)], PAPER5[3])
			_path(img, [Vector2(16, 9), Vector2(19, 18), Vector2(18, 26), Vector2(25, 33)], PAPER5[4])
			_path(img, [Vector2(28, 9), Vector2(31, 18), Vector2(30, 26), Vector2(37, 32)], PAPER5[1])
			_scribble(img, 21, 13, 8, 5)
			_line(img, 25, 29, 31, 30, INK5[3])
			_roll(img, 11, 4, 22, 2, WAX_RED)
			PixelBrush.rect(img, 7, 6, 4, 2, FarProps.BRASS)
			PixelBrush.rect(img, 33, 6, 4, 2, FarProps.BRASS.darkened(0.3))
			return _done(img)
		2:
			# Barril de pergaminos en pie, como lanzas en un armero
			var img: Image = PixelBrush.canvas(32, 46)
			for s: Array in [[8, 4, 24, -1, 5], [13, 1, 26, 0, 5], [19, 5, 24, 1, 5], [6, 13, 16, -1, 5], [10, 11, 18, 0, 6], [16, 9, 20, 1, 5], [21, 12, 17, 1, 6]]:
				var h: int = s[2]
				for i: int in range(h):
					_span(img, int(s[0]) + roundi(float(s[3]) * (1.0 - float(i) / float(h))), int(s[1]) + i, s[4], PAPER5)
				var x: int = int(s[0]) + int(s[3])
				PixelBrush.disc(img, float(x) + float(s[4]) * 0.5, float(s[1]) + 0.5, float(s[4]) * 0.5 + 0.3, 1.8, PAPER5[3])
				PixelBrush.rect(img, x + 2, s[1], 2, 1, PAPER5[0])
				PixelBrush.rect(img, x, int(s[1]) + 5, s[4], 2, [WAX_RED, blue, FarProps.BRASS][int(s[1]) % 3])
				PixelBrush.rect(img, x + int(s[4]), int(s[1]) + 1, 1, h - 1, PAPER5[0])
			var wood: Array[Color] = _r5(FarProps.WOOD)
			_lathe(img, [Vector3(25, 16, 10), Vector3(33, 16, 11.5), Vector3(42, 16, 9.5)], wood)
			for x: int in [10, 15, 20, 24]:
				_line(img, x, 26, x, 41, wood[0])
			for y: int in [28, 38]:
				PixelBrush.rect(img, 5, y, 22, 2, Color("#8a7848"))
				PixelBrush.rect(img, 5, y, 13, 1, Color("#e0c680"))
			PixelBrush.rect(img, 6, 25, 20, 1, wood[4])
			return _done(img)
		3:
			# Un edicto gigantesco, clavado en su varal
			var img: Image = PixelBrush.canvas(36, 50)
			_roll(img, 3, 41, 17, 2, blue)
			_roll(img, 17, 40, 16, 3, WAX_RED, 1)
			_face(img, [Vector2(6, 7), Vector2(29, 7), Vector2(30, 38), Vector2(26, 41), Vector2(21, 37), Vector2(15, 42), Vector2(10, 38), Vector2(7, 40)], PAPER5[2])
			_face(img, [Vector2(6, 7), Vector2(11, 7), Vector2(12, 39), Vector2(10, 38), Vector2(7, 40)], PAPER5[3])
			_face(img, [Vector2(25, 7), Vector2(29, 7), Vector2(30, 38), Vector2(26, 41)], PAPER5[1])
			_line(img, 6, 8, 7, 38, PAPER5[4])
			PixelBrush.rect(img, 11, 12, 13, 2, INK5[2])
			_scribble(img, 10, 17, 16, 5)
			_line(img, 23, 28, 27, 35, PAPER5[0])
			PixelBrush.disc(img, 18.0, 34.0, 3.0, 3.0, WAX_RED)
			PixelBrush.px(img, 17, 33, WAX_RED.lightened(0.5))
			_roll(img, 5, 3, 26, 2, WAX_RED.darkened(0.2))
			PixelBrush.rect(img, 1, 5, 4, 2, FarProps.BRASS)
			PixelBrush.rect(img, 31, 5, 4, 2, FarProps.BRASS.darkened(0.3))
			return _done(img)
	# Leñera de pergaminos lacrados
	var img: Image = PixelBrush.canvas(42, 34)
	_roll(img, 14, 24, 25, 3, blue)
	_roll(img, 4, 23, 24, 3, WAX_RED, 1)
	_roll(img, 17, 16, 21, 3, WAX_RED, 2)
	_roll(img, 6, 15, 22, 3, FarProps.BRASS)
	_roll(img, 11, 8, 20, 3, blue, 1)
	_roll(img, 17, 3, 15, 2, WAX_RED)
	_sheet(img, 29, 29, 8)
	return _done(img)


## Pluma de `nib` (punta) a `top`, con el raquis marcado y las barbas abiertas.
static func _quill(img: Image, nib: Vector2, top: Vector2, w: float, c: Array[Color]) -> void:
	var a: Vector2 = nib.lerp(top, 0.30)
	var n: Vector2 = Vector2(-(top - nib).y, (top - nib).x).normalized()
	var m: Vector2 = nib.lerp(top, 0.70)
	_face(img, [a, m + n * w, top, m - n * w], c[2])
	_face(img, [a, m - n * w, top], c[3] if n.x > 0.0 else c[1])
	_line(img, a.x, a.y, m.x + n.x * w * 0.8, m.y + n.y * w * 0.8, c[1] if n.x > 0.0 else c[3])
	PixelBrush.line(img, nib, top, c[4])
	PixelBrush.line(img, m - n * w, m - n * (w * 0.2), c[0])
	PixelBrush.line(img, nib, nib.lerp(top, 0.1), PixelBrush.INK)


static func _ink_well(v: int, f: int) -> Image:
	var iron: Array[Color] = _r5(Color("#4a5478"))
	var brass: Array[Color] = _r5(FarProps.BRASS)
	var g: float = _pulse(f)
	var lift: float = float([0, 1, 2, 2, 1, 0][f])
	match v:
		1:
			# Volcado: la tinta se extiende y algo la lee desde abajo
			var img: Image = PixelBrush.canvas(46, 34)
			PixelBrush.disc(img, 30.0, 27.0, 14.5, 5.0, INK5[1])
			PixelBrush.disc(img, 30.0, 26.6, 12.0, 3.4, INK5[2])
			PixelBrush.disc(img, 32.0, 27.0, 3.6 + g, 1.6, INK5[3])
			PixelBrush.rect(img, 31, 26, 2 + f % 2, 1, INK5[4])
			PixelBrush.rect(img, 23, 24, 5, 1, INK5[4])
			PixelBrush.blob(img, 13.0, 19.0, 11.5, 10.0, [iron[0], iron[1], iron[2], iron[3]])
			for x: int in [7, 17]:
				_line(img, x, 11, x - 1, 27, brass[1], 2)
				_line(img, x, 11, x - 1, 22, brass[3])
			PixelBrush.disc(img, 25.0, 20.0, 3.4, 6.6, iron[3])
			PixelBrush.disc(img, 25.6, 20.0, 2.6, 5.4, INK5[0])
			_face(img, [Vector2(24, 22), Vector2(28, 21), Vector2(33, 26), Vector2(24, 27)], INK5[1])
			_line(img, 25, 22, 29, 25, INK5[3])
			_quill(img, Vector2(24, 30), Vector2(43, 14 - int(lift) / 2), 3.0, PAPER5)
			return _done(img)
		2:
			# Redoma de cristal: la tinta da vueltas sola
			var img: Image = PixelBrush.canvas(30, 44)
			_lathe(img, [Vector3(37, 15, 9), Vector3(41, 15, 11)], brass)
			PixelBrush.blob(img, 15.0, 27.0, 12.0, 11.5, [INK5[1], INK5[2], Color("#7088b8"), Color("#c4d8f0")], 0.05)
			PixelBrush.disc(img, 15.0, 29.0, 10.0, 8.4, INK5[1])
			PixelBrush.disc(img, 15.0, 22.5, 9.4, 2.0, INK5[3])
			for i: int in range(9):
				var a: float = TAU * (float(i) / 9.0 + float(f) / 6.0)
				var far: float = 2.0 + float(i) * 0.75
				PixelBrush.rect(img, roundi(15.0 + cos(a) * far), roundi(29.5 + sin(a) * far * 0.7), 2, 1, INK5[4] if i < 4 else INK5[3])
			_line(img, 6, 22, 5, 29, Color("#e8f4ff"))
			PixelBrush.rect(img, 8, 19, 3, 1, Color("#e8f4ff"))
			_lathe(img, [Vector3(9, 15, 5), Vector3(11, 15, 5), Vector3(12, 15, 3.5), Vector3(17, 15, 4)], _r5(Color("#7088b8")))
			PixelBrush.rect(img, 11, 13, 9, 2, brass[2])
			PixelBrush.rect(img, 11, 13, 5, 1, brass[4])
			_lathe(img, [Vector3(4, 15, 2), Vector3(6, 15, 3.4), Vector3(9, 15, 3)], brass)
			_line(img, 24, 16, 26, 34, brass[1])
			PixelBrush.rect(img, 4, 36, 22, 2, brass[2])
			PixelBrush.rect(img, 4, 36, 13, 1, brass[4])
			return _done(img)
		3:
			# Pozo de brocal: la tinta saca un dedo y tres plumas toman nota
			var img: Image = PixelBrush.canvas(38, 52)
			_quill(img, Vector2(26, 27), Vector2(35, 5 - int(lift) / 2), 3.4, PAPER5)
			_quill(img, Vector2(10, 27), Vector2(3, 9 + int(lift) / 2), 3.0, [Color("#2c1c30"), Color("#54304c"), Color("#84507a"), Color("#b484a8"), Color("#e4c4dc")])
			var reach: Vector2 = Vector2([18, 19, 21, 22, 21, 19][f], 9)
			BiomeKit.blade(img, Vector2(17, 30), Vector2(10, 17), reach, 7.0, 2.0, [INK5[0], INK5[1], INK5[2], INK5[4]])
			PixelBrush.disc(img, reach.x + 0.5, reach.y, 2.2, 2.0, INK5[3])
			PixelBrush.px(img, roundi(reach.x), roundi(reach.y) - 1, INK5[4])
			_lathe(img, [Vector3(27, 18, 14), Vector3(31, 18, 14), Vector3(33, 18, 11), Vector3(42, 18, 12), Vector3(48, 18, 13)], iron)
			PixelBrush.disc(img, 18.0, 27.5, 13.6, 3.0, iron[3])
			PixelBrush.disc(img, 18.0, 27.8, 11.6, 2.1, INK5[1])
			BiomeKit.blade(img, Vector2(17, 28), Vector2(14, 25), Vector2(13, 22), 7.0, 5.0, [INK5[0], INK5[1], INK5[2], INK5[4]])
			PixelBrush.rect(img, 20, 27, 4 + f % 2, 1, INK5[4])
			for x: int in [10, 18, 26]:
				PixelBrush.rect(img, x - 1, 36, 3, 6, iron[0])
				PixelBrush.rect(img, x - 1, 36, 1, 5, brass[3] if x < 20 else brass[1])
			PixelBrush.rect(img, 5, 45, 26, 1, iron[4])
			PixelBrush.rect(img, 24, 29, 3, 5 + g_int(f, 4), INK5[1])
			PixelBrush.rect(img, 24, 29, 1, 4, INK5[3])
			return _done(img)
	# Caldero de garras: la pluma escribe sola en el aire
	var img: Image = PixelBrush.canvas(34, 46)
	for x: int in [7, 23]:
		_line(img, x, 36, x - (3 if x < 16 else -3), 42, brass[3] if x < 16 else brass[1], 3)
	_lathe(img, [Vector3(23, 15, 9), Vector3(26, 15, 8), Vector3(30, 15, 13), Vector3(36, 15, 13), Vector3(41, 15, 7)], iron)
	PixelBrush.rect(img, 2, 32, 26, 2, brass[1])
	PixelBrush.rect(img, 2, 32, 17, 1, brass[4])
	for x: int in [7, 14, 21]:
		PixelBrush.rect(img, x, 31, 3, 4, brass[2])
		PixelBrush.px(img, x, 31, brass[4])
		PixelBrush.px(img, x + 1, 33, INK5[3])
	_lathe(img, [Vector3(20, 15, 10.5), Vector3(23, 15, 10.5)], iron)
	PixelBrush.disc(img, 15.0, 20.0, 10.5, 2.6, iron[4])
	PixelBrush.disc(img, 15.0, 20.4, 8.8, 1.8, INK5[1])
	PixelBrush.rect(img, 9, 20, 4 + f % 3, 1, INK5[4])
	PixelBrush.rect(img, 5, 22, 3, [7, 8, 9, 11, 12, 8][f], INK5[1])
	PixelBrush.rect(img, 5, 22, 1, 5, INK5[3])
	_quill(img, Vector2(17, 19.0 - lift), Vector2(30, 1.0), 4.0, PAPER5)
	return _done(img)


## Farol de papel con varillas, tapas de latón y borla. `rad` es su medio ancho.
static func _lantern(img: Image, cx: float, cy: float, rad: float, tall: float, g: float, torn: bool = false) -> void:
	var glow: Array[Color] = PixelBrush.ramp(Color("#f0b860").lerp(Color("#ffd890"), g))
	glow[0] = Color("#b8642c")
	PixelBrush.blob(img, cx, cy, rad, tall, glow, 0.25)
	var y: int = roundi(cy - tall) + 3
	while y < roundi(cy + tall) - 1:
		var half: float = rad * sqrt(maxf(0.0, 1.0 - pow((float(y) - cy) / tall, 2.0))) - 0.5
		PixelBrush.rect(img, roundi(cx - half), y, roundi(half * 2.0), 1, Color("#c07a34"))
		y += 3
	PixelBrush.disc(img, cx, cy + 0.5, rad * 0.32, tall * 0.42, Color("#fff8dc"))
	if torn:
		_face(img, [Vector2(cx + 1, cy + 1), Vector2(cx + rad, cy - 2), Vector2(cx + rad, cy + tall * 0.6)], Color("#4c2c20"))
		_line(img, cx + 1, cy + 1, cx + rad - 1, cy + tall * 0.5, Color("#ffe8b0"))
	for s: float in [-1.0, 1.0]:
		PixelBrush.rect(img, roundi(cx - rad * 0.5), roundi(cy + s * tall) - 1, roundi(rad), 2, FarProps.BRASS)
		PixelBrush.rect(img, roundi(cx - rad * 0.5), roundi(cy + s * tall) - 1, roundi(rad * 0.6), 1, Color("#f0d488"))
	PixelBrush.rect(img, roundi(cx), roundi(cy + tall) + 1, 1, 2, WAX_RED)
	PixelBrush.rect(img, roundi(cx) - 1, roundi(cy + tall) + 3, 3, 3, WAX_RED)
	PixelBrush.px(img, roundi(cx) - 1, roundi(cy + tall) + 3, WAX_RED.lightened(0.4))


static func _paper_lantern(v: int, f: int) -> Image:
	var wood: Array[Color] = _r5(FarProps.WOOD)
	var iron: Array[Color] = _r5(Color("#5c5866"))
	var g: float = _pulse(f)
	var sway: float = float([0, 0, 1, 1, 1, 0][f])
	match v:
		1:
			# Poste de cruce: dos faroles y un letrero que ya no dice nada
			var img: Image = PixelBrush.canvas(34, 58)
			_lathe(img, [Vector3(4, 17, 1.5), Vector3(50, 17, 1.5), Vector3(51, 17, 5), Vector3(54, 17, 7)], wood)
			PixelBrush.rect(img, 4, 7, 26, 2, wood[3])
			PixelBrush.rect(img, 4, 9, 26, 1, wood[0])
			_line(img, 10, 9, 16, 15, wood[2])
			_line(img, 24, 9, 18, 15, wood[1])
			PixelBrush.rect(img, 15, 2, 4, 2, FarProps.BRASS)
			PixelBrush.rect(img, 7, 10, 1, 3, iron[3])
			PixelBrush.rect(img, 26, 10, 1, 7, iron[3])
			_lantern(img, 7.5, 20.0, 5.4, 6.4, g)
			_lantern(img, 26.5, 24.0, 5.4, 6.4, 1.0 - g)
			_face(img, [Vector2(10, 35), Vector2(24, 34), Vector2(27, 37), Vector2(24, 41), Vector2(10, 41)], wood[3])
			_line(img, 10, 41, 24, 41, wood[0])
			PixelBrush.rect(img, 12, 37, 9, 1, wood[1])
			PixelBrush.rect(img, 12, 39, 6, 1, wood[1])
			return _done(img)
		2:
			# Poste vencido sobre un montón de libros; el papel, rajado, aún alumbra
			var img: Image = PixelBrush.canvas(34, 46)
			BiomeKit.blade(img, Vector2(8, 42), Vector2(5, 14), Vector2(20, 8), 4.0, 2.4, [wood[0], wood[1], wood[2], wood[3]])
			_line(img, 20, 8, 21 + sway * 0.5, 15, iron[3])
			_lantern(img, 21.0 + sway, 24.0, 6.6, 7.6, g, true)
			_tome(img, 3, 36, 15, 4, FarProps.COVERS[0])
			_tome(img, 11, 38, 13, 3, FarProps.COVERS[1], true)
			_line(img, 7, 28, 10, 28, WAX_RED, 2)
			return _done(img)
	# Báculo de madera tallada con gancho de hierro
	var img: Image = PixelBrush.canvas(28, 54)
	_lathe(img, [Vector3(8, 6, 1.5), Vector3(45, 6, 1.5), Vector3(46, 6, 4), Vector3(50, 6, 5.5)], wood)
	for y: int in [16, 32]:
		PixelBrush.rect(img, 4, y, 5, 2, FarProps.BRASS)
		PixelBrush.rect(img, 4, y, 3, 1, Color("#f0d488"))
	_path(img, [Vector2(5, 9), Vector2(7, 4), Vector2(13, 2), Vector2(18, 5), Vector2(18, 8)], iron[3], 2)
	_path(img, [Vector2(6, 9), Vector2(8, 5), Vector2(13, 4), Vector2(17, 6)], iron[1])
	_path(img, [Vector2(7, 19), Vector2(11, 14), Vector2(11, 6)], iron[2])
	PixelBrush.rect(img, 18, 8, 1, 4, iron[3])
	_lantern(img, 18.5 + sway, 21.0, 7.0, 9.0, g)
	return _done(img)


static func _lectern(v: int, f: int) -> Image:
	var wood: Array[Color] = _r5(FarProps.WOOD)
	var brass: Array[Color] = _r5(FarProps.BRASS)
	var turn: Vector2 = [Vector2(24, 9), Vector2(21, 4), Vector2(15, 3), Vector2(10, 6)][f]
	match v:
		1:
			# Atril de piedra partido: el tomo sigue encadenado, por si acaso
			var img: Image = PixelBrush.canvas(34, 42)
			var r: Array[Color] = _r5(Color("#6c6878"))
			_lathe(img, [Vector3(16, 16, 7), Vector3(20, 16, 5), Vector3(32, 16, 5), Vector3(35, 16, 9), Vector3(39, 16, 11)], r)
			_face(img, [Vector2(4, 18), Vector2(7, 12), Vector2(28, 10), Vector2(30, 16), Vector2(25, 19), Vector2(20, 18), Vector2(14, 21)], r[2])
			_line(img, 4, 18, 7, 12, r[4])
			_line(img, 5, 19, 14, 21, r[0])
			_crack(img, [Vector2(18, 19), Vector2(15, 25), Vector2(18, 32)], r)
			_open_book(img, 17, 10, 11)
			PixelBrush.line(img, Vector2(17, 9), turn + Vector2(1, 0), PAPER5[4], 2)
			for i: int in range(9):
				PixelBrush.rect(img, 6 + i / 3, 19 + i * 2, 1, 2, Color("#b4b0b8") if i % 2 == 0 else Color("#5c5866"))
			_face(img, [Vector2(25, 40), Vector2(26, 34), Vector2(32, 36), Vector2(33, 40)], r[1])
			_line(img, 26, 34, 31, 36, r[4])
			return _done(img)
		2:
			# Escritorio de escriba con su pluma y su vela gastada
			var img: Image = PixelBrush.canvas(40, 40)
			for x: int in [6, 31]:
				_lathe(img, [Vector3(20, x + 1, 2), Vector3(37, x + 1, 2)], wood)
			PixelBrush.rect(img, 7, 31, 26, 2, wood[1])
			_face(img, [Vector2(3, 20), Vector2(7, 12), Vector2(33, 12), Vector2(37, 20)], wood[2])
			_line(img, 7, 12, 33, 12, wood[4])
			PixelBrush.rect(img, 3, 20, 34, 4, wood[1])
			PixelBrush.rect(img, 3, 20, 34, 1, wood[3])
			PixelBrush.rect(img, 18, 21, 4, 2, brass[3])
			_open_book(img, 18, 14, 10)
			PixelBrush.line(img, Vector2(18, 13), turn + Vector2(1, 5), PAPER5[4], 2)
			_quill(img, Vector2(30, 15), Vector2(37, 2), 2.4, PAPER5)
			PixelBrush.rect(img, 28, 13, 5, 4, INK5[2])
			PixelBrush.rect(img, 28, 13, 5, 1, INK5[4])
			_tome(img, 11, 33, 14, 2, FarProps.COVERS[2])
			return _done(img)
	# Águila de latón que sostiene el libro con las alas
	var img: Image = PixelBrush.canvas(34, 48)
	_lathe(img, [Vector3(22, 16, 3), Vector3(28, 16, 2), Vector3(31, 16, 4), Vector3(33, 16, 2), Vector3(38, 16, 2.5), Vector3(40, 16, 8), Vector3(44, 16, 10)], wood)
	PixelBrush.rect(img, 6, 40, 13, 1, wood[4])
	for s: int in [-1, 1]:
		for i: int in range(4):
			_line(img, 16 + s * 2, 18 + i * 2, 16 + s * (14 - i * 2), 13 + i * 3, brass[3 - (i % 2)] if s < 0 else brass[1 + (i % 2)], 2)
	PixelBrush.blob(img, 16.0, 21.0, 4.0, 5.0, [brass[0], brass[1], brass[2], brass[4]])
	PixelBrush.disc(img, 16.0, 17.0, 2.6, 2.4, brass[3])
	_line(img, 15, 18, 13, 20, brass[4], 2)
	PixelBrush.px(img, 16, 16, PixelBrush.INK)
	_open_book(img, 17, 9, 12)
	PixelBrush.line(img, Vector2(17, 8), turn, PAPER5[4], 2)
	PixelBrush.rect(img, 16, 14, 1, 4, WAX_RED)
	return _done(img)


## Remate: volutas y un ojo de latón que lleva la cuenta.
static func _shelf_crest(img: Image, r: Array[Color]) -> void:
	_face(img, [Vector2(14, 7), Vector2(24, 5), Vector2(28, 1), Vector2(36, 1), Vector2(40, 5), Vector2(50, 7), Vector2(50, 9), Vector2(14, 9)], r[2])
	_path(img, [Vector2(14, 7), Vector2(24, 5), Vector2(28, 1), Vector2(35, 1)], r[4])
	PixelBrush.disc(img, 32.0, 5.0, 3.0, 2.4, FarProps.BRASS)
	PixelBrush.rect(img, 31, 4, 2, 2, INK5[1])


static func _ladder_shelf(v: int, _f: int) -> Image:
	var img: Image = PixelBrush.canvas(64, 72)
	var r: Array[Color] = _r5(FarProps.WOOD)
	PixelBrush.rect(img, 6, 11, 52, 57, r[2])
	PixelBrush.rect(img, 6, 11, 3, 57, r[3])
	PixelBrush.rect(img, 54, 11, 4, 57, r[1])
	if v == 0:
		_shelf_crest(img, r)
	PixelBrush.rect(img, 3, 8, 58, 4, r[2])
	PixelBrush.rect(img, 3, 8, 58, 1, r[4])
	PixelBrush.rect(img, 3, 11, 58, 1, r[0])
	for row: int in range(4):
		var y: int = 14 + row * 13
		PixelBrush.rect(img, 9, y, 45, 11, Color("#1c1216"))
		var x: int = 9
		var i: int = row * 5 + v * 3
		while x < 53:
			var w: int = 3 + (i * 7 + row) % 3
			var h: int = 7 + (i * 5) % 4
			i += 1
			if (i * 3 + row) % 9 == 4: # hueco de un libro prestado
				x += 4
				continue
			if v == 1 and row == 1 and x > 24 and x < 40: # la balda cedió
				x += 2
				continue
			w = mini(w, 54 - x)
			var c: Color = FarProps.COVERS[(i * 2 + row) % 5] if i % 6 != 2 else PAPER5[2]
			PixelBrush.rect(img, x, y + 11 - h, w, h, c)
			PixelBrush.rect(img, x, y + 11 - h, 1, h, c.lightened(0.28))
			PixelBrush.rect(img, x + w - 1, y + 11 - h, 1, h, c.darkened(0.4))
			PixelBrush.rect(img, x, y + 13 - h, w, 1, FarProps.BRASS if i % 2 == 0 else c.darkened(0.3))
			x += w
		PixelBrush.rect(img, 7, y + 11, 49, 2, r[3])
		PixelBrush.rect(img, 7, y + 12, 49, 1, r[0])
		PixelBrush.rect(img, 9, y, 45, 1, Color("#0c080c"))
	if v == 1:
		_line(img, 24, 38, 33, 43, r[3], 2)
		_line(img, 33, 43, 41, 38, r[1], 2)
		_standing(img, 12, 53, 6, 15, FarProps.COVERS[3], 5)
		_tome(img, 34, 63, 16, 3, FarProps.COVERS[0])
		_tome(img, 36, 58, 13, 3, FarProps.COVERS[1], true)
		_sheet(img, 22, 65, 8)
		# La esquina se partió; arriba apilan lo que ya no cabe
		_face(img, [Vector2(40, 0), Vector2(64, 0), Vector2(64, 40), Vector2(57, 34), Vector2(58, 27), Vector2(51, 23), Vector2(50, 16), Vector2(43, 13)], Color.TRANSPARENT)
		_path(img, [Vector2(42, 12), Vector2(49, 16), Vector2(50, 23), Vector2(57, 27), Vector2(56, 34)], r[4])
		_path(img, [Vector2(41, 13), Vector2(48, 17), Vector2(49, 24), Vector2(56, 28)], r[0])
		_tome(img, 7, 4, 20, 3, FarProps.COVERS[1])
		_tome(img, 10, 0, 16, 2, FarProps.COVERS[4], true)
		_line(img, 48, 25, 51, 33, PAPER5[2], 2)
		return _done(img)
	for s: int in [0, 9]:
		_line(img, 36 + s, 12, 42 + s, 69, FarProps.BRASS.darkened(0.25), 2)
		_line(img, 36 + s, 12, 42 + s, 69, Color("#e8c878"))
	for i: int in range(9):
		var x: int = 37 + (i * 6 + 4) / 9
		PixelBrush.rect(img, x, 16 + i * 6, 9, 1, Color("#f4dca0"))
		PixelBrush.rect(img, x, 17 + i * 6, 9, 1, FarProps.BRASS.darkened(0.4))
	PixelBrush.rect(img, 34, 11, 14, 2, FarProps.BRASS)
	PixelBrush.rect(img, 6, 66, 52, 2, r[1])
	return _done(img)


# --- Cavernas ------------------------------------------------------------------------------

const ROCK: Color = Color("#565260")
const BONE5: Array[Color] = [Color("#453238"), Color("#86705e"), Color("#bca982"), Color("#dccfa6"), Color("#f8f0d4")]
const BLUE5: Array[Color] = [Color("#143058"), Color("#24609c"), Color("#4ca8e0"), Color("#9adcff"), Color("#eafaff")]
const LAVA5: Array[Color] = [Color("#5a1810"), Color("#b03410"), Color("#ff6a1e"), Color("#ffa040"), Color("#ffe6a0")]


static func _register_caves() -> void:
	# Las cuatro primeras valen en cualquier caverna; las demás llevan encima algo de su zona
	PropVariants.register("prop_stalagmite", 9, _stalagmite, {"foot": FOOT, "tall": true, "low": 2, "zones": {
		"overworld_cave": [0, 1, 2, 3, 4], "ashen_foundry_cave": [0, 1, 2, 3, 5], "ashen_foundry_cave2": [0, 1, 2, 3, 5],
		"crystal_glacier_cave": [0, 1, 2, 3, 6], "crystal_glacier_cave2": [0, 1, 2, 3, 6],
		"bone_clockwork_cave": [0, 1, 2, 3, 7], "bone_clockwork_cave2": [0, 1, 2, 3, 7],
		"glass_dunes_cave": [0, 1, 2, 3, 8], "glass_dunes_cave2": [0, 1, 2, 3, 8],
	}, "each": [
		{"size": Vector2i(28, 54)}, {"size": Vector2i(38, 42)}, {"size": Vector2i(36, 28)}, {"size": Vector2i(30, 56)},
		{"size": Vector2i(34, 46)}, {"size": Vector2i(32, 48)}, {"size": Vector2i(34, 50)}, {"size": Vector2i(34, 46)}, {"size": Vector2i(32, 48)},
	]})
	PropVariants.register("prop_cave_torch", 4, _cave_torch, {"frames": 6, "tone": 0.0, "foot": FOOT, "zones": {
		"bone_clockwork_cave": [0, 1, 2, 3], "dungeon_boss_cave": [0, 1, 2, 3],
		"overworld_cave": [0, 1, 2], "ashen_foundry_cave": [0, 1, 2], "ashen_foundry_cave2": [0, 1, 2], "crystal_glacier_cave": [0, 1, 2], "volt_marsh_cave": [0, 1, 2], "volt_marsh_cave2": [0, 1, 2],
		"glass_dunes_cave": [0, 1, 2], "glass_dunes_cave2": [0, 1, 2], "amber_hive_cave": [0, 1, 2], "amber_hive_cave2": [0, 1, 2], "endless_archive_cave": [0, 1, 2], "endless_archive_cave2": [0, 1, 2],
	}, "each": [
		{"light": Vector2(12, 10), "flame": [8, 14, 15, "fire", 12.0]}, {"light": Vector2(16, 9), "flame": [8, 14, 14, "fire", 16.0]},
		{"light": Vector2(12, 10), "flame": [10, 15, 15, "fire", 12.0]}, {"light": Vector2(12, 9), "flame": [8, 14, 14, "fire", 12.0]},
	]})
	PropVariants.register("prop_cave_roots", 4, _cave_roots, {"frames": 4, "foot": FOOT, "tall": true, "low": 2, "each": [
		{"size": Vector2i(40, 50), "foot": 5.0}, {"size": Vector2i(44, 36)}, {"size": Vector2i(40, 36)}, {"size": Vector2i(38, 42)},
	]})
	PropVariants.register("prop_cave_bones", 4, _cave_bones, {"foot": FOOT})
	PropVariants.register("prop_cave_crystal", 3, _cave_crystal, {"frames": 6, "tone": 0.0, "foot": FOOT, "tall": true, "low": 2, "each": [
		{"size": Vector2i(38, 52), "light": Vector2(18, 20)}, {"size": Vector2i(40, 44), "light": Vector2(15, 18)}, {"size": Vector2i(40, 38), "light": Vector2(19, 20)},
	]})
	PropVariants.register("prop_cave_shroom", 3, _cave_shroom, {"frames": 6, "tone": 0.0, "foot": FOOT, "tall": true, "low": 2, "each": [
		{"size": Vector2i(36, 48), "light": Vector2(16, 12)}, {"size": Vector2i(34, 44), "light": Vector2(24, 14)}, {"size": Vector2i(36, 46), "light": Vector2(26, 19)},
	]})


## Aguja de roca con anillos de goteo: cada uno sobresale y deja sombra debajo.
static func _needle(img: Image, cx: float, top: int, foot: int, half: float, rings: int, r: Array[Color], lean: float = 0.0) -> void:
	var tall: float = float(foot - top)
	for y: int in range(top, foot):
		var t: float = (float(y) - float(top) + 0.5) / tall
		var saw: float = fposmod(t * float(rings), 1.0)
		var h: float = maxf(0.6, half * pow(t, 0.85) * (0.80 + 0.26 * saw))
		var x: float = cx + lean * (1.0 - t)
		var k: int = 1 if saw < 0.16 and t > 0.1 else (-1 if saw > 0.90 else 0)
		_span(img, roundi(x - h), y, maxi(1, roundi(h * 2.0)), r, k)
		if h > 4.0:
			PixelBrush.px(img, roundi(x - h * 0.15), y, r[1])
			PixelBrush.px(img, roundi(x + h * 0.45), y, r[0])
	PixelBrush.px(img, roundi(cx + lean), top, r[4])


static func _stalagmite(v: int, _f: int) -> Image:
	var r: Array[Color] = _r5(ROCK)
	var img: Image
	match v:
		1:
			# Familia: cuatro agujas de un mismo charco
			img = PixelBrush.canvas(38, 42)
			_needle(img, 27.0, 11, 37, 5.5, 4, r, 2.0)
			_needle(img, 10.0, 16, 37, 5.0, 3, r, -2.0)
			_needle(img, 18.0, 2, 38, 7.5, 5, r)
			_needle(img, 33.0, 25, 38, 3.5, 2, r, 1.0)
			_mound(img, 19.0, 37.5, 17.0, 3.4, ROCK.darkened(0.12))
			return _done(img)
		2:
			# Tocón: la punta yace al lado
			img = PixelBrush.canvas(36, 28)
			_lathe(img, [Vector3(9, 13, 6), Vector3(16, 13, 7.5), Vector3(17, 13, 7), Vector3(24, 13, 9.5)], r)
			_face(img, [Vector2(7, 10), Vector2(9, 4), Vector2(12, 8), Vector2(16, 6), Vector2(19, 11), Vector2(13, 13)], r[3])
			_face(img, [Vector2(13, 10), Vector2(16, 6), Vector2(19, 11), Vector2(14, 13)], r[1])
			_line(img, 9, 5, 7, 10, r[4])
			_crack(img, [Vector2(12, 13), Vector2(15, 17), Vector2(13, 22)], r)
			_face(img, [Vector2(21, 24), Vector2(22, 16), Vector2(27, 17), Vector2(35, 23), Vector2(30, 25)], r[1])
			_face(img, [Vector2(21, 20), Vector2(22, 16), Vector2(27, 17), Vector2(35, 23), Vector2(28, 21)], r[3])
			_line(img, 26, 17, 25, 23, r[0])
			_line(img, 30, 19, 29, 23, r[0])
			_mound(img, 14.0, 24.0, 12.5, 2.8, ROCK.darkened(0.12))
			return _done(img)
		3:
			# Columna que llegó a tocar techo, y el techo se fue
			img = PixelBrush.canvas(30, 56)
			_lathe(img, [Vector3(4, 15, 9), Vector3(8, 15, 10), Vector3(15, 14, 6), Vector3(16, 14, 6.5), Vector3(24, 14, 4), Vector3(31, 15, 4), Vector3(32, 15, 5), Vector3(41, 15, 7), Vector3(42, 15, 7.5), Vector3(52, 15, 11)], r)
			_face(img, [Vector2(6, 5), Vector2(8, 1), Vector2(12, 4), Vector2(17, 1), Vector2(21, 4), Vector2(24, 6)], r[3])
			for l: Array in [[9, 9, 12, 20], [18, 9, 16, 26], [12, 33, 9, 50], [18, 34, 21, 50]]:
				_line(img, l[0], l[1], l[2], l[3], r[1] if int(l[0]) < 15 else r[0])
			_crack(img, [Vector2(13, 22), Vector2(16, 27), Vector2(13, 32)], r)
			_mound(img, 15.0, 51.5, 13.5, 3.4, ROCK.darkened(0.12))
			return _done(img)
		4:
			# Musgo y esporas: lo de arriba también baja aquí
			img = PixelBrush.canvas(34, 46)
			var moss: Array[Color] = _r5(Color("#3f8a5c"))
			_needle(img, 25.0, 17, 41, 5.0, 3, r, 2.0)
			_needle(img, 14.0, 3, 42, 8.0, 5, r, 1.0)
			for m: Array in [[13, 13, 3.4, 2.6], [15, 23, 5.0, 3.0], [11, 32, 5.4, 3.0], [26, 26, 3.4, 2.4]]:
				PixelBrush.blob(img, m[0], m[1], m[2], m[3], [moss[0], moss[1], moss[2], moss[3]], 0.1)
				for d: int in [-2, 1]:
					PixelBrush.rect(img, int(m[0]) + d, int(m[1]) + 2, 1, 3 + (int(m[0]) + d) % 3, moss[1])
			for c: Vector2i in [Vector2i(20, 30), Vector2i(8, 24)]:
				PixelBrush.rect(img, c.x, c.y, 1, 3, Color("#c4bfa8"))
				PixelBrush.disc(img, float(c.x) + 0.5, float(c.y), 2.4, 1.5, Color("#6cf5c2"))
			_mound(img, 17.0, 41.5, 15.0, 3.4, ROCK.darkened(0.12))
			PixelBrush.rect(img, 4, 40, 6, 1, moss[2])
			PixelBrush.rect(img, 19, 42, 7, 1, moss[1])
			return _done(img)
		5:
			# Rajada por el calor: dentro sigue la colada
			img = PixelBrush.canvas(32, 48)
			var burnt: Array[Color] = _r5(Color("#5a4644"))
			_needle(img, 24.0, 20, 43, 5.0, 3, burnt, 2.0)
			_needle(img, 14.0, 2, 44, 8.5, 5, burnt, -1.0)
			var vein: Array[Vector2] = [Vector2(13, 12), Vector2(16, 19), Vector2(12, 26), Vector2(16, 33), Vector2(13, 41)]
			_path(img, vein, LAVA5[1], 3)
			_path(img, vein, LAVA5[3])
			_path(img, [Vector2(16, 33), Vector2(20, 38)], LAVA5[2])
			_path(img, [Vector2(12, 26), Vector2(9, 30)], LAVA5[2])
			_mound(img, 16.0, 43.5, 14.0, 3.4, Color("#4a3836"))
			PixelBrush.rect(img, 9, 43, 7, 1, LAVA5[2])
			PixelBrush.rect(img, 19, 44, 4, 1, LAVA5[1])
			return _done(img)
		6:
			# Encapuchada de hielo
			img = PixelBrush.canvas(34, 50)
			var cold: Array[Color] = _r5(Color("#505a70"))
			_prism(img, Vector2(27, 45), Vector2(31, 27), 5.0, BLUE5)
			_needle(img, 16.0, 3, 45, 9.0, 5, cold)
			for t: Array in [[16, 4, 12, 1.6, 2.6], [16, 16, 23, 4.0, 5.0], [16, 27, 33, 6.0, 6.6]]:
				_lathe(img, [Vector3(t[1], t[0], t[3]), Vector3(t[2], t[0], t[4])], BLUE5)
			for d: Vector3i in [Vector3i(12, 22, 5), Vector3i(18, 22, 7), Vector3i(10, 32, 6), Vector3i(15, 32, 4), Vector3i(20, 32, 7)]:
				PixelBrush.rect(img, d.x, d.y, 2, d.z - 2, BLUE5[3])
				PixelBrush.rect(img, d.x, d.y + d.z - 2, 1, 2, BLUE5[4])
			_prism(img, Vector2(6, 45), Vector2(3, 33), 5.0, BLUE5)
			_mound(img, 16.0, 45.0, 14.5, 3.4, Color("#5a6884"))
			return _done(img)
		7:
			# La piedra fue creciendo alrededor de quien se sentó a esperar
			img = PixelBrush.canvas(34, 46)
			_needle(img, 16.0, 2, 42, 10.0, 5, r, 1.0)
			_skull(img, 14.0, 20.0, 5.4)
			for i: int in range(3):
				_path(img, [Vector2(9, 28 + i * 4), Vector2(14, 27 + i * 4), Vector2(20, 29 + i * 4)], BONE5[1], 2)
				_path(img, [Vector2(9, 28 + i * 4), Vector2(14, 27 + i * 4), Vector2(19, 28 + i * 4)], BONE5[3])
			_line(img, 23, 30, 30, 38, BONE5[2], 2)
			_line(img, 23, 30, 29, 37, BONE5[4])
			_mound(img, 16.0, 41.5, 14.0, 3.4, ROCK.darkened(0.12))
			PixelBrush.rect(img, 27, 39, 5, 2, BONE5[3])
			return _done(img)
		8:
			# Atravesada por una veta de vidrio
			img = PixelBrush.canvas(32, 48)
			var warm: Array[Color] = _r5(Color("#6a5658"))
			_needle(img, 24.0, 22, 43, 5.0, 3, warm, 1.0)
			_needle(img, 14.0, 3, 44, 8.5, 5, warm)
			_path(img, [Vector2(14, 10), Vector2(12, 20), Vector2(16, 30), Vector2(13, 42)], GLASS5[1], 3)
			_path(img, [Vector2(14, 10), Vector2(12, 20), Vector2(16, 30), Vector2(13, 42)], GLASS5[3])
			_prism(img, Vector2(17, 28), Vector2(27, 17), 4.0, GLASS5)
			_prism(img, Vector2(11, 24), Vector2(3, 15), 4.0, GLASS5)
			_prism(img, Vector2(7, 44), Vector2(4, 34), 4.0, GLASS5)
			_mound(img, 16.0, 43.5, 14.0, 3.4, Color("#6a5658"))
			return _done(img)
	# Aguja solitaria
	img = PixelBrush.canvas(28, 54)
	_needle(img, 21.0, 30, 49, 4.5, 3, r, 1.0)
	_needle(img, 12.0, 2, 50, 8.5, 6, r, 1.0)
	_mound(img, 14.0, 49.5, 12.0, 3.4, ROCK.darkened(0.12))
	return _done(img)


## Calavera de frente de medio ancho `s`.
static func _skull(img: Image, cx: float, cy: float, s: float) -> void:
	var x: int = roundi(cx)
	var y: int = roundi(cy)
	var e: int = maxi(2, roundi(s * 0.42))
	PixelBrush.rect(img, roundi(cx - s * 0.6), roundi(cy + s * 0.3), roundi(s * 1.2), roundi(s * 0.75), BONE5[2])
	PixelBrush.blob(img, cx, cy, s, s * 0.86, [BONE5[1], BONE5[2], BONE5[3], BONE5[4]], 0.05)
	PixelBrush.rect(img, x - e - 1, y, e, e, BONE5[0])
	PixelBrush.rect(img, x + 1, y, e, e, BONE5[0])
	PixelBrush.rect(img, x - e - 1, y - 1, e, 1, BONE5[4])
	PixelBrush.px(img, x, y + e, BONE5[0])
	for i: int in range(roundi(cx - s * 0.6) + 1, roundi(cx + s * 0.6), 2):
		PixelBrush.rect(img, i, roundi(cy + s * 0.72), 1, maxi(1, roundi(s * 0.34)), BONE5[0])


static func _coals(img: Image, cx: int, y: int, half: int, f: int) -> void:
	PixelBrush.rect(img, cx - half, y, half * 2, 2, LAVA5[1])
	for i: int in range(half):
		PixelBrush.px(img, cx - half + i * 2 + (f + i) % 2, y + i % 2, LAVA5[4] if (i + f) % 3 == 0 else LAVA5[3])


static func _cave_torch(v: int, f: int) -> Image:
	var iron: Array[Color] = _r5(Color("#5a5866"))
	var wood: Array[Color] = _r5(Color("#6b4a30"))
	var img: Image
	match v:
		1:
			# Tea encajada entre piedras, atada con trapo
			img = PixelBrush.canvas(26, 42)
			BiomeKit.taper(img, Vector2(9, 37), Vector2(15, 15), 4.0, 3.4, [wood[0], wood[1], wood[2], wood[3]])
			for i: int in range(3):
				_line(img, 12, 21 - i * 3, 18, 19 - i * 3, Color("#8c7660") if i % 2 == 0 else Color("#5e4a44"), 2)
			_line(img, 17, 20, 20, 25, Color("#8c7660"))
			PixelBrush.blob(img, 16.0, 13.5, 4.0, 3.0, [LAVA5[0], LAVA5[1], LAVA5[2], LAVA5[3]])
			_coals(img, 16, 12, 3, f)
			var r: Array[Color] = _r5(ROCK)
			_face(img, [Vector2(1, 38), Vector2(3, 31), Vector2(9, 29), Vector2(12, 38)], r[2])
			_line(img, 3, 31, 9, 29, r[4])
			_face(img, [Vector2(10, 39), Vector2(12, 32), Vector2(18, 31), Vector2(22, 39)], r[1])
			_face(img, [Vector2(10, 39), Vector2(12, 32), Vector2(16, 32), Vector2(14, 39)], r[3])
			_mound(img, 12.0, 38.0, 11.0, 2.6, ROCK.darkened(0.12))
			return _done(img)
		2:
			# Pebetero labrado en una estalagmita cortada
			img = PixelBrush.canvas(24, 40)
			var r: Array[Color] = _r5(ROCK)
			_lathe(img, [Vector3(18, 12, 7), Vector3(22, 12, 4), Vector3(27, 12, 4), Vector3(28, 12, 5), Vector3(36, 12, 8)], r)
			_lathe(img, [Vector3(14, 12, 9.5), Vector3(18, 12, 9)], iron)
			PixelBrush.rect(img, 2, 14, 13, 1, iron[4])
			for x: int in [4, 9, 14, 19]:
				_face(img, [Vector2(x - 1, 15), Vector2(x, 10), Vector2(x + 2, 15)], iron[3] if x < 12 else iron[1])
			_coals(img, 12, 13, 5, f)
			_path(img, [Vector2(9, 25), Vector2(11, 29), Vector2(9, 34)], LAVA5[1])
			PixelBrush.px(img, 11, 29, LAVA5[3])
			_line(img, 14, 24, 15, 34, r[0])
			_mound(img, 12.0, 36.0, 10.5, 2.8, ROCK.darkened(0.12))
			return _done(img)
		3:
			# Alguien puso el fuego en el cráneo de otro alguien
			img = PixelBrush.canvas(24, 44)
			_line(img, 11, 24, 12, 38, BONE5[2], 3)
			_line(img, 10, 24, 11, 38, BONE5[4])
			for y: int in range(26, 38, 3):
				PixelBrush.rect(img, 8, y, 8, 2, BONE5[2])
				PixelBrush.rect(img, 8, y, 4, 1, BONE5[4])
				PixelBrush.rect(img, 14, y + 1, 2, 1, BONE5[0])
			_skull(img, 12.0, 17.0, 6.6)
			_face(img, [Vector2(7, 14), Vector2(9, 12), Vector2(15, 12), Vector2(17, 14)], BONE5[0])
			_coals(img, 12, 12, 4, f)
			for x: int in [9, 14]:
				PixelBrush.px(img, x, 18, LAVA5[3] if f % 3 != 1 else LAVA5[4])
			_path(img, [Vector2(6, 16), Vector2(2, 13), Vector2(2, 8)], BONE5[3], 2)
			_path(img, [Vector2(17, 16), Vector2(21, 13), Vector2(21, 8)], BONE5[1], 2)
			_mound(img, 12.0, 39.0, 10.0, 3.0, ROCK.darkened(0.12))
			_line(img, 4, 39, 9, 40, BONE5[3], 2)
			return _done(img)
	# Antorchero de forja con garras y cadena
	img = PixelBrush.canvas(24, 46)
	_lathe(img, [Vector3(20, 12, 1.5), Vector3(38, 12, 1.5)], iron)
	for y: int in [24, 32]:
		PixelBrush.rect(img, 9, y, 6, 2, iron[2])
		PixelBrush.rect(img, 9, y, 3, 1, iron[4])
	for x: int in [5, 19]:
		_path(img, [Vector2(12, 36), Vector2((x + 12) / 2, 37), Vector2(x, 42)], iron[3] if x < 12 else iron[1], 2)
	_line(img, 12, 37, 12, 43, iron[2], 2)
	_lathe(img, [Vector3(14, 12, 7), Vector3(17, 12, 6), Vector3(20, 12, 2)], iron)
	PixelBrush.rect(img, 5, 14, 10, 1, iron[4])
	for x: int in [5, 18]:
		_line(img, x, 15, x + (-2 if x < 12 else 2), 10, iron[3] if x < 12 else iron[1])
	_coals(img, 12, 13, 5, f)
	for i: int in range(5):
		PixelBrush.rect(img, 16 + i / 3, 19 + i * 2, 1, 2, iron[3] if i % 2 == 0 else iron[1])
	return _done(img)


static func _root(img: Image, a: Vector2, c: Vector2, b: Vector2, w0: float, w1: float, r: Array[Color]) -> void:
	BiomeKit.blade(img, a, c, b, w0, w1, [r[0], r[1], r[2], r[3]])
	# Anillos de la corteza
	if w0 >= 5.0:
		for t: float in [0.18, 0.38, 0.58]:
			var p: Vector2 = a.lerp(c, t).lerp(c.lerp(b, t), t)
			var n: Vector2 = ((c - a).lerp(b - c, t)).normalized().orthogonal() * lerpf(w0, w1, t) * 0.32
			PixelBrush.line(img, p - n, p + n, r[1])


static func _cave_roots(v: int, f: int) -> Image:
	var bark: Array[Color] = _r5(Color("#66503a"))
	var wet: Color = Color("#6be09a")
	var sw: int = [-1, 0, 1, 0][f]
	var img: Image
	match v:
		1:
			# Arco: salió, no le gustó y volvió a entrar
			img = PixelBrush.canvas(44, 36)
			_root(img, Vector2(36, 32), Vector2(35, 10), Vector2(20, 8), 7.0, 7.0, bark)
			_root(img, Vector2(20, 8), Vector2(7, 7), Vector2(7, 32), 7.0, 8.0, bark)
			_root(img, Vector2(30, 13), Vector2(39, 8), Vector2(41, 3), 3.0, 1.0, bark)
			_root(img, Vector2(13, 11), Vector2(9, 5), Vector2(4, 4), 3.0, 1.0, bark)
			for d: Array in [[17, 11, 9], [24, 11, 13], [29, 14, 7]]:
				_line(img, d[0], d[1], int(d[0]) + sw, int(d[1]) + int(d[2]), bark[1])
				PixelBrush.rect(img, int(d[0]) + sw, int(d[1]) + int(d[2]), 1, 2, wet)
			_mound(img, 7.5, 32.0, 7.5, 2.8, Color("#4a4240"))
			_mound(img, 36.0, 32.0, 7.0, 2.8, Color("#4a4240"))
			return _done(img)
		2:
			# Tocón reventado, con luz de hongo en las grietas
			img = PixelBrush.canvas(40, 36)
			for t: Array in [[10, 24, 4, 24, 1, 31], [28, 24, 36, 25, 38, 31], [15, 27, 11, 32, 9, 34], [24, 27, 28, 32, 30, 34]]:
				_root(img, Vector2(t[0], t[1]), Vector2(t[2], t[3]), Vector2(t[4], t[5]), 5.0, 1.6, bark)
			_lathe(img, [Vector3(13, 19, 8), Vector3(20, 19, 8.5), Vector3(31, 19, 12)], bark)
			_face(img, [Vector2(11, 14), Vector2(12, 4), Vector2(15, 9), Vector2(18, 2), Vector2(21, 10), Vector2(25, 6), Vector2(27, 14)], bark[2])
			_face(img, [Vector2(19, 14), Vector2(18, 2), Vector2(21, 10), Vector2(25, 6), Vector2(27, 14)], bark[1])
			_line(img, 12, 5, 12, 12, bark[4])
			_line(img, 18, 3, 17, 10, bark[4])
			PixelBrush.disc(img, 19.0, 14.0, 6.0, 1.8, bark[0])
			for x: int in [13, 17, 24]:
				_line(img, x, 16, x - 1, 30, bark[1] if x < 20 else bark[0])
			_path(img, [Vector2(20, 17), Vector2(18, 22), Vector2(21, 28)], wet.darkened(0.3 - 0.1 * float(absi(sw))), 2)
			for s: Array in [[29, 19, 4.0], [30, 24, 3.0], [9, 21, 3.4]]:
				PixelBrush.blob(img, s[0], s[1], s[2], 1.8, [Color("#2c7a58"), Color("#48b484"), Color("#7ae8b4"), Color("#d8ffec")], 0.2)
			_mound(img, 19.0, 32.0, 10.0, 2.4, Color("#4a4240"))
			return _done(img)
		3:
			# Abrazada a un pedrusco hasta partirlo
			img = PixelBrush.canvas(38, 42)
			var r: Array[Color] = _r5(ROCK)
			_face(img, [Vector2(6, 38), Vector2(5, 26), Vector2(11, 17), Vector2(22, 15), Vector2(31, 23), Vector2(33, 38)], r[2])
			_face(img, [Vector2(11, 17), Vector2(22, 15), Vector2(27, 20), Vector2(15, 24)], r[4])
			_face(img, [Vector2(27, 20), Vector2(31, 23), Vector2(33, 38), Vector2(23, 38)], r[1])
			_crack(img, [Vector2(18, 22), Vector2(20, 28), Vector2(17, 34)], r)
			_root(img, Vector2(20, 18), Vector2(17, 9), Vector2(22, 2), 6.0, 2.0, bark)
			_root(img, Vector2(20, 14), Vector2(28, 10), Vector2(33, 11), 3.0, 1.0, bark)
			_root(img, Vector2(18, 13), Vector2(9, 16), Vector2(3, 37), 5.5, 3.0, bark)
			_root(img, Vector2(20, 16), Vector2(21, 24), Vector2(14, 38), 5.0, 3.0, bark)
			_root(img, Vector2(21, 15), Vector2(33, 20), Vector2(35, 37), 5.0, 3.0, bark)
			_line(img, 31, 11, 32 + sw, 19, bark[1])
			PixelBrush.rect(img, 32 + sw, 19, 1, 2, wet)
			_mound(img, 19.0, 37.5, 16.0, 2.8, Color("#4a4240"))
			return _done(img)
	# Garra: el tronco bajó del techo y apoyó los dedos
	img = PixelBrush.canvas(40, 50)
	_root(img, Vector2(20, 26), Vector2(6, 27), Vector2(3, 45), 5.5, 2.0, bark)
	_root(img, Vector2(22, 26), Vector2(35, 27), Vector2(37, 44), 5.5, 2.0, bark)
	_root(img, Vector2(21, 24), Vector2(27, 34), Vector2(26, 46), 5.0, 2.0, bark)
	_root(img, Vector2(19, 24), Vector2(13, 34), Vector2(14, 46), 6.0, 2.4, bark)
	_root(img, Vector2(20, 28), Vector2(15, 16), Vector2(23, 2), 10.0, 5.0, bark)
	_root(img, Vector2(18, 15), Vector2(10, 12), Vector2(7, 5), 3.4, 1.0, bark)
	_root(img, Vector2(20, 10), Vector2(28, 11), Vector2(33, 7), 3.0, 1.0, bark)
	PixelBrush.disc(img, 18.5, 20.5, 2.0, 3.0, bark[0])
	_line(img, 31, 8, 32 + sw, 18, bark[1])
	PixelBrush.rect(img, 32 + sw, 18, 1, 2, wet)
	_line(img, 9, 9, 8 + sw, 19, bark[1])
	PixelBrush.rect(img, 8 + sw, 19, 1, 2, wet)
	return _done(img)


static func _cave_bones(v: int, _f: int) -> Image:
	var img: Image
	var b4: Array[Color] = [BONE5[1], BONE5[2], BONE5[3], BONE5[4]]
	var d4: Array[Color] = [BONE5[0], BONE5[1], BONE5[2], BONE5[3]]
	match v:
		1:
			# Costillar de algo que no cabía por la entrada
			img = PixelBrush.canvas(46, 38)
			for i: int in range(4):
				var x: int = 13 + i * 7
				BiomeKit.blade(img, Vector2(x + 3, 29), Vector2(x + 9, 14), Vector2(x + 1, 5 + i * 2), 3.0, 1.2, d4)
			_line(img, 5, 29, 40, 31, BONE5[1], 4)
			for i: int in range(5):
				BiomeKit.blade(img, Vector2(7 + i * 7, 32), Vector2(-2 + i * 7, 16), Vector2(8 + i * 7, 4 + i * 3), 4.0, 1.4, b4)
			for i: int in range(6):
				PixelBrush.rect(img, 5 + i * 6, 29, 4, 3, BONE5[3])
				PixelBrush.rect(img, 5 + i * 6, 29, 3, 1, BONE5[4])
			_mound(img, 22.0, 33.5, 20.0, 2.8, ROCK.darkened(0.12))
			return _done(img)
		2:
			# Cráneo con cuernos, más grande que quien lo mira
			img = PixelBrush.canvas(46, 40)
			_root(img, Vector2(14, 17), Vector2(2, 17), Vector2(4, 3), 6.0, 1.4, BONE5)
			_root(img, Vector2(32, 17), Vector2(44, 17), Vector2(41, 3), 6.0, 1.4, [BONE5[0], BONE5[0], BONE5[1], BONE5[2], BONE5[3]])
			_face(img, [Vector2(15, 24), Vector2(31, 24), Vector2(28, 36), Vector2(18, 36)], BONE5[2])
			_face(img, [Vector2(25, 24), Vector2(31, 24), Vector2(28, 36), Vector2(25, 36)], BONE5[1])
			PixelBrush.blob(img, 23.0, 18.0, 11.0, 9.0, b4)
			for s: int in [-1, 1]:
				_face(img, [Vector2(23 + s * 2, 21), Vector2(23 + s * 9, 17), Vector2(23 + s * 8, 24), Vector2(23 + s * 4, 25)], BONE5[0])
				_line(img, 23 + s * 2, 19, 23 + s * 9, 15, BONE5[4] if s < 0 else BONE5[3])
			_face(img, [Vector2(23, 25), Vector2(25, 30), Vector2(21, 30)], BONE5[0])
			for x: int in range(18, 29, 2):
				PixelBrush.rect(img, x, 33, 1, 3, BONE5[0])
			_crack(img, [Vector2(26, 9), Vector2(24, 13), Vector2(27, 16)], BONE5)
			_mound(img, 23.0, 36.0, 18.0, 2.8, ROCK.darkened(0.12))
			_line(img, 6, 35, 13, 37, BONE5[3], 2)
			return _done(img)
		3:
			# Estaca de aviso. Nadie recuerda de qué avisaba
			img = PixelBrush.canvas(28, 50)
			var wood: Array[Color] = _r5(Color("#6b4a30"))
			_lathe(img, [Vector3(2, 14, 0.8), Vector3(6, 14, 1.6), Vector3(45, 14, 1.6)], wood)
			_line(img, 5, 27, 23, 24, wood[2], 2)
			_line(img, 5, 26, 22, 23, wood[4])
			_skull(img, 14.0, 13.0, 6.0)
			_skull(img, 7.0, 31.0, 4.4)
			_skull(img, 21.0, 29.0, 4.4)
			_line(img, 7, 26, 7, 28, Color("#8c7660"))
			_line(img, 21, 24, 21, 26, Color("#8c7660"))
			for x: int in [12, 14]:
				_line(img, x, 21, x + 2, 24, Color("#8c7660"))
			_face(img, [Vector2(6, 46), Vector2(8, 40), Vector2(14, 38), Vector2(20, 41), Vector2(23, 46)], _r5(ROCK)[2])
			_line(img, 8, 40, 14, 38, _r5(ROCK)[4])
			_mound(img, 14.0, 45.5, 12.0, 2.8, ROCK.darkened(0.12))
			_line(img, 3, 45, 9, 46, BONE5[3], 2)
			return _done(img)
	# Osario revuelto: cráneos, fémures y una caja torácica
	img = PixelBrush.canvas(38, 30)
	_mound(img, 19.0, 25.0, 17.0, 3.6, ROCK.darkened(0.12))
	for i: int in range(4):
		BiomeKit.blade(img, Vector2(20 + i * 4, 24), Vector2(27 + i * 3, 12), Vector2(19 + i * 4, 8 + i), 2.2, 1.0, d4)
	for l: Array in [[3, 23, 18, 19], [16, 26, 34, 23], [9, 26, 22, 27]]:
		_line(img, l[0], l[1], l[2], l[3], BONE5[1], 3)
		_line(img, l[0], int(l[1]) - 1, l[2], int(l[3]) - 1, BONE5[3], 2)
		PixelBrush.rect(img, int(l[0]) - 1, int(l[1]) - 2, 3, 4, BONE5[4])
		PixelBrush.rect(img, int(l[2]) - 1, int(l[3]) - 2, 3, 4, BONE5[2])
	_skull(img, 12.0, 14.0, 6.4)
	_skull(img, 27.0, 19.0, 4.6)
	return _done(img)


static func _cave_crystal(v: int, f: int) -> Image:
	var s: float = float(f) / 6.0
	var img: Image
	match v:
		1:
			# Lanza inclinada, con las crías debajo
			img = PixelBrush.canvas(40, 44)
			_prism(img, Vector2(26, 39), Vector2(37, 20), 7.0, BLUE5, fposmod(s + 0.5, 1.0))
			_prism(img, Vector2(20, 40), Vector2(12, 1), 11.0, BLUE5, s, 0.76)
			_crack(img, [Vector2(19, 34), Vector2(17, 27), Vector2(20, 22)], BLUE5)
			_prism(img, Vector2(10, 40), Vector2(2, 26), 6.0, BLUE5, fposmod(s + 0.3, 1.0))
			_prism(img, Vector2(30, 41), Vector2(34, 33), 4.0, BLUE5)
			_mound(img, 20.0, 39.5, 16.0, 3.0, Color("#3a404f"))
			return _done(img)
		2:
			# Geoda abierta: la roca era solo la cáscara
			img = PixelBrush.canvas(40, 38)
			var r: Array[Color] = _r5(Color("#4c5264"))
			_face(img, [Vector2(3, 34), Vector2(1, 20), Vector2(7, 8), Vector2(18, 3), Vector2(31, 7), Vector2(38, 19), Vector2(36, 34)], r[2])
			_face(img, [Vector2(29, 34), Vector2(33, 20), Vector2(31, 7), Vector2(38, 19), Vector2(36, 34)], r[1])
			_path(img, [Vector2(1, 20), Vector2(7, 8), Vector2(18, 3), Vector2(30, 7)], r[4])
			PixelBrush.disc(img, 19.0, 21.0, 14.0, 13.0, BLUE5[1])
			PixelBrush.disc(img, 19.0, 22.0, 12.0, 11.0, BLUE5[0])
			for p: Array in [[8, 18, 13, 21, 4], [12, 11, 16, 18, 4], [27, 11, 22, 18, 4], [31, 19, 25, 22, 4]]:
				_line(img, p[0], p[1], p[2], p[3], BLUE5[2], 3)
				_line(img, int(p[0]) - 1, int(p[1]), p[2], p[3], BLUE5[3])
			_prism(img, Vector2(12, 32), Vector2(11, 20), 5.0, BLUE5, fposmod(s + 0.4, 1.0))
			_prism(img, Vector2(26, 32), Vector2(28, 21), 5.0, BLUE5, fposmod(s + 0.7, 1.0))
			_prism(img, Vector2(19, 33), Vector2(19, 12), 7.0, BLUE5, s)
			_mound(img, 19.5, 33.5, 17.5, 3.0, Color("#3a404f"))
			return _done(img)
	# Catedral: haz de agujas alrededor de la mayor
	img = PixelBrush.canvas(38, 52)
	_prism(img, Vector2(25, 46), Vector2(30, 16), 7.0, BLUE5, fposmod(s + 0.5, 1.0))
	_prism(img, Vector2(12, 46), Vector2(7, 20), 7.0, BLUE5, fposmod(s + 0.25, 1.0))
	_prism(img, Vector2(31, 47), Vector2(37, 31), 5.0, BLUE5, fposmod(s + 0.8, 1.0))
	_prism(img, Vector2(6, 47), Vector2(1, 34), 4.0, BLUE5, fposmod(s + 0.6, 1.0))
	_prism(img, Vector2(18, 47), Vector2(18, 1), 10.0, BLUE5, s, 0.76)
	_mound(img, 18.5, 47.0, 15.5, 3.2, Color("#3a404f"))
	_prism(img, Vector2(23, 49), Vector2(25, 40), 4.0, BLUE5)
	var spark: Vector2i = [Vector2i(17, 6), Vector2i(8, 23), Vector2i(29, 19), Vector2i(16, 17), Vector2i(35, 33), Vector2i(19, 28)][f]
	_done(img)
	for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		PixelBrush.px(img, spark.x + d.x, spark.y + d.y, Color.WHITE if d == Vector2i.ZERO else BLUE5[4])
	return img


## Sombrero con láminas por debajo y motas que laten; (cx, y) es el borde del sombrero.
static func _cap(img: Image, cx: float, y: float, rx: float, ry: float, c: Array[Color], g: float) -> void:
	PixelBrush.disc(img, cx, y, rx * 0.92, ry * 0.34, c[0])
	for x: int in range(roundi(cx - rx * 0.75), roundi(cx + rx * 0.75), 2):
		PixelBrush.rect(img, x, roundi(y), 1, maxi(1, roundi(ry * 0.3)), c[1])
	PixelBrush.blob(img, cx, y - ry * 0.45, rx, ry * 0.75, [c[1], c[2], c[3], c[4]], g * 0.18)
	PixelBrush.rect(img, roundi(cx - rx * 0.8), roundi(y), roundi(rx * 1.6), 1, c[0])
	for p: Vector2 in [Vector2(-0.45, -0.55), Vector2(0.10, -0.90), Vector2(0.48, -0.42), Vector2(-0.10, -0.30)]:
		if rx > 4.5:
			PixelBrush.rect(img, roundi(cx + p.x * rx), roundi(y + p.y * ry), 2 if rx > 7.0 else 1, 1, Color("#e4fff5"))


static func _cave_shroom(v: int, f: int) -> Image:
	var g: float = _pulse(f)
	var c: Array[Color] = _r5(Color("#2c9870").lerp(Color("#5ce0b0"), g * 0.65))
	var stem: Array[Color] = _r5(Color("#a8a890"))
	var s4: Array[Color] = [stem[0], stem[1], stem[2], stem[3]]
	var img: Image
	match v:
		1:
			# Repisas trepando por un colmillo de piedra
			img = PixelBrush.canvas(34, 44)
			_needle(img, 17.0, 3, 40, 9.5, 5, _r5(ROCK), -1.0)
			_cap(img, 24.0, 16.0, 6.0, 4.0, c, g)
			_cap(img, 9.0, 23.0, 7.0, 4.6, c, g)
			_cap(img, 25.0, 30.0, 7.6, 5.0, c, g)
			_cap(img, 7.0, 36.0, 5.0, 3.6, c, g)
			for x: int in [23, 27]:
				PixelBrush.rect(img, x, 32, 1, 3 + (f + x) % 3, c[3])
			_mound(img, 17.0, 39.5, 14.5, 3.0, Color("#3c4440"))
			return _done(img)
		2:
			# Campanas inclinadas: gotean luz
			img = PixelBrush.canvas(36, 46)
			BiomeKit.blade(img, Vector2(18, 41), Vector2(16, 14), Vector2(25, 10), 4.0, 2.4, s4)
			BiomeKit.blade(img, Vector2(14, 41), Vector2(12, 24), Vector2(8, 22), 3.4, 2.0, s4)
			BiomeKit.blade(img, Vector2(23, 41), Vector2(24, 30), Vector2(29, 29), 3.0, 1.8, s4)
			for b: Array in [[26.0, 9, 6.5, 13], [7.0, 21, 5.0, 10], [30.0, 28, 4.4, 8]]:
				var x: float = b[0]
				var y: int = b[1]
				var h: int = b[3]
				var w: float = b[2]
				_lathe(img, [Vector3(y, x, 1.5), Vector3(y + h / 4, x, w * 0.7), Vector3(y + h - 2, x, w * 0.86), Vector3(y + h, x, w)], c)
				PixelBrush.disc(img, x, float(y + h), w - 0.6, 1.6, c[0])
				PixelBrush.rect(img, roundi(x) - 1, y + h, 2, 2, Color("#e4fff5"))
				PixelBrush.px(img, roundi(x), y + h + 3 + (f + int(x)) % 4, c[4])
			_mound(img, 18.0, 41.0, 13.0, 3.2, Color("#3c4440"))
			return _done(img)
	# Tres sombreros grandes con falda y raíces
	img = PixelBrush.canvas(36, 48)
	BiomeKit.blade(img, Vector2(27, 43), Vector2(29, 34), Vector2(28, 27), 4.0, 3.0, s4)
	_cap(img, 28.0, 27.0, 7.0, 5.6, c, g)
	BiomeKit.blade(img, Vector2(8, 43), Vector2(5, 36), Vector2(7, 32), 3.6, 2.4, s4)
	_cap(img, 7.0, 32.0, 6.0, 4.6, c, g)
	BiomeKit.blade(img, Vector2(18, 44), Vector2(14, 28), Vector2(16, 14), 7.0, 4.4, s4)
	_face(img, [Vector2(12, 21), Vector2(20, 21), Vector2(22, 26), Vector2(18, 24), Vector2(14, 27), Vector2(11, 25)], stem[3])
	_line(img, 12, 21, 19, 21, stem[1])
	# El mayor acaba en pico y le cuelgan hilos: nada que uno se comería
	for x: int in range(6, 28, 4):
		PixelBrush.rect(img, x, 17, 1, 4 + (x * 3 + f / 2) % 5, c[2])
		PixelBrush.px(img, x, 21 + (x * 3 + f / 2) % 5, c[4])
	_cap(img, 16.0, 17.0, 13.0, 9.0, c, g)
	_face(img, [Vector2(6, 11), Vector2(11, 6), Vector2(12, 1), Vector2(17, 5), Vector2(24, 11), Vector2(15, 13)], c[3])
	_face(img, [Vector2(13, 2), Vector2(17, 5), Vector2(25, 11), Vector2(17, 12)], c[2])
	_line(img, 12, 2, 10, 8, c[4])
	for p: Vector2i in [Vector2i(9, 10), Vector2i(15, 8), Vector2i(20, 11)]:
		PixelBrush.rect(img, p.x, p.y, 2, 1, Color("#e4fff5"))
	_mound(img, 18.0, 43.5, 14.5, 3.2, Color("#3c4440"))
	_done(img)
	for p: Vector2i in [Vector2i(5, 21), Vector2i(31, 17), Vector2i(23, 33)]:
		PixelBrush.px(img, p.x + (f + p.x) % 3 - 1, p.y - (f + p.y) % 5, Color("#84ffd4"))
	return img


# --- Gran Fábrica Fundida ------------------------------------------------------------------

const RUST5: Array[Color] = [Color("#3c1c18"), Color("#643020"), Color("#8a4a2a"), Color("#b46a38"), Color("#e09a58")]


static func _register_factory() -> void:
	PropVariants.register("prop_giant_bolt", 3, _giant_bolt, {"frames": 6, "foot": FOOT, "tall": true, "low": 2, "each": [
		{"size": Vector2i(34, 56), "light": Vector2(16, 49), "foot": 5.0}, {"size": Vector2i(42, 52), "light": Vector2(14, 45), "foot": 5.0}, {"size": Vector2i(46, 36), "light": Vector2(14, 11)},
	]})
	PropVariants.register("prop_giant_nut", 3, _giant_nut, {"frames": 6, "foot": FOOT, "each": [
		{"light": Vector2(21, 14)}, {"light": Vector2(20, 24)}, {"light": Vector2(22, 26)},
	]})
	PropVariants.register("prop_giant_gear", 3, _giant_gear, {"frames": 6, "foot": FOOT, "tall": true, "low": 2, "each": [
		{"size": Vector2i(66, 48), "light": Vector2(32, 41)}, {"size": Vector2i(64, 46), "light": Vector2(30, 39)}, {"size": Vector2i(66, 40), "light": Vector2(32, 17)},
	]})
	PropVariants.register("prop_girders", 3, _girders, {"foot": FOOT, "tall": true, "each": [{"size": Vector2i(54, 38), "foot": 5.0}, {"size": Vector2i(46, 54)}, {"size": Vector2i(54, 36)}]})
	PropVariants.register("prop_crucible", 2, _crucible, {"frames": 6, "foot": 5.0, "tall": true, "low": 1, "each": [
		{"size": Vector2i(48, 60), "light": Vector2(24, 25)}, {"size": Vector2i(58, 44), "light": Vector2(38, 32)},
	]})


static func _slag(img: Image, cx: float, cy: float, rx: float, f: int) -> void:
	_mound(img, cx, cy, rx, 3.4, Color("#43302c"))
	var y: int = mini(roundi(cy), img.get_height() - 4)
	for i: int in range(5):
		var x: int = roundi(cx - rx * 0.72 + rx * 0.32 * float(i))
		PixelBrush.rect(img, x, y + i % 2, 4, 1, LAVA5[4 - ((i * 2 + f) % 6) / 2])


static func _rust(img: Image, at: Array) -> void:
	for p: Array in at:
		PixelBrush.rect(img, p[0], p[1], p[2], 1, RUST5[2])
		PixelBrush.rect(img, int(p[0]) + 1, int(p[1]) + 1, maxi(1, int(p[2]) - 2), 1, RUST5[1])


## Cabeza hexagonal en 3/4 con bisel y marca de fundición.
static func _hex_head(img: Image, cx: int, cy: int, half: int, tall: int, r: Array[Color]) -> void:
	var drop: float = float(half) * 0.34
	for x: int in range(-half, half):
		var c: int = 3 if x < -half / 2 else (2 if x < half / 2 else 1)
		var d: int = roundi(drop * (1.0 if absi(x) <= half / 2 else float(half - absi(x)) / (float(half) * 0.5)))
		PixelBrush.rect(img, cx + x, cy + d, 1, tall, r[c])
		PixelBrush.rect(img, cx + x, cy + d + tall - 2, 1, 2, r[maxi(0, c - 1)])
		PixelBrush.rect(img, cx + x, cy - d, 1, d * 2 + 1, r[3] if x < half / 4 else r[2])
		PixelBrush.px(img, cx + x, cy + d, r[4])
	for x: int in [-half / 2, half / 2]:
		PixelBrush.rect(img, cx + x, cy + roundi(drop) + 1, 1, tall - 2, r[4] if x < 0 else r[0])


## Vástago roscado de (cx0, y0) a (cx1, y1).
static func _thread(img: Image, cx0: float, y0: int, cx1: float, y1: int, half: float, r: Array[Color]) -> void:
	for y: int in range(y0, y1):
		var t: float = float(y - y0) / float(maxi(1, y1 - y0))
		var turn: int = y % 4
		var h: float = half + (1.0 if turn < 2 else 0.0)
		_span(img, roundi(lerpf(cx0, cx1, t) - h), y, roundi(h * 2.0), r, 1 if turn == 0 else (-1 if turn == 3 else 0))


static func _giant_bolt(v: int, f: int) -> Image:
	var r: Array[Color] = _r5(Color("#68645f"))
	var g: float = _pulse(f)
	var img: Image
	match v:
		1:
			# Doblado de un golpe que nadie quiere imaginar
			img = PixelBrush.canvas(42, 52)
			_thread(img, 21.0, 24, 15.0, 46, 6.5, r)
			_thread(img, 26.0, 16, 21.0, 24, 6.5, r)
			_hex_head(img, 27, 8, 13, 9, r)
			PixelBrush.disc(img, 26.0, 8.0, 6.0, 2.2, r[2])
			_line(img, 21, 8, 31, 8, r[0])
			_crack(img, [Vector2(17, 25), Vector2(21, 27), Vector2(27, 26)], r)
			_rust(img, [[15, 14, 5], [29, 17, 6], [12, 36, 5], [16, 42, 4]])
			_slag(img, 15.0, 46.0, 13.0, f)
			_face(img, [Vector2(30, 48), Vector2(31, 42), Vector2(38, 44), Vector2(39, 48)], r[1])
			_line(img, 31, 42, 37, 44, r[4])
			return _done(img)
		2:
			# Sin cabeza: el alma sigue al rojo. La cabeza, al lado
			img = PixelBrush.canvas(46, 36)
			_thread(img, 14.0, 12, 14.0, 31, 7.5, r)
			_face(img, [Vector2(6, 13), Vector2(8, 6), Vector2(12, 9), Vector2(16, 4), Vector2(19, 9), Vector2(22, 7), Vector2(22, 14)], r[2])
			_line(img, 8, 7, 7, 12, r[4])
			PixelBrush.disc(img, 14.0, 12.0, 6.4, 2.8, LAVA5[1])
			PixelBrush.disc(img, 14.0, 12.2, 5.0, 1.9, LAVA5[2])
			PixelBrush.disc(img, 13.0 + g * 2.0, 12.0, 2.6, 1.0, LAVA5[4])
			PixelBrush.rect(img, 17, 13, 2, 6 + g_int(f, 4), LAVA5[2])
			PixelBrush.rect(img, 17, 13, 1, 4, LAVA5[4])
			_hex_head(img, 34, 21, 10, 8, r)
			PixelBrush.disc(img, 33.5, 21.0, 4.6, 1.8, r[0])
			_rust(img, [[27, 26, 5], [35, 28, 5], [9, 23, 5]])
			_slag(img, 14.0, 31.0, 13.0, f)
			return _done(img)
	# Clavado hasta media rosca, con una cadena olvidada
	img = PixelBrush.canvas(34, 56)
	_thread(img, 17.0, 20, 17.0, 50, 6.5, r)
	_lathe(img, [Vector3(19, 17, 11), Vector3(22, 17, 10)], r)
	_hex_head(img, 17, 8, 15, 9, r)
	PixelBrush.disc(img, 16.0, 8.0, 8.0, 3.0, r[1])
	PixelBrush.disc(img, 15.6, 7.6, 7.0, 2.4, r[3])
	PixelBrush.rect(img, 12, 7, 8, 1, r[0])
	PixelBrush.rect(img, 15, 6, 1, 4, r[0])
	_rust(img, [[4, 14, 5], [21, 15, 6], [12, 27, 5], [17, 37, 6], [11, 44, 4]])
	for i: int in range(7):
		PixelBrush.rect(img, 9 + i * 2, 29 + (i * (6 - i)) / 3, 2, 2, r[4] if i % 2 == 0 else r[0])
	_slag(img, 16.5, 50.0, 14.0, f)
	return _done(img)


static func _giant_nut(v: int, f: int) -> Image:
	var r: Array[Color] = _r5(Color("#70665c"))
	var g: float = _pulse(f)
	var img: Image
	match v:
		1:
			# De canto, hundida: se ve el otro lado por el ojo
			img = PixelBrush.canvas(42, 42)
			var c := Vector2(20, 21)
			for pass_i: int in [0, 1]:
				var o: Vector2 = Vector2(4, -1) if pass_i == 0 else Vector2.ZERO
				var hexa: Array[Vector2] = []
				for i: int in range(6):
					var a: float = TAU * float(i) / 6.0 + 0.30
					hexa.append(c + o + Vector2(cos(a) * 17.5, sin(a) * 19.0))
				_face(img, hexa, r[1] if pass_i == 0 else r[2])
				if pass_i == 1:
					for i: int in range(6):
						var a: Vector2 = hexa[i]
						var b: Vector2 = hexa[(i + 1) % 6]
						var m: Vector2 = (a + b) * 0.5 - c
						var lit: bool = m.dot(Vector2(-0.6, -0.8)) > 0.0
						_face(img, [a, b, c + (b - c) * 0.80, c + (a - c) * 0.80], r[4] if m.dot(Vector2(-0.6, -0.8)) > 11.0 else (r[3] if lit else r[1]))
			PixelBrush.disc(img, 20.0, 21.0, 10.0, 11.0, r[0])
			PixelBrush.disc(img, 21.4, 20.6, 8.4, 9.6, r[1])
			for i: int in range(5):
				_line(img, 13, 13 + i * 4, 15, 12 + i * 4, r[3])
			PixelBrush.disc(img, 22.2, 20.4, 6.8, 8.4, Color("#241414"))
			PixelBrush.disc(img, 21.6, 27.0, 5.4, 3.0, LAVA5[1])
			PixelBrush.disc(img, 21.6, 27.4, 4.2, 1.8, LAVA5[2].lerp(LAVA5[4], g))
			_rust(img, [[7, 12, 4], [28, 32, 5], [10, 32, 5]])
			_slag(img, 20.5, 37.0, 17.0, f)
			return _done(img)
		2:
			# Partida en dos por la helada: la colada se escapó entre medias
			img = PixelBrush.canvas(46, 34)
			PixelBrush.disc(img, 22.0, 26.0, 17.0, 5.0, LAVA5[0])
			PixelBrush.disc(img, 22.0, 26.0, 14.5, 3.6, LAVA5[1])
			PixelBrush.disc(img, 22.0, 26.0, 11.0, 2.4, LAVA5[2])
			PixelBrush.disc(img, 19.0 + g * 5.0, 26.0, 5.0, 1.1, LAVA5[4])
			_face(img, [Vector2(2, 14), Vector2(8, 6), Vector2(19, 5), Vector2(17, 11), Vector2(12, 13), Vector2(12, 17), Vector2(15, 20), Vector2(9, 21)], r[3])
			_face(img, [Vector2(2, 14), Vector2(9, 21), Vector2(15, 20), Vector2(15, 29), Vector2(9, 31), Vector2(2, 25)], r[2])
			_face(img, [Vector2(19, 5), Vector2(17, 11), Vector2(12, 13), Vector2(12, 17), Vector2(15, 20), Vector2(16, 18), Vector2(15, 15), Vector2(20, 13)], r[0])
			_path(img, [Vector2(2, 14), Vector2(8, 6), Vector2(18, 5)], r[4])
			_line(img, 9, 21, 9, 30, r[4])
			_face(img, [Vector2(28, 9), Vector2(38, 8), Vector2(44, 15), Vector2(38, 23), Vector2(30, 22), Vector2(34, 18), Vector2(33, 14)], r[2])
			_face(img, [Vector2(30, 22), Vector2(38, 23), Vector2(38, 32), Vector2(30, 30)], r[1])
			_face(img, [Vector2(38, 23), Vector2(44, 15), Vector2(44, 25), Vector2(38, 32)], r[0])
			_path(img, [Vector2(28, 9), Vector2(38, 8), Vector2(43, 15)], r[4])
			_rust(img, [[4, 22, 4], [10, 25, 4], [32, 26, 5]])
			return _done(img)
	# Tumbada y llena hasta el borde
	img = PixelBrush.canvas(44, 34)
	_hex_head(img, 22, 13, 19, 13, r)
	PixelBrush.disc(img, 21.5, 12.6, 11.6, 5.4, r[4])
	PixelBrush.disc(img, 21.5, 13.0, 10.8, 4.8, r[0])
	PixelBrush.disc(img, 21.5, 14.0, 9.4, 3.8, LAVA5[1])
	PixelBrush.disc(img, 21.5, 14.4, 8.0, 2.9, LAVA5[2])
	PixelBrush.disc(img, 19.0 + g * 4.0, 14.2, 4.0, 1.4, LAVA5[4])
	for i: int in range(4):
		_line(img, 13 + i * 5, 9, 15 + i * 5, 10, r[3])
	PixelBrush.rect(img, 15, 18, 3, 7 + g_int(f, 3), LAVA5[2])
	PixelBrush.rect(img, 15, 18, 1, 6, LAVA5[4])
	_rust(img, [[6, 19, 5], [25, 25, 6], [33, 20, 5], [21, 29, 4]])
	return _done(img)


## Rueda dentada de frente. `gone`: arco (en radianes) que le falta. `floor_y` corta lo enterrado.
static func _cog(img: Image, c: Vector2, rad: float, teeth: int, turn: float, floor_y: int, gone: Vector2, r: Array[Color]) -> void:
	for y: int in range(maxi(0, floori(c.y - rad)), mini(floor_y, ceili(c.y + rad))):
		for x: int in range(maxi(0, floori(c.x - rad)), mini(img.get_width(), ceili(c.x + rad))):
			var d := Vector2(float(x) + 0.5 - c.x, float(y) + 0.5 - c.y)
			var far: float = d.length() / rad
			if far > 1.0 or far < 0.17:
				continue
			var a: float = d.angle() + turn
			if gone.y > gone.x and far > 0.32 and fposmod(a, TAU) > gone.x and fposmod(a, TAU) < gone.y:
				continue
			if far > 0.83 and fposmod(a / TAU * float(teeth), 1.0) > 0.52:
				continue
			if far > 0.36 and far < 0.62 and fposmod(a / TAU * 6.0, 1.0) > 0.26:
				continue
			var lit: float = -(d.x * 0.6 + d.y * 0.8) / maxf(1.0, d.length())
			var k: int = 2 if lit > -0.35 else 1
			if absf(far - 0.80) < 0.022 or absf(far - 0.34) < 0.03 or far > 0.965:
				k = 4 if lit > 0.45 else (3 if lit > -0.1 else 1)
			elif absf(far - 0.755) < 0.024 or absf(far - 0.64) < 0.02:
				k = 0
			elif lit > 0.62:
				k = 3
			img.set_pixel(x, y, r[k])


static func _giant_gear(v: int, f: int) -> Image:
	var r: Array[Color] = _r5(Color("#72604f"))
	var g: float = _pulse(f)
	var img: Image
	match v:
		1:
			# Le falta un mordisco y el eje asoma vencido
			img = PixelBrush.canvas(64, 46)
			_cog(img, Vector2(29, 27), 25.5, 14, 0.32, 40, Vector2(5.05, 6.10), r)
			_line(img, 29, 27, 43, 19, r[1], 6)
			_line(img, 29, 25, 43, 17, r[3], 2)
			PixelBrush.disc(img, 44.0, 18.5, 2.6, 3.8, r[2])
			PixelBrush.disc(img, 44.0, 18.5, 1.4, 2.2, r[0])
			_face(img, [Vector2(50, 41), Vector2(49, 34), Vector2(54, 31), Vector2(61, 35), Vector2(61, 41)], r[1])
			_path(img, [Vector2(49, 34), Vector2(54, 31), Vector2(60, 35)], r[4])
			_rust(img, [[10, 20, 5], [22, 7, 5], [17, 34, 6], [40, 34, 5]])
			_slag(img, 31.0, 41.0, 28.0, f)
			return _done(img)
		2:
			# Tumbada: por el ojo sube el calor
			img = PixelBrush.canvas(66, 40)
			for pass_i: int in range(8):
				var up: int = 7 - pass_i
				for i: int in range(16):
					var a0: float = TAU * float(i) / 16.0
					var p := Vector2(33.0 + cos(a0) * 27.0, 17.0 + float(up) + sin(a0) * 11.5)
					var tone: int = 3 if p.x < 22.0 else (2 if p.x < 44.0 else 1)
					PixelBrush.rect(img, roundi(p.x) - 3, roundi(p.y) - 1, 7, 3, r[(3 if tone > 1 else 2) if pass_i == 7 else maxi(0, tone - 1)])
				PixelBrush.disc(img, 33.0, 17.0 + float(up), 26.0, 11.0, r[2] if pass_i == 7 else r[1])
			PixelBrush.disc(img, 33.0, 17.0, 24.0, 9.6, r[4])
			PixelBrush.disc(img, 33.4, 17.4, 23.4, 9.2, r[2])
			PixelBrush.disc(img, 33.0, 17.0, 16.4, 6.4, r[4])
			PixelBrush.disc(img, 33.0, 17.4, 15.6, 5.8, Color("#241414"))
			PixelBrush.disc(img, 33.0, 19.0, 13.4, 3.8, LAVA5[1])
			PixelBrush.disc(img, 33.0, 19.6, 10.4, 2.4, LAVA5[2].lerp(LAVA5[3], g))
			_line(img, 18, 17, 48, 17, r[2], 4)
			_line(img, 18, 15, 48, 15, r[4])
			_line(img, 33, 11, 33, 24, r[2], 5)
			_line(img, 31, 11, 31, 23, r[4])
			PixelBrush.disc(img, 33.0, 17.0, 6.0, 3.0, r[3])
			PixelBrush.disc(img, 33.0, 17.0, 3.4, 1.7, r[0])
			_rust(img, [[11, 14, 5], [47, 22, 6], [24, 25, 6], [14, 28, 5], [38, 33, 6]])
			return _done(img)
	# Media rueda clavada en el suelo, con el cubo a ras
	img = PixelBrush.canvas(66, 48)
	_cog(img, Vector2(33, 36), 32.5, 18, 0.10, 43, Vector2.ZERO, r)
	PixelBrush.disc(img, 33.0, 36.0, 7.0, 7.0, r[2])
	PixelBrush.disc(img, 32.4, 35.4, 5.4, 5.4, r[3])
	PixelBrush.disc(img, 33.0, 36.0, 3.0, 3.0, r[0])
	for i: int in range(6):
		var a: float = PI + PI * (float(i) + 0.5) / 6.0
		PixelBrush.rect(img, roundi(33.0 + cos(a) * 23.0) - 1, roundi(36.0 + sin(a) * 23.0) - 1, 2, 2, r[4])
	_rust(img, [[9, 24, 5], [27, 7, 6], [49, 15, 5], [42, 30, 6], [15, 34, 5]])
	_slag(img, 33.0, 43.0, 30.0, f)
	return _done(img)


## Viga en I de `a` a `b`: alma hundida entre dos alas, con remaches.
static func _beam(img: Image, a: Vector2, b: Vector2, r: Array[Color]) -> void:
	var n: Vector2 = (b - a).normalized().orthogonal()
	if n.dot(Vector2(-0.6, -0.8)) < 0.0:
		n = -n
	var w: float = 3.5
	_face(img, [a + n * w, b + n * w, b - n * w, a - n * w], r[1])
	_face(img, [a + n * w, b + n * w, b + n * 1.5, a + n * 1.5], r[3])
	_face(img, [a - n * 1.5, b - n * 1.5, b - n * w, a - n * w], r[2])
	PixelBrush.line(img, a + n * w, b + n * w, r[4])
	PixelBrush.line(img, a + n * 1.0, b + n * 1.0, r[0])
	var len_px: int = roundi(a.distance_to(b))
	for i: int in range(4, len_px - 2, 7):
		var p: Vector2 = a.lerp(b, float(i) / float(len_px))
		PixelBrush.px(img, roundi((p - n * 2.6).x), roundi((p - n * 2.6).y), r[4])


static func _girders(v: int, _f: int) -> Image:
	var r: Array[Color] = _r5(Color("#7a563e"))
	var img: Image
	match v:
		1:
			# En pie, torcidas, con el cable aún tirando de ellas
			img = PixelBrush.canvas(46, 54)
			_beam(img, Vector2(32, 49), Vector2(38, 12), r)
			_beam(img, Vector2(11, 50), Vector2(14, 20), r)
			_beam(img, Vector2(14, 21), Vector2(24, 5), r)
			_beam(img, Vector2(10, 38), Vector2(37, 30), r)
			_path(img, [Vector2(24, 6), Vector2(29, 19), Vector2(38, 14)], Color("#2c2a34"))
			_path(img, [Vector2(24, 6), Vector2(26, 28), Vector2(25, 34)], Color("#5c5866"))
			PixelBrush.rect(img, 23, 34, 4, 3, Color("#8c8894"))
			_line(img, 23, 37, 21, 40, Color("#8c8894"))
			_mound(img, 21.0, 49.5, 19.0, 3.2, Color("#43302c"))
			return _done(img)
		2:
			# Un paño de celosía, tumbado sobre sus propios restos
			img = PixelBrush.canvas(54, 36)
			_beam(img, Vector2(3, 29), Vector2(49, 18), r)
			_beam(img, Vector2(5, 15), Vector2(48, 5), r)
			for i: int in range(4):
				var a := Vector2(8 + i * 11, 26 - i * 2)
				_line(img, a.x, a.y, a.x + 9, a.y - 13, r[3], 2)
				_line(img, a.x + 1, a.y, a.x + 10, a.y - 13, r[1])
				_line(img, a.x, a.y - 11, a.x + 9, a.y - 2, r[2], 2)
			_beam(img, Vector2(12, 32), Vector2(44, 31), r)
			_rust(img, [[14, 12, 5], [34, 21, 6]])
			return _done(img)
	# Montón cruzado
	img = PixelBrush.canvas(54, 38)
	_beam(img, Vector2(6, 32), Vector2(50, 30), r)
	_beam(img, Vector2(3, 25), Vector2(44, 32), r)
	_beam(img, Vector2(8, 28), Vector2(48, 10), r)
	_beam(img, Vector2(5, 12), Vector2(41, 21), r)
	_face(img, [Vector2(20, 12), Vector2(26, 6), Vector2(33, 9), Vector2(28, 16)], r[2])
	_path(img, [Vector2(20, 12), Vector2(26, 6), Vector2(33, 9)], r[4])
	PixelBrush.rect(img, 25, 10, 3, 2, r[0])
	_rust(img, [[12, 15, 5], [31, 29, 6]])
	return _done(img)


static func _crucible(v: int, f: int) -> Image:
	var r: Array[Color] = _r5(Color("#5c5250"))
	var g: float = _pulse(f)
	var img: Image
	if v == 1:
		# Se le partió la horquilla: volcada, y la colada buscando salida
		img = PixelBrush.canvas(58, 44)
		PixelBrush.disc(img, 39.0, 35.5, 17.5, 6.0, LAVA5[0])
		PixelBrush.disc(img, 39.0, 35.4, 15.5, 4.8, LAVA5[1])
		PixelBrush.disc(img, 39.0, 35.2, 12.5, 3.4, LAVA5[2])
		PixelBrush.disc(img, 36.0 + g * 6.0, 35.0, 6.0, 1.5, LAVA5[4])
		_beam(img, Vector2(6, 38), Vector2(10, 6), r)
		_line(img, 10, 7, 22, 4, r[3], 3)
		PixelBrush.blob(img, 18.0, 27.0, 13.0, 12.0, [r[0], r[1], r[2], r[3]])
		_face(img, [Vector2(15, 15), Vector2(29, 12), Vector2(33, 38), Vector2(19, 39)], r[2])
		_face(img, [Vector2(17, 28), Vector2(31, 28), Vector2(33, 38), Vector2(19, 39)], r[1])
		_line(img, 15, 15, 28, 12, r[4])
		PixelBrush.disc(img, 31.0, 25.0, 5.4, 13.0, r[3])
		PixelBrush.disc(img, 31.6, 25.4, 4.0, 11.0, LAVA5[0])
		PixelBrush.disc(img, 32.0, 29.0, 3.4, 7.0, LAVA5[2])
		_face(img, [Vector2(30, 31), Vector2(34, 27), Vector2(38, 35), Vector2(31, 36)], LAVA5[2])
		_line(img, 33, 28, 36, 34, LAVA5[4], 2)
		for x: int in [20, 25]:
			PixelBrush.rect(img, x, 18, 2, 2, r[4])
			PixelBrush.rect(img, x + 1, 31, 2, 2, r[3])
		_rust(img, [[10, 24, 5], [21, 24, 6], [16, 33, 5]])
		return _done(img)
	# Cuchara de colada en su horquilla, llena hasta el labio
	img = PixelBrush.canvas(48, 60)
	for x: int in [4, 39]:
		_lathe(img, [Vector3(9, x + 2, 2.5), Vector3(52, x + 2, 2.5), Vector3(53, x + 2, 4), Vector3(57, x + 2, 5)], r)
		PixelBrush.rect(img, x, 24, 5, 3, r[4] if x < 20 else r[2])
	PixelBrush.rect(img, 2, 6, 44, 5, r[2])
	PixelBrush.rect(img, 2, 6, 44, 1, r[4])
	PixelBrush.rect(img, 2, 10, 44, 1, r[0])
	for x: int in range(6, 44, 6):
		PixelBrush.rect(img, x, 8, 1, 1, r[4])
	PixelBrush.disc(img, 24.0, 7.0, 5.0, 5.0, r[1])
	PixelBrush.disc(img, 23.5, 6.5, 3.6, 3.6, r[3])
	PixelBrush.disc(img, 24.0, 7.0, 1.6, 1.6, r[0])
	for x: int in [15, 33]:
		for y: int in range(11, 25):
			PixelBrush.px(img, x + (1 if y % 4 < 2 else 0), y, r[4] if y % 4 < 2 else r[1])
	_lathe(img, [Vector3(24, 24, 15), Vector3(28, 24, 14.5), Vector3(40, 24, 12), Vector3(47, 24, 7)], r)
	for y: int in [31, 39]:
		var h: int = 14 if y == 31 else 12
		PixelBrush.rect(img, 24 - h, y, h * 2, 2, r[1])
		PixelBrush.rect(img, 24 - h, y, h, 1, r[4])
		for x: int in range(26 - h, 23 + h, 5):
			PixelBrush.px(img, x, y + 1, r[4])
	PixelBrush.disc(img, 24.0, 24.0, 15.6, 4.8, r[4])
	PixelBrush.disc(img, 24.4, 24.4, 14.6, 4.2, r[1])
	PixelBrush.disc(img, 24.0, 24.6, 13.0, 3.4, LAVA5[1])
	PixelBrush.disc(img, 24.0, 24.8, 11.4, 2.5, LAVA5[2])
	PixelBrush.disc(img, 20.0 + g * 6.0, 24.6, 5.4, 1.3, LAVA5[4])
	# Chorretón que se escapa por el labio
	PixelBrush.rect(img, 30, 27, 3, 11 + f % 4, LAVA5[2])
	PixelBrush.rect(img, 30, 27, 1, 9, LAVA5[4])
	PixelBrush.disc(img, 31.5, 39.0 + float(f % 4), 2.0, 2.0, LAVA5[3])
	_crack(img, [Vector2(16, 34), Vector2(19, 37), Vector2(17, 42)], LAVA5)
	_rust(img, [[12, 29, 5], [23, 36, 5], [21, 43, 6]])
	return _done(img)
