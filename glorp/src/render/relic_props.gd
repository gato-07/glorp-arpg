class_name RelicProps
extends RefCounted
## Restos del mundo de antes: los refrigeradores enterrados de la Cumbre y las piezas gigantes de la
## Gran Fábrica Fundida. BiomeArt los pide por id; aquí solo se dibujan.

const ENAMEL: Color = Color("#858a80")
const STEEL: Color = Color("#5b5753")
const RUST: Color = Color("#8a4a2a")
const COLD: Color = Color("#7fd4ff")
const COLD_L: Color = Color("#e6fbff")
const LAVA: Color = Color("#ff6a1e")
const LAVA_L: Color = Color("#ffd27a")
const SNOW: Color = Color("#768ea5")


static func draw(id: String, f: int) -> Image:
	match id:
		"prop_fridge":
			return _fridge(f)
		"prop_fridge_sunk":
			return _fridge_sunk(f)
		"prop_fridge_heap":
			return _fridge_heap(f)
		"prop_fridge_container":
			return _container(f)
		"prop_giant_bolt":
			return _bolt(f)
		"prop_giant_nut":
			return _nut(f)
		"prop_giant_gear":
			return _gear(f)
		"prop_crucible":
			return _crucible(f)
		"prop_girders":
			return _girders()
		"lore_dump":
			return _dump(f)
	return _plate()


static func _pulse(f: int, count: int) -> float:
	return 0.5 - 0.5 * cos(TAU * float(f) / float(count))


## Nevera de pie de w x h, inclinada `lean` píxeles en lo alto, con la puerta entreabierta.
static func _box(img: Image, x: int, y: int, w: int, h: int, lean: int, glow: float, tone: Color = ENAMEL) -> void:
	var r: Array[Color] = PixelBrush.ramp(tone, 0.8)
	var rust: Array[Color] = PixelBrush.ramp(RUST)
	for i: int in range(h):
		var sx: int = x + roundi(float(lean) * (1.0 - float(i) / float(h)))
		PixelBrush.rect(img, sx, y + i, w, 1, r[1])
		PixelBrush.rect(img, sx, y + i, 2, 1, r[2])
		PixelBrush.rect(img, sx + w - 4, y + i, 4, 1, r[0])
		# La junta de la puerta deja escapar el frío
		if i > 1 and i < h - 2:
			PixelBrush.px(img, sx + w - 5, y + i, COLD.lerp(COLD_L, glow))
			if i % 3 != 0:
				PixelBrush.px(img, sx + w - 4, y + i, COLD.darkened(0.45 - 0.25 * glow))
	for i: int in [0, h / 3]:
		var sx: int = x + roundi(float(lean) * (1.0 - float(i) / float(h)))
		PixelBrush.rect(img, sx, y + i, w, 1, r[3] if i == 0 else r[0].darkened(0.3))
	# Tirador, chapa de la marca y óxido
	var mid: int = x + roundi(float(lean) * 0.55)
	PixelBrush.rect(img, mid + w - 8, y + h / 3 + 3, 1, 6, r[0].darkened(0.35))
	PixelBrush.rect(img, x + lean + 3, y + 3, 4, 1, r[0])
	for p: Vector2i in [Vector2i(2, h - 7), Vector2i(3, h - 8), Vector2i(w - 9, h / 2 + 4), Vector2i(4, h / 3 + 1), Vector2i(5, h / 3 + 2), Vector2i(1, h / 2)]:
		PixelBrush.rect(img, x + roundi(float(lean) * (1.0 - float(p.y) / float(h))) + p.x, y + p.y, 2, 1, rust[1])


static func _drift(img: Image, cx: float, cy: float, rx: float, ry: float) -> void:
	var s: Array[Color] = PixelBrush.ramp(SNOW, 0.7)
	PixelBrush.blob(img, cx, cy, rx, ry, s)
	PixelBrush.blob(img, cx - rx * 0.35, cy - ry * 0.55, rx * 0.45, ry * 0.6, s, 0.2)


static func _icicles(img: Image, spots: Array[Vector3i]) -> void:
	for s: Vector3i in spots:
		PixelBrush.rect(img, s.x, s.y, 1, s.z, COLD.lerp(COLD_L, 0.4))
		PixelBrush.px(img, s.x, s.y, COLD_L)


static func _fridge(f: int) -> Image:
	var img: Image = PixelBrush.canvas(30, 42)
	_box(img, 5, 5, 16, 32, 4, _pulse(f, 6))
	_icicles(img, [Vector3i(10, 6, 4), Vector3i(13, 6, 2), Vector3i(20, 6, 5)])
	PixelBrush.rect(img, 9, 3, 13, 2, PixelBrush.ramp(SNOW)[2])
	_drift(img, 14.0, 36.0, 12.5, 4.5)
	PixelBrush.outline(img)
	return img


## Volcada y casi tapada: solo asoman la puerta y el frío que se escapa.
static func _fridge_sunk(f: int) -> Image:
	var img: Image = PixelBrush.canvas(38, 26)
	var g: float = _pulse(f, 6)
	var r: Array[Color] = PixelBrush.ramp(ENAMEL, 0.8)
	for i: int in range(13):
		var sx: int = 6 + (13 - i) / 3
		PixelBrush.rect(img, sx, 7 + i, 25, 1, r[2] if i < 2 else (r[1] if i < 8 else r[0]))
	PixelBrush.rect(img, 9, 12, 24, 1, COLD.lerp(COLD_L, g))
	PixelBrush.rect(img, 11, 13, 20, 1, COLD.darkened(0.35 - 0.2 * g))
	PixelBrush.rect(img, 14, 10, 6, 1, r[0].darkened(0.3))
	for p: Vector2i in [Vector2i(12, 8), Vector2i(27, 15), Vector2i(24, 9), Vector2i(17, 16)]:
		PixelBrush.rect(img, p.x, p.y, 3, 1, RUST)
	PixelBrush.rect(img, 21, 5, 9, 2, PixelBrush.ramp(SNOW)[2])
	_drift(img, 11.0, 20.0, 10.0, 4.5)
	_drift(img, 26.0, 21.0, 10.5, 3.8)
	PixelBrush.outline(img)
	return img


static func _fridge_heap(f: int) -> Image:
	var img: Image = PixelBrush.canvas(58, 52)
	var g: float = _pulse(f, 6)
	_box(img, 31, 9, 17, 34, -5, 1.0 - g, Color("#6f857e"))
	_box(img, 9, 13, 15, 30, 5, g)
	_box(img, 21, 20, 15, 26, 1, g * 0.7, Color("#8f8470"))
	PixelBrush.rect(img, 15, 11, 12, 2, PixelBrush.ramp(SNOW)[2])
	PixelBrush.rect(img, 27, 7, 13, 2, PixelBrush.ramp(SNOW)[2])
	_icicles(img, [Vector3i(16, 14, 5), Vector3i(20, 14, 3), Vector3i(30, 10, 6), Vector3i(37, 10, 4), Vector3i(24, 21, 4)])
	_drift(img, 16.0, 44.0, 14.0, 5.0)
	_drift(img, 41.0, 45.0, 14.5, 5.0)
	_drift(img, 29.0, 47.0, 12.0, 3.6)
	PixelBrush.outline(img)
	return img


## El contenedor del accidente: chapa ondulada, hundido de un lado y abierto, con neveras dentro.
static func _container(f: int) -> Image:
	var img: Image = PixelBrush.canvas(100, 62)
	var g: float = _pulse(f, 6)
	var skin: Array[Color] = PixelBrush.ramp(Color("#4d6a74"), 0.9)
	for x: int in range(8, 92):
		var top: int = 10 + (x - 8) / 9 # se hunde hacia la derecha
		var c: Color = skin[1]
		match x % 6:
			0: c = skin[2]
			3, 4: c = skin[0]
		PixelBrush.rect(img, x, top, 1, 42 - (x - 8) / 16, c)
		PixelBrush.rect(img, x, top, 1, 2, skin[3])
		PixelBrush.rect(img, x, top + 2, 1, 1, skin[0].darkened(0.3))
	for i: int in range(26):
		var h: int = PixelArtFactory._hash2(i, 3, 41)
		PixelBrush.rect(img, 44 + h % 46, 24 + (h >> 7) % 24, 2 + h % 4, 1 + (h >> 4) % 2, RUST if i % 3 != 0 else RUST.darkened(0.3))
	# Boca abierta con la carga alumbrando desde dentro
	PixelBrush.rect(img, 11, 15, 30, 34, Color("#0d1822"))
	PixelBrush.rect(img, 13, 17, 26, 30, Color("#12283a").lerp(Color("#1f5474"), g))
	_box(img, 14, 21, 11, 26, 0, g)
	_box(img, 27, 24, 11, 23, 1, 1.0 - g, Color("#6f857e"))
	PixelBrush.rect(img, 41, 16, 3, 33, skin[0])
	# Hoja de la puerta descolgada
	PixelBrush.rect(img, 4, 17, 7, 31, skin[2])
	PixelBrush.rect(img, 6, 17, 1, 31, skin[0])
	PixelBrush.rect(img, 9, 17, 1, 31, skin[0])
	_icicles(img, [Vector3i(14, 15, 6), Vector3i(19, 15, 3), Vector3i(26, 15, 5), Vector3i(33, 15, 7), Vector3i(37, 15, 3), Vector3i(56, 19, 4), Vector3i(70, 21, 5)])
	PixelBrush.blob(img, 34.0, 10.0, 19.0, 3.0, PixelBrush.ramp(SNOW, 0.7), 0.3)
	PixelBrush.blob(img, 72.0, 15.0, 13.0, 3.0, PixelBrush.ramp(SNOW, 0.7), 0.3)
	_drift(img, 74.0, 49.0, 24.0, 9.0)
	_drift(img, 48.0, 53.0, 20.0, 5.0)
	_drift(img, 16.0, 53.0, 14.0, 4.5)
	PixelBrush.outline(img)
	return img


## Cabeza hexagonal vista en 3/4: tapa clara y tres caras.
static func _hex(img: Image, cx: int, cy: int, half: int, tall: int, r: Array[Color]) -> void:
	for x: int in range(-half, half):
		var c: Color = r[2] if x < -half / 2 else (r[1] if x < half / 2 else r[0])
		var drop: int = roundi(float(half) * 0.34 * (1.0 if absi(x) <= half / 2 else float(half - absi(x)) / (float(half) * 0.5)))
		PixelBrush.rect(img, cx + x, cy + drop, 1, tall, c)
		PixelBrush.rect(img, cx + x, cy - drop, 1, drop * 2 + 1, r[2] if x < half / 3 else r[1])
		PixelBrush.px(img, cx + x, cy + drop, r[3])
	PixelBrush.rect(img, cx - half / 2, cy + roundi(float(half) * 0.34) + 1, 1, tall - 1, r[3])


static func _slag(img: Image, cx: float, cy: float, rx: float, g: float) -> void:
	PixelBrush.blob(img, cx, cy, rx, 3.6, PixelBrush.ramp(Color("#3a2c2a")))
	for i: int in range(5):
		var x: int = roundi(cx - rx * 0.7 + rx * 0.33 * float(i))
		PixelBrush.rect(img, x, roundi(cy) + (i % 2), 3, 1, LAVA.lerp(LAVA_L, g if i % 2 == 0 else 1.0 - g))


static func _bolt(f: int) -> Image:
	var img: Image = PixelBrush.canvas(30, 46)
	var r: Array[Color] = PixelBrush.ramp(STEEL)
	# Vástago roscado clavado en el suelo
	for y: int in range(18, 41):
		var ridge: int = 1 if y % 3 == 0 else 0
		PixelBrush.rect(img, 9 - ridge, y, 12 + ridge * 2, 1, r[1] if ridge == 0 else r[2])
		PixelBrush.rect(img, 9 - ridge, y, 3, 1, r[2] if ridge == 0 else r[3])
		PixelBrush.rect(img, 17, y, 4 + ridge, 1, r[0])
	_hex(img, 15, 8, 13, 9, r)
	PixelBrush.disc(img, 14.0, 7.5, 5.0, 2.0, r[1])
	for p: Vector2i in [Vector2i(5, 14), Vector2i(20, 12), Vector2i(12, 28), Vector2i(16, 34)]:
		PixelBrush.rect(img, p.x, p.y, 3, 1, RUST)
	_slag(img, 15.0, 40.5, 12.5, _pulse(f, 6))
	PixelBrush.outline(img)
	return img


static func _nut(f: int) -> Image:
	var img: Image = PixelBrush.canvas(40, 30)
	var g: float = _pulse(f, 6)
	var r: Array[Color] = PixelBrush.ramp(Color("#655c54"))
	_hex(img, 20, 11, 17, 11, r)
	PixelBrush.disc(img, 19.5, 11.0, 9.0, 4.4, r[0])
	PixelBrush.disc(img, 19.5, 11.6, 7.6, 3.5, Color("#241414"))
	# Quedó un charco de metal vivo en el agujero
	PixelBrush.disc(img, 19.5, 12.6, 6.2, 2.4, LAVA)
	PixelBrush.disc(img, 18.5 + g * 2.0, 12.4, 3.0, 1.2, LAVA_L)
	for p: Vector2i in [Vector2i(6, 16), Vector2i(26, 20), Vector2i(14, 21)]:
		PixelBrush.rect(img, p.x, p.y, 4, 1, RUST)
	PixelBrush.outline(img)
	return img


## Media rueda dentada asomando del suelo.
static func _gear(f: int) -> Image:
	var img: Image = PixelBrush.canvas(60, 40)
	var r: Array[Color] = PixelBrush.ramp(Color("#6b5a4c"))
	var c := Vector2(30.0, 33.0)
	for y: int in range(0, 34):
		for x: int in range(0, 60):
			var d := Vector2(float(x) + 0.5, float(y) + 0.5) - c
			var far: float = d.length()
			var tooth: bool = fposmod(d.angle() / TAU * 16.0 + 0.25, 1.0) < 0.5
			if far > (29.0 if tooth else 24.0) or far < 5.0:
				continue
			var hole: bool = far > 9.5 and far < 17.5 and fposmod(d.angle() / TAU * 6.0, 1.0) > 0.22
			if hole:
				continue
			var lit: float = -d.normalized().dot(Vector2(0.55, 0.83).normalized())
			var col: Color = r[2] if far > 22.5 and lit > 0.2 else (r[1] if d.x < 6.0 else r[0])
			if absf(far - 18.5) < 0.7 or absf(far - 8.8) < 0.6:
				col = r[3] if d.x < 0.0 else r[1]
			img.set_pixel(x, y, col)
	for p: Vector2i in [Vector2i(9, 20), Vector2i(26, 6), Vector2i(44, 13), Vector2i(38, 27)]:
		PixelBrush.rect(img, p.x, p.y, 3, 2, RUST)
	_slag(img, 30.0, 34.5, 27.0, _pulse(f, 6))
	PixelBrush.outline(img)
	return img


## Cuchara de colada colgada de su horquilla, todavía llena.
static func _crucible(f: int) -> Image:
	var img: Image = PixelBrush.canvas(40, 48)
	var g: float = _pulse(f, 6)
	var r: Array[Color] = PixelBrush.ramp(Color("#4a4240"))
	for x: int in [4, 33]:
		PixelBrush.rect(img, x, 10, 3, 32, r[1])
		PixelBrush.rect(img, x, 10, 1, 32, r[2])
		PixelBrush.rect(img, x - 2, 41, 7, 3, r[0])
	PixelBrush.rect(img, 4, 8, 32, 3, r[2])
	PixelBrush.rect(img, 4, 10, 32, 1, r[0])
	for y: int in range(20, 40):
		var half: int = 12 - (y - 20) / 5
		PixelBrush.rect(img, 20 - half, y, half * 2, 1, r[1])
		PixelBrush.rect(img, 20 - half, y, 4, 1, r[2])
		PixelBrush.rect(img, 20 + half - 6, y, 6, 1, r[0])
	PixelBrush.rect(img, 9, 28, 22, 2, r[3].darkened(0.2))
	PixelBrush.disc(img, 20.0, 20.0, 12.5, 4.0, r[2])
	PixelBrush.disc(img, 20.0, 20.2, 10.5, 3.0, LAVA)
	PixelBrush.disc(img, 17.0 + g * 5.0, 20.0, 4.5, 1.4, LAVA_L)
	# Chorretón que se escapa por el labio
	PixelBrush.rect(img, 25, 22, 2, 8 + f % 3, LAVA)
	PixelBrush.rect(img, 25, 22, 1, 6, LAVA_L)
	PixelBrush.rect(img, 11, 24, 1, 12, LAVA.darkened(0.35 - 0.2 * g))
	PixelBrush.outline(img)
	return img


static func _girders() -> Image:
	var img: Image = PixelBrush.canvas(50, 26)
	var r: Array[Color] = PixelBrush.ramp(Color("#6a4b3a"))
	for b: Vector3i in [Vector3i(3, 15, 42), Vector3i(8, 8, 38), Vector3i(5, 2, 34)]:
		PixelBrush.rect(img, b.x, b.y, b.z, 2, r[2])
		PixelBrush.rect(img, b.x, b.y + 2, b.z, 3, r[0])
		PixelBrush.rect(img, b.x, b.y + 5, b.z, 2, r[1])
		for x: int in range(b.x + 3, b.x + b.z - 2, 7):
			PixelBrush.px(img, x, b.y, r[3])
			PixelBrush.px(img, x, b.y + 5, r[3])
		PixelBrush.rect(img, b.x + b.z - 3, b.y, 3, 7, r[1])
		PixelBrush.rect(img, b.x + b.z - 2, b.y + 2, 2, 3, Color("#1c1210"))
	PixelBrush.outline(img)
	return img


## Plancha de suelo remachada, con su franja de aviso gastada.
static func _plate() -> Image:
	var img: Image = PixelBrush.canvas(48, 32)
	var r: Array[Color] = PixelBrush.ramp(Color("#3d3330"), 0.7)
	PixelBrush.rect(img, 0, 0, 48, 32, r[0].darkened(0.3))
	for px: Vector2i in [Vector2i(1, 1), Vector2i(25, 1)]:
		PixelBrush.rect(img, px.x, px.y, 22, 30, r[1])
		PixelBrush.rect(img, px.x, px.y, 22, 1, r[2])
		PixelBrush.rect(img, px.x, px.y, 1, 30, r[2])
		for q: Vector2i in [Vector2i(2, 2), Vector2i(19, 2), Vector2i(2, 27), Vector2i(19, 27)]:
			PixelBrush.rect(img, px.x + q.x, px.y + q.y, 2, 2, r[3].darkened(0.25))
	for x: int in range(3, 45):
		for y: int in range(13, 18):
			if posmod(x + y, 8) < 4 and PixelArtFactory._hash2(x, y, 9) % 5 != 0:
				PixelBrush.px(img, x, y, Color("#8a6a2c"))
	for i: int in range(18):
		var h: int = PixelArtFactory._hash2(i, 8, 77)
		PixelBrush.rect(img, 2 + h % 42, 3 + (h >> 6) % 25, 2, 1, RUST.darkened(0.35))
	return img


## El Vertedero: una boca abierta en ninguna parte, con basura flotando dentro.
static func _dump(f: int) -> Image:
	var img: Image = PixelBrush.canvas(32, 32)
	var g: float = _pulse(f, 6)
	PixelBrush.blob(img, 16.0, 16.0, 13.5, 12.0, PixelBrush.ramp(Color("#6a3c8c")))
	PixelBrush.disc(img, 16.0, 16.5, 11.0, 9.2, Color("#2a1238"))
	PixelBrush.disc(img, 16.0, 18.0, 8.0, 5.6, Color("#160a22"))
	PixelBrush.disc(img, 16.0, 20.5, 6.0, 2.6, Color("#4f7a2c").lerp(Color("#8fc83c"), g))
	for i: int in range(6):
		PixelBrush.rect(img, 7 + i * 3, 8 + absi(i * 2 - 5) / 2, 2, 3, Color("#d8caa4"))
		PixelBrush.rect(img, 8 + i * 3, 23 - absi(i * 2 - 5) / 2, 2, 2, Color("#a8987a"))
	# Una bota, una lata y un sobre: pensamientos que alguien tiró
	var up: int = f % 3
	PixelBrush.rect(img, 10, 15 - up, 2, 4, Color("#8a4a2a"))
	PixelBrush.rect(img, 10, 18 - up, 4, 2, Color("#8a4a2a"))
	PixelBrush.rect(img, 19, 13 + up, 3, 4, Color("#9aa4ac"))
	PixelBrush.rect(img, 19, 14 + up, 3, 1, Color("#c84a5a"))
	PixelBrush.rect(img, 14, 12, 4, 3, Color("#e6dcc0"))
	PixelBrush.outline(img)
	return img
