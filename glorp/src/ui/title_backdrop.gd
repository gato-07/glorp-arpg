class_name TitleBackdrop
extends Control
## Fondo compartido por el título, la selección y la creación de personaje: capas de píxel art
## generadas una vez (celda de 2 px, como el logotipo) con paralaje según el cursor y la pantalla.

const CELL: float = 2.0
const W: int = 352 # 320 visibles + margen para el paralaje
const H: int = 192
const MARGIN: Vector2 = Vector2(16.0, 6.0)
const MOON: Vector2 = Vector2(176.0, 62.0)
const MOON_R: float = 56.0

const SKY: Array[Color] = [
	Color("#07060f"), Color("#0c0a1c"), Color("#130f2b"), Color("#1b1439"), Color("#261a47"),
	Color("#342151"), Color("#452a58"), Color("#58355c"),
]
const FAR_COL: Color = Color("#1d1636")
const MID_COL: Color = Color("#120e22")
const NEAR_COL: Color = Color("#08070f")
const WARM: Color = Color("#ffb648")

static var _layers: Dictionary = {}
static var _windows: Array[Dictionary] = []
static var _chimneys: Array[Vector2] = []

## Desplazamiento que pide cada pantalla, en celdas. Se alcanza con suavidad.
var focus: Vector2 = Vector2.ZERO
## 0 = noche normal; 1 = más oscura, para leer paneles encima.
var dim: float = 0.0
## Personaje que contempla el pueblo desde la colina ([] = nadie).
var hero_frames: Array[Texture2D] = []

var _t: float = 0.0
var _pan: Vector2 = Vector2.ZERO
var _dim: float = 0.0
var _stars: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _comet: float = -4.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = 918247
	for i: int in range(110):
		var tint: float = rng.randf()
		_stars.append({
			"p": Vector2(float(rng.randi_range(0, W)), float(rng.randi_range(0, 112))),
			"phase": rng.randf() * TAU, "speed": rng.randf_range(0.8, 2.6), "big": rng.randf() < 0.09,
			"col": Color("#fff4ce") if tint < 0.4 else (Color("#9cf8f0") if tint < 0.7 else Color("#d8b8ff")),
		})
	for i: int in range(46):
		_motes.append({
			"p": Vector2(rng.randf_range(0.0, 320.0), rng.randf_range(90.0, 180.0)),
			"v": rng.randf_range(3.0, 9.0), "phase": rng.randf() * TAU, "firefly": i % 3 == 0,
		})


func _ready() -> void:
	if _layers.is_empty():
		_build_layers()
	_pan = focus


func _process(delta: float) -> void:
	_t += delta
	var vp: Vector2 = get_viewport_rect().size
	var mouse: Vector2 = (get_viewport().get_mouse_position() / vp).clamp(Vector2.ZERO, Vector2.ONE) - Vector2(0.5, 0.5)
	var want: Vector2 = focus + mouse * Vector2(9.0, 3.0)
	_pan = _pan.lerp(want, clampf(delta * 2.6, 0.0, 1.0))
	_dim = lerpf(_dim, dim, clampf(delta * 5.0, 0.0, 1.0))
	_comet += delta
	if _comet > 1.1:
		_comet = -randf_range(5.0, 11.0)
	for m: Dictionary in _motes:
		var p: Vector2 = m["p"]
		p.y -= float(m["v"]) * delta
		if p.y < 70.0:
			p = Vector2(randf_range(0.0, 320.0), 182.0)
		m["p"] = p
	queue_redraw()


# Esquina de una capa en celdas enteras: así ninguna capa parpadea entre píxeles.
func _at(depth: float) -> Vector2:
	return (-MARGIN - (_pan * depth).clamp(-MARGIN, MARGIN)).round()


func _layer(id: String, at: Vector2, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = _layers[id]
	draw_texture_rect(tex, Rect2(at * CELL, tex.get_size() * CELL), false, tint)


func _cell(p: Vector2, s: Vector2, col: Color) -> void:
	draw_rect(Rect2(p.floor() * CELL, s * CELL), col)


func _draw() -> void:
	if _layers.is_empty():
		return
	var sky: Vector2 = _at(0.15)
	_layer("sky", sky)
	for s: Dictionary in _stars:
		var a: float = 0.30 + 0.70 * absf(sin(_t * float(s["speed"]) + float(s["phase"])))
		var c: Color = s["col"]
		var p: Vector2 = sky + (s["p"] as Vector2)
		_cell(p, Vector2.ONE, Color(c, a))
		if bool(s["big"]):
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				_cell(p + d, Vector2.ONE, Color(c, a * 0.35))
	if _comet > 0.0:
		var head: Vector2 = sky + Vector2(60.0 + _comet * 120.0, 14.0 + _comet * 34.0)
		for i: int in range(16):
			_cell(head - Vector2(float(i) * 1.5, float(i) * 0.42), Vector2.ONE, Color(0.8, 1.0, 0.95, (1.0 - _comet) * (1.0 - float(i) / 16.0)))

	_draw_moon(_at(0.3))
	_fog(0, _at(0.4) + Vector2(0.0, 96.0), 3.0, 0.55)
	_layer("far", _at(0.55))
	_draw_windows("far", _at(0.55))
	_fog(1, _at(0.8) + Vector2(0.0, 118.0), -5.0, 0.60)
	var mid: Vector2 = _at(1.0)
	_draw_smoke(mid)
	_layer("mid", mid)
	_draw_windows("mid", mid)
	_draw_wheel(mid)
	_fog(0, _at(1.3) + Vector2(0.0, 138.0), 8.0, 0.75)
	_draw_motes(_at(1.6))
	var near: Vector2 = _at(2.0)
	_layer("near", near)
	_draw_near(near)
	if _dim > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.016, 0.045, 0.62 * _dim))
	_layer("vignette", -MARGIN)


# Luna-ojo: la pupila sigue despacio al cursor y a veces parpadea.
func _draw_moon(at: Vector2) -> void:
	var c: Vector2 = at + MOON
	var breath: float = 0.5 + 0.5 * sin(_t * 0.9)
	_layer("halo", c - Vector2(100.0, 100.0), Color(1.0, 1.0, 1.0, 0.65 + 0.25 * breath))
	# Anillo de astrolabio: runas y tornillos que giran
	for i: int in range(48):
		var a: float = _t * 0.05 + float(i) * TAU / 48.0
		var long: bool = i % 4 == 0
		var dir := Vector2.from_angle(a)
		_cell(c + dir * (MOON_R + 9.0), Vector2.ONE, Color(UiTheme.BRASS_BORDER, 0.55))
		if long:
			_cell(c + dir * (MOON_R + 11.0), Vector2(2.0, 2.0), Color(UiTheme.BRASS_BRIGHT, 0.7))
	for i: int in range(3):
		var a: float = -_t * 0.16 + float(i) * TAU / 3.0
		var p: Vector2 = c + Vector2.from_angle(a) * (MOON_R + 17.0)
		_cell(p, Vector2(2.0, 2.0), UiTheme.TESLA_CYAN)
		for k: int in range(1, 12):
			_cell(c + Vector2.from_angle(a + float(k) * 0.025) * (MOON_R + 17.0), Vector2.ONE, Color(UiTheme.TESLA_CYAN, 0.5 * (1.0 - float(k) / 12.0)))
	_layer("moon", c - Vector2(MOON_R + 2.0, MOON_R + 2.0))


func _fog(kind: int, at: Vector2, speed: float, alpha: float) -> void:
	var tex: Texture2D = _layers["fog%d" % kind]
	var w: float = float(tex.get_width())
	var x: float = floorf(fposmod(at.x + _t * speed, w)) - w
	while x < 320.0:
		draw_texture_rect(tex, Rect2(Vector2(x, at.y) * CELL, tex.get_size() * CELL), false, Color(1.0, 1.0, 1.0, alpha))
		x += w


func _draw_windows(layer: String, at: Vector2) -> void:
	for w: Dictionary in _windows:
		if w["layer"] != layer:
			continue
		var f: float = 0.80 + 0.20 * sin(_t * float(w["speed"]) + float(w["phase"]))
		if sin(_t * 0.23 + float(w["phase"]) * 3.0) > 0.93:
			f = 0.12 # alguien ha apagado la vela
		var col: Color = w["col"]
		var r: Rect2 = w["r"]
		_cell(at + r.position - Vector2.ONE, r.size + Vector2(2.0, 2.0), Color(col, 0.13 * f))
		_cell(at + r.position, r.size, Color(col.darkened(0.12), f))
		_cell(at + r.position + Vector2(0.0, r.size.y - 1.0), Vector2(r.size.x, 1.0), Color(col.darkened(0.4), f))


func _draw_smoke(at: Vector2) -> void:
	for c: int in range(_chimneys.size()):
		for i: int in range(9):
			var life: float = fposmod(_t * 0.13 + float(i) / 9.0 + float(c) * 0.31, 1.0)
			var p: Vector2 = at + _chimneys[c] + Vector2(sin(life * 5.0 + float(c)) * 3.0 + life * 9.0, -life * 34.0)
			var s: float = floorf(1.0 + life * 4.0)
			_cell(p - Vector2(s, s) * 0.5, Vector2(s, s), Color(0.52, 0.42, 0.62, 0.30 * (1.0 - life)))


# Rueda dentada de la torre: gira detrás de su eje.
func _draw_wheel(at: Vector2) -> void:
	var c: Vector2 = at + Vector2(96.0, 112.0)
	for i: int in range(24):
		var a: float = _t * 0.35 + float(i) * TAU / 24.0
		for r: float in ([8.0, 9.0, 10.0] if i % 3 == 0 else [8.0]):
			_cell(c + Vector2.from_angle(a) * r, Vector2.ONE, Color("#6b5022"))
	for i: int in range(4):
		for r: int in range(8):
			_cell(c + Vector2.from_angle(_t * 0.35 + float(i) * TAU / 4.0) * float(r), Vector2.ONE, Color("#4c3818"))
	_cell(c - Vector2.ONE, Vector2(2.0, 2.0), UiTheme.BRASS_BRIGHT)
	# Bobina Tesla en lo alto del campanario
	var top: Vector2 = at + Vector2(262.0, 70.0)
	var on: bool = fposmod(_t, 3.7) < 0.35 and sin(_t * 70.0) > -0.2
	_cell(top - Vector2.ONE, Vector2(3.0, 3.0), Color(UiTheme.TESLA_CYAN, 1.0 if on else 0.65))
	if on:
		for side: float in [-1.0, 1.0]:
			var p: Vector2 = top
			for i: int in range(9):
				p += Vector2(side * 1.6, randf_range(-1.6, 1.9))
				_cell(p, Vector2.ONE, Color(0.75, 1.0, 1.0, 1.0 - float(i) * 0.09))


func _draw_motes(at: Vector2) -> void:
	for m: Dictionary in _motes:
		var ph: float = float(m["phase"])
		var p: Vector2 = at + MARGIN + (m["p"] as Vector2) + Vector2(sin(_t * 0.8 + ph) * 5.0, 0.0)
		var fade: float = clampf((p.y - 70.0) / 45.0, 0.0, 1.0)
		if bool(m["firefly"]):
			var glow: float = maxf(0.0, sin(_t * 1.7 + ph)) * fade
			_cell(p - Vector2.ONE, Vector2(3.0, 3.0), Color(0.4, 1.0, 0.6, 0.16 * glow))
			_cell(p, Vector2.ONE, Color(0.75, 1.0, 0.7, glow))
		else:
			_cell(p, Vector2.ONE, Color(1.0, 0.62, 0.28, 0.65 * fade))


func _draw_near(at: Vector2) -> void:
	# Farol colgado del árbol seco
	var swing: float = sin(_t * 1.1) * 2.0
	var hook: Vector2 = at + Vector2(279.0, 121.0)
	var lamp: Vector2 = hook + Vector2(swing, 9.0)
	for i: int in range(9):
		_cell(hook + Vector2(swing * float(i) / 9.0, float(i)), Vector2.ONE, Color("#2c2112"))
	var fl: float = 0.85 + 0.15 * sin(_t * 9.0) * sin(_t * 5.3)
	_layer("glow", lamp + Vector2(1.0, 3.0) - Vector2(32.0, 32.0), Color(1.0, 1.0, 1.0, 0.75 * fl))
	_cell(lamp - Vector2(1.0, 0.0), Vector2(5.0, 1.0), Color("#8a672c"))
	_cell(lamp + Vector2(0.0, 1.0), Vector2(3.0, 4.0), Color("#ffd98a"))
	_cell(lamp + Vector2(1.0, 2.0), Vector2(1.0, 2.0), Color("#fffbe0"))
	_cell(lamp + Vector2(-1.0, 5.0), Vector2(5.0, 1.0), Color("#8a672c"))
	if hero_frames.is_empty():
		return
	var tex: Texture2D = hero_frames[int(_t * 3.0) % hero_frames.size()]
	var s: Vector2 = tex.get_size()
	var feet: Vector2 = at + Vector2(66.0, 157.0)
	# Dos copias desplazadas dan el filo de luz de luna; encima, el personaje en penumbra
	var r := Rect2((feet - Vector2(s.x * 0.5, s.y)) * CELL, s * CELL)
	draw_texture_rect(tex, Rect2(r.position + Vector2(CELL, 0.0), r.size), false, Color(0.75, 0.62, 1.0, 0.9))
	draw_texture_rect(tex, r, false, Color(0.50, 0.46, 0.66))


# --- Construcción ---

static func _tex(im: Image) -> Texture2D:
	return ImageTexture.create_from_image(im)


static func _build_layers() -> void:
	_layers["sky"] = _tex(_build_sky())
	_layers["halo"] = _tex(_radial(100, Color(0.55, 0.36, 0.86), 0.42, 0.42))
	_layers["glow"] = _tex(_radial(32, Color(1.0, 0.62, 0.22), 0.55, 0.0))
	_layers["moon"] = _tex(_build_moon())
	_layers["fog0"] = _tex(_build_fog(3, Color("#5d4a80")))
	_layers["fog1"] = _tex(_build_fog(8, Color("#3f6277")))
	_layers["far"] = _tex(_build_far())
	_layers["mid"] = _tex(_build_mid())
	_layers["near"] = _tex(_build_near())
	_layers["vignette"] = _tex(_build_vignette())


static func _bayer(x: int, y: int) -> float:
	const M: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
	return (float(M[(y & 3) * 4 + (x & 3)]) + 0.5) / 16.0


static func _build_sky() -> Image:
	var im: Image = UiArt.blank(W, H)
	for y: int in range(H):
		var v: float = pow(clampf(float(y) / 140.0, 0.0, 1.0), 1.25) * float(SKY.size() - 1)
		for x: int in range(W):
			var i: int = int(v)
			if v - float(i) > _bayer(x, y):
				i += 1
			im.set_pixel(x, y, SKY[clampi(i, 0, SKY.size() - 1)])
	return im


# Resplandor tramado; con hollow > 0 empieza en ese radio relativo.
static func _radial(r: int, col: Color, strength: float, hollow: float) -> Image:
	var im: Image = UiArt.blank(r * 2, r * 2)
	for y: int in range(r * 2):
		for x: int in range(r * 2):
			var d: float = Vector2(float(x - r) + 0.5, float(y - r) + 0.5).length() / float(r)
			if d >= 1.0:
				continue
			var a: float = pow(1.0 - maxf(0.0, d - hollow) / (1.0 - hollow), 2.0) * strength
			a = (floorf(a * 12.0) + (1.0 if fposmod(a * 12.0, 1.0) > _bayer(x, y) else 0.0)) / 12.0
			im.set_pixel(x, y, Color(col, a))
	return im


static func _build_moon() -> Image:
	var n: int = int(MOON_R) * 2 + 4
	var im: Image = UiArt.blank(n, n)
	var c := Vector2(float(n) * 0.5, float(n) * 0.5)
	var ramp: Array[Color] = [Color("#1b1236"), Color("#271949"), Color("#38235f"), Color("#523478"), Color("#7a5299"), Color("#b58cc0"), Color("#f0d5d8")]
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.045
	var craters: Array[Vector3] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	for i: int in range(26):
		var a: float = rng.randf() * TAU
		var d: float = sqrt(rng.randf()) * MOON_R * 0.92
		craters.append(Vector3(c.x + cos(a) * d, c.y + sin(a) * d, rng.randf_range(2.0, 8.0)))
	for y: int in range(n):
		for x: int in range(n):
			var p := Vector2(float(x) + 0.5, float(y) + 0.5)
			var q: Vector2 = (p - c) / MOON_R
			if q.length() > 1.0:
				continue
			var nz: float = sqrt(maxf(0.0, 1.0 - q.length_squared()))
			var light: float = clampf(q.x * 0.62 - q.y * 0.55 + nz * 0.28, 0.0, 1.0)
			var v: float = 0.5 + light * 4.6 + noise.get_noise_2d(p.x, p.y) * 1.3
			for cr: Vector3 in craters:
				var dd: Vector2 = p - Vector2(cr.x, cr.y)
				var dist: float = dd.length() / cr.z
				if dist < 0.8:
					v -= 0.75
				elif dist < 1.12:
					v += 0.7 * signf(dd.y - dd.x)
			if q.length() > 0.965:
				v += 1.3 * light
			var i: int = int(v)
			if v - float(i) > _bayer(x, y):
				i += 1
			im.set_pixel(x, y, ramp[clampi(i, 0, ramp.size() - 1)])
	return im


# Banda de niebla que se repite en horizontal: suma de senos de periodo entero.
static func _build_fog(seed_value: int, col: Color) -> Image:
	const FW: int = 256
	const FH: int = 44
	var im: Image = UiArt.blank(FW, FH)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var waves: Array[Vector4] = []
	for i: int in range(7):
		waves.append(Vector4(float(rng.randi_range(1, 7)), rng.randf_range(0.03, 0.22), rng.randf() * TAU, 1.0 / float(i + 2)))
	for y: int in range(FH):
		var env: float = sin(PI * float(y) / float(FH - 1))
		for x: int in range(FW):
			var s: float = 0.0
			for w: Vector4 in waves:
				s += sin(float(x) / float(FW) * TAU * w.x + float(y) * w.y + w.z) * w.w
			var a: float = clampf((0.45 + s * 0.42) * env, 0.0, 1.0) * 0.55
			a = (floorf(a * 7.0) + (1.0 if fposmod(a * 7.0, 1.0) > _bayer(x, y) else 0.0)) / 7.0
			if a > 0.0:
				im.set_pixel(x, y, Color(col, a))
	return im


static func _gable(im: Image, cx: int, base: int, half: int, h: int, col: Color) -> void:
	for y: int in range(h):
		var hw: int = int(roundf(float(half) * float(y) / float(maxi(1, h - 1))))
		UiArt.rect(im, cx - hw, base - h + y, hw * 2 + 1, 1, col)


static func _window(layer: String, x: int, y: int, w: int, h: int, col: Color) -> void:
	_windows.append({"layer": layer, "r": Rect2(float(x), float(y), float(w), float(h)), "col": col, "phase": float((x * 37 + y * 11) % 63) * 0.1, "speed": 1.2 + float(x % 5) * 0.7})


# Horizonte: sierra y catedral lejana a los lados de la luna
static func _build_far() -> Image:
	var im: Image = UiArt.blank(W, H)
	var noise := FastNoiseLite.new()
	noise.seed = 21
	noise.frequency = 0.022
	for x: int in range(W):
		var edge: float = absf(float(x) - 176.0) / 176.0
		var top: int = int(134.0 - edge * 24.0 - noise.get_noise_1d(float(x)) * 15.0 - float((x * 7) % 3))
		UiArt.rect(im, x, top, 1, H - top, FAR_COL)
		im.set_pixel(x, top, Color("#33265a"))
	for s: Array in [[34, 128, 7, 46], [48, 128, 5, 30], [58, 130, 9, 22], [300, 126, 8, 52], [286, 128, 5, 34], [316, 126, 6, 30], [214, 136, 4, 20], [132, 136, 4, 16]]:
		var cx: int = s[0]
		var hw: int = s[2]
		var top: int = int(s[1]) - int(s[3])
		UiArt.rect(im, cx - hw, top, hw * 2 + 1, H - top, FAR_COL)
		_gable(im, cx, top, hw + 1, hw * 3, FAR_COL)
		UiArt.rect(im, cx, top - hw * 3 - 4, 1, 5, FAR_COL)
		UiArt.rect(im, cx + hw, top, 1, 30, Color("#2c2150"))
		_window("far", cx, top + 6, 1, 3, Color("#e08f5a"))
		if hw > 5:
			_window("far", cx - 3, top + 14, 1, 2, Color("#c97eff"))
			_window("far", cx + 3, top + 18, 1, 2, Color("#e08f5a"))
	return im


# Pueblo de Petrichor: casas torcidas, taberna, torre del engranaje y campanario con bobina
static func _build_mid() -> Image:
	var im: Image = UiArt.blank(W, H)
	var rim := Color("#33244e")
	UiArt.rect(im, 0, 158, W, H - 158, MID_COL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# x, ancho, altura del muro, altura del tejado
	var houses: Array = [[4, 24, 22, 14], [28, 19, 32, 12], [48, 26, 19, 17], [74, 13, 27, 9], [112, 22, 21, 13], [134, 17, 15, 11], [153, 26, 17, 15], [180, 18, 24, 12], [226, 24, 24, 14], [276, 26, 29, 16], [304, 20, 21, 12], [326, 24, 34, 15]]
	for hs: Array in houses:
		var x: int = hs[0]
		var w: int = hs[1]
		var top: int = 158 - int(hs[2])
		var roof: int = hs[3]
		var cx: int = x + w / 2
		UiArt.rect(im, x, top, w, H - top, MID_COL)
		UiArt.rect(im, x + w - 1, top, 1, 20, rim)
		for y: int in range(roof):
			# Tejado con la cumbrera vencida
			var f: float = float(y) / float(roof - 1)
			var hw: float = (float(w) * 0.5 + 2.0) * pow(f, 0.8)
			var sag: float = (1.0 - f) * float(rng.seed % 3 + x % 5 - 2)
			var a: int = int(roundf(float(cx) + sag - hw))
			var b: int = int(roundf(float(cx) + sag + hw))
			UiArt.rect(im, a, top - roof + y, b - a + 1, 1, MID_COL)
			UiArt.px(im, b, top - roof + y, rim)
		if w > 18:
			var ch: int = cx - w / 4
			UiArt.rect(im, ch, top - roof - 3, 4, roof, MID_COL)
			UiArt.rect(im, ch - 1, top - roof - 4, 6, 1, rim)
			_chimneys.append(Vector2(float(ch + 2), float(top - roof - 5)))
		for wy: int in range(top + 4, 154, 8):
			for wx: int in range(x + 3, x + w - 4, 6):
				if rng.randf() < 0.55:
					_window("mid", wx, wy, 2, 3, WARM if rng.randf() < 0.8 else Color("#6fe6d8"))
	# Torre del engranaje
	UiArt.rect(im, 89, 104, 15, 60, MID_COL)
	_gable(im, 96, 104, 9, 20, MID_COL)
	UiArt.rect(im, 96, 78, 1, 8, MID_COL)
	UiArt.rect(im, 103, 104, 1, 40, rim)
	# Taberna: ancha, con buhardilla y rótulo
	UiArt.rect(im, 196, 134, 42, 40, MID_COL)
	for y: int in range(17):
		UiArt.rect(im, 193 + y / 3 * 2 - 0, 134 - y, 48 - y / 3 * 4, 1, MID_COL)
		UiArt.px(im, 193 + y / 3 * 2 + 47 - y / 3 * 4, 134 - y, rim)
	_gable(im, 207, 126, 6, 9, MID_COL)
	_window("mid", 206, 121, 2, 3, WARM)
	_chimneys.append(Vector2(228.0, 111.0))
	UiArt.rect(im, 226, 113, 5, 10, MID_COL)
	for wx: int in [200, 207, 226, 232]:
		_window("mid", wx, 141, 4, 5, WARM)
	_window("mid", 216, 143, 5, 9, Color("#ff9238"))
	UiArt.rect(im, 238, 138, 7, 1, Color("#6b5022"))
	UiArt.rect(im, 241, 139, 5, 5, Color("#8a672c"))
	UiArt.rect(im, 242, 140, 3, 3, Color("#3fd68a"))
	# Campanario de la bobina
	UiArt.rect(im, 257, 92, 11, 70, MID_COL)
	UiArt.rect(im, 255, 91, 15, 2, MID_COL)
	_gable(im, 262, 91, 6, 16, MID_COL)
	UiArt.rect(im, 262, 71, 1, 8, Color("#6b5022"))
	UiArt.rect(im, 267, 93, 1, 40, rim)
	_window("mid", 261, 98, 3, 6, Color("#c97eff"))
	# Puente entre casas y cables con banderines
	for i: int in range(28):
		var t: float = float(i) / 27.0
		UiArt.px(im, 268 + i, 104 + int(sin(t * PI) * 7.0 + t * 12.0), Color("#251a3c"))
	return im


# Primer término: colina, verja, árbol seco y lápidas
static func _build_near() -> Image:
	var im: Image = UiArt.blank(W, H)
	var rim := Color("#2a2140")
	for x: int in range(W):
		var fx: float = float(x)
		var y: float = 174.0 - 19.0 * exp(-pow((fx - 62.0) / 58.0, 2.0)) - 15.0 * exp(-pow((fx - 306.0) / 46.0, 2.0)) + sin(fx * 0.31) * 0.8
		var top: int = int(y)
		UiArt.rect(im, x, top, 1, H - top, NEAR_COL)
		im.set_pixel(x, top, rim)
		if (x * 13) % 7 < 3:
			UiArt.rect(im, x, top - 1 - (x * 5) % 3, 1, 3, NEAR_COL)
	# Verja victoriana en el centro
	for x: int in range(112, 246, 7):
		UiArt.rect(im, x, 162, 1, 14, NEAR_COL)
		UiArt.px(im, x - 1, 163, NEAR_COL)
		UiArt.px(im, x + 1, 163, NEAR_COL)
	UiArt.rect(im, 110, 166, 134, 1, NEAR_COL)
	UiArt.rect(im, 110, 171, 134, 1, NEAR_COL)
	# Lápidas junto a la colina izquierda
	for s: Array in [[22, 157, 7, 10], [94, 161, 6, 9], [36, 154, 5, 7]]:
		UiArt.rect(im, s[0], s[1], s[2], int(s[3]) + 6, NEAR_COL)
		UiArt.rect(im, int(s[0]) + 1, int(s[1]) - 1, int(s[2]) - 2, 1, NEAR_COL)
		UiArt.rect(im, int(s[0]) + int(s[2]) - 1, s[1], 1, 6, rim)
	# Árbol seco
	_branch(im, Vector2(318.0, 166.0), Vector2(311.0, 134.0), 5.0, 3.0)
	_branch(im, Vector2(311.0, 134.0), Vector2(316.0, 104.0), 3.0, 1.0)
	_branch(im, Vector2(312.0, 140.0), Vector2(290.0, 121.0), 2.5, 1.2)
	_branch(im, Vector2(290.0, 121.0), Vector2(272.0, 118.0), 1.2, 0.8)
	_branch(im, Vector2(296.0, 125.0), Vector2(288.0, 106.0), 1.2, 0.6)
	_branch(im, Vector2(312.0, 126.0), Vector2(334.0, 108.0), 2.0, 0.7)
	_branch(im, Vector2(324.0, 116.0), Vector2(328.0, 98.0), 1.0, 0.6)
	_branch(im, Vector2(314.0, 114.0), Vector2(304.0, 96.0), 1.2, 0.6)
	return im


static func _branch(im: Image, a: Vector2, b: Vector2, w0: float, w1: float) -> void:
	var n: int = int(a.distance_to(b) * 2.0)
	for i: int in range(n + 1):
		var t: float = float(i) / float(n)
		var p: Vector2 = a.lerp(b, t) + Vector2(sin(t * 9.0 + a.x) * 1.1, 0.0)
		var w: int = maxi(1, int(roundf(lerpf(w0, w1, t))))
		UiArt.rect(im, int(p.x) - w / 2, int(p.y), w, 1, NEAR_COL)


static func _build_vignette() -> Image:
	var im: Image = UiArt.blank(W, H)
	for y: int in range(H):
		for x: int in range(W):
			var q := Vector2((float(x) - 176.0) / 176.0, (float(y) - 96.0) / 96.0)
			var a: float = clampf((q.length() - 0.82) * 1.1, 0.0, 0.62)
			a = (floorf(a * 10.0) + (1.0 if fposmod(a * 10.0, 1.0) > _bayer(x, y) else 0.0)) / 10.0
			if a > 0.0:
				im.set_pixel(x, y, Color(0.02, 0.015, 0.04, a))
	return im
