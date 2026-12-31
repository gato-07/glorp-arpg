class_name TitleScenery
extends RefCounted
## Planos añadidos al fondo de la portada, en celdas. Todo se dibuja una vez y se guarda en texturas.

const GOO: Array[Color] = [Color("#0b2a2a"), Color("#104a40"), Color("#1b8f6b"), Color("#3fd68a"), Color("#7df5b4"), Color("#c4ffd9")]
const NIGHT := Color("#050409")
const CANAL_H: int = 26
const CANAL_FRAMES: int = 6
const LIVE := Vector2i(34, 26)
const PET := Vector2i(16, 13)


## Nombre de cada textura y la función que la pinta (en cualquier hilo).
static func jobs(w: int, h: int, pad: int) -> Dictionary:
	var out: Dictionary = {
		"peaks": _peaks.bind(w, h, pad), "aurora": _aurora, "front": _front.bind(w, h, pad),
		"goo_glow": TitleBackdrop._radial.bind(44, Color(0.20, 0.95, 0.62), 0.50, 0.0), "canal_glow": _canal_glow.bind(w),
	}
	for i: int in range(CANAL_FRAMES):
		out["canal%d" % i] = _canal.bind(w, float(i) / float(CANAL_FRAMES))
	for i: int in range(6):
		out["live%d" % i] = _blob.bind(LIVE, float(i) / 6.0, 14.0, 17.0)
	for i: int in range(4):
		out["pet%d" % i] = _blob.bind(PET, float(i) / 4.0, 6.0, 8.0)
		out["fall%d" % i] = _fall.bind(i)
	return out


static func _dither(x: int, y: int) -> float:
	return TitleBackdrop._bayer(x, y)


# Sierra del fondo con refrigeradores viejos clavados en la nieve de las cumbres
static func _peaks(w: int, h: int, pad: int) -> Image:
	var im: Image = UiArt.blank(w, h)
	var body := Color("#251b45")
	var tops: Array[Vector3] = [Vector3(8, 96, 54), Vector3(86, 104, 40), Vector3(122, 86, 46), Vector3(236, 80, 50), Vector3(286, 100, 44), Vector3(342, 90, 52)]
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.09
	for x: int in range(w):
		var gx: float = float(x - pad)
		var top: float = 140.0
		var snow: float = 0.0
		for p: Vector3 in tops:
			var d: float = absf(gx - p.x) / p.z
			if d < 1.0:
				var y: float = p.y + pow(d, 0.85) * (142.0 - p.y)
				if y < top:
					top = y
					snow = maxf(0.0, 17.0 - d * 46.0)
		top += noise.get_noise_1d(gx) * 5.0
		for y: int in range(int(top), h):
			var depth: float = float(y) - top
			var lit: bool = noise.get_noise_2d(gx * 0.8 + float(y) * 0.9, float(y) * 0.5) > 0.04
			var c: Color = body.lightened(0.07) if lit else body
			if depth < snow + noise.get_noise_2d(gx * 3.0, 9.0) * 9.0:
				c = Color("#6b5a96") if lit else Color("#4a3b76")
			elif depth < 1.0:
				c = Color("#3d2f68")
			im.set_pixel(x, y, c)
	for f: Array in [[231, 84, 6, 10, 1], [243, 87, 5, 8, -1], [221, 95, 5, 7, 2], [119, 88, 6, 10, -1], [130, 95, 5, 8, 1], [338, 92, 6, 9, 1], [10, 98, 6, 9, -1]]:
		_fridge(im, int(f[0]) + pad, int(f[1]), int(f[2]), int(f[3]), int(f[4]))
	return im


static func _fridge(im: Image, x: int, y: int, fw: int, fh: int, lean: int) -> void:
	for r: int in range(fh):
		var off: int = int(float(lean) * float(fh - r) / float(fh) * 1.6)
		for c: int in range(fw):
			var col := Color("#8f86bd") if c < fw - 1 else Color("#c9bfe6")
			if r == fh / 3:
				col = Color("#3b2f62")
			UiArt.px(im, x + c + off, y - fh + r + 3, col)
		if r in [fh / 3 - 2, fh / 3 + 2]:
			UiArt.px(im, x + 1 + off, y - fh + r + 3, Color("#3b2f62"))


# Polvo del asteroide que sigue en lo alto: cinta que se repite en horizontal
static func _aurora() -> Image:
	const AW: int = 256
	const AH: int = 46
	var im: Image = UiArt.blank(AW, AH)
	for x: int in range(AW):
		var u: float = float(x) / float(AW) * TAU
		var base: float = 32.0 + sin(u * 2.0) * 6.0 + sin(u * 3.0 + 1.0) * 4.0
		var ray: float = 0.55 + 0.25 * sin(u * 17.0) + 0.20 * sin(u * 29.0 + 2.0)
		for y: int in range(AH):
			var up: float = base - float(y)
			if up < -2.0:
				continue
			var a: float = (1.0 - clampf(up / (14.0 + 18.0 * ray), 0.0, 1.0)) * ray * (0.35 if up < 0.0 else 1.0)
			a = floorf(a * 6.0 + _dither(x, y)) / 6.0
			if a > 0.0:
				im.set_pixel(x, y, Color(Color("#3fd6a0").lerp(Color("#8a5cff"), clampf(up / 24.0, 0.0, 1.0)), a * 0.62))
	return im


# Canal de glorp: corriente espesa por cuadros, con cresta clara y vetas que avanzan
static func _canal(w: int, phase: float) -> Image:
	var im: Image = UiArt.blank(w, CANAL_H)
	for x: int in range(w):
		var fx: float = float(x)
		var lap: int = int(roundf(sin(fx * 0.21 + phase * TAU) * 0.8 + 0.6))
		for y: int in range(lap, CANAL_H):
			var depth: float = float(y - lap)
			var run: float = sin(fx * TAU / 52.0 - phase * TAU + float(y) * 0.9) + 0.7 * sin(fx * TAU / 26.0 - phase * TAU * 2.0 - float(y) * 1.7)
			var v: float = 2.3 - depth * 0.13 + run * 0.75
			if depth < 1.0:
				v = 5.0 if run > 0.2 else 4.0
			elif run > 1.25 and y % 3 == 0:
				v = 4.0
			im.set_pixel(x, y, GOO[clampi(int(v + _dither(x, y)), 0, 5)])
	return im


# Luz verde que el canal echa sobre las fachadas
static func _canal_glow(w: int) -> Image:
	var im: Image = UiArt.blank(w, 48)
	for y: int in range(48):
		for x: int in range(w):
			var a: float = pow(float(y) / 47.0, 2.2) * 0.42
			a = floorf(a * 16.0 + _dither(x, y)) / 16.0
			im.set_pixel(x, y, Color(0.22, 0.90, 0.60, a))
	return im


# Glorp vivo: gota con piel que respira. Los ojos se dibujan aparte para que miren.
static func _blob(s: Vector2i, phase: float, rx: float, tall: float) -> Image:
	var im: Image = UiArt.blank(s.x, s.y)
	var breath: float = sin(phase * TAU)
	var h: float = tall + breath * tall * 0.08
	var c := Vector2(float(s.x) * 0.5, float(s.y))
	for y: int in range(s.y):
		var up: float = (c.y - float(y) - 0.5) / h
		if up > 1.0:
			continue
		# Hombros anchos, base derramada
		var hw: float = rx * sqrt(maxf(0.0, 1.0 - pow(up, 2.4))) * (1.0 + 0.16 * pow(1.0 - up, 4.0)) - breath * 0.7
		hw += sin(up * 9.0 + phase * TAU) * 0.6
		for x: int in range(s.x):
			var dx: float = float(x) + 0.5 - c.x
			if absf(dx) > hw:
				continue
			var light: float = 0.5 - dx / maxf(1.0, hw) * 0.32 + (up - 0.5) * 0.7
			var v: float = 1.2 + light * 2.6 + _dither(x, y) * 0.8
			if absf(dx) > hw - 1.0:
				v = 1.4 if dx > 0.0 else 4.2
			im.set_pixel(x, y, GOO[clampi(int(v), 1, 5)])
	UiArt.outline(im, Color("#07130f"))
	return im


# Chorro que cae de los desagües al canal
static func _fall(i: int) -> Image:
	var im: Image = UiArt.blank(7, 16)
	for y: int in range(16):
		var hw: int = 1 if (y + i * 2) % 8 < 5 else 2
		for x: int in range(3 - hw, 4 + hw):
			im.set_pixel(x, y, GOO[4 if x == 3 - hw + 1 else (3 if (y * 3 + x - i * 4) % 7 < 4 else 2)])
	return im


# Lo más cercano: cable con glorp arriba, media rueda dentada y una válvula abajo
static func _front(w: int, h: int, pad: int) -> Image:
	var im: Image = UiArt.blank(w, h)
	var rim := Color("#1c1730")
	var c := Vector2(float(pad) + 6.0, float(h) + 4.0)
	for y: int in range(h - 38, h):
		for x: int in range(int(c.x) - 40, int(c.x) + 41):
			if x < 0 or x >= w:
				continue
			var o: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) - c
			var tooth: bool = fposmod(o.angle() / TAU * 18.0, 1.0) < 0.5
			var edge: float = 36.0 if tooth else 31.0
			var d: float = o.length()
			if d < edge and (d > 22.0 or absf(fposmod(o.angle() / TAU * 6.0, 1.0) - 0.5) * d < 2.5):
				im.set_pixel(x, y, rim if d > edge - 1.2 else NIGHT)
	# Tubo y válvula a la derecha
	var vx: int = pad + 306
	UiArt.rect(im, vx, h - 24, 90, 12, NIGHT)
	UiArt.rect(im, vx, h - 24, 90, 1, rim)
	for x: int in [vx, vx + 30]:
		UiArt.rect(im, x, h - 27, 5, 18, NIGHT)
		UiArt.rect(im, x, h - 27, 5, 1, rim)
	UiArt.rect(im, vx + 16, h - 34, 2, 10, NIGHT)
	UiArt.ring(im, Vector2(float(vx) + 17.0, float(h) - 36.0), 3.0, 5.0, [NIGHT, NIGHT, NIGHT, rim, rim])
	# Cables de arriba, vencidos por el glorp
	for k: Array in [[-pad, 118, 4.0, 13.0], [40, 210, 0.0, 9.0], [230, 352 + pad, 2.0, 15.0]]:
		var a: int = int(k[0]) + pad
		var b: int = int(k[1]) + pad
		for x: int in range(a, mini(b, w)):
			var t: float = float(x - a) / float(b - a)
			var y: int = int(float(k[2]) + sin(t * PI) * float(k[3]))
			UiArt.rect(im, x, y, 1, 2, NIGHT)
			# Pegotes que cuelgan: hilo de una celda con la gota al final
			if x % 43 == 19:
				var n: int = 4 + (x / 43 * 5) % 9
				UiArt.rect(im, x - 3, y, 7, 1, GOO[3])
				UiArt.rect(im, x - 1, y + 1, 3, 2, GOO[2])
				UiArt.rect(im, x, y + 2, 1, n, GOO[2])
				UiArt.rect(im, x - 1, y + n, 3, 3, GOO[3])
				UiArt.px(im, x - 1, y + n, GOO[5])
				UiArt.rect(im, x, y + n + 3, 1, 1, GOO[2])
	return im
