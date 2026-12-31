class_name BiomeArtSurface
extends RefCounted
## Props de superficie con sus variantes: Ciénaga Voltaica, Osario Mecánico, Vías Anegadas y Cumbre de
## los Refrigeradores (ver PropVariants). Se dibujan en varios hilos: aquí no hay estáticas.
## `foot` son los píxeles por debajo de la línea de apoyo. En los que llevan halo, el alto del lienzo
## sale de la altura de su luz: ZoneRenderer pone el halo a una fracción fija del alto.

const VOLT: Color = Color("#c8f046")
const VOLT_L: Color = Color("#f6ffd0")
const VOLT_D: Color = Color("#6f8f2a")
const WATER: Color = Color("#1d5560")
const WATER_L: Color = Color("#4f8a8c")
const SWAY: Array[float] = [-1.0, 0.0, 1.0, 0.0]


static func register_variants() -> void:
	PropVariants.register("prop_reeds", 5, _reeds, {"frames": 4, "foot": 4.0, "tone": 0.08, "weights": [1.2, 0.9, 1.0, 0.8, 0.6],
		"each": [{}, {}, {}, {}, {"flip": false}]})
	PropVariants.register("prop_lily", 4, _lily, {"frames": 4, "foot": 4.0, "tone": 0.06, "weights": [1.0, 1.0, 0.8, 0.7]})
	PropVariants.register("prop_volt_bulb", 4, _bulb, {"frames": 6, "foot": 4.0, "tone": 0.0, "shadow": Vector2(1.2, 0.95),
		"each": [{"light": Vector2(15, 17)}, {"light": Vector2(21, 18)}, {"light": Vector2(17, 14)}, {"light": Vector2(16, 12)}]})
	PropVariants.register("prop_rod", 4, _rod, {"frames": 6, "foot": 4.0, "tone": 0.0, "weights": [1.2, 0.8, 1.0, 0.7], "shadow": Vector2(1.1, 0.95),
		"each": [{"light": Vector2(14, 7)}, {"light": Vector2(17, 5)}, {"light": Vector2(16, 7)}, {"light": Vector2(15, 5)}]})
	PropVariants.register("prop_dynamo", 2, _dynamo, {"frames": 6, "foot": 4.0, "tone": 0.0,
		"each": [{"light": Vector2(27, 24)}, {"light": Vector2(27, 23)}]})

	PropVariants.register("prop_skull_lantern", 4, _skull_lantern, {"frames": 4, "foot": 4.0, "tone": 0.0, "shadow": Vector2(1.0, 0.95), "each": [
		{"light": Vector2(15, 5), "flame": [8, 12, 9, "fire", 15]}, {"light": Vector2(13, 3), "flame": [7, 10, 6, "fire", 13]},
		{"light": Vector2(14, 7), "flame": [11, 15, 11, "fire", 14]}, {"light": Vector2(14, 5), "flame": [6, 9, 8, "fire", 13]}]})
	PropVariants.register("prop_spine", 4, _spine, {"frames": 6, "foot": 4.0, "weights": [1.1, 0.8, 1.0, 0.9], "shadow": Vector2(1.0, 0.95)})
	PropVariants.register("prop_bone_gear", 4, _bone_gear, {"frames": 6, "foot": 5.0, "flip": false, "tone": 0.04})
	PropVariants.register("prop_ribcage", 3, _ribcage, {"frames": 6, "tall": true, "low": 1, "foot": 4.0, "tone": 0.03, "shadow": Vector2(2.3, 1.0),
		"each": [{"size": Vector2i(60, 58), "light": Vector2(30, 32)}, {"size": Vector2i(62, 54), "light": Vector2(29, 34)}, {"size": Vector2i(56, 54), "light": Vector2(29, 32)}]})
	PropVariants.register("prop_piston", 3, _piston, {"frames": 6, "foot": 4.0, "tone": 0.04, "shadow": Vector2(1.3, 0.95)})

	PropVariants.register("prop_twisted_rail", 4, _twisted_rail, {"frames": 4, "foot": 4.0})
	PropVariants.register("prop_dead_signal", 3, _dead_signal, {"frames": 6, "foot": 4.0, "tone": 0.0, "shadow": Vector2(1.0, 0.95),
		"each": [{"light": Vector2(15, 10)}, {"light": Vector2(17, 6)}, {"light": Vector2(17, 9)}]})
	PropVariants.register("prop_bone_pile", 4, _bone_pile, {"frames": 4, "foot": 4.0})
	PropVariants.register("prop_sunken_gear", 3, _sunken_gear, {"frames": 6, "foot": 4.0, "tone": 0.03})
	PropVariants.register("prop_rail_cart", 2, _rail_cart, {"frames": 4, "foot": 5.0})
	PropVariants.register("prop_rail_buffer", 2, _rail_buffer, {"frames": 1, "foot": 4.0})

	PropVariants.register("prop_basalt_shard", 4, _basalt_shard, {"frames": 4, "foot": 4.0, "weights": [1.2, 0.9, 0.9, 1.0]})
	PropVariants.register("prop_fridge", 3, _fridge, {"frames": 6, "foot": 4.0, "tone": 0.03, "shadow": Vector2(1.6, 0.95),
		"each": [{"light": Vector2(24, 30)}, {"light": Vector2(20, 28)}, {"light": Vector2(22, 24)}]})
	PropVariants.register("prop_fridge_sunk", 3, _fridge_sunk, {"frames": 6, "foot": 4.0, "tone": 0.03,
		"each": [{"light": Vector2(24, 17)}, {"light": Vector2(23, 18)}, {"light": Vector2(27, 25)}]})
	PropVariants.register("prop_ash_cairn", 3, _ash_cairn, {"frames": 4, "foot": 4.0, "tone": 0.03,
		"each": [{"light": Vector2(16, 27)}, {"light": Vector2(16, 28)}, {"light": Vector2(15, 18)}]})
	PropVariants.register("prop_ice_ember", 3, _ice_ember, {"frames": 6, "foot": 4.0, "tone": 0.0, "shadow": Vector2(1.4, 0.95),
		"each": [{"light": Vector2(17, 20)}, {"light": Vector2(18, 17)}, {"light": Vector2(17, 19)}]})
	PropVariants.register("prop_frost_girder", 3, _frost_girder, {"frames": 4, "foot": 4.0})
	PropVariants.register("prop_frost_brazier", 2, _frost_brazier, {"frames": 6, "foot": 4.0, "tone": 0.0, "shadow": Vector2(1.2, 0.95), "each": [
		{"light": Vector2(16, 13), "flame": [14, 15, 18, "frost"]}, {"light": Vector2(16, 12), "flame": [13, 14, 17, "frost"]}]})
	PropVariants.register("prop_fridge_heap", 2, _fridge_heap, {"frames": 6, "tall": true, "size": Vector2i(66, 62), "foot": 5.0, "tone": 0.03,
		"each": [{"light": Vector2(33, 34)}, {"light": Vector2(33, 34)}]})
	PropVariants.register("prop_frozen_chimney", 2, _frozen_chimney, {"frames": 6, "foot": 4.0, "tone": 0.03,
		"each": [{"light": Vector2(20, 12)}, {"light": Vector2(18, 15)}]})
	PropVariants.register("prop_fridge_container", 1, _container, {"frames": 6, "flip": false, "tone": 0.0})


# --- Taller -------------------------------------------------------------------

## Trazo curvo de (x0, y0) a (x1, y1) tirando hacia (cx, cy), de grosor w0 a w1.
static func _cut(img: Image, x0: float, y0: float, cx: float, cy: float, x1: float, y1: float, w0: float, w1: float, r: Array[Color]) -> void:
	_blade(img, Vector2(x0, y0), Vector2(cx, cy), Vector2(x1, y1), w0, w1, r)


## Lo mismo que BiomeKit.blade, con menos pasos y sin llamadas por píxel: aquí se usa a cientos.
static func _blade(img: Image, a: Vector2, c: Vector2, b: Vector2, w0: float, w1: float, r: Array[Color]) -> void:
	var n: int = maxi(2, ceili((a.distance_to(c) + c.distance_to(b)) * 1.25))
	var w: int = img.get_width()
	var h: int = img.get_height()
	for i: int in range(n + 1):
		var t: float = float(i) / float(n)
		var p: Vector2 = a.lerp(c, t).lerp(c.lerp(b, t), t)
		var hw: float = lerpf(w0, w1, t) * 0.5
		if hw < 0.75:
			if p.x >= 0.0 and p.y >= 0.0 and p.x < w and p.y < h:
				img.set_pixel(int(p.x), int(p.y), r[1])
			continue
		var tg: Vector2 = (c - a).lerp(b - c, t)
		if tg.length_squared() < 0.0001:
			tg = b - a
		var nrm: Vector2 = Vector2(-tg.y, tg.x).normalized()
		if nrm.dot(BiomeKit.LIGHT) < 0.0:
			nrm = -nrm
		var steps: int = ceili(hw * 3.4)
		for j: int in range(steps + 1):
			var s: float = 2.0 * float(j) / float(steps) - 1.0
			var q: Vector2 = p + nrm * (hw * s)
			if q.x >= 0.0 and q.y >= 0.0 and q.x < w and q.y < h:
				img.set_pixel(int(q.x), int(q.y), r[3 if s > 0.7 and hw >= 1.5 else (2 if s > 0.15 else (1 if s > -0.55 else 0))])


static func _taper(img: Image, foot: Vector2, tip: Vector2, w_foot: float, w_tip: float, r: Array[Color]) -> void:
	_blade(img, foot, foot.lerp(tip, 0.5), tip, w_foot, w_tip, r)


## El contorno de PixelBrush.outline hecho a golpe de sello: mucho más rápido en dibujos grandes.
static func _ink(img: Image, ink: Color = PixelBrush.INK) -> void:
	var all: Rect2i = Rect2i(Vector2i.ZERO, img.get_size())
	var flat: Image = PixelBrush.canvas(all.size.x, all.size.y)
	flat.fill(ink)
	var out: Image = PixelBrush.canvas(all.size.x, all.size.y)
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		out.blit_rect_mask(flat, img, all, d)
	out.blend_rect(img, all, Vector2i.ZERO)
	img.copy_from(out)


## Elipse de un color solo donde aún no hay nada: agua, charcos y resplandores detrás del dibujo.
static func _behind(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y: int in range(maxi(0, floori(cy - ry)), mini(img.get_height() - 1, ceili(cy + ry)) + 1):
		var v: float = (float(y) + 0.5 - cy) / ry
		if absf(v) >= 1.0:
			continue
		var half: float = rx * sqrt(1.0 - v * v)
		for x: int in range(maxi(0, roundi(cx - half)), mini(img.get_width(), roundi(cx + half))):
			if img.get_pixel(x, y).a < 0.02:
				img.set_pixel(x, y, c)


## Grieta con luz dentro: almendra vertical de borde, cuerpo y corazón.
static func _slit(img: Image, cx: float, cy: float, hw: float, hh: float, lean: float, c: Array[Color]) -> void:
	for y: int in range(floori(cy - hh), ceili(cy + hh) + 1):
		var t: float = (float(y) - cy) / hh
		var w: float = hw * (1.0 - t * t)
		var mid: float = cx + lean * t
		for x: int in range(roundi(mid - w), roundi(mid + w) + 1):
			var d: float = absf(float(x) - mid)
			PixelBrush.px(img, x, y, c[2] if d < w * 0.4 and w > 1.2 else (c[1] if d < w - 0.8 else c[0]))


static func _pulse(f: int, count: int = 6) -> float:
	return 0.5 - 0.5 * cos(TAU * float(f) / float(count))


## Dibujo pequeño por filas: 0-3 rampa, k hueco, h luz, punto transparente.
static func _stamp(img: Image, x: int, y: int, rows: Array[String], r: Array[Color], hot: Color) -> void:
	for j: int in range(rows.size()):
		for i: int in range(rows[j].length()):
			var ch: String = rows[j][i]
			if ch == ".":
				continue
			PixelBrush.px(img, x + i, y + j, Color("#1a100c") if ch == "k" else (hot if ch == "h" else r[int(ch)]))


## Canto grueso: el dibujo echado hacia (dx, dy) en un color, detrás del propio dibujo.
static func _extrude(img: Image, dx: int, dy: int, c: Color) -> Image:
	var all: Rect2i = Rect2i(Vector2i.ZERO, img.get_size())
	var flat: Image = PixelBrush.canvas(all.size.x, all.size.y)
	flat.fill(c)
	var out: Image = PixelBrush.canvas(all.size.x, all.size.y)
	for i: int in range(1, maxi(absi(dx), absi(dy)) + 1):
		out.blit_rect_mask(flat, img, all, Vector2i(signi(dx) * mini(i, absi(dx)), signi(dy) * mini(i, absi(dy))))
	out.blend_rect(img, all, Vector2i.ZERO)
	return out


# --- Ciénaga Voltaica ---------------------------------------------------------

## Espadaña: mazorca de cobre viejo con la punta cargada.
static func _cattail(img: Image, x: float, y: float, h: int, tip: Color) -> void:
	var ix: int = roundi(x)
	var iy: int = roundi(y)
	PixelBrush.rect(img, ix - 1, iy, 3, h, Color("#7a4c28"))
	PixelBrush.rect(img, ix - 1, iy, 1, h, Color("#c08a4e"))
	PixelBrush.rect(img, ix + 1, iy + 1, 1, h - 1, Color("#4c2c1c"))
	PixelBrush.px(img, ix - 1, iy + h / 2, Color("#e6b878"))
	PixelBrush.rect(img, ix, iy - 3, 1, 3, Color("#8a7a40"))
	PixelBrush.px(img, ix, iy - 3, tip)


static func _mud(img: Image, cx: float, cy: float, rx: float, ry: float) -> void:
	PixelBrush.blob(img, cx, cy, rx, ry, PixelBrush.ramp(Color("#33402c")))
	PixelBrush.rect(img, roundi(cx - rx * 0.5), roundi(cy - ry * 0.5), roundi(rx * 0.5), 1, Color("#5d6c40"))


static func _reeds(v: int, f: int) -> Image:
	var s: float = SWAY[f]
	var back: Array[Color] = PixelBrush.ramp(Color("#2c4a34"))
	var leaf: Array[Color] = PixelBrush.ramp(Color("#4f7038"))
	var dry: Array[Color] = PixelBrush.ramp(Color("#7d7440"))
	var tip: Color = VOLT_L if f % 2 == 0 else VOLT
	var tip_b: Color = VOLT if f % 2 == 0 else VOLT_L
	match v:
		1:
			# Tronchado: las cañas partidas cuelgan y solo aguanta una
			var img: Image = PixelBrush.canvas(36, 34)
			_cut(img, 17, 30, 13, 20, 6, 17, 3.0, 0.8, back)
			_cut(img, 20, 30, 25, 20, 32, 21, 3.4, 0.8, back)
			_cut(img, 14, 30, 13, 20, 11, 12, 2.6, 2.0, dry)
			PixelBrush.line(img, Vector2(11, 12), Vector2(4, 19), dry[2])
			_cattail(img, 3.0, 20.0, 6, VOLT_D)
			_cut(img, 23, 30, 24, 23, 26, 15, 2.6, 2.2, dry)
			PixelBrush.line(img, Vector2(25, 14), Vector2(27, 13), dry[3])
			PixelBrush.line(img, Vector2(26, 16), Vector2(33, 26), dry[1])
			PixelBrush.line(img, Vector2(19, 30), Vector2(19.0 + s, 8), leaf[2])
			_cattail(img, 19.0 + s, 4.0, 8, tip)
			_cut(img, 18, 30, 9, 25, 2, 29, 3.0, 0.8, leaf)
			_cut(img, 20, 30, 20, 21, 15.0 + s, 17, 2.8, 0.8, leaf)
			_cut(img, 21, 30, 28, 23, 30.0 + s, 29, 3.0, 0.8, leaf)
			_mud(img, 18.0, 31.0, 11.0, 2.6)
			# La mazorca caída sigue dando chispa
			PixelBrush.rect(img, 25, 29, 7, 3, Color("#7a4c28"))
			PixelBrush.rect(img, 25, 29, 7, 1, Color("#c08a4e"))
			_ink(img)
			PixelBrush.px(img, 33, 29, tip_b)
			return img
		2:
			# Carrizo: penachos altos vencidos por su peso
			var img: Image = PixelBrush.canvas(40, 48)
			_cut(img, 18, 44, 11, 32, 3, 30, 3.0, 0.8, back)
			_cut(img, 21, 44, 28, 30, 36, 31, 3.4, 0.8, back)
			var plume: Array[Color] = PixelBrush.ramp(Color("#7c5f55"))
			var tops: Array[Vector2] = [Vector2(6, 14), Vector2(34, 11), Vector2(15, 5), Vector2(25, 8)]
			for i: int in range(4):
				var a: Vector2 = Vector2(16 + i * 2, 44)
				var b: Vector2 = tops[i] + Vector2(s * (1.0 + 0.4 * float(i % 2)), 0)
				var c: Vector2 = Vector2(lerpf(a.x, b.x, 0.25), b.y - 2.0)
				_blade(img, a, c, b, 1.6, 1.0, leaf)
				# Barbas del penacho, más largas en medio
				for k: int in range(9):
					var t: float = 0.60 + 0.05 * float(k)
					var p: Vector2 = a.lerp(c, t).lerp(c.lerp(b, t), t)
					var dir: float = signf(b.x - a.x)
					var barb: float = 5.0 - absf(float(k) - 4.0) * 0.8
					PixelBrush.line(img, p, p + Vector2(dir * barb * 0.5, barb), plume[1 if k % 2 == 0 else 0])
					PixelBrush.line(img, p, p + Vector2(-dir * barb * 0.4, barb * 0.5), plume[2])
				PixelBrush.px(img, roundi(b.x), roundi(b.y), tip if i % 2 == 0 else tip_b)
			_cut(img, 17, 44, 14, 30, 9.0 + s, 24, 3.4, 0.8, leaf)
			_cut(img, 22, 44, 24, 32, 31.0 + s, 24, 3.4, 0.8, leaf)
			_cut(img, 19, 44, 20, 32, 19.0 + s, 22, 3.2, 0.8, leaf)
			_cut(img, 23, 44, 31, 36, 35, 41, 2.8, 0.8, leaf)
			_mud(img, 20.0, 45.0, 10.0, 2.6)
			_ink(img)
			return img
		3:
			# Helecho de garfio: báculos enroscados con espinas
			var img: Image = PixelBrush.canvas(38, 40)
			var fern: Array[Color] = PixelBrush.ramp(Color("#3f6a4a"))
			for h: Array in [[Vector2(17, 36), Vector2(4, 24), Vector2(5, 9), 1.0, 5.4], [Vector2(20, 36), Vector2(14, 28), Vector2(18, 17), 1.0, 4.6], [Vector2(22, 36), Vector2(24, 33), Vector2(27, 27), 1.0, 3.6]]:
				var foot: Vector2 = h[0]
				var bend: Vector2 = h[1]
				var top: Vector2 = (h[2] as Vector2) + Vector2(s * 0.8, 0)
				var turn: float = h[3]
				var rad: float = h[4]
				_blade(img, foot, bend, top, 3.4, 2.4, fern)
				var hub: Vector2 = top + Vector2(turn * rad, 0)
				for k: int in range(20):
					var t: float = float(k) / 19.0
					var ang: float = (PI if turn > 0.0 else 0.0) + turn * t * TAU * 1.15
					var q: Vector2 = hub + Vector2.from_angle(ang) * rad * (1.0 - t * 0.72)
					PixelBrush.rect(img, roundi(q.x), roundi(q.y), 2, 2, fern[2 if q.y < hub.y else 1])
				PixelBrush.px(img, roundi(hub.x), roundi(hub.y), tip if turn > 0.0 else tip_b)
				for k: int in [3, 5, 7]:
					var t2: float = float(k) / 10.0
					var p: Vector2 = foot.lerp(bend, t2).lerp(bend.lerp(top, t2), t2)
					PixelBrush.line(img, p, p + Vector2(-turn * 3.0, -2.0), fern[3])
			_cut(img, 17, 36, 11, 32, 2, 36, 3.0, 0.8, leaf)
			_cut(img, 20, 36, 27, 32, 36, 36, 3.0, 0.8, back)
			_mud(img, 19.0, 37.0, 10.0, 2.6)
			_ink(img)
			return img
		4:
			# Juncos que se han comido un aislador del tendido
			var img: Image = PixelBrush.canvas(34, 44)
			var clay: Array[Color] = PixelBrush.ramp(Color("#5f7f80"))
			var iron: Array[Color] = PixelBrush.ramp(Color("#4c4a44"))
			_cut(img, 14, 40, 10, 24, 3, 16, 3.4, 0.8, back)
			_cut(img, 22, 40, 29, 26, 31, 14, 3.4, 0.8, back)
			PixelBrush.line(img, Vector2(17, 40), Vector2(20, 8), iron[1], 3)
			for i: int in range(5):
				var c: Vector2 = Vector2(17.4 + float(i) * 0.5, 31.0 - float(i) * 5.0)
				var rx: float = 6.4 - float(i) * 0.5
				PixelBrush.blob(img, c.x, c.y, rx, 2.6, clay)
				PixelBrush.rect(img, roundi(c.x - rx * 0.5), roundi(c.y) + 1, roundi(rx), 1, clay[0])
			PixelBrush.rect(img, 18, 5, 4, 3, iron[2])
			# Cable partido que aún muerde
			_cut(img, 21, 6, 29, 4, 28.0 + s, 15, 1.2, 1.2, iron)
			_cut(img, 13, 40, 7, 30, 6.0 + s, 22, 3.6, 0.8, leaf)
			_cut(img, 22, 40, 24, 28, 27.0 + s, 24, 3.4, 0.8, leaf)
			_cut(img, 16, 40, 9, 34, 2, 38, 3.0, 0.8, leaf)
			_cut(img, 21, 40, 28, 33, 32, 39, 3.0, 0.8, leaf)
			PixelBrush.line(img, Vector2(12, 40), Vector2(11.0 + s, 20), leaf[2])
			_cattail(img, 11.0 + s, 13.0, 8, tip)
			_mud(img, 17.0, 41.0, 11.0, 2.6)
			_ink(img)
			PixelBrush.px(img, roundi(28.0 + s), 16, VOLT_L)
			if f % 2 == 1:
				BiomeKit.arc(img, Vector2(28.0 + s, 16), Vector2(24, 21), f, VOLT, 3)
			return img
	# Juncal alto: hojas de sable y espadañas
	var img0: Image = PixelBrush.canvas(34, 46)
	_cut(img0, 15, 42, 11, 24, 3, 20, 3.4, 0.8, back)
	_cut(img0, 19, 42, 26, 22, 32, 19, 3.6, 0.8, back)
	_cut(img0, 17, 42, 13, 20, 14.0 + s * 0.5, 9, 3.4, 0.8, back)
	for st: Array in [[13, 9.0, 13.0, 9], [16, 15.5, 5.0, 11], [19, 21.0, 10.0, 9], [21, 27.0, 19.0, 8]]:
		var top: Vector2 = Vector2(float(st[1]) + s * (24.0 - float(st[2]) * 0.6) / 12.0, float(st[2]))
		PixelBrush.line(img0, Vector2(st[0], 42), top + Vector2(0, 6), leaf[1])
		_cattail(img0, top.x, top.y, int(st[3]), tip if int(st[0]) % 2 == 0 else tip_b)
	_cut(img0, 14, 42, 9, 26, 1.0 + s, 31, 3.6, 0.8, leaf)
	_cut(img0, 20, 42, 24, 27, 33.0 + s, 33, 3.6, 0.8, leaf)
	_cut(img0, 16, 42, 17, 28, 12.0 + s, 20, 3.4, 0.8, leaf)
	_cut(img0, 19, 42, 21, 30, 25.0 + s, 24, 3.2, 0.8, leaf)
	_cut(img0, 18, 42, 18, 36, 21, 30, 3.0, 0.8, dry)
	_mud(img0, 17.0, 43.0, 11.0, 2.6)
	_ink(img0)
	return img0


## Hoja flotante: borde vuelto, nervios y una mella por la que se ve el agua.
static func _pad(img: Image, cx: float, cy: float, rx: float, ry: float, notch: float, r: Array[Color]) -> void:
	for y: int in range(floori(cy - ry), ceili(cy + ry) + 1):
		for x: int in range(floori(cx - rx), ceili(cx + rx) + 1):
			var q: Vector2 = Vector2((float(x) + 0.5 - cx) / rx, (float(y) + 0.5 - cy) / ry)
			var d: float = q.length()
			if d >= 1.0:
				continue
			var ang: float = q.angle()
			if absf(angle_difference(ang, notch)) < 0.20 and d > 0.15:
				continue
			var rib: bool = d > 0.18 and absf(fposmod(ang - notch, TAU / 7.0) - TAU / 14.0) < 0.11 / maxf(d, 0.3)
			var c: Color = r[1] if q.x * 0.6 + q.y * 0.8 > -0.1 else r[2]
			if rib:
				c = r[0]
			if d > 0.80:
				c = r[3] if q.y < -0.2 and q.x < 0.5 else (r[0] if q.y > 0.35 else r[2])
			PixelBrush.px(img, x, y, c)


static func _lily(v: int, f: int) -> Image:
	var bob: float = 1.0 if f == 2 else 0.0
	var ink := Color("#0e2429")
	var pad: Array[Color] = PixelBrush.ramp(Color("#37603f"))
	var old: Array[Color] = PixelBrush.ramp(Color("#6a6236"))
	var hot: Color = VOLT_L if f % 2 == 0 else VOLT
	var img: Image
	match v:
		1:
			# Racimo de hojas mordidas, una ya podrida
			img = PixelBrush.canvas(38, 22)
			_pad(img, 27.0, 8.0 + bob, 8.0, 4.0, 0.4, pad)
			_pad(img, 12.0, 10.0, 10.0, 5.0, 2.4, pad)
			_pad(img, 25.0, 15.0 + bob, 9.0, 4.2, -1.2, old)
			for p: Vector2i in [Vector2i(30, 15), Vector2i(28, 17), Vector2i(8, 12), Vector2i(9, 12)]:
				PixelBrush.rect(img, p.x, p.y, 2, 1, Color("#173c42"))
			_ink(img, ink)
			_behind(img, 19.0, 13.5, 18.0, 7.0, WATER)
			PixelBrush.px(img, 11, 8, hot)
		2:
			# Hoja real: plato de borde alto con púas y la flor abierta
			img = PixelBrush.canvas(38, 30)
			for k: int in range(9):
				var a: float = PI * (0.06 + 0.11 * float(k))
				var q: Vector2 = Vector2(19.0 + cos(a) * 15.0, 21.0 + bob + sin(a) * 5.6)
				PixelBrush.line(img, q, q + Vector2(cos(a) * 2.5, 2.0), pad[1])
			PixelBrush.blob(img, 19.0, 21.0 + bob, 16.0, 6.6, PixelBrush.ramp(Color("#6a4038")))
			_pad(img, 19.0, 19.5 + bob, 15.6, 5.8, 0.5, pad)
			var petal: Array[Color] = PixelBrush.ramp(Color("#8a9a4a"))
			var y0: float = 18.0 + bob
			for t: Vector2 in [Vector2(8, 11), Vector2(26, 11), Vector2(11, 6), Vector2(24, 6)]:
				_cut(img, 17, y0, lerpf(17.0, t.x, 0.8), y0 - 3.0, t.x, t.y + bob, 4.4, 0.8, petal)
			_cut(img, 17, y0, 15, 8, 17, 3.0 + bob, 4.8, 0.8, petal)
			for t: Vector2 in [Vector2(12, 13), Vector2(22, 13)]:
				_cut(img, 17, y0, t.x, y0, t.x, t.y + bob, 3.6, 0.8, PixelBrush.ramp(Color("#a8b85a")))
			_ink(img, ink)
			_slit(img, 17.0, 12.5 + bob, 1.6 + 0.4 * float(f % 2), 4.0, 0.0, [VOLT_D, VOLT, VOLT_L])
			_behind(img, 19.0, 22.0, 18.6, 7.4, WATER)
		3:
			# Hoja muerta con un cráneo de pez encallado
			img = PixelBrush.canvas(34, 24)
			var bone: Array[Color] = PixelBrush.ramp(Color("#c8c09a"))
			_pad(img, 16.0, 15.0, 13.0, 5.4, 2.0, old)
			_pad(img, 28.0, 18.0 + bob, 5.0, 2.6, 0.0, pad)
			PixelBrush.blob(img, 11.0, 11.5, 5.0, 3.6, bone)
			_cut(img, 7, 13, 3, 14, 1, 11, 2.4, 1.0, bone)
			PixelBrush.rect(img, 9, 10, 3, 2, Color("#1c2a26"))
			PixelBrush.line(img, Vector2(2, 14), Vector2(9, 14), Color("#1c2a26"))
			for x: int in [3, 5, 7]:
				PixelBrush.px(img, x, 14, bone[3])
			for k: int in range(5):
				var x: float = 16.0 + float(k) * 2.6
				PixelBrush.line(img, Vector2(x, 13.0), Vector2(x + 1.5, 13.0 - 5.0 + float(k)), bone[2])
				PixelBrush.line(img, Vector2(x, 14.0), Vector2(x + 1.0, 17.0 - float(k) * 0.4), bone[0])
			PixelBrush.line(img, Vector2(15, 13), Vector2(28, 13), bone[1])
			_ink(img, ink)
			_behind(img, 17.0, 16.5, 16.6, 6.4, WATER)
			PixelBrush.px(img, 9, 11, hot)
		_:
			# Hoja ancha con un capullo de púas
			img = PixelBrush.canvas(34, 26)
			_pad(img, 14.0, 17.0 + bob, 13.0, 5.4, 0.3, pad)
			_pad(img, 28.0, 21.0, 5.4, 2.8, 2.6, pad)
			var bud: Array[Color] = PixelBrush.ramp(Color("#6f8a3a"))
			PixelBrush.blob(img, 11.0, 12.5 + bob, 4.0, 4.6, bud)
			for t: Vector3 in [Vector3(6, 7, 6), Vector3(16, 7, 16), Vector3(11, 3, 9)]:
				_cut(img, 11, 15.0 + bob, t.z, 11.0 + bob, t.x, t.y + bob, 3.2, 0.8, bud)
			_ink(img, ink)
			PixelBrush.rect(img, 10, roundi(10.0 + bob), 2, 4, VOLT)
			PixelBrush.px(img, 10, roundi(11.0 + bob), hot)
			_behind(img, 17.0, 18.6, 16.6, 6.8, WATER)
	# Onda que se abre con el vaivén
	if f == 2 or f == 3:
		var h: int = img.get_height() - 2
		PixelBrush.rect(img, 6 + f, h - 1, 5, 1, WATER_L)
		PixelBrush.rect(img, img.get_width() - 13, h - 2, 4, 1, WATER_L)
	return img


## Vaina de púas: cáscara, raja encendida y sépalos en garra.
static func _pod(img: Image, cx: float, cy: float, rx: float, ry: float, glow: float) -> void:
	var husk: Array[Color] = PixelBrush.ramp(Color("#4d6a2c").lerp(Color("#7f9c34"), glow * 0.45))
	PixelBrush.blob(img, cx, cy, rx, ry, husk)
	for s: float in [-1.0, 1.0]:
		_cut(img, cx + s * rx * 0.25, cy + ry, cx + s * rx * 1.5, cy + ry * 0.3, cx + s * rx * 0.62, cy - ry * 0.55, rx * 0.55, 0.8, PixelBrush.ramp(Color("#2f4a2e")))
		PixelBrush.line(img, Vector2(cx + s * rx * 0.55, cy - ry * 0.6), Vector2(cx + s * rx * 0.75, cy - ry * 1.15), husk[2])
	_slit(img, cx, cy - ry * 0.12, rx * (0.32 + 0.16 * glow), ry * 0.78, 0.0, [VOLT_D, VOLT, VOLT_L])


static func _bulb(v: int, f: int) -> Image:
	var g: float = _pulse(f)
	var stalk: Array[Color] = PixelBrush.ramp(Color("#3d4a2c"))
	var leaf: Array[Color] = PixelBrush.ramp(Color("#355a38"))
	match v:
		1:
			# Farol: la vaina cuelga de un tallo en garfio
			var img: Image = PixelBrush.canvas(34, 40)
			_cut(img, 13, 36, 3, 28, 1, 33, 3.4, 0.8, leaf)
			_cut(img, 14, 36, 4, 6, 14, 4, 4.4, 3.0, stalk)
			_cut(img, 13, 4, 21, 3, 21, 11, 3.0, 1.6, stalk)
			for p: Vector2 in [Vector2(10, 26), Vector2(8, 19), Vector2(8, 12)]:
				PixelBrush.line(img, p, p + Vector2(-4, -2), stalk[3])
			_pod(img, 21.0, 18.0, 6.4, 7.6, g)
			for s: int in [-1, 0, 1]:
				PixelBrush.line(img, Vector2(21 + s * 2, 25), Vector2(21 + s * 4, 29), leaf[2])
			_cut(img, 14, 36, 22, 30, 29, 35, 3.8, 0.8, leaf)
			_cut(img, 15, 36, 18, 32, 20, 31, 3.0, 0.8, leaf)
			_mud(img, 15.0, 37.0, 11.0, 2.6)
			_ink(img)
			if f == 3 or f == 4:
				BiomeKit.arc(img, Vector2(22, 28), Vector2(25, 35), f, VOLT_L, 3)
			return img
		2:
			# Reventada: corona de cáscaras abierta y los hilos al aire
			var img: Image = PixelBrush.canvas(36, 34)
			var husk: Array[Color] = PixelBrush.ramp(Color("#5a7030"))
			var skin: Array[Color] = PixelBrush.ramp(Color("#9aa84a"))
			_cut(img, 17, 27, 8, 14, 9, 5, 6.0, 1.0, husk)
			_cut(img, 19, 27, 27, 14, 27, 4, 6.0, 1.0, husk)
			PixelBrush.blob(img, 17.5, 20.0, 7.0, 7.0, PixelBrush.ramp(VOLT_D.lerp(VOLT, 0.3 + g * 0.5)))
			PixelBrush.disc(img, 17.5, 18.5, 3.0 + g, 3.4 + g, VOLT)
			PixelBrush.disc(img, 17.5, 18.0, 1.4 + g, 2.0 + g, VOLT_L)
			_cut(img, 15, 29, 3, 24, 1, 12, 6.4, 1.0, skin)
			_cut(img, 20, 29, 33, 24, 34, 13, 6.4, 1.0, husk)
			_cut(img, 17, 30, 14, 27, 11, 24, 5.0, 1.0, skin)
			_cut(img, 19, 30, 22, 27, 24, 24, 5.0, 1.0, husk)
			_cut(img, 13, 30, 6, 28, 3, 31, 3.0, 0.8, leaf)
			_cut(img, 22, 30, 29, 27, 33, 31, 3.0, 0.8, leaf)
			_mud(img, 18.0, 31.0, 11.0, 2.4)
			_ink(img)
			for i: int in range(3):
				var top: Vector2 = Vector2(13 + i * 5, 8 - (i % 2) * 4 + (f + i) % 2)
				PixelBrush.line(img, Vector2(16 + i * 2, 16), top, VOLT_D)
				PixelBrush.rect(img, roundi(top.x), roundi(top.y) - 1, 2, 2, VOLT_L if (f + i) % 3 == 0 else VOLT)
			if f == 2 or f == 3:
				BiomeKit.arc(img, Vector2(13, 7), Vector2(23, 7), f, VOLT_L, 4)
			return img
		3:
			# Mata de tres vainas a distinta altura
			var img: Image = PixelBrush.canvas(34, 42)
			_cut(img, 15, 38, 8, 32, 7, 27, 3.0, 2.0, stalk)
			_cut(img, 19, 38, 27, 34, 27, 29, 3.0, 2.0, stalk)
			_cut(img, 17, 38, 19, 28, 16, 20, 4.0, 2.6, stalk)
			_pod(img, 27.0, 25.0, 4.2, 5.0, _pulse(f + 4))
			_pod(img, 7.0, 23.0, 4.6, 5.4, _pulse(f + 2))
			_pod(img, 16.0, 12.0, 6.4, 8.0, g)
			_cut(img, 15, 38, 8, 35, 2, 38, 3.4, 0.8, leaf)
			_cut(img, 19, 38, 26, 34, 32, 38, 3.4, 0.8, leaf)
			_cut(img, 17, 38, 14, 33, 11, 31, 3.0, 0.8, leaf)
			_mud(img, 17.0, 39.0, 11.0, 2.6)
			_ink(img)
			if f == 3:
				BiomeKit.arc(img, Vector2(11, 17), Vector2(20, 24), f, VOLT_L, 3)
			return img
	# Vaina solitaria, grande, con garras que la sujetan
	var img0: Image = PixelBrush.canvas(30, 36)
	_cut(img0, 13, 32, 4, 22, 1, 27, 4.0, 0.8, leaf)
	_cut(img0, 17, 32, 26, 22, 29, 27, 4.0, 0.8, leaf)
	PixelBrush.rect(img0, 13, 25, 5, 8, stalk[1])
	PixelBrush.rect(img0, 13, 25, 1, 8, stalk[2])
	_pod(img0, 15.0, 17.5, 9.0, 10.0, g)
	_cut(img0, 12, 33, 6, 28, 2, 32, 3.4, 0.8, leaf)
	_cut(img0, 18, 33, 24, 28, 28, 32, 3.4, 0.8, leaf)
	_mud(img0, 15.0, 33.0, 10.0, 2.6)
	_ink(img0)
	if f == 3 or f == 4:
		BiomeKit.arc(img0, Vector2(8, 7), Vector2(2, 1), f, VOLT, 3)
		BiomeKit.arc(img0, Vector2(21, 7), Vector2(27, 2), f + 2, VOLT, 3)
	return img0


## Espira de cobre con el pulso que baja: `i` vueltas desde y.
static func _coil(img: Image, cx: int, y: int, w: int, turns: int, f: int, lean: float = 0.0) -> void:
	var brass: Array[Color] = PixelBrush.ramp(Color("#a8742c"))
	for i: int in range(turns):
		var x: int = cx - w / 2 + roundi(lean * float(i))
		var yy: int = y + i * 3
		var lit: bool = i % 6 == f or i % 6 == f - 1
		PixelBrush.rect(img, x, yy, w, 2, VOLT if lit else brass[1])
		PixelBrush.rect(img, x, yy, w, 1, VOLT_L if lit else brass[2])
		PixelBrush.rect(img, x + w - 2, yy, 2, 2, VOLT_D if lit else brass[0])
		if not lit:
			PixelBrush.px(img, x + 1, yy, brass[3])


## Peana de hierro con garras y pernos, apoyada en y.
static func _claw_base(img: Image, cx: int, y: int, iron: Array[Color]) -> void:
	for s: float in [-1.0, 1.0]:
		_cut(img, cx + s * 2.0, y - 9.0, cx + s * 7.0, y - 8.0, cx + s * 9.0, y, 3.6, 2.0, iron)
	BiomeKit.cyl(img, cx - 4, y - 10, 8, 10, iron)
	BiomeKit.band(img, cx - 5, y - 11, 10, iron)
	PixelBrush.rect(img, cx - 6, y - 2, 12, 3, iron[0])
	PixelBrush.rect(img, cx - 6, y - 2, 11, 1, iron[2])
	PixelBrush.rect(img, cx - 2, y - 7, 2, 2, iron[3])


static func _rod(v: int, f: int) -> Image:
	var iron: Array[Color] = PixelBrush.ramp(Color("#46525c"))
	var brass: Array[Color] = PixelBrush.ramp(Color("#b8862f"))
	var clay: Array[Color] = PixelBrush.ramp(Color("#5f7f80"))
	var root: Array[Color] = PixelBrush.ramp(Color("#4c4028"))
	match v:
		1:
			# Partido: la cabeza cuelga del cable y la rotura escupe
			var img: Image = PixelBrush.canvas(36, 40)
			_cut(img, 18, 8, 30, 4, 28, 20, 1.6, 1.6, PixelBrush.ramp(Color("#3a3430")))
			PixelBrush.line(img, Vector2(28, 20), Vector2(30, 30), iron[1], 3)
			PixelBrush.blob(img, 30.5, 32.0, 3.6, 3.6, brass)
			PixelBrush.line(img, Vector2(28, 34), Vector2(25, 37), iron[2])
			_claw_base(img, 17, 36, iron)
			PixelBrush.rect(img, 16, 8, 3, 18, iron[1])
			PixelBrush.rect(img, 16, 8, 1, 18, iron[2])
			PixelBrush.line(img, Vector2(15, 9), Vector2(14, 5), iron[2])
			PixelBrush.line(img, Vector2(18, 9), Vector2(20, 6), iron[3])
			_coil(img, 17, 12, 9, 4, f)
			PixelBrush.line(img, Vector2(22, 22), Vector2(25, 25), brass[2])
			_ink(img)
			PixelBrush.rect(img, 16, 5, 2, 2, VOLT_L)
			if f % 3 != 2:
				BiomeKit.arc(img, Vector2(17, 5), Vector2(24 + f, 12), f, VOLT_L, 4)
				BiomeKit.arc(img, Vector2(16, 6), Vector2(8, 11 + f), f + 2, VOLT, 4)
			return img
		2:
			# Tridente tomado por las raíces
			var img: Image = PixelBrush.canvas(34, 55)
			_claw_base(img, 17, 51, iron)
			PixelBrush.rect(img, 15, 12, 4, 30, iron[1])
			PixelBrush.rect(img, 15, 12, 1, 30, iron[2])
			for i: int in range(3):
				PixelBrush.blob(img, 17.0, 22.0 + float(i) * 5.0, 6.4 - float(i % 2), 2.6, clay)
			_cut(img, 17, 17, 6, 18, 7, 6, 3.0, 1.2, iron)
			_cut(img, 17, 17, 28, 18, 27, 6, 3.0, 1.2, iron)
			PixelBrush.blob(img, 17.0, 7.5, 3.6, 3.8, brass, 0.2)
			_cut(img, 9, 52, 7, 40, 20, 35, 3.6, 2.4, root)
			_cut(img, 25, 52, 28, 42, 14, 31, 3.4, 1.8, root)
			_cut(img, 20, 35, 26, 29, 13, 24, 2.4, 1.0, root)
			var moss: Array[Color] = PixelBrush.ramp(Color("#3f6238"))
			PixelBrush.blob(img, 12.0, 40.0, 4.0, 2.4, moss)
			PixelBrush.blob(img, 22.0, 34.0, 3.4, 2.0, moss)
			for i: int in range(4):
				PixelBrush.line(img, Vector2(10 + i * 4, 40 - i * 2), Vector2(10 + i * 4 + roundi(SWAY[f % 4]), 44 - i), moss[1 + i % 2])
			_mud(img, 17.0, 52.0, 11.0, 2.4)
			_ink(img)
			for i: int in range(3):
				PixelBrush.rect(img, 15, 24 + i * 5, 4, 1, VOLT if (f / 2) == i else VOLT_D)
			PixelBrush.rect(img, 7, 4, 1, 2, VOLT_L if f % 2 == 0 else VOLT)
			PixelBrush.rect(img, 27, 4, 1, 2, VOLT if f % 2 == 0 else VOLT_L)
			if f < 2:
				BiomeKit.arc(img, Vector2(8, 5), Vector2(15, 5), f, VOLT_L, 3)
			elif f == 3 or f == 4:
				BiomeKit.arc(img, Vector2(26, 5), Vector2(19, 5), f, VOLT_L, 3)
			return img
		3:
			# Muñón doble: dos aisladores que se pasan la chispa
			var img: Image = PixelBrush.canvas(30, 32)
			PixelBrush.rect(img, 3, 23, 24, 6, iron[0])
			PixelBrush.rect(img, 3, 23, 24, 2, iron[2])
			PixelBrush.rect(img, 4, 26, 2, 2, iron[3])
			PixelBrush.rect(img, 23, 26, 2, 2, iron[2])
			for p: Vector2i in [Vector2i(8, 8), Vector2i(22, 11)]:
				PixelBrush.rect(img, p.x - 1, p.y, 3, 24 - p.y, iron[1])
				for k: int in range((22 - p.y) / 4):
					PixelBrush.blob(img, float(p.x) + 0.5, float(p.y) + 4.5 + float(k) * 4.0, 5.0, 2.4, clay)
				PixelBrush.blob(img, float(p.x) + 0.5, float(p.y), 2.8, 2.8, brass, 0.2)
			_cut(img, 3, 29, 1, 22, 6, 18, 2.4, 1.0, root)
			_mud(img, 15.0, 29.0, 12.0, 2.4)
			_ink(img)
			if f != 5:
				BiomeKit.arc(img, Vector2(10, 7), Vector2(20, 9), f, VOLT_L if f % 2 == 0 else VOLT, 5)
				if f % 2 == 0:
					BiomeKit.arc(img, Vector2(10, 8), Vector2(20, 10), f + 3, VOLT, 5)
			return img
	# Pararrayos entero: garras, bobina y jaula de puntas
	var img0: Image = PixelBrush.canvas(28, 56)
	_claw_base(img0, 14, 52, iron)
	PixelBrush.rect(img0, 12, 12, 4, 30, iron[1])
	PixelBrush.rect(img0, 12, 12, 1, 30, iron[2])
	BiomeKit.band(img0, 9, 38, 10, iron)
	_coil(img0, 14, 19, 10, 6, f)
	BiomeKit.band(img0, 10, 15, 8, brass)
	for s: float in [-1.0, 1.0]:
		_cut(img0, 14.0 + s, 15, 14.0 + s * 9.0, 14, 14.0 + s * 6.0, 2, 2.6, 0.8, iron)
	PixelBrush.blob(img0, 14.0, 7.5, 3.4, 3.6, brass, 0.2)
	PixelBrush.rect(img0, 13, 11, 2, 4, brass[1])
	_mud(img0, 7.0, 53.0, 5.0, 2.0)
	_ink(img0)
	if f < 3:
		BiomeKit.arc(img0, Vector2(12, 6), Vector2(8, 2), f, VOLT_L, 3)
		BiomeKit.arc(img0, Vector2(17, 7), Vector2(24, 15), f + 1, VOLT, 4)
	elif f == 4:
		BiomeKit.arc(img0, Vector2(11, 7), Vector2(3, 16), f, VOLT, 4)
	return img0


static func _dynamo(v: int, f: int) -> Image:
	var shell: Array[Color] = PixelBrush.ramp(Color("#3f6a62"))
	var copper: Array[Color] = PixelBrush.ramp(Color("#a8662e"))
	var iron: Array[Color] = PixelBrush.ramp(Color("#3d4448"))
	var root: Array[Color] = PixelBrush.ramp(Color("#4c4028"))
	var img: Image = PixelBrush.canvas(56, 52)
	var c := Vector2(27, 24)
	# Bancada y patas
	PixelBrush.rect(img, 6, 39, 43, 9, iron[0])
	PixelBrush.rect(img, 6, 39, 43, 2, iron[2])
	for x: int in [9, 18, 34, 44]:
		PixelBrush.rect(img, x, 43, 2, 2, iron[3])
	if v == 0:
		# Bornes con aislador a los lados
		for x: int in [5, 45]:
			BiomeKit.cyl(img, x, 18, 6, 24, copper)
			for y: int in [22, 28, 34]:
				BiomeKit.band(img, x - 1, y, 8, iron)
			PixelBrush.blob(img, float(x) + 3.0, 16.0, 3.4, 3.4, copper, 0.2)
	PixelBrush.blob(img, c.x, c.y, 21.0, 20.0, shell)
	PixelBrush.blob(img, c.x, c.y, 17.4, 16.4, iron)
	PixelBrush.disc(img, c.x, c.y, 15.4, 14.4, Color("#0c1a1a"))
	# Bobinado del estátor alrededor del rotor
	for i: int in range(12):
		var a: Vector2 = Vector2.from_angle(TAU * float(i) / 12.0)
		var p: Vector2 = c + Vector2(a.x * 13.4, a.y * 12.4)
		var lit: bool = i % 6 == f
		PixelBrush.rect(img, roundi(p.x) - 1, roundi(p.y) - 1, 3, 3, VOLT if lit else copper[0 if a.y > 0.0 else 1])
		PixelBrush.px(img, roundi(p.x) - 1, roundi(p.y) - 1, VOLT_L if lit else copper[2])
	for i: int in range(6):
		if v == 1 and i == 2:
			continue # le falta un aspa
		var a: Vector2 = Vector2.from_angle(TAU * (float(i) + float(f) / 6.0) / 6.0)
		_cut(img, c.x, c.y, c.x + a.x * 6.0 - a.y * 3.0, c.y + a.y * 5.6 + a.x * 3.0, c.x + a.x * 10.0, c.y + a.y * 9.4, 2.4, 3.4, copper)
	PixelBrush.blob(img, c.x, c.y, 4.6, 4.4, copper, 0.2)
	PixelBrush.disc(img, c.x, c.y, 2.2, 2.0, VOLT_L if f % 2 == 0 else VOLT)
	for i: int in range(10):
		var a: Vector2 = Vector2.from_angle(TAU * (float(i) + 0.5) / 10.0)
		PixelBrush.rect(img, roundi(c.x + a.x * 19.0), roundi(c.y + a.y * 18.0), 2, 2, shell[3] if a.y < 0.3 else shell[0])
	if v == 1:
		# La carcasa rajada, sujeta ya solo por las raíces
		for i: int in range(9):
			PixelBrush.rect(img, 36 + i, 4 + i, 7 - i / 2, 1, Color.TRANSPARENT)
		PixelBrush.line(img, Vector2(37, 9), Vector2(41, 16), Color("#0c1a1a"), 2)
		_cut(img, 4, 48, -2, 22, 20, 5, 5.0, 2.0, root)
		_cut(img, 14, 8, 24, 0, 34, 7, 3.0, 1.4, root)
		_cut(img, 51, 48, 56, 32, 42, 24, 5.0, 1.8, root)
		_cut(img, 14, 48, 12, 40, 5, 34, 3.6, 1.4, root)
		PixelBrush.blob(img, 13.0, 9.0, 6.0, 3.2, PixelBrush.ramp(Color("#3f6238")))
		PixelBrush.blob(img, 46.0, 30.0, 4.4, 2.6, PixelBrush.ramp(Color("#3f6238")))
		for i: int in range(4):
			PixelBrush.line(img, Vector2(9 + i * 3, 11), Vector2(9 + i * 3 + roundi(SWAY[f % 4]), 15 + (i * 5) % 4), Color("#5a7a40"))
	else:
		BiomeKit.band(img, 21, 3, 13, copper)
		PixelBrush.rect(img, 24, 0, 7, 3, iron[1])
		PixelBrush.rect(img, 24, 0, 7, 1, iron[2])
		_cut(img, 31, 1, 44, -1, 48, 13, 1.8, 1.8, PixelBrush.ramp(Color("#3a3430")))
	_mud(img, 12.0, 48.0, 11.0, 3.0)
	_mud(img, 42.0, 48.5, 11.0, 2.8)
	_cut(img, 5, 48, 2, 40, 4, 34, 2.8, 0.8, PixelBrush.ramp(Color("#4f7038")))
	_cut(img, 7, 48, 8, 42, 11, 38, 2.6, 0.8, PixelBrush.ramp(Color("#4f7038")))
	_cut(img, 50, 48, 52, 42, 54, 38, 2.6, 0.8, PixelBrush.ramp(Color("#4f7038")))
	_ink(img)
	if f % 3 != 2:
		if v == 0:
			BiomeKit.arc(img, Vector2(8, 13), Vector2(17, 6), f, VOLT_L, 4)
			BiomeKit.arc(img, Vector2(48, 13), Vector2(40, 8), f + 3, VOLT, 4)
		else:
			BiomeKit.arc(img, Vector2(39, 11), Vector2(49, 8 + f), f, VOLT_L, 4)
	return img


# --- Osario Mecánico ----------------------------------------------------------

const GLOW: Color = Color("#ffb347")
const GLOW_L: Color = Color("#fff0b8")
const GLOW_D: Color = Color("#a4561c")

const SKULL: Array[String] = [
	"...23322...",
	".233333221.",
	"23333222211",
	"23332222110",
	"2k22222211k",
	"1kkk222kkk0",
	"01khk2khk10",
	".022k1k210.",
	"..12kkk10..",
	"..2121210..",
	"..k1k1k1k..",
	"...21210...",
]
const BEAST: Array[String] = [
	"..2333221..",
	".233332211.",
	"k233322211k",
	"kkh33222hkk",
	".kkh322hkk.",
	"..1332210..",
	"...23221...",
	"...23221...",
	"...3k2k1...",
	"...12210...",
	"...k1k1k...",
]


## Hueso largo con sus dos cabezas.
static func _femur(img: Image, a: Vector2, b: Vector2, w: float, r: Array[Color]) -> void:
	_taper(img, a, b, w, w, r)
	var side: Vector2 = Vector2(-(b - a).y, (b - a).x).normalized() * w * 0.5
	for p: Vector2 in [a, b]:
		PixelBrush.blob(img, p.x + side.x, p.y + side.y, w * 0.66, w * 0.66, r)
		PixelBrush.blob(img, p.x - side.x, p.y - side.y, w * 0.66, w * 0.66, r)


static func _dust(img: Image, cx: float, cy: float, rx: float, ry: float) -> void:
	PixelBrush.blob(img, cx, cy, rx, ry, PixelBrush.ramp(Color("#5e5344")))
	PixelBrush.rect(img, roundi(cx - rx * 0.5), roundi(cy - ry * 0.5), roundi(rx * 0.6), 1, Color("#92836a"))


static func _skull_lantern(v: int, f: int) -> Image:
	var bone: Array[Color] = PixelBrush.ramp(Color("#c8b98e"))
	var old: Array[Color] = PixelBrush.ramp(Color("#a08f68"))
	var iron: Array[Color] = PixelBrush.ramp(Color("#4a4640"))
	var brass: Array[Color] = PixelBrush.ramp(Color("#94692a"))
	var hot: Color = [GLOW, GLOW_L, GLOW, Color("#ff9a3c")][f]
	match v:
		1:
			# Tótem de tres cráneos ensartados
			var img: Image = PixelBrush.canvas(26, 44)
			_femur(img, Vector2(4, 40), Vector2(21, 36), 2.6, old)
			_femur(img, Vector2(21, 40), Vector2(5, 36), 2.6, bone)
			_stamp(img, 7, 25, SKULL, old, GLOW_D)
			_stamp(img, 9, 15, SKULL, old, GLOW_D.lerp(hot, 0.4))
			_stamp(img, 8, 5, SKULL, bone, hot)
			BiomeKit.band(img, 9, 4, 9, iron)
			PixelBrush.line(img, Vector2(6, 24), Vector2(3, 19), iron[2], 2)
			PixelBrush.line(img, Vector2(20, 14), Vector2(23, 9), iron[1], 2)
			_dust(img, 13.0, 41.0, 9.0, 2.2)
			_ink(img)
			return img
		2:
			# Trípode de fémures con medio cráneo por cuenco
			var img: Image = PixelBrush.canvas(28, 44)
			_femur(img, Vector2(15, 37), Vector2(14, 20), 2.8, old)
			_femur(img, Vector2(5, 40), Vector2(18, 18), 3.0, bone)
			_femur(img, Vector2(23, 40), Vector2(10, 18), 3.0, old)
			BiomeKit.band(img, 9, 24, 10, iron)
			PixelBrush.line(img, Vector2(19, 25), Vector2(21, 31), iron[2])
			for y: int in range(10, 20):
				var hw: int = [9, 9, 9, 9, 8, 8, 7, 6, 5, 3][y - 10]
				PixelBrush.rect(img, 14 - hw, y, hw * 2, 1, bone[1])
				PixelBrush.rect(img, 14 - hw, y, hw / 2, 1, bone[2])
				PixelBrush.rect(img, 14 + hw / 2, y, hw - hw / 2, 1, bone[0])
			PixelBrush.rect(img, 5, 9, 18, 1, bone[3])
			for x: int in [7, 12, 18]:
				PixelBrush.rect(img, x, 8, 3, 1, bone[2])
			PixelBrush.rect(img, 7, 10, 14, 1, GLOW_D)
			PixelBrush.line(img, Vector2(17, 11), Vector2(15, 14), hot)
			PixelBrush.line(img, Vector2(15, 14), Vector2(17, 17), GLOW_D)
			_ink(img)
			return img
		3:
			# Cráneo roto en una pica, con la cera chorreando
			var img: Image = PixelBrush.canvas(28, 48)
			PixelBrush.line(img, Vector2(12, 44), Vector2(14, 14), iron[1], 3)
			PixelBrush.line(img, Vector2(11, 44), Vector2(13, 14), iron[2])
			for s: Array in [[6, 45, 5, 34, 2.4], [20, 45, 23, 36, 2.6], [9, 45, 9, 37, 2.0]]:
				_cut(img, s[0], s[1], s[2], 40, s[2], s[3], s[4], 0.8, bone)
			_stamp(img, 8, 8, SKULL, bone, hot)
			img.fill_rect(Rect2i(15, 7, 5, 3), Color.TRANSPARENT)
			img.fill_rect(Rect2i(17, 10, 3, 2), Color.TRANSPARENT)
			PixelBrush.line(img, Vector2(15, 10), Vector2(16, 13), Color("#1a100c"))
			var wax: Array[Color] = PixelBrush.ramp(Color("#d8b070"))
			for w: Vector3i in [Vector3i(9, 9, 5), Vector3i(12, 7, 4), Vector3i(10, 20, 6), Vector3i(14, 20, 9), Vector3i(16, 20, 4)]:
				PixelBrush.rect(img, w.x, w.y, 2, w.z, wax[1])
				PixelBrush.rect(img, w.x, w.y, 1, w.z, wax[3])
			_cut(img, 13, 28, 20, 24, 22, 18, 2.4, 1.2, iron)
			_dust(img, 13.0, 45.0, 9.0, 2.2)
			_ink(img)
			return img
	# Testuz con cuernos sobre un asta de hueso y hierro
	var img0: Image = PixelBrush.canvas(30, 52)
	_femur(img0, Vector2(15, 45), Vector2(15, 24), 3.4, old)
	for y: int in [26, 33, 40]:
		BiomeKit.band(img0, 12, y, 7, brass)
	_cut(img0, 13, 46, 7, 42, 4, 48, 3.0, 1.4, iron)
	_cut(img0, 17, 46, 23, 42, 26, 48, 3.0, 1.4, iron)
	_cut(img0, 11, 14, 2, 14, 2, 3, 4.0, 0.8, old)
	_cut(img0, 19, 14, 28, 14, 28, 3, 4.0, 0.8, old)
	_stamp(img0, 10, 10, BEAST, bone, hot)
	BiomeKit.band(img0, 11, 8, 9, iron)
	PixelBrush.line(img0, Vector2(11, 21), Vector2(9, 28), iron[2])
	PixelBrush.rect(img0, 8, 29, 3, 3, brass[2])
	_dust(img0, 15.0, 48.5, 8.0, 2.2)
	_ink(img0)
	return img0


## Vértebra en `c`, con la columna yendo hacia `dir`: cuerpo, apófisis y cojinete debajo.
static func _vertebra(img: Image, c: Vector2, dir: Vector2, w: float, r: Array[Color], pad: Color) -> void:
	var side: Vector2 = Vector2(-dir.y, dir.x)
	if side.x > 0.0:
		side = -side
	PixelBrush.line(img, c - dir * 2.6 - side * w * 0.36, c - dir * 2.6 + side * w * 0.36, pad, 2)
	_taper(img, c + side * w * 0.3, c + side * w * 1.05 - dir * 1.5, 3.0, 1.0, r)
	_taper(img, c - side * w * 0.3, c - side * w * 1.05 - dir * 1.5, 3.0, 1.0, [r[0], r[0], r[1], r[2]] as Array[Color])
	_taper(img, c - dir * 1.4, c + dir * 1.8, w, w * 0.86, r)


static func _spine(v: int, f: int) -> Image:
	var bone: Array[Color] = PixelBrush.ramp(Color("#c4b588"))
	var brass: Array[Color] = PixelBrush.ramp(Color("#94692a"))
	var iron: Array[Color] = PixelBrush.ramp(Color("#4a4640"))
	var img: Image
	match v:
		1:
			# Partida: el tramo de arriba yace al lado
			img = PixelBrush.canvas(36, 36)
			_cut(img, 24, 29, 34, 28, 33, 21, 2.6, 1.0, bone)
			for i: int in range(3):
				_vertebra(img, Vector2(24.0 + float(i) * 4.0, 30.0 - float(i) * 0.8), Vector2(1, -0.2).normalized(), 5.6, bone, brass[0])
			for i: int in range(4):
				_vertebra(img, Vector2(14.0 - float(i % 2), 27.0 - float(i) * 5.4), Vector2(-0.1, -1).normalized(), 8.0 - float(i) * 0.5, bone, GLOW_L if (3 - i) == f else brass[0])
			_cut(img, 12, 9, 12, 5, 16, 1, 3.0, 1.6, iron)
			PixelBrush.rect(img, 9, 8, 4, 2, bone[0])
			if f == 4 or f == 5:
				PixelBrush.px(img, 14 + f, 2, GLOW_L)
		2:
			# Cola de escorpión: se dobla y acaba en un aguijón de latón
			img = PixelBrush.canvas(40, 52)
			var a := Vector2(17, 45)
			var c := Vector2(3, 2)
			var b := Vector2(27, 9)
			for i: int in range(9):
				var t: float = float(i) / 8.0
				var p: Vector2 = a.lerp(c, t).lerp(c.lerp(b, t), t)
				var d: Vector2 = (c - a).lerp(b - c, t).normalized()
				_vertebra(img, p, d, 8.4 - t * 3.4, bone, GLOW_L if (8 - i) % 6 == f else brass[0])
			PixelBrush.blob(img, 29.5, 11.0, 4.2, 4.0, brass, 0.1)
			_cut(img, 30, 11, 38, 13, 33, 25, 4.6, 0.8, iron)
			PixelBrush.rect(img, 29, 10, 2, 2, GLOW_L if f < 2 else GLOW)
			if f >= 3:
				PixelBrush.rect(img, 32, 24 + (f - 3) * 5, 1, 2, GLOW)
		3:
			# Entablillada: aros, varillas y un piñón que la mantienen en pie
			img = PixelBrush.canvas(32, 58)
			PixelBrush.line(img, Vector2(6, 52), Vector2(8, 8), brass[2])
			PixelBrush.line(img, Vector2(7, 52), Vector2(9, 8), brass[0])
			for i: int in range(8):
				_vertebra(img, Vector2(15.0 + sin(float(i) * 1.1) * 1.4, 48.0 - float(i) * 5.4), Vector2.UP, 7.6 - float(i) * 0.25, bone, GLOW_L if (7 - i) % 6 == f else brass[0])
			PixelBrush.line(img, Vector2(24, 52), Vector2(22, 8), iron[2])
			PixelBrush.line(img, Vector2(25, 52), Vector2(23, 8), iron[0])
			for y: int in [12, 29, 44]:
				BiomeKit.band(img, 5, y, 21, brass)
				PixelBrush.rect(img, 14, y, 3, 2, iron[3])
			_cog(img, Vector2(25, 24), 6.0, 8, TAU / 8.0 * float(f) / 6.0, 1.0, 0.0, brass, iron, GLOW)
			_cut(img, 15, 7, 12, 3, 16, 0, 3.4, 0.8, bone)
		_:
			# En pie, con las costillas bajas aún puestas
			img = PixelBrush.canvas(34, 60)
			for i: int in range(3):
				var y: float = 40.0 - float(i) * 8.0
				_cut(img, 14, y, 0.0 + float(i), y + 1.0, 5.0 + float(i), y + 11.0 - float(i), 3.2, 1.0, bone)
				_cut(img, 20, y, 34.0 - float(i), y + 1.0, 29.0 - float(i), y + 11.0 - float(i), 3.0, 1.0, [bone[0], bone[0], bone[1], bone[2]] as Array[Color])
			for i: int in range(9):
				_vertebra(img, Vector2(17.0 + sin(float(i) * 0.75) * 2.2, 50.0 - float(i) * 5.2), Vector2.UP, 8.6 - float(i) * 0.4, bone, GLOW_L if (8 - i) % 6 == f else brass[0])
			_cut(img, 17, 6, 16, 2, 19, 0, 3.0, 0.8, brass)
	var ground: float = float(img.get_height()) - 4.0
	var cx: float = 14.0 if v == 1 else (17.0 if v != 3 else 15.5)
	PixelBrush.rect(img, roundi(cx) - 7, roundi(ground) - 4, 14, 4, brass[0])
	PixelBrush.rect(img, roundi(cx) - 8, roundi(ground) - 5, 16, 2, brass[2])
	for x: int in [-6, 0, 5]:
		PixelBrush.px(img, roundi(cx) + x, roundi(ground) - 2, brass[3])
	_dust(img, cx, ground + 1.0, 10.0, 2.2)
	_ink(img)
	return img


## Rueda dentada con radios. `gap` (radianes) es la cuña que le falta, medida desde la derecha hacia abajo.
static func _cog(img: Image, c: Vector2, r: float, teeth: int, turn: float, squash: float, gap: float, body: Array[Color], rim: Array[Color], hub: Color) -> void:
	var n: int = ceili(r)
	for y: int in range(-ceili(r * squash), ceili(r * squash) + 1):
		for x: int in range(-n, n + 1):
			var q: Vector2 = Vector2(float(x), float(y) / squash)
			var d: float = q.length() / r
			if d > 1.0:
				continue
			var ang: float = q.angle() + PI
			if gap > 0.0 and d > 0.28 and fposmod(ang - PI, TAU) < gap - 0.3 * absf(d - 0.7):
				continue
			var lit: float = (-float(x) - float(y) * 1.4) / r
			var k: int = 3 if lit > 1.2 else (2 if lit > 0.3 else (1 if lit > -0.8 else 0))
			var col: Color
			if d <= 0.13:
				col = hub
			elif d <= 0.27:
				col = rim[k]
			elif d <= 0.32:
				col = rim[0]
			elif d <= 0.66:
				var sp: float = absf(fposmod((ang + turn) * 5.0 / TAU, 1.0) - 0.5)
				if sp > 0.10 + 0.13 * d:
					continue
				col = body[k]
			elif d <= 0.71:
				col = rim[0]
			elif d <= 0.86:
				col = rim[k]
				if d > 0.75 and d < 0.82 and fposmod((ang + turn) * 10.0 / TAU, 1.0) < 0.2:
					col = rim[3]
			elif fposmod((ang + turn) * float(teeth) / TAU, 1.0) < 0.54:
				col = rim[k if d < 0.95 else maxi(0, k - 1)]
			else:
				continue
			PixelBrush.px(img, roundi(c.x) + x, roundi(c.y) + y, col)


static func _bone_gear(v: int, f: int) -> Image:
	var bone: Array[Color] = PixelBrush.ramp(Color("#c4b588"))
	var brass: Array[Color] = PixelBrush.ramp(Color("#94692a"))
	var iron: Array[Color] = PixelBrush.ramp(Color("#5a5348"))
	var hub: Color = GLOW if f % 3 != 0 else GLOW_L
	var thick := Color("#3a2616")
	var step: float = TAU / 12.0 * float(f) / 6.0
	var img: Image
	match v:
		1:
			# Partida: le falta una cuña y ya solo tiembla
			img = PixelBrush.canvas(46, 42)
			_cog(img, Vector2(20, 19), 18.0, 12, 0.35 + (0.05 if f % 2 == 1 else 0.0), 1.0, 1.25, bone, brass, GLOW_D if f % 3 != 0 else GLOW)
			PixelBrush.line(img, Vector2(6, 12), Vector2(11, 16), thick)
			PixelBrush.line(img, Vector2(11, 16), Vector2(10, 21), thick)
			img.fill_rect(Rect2i(0, 34, 46, 8), Color.TRANSPARENT)
			img = _extrude(img, 2, 1, thick)
			# El trozo que saltó, con sus dientes
			_cut(img, 30, 37, 37, 29, 44, 34, 5.0, 4.0, brass)
			for p: Vector2 in [Vector2(33, 30), Vector2(38, 28), Vector2(42, 31)]:
				PixelBrush.rect(img, roundi(p.x), roundi(p.y), 3, 3, brass[2])
			_dust(img, 21.0, 36.0, 18.0, 3.6)
			_femur(img, Vector2(7, 37), Vector2(17, 38), 2.4, bone)
		2:
			# Dos ruedas engranadas en un caballete de fémures
			img = PixelBrush.canvas(46, 48)
			_femur(img, Vector2(8, 43), Vector2(17, 14), 3.0, bone)
			_femur(img, Vector2(28, 43), Vector2(20, 14), 3.0, bone)
			var wheels: Image = PixelBrush.canvas(46, 48)
			_cog(wheels, Vector2(18, 16), 15.0, 12, step, 1.0, 0.0, bone, brass, hub)
			_cog(wheels, Vector2(34, 32), 9.4, 8, -TAU / 8.0 * float(f) / 6.0 + 0.2, 1.0, 0.0, brass, iron, GLOW)
			wheels = _extrude(wheels, 2, 1, thick)
			img.blend_rect(wheels, Rect2i(0, 0, 46, 48), Vector2i.ZERO)
			_dust(img, 22.0, 43.5, 19.0, 3.2)
			PixelBrush.blob(img, 9.0, 42.0, 3.6, 3.0, bone)
		3:
			# Tumbada sobre un montón de huesos, con el eje al aire
			img = PixelBrush.canvas(48, 38)
			for b: Array in [[4, 32, 20, 25], [44, 32, 26, 25], [12, 34, 32, 28], [38, 34, 18, 28]]:
				_femur(img, Vector2(b[0], b[1]), Vector2(b[2], b[3]), 3.0, bone)
			var disc: Image = PixelBrush.canvas(48, 38)
			_cog(disc, Vector2(24, 17), 20.0, 14, TAU / 14.0 * float(f) / 6.0, 0.52, 0.0, bone, brass, hub)
			disc = _extrude(disc, 0, 4, thick)
			img.blend_rect(disc, Rect2i(0, 0, 48, 38), Vector2i.ZERO)
			BiomeKit.cyl(img, 22, 5, 5, 12, iron)
			PixelBrush.blob(img, 24.5, 5.0, 3.6, 2.4, brass, 0.2)
			PixelBrush.rect(img, 22, 14, 5, 1, hub)
			_dust(img, 24.0, 34.0, 16.0, 2.6)
			_stamp(img, 34, 25, SKULL, bone, GLOW_D)
		_:
			# Grande y medio enterrada
			img = PixelBrush.canvas(46, 44)
			_cog(img, Vector2(22, 20), 20.0, 14, TAU / 14.0 * float(f) / 6.0, 1.0, 0.0, bone, brass, hub)
			img.fill_rect(Rect2i(0, 35, 46, 9), Color.TRANSPARENT)
			img = _extrude(img, 2, 1, thick)
			_dust(img, 23.0, 38.0, 20.0, 4.0)
			_cut(img, 4, 40, 3, 32, 8, 27, 2.6, 0.8, bone)
			_cut(img, 9, 40, 9, 34, 13, 30, 2.4, 0.8, bone)
			_femur(img, Vector2(30, 40), Vector2(41, 37), 2.6, bone)
	_ink(img)
	return img


## Corazón de latón: caldera remachada con válvulas y la brasa que late.
static func _heart(img: Image, cx: float, cy: float, g: float) -> void:
	var brass: Array[Color] = PixelBrush.ramp(Color("#94692a"))
	_cut(img, cx - 2.0, cy - 4.0, cx - 5.0, cy - 9.0, cx - 1.0, cy - 13.0, 3.0, 2.4, brass)
	_cut(img, cx + 3.0, cy - 4.0, cx + 8.0, cy - 8.0, cx + 6.0, cy - 13.0, 2.6, 2.0, brass)
	PixelBrush.blob(img, cx, cy, 6.6 + g, 7.4 + g, brass)
	_slit(img, cx, cy + 0.5, 2.6 + g * 1.4, 5.0 + g, -1.0, [GLOW_D, GLOW, GLOW_L])
	for p: Vector2 in [Vector2(-5, -2), Vector2(-4, 4), Vector2(5, 1)]:
		PixelBrush.px(img, roundi(cx + p.x), roundi(cy + p.y), brass[3])


static func _ribcage(v: int, f: int) -> Image:
	var bone: Array[Color] = PixelBrush.ramp(Color("#c4b588"))
	var far: Array[Color] = PixelBrush.ramp(Color("#8a7a58"))
	var brass: Array[Color] = PixelBrush.ramp(Color("#94692a"))
	var iron: Array[Color] = PixelBrush.ramp(Color("#4a4640"))
	var g: float = _pulse(f)
	var img: Image
	match v:
		1:
			# Costillar de bestia, como el casco de un barco varado
			img = PixelBrush.canvas(62, 54)
			for i: int in range(5):
				var x: float = 12.0 + float(i) * 9.0
				_cut(img, x, 47, x - 8.0, 26, x + 7.0, 10.0 + absf(float(i) - 1.5) * 3.0, 3.6, 1.0, far)
			_heart(img, 29.0, 34.0, g)
			for i: int in range(6):
				var x: float = 6.0 + float(i) * 9.0
				var h: float = 5.0 + absf(float(i) - 2.0) * 4.0
				if i == 4:
					h = 27.0 # partida
				_cut(img, x, 50, x - 6.0, 24, x + 9.0, h, 5.0, 1.0 if i != 4 else 3.4, bone)
			for i: int in range(10):
				PixelBrush.blob(img, 5.0 + float(i) * 5.6, 49.0, 3.4, 3.0, bone)
				PixelBrush.rect(img, 7 + roundi(float(i) * 5.6), 47, 1, 4, brass[1])
			_dust(img, 14.0, 52.0, 13.0, 2.0)
			_dust(img, 46.0, 52.0, 14.0, 2.0)
		2:
			# Reventado de un lado, con el corazón encadenado
			img = PixelBrush.canvas(56, 54)
			for i: int in range(4):
				var y: float = 9.0 + float(i) * 8.0
				_cut(img, 26, y, 2.0 + float(i), y - 1.0, 9.0 + float(i) * 1.6, y + 15.0, 4.4, 1.2, bone)
			for i: int in range(4):
				var y: float = 9.0 + float(i) * 8.0
				var cut_x: float = [44.0, 38.0, 41.0, 48.0][i]
				_cut(img, 30, y, 36, y - 2.0, cut_x, y + 2.0, 4.2, 3.0, bone)
			for i: int in range(8):
				_vertebra(img, Vector2(28, 7 + i * 5), Vector2.UP, 6.4, bone, brass[1])
			_heart(img, 29.0, 32.0, g)
			for s: Array in [[13, 24, 23, 30], [47, 27, 35, 31], [15, 44, 25, 37], [44, 48, 33, 37]]:
				var a := Vector2(s[0], s[1])
				var b := Vector2(s[2], s[3])
				for k: int in range(6):
					var q: Vector2 = a.lerp(b, float(k) / 5.0)
					PixelBrush.rect(img, roundi(q.x), roundi(q.y), 2, 2, iron[3 if k % 2 == 0 else 1])
			_femur(img, Vector2(38, 50), Vector2(51, 47), 2.8, bone)
			_cut(img, 46, 50, 54, 46, 52, 38, 3.0, 1.0, bone)
			_dust(img, 28.0, 51.0, 20.0, 2.4)
		_:
			# Entero y enorme: jaula de costillas con la caldera dentro
			img = PixelBrush.canvas(60, 58)
			PixelBrush.disc(img, 30.0, 32.0, 17.0, 19.0, Color("#1c120d"))
			for i: int in range(5):
				var y: float = 8.0 + float(i) * 7.6
				var reach: float = [22.0, 28.0, 30.0, 28.0, 23.0][i]
				for s: float in [-1.0, 1.0]:
					_cut(img, 30.0 + s * 3.0, y, 30.0 + s * reach * 0.95, y - 5.0, 30.0 + s * reach * 0.84, y + 9.0, 3.6, 3.2, far)
			_heart(img, 30.0, 32.0, g)
			for i: int in range(5):
				var y: float = 8.0 + float(i) * 7.6
				var reach: float = [22.0, 28.0, 30.0, 28.0, 23.0][i]
				_cut(img, 30.0 - reach * 0.84, y + 7.0, 30.0 - reach * 0.86, y + 15.0, 24.0 - float(i) * 0.6, y + 14.0, 4.0, 1.2, bone)
				_cut(img, 30.0 + reach * 0.84, y + 7.0, 30.0 + reach * 0.86, y + 15.0, 36.0 + float(i) * 0.6, y + 14.0, 4.0, 1.2, bone)
			for i: int in range(3):
				_vertebra(img, Vector2(30, 14 - i * 5), Vector2.UP, 7.0, bone, brass[1])
			BiomeKit.band(img, 25, 16, 11, brass)
			_dust(img, 30.0, 54.0, 20.0, 2.8)
	_ink(img)
	return img


## Camisa de latón con aros, remaches y ventanilla de presión.
static func _sleeve(img: Image, x: int, y: int, w: int, h: int, hot: bool) -> void:
	var brass: Array[Color] = PixelBrush.ramp(Color("#94692a"))
	var iron: Array[Color] = PixelBrush.ramp(Color("#4a4640"))
	BiomeKit.cyl(img, x, y, w, h, brass)
	for k: int in range(3):
		var yy: int = y + k * (h - 2) / 2
		BiomeKit.band(img, x - 1, yy, w + 2, iron)
		PixelBrush.px(img, x + 1, yy, iron[3])
		PixelBrush.px(img, x + w - 4, yy, iron[2])
	PixelBrush.rect(img, x + w / 2 - 2, y + h / 4 + 1, 4, 3, Color("#1a100c"))
	PixelBrush.rect(img, x + w / 2 - 1, y + h / 4 + 1, 2, 3, GLOW_L if hot else GLOW_D)


static func _piston(v: int, f: int) -> Image:
	var bone: Array[Color] = PixelBrush.ramp(Color("#c4b588"))
	var iron: Array[Color] = PixelBrush.ramp(Color("#4a4640"))
	var lift: int = [0, 4, 8, 11, 7, 3][f]
	var puff := Color(0.86, 0.82, 0.72, 0.55)
	var img: Image
	match v:
		1:
			# Pareja que sube a destiempo, unida por un balancín
			img = PixelBrush.canvas(38, 48)
			var other: int = 11 - lift
			_femur(img, Vector2(10, 32), Vector2(10, 20 - lift), 4.0, bone)
			_femur(img, Vector2(27, 32), Vector2(27, 20 - other), 4.0, bone)
			PixelBrush.line(img, Vector2(10, 17 - lift), Vector2(27, 17 - other), iron[1], 3)
			PixelBrush.line(img, Vector2(10, 16 - lift), Vector2(27, 16 - other), iron[3])
			PixelBrush.blob(img, 18.5, 11.5, 2.8, 2.8, PixelBrush.ramp(Color("#94692a")), 0.2)
			_sleeve(img, 5, 26, 11, 18, lift > 6)
			_sleeve(img, 22, 26, 11, 18, other > 6)
			_cut(img, 15, 38, 19, 42, 22, 38, 2.4, 2.4, iron)
			_dust(img, 19.0, 45.0, 17.0, 2.4)
		2:
			# Atascado y torcido: el vástago partido y la junta soplando
			img = PixelBrush.canvas(34, 42)
			var j: float = 1.0 if f % 2 == 1 else 0.0
			_femur(img, Vector2(15, 24), Vector2(22.0 + j, 8), 4.0, bone)
			img.fill_rect(Rect2i(24, 3, 8, 6), Color.TRANSPARENT)
			PixelBrush.line(img, Vector2(20, 13), Vector2(23, 15), Color("#1a100c"))
			for i: int in range(17):
				var x: int = 7 + (17 - i) / 5
				PixelBrush.rect(img, x, 21 + i, 13, 1, Color("#94692a"))
			var brass: Array[Color] = PixelBrush.ramp(Color("#94692a"))
			for i: int in range(17):
				var x: int = 7 + (17 - i) / 5
				PixelBrush.rect(img, x, 21 + i, 3, 1, brass[2])
				PixelBrush.rect(img, x + 9, 21 + i, 4, 1, brass[0])
				if i % 8 == 0:
					BiomeKit.band(img, x - 1, 21 + i, 15, iron)
			PixelBrush.rect(img, 13, 25, 3, 3, GLOW_L if f == 3 else GLOW_D)
			_cut(img, 20, 34, 28, 32, 29, 38, 2.4, 2.0, iron)
			_femur(img, Vector2(23, 39), Vector2(31, 37), 2.6, bone)
			_dust(img, 15.0, 39.0, 13.0, 2.2)
		_:
			# Fémur de coloso en camisa alta, con guías de hierro
			img = PixelBrush.canvas(28, 54)
			_femur(img, Vector2(14, 34), Vector2(14, 16 - lift), 5.0, bone)
			for x: int in [4, 22]:
				PixelBrush.rect(img, x, 10, 2, 38, iron[1])
				PixelBrush.rect(img, x, 10, 1, 38, iron[2])
				PixelBrush.rect(img, x - 1, 9, 4, 2, iron[3])
			BiomeKit.band(img, 5, 21 - lift, 18, iron)
			_sleeve(img, 7, 30, 14, 19, lift > 6)
			PixelBrush.rect(img, 3, 47, 22, 3, iron[0])
			PixelBrush.rect(img, 3, 47, 22, 1, iron[2])
			_dust(img, 14.0, 51.0, 12.0, 2.2)
	_ink(img)
	if v == 2:
		for i: int in range(3):
			var t: float = fposmod(float(f) / 6.0 + float(i) / 3.0, 1.0)
			PixelBrush.disc(img, 8.0 - t * 5.0, 21.0 - t * 14.0, 1.6 + t * 1.6, 1.4 + t * 1.2, puff)
	elif f == 4 or f == 5:
		var side: float = float(f - 4) * 2.0
		var y: float = 29.0 if v == 0 else 25.0
		PixelBrush.disc(img, 4.0 - side * 0.5, y - side, 2.0, 1.6, puff)
		PixelBrush.disc(img, float(img.get_width()) - 4.0 + side * 0.5, y - side, 2.0, 1.6, puff)
	return img


# --- Vías Anegadas ------------------------------------------------------------

const SIGNAL: Color = Color("#6fc2a8")
const SIGNAL_L: Color = Color("#e0fff4")


static func _steel() -> Array[Color]:
	return PixelBrush.ramp(Color("#56626a"))


static func _rust() -> Array[Color]:
	return PixelBrush.ramp(Color("#7a4628"))


static func _wood() -> Array[Color]:
	return PixelBrush.ramp(Color("#4c3a2a"))


## Raíl curvo: alma oxidada y cabeza de acero gastada, con bridas.
static func _rail(img: Image, a: Vector2, c: Vector2, b: Vector2, w: float) -> void:
	_blade(img, a, c, b, w, w * 0.9, _rust())
	var st: Array[Color] = _steel()
	_blade(img, a + Vector2(-1, -1), c + Vector2(-1, -1), b + Vector2(-1, -1), w * 0.55, w * 0.5, [st[1], st[2], st[2], st[3]] as Array[Color])


## Traviesa vista de canto, astillada en la punta.
static func _tie(img: Image, a: Vector2, b: Vector2, w: float) -> void:
	var wood: Array[Color] = _wood()
	_taper(img, a, b, w, w, wood)
	PixelBrush.line(img, a.lerp(b, 0.15), a.lerp(b, 0.7), wood[0])
	PixelBrush.px(img, roundi(b.x), roundi(b.y), wood[3])


static func _weed(img: Image, x: float, y: float, length: float, s: float) -> void:
	_cut(img, x, y, x + 1.0, y + length * 0.5, x + s, y + length, 2.2, 0.8, PixelBrush.ramp(Color("#35593c")))


static func _silt(img: Image, cx: float, cy: float, rx: float, ry: float) -> void:
	PixelBrush.blob(img, cx, cy, rx, ry, PixelBrush.ramp(Color("#36382e")))
	PixelBrush.rect(img, roundi(cx - rx * 0.6), roundi(cy - ry * 0.4), roundi(rx * 0.5), 1, Color("#5d6048"))


static func _twisted_rail(v: int, f: int) -> Image:
	var s: float = SWAY[f]
	var steel: Array[Color] = _steel()
	var img: Image
	match v:
		1:
			# Rizo: un solo raíl enroscado sobre sí mismo
			img = PixelBrush.canvas(40, 44)
			_tie(img, Vector2(4, 40), Vector2(28, 36), 4.0)
			_rail(img, Vector2(12, 40), Vector2(8, 24), Vector2(12, 14), 4.4)
			_rail(img, Vector2(12, 14), Vector2(18, 1), Vector2(28, 7), 4.2)
			_rail(img, Vector2(28, 7), Vector2(37, 14), Vector2(31, 23), 3.8)
			_rail(img, Vector2(31, 23), Vector2(24, 30), Vector2(20, 21), 3.4)
			_rail(img, Vector2(20, 21), Vector2(19, 15), Vector2(25, 14), 2.8)
			_tie(img, Vector2(18, 41), Vector2(35, 38), 4.0)
			for p: Vector2i in [Vector2i(9, 25), Vector2i(10, 31)]:
				PixelBrush.rect(img, p.x, p.y, 5, 2, steel[3])
			_weed(img, 30, 24, 11, s)
			_weed(img, 17, 7, 8, s)
			_silt(img, 18.0, 41.0, 15.0, 2.6)
		2:
			# Aspa: dos raíles clavados y una cadena entre ellos
			img = PixelBrush.canvas(38, 48)
			_rail(img, Vector2(30, 44), Vector2(20, 26), Vector2(8, 4), 4.0)
			_rail(img, Vector2(7, 44), Vector2(20, 26), Vector2(27, 9), 4.2)
			_rail(img, Vector2(27, 9), Vector2(29, 3), Vector2(35, 5), 3.6)
			for i: int in range(3):
				PixelBrush.rect(img, 15 + i * 2, 22 + i * 2, 5, 2, steel[3 - i])
			for i: int in range(7):
				var t: float = float(i) / 6.0
				PixelBrush.rect(img, roundi(lerpf(11, 28, t)), roundi(10.0 + sin(t * PI) * 8.0), 2, 2, steel[3 if i % 2 == 0 else 0])
			_tie(img, Vector2(3, 43), Vector2(23, 40), 4.0)
			_weed(img, 12, 12, 13, s)
			_weed(img, 25, 17, 9, s)
			_silt(img, 19.0, 45.0, 15.0, 2.4)
		3:
			# Descarrilado: traviesas apiladas, raíl partido y una rueda
			img = PixelBrush.canvas(46, 36)
			_tie(img, Vector2(4, 32), Vector2(33, 30), 5.0)
			_tie(img, Vector2(8, 27), Vector2(36, 23), 5.0)
			_tie(img, Vector2(11, 33), Vector2(22, 13), 4.4)
			_rail(img, Vector2(5, 24), Vector2(22, 22), Vector2(33, 5), 4.2)
			_wheel(img, Vector2(35, 24), 8.4, 0.3)
			_weed(img, 22, 18, 10, s)
			_silt(img, 21.0, 33.5, 19.0, 2.2)
		_:
			# Vía encabritada: los dos raíles suben con las traviesas aún atornilladas
			img = PixelBrush.canvas(46, 54)
			var a := [Vector2(9, 50), Vector2(4, 16), Vector2(27, 6)]
			var b := [Vector2(27, 50), Vector2(24, 28), Vector2(40, 15)]
			_rail(img, b[0], b[1], b[2], 4.4)
			for i: int in range(5):
				var t: float = 0.12 + 0.2 * float(i)
				var p: Vector2 = (a[0] as Vector2).lerp(a[1], t).lerp((a[1] as Vector2).lerp(a[2], t), t)
				var q: Vector2 = (b[0] as Vector2).lerp(b[1], t).lerp((b[1] as Vector2).lerp(b[2], t), t)
				if i == 3:
					q = p.lerp(q, 0.6) # astillada a medias
				_tie(img, p + (p - q) * 0.22, q + (q - p) * (0.2 if i != 3 else 0.0), 4.4)
			_rail(img, a[0], a[1], a[2], 4.6)
			PixelBrush.line(img, Vector2(27, 5), Vector2(31, 3), steel[3])
			_weed(img, 13, 22, 12, s)
			_weed(img, 26, 12, 9, s)
			_weed(img, 32, 25, 8, -s)
			_silt(img, 18.0, 51.0, 17.0, 2.6)
	_ink(img)
	return img


## Rueda de tren: llanta con pestaña, disco hundido y cubo. `turn` gira los agujeros.
static func _wheel(img: Image, c: Vector2, r: float, turn: float, squash: float = 1.0) -> void:
	var steel: Array[Color] = _steel()
	var rust: Array[Color] = _rust()
	PixelBrush.blob(img, c.x, c.y, r, r * squash, steel, 0.1)
	PixelBrush.blob(img, c.x, c.y, r * 0.78, r * 0.78 * squash, rust)
	PixelBrush.blob(img, c.x, c.y, r * 0.66, r * 0.66 * squash, [rust[0].darkened(0.25), rust[0], rust[0], rust[1]] as Array[Color])
	for i: int in range(5):
		var d: Vector2 = Vector2.from_angle(turn + TAU * float(i) / 5.0) * r * 0.45
		PixelBrush.rect(img, roundi(c.x + d.x) - 1, roundi(c.y + d.y * squash) - 1, 2, 2, Color("#10181a"))
	PixelBrush.blob(img, c.x, c.y, r * 0.26, r * 0.26 * squash, steel, 0.3)


## Cabezal de semáforo: caja con viseras y dos lentes que agonizan por turnos.
static func _signal_head(img: Image, x: int, y: int, f: int, lean: int = 0) -> void:
	var steel: Array[Color] = PixelBrush.ramp(Color("#3f494f"))
	for j: int in range(18):
		var sx: int = x + lean * j / 9
		PixelBrush.rect(img, sx, y + j, 11, 1, steel[1])
		PixelBrush.rect(img, sx, y + j, 2, 1, steel[3] if j % 6 != 0 else steel[2])
		PixelBrush.rect(img, sx + 8, y + j, 3, 1, steel[0])
	PixelBrush.rect(img, x - 1, y, 13, 2, steel[2])
	PixelBrush.rect(img, x + 2, y - 2, 6, 2, steel[1])
	for k: int in range(2):
		var cx: float = float(x) + 5.5 + float(lean) * float(k)
		var cy: float = float(y) + 6.0 + float(k) * 7.0
		var on: bool = f in [0, 1, 2] if k == 0 else f in [3, 4]
		var c: Color = (SIGNAL_L if f == 1 else SIGNAL) if k == 0 else Color("#e8b85a")
		PixelBrush.disc(img, cx, cy, 3.2, 3.2, Color("#141c1e"))
		PixelBrush.disc(img, cx, cy + 0.3, 2.3, 2.3, c if on else (Color("#23403a") if k == 0 else Color("#4a3018")))
		if on:
			PixelBrush.px(img, roundi(cx) - 1, roundi(cy) - 1, SIGNAL_L if k == 0 else Color("#fff0b8"))
		PixelBrush.rect(img, roundi(cx) - 4, roundi(cy) - 4, 7, 1, steel[3])


static func _dead_signal(v: int, f: int) -> Image:
	var steel: Array[Color] = _steel()
	var rust: Array[Color] = _rust()
	var base: Array[Color] = PixelBrush.ramp(Color("#5c5f58"))
	var img: Image
	var ground: int
	match v:
		1:
			# Vencido: el cabezal ladeado sobre el mástil tronchado
			img = PixelBrush.canvas(34, 44)
			ground = 40
			_cut(img, 17, 40, 16, 28, 18, 17, 4.4, 4.0, rust)
			PixelBrush.line(img, Vector2(15, 40), Vector2(16, 20), steel[2])
			_cut(img, 18, 22, 30, 20, 30, 36, 3.0, 2.4, steel)
			PixelBrush.rect(img, 27, 33, 6, 3, rust[2])
			_signal_head(img, 10, 2, f, 2)
			_cut(img, 23, 18, 28, 26, 23, 31, 1.2, 1.2, PixelBrush.ramp(Color("#2c2a28")))
			_weed(img, 14, 18, 13, 1.0 if f < 3 else 0.0)
			if f % 3 == 0:
				PixelBrush.rect(img, 23, 32, 1, 2, SIGNAL_L)
		2:
			# Cruce: aspa de aviso rota bajo un farol de dos lentes
			img = PixelBrush.canvas(34, 56)
			ground = 52
			BiomeKit.cyl(img, 15, 18, 4, 34, steel)
			var sign: Array[Color] = PixelBrush.ramp(Color("#a89c7c"))
			_taper(img, Vector2(4, 36), Vector2(29, 21), 5.0, 5.0, sign)
			_taper(img, Vector2(5, 22), Vector2(22, 32), 5.0, 5.0, sign)
			PixelBrush.line(img, Vector2(23, 31), Vector2(25, 35), sign[3])
			for p: Vector2i in [Vector2i(8, 33), Vector2i(23, 24), Vector2i(8, 24)]:
				PixelBrush.rect(img, p.x, p.y, 4, 2, Color("#8a3a2a"))
			PixelBrush.rect(img, 15, 27, 4, 3, rust[2])
			_signal_head(img, 12, 3, f)
			_weed(img, 8, 36, 9, 1.0 if f < 3 else 0.0)
		_:
			# Semáforo alto con el brazo descolgado y la escala de servicio
			img = PixelBrush.canvas(32, 60)
			ground = 56
			BiomeKit.cyl(img, 14, 20, 4, 36, steel)
			PixelBrush.line(img, Vector2(21, 24), Vector2(21, 55), rust[1])
			for y: int in range(26, 54, 4):
				PixelBrush.rect(img, 18, y, 4, 1, rust[2])
			_signal_head(img, 10, 4, f)
			_taper(img, Vector2(17, 26), Vector2(28, 41), 5.0, 6.0, PixelBrush.ramp(Color("#a89c7c")))
			PixelBrush.line(img, Vector2(23, 38), Vector2(28, 33), Color("#8a3a2a"), 2)
			PixelBrush.blob(img, 16.5, 25.0, 2.8, 2.8, rust, 0.2)
			_weed(img, 13, 22, 14, 1.0 if f < 3 else 0.0)
	# Zapata de hormigón rajada
	var cx: int = 17 if v != 0 else 16
	PixelBrush.rect(img, cx - 7, ground - 5, 14, 6, base[1])
	PixelBrush.rect(img, cx - 7, ground - 5, 14, 2, base[2])
	PixelBrush.rect(img, cx + 3, ground - 3, 4, 4, base[0])
	PixelBrush.line(img, Vector2(cx - 3, ground - 5), Vector2(cx - 1, ground), base[0])
	_silt(img, float(cx), float(ground) + 1.0, 10.0, 2.2)
	_ink(img)
	if f == 1:
		PixelBrush.px(img, 8, 10 if v == 0 else 8, SIGNAL_L)
		PixelBrush.px(img, 24, 10 if v == 0 else 8, SIGNAL)
	return img


static func _bone_pile(v: int, f: int) -> Image:
	var bone: Array[Color] = PixelBrush.ramp(Color("#b8ab84"))
	var old: Array[Color] = PixelBrush.ramp(Color("#857a5c"))
	var rust: Array[Color] = _rust()
	var hole := Color("#14181a")
	var eye: Color = SIGNAL if f == 2 else hole
	var img: Image
	match v:
		1:
			# Calavera de bestia de perfil, con las costillas detrás
			img = PixelBrush.canvas(46, 34)
			for i: int in range(4):
				var x: float = 26.0 + float(i) * 5.0
				_cut(img, x, 30, x - 3.0, 14.0 + float(i) * 2.0, x + 5.0, 6.0 + float(i) * 4.0, 3.2, 1.0, old)
			_cut(img, 21, 13, 27, 3, 38, 3, 4.6, 0.8, old)
			PixelBrush.blob(img, 19.0, 17.0, 8.6, 7.6, bone)
			BiomeKit.poly(img, PackedVector2Array([Vector2(14, 13), Vector2(14, 25), Vector2(2, 26), Vector2(1, 20)]), bone[1])
			PixelBrush.line(img, Vector2(14, 12), Vector2(2, 19), bone[3])
			PixelBrush.line(img, Vector2(3, 29), Vector2(20, 27), old[2], 3)
			for x: int in range(3, 15, 3):
				PixelBrush.rect(img, x, 25, 1, 3, bone[3])
			# Cuenca hundida bajo el arco de la ceja
			BiomeKit.poly(img, PackedVector2Array([Vector2(13, 15), Vector2(19, 13), Vector2(18, 17), Vector2(15, 18)]), hole)
			PixelBrush.line(img, Vector2(12, 14), Vector2(19, 12), bone[3])
			PixelBrush.px(img, 16, 15, eye)
			PixelBrush.rect(img, 3, 20, 3, 2, hole)
			PixelBrush.line(img, Vector2(20, 11), Vector2(23, 17), bone[0])
			_silt(img, 22.0, 31.0, 19.0, 2.4)
		2:
			# El revisor: cráneo con gorra, el pecho hundido y su farol apagado
			img = PixelBrush.canvas(38, 34)
			PixelBrush.disc(img, 16.0, 26.0, 10.0, 7.0, hole)
			for i: int in range(3):
				_cut(img, 17, 20.0 + float(i) * 4.0, 28, 18.0 + float(i) * 4.0, 25, 24.0 + float(i) * 3.0, 2.0, 1.0, bone)
				_cut(img, 15, 20.0 + float(i) * 4.0, 4, 18.0 + float(i) * 4.0, 7, 24.0 + float(i) * 3.0, 2.0, 1.0, bone)
			PixelBrush.rect(img, 15, 18, 2, 12, old[2])
			_femur(img, Vector2(6, 30), Vector2(20, 28), 2.6, old)
			_stamp(img, 10, 6, SKULL, bone, eye)
			var cap: Array[Color] = PixelBrush.ramp(Color("#2f4a4c"))
			PixelBrush.blob(img, 15.5, 6.0, 7.4, 4.0, cap)
			PixelBrush.rect(img, 9, 7, 13, 2, cap[0])
			PixelBrush.rect(img, 9, 7, 13, 1, Color("#a8843a"))
			PixelBrush.rect(img, 14, 5, 3, 2, Color("#c9a24a"))
			BiomeKit.cyl(img, 28, 20, 6, 10, rust)
			PixelBrush.rect(img, 29, 22, 4, 5, Color("#2a4642") if f != 2 else SIGNAL)
			_cut(img, 28, 20, 31, 13, 34, 20, 1.4, 1.4, _steel())
			_silt(img, 19.0, 31.0, 17.0, 2.4)
		3:
			# Pirámide de cráneos con un clavo de vía encima
			img = PixelBrush.canvas(38, 38)
			_stamp(img, 14, 20, SKULL, old, hole)
			_stamp(img, 3, 21, SKULL, bone, hole)
			_stamp(img, 24, 21, SKULL, bone, hole)
			_stamp(img, 9, 11, SKULL, bone, eye)
			_stamp(img, 19, 12, SKULL, old, hole)
			_taper(img, Vector2(21, 14), Vector2(24, 2), 2.2, 2.6, rust)
			PixelBrush.rect(img, 21, 1, 7, 2, rust[3])
			_femur(img, Vector2(4, 34), Vector2(18, 32), 2.6, bone)
			_silt(img, 19.0, 35.0, 17.0, 2.2)
		_:
			# Osamenta suelta con un engranaje mordiendo
			img = PixelBrush.canvas(38, 28)
			_cog(img, Vector2(27, 14), 8.6, 9, 0.2, 1.0, 0.0, rust, rust, hole)
			for i: int in range(3):
				_cut(img, 5.0 + float(i) * 4.0, 24, 1.0 + float(i) * 4.0, 13, 8.0 + float(i) * 4.0, 7.0 + float(i) * 2.0, 2.8, 0.8, old)
			_femur(img, Vector2(4, 23), Vector2(30, 19), 2.8, old)
			_femur(img, Vector2(9, 18), Vector2(33, 24), 3.0, bone)
			_stamp(img, 10, 10, SKULL, bone, eye)
			_silt(img, 19.0, 25.0, 17.0, 2.4)
	_ink(img)
	return img


## Agua turbia que corta el dibujo a la altura `y`, con su espuma y sus ondas.
static func _waterline(img: Image, cx: float, y: int, rx: float, f: int) -> void:
	var w: int = img.get_width()
	img.fill_rect(Rect2i(0, y + 3, w, img.get_height() - y - 3), Color.TRANSPARENT)
	_ink(img)
	img.fill_rect(Rect2i(0, y + 3, w, img.get_height() - y - 3), Color.TRANSPARENT)
	var grow: float = float(f % 3) * 0.7
	for x: int in range(w):
		if img.get_pixel(x, y + 2).a > 0.5:
			img.set_pixel(x, y + 2, WATER_L if (x + f) % 7 < 5 else SIGNAL)
	_behind(img, cx, float(y) + 2.5, rx - 3.0 + grow, 3.0, Color("#24525a"))
	_behind(img, cx, float(y) + 2.5, rx - 1.6 + grow, 4.0, Color("#16353c"))


static func _sunken_gear(v: int, f: int) -> Image:
	var steel: Array[Color] = PixelBrush.ramp(Color("#4f6264"))
	var rust: Array[Color] = _rust()
	var hub: Color = SIGNAL if f % 3 == 0 else Color("#2f4a48")
	var s: float = SWAY[f % 4]
	var img: Image
	match v:
		1:
			# Eje de tren clavado de punta: una rueda fuera, la otra bajo el agua
			img = PixelBrush.canvas(44, 38)
			_taper(img, Vector2(16, 34), Vector2(26, 13), 4.6, 4.2, steel)
			_wheel(img, Vector2(14, 31), 11.0, 0.4, 0.7)
			_wheel(img, Vector2(27, 12), 11.0, 0.1, 0.92)
			_weed(img, 20, 18, 12, s)
			_weed(img, 33, 19, 11, s)
			_waterline(img, 21.0, 29, 21.0, f)
		2:
			# Corona rota y ladeada, colonizada por algas
			img = PixelBrush.canvas(44, 34)
			_cog(img, Vector2(22, 17), 17.0, 11, 0.3 + (0.04 if f % 2 == 1 else 0.0), 0.86, 1.5, steel, rust, hub)
			img = _extrude(img, 2, 1, Color("#2a1a14"))
			for w: Vector2 in [Vector2(9, 8), Vector2(16, 3), Vector2(23, 20), Vector2(7, 15)]:
				_weed(img, w.x, w.y, 10.0, s)
			PixelBrush.blob(img, 15.0, 5.0, 4.6, 2.2, PixelBrush.ramp(Color("#42683f")))
			_waterline(img, 22.0, 25, 21.0, f)
		_:
			# Rueda que aún gira con la corriente
			img = PixelBrush.canvas(44, 36)
			_cog(img, Vector2(21, 18), 17.0, 12, TAU / 12.0 * float(f) / 6.0, 0.94, 0.0, steel, rust, hub)
			img = _extrude(img, 2, 1, Color("#2a1a14"))
			_waterline(img, 22.0, 24, 21.0, f)
	return img


static func _rail_cart(v: int, f: int) -> Image:
	var hull: Array[Color] = PixelBrush.ramp(Color("#5e4030"))
	var steel: Array[Color] = _steel()
	var bone: Array[Color] = PixelBrush.ramp(Color("#b8ab84"))
	var moss: Array[Color] = PixelBrush.ramp(Color("#35593c"))
	var s: float = SWAY[f]
	var img: Image
	if v == 1:
		# Tolva de pie, hundida de morro y colmada de huesos
		img = PixelBrush.canvas(56, 46)
		_femur(img, Vector2(14, 14), Vector2(27, 4), 3.0, bone)
		_femur(img, Vector2(30, 14), Vector2(41, 7), 2.8, bone)
		_stamp(img, 17, 0, SKULL, bone, SIGNAL if f == 2 else Color("#14181a"))
		_stamp(img, 28, 3, SKULL, bone, Color("#14181a"))
		for y: int in range(14, 36):
			var t: float = float(y - 14) / 22.0
			var x0: int = roundi(5.0 + t * 7.0)
			var x1: int = roundi(51.0 - t * 5.0)
			PixelBrush.rect(img, x0, y, x1 - x0, 1, hull[1] if y % 6 != 0 else hull[0])
			PixelBrush.rect(img, x0, y, 3, 1, hull[2])
			PixelBrush.rect(img, x1 - 8, y, 8, 1, hull[0])
			for k: int in [1, 2, 3]:
				var rx: int = x0 + (x1 - x0) * k / 4
				PixelBrush.rect(img, rx, y, 2, 1, steel[1])
				if y % 5 == 0:
					PixelBrush.px(img, rx, y, steel[3])
		PixelBrush.rect(img, 3, 12, 50, 3, steel[1])
		PixelBrush.rect(img, 3, 12, 50, 1, steel[3])
		_wheel(img, Vector2(18, 37), 6.4, 0.2)
		_wheel(img, Vector2(39, 38), 6.4, 0.5)
		PixelBrush.rect(img, 46, 30, 8, 3, steel[1])
		PixelBrush.blob(img, 12.0, 16.0, 6.0, 2.4, moss)
		_weed(img, 10, 17, 10, s)
		_weed(img, 45, 15, 12, s)
	else:
		# Volcado de costado: ruedas al aire y la carga derramada
		img = PixelBrush.canvas(62, 46)
		for y: int in range(16, 40):
			var sx: int = 6 + (40 - y) / 8
			PixelBrush.rect(img, sx, y, 38, 1, hull[0] if (y - 16) % 6 == 5 else hull[1])
			PixelBrush.rect(img, sx, y, 38, 1, hull[3]) if y == 16 else PixelBrush.rect(img, sx, y, 2, 1, hull[2])
			for k: int in [2, 13, 24, 35]:
				PixelBrush.rect(img, sx + k, y, 2, 1, steel[1])
				if y % 7 == 3:
					PixelBrush.px(img, sx + k, y, steel[3])
		PixelBrush.rect(img, 12, 34, 30, 6, hull[0])
		# Bastidor y ejes, ahora arriba
		PixelBrush.rect(img, 8, 13, 38, 4, steel[1])
		PixelBrush.rect(img, 8, 13, 38, 1, steel[3])
		_wheel(img, Vector2(17, 9), 7.4, 0.2 + 0.1 * float(f % 2))
		_wheel(img, Vector2(37, 9), 7.4, 0.6)
		# Boca
		BiomeKit.poly(img, PackedVector2Array([Vector2(46, 17), Vector2(52, 20), Vector2(49, 38), Vector2(43, 40)]), Color("#0e1416"))
		PixelBrush.line(img, Vector2(46, 16), Vector2(52, 19), steel[2], 2)
		_femur(img, Vector2(46, 38), Vector2(58, 34), 3.0, bone)
		_stamp(img, 47, 28, SKULL, bone, SIGNAL if f == 2 else Color("#14181a"))
		_femur(img, Vector2(41, 41), Vector2(55, 42), 2.6, bone)
		PixelBrush.blob(img, 14.0, 18.0, 7.0, 2.8, moss)
		_weed(img, 11, 19, 12, s)
		_weed(img, 27, 16, 9, s)
	_silt(img, 24.0, float(img.get_height()) - 4.0, 21.0, 3.0)
	_ink(img)
	_behind(img, float(img.get_width()) * 0.5, float(img.get_height()) - 4.0, float(img.get_width()) * 0.5, 3.6, Color("#16353c"))
	return img


static func _rail_buffer(v: int, _f: int) -> Image:
	var steel: Array[Color] = _steel()
	var rust: Array[Color] = _rust()
	var wood: Array[Color] = _wood()
	var bone: Array[Color] = PixelBrush.ramp(Color("#b8ab84"))
	var img: Image = PixelBrush.canvas(44, 38)
	_rail(img, Vector2(4, 34), Vector2(8, 22), Vector2(13, 10), 3.4)
	_rail(img, Vector2(40, 34), Vector2(36, 22), Vector2(31, 10), 3.4)
	_rail(img, Vector2(15, 34), Vector2(14, 22), Vector2(13, 10), 3.4)
	_rail(img, Vector2(29, 34), Vector2(30, 22), Vector2(31, 10), 3.4)
	PixelBrush.rect(img, 9, 25, 26, 2, rust[1])
	PixelBrush.rect(img, 9, 25, 26, 1, rust[2])
	for y: int in range(9, 19):
		var x1: int = 41
		if v == 1:
			x1 = 26 + [3, 0, 2, 5, 1, 4, 0, 2, 5, 2][y - 9]
		PixelBrush.rect(img, 3, y, x1 - 3, 1, wood[2] if y < 11 else (wood[1] if y < 16 else wood[0]))
		for x: int in range(3, x1):
			if posmod(x + y, 12) < 5 and y > 10 and y < 17:
				PixelBrush.px(img, x, y, Color("#b58a38") if y < 15 else Color("#7d5a26"))
	for x: int in [12, 30] if v == 0 else [12]:
		BiomeKit.cyl(img, x - 1, 7, 5, 14, steel)
		PixelBrush.blob(img, float(x) + 1.5, 13.0, 4.6, 4.6, rust, 0.1)
		PixelBrush.blob(img, float(x) + 1.0, 12.5, 2.6, 2.6, steel, 0.2)
	if v == 1:
		# El topetazo: medio travesaño en el suelo
		_tie(img, Vector2(24, 33), Vector2(41, 27), 6.0)
		PixelBrush.line(img, Vector2(30, 30), Vector2(33, 32), Color("#b58a38"), 2)
	else:
		_stamp(img, 17, 22, SKULL, bone, Color("#14181a"))
	_weed(img, 6, 18, 9, 0.0)
	_silt(img, 22.0, 35.0, 20.0, 2.2)
	_ink(img)
	return img


# --- Cumbre de los Refrigeradores ---------------------------------------------

const FROST: Color = Color("#86b6d4")
const FROST_L: Color = Color("#dff6ff")
const EMBER: Color = Color("#ff7d38")
const EMBER_L: Color = Color("#ffe699")
const EMBER_D: Color = Color("#a83c18")
const COLD: Color = Color("#7fd4ff")
const COLD_L: Color = Color("#e6fbff")
const ENAMEL: Color = Color("#7c8278")


static func _rock() -> Array[Color]:
	return PixelBrush.ramp(Color("#363d4c"))


static func _snow(img: Image, cx: float, cy: float, rx: float, ry: float) -> void:
	RelicProps._drift(img, cx, cy, rx, ry)


## Columna de basalto: tres caras, tapa hexagonal y juntas. `slant`: lo que se desvía la cima.
static func _column(img: Image, x: int, top: int, ground: int, w: int, slant: float, r: Array[Color], cap: Color) -> void:
	var h: float = float(ground - top)
	for y: int in range(top, ground):
		var sx: int = x + roundi(slant * (1.0 - float(y - top) / h))
		var joint: bool = posmod(y - top + x * 3, 11) == 10
		PixelBrush.rect(img, sx, y, w, 1, r[1])
		PixelBrush.rect(img, sx, y, maxi(1, w / 3), 1, r[2])
		PixelBrush.rect(img, sx + w - w / 3, y, w / 3, 1, r[0])
		if joint:
			PixelBrush.rect(img, sx, y, w, 1, r[0])
		elif w >= 6:
			PixelBrush.px(img, sx + w / 3, y, r[3] if y < top + 8 else r[2])
	var tx: int = x + roundi(slant)
	PixelBrush.rect(img, tx + 1, top - 2, w - 2, 1, cap)
	PixelBrush.rect(img, tx, top - 1, w, 2, cap)
	PixelBrush.rect(img, tx + 1, top + 1, w - 2, 1, cap.darkened(0.25))


static func _basalt_shard(v: int, f: int) -> Image:
	var r: Array[Color] = _rock()
	var back: Array[Color] = PixelBrush.ramp(Color("#272c39"))
	var ice: Array[Color] = PixelBrush.ramp(FROST)
	var bare: Color = r[3].darkened(0.15)
	var img: Image
	var glint: Vector2i
	match v:
		1:
			# Haz vencido: columnas tumbadas con brasa en la fractura
			img = PixelBrush.canvas(42, 40)
			_column(img, 22, 16, 36, 6, 12.0, back, bare)
			_column(img, 16, 8, 36, 7, 14.0, r, ice[2])
			_column(img, 10, 17, 36, 7, 9.0, r, ice[2])
			_column(img, 5, 27, 36, 6, 4.0, r, bare)
			PixelBrush.line(img, Vector2(22, 24), Vector2(26, 27), EMBER_D, 2)
			PixelBrush.line(img, Vector2(26, 27), Vector2(29, 24), EMBER if f % 2 == 0 else EMBER_D)
			_snow(img, 17.0, 37.0, 14.0, 2.6)
			glint = [Vector2i(33, 7), Vector2i(30, 6), Vector2i(20, 16), Vector2i(31, 12)][f]
		2:
			# Monolito rajado, con la cornisa de hielo
			img = PixelBrush.canvas(32, 56)
			BiomeKit.poly(img, PackedVector2Array([Vector2(6, 52), Vector2(8, 14), Vector2(15, 4), Vector2(17, 52)]), r[2])
			BiomeKit.poly(img, PackedVector2Array([Vector2(15, 4), Vector2(23, 11), Vector2(26, 52), Vector2(16, 52)]), r[0])
			BiomeKit.poly(img, PackedVector2Array([Vector2(13, 6), Vector2(18, 7), Vector2(19, 52), Vector2(12, 52)]), r[1])
			PixelBrush.line(img, Vector2(8, 14), Vector2(6, 50), r[3])
			for s: Array in [[18, 14, 14, 23], [14, 23, 18, 32], [18, 32, 13, 41], [18, 32, 23, 36]]:
				PixelBrush.line(img, Vector2(s[0], s[1]), Vector2(s[2], s[3]), Color("#14161f"))
			PixelBrush.line(img, Vector2(8, 13), Vector2(15, 3), ice[3], 2)
			PixelBrush.line(img, Vector2(15, 3), Vector2(23, 10), ice[2], 2)
			RelicProps._icicles(img, [Vector3i(9, 13, 7), Vector3i(12, 9, 4), Vector3i(19, 9, 6), Vector3i(22, 11, 10), Vector3i(7, 28, 5)])
			_column(img, 23, 38, 52, 6, 0.0, r, bare)
			_snow(img, 16.0, 53.0, 13.0, 2.6)
			glint = [Vector2i(14, 4), Vector2i(10, 10), Vector2i(19, 7), Vector2i(9, 18)][f]
		3:
			# Calzada: tocones bajos con la tapa escarchada
			img = PixelBrush.canvas(42, 28)
			_column(img, 12, 9, 22, 8, 0.0, back, ice[1])
			_column(img, 21, 6, 22, 8, 0.0, r, ice[2])
			_column(img, 29, 12, 24, 8, 0.0, r, bare)
			_column(img, 5, 14, 25, 8, 0.0, r, ice[2])
			_column(img, 15, 17, 25, 8, 0.0, r, bare)
			_column(img, 23, 19, 25, 7, 0.0, r, ice[1])
			_snow(img, 21.0, 25.5, 18.0, 2.0)
			glint = [Vector2i(23, 4), Vector2i(7, 12), Vector2i(15, 7), Vector2i(27, 5)][f]
		_:
			# Órgano: columnas en escalera alrededor de la mayor
			img = PixelBrush.canvas(38, 52)
			_column(img, 8, 20, 46, 6, -1.0, back, bare)
			_column(img, 22, 14, 46, 6, 1.0, back, ice[1])
			_column(img, 14, 5, 47, 8, 0.0, r, ice[2])
			_column(img, 21, 23, 48, 7, 1.0, r, bare)
			_column(img, 28, 32, 47, 6, 1.0, r, ice[2])
			_column(img, 9, 29, 48, 7, -1.0, r, ice[2])
			_column(img, 3, 38, 48, 6, -1.0, r, bare)
			RelicProps._icicles(img, [Vector3i(15, 6, 6), Vector3i(20, 6, 4), Vector3i(30, 33, 4)])
			_snow(img, 18.0, 49.0, 15.0, 2.4)
			glint = [Vector2i(17, 3), Vector2i(20, 4), Vector2i(10, 27), Vector2i(31, 31)][f]
	_ink(img)
	PixelBrush.px(img, glint.x, glint.y, FROST_L)
	PixelBrush.px(img, glint.x + 1, glint.y, FROST_L)
	return img


## Nevera en 3/4: frente, canto en sombra, tapa, dos puertas, tirador, óxido y abolladuras.
static func _box(img: Image, x: int, y: int, w: int, d: int, h: int, lean: int, g: float, tone: Color, ajar: bool = true) -> void:
	var r: Array[Color] = PixelBrush.ramp(tone, 0.9)
	var rust: Array[Color] = _rust()
	var seam: int = h * 3 / 10
	for i: int in range(h):
		var sx: int = x + roundi(float(lean) * (1.0 - float(i) / float(h)))
		PixelBrush.rect(img, sx, y + i, w, 1, r[1])
		PixelBrush.rect(img, sx, y + i, 2, 1, r[2])
		PixelBrush.rect(img, sx + w, y + i, d, 1, r[0].darkened(0.15))
		PixelBrush.rect(img, sx + w + d - 1, y + i, 1, 1, r[0].darkened(0.35))
		if i > 1 and i < h - 2 and ajar:
			# El frío se escapa por la junta
			PixelBrush.rect(img, sx + w - 1, y + i, 2, 1, COLD.lerp(COLD_L, g))
			if i % 3 != 0:
				PixelBrush.px(img, sx + w + 1, y + i, COLD.darkened(0.45 - 0.25 * g))
		if i == seam or i == seam + 1:
			PixelBrush.rect(img, sx, y + i, w, 1, r[0].darkened(0.4) if i == seam else r[2])
		if (i > seam - 6 and i < seam - 1) or (i > seam + 3 and i < seam + 12):
			PixelBrush.rect(img, sx + w - 5, y + i, 2, 1, r[3])
			PixelBrush.px(img, sx + w - 3, y + i, r[0])
	var tx: int = x + lean
	PixelBrush.rect(img, tx + 1, y - 2, w + d - 2, 1, r[2])
	PixelBrush.rect(img, tx, y - 1, w + d - 1, 1, r[3])
	# Chapa de la marca, abolladura y regueros de óxido
	PixelBrush.rect(img, tx + 3, y + 3, 5, 2, r[0])
	PixelBrush.rect(img, tx + 3, y + 3, 5, 1, r[3])
	var mid: int = x + lean / 3
	PixelBrush.rect(img, mid + 3, y + h * 6 / 10, 5, 4, r[0].lerp(r[1], 0.4))
	PixelBrush.rect(img, mid + 4, y + h * 6 / 10 + 4, 4, 1, r[2])
	for p: Vector3i in [Vector3i(1, seam + 2, 6), Vector3i(2, seam + 2, 3), Vector3i(w - 7, seam + 2, 4), Vector3i(3, h - 8, 6), Vector3i(2, h - 6, 4), Vector3i(w - 4, h - 7, 5)]:
		PixelBrush.rect(img, x + roundi(float(lean) * (1.0 - float(p.y) / float(h))) + p.x, y + p.y, 1, p.z, rust[1] if p.x % 2 == 1 else rust[2])


## Aguja de hielo con dos caras.
static func _ice(img: Image, tip: Vector2, x0: float, x1: float, y: float) -> void:
	BiomeKit.facet(img, tip, Vector2(x0, y), Vector2(x1, y), 0.45, PixelBrush.ramp(Color("#5c96bd")))


static func _fridge(v: int, f: int) -> Image:
	var g: float = _pulse(f)
	var snow: Array[Color] = PixelBrush.ramp(Color("#768ea5"))
	var img: Image
	match v:
		1:
			# Abierta de par en par: baldas, luz fría y la puerta colgando
			img = PixelBrush.canvas(46, 54)
			var r: Array[Color] = PixelBrush.ramp(ENAMEL, 0.9)
			_box(img, 9, 7, 20, 5, 42, 0, g, ENAMEL, false)
			PixelBrush.rect(img, 11, 9, 16, 37, Color("#0f2230"))
			PixelBrush.rect(img, 12, 10, 14, 35, Color("#1f4c68").lerp(Color("#3f8fb4"), g))
			PixelBrush.rect(img, 13, 11, 6, 33, Color("#4a9ac0").lerp(COLD, g))
			for y: int in [19, 28, 37]:
				PixelBrush.rect(img, 11, y, 16, 1, r[3])
				PixelBrush.rect(img, 11, y + 1, 16, 1, Color("#12303f"))
			BiomeKit.cyl(img, 14, 23, 4, 5, _rust())
			PixelBrush.rect(img, 21, 14, 4, 5, Color("#0f2230"))
			_stamp(img, 14, 38, ["..222..", ".22221.", ".k2k21.", ".22k11.", "..k1k.."], PixelBrush.ramp(Color("#a8b4b0")), COLD)
			for i: int in range(38):
				var sx: int = 30 + i / 8
				PixelBrush.rect(img, sx, 10 + i, 10, 1, r[1] if i % 13 != 12 else r[0])
				PixelBrush.rect(img, sx, 10 + i, 2, 1, COLD.lerp(COLD_L, g))
				PixelBrush.rect(img, sx + 8, 10 + i, 2, 1, r[0])
			PixelBrush.rect(img, 30, 9, 10, 1, r[3])
			for p: Vector2i in [Vector2i(33, 22), Vector2i(36, 35), Vector2i(34, 41)]:
				PixelBrush.rect(img, p.x, p.y, 3, 2, _rust()[1])
			RelicProps._icicles(img, [Vector3i(12, 9, 5), Vector3i(16, 9, 3), Vector3i(24, 9, 7), Vector3i(33, 47, 3)])
			PixelBrush.rect(img, 11, 3, 15, 3, snow[2])
			_snow(img, 21.0, 49.0, 18.0, 4.0)
		2:
			# Vencida sobre las agujas de hielo que la están levantando
			img = PixelBrush.canvas(44, 52)
			_ice(img, Vector2(35, 8), 29, 39, 47)
			_box(img, 7, 9, 17, 5, 38, 9, g, Color("#6f857e"))
			_ice(img, Vector2(29, 25), 22, 32, 48)
			_ice(img, Vector2(39, 27), 34, 42, 48)
			_ice(img, Vector2(5, 30), 2, 10, 48)
			PixelBrush.rect(img, 18, 5, 14, 2, snow[2])
			RelicProps._icicles(img, [Vector3i(17, 9, 6), Vector3i(21, 9, 3), Vector3i(27, 10, 5)])
			_snow(img, 21.0, 48.0, 18.0, 3.6)
		_:
			# De pie, como una lápida
			img = PixelBrush.canvas(36, 56)
			_box(img, 5, 8, 19, 6, 42, 4, g, ENAMEL)
			PixelBrush.rect(img, 10, 4, 18, 3, snow[2])
			PixelBrush.rect(img, 12, 3, 11, 1, snow[3])
			RelicProps._icicles(img, [Vector3i(10, 8, 7), Vector3i(13, 8, 4), Vector3i(19, 8, 3), Vector3i(29, 8, 9), Vector3i(31, 9, 5)])
			_ice(img, Vector2(31, 36), 27, 34, 51)
			_snow(img, 17.0, 50.5, 15.0, 4.4)
	_ink(img)
	return img


static func _fridge_sunk(v: int, f: int) -> Image:
	var g: float = _pulse(f)
	var r: Array[Color] = PixelBrush.ramp(ENAMEL, 0.9)
	var img: Image
	match v:
		1:
			# Clavada de esquina, con el hielo trepando
			img = PixelBrush.canvas(44, 38)
			BiomeKit.poly(img, PackedVector2Array([Vector2(8, 33), Vector2(17, 6), Vector2(33, 12), Vector2(26, 34)]), r[1])
			BiomeKit.poly(img, PackedVector2Array([Vector2(33, 12), Vector2(38, 16), Vector2(33, 34), Vector2(26, 34)]), r[0])
			BiomeKit.poly(img, PackedVector2Array([Vector2(17, 6), Vector2(22, 3), Vector2(38, 9), Vector2(33, 13)]), r[3])
			PixelBrush.line(img, Vector2(17, 7), Vector2(9, 32), r[2], 2)
			PixelBrush.line(img, Vector2(14, 15), Vector2(30, 21), r[0].darkened(0.4))
			PixelBrush.line(img, Vector2(32, 13), Vector2(26, 33), COLD.lerp(COLD_L, g), 2)
			PixelBrush.line(img, Vector2(27, 14), Vector2(26, 17), r[3], 2)
			PixelBrush.line(img, Vector2(18, 20), Vector2(16, 27), _rust()[1], 2)
			_ice(img, Vector2(38, 18), 34, 42, 34)
			_ice(img, Vector2(6, 21), 3, 11, 34)
			_snow(img, 13.0, 33.0, 12.0, 4.0)
			_snow(img, 31.0, 34.0, 11.0, 3.2)
		2:
			# Boca arriba y sin puerta: del hueco encendido brotan agujas de hielo
			img = PixelBrush.canvas(48, 42)
			BiomeKit.poly(img, PackedVector2Array([Vector2(12, 21), Vector2(41, 21), Vector2(46, 30), Vector2(9, 30)]), r[3])
			BiomeKit.poly(img, PackedVector2Array([Vector2(14, 22), Vector2(40, 22), Vector2(43, 28), Vector2(12, 28)]), Color("#12303f"))
			BiomeKit.poly(img, PackedVector2Array([Vector2(14, 25), Vector2(41, 25), Vector2(43, 28), Vector2(12, 28)]), COLD.lerp(COLD_L, g * 0.7))
			for x: int in [21, 28, 35]:
				PixelBrush.line(img, Vector2(x, 22), Vector2(x, 28), r[2])
			PixelBrush.rect(img, 9, 30, 37, 7, r[1])
			PixelBrush.rect(img, 36, 30, 10, 7, r[0])
			PixelBrush.rect(img, 9, 30, 37, 1, r[2])
			for p: Vector2i in [Vector2i(18, 31), Vector2i(29, 31), Vector2i(39, 31)]:
				PixelBrush.rect(img, p.x, p.y, 2, 4, _rust()[1])
			_ice(img, Vector2(15, 11), 14, 21, 27)
			_ice(img, Vector2(32, 13), 26, 33, 27)
			_ice(img, Vector2(25, 3), 19, 29, 28)
			_ice(img, Vector2(37, 19), 33, 38, 28)
			_ice(img, Vector2(45, 24), 41, 47, 37)
			PixelBrush.line(img, Vector2(12, 28), Vector2(43, 28), COLD_L)
			_snow(img, 13.0, 37.0, 12.0, 3.6)
			_snow(img, 35.0, 37.5, 12.0, 2.8)
		_:
			# Volcada: canto, puerta y el frío saliendo por la junta
			img = PixelBrush.canvas(48, 32)
			for i: int in range(19):
				var sx: int = 7 + (19 - i) / 4
				PixelBrush.rect(img, sx, 7 + i, 32, 1, r[3] if i == 0 else (r[2] if i < 7 else r[1]))
				PixelBrush.rect(img, sx + 32, 8 + i, 3, 1, r[0])
				if i > 7:
					PixelBrush.px(img, sx + 10, 7 + i, r[0].darkened(0.4))
					PixelBrush.px(img, sx + 11, 7 + i, r[2])
			PixelBrush.rect(img, 9, 14, 34, 2, COLD.lerp(COLD_L, g))
			PixelBrush.rect(img, 11, 16, 30, 1, COLD.darkened(0.4 - 0.2 * g))
			PixelBrush.rect(img, 24, 19, 9, 2, r[3])
			PixelBrush.rect(img, 24, 21, 9, 1, r[0])
			for p: Vector2i in [Vector2i(13, 18), Vector2i(35, 20), Vector2i(29, 10), Vector2i(20, 23)]:
				PixelBrush.rect(img, p.x, p.y, 2, 4, _rust()[1])
			PixelBrush.rect(img, 24, 4, 14, 3, PixelBrush.ramp(Color("#768ea5"))[2])
			RelicProps._icicles(img, [Vector3i(26, 16, 4), Vector3i(16, 16, 3), Vector3i(39, 16, 5)])
			_ice(img, Vector2(44, 13), 40, 47, 28)
			_snow(img, 14.0, 26.0, 13.0, 5.0)
			_snow(img, 35.0, 27.5, 11.5, 3.6)
	_ink(img)
	return img


## Losa irregular apilada: canto claro arriba, panza en sombra y su gorro de ceniza.
static func _slab(img: Image, cx: float, y: float, w: float, h: float, tilt: float, snow: bool) -> void:
	var r: Array[Color] = _rock()
	var a: float = w * 0.5
	BiomeKit.poly(img, PackedVector2Array([Vector2(cx - a, y + tilt), Vector2(cx - a * 0.7, y - h * 0.5 + tilt), Vector2(cx + a * 0.8, y - h * 0.5 - tilt), Vector2(cx + a, y - tilt), Vector2(cx + a * 0.75, y + h * 0.5 - tilt), Vector2(cx - a * 0.8, y + h * 0.5 + tilt)]), r[1])
	BiomeKit.poly(img, PackedVector2Array([Vector2(cx + a * 0.2, y), Vector2(cx + a, y - tilt), Vector2(cx + a * 0.75, y + h * 0.5 - tilt), Vector2(cx - a * 0.8, y + h * 0.5 + tilt)]), r[0])
	PixelBrush.line(img, Vector2(cx - a * 0.7, y - h * 0.5 + tilt), Vector2(cx + a * 0.75, y - h * 0.5 - tilt), Color("#a9c0d0") if snow else r[3], 2 if snow else 1)
	PixelBrush.line(img, Vector2(cx - a * 0.9, y + tilt), Vector2(cx - a * 0.6, y + h * 0.4 + tilt), r[2])


static func _ash_cairn(v: int, f: int) -> Image:
	var hot: Color = [EMBER_D, EMBER, EMBER_L, EMBER][f]
	var bone: Array[Color] = PixelBrush.ramp(Color("#a9a894"))
	var img: Image
	match v:
		1:
			# Altar: tres losas y una testuz helada
			img = PixelBrush.canvas(34, 44)
			_slab(img, 10.0, 34.0, 9.0, 11.0, 0.0, false)
			_slab(img, 25.0, 34.0, 9.0, 11.0, 0.0, false)
			PixelBrush.rect(img, 14, 28, 7, 11, Color("#120f14"))
			PixelBrush.disc(img, 17.0, 36.0, 3.4, 2.8, EMBER_D)
			PixelBrush.disc(img, 17.0, 36.5, 2.0, 1.6, hot)
			_slab(img, 17.0, 26.0, 28.0, 7.0, 0.6, true)
			_cut(img, 13, 13, 3, 13, 2, 2, 3.4, 0.8, bone)
			_cut(img, 21, 13, 31, 13, 32, 2, 3.4, 0.8, bone)
			_stamp(img, 12, 11, BEAST, bone, hot)
			RelicProps._icicles(img, [Vector3i(6, 29, 4), Vector3i(29, 28, 5), Vector3i(14, 29, 3)])
			_snow(img, 17.0, 40.5, 14.0, 2.4)
		2:
			# Derrumbado: la brasa al aire entre las piedras
			img = PixelBrush.canvas(38, 30)
			_slab(img, 28.0, 21.0, 15.0, 7.0, -2.0, true)
			_slab(img, 9.0, 20.0, 14.0, 8.0, 2.0, true)
			PixelBrush.blob(img, 17.0, 18.5, 6.0, 5.0, PixelBrush.ramp(Color("#2a2228")))
			PixelBrush.disc(img, 17.0, 18.0, 4.0, 3.2, EMBER_D)
			PixelBrush.disc(img, 17.0, 18.0, 2.4, 2.0, hot)
			_slab(img, 23.0, 11.0, 10.0, 6.0, 3.0, true)
			_slab(img, 18.0, 24.5, 13.0, 5.0, 0.5, false)
			_snow(img, 18.0, 27.0, 16.0, 2.0)
		_:
			# Hito alto de lajas en equilibrio
			img = PixelBrush.canvas(32, 46)
			_slab(img, 16.0, 37.0, 25.0, 9.0, 0.0, false)
			_slab(img, 14.0, 30.0, 20.0, 7.0, 0.8, true)
			_slab(img, 18.0, 23.5, 18.0, 7.0, -0.8, false)
			_slab(img, 15.0, 17.5, 13.0, 6.0, 0.6, true)
			_slab(img, 17.0, 12.0, 10.0, 6.0, -0.5, true)
			BiomeKit.facet(img, Vector2(18, 1), Vector2(13, 10), Vector2(21, 10), 0.4, _rock())
			for p: Vector2i in [Vector2i(12, 26), Vector2i(17, 27), Vector2i(20, 33), Vector2i(10, 33)]:
				PixelBrush.rect(img, p.x, p.y, 4, 1, hot)
				PixelBrush.rect(img, p.x + 1, p.y + 1, 2, 1, EMBER_D)
			_snow(img, 16.0, 42.0, 14.0, 2.4)
	_ink(img)
	if v == 2:
		PixelBrush.px(img, 15 + f, 9 - f, EMBER if f % 2 == 0 else EMBER_L)
	return img


## Brasa presa: halo rojo, cuerpo y corazón.
static func _coal(img: Image, x: float, y: float, r: float, g: float) -> void:
	PixelBrush.disc(img, x, y, r + g, r * 1.25 + g, EMBER_D)
	PixelBrush.disc(img, x - 0.3, y - 0.3, r * 0.68 + g * 0.7, r * 0.85 + g * 0.7, EMBER)
	PixelBrush.disc(img, x - 0.6, y - 0.8, r * 0.34 + g * 0.5, r * 0.42 + g * 0.5, EMBER_L)


static func _ice_ember(v: int, f: int) -> Image:
	var g: float = _pulse(f)
	var rock: Array[Color] = _rock()
	var img: Image
	match v:
		1:
			# Geoda partida: la brasa asoma entre las dos mitades
			img = PixelBrush.canvas(38, 42)
			_ice(img, Vector2(9, 5), 4, 17, 36)
			_ice(img, Vector2(29, 8), 21, 34, 36)
			PixelBrush.disc(img, 18.5, 24.0, 6.0, 11.0, Color("#2a1418"))
			_coal(img, 18.0, 17.5, 4.4, g)
			PixelBrush.line(img, Vector2(18, 23), Vector2(20, 29), EMBER, 2)
			PixelBrush.line(img, Vector2(20, 29), Vector2(17, 34), EMBER_D, 2)
			_ice(img, Vector2(13, 20), 9, 16, 37)
			_ice(img, Vector2(26, 22), 22, 29, 37)
			_slab(img, 18.0, 36.0, 30.0, 5.0, 0.0, false)
		2:
			# Garra de basalto cerrada sobre un témpano encendido
			img = PixelBrush.canvas(34, 46)
			_ice(img, Vector2(17, 3), 9, 26, 36)
			_coal(img, 17.0, 20.0, 4.4, g)
			_cut(img, 8, 41, 0, 24, 9, 8, 6.4, 1.4, rock)
			_cut(img, 26, 41, 34, 26, 26, 11, 6.4, 1.4, rock)
			_cut(img, 14, 42, 9, 34, 13, 25, 5.4, 1.2, rock)
			_cut(img, 21, 42, 26, 35, 22, 27, 5.4, 1.2, rock)
		_:
			# Racimo de agujas con el corazón dentro de la mayor
			img = PixelBrush.canvas(34, 48)
			_ice(img, Vector2(6, 17), 5, 14, 42)
			_ice(img, Vector2(30, 14), 21, 31, 42)
			_ice(img, Vector2(17, 2), 8, 26, 43)
			PixelBrush.line(img, Vector2(17, 24), Vector2(19, 31), EMBER_D, 2)
			PixelBrush.line(img, Vector2(18, 14), Vector2(17, 9), EMBER_D)
			PixelBrush.line(img, Vector2(21, 20), Vector2(23, 26), EMBER_D)
			_coal(img, 17.0, 20.5, 4.0, g)
			PixelBrush.line(img, Vector2(14, 12), Vector2(11, 27), FROST_L)
			_ice(img, Vector2(12, 29), 7, 17, 44)
			_ice(img, Vector2(24, 32), 19, 29, 44)
	_snow(img, float(img.get_width()) * 0.5, float(img.get_height()) - 4.0, 14.0, 2.6)
	_ink(img)
	if f == 2 or f == 5:
		var top: Vector2i = [Vector2i(17, 2), Vector2i(9, 5), Vector2i(17, 3)][v]
		PixelBrush.rect(img, top.x - 1, top.y, 3, 1, FROST_L)
		PixelBrush.rect(img, top.x, top.y - 1, 1, 3, FROST_L)
	return img


## Viga en I vista de lado: dos alas y el alma hundida con remaches.
static func _beam(img: Image, a: Vector2, b: Vector2, w: float) -> void:
	var st: Array[Color] = PixelBrush.ramp(Color("#465062"))
	var side: Vector2 = Vector2(-(b - a).y, (b - a).x).normalized()
	if side.dot(BiomeKit.LIGHT) < 0.0:
		side = -side
	_taper(img, a, b, w, w, [st[0], st[0], st[0], st[0]] as Array[Color])
	PixelBrush.line(img, a + side * w * 0.42, b + side * w * 0.42, st[3], 2)
	PixelBrush.line(img, a - side * w * 0.42, b - side * w * 0.42, st[1], 2)
	for i: int in range(1, 6):
		var p: Vector2 = a.lerp(b, float(i) / 6.0)
		PixelBrush.px(img, roundi(p.x), roundi(p.y), st[3])
		if i % 2 == 0:
			PixelBrush.rect(img, roundi(p.x) + 1, roundi(p.y) + 1, 2, 2, _rust()[1])


static func _frost_girder(v: int, f: int) -> Image:
	var ice: Array[Color] = PixelBrush.ramp(FROST)
	var img: Image
	var glint: Vector2i
	match v:
		1:
			# Dos vigas cruzadas, soldadas por el hielo
			img = PixelBrush.canvas(44, 48)
			_beam(img, Vector2(34, 43), Vector2(13, 6), 7.0)
			_beam(img, Vector2(8, 43), Vector2(35, 13), 7.0)
			BiomeKit.poly(img, PackedVector2Array([Vector2(15, 24), Vector2(20, 19), Vector2(27, 20), Vector2(30, 27), Vector2(25, 33), Vector2(17, 31)]), ice[1])
			BiomeKit.poly(img, PackedVector2Array([Vector2(15, 24), Vector2(20, 19), Vector2(27, 20), Vector2(20, 26)]), ice[2])
			BiomeKit.poly(img, PackedVector2Array([Vector2(30, 27), Vector2(25, 33), Vector2(17, 31), Vector2(24, 28)]), ice[0])
			RelicProps._icicles(img, [Vector3i(18, 31, 7), Vector3i(21, 32, 10), Vector3i(25, 31, 6), Vector3i(31, 20, 5), Vector3i(14, 13, 5)])
			PixelBrush.line(img, Vector2(10, 6), Vector2(16, 4), ice[3], 2)
			glint = [Vector2i(20, 23), Vector2i(12, 5), Vector2i(21, 40), Vector2i(34, 12)][f]
		2:
			# Doblada como un anzuelo, con el gancho de la grúa aún puesto
			img = PixelBrush.canvas(42, 52)
			_beam(img, Vector2(12, 47), Vector2(14, 17), 7.0)
			_beam(img, Vector2(14, 17), Vector2(33, 7), 7.0)
			PixelBrush.blob(img, 14.0, 17.0, 4.6, 4.4, PixelBrush.ramp(Color("#465062")))
			PixelBrush.line(img, Vector2(12, 14), Vector2(31, 4), ice[3], 2)
			var sw: int = roundi(SWAY[f])
			PixelBrush.line(img, Vector2(31, 11), Vector2(31 + sw, 23), Color("#2b303a"))
			var rust: Array[Color] = _rust()
			PixelBrush.rect(img, 29 + sw, 23, 5, 4, rust[2])
			_cut(img, 31.0 + sw, 27, 38.0 + sw, 34, 28.0 + sw, 33, 3.0, 1.4, rust)
			RelicProps._icicles(img, [Vector3i(18, 20, 8), Vector3i(21, 18, 5), Vector3i(25, 16, 7), Vector3i(35, 11, 6)])
			glint = [Vector2i(28, 5), Vector2i(20, 9), Vector2i(18, 27), Vector2i(35, 16)][f]
		_:
			# Clavada en diagonal, con el refuerzo arrancado
			img = PixelBrush.canvas(42, 50)
			_beam(img, Vector2(10, 45), Vector2(32, 6), 8.0)
			_beam(img, Vector2(17, 38), Vector2(33, 31), 5.0)
			PixelBrush.line(img, Vector2(17, 26), Vector2(28, 6), ice[3], 2)
			PixelBrush.line(img, Vector2(28, 4), Vector2(34, 7), ice[2], 2)
			RelicProps._icicles(img, [Vector3i(35, 10, 8), Vector3i(32, 16, 6), Vector3i(29, 21, 9), Vector3i(26, 27, 5), Vector3i(31, 34, 5)])
			glint = [Vector2i(27, 7), Vector2i(20, 19), Vector2i(29, 29), Vector2i(35, 17)][f]
	_snow(img, 18.0, float(img.get_height()) - 5.0, 15.0, 3.4)
	_ink(img)
	PixelBrush.px(img, glint.x, glint.y, FROST_L)
	PixelBrush.px(img, glint.x + 1, glint.y, FROST_L)
	return img


static func _frost_brazier(v: int, f: int) -> Image:
	var iron: Array[Color] = PixelBrush.ramp(Color("#404857"))
	var g: float = _pulse(f)
	var img: Image
	if v == 1:
		# Bidón partido sobre cascotes, con la lumbre por las rendijas
		img = PixelBrush.canvas(32, 44)
		BiomeKit.cyl(img, 7, 18, 18, 22, iron)
		for y: int in [18, 27, 36]:
			BiomeKit.band(img, 6, y, 20, _rust())
		for p: Vector2i in [Vector2i(10, 30), Vector2i(14, 31), Vector2i(18, 30)]:
			PixelBrush.rect(img, p.x, p.y, 2, 5, EMBER.lerp(EMBER_L, g))
			PixelBrush.rect(img, p.x, p.y + 4, 2, 1, EMBER_D)
		PixelBrush.rect(img, 11, 22, 4, 2, EMBER_D.lerp(EMBER, g))
		PixelBrush.rect(img, 8, 16, 16, 2, EMBER_D)
		PixelBrush.rect(img, 11, 16, 9, 2, EMBER)
		PixelBrush.rect(img, 5, 15, 4, 3, iron[2])
		PixelBrush.rect(img, 22, 14, 4, 4, iron[1])
		_ice(img, Vector2(3, 29), 1, 8, 40)
		_ice(img, Vector2(28, 25), 23, 31, 40)
		RelicProps._icicles(img, [Vector3i(7, 20, 6), Vector3i(12, 20, 2), Vector3i(20, 20, 4), Vector3i(24, 20, 7)])
	else:
		# Cuenco de garras con carámbanos por corona
		img = PixelBrush.canvas(32, 46)
		for s: float in [-1.0, 1.0]:
			_cut(img, 16.0 + s * 6.0, 23, 16.0 + s * 3.0, 32, 16.0 + s * 11.0, 42, 4.0, 2.4, iron)
			_cut(img, 16.0 + s * 9.0, 20, 16.0 + s * 16.0, 18, 16.0 + s * 12.0, 9, 3.4, 0.8, iron)
		PixelBrush.rect(img, 15, 24, 3, 16, iron[0])
		BiomeKit.band(img, 11, 32, 11, iron)
		PixelBrush.blob(img, 16.0, 20.5, 11.0, 6.0, iron)
		PixelBrush.rect(img, 5, 17, 22, 3, iron[2])
		PixelBrush.rect(img, 5, 17, 22, 1, iron[3])
		PixelBrush.rect(img, 7, 16, 18, 1, EMBER_D)
		PixelBrush.rect(img, 10, 16, 12, 1, EMBER_L if f % 2 == 0 else EMBER)
		for x: int in [8, 14, 20]:
			PixelBrush.rect(img, x, 22, 3, 1, EMBER_D.lerp(EMBER, g))
		RelicProps._icicles(img, [Vector3i(5, 20, 6), Vector3i(8, 20, 9), Vector3i(12, 24, 5), Vector3i(20, 24, 7), Vector3i(24, 20, 10), Vector3i(26, 20, 5)])
	_snow(img, 16.0, float(img.get_height()) - 4.0, 12.0, 2.4)
	_ink(img)
	PixelBrush.px(img, 12 + f % 4, 5 - f % 3, EMBER_L if f % 2 == 0 else FROST_L)
	PixelBrush.px(img, 21 - f % 3, 3 + f % 3, EMBER if f % 3 != 0 else FROST)
	return img


static func _fridge_heap(v: int, f: int) -> Image:
	var g: float = _pulse(f)
	var img: Image = PixelBrush.canvas(66, 62)
	var snow: Array[Color] = PixelBrush.ramp(Color("#768ea5"))
	if v == 1:
		# Barricada: una de pie, otra atravesada encima y otra hincada de lado
		_box(img, 8, 20, 17, 5, 36, -2, g, Color("#8f8470"))
		_box(img, 40, 18, 17, 5, 38, 3, 1.0 - g, Color("#6f857e"))
		PixelBrush.rect(img, 26, 20, 14, 30, Color("#161d29"))
		_box(img, 25, 30, 15, 4, 26, 0, g * 0.7, ENAMEL)
		# La de encima, resbalando hacia la izquierda
		var r: Array[Color] = PixelBrush.ramp(ENAMEL, 0.9)
		for x: int in range(48):
			var top: int = 16 - x * 11 / 47
			PixelBrush.rect(img, 6 + x, top, 1, 14, r[1])
			PixelBrush.rect(img, 6 + x, top, 1, 5, r[2])
			PixelBrush.rect(img, 6 + x, top, 1, 1, r[3])
			PixelBrush.rect(img, 6 + x, top + 5, 1, 2, COLD.lerp(COLD_L, 1.0 - g))
			PixelBrush.rect(img, 6 + x, top + 12, 1, 2, r[0])
			if x == 15 or x > 45:
				PixelBrush.rect(img, 6 + x, top, 1, 14, r[0].darkened(0.3))
			if x > 19 and x < 29:
				PixelBrush.rect(img, 6 + x, top + 8, 1, 2, r[3])
			if x in [9, 10, 34, 35, 41]:
				PixelBrush.rect(img, 6 + x, top + 7, 1, 5, _rust()[1])
			if x > 26 and x < 44:
				PixelBrush.rect(img, 6 + x, top - 2, 1, 2, snow[2])
		RelicProps._icicles(img, [Vector3i(9, 30, 5), Vector3i(14, 28, 9), Vector3i(27, 25, 6), Vector3i(34, 24, 10), Vector3i(39, 22, 5), Vector3i(50, 20, 8)])
	else:
		# Montón: tres neveras apoyadas unas en otras y agujas entre medias
		_box(img, 36, 9, 18, 5, 44, -6, 1.0 - g, Color("#6f857e"))
		_ice(img, Vector2(33, 5), 28, 39, 50)
		_box(img, 7, 14, 17, 5, 38, 7, g, ENAMEL)
		_box(img, 23, 24, 17, 5, 32, 1, g * 0.7, Color("#8f8470"))
		PixelBrush.rect(img, 16, 11, 16, 2, snow[2])
		PixelBrush.rect(img, 32, 6, 16, 2, snow[2])
		PixelBrush.rect(img, 26, 21, 14, 2, snow[2])
		_ice(img, Vector2(60, 32), 53, 63, 54)
		RelicProps._icicles(img, [Vector3i(15, 14, 7), Vector3i(20, 14, 4), Vector3i(45, 9, 7), Vector3i(49, 9, 4), Vector3i(25, 24, 6), Vector3i(42, 26, 5)])
	_snow(img, 17.0, 54.0, 16.0, 5.0)
	_snow(img, 48.0, 54.5, 16.0, 5.0)
	_snow(img, 32.0, 57.0, 14.0, 3.4)
	_ink(img)
	return img


static func _frozen_chimney(v: int, f: int) -> Image:
	var iron: Array[Color] = PixelBrush.ramp(Color("#404857"))
	var rust: Array[Color] = _rust()
	var brick: Array[Color] = PixelBrush.ramp(Color("#4a4048"))
	var hot: Color = EMBER if f % 2 == 0 else Color("#b8451e")
	var img: Image
	var mouth := Vector2(20, 12)
	if v == 1:
		# Tronchada: el tramo alto caído contra la base
		img = PixelBrush.canvas(44, 50)
		mouth = Vector2(18, 15)
		_taper(img, Vector2(38, 42), Vector2(31, 17), 11.0, 10.0, iron)
		PixelBrush.line(img, Vector2(27, 26), Vector2(36, 23), rust[2], 2)
		PixelBrush.line(img, Vector2(30, 36), Vector2(40, 33), rust[2], 2)
		PixelBrush.disc(img, 31.0, 16.0, 4.6, 2.4, Color("#12151f"))
		BiomeKit.cyl(img, 11, 19, 15, 18, iron)
		for x: int in range(11, 26):
			PixelBrush.rect(img, x, 19 - [2, 4, 3, 1, 0, 2, 1, 0, 1, 3, 2, 4, 5, 3, 1][x - 11], 1, 6, iron[2] if x < 16 else (iron[1] if x < 21 else iron[0]))
		BiomeKit.band(img, 10, 27, 17, rust)
	else:
		img = PixelBrush.canvas(40, 64)
		BiomeKit.cyl(img, 12, 14, 16, 34, iron)
		for y: int in [19, 31, 43]:
			BiomeKit.band(img, 11, y, 18, rust)
			for x: int in [13, 18, 24]:
				PixelBrush.px(img, x, y, iron[3])
		PixelBrush.rect(img, 9, 11, 22, 4, iron[1])
		PixelBrush.rect(img, 9, 11, 22, 1, iron[3])
		PixelBrush.rect(img, 23, 11, 8, 4, iron[0])
		PixelBrush.rect(img, 12, 10, 16, 2, Color("#12151f"))
		img.fill_rect(Rect2i(24, 9, 4, 4), Color.TRANSPARENT)
		# Tubo de purga a un lado y riostra
		_cut(img, 28, 26, 36, 26, 34, 52, 3.4, 3.4, iron)
		PixelBrush.line(img, Vector2(12, 22), Vector2(3, 54), Color("#2b303a"))
		PixelBrush.line(img, Vector2(17, 34), Vector2(20, 38), hot, 2)
		PixelBrush.line(img, Vector2(20, 38), Vector2(18, 42), EMBER_D)
	# Horno de ladrillo con la boca aún tibia
	var g0: int = img.get_height() - 4
	var x0: int = 8 if v == 0 else 6
	for y: int in range(g0 - 13, g0):
		for x: int in range(x0, x0 + 25):
			var off: int = 3 if ((y - g0 + 13) / 3) % 2 == 1 else 0
			var joint: bool = (y - g0 + 13) % 3 == 2 or (x + off) % 6 == 5
			var k: int = 2 if x < x0 + 7 else (1 if x < x0 + 17 else 0)
			PixelBrush.px(img, x, y, brick[maxi(0, k - 1)] if joint else brick[k])
	PixelBrush.rect(img, x0 - 1, g0 - 14, 27, 2, brick[3].darkened(0.2))
	PixelBrush.rect(img, x0 + 8, g0 - 9, 9, 9, Color("#120f14"))
	PixelBrush.rect(img, x0 + 9, g0 - 10, 7, 1, Color("#120f14"))
	PixelBrush.rect(img, x0 + 9, g0 - 4, 7, 2, EMBER_D)
	PixelBrush.rect(img, x0 + 10, g0 - 4, 4, 1, hot)
	if v == 0:
		RelicProps._icicles(img, [Vector3i(9, 15, 8), Vector3i(11, 15, 5), Vector3i(16, 15, 4), Vector3i(27, 15, 6), Vector3i(30, 15, 11), Vector3i(8, 49, 4), Vector3i(31, 49, 5)])
	else:
		RelicProps._icicles(img, [Vector3i(11, 29, 6), Vector3i(24, 29, 5), Vector3i(35, 18, 6), Vector3i(8, 35, 5)])
	_snow(img, float(img.get_width()) * 0.5, float(g0), 17.0, 3.0)
	_ink(img)
	# Vaho helado que sube de la boca
	for i: int in range(3):
		var t: float = fposmod(float(f) / 6.0 + float(i) * 0.33, 1.0)
		PixelBrush.disc(img, mouth.x + sin(t * TAU + float(i)) * 3.0 + t * 2.0, mouth.y - 2.0 - t * 9.0, 3.2 - t, 2.4 - t * 0.6, Color(0.76, 0.88, 0.96, (1.0 - t) * 0.7))
	return img


## El contenedor del accidente: el de siempre, con cadenas, rótulo borrado, golpes y agujas de hielo.
static func _container(_v: int, f: int) -> Image:
	var img: Image = RelicProps.draw("prop_fridge_container", f)
	var steel: Array[Color] = PixelBrush.ramp(Color("#56626a"))
	var paint: Color = Color("#a9b8b4")
	# Esquineras y barras de cierre
	for x: int in [44, 66, 88]:
		var top: int = 12 + (x - 8) / 9
		PixelBrush.rect(img, x, top + 1, 2, 34, steel[1])
		PixelBrush.rect(img, x, top + 1, 1, 34, steel[2])
		PixelBrush.rect(img, x - 1, top + 1, 4, 3, steel[3])
	# Rótulo comido por el óxido: solo quedan trozos
	for p: Vector3i in [Vector3i(49, 25, 2), Vector3i(49, 25, 5), Vector3i(53, 26, 4), Vector3i(57, 26, 6), Vector3i(71, 28, 6), Vector3i(75, 28, 3), Vector3i(79, 29, 5)]:
		PixelBrush.rect(img, p.x, p.y, 2, p.z, paint)
	PixelBrush.rect(img, 49, 25, 6, 1, paint)
	PixelBrush.rect(img, 71, 28, 6, 1, paint)
	# Desgarrón en la chapa
	PixelBrush.line(img, Vector2(58, 37), Vector2(64, 43), Color("#0d1822"), 2)
	PixelBrush.line(img, Vector2(58, 36), Vector2(64, 42), steel[3])
	# Cadena que cruza la boca
	for i: int in range(12):
		var t: float = float(i) / 11.0
		PixelBrush.rect(img, roundi(11.0 + t * 30.0), roundi(26.0 + sin(t * PI) * 9.0), 2, 2, steel[3 if i % 2 == 0 else 0])
	# Agujas aparte, para no repasar el contorno que ya trae
	var spikes: Image = PixelBrush.canvas(img.get_width(), img.get_height())
	_ice(spikes, Vector2(95, 27), 89, 98, 53)
	_ice(spikes, Vector2(86, 37), 81, 90, 55)
	_ice(spikes, Vector2(4, 36), 2, 10, 54)
	_ink(spikes)
	img.blend_rect(spikes, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i.ZERO)
	return img
