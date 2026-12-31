class_name TitleBackdrop
extends Control
## Fondo compartido por el título, la selección y la creación de personaje: capas de píxel art
## generadas una vez (celda de 2 px, como el logotipo) con paralaje según el cursor y la pantalla.

const CELL: float = 2.0
const BASE_W: int = 352 # ancho en el que están escritas las coordenadas del pueblo
const PAD: int = 32 # sobrante a cada lado para que la cámara viaje entre pantallas
const W: int = BASE_W + PAD * 2
const H: int = 192
const MARGIN: Vector2 = Vector2(16.0, 6.0)
const REACH_X: float = 48.0
const LOOK_UP: float = 70.0 # la cámara puede mirar al cielo: los planos solo bajan
const TWINKLES: int = 26 # las demás estrellas van pintadas en el cielo
const RING_FRAMES: int = 30
const WHEEL_FRAMES: int = 24
## Sitios del canal por donde asoma el glorp vivo
const LAIRS: Array[float] = [150.0, 206.0, 178.0, 232.0]
const LAIR_TIME: float = 9.0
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
## Altura extra de la cámara, en celdas: negativo mira al cielo (la grúa de la presentación).
var crane: float = 0.0

var _t: float = 0.0
var _pan: Vector2 = Vector2.ZERO
var _dim: float = 0.0
var _stars: Array[Dictionary] = []
var _motes: Array[Dictionary] = []
var _comet: float = -4.0
var _bubbles: Array[Dictionary] = []
var _lair: int = 0
var _lair_t: float = 2.0
var _awe: float = 0.0
var _eye: Vector2 = Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rng := RandomNumberGenerator.new()
	rng.seed = 918247
	for i: int in range(TWINKLES):
		_stars.append({
			"p": Vector2(float(rng.randi_range(-PAD, W)), float(rng.randi_range(0, 112))),
			"phase": rng.randf() * TAU, "speed": rng.randf_range(0.8, 2.6), "big": i % 3 == 0, "col": _star_color(rng.randf()),
		})
	for i: int in range(36):
		_motes.append({
			"p": Vector2(rng.randf_range(0.0, 320.0), rng.randf_range(90.0, 180.0)),
			"v": rng.randf_range(3.0, 9.0), "phase": rng.randf() * TAU, "firefly": i % 3 == 0,
		})
	for i: int in range(9):
		_bubbles.append({"x": rng.randf_range(100.0, 260.0), "life": rng.randf(), "speed": rng.randf_range(0.35, 0.8)})


static func _star_color(tint: float) -> Color:
	return Color("#fff4ce") if tint < 0.4 else (Color("#9cf8f0") if tint < 0.7 else Color("#d8b8ff"))


func _ready() -> void:
	if _layers.is_empty():
		_build_layers()
	_pan = focus + Vector2(0.0, crane)


## Salta a su sitio sin recorrido (sin movimiento de cámara, o al empezar).
func snap() -> void:
	_pan = focus + Vector2(0.0, crane)
	_dim = dim


## El glorp vivo se asoma de golpe y todo burbujea.
func excite() -> void:
	_awe = 1.0
	_lair_t = minf(_lair_t, LAIR_TIME * 0.35) if _peek() > 0.3 else LAIR_TIME * 0.08


func _process(delta: float) -> void:
	_t += delta
	var vp: Vector2 = get_viewport_rect().size
	var mouse: Vector2 = (get_viewport().get_mouse_position() / vp).clamp(Vector2.ZERO, Vector2.ONE) - Vector2(0.5, 0.5)
	if CameraDirector.is_enabled():
		_pan = _pan.lerp(focus + Vector2(0.0, crane) + mouse * Vector2(9.0, 3.0), 1.0 - exp(-delta * 4.6))
	else:
		_pan = Vector2.ZERO
	_eye = _eye.lerp(mouse, clampf(delta * 6.0, 0.0, 1.0))
	_awe = maxf(0.0, _awe - delta * 0.5)
	_lair_t += delta
	if _lair_t >= LAIR_TIME:
		_lair_t = 0.0
		_lair = (_lair + 1 + randi() % (LAIRS.size() - 1)) % LAIRS.size()
	for b: Dictionary in _bubbles:
		b["life"] = float(b["life"]) + delta * float(b["speed"]) * (1.0 + _awe * 2.0)
		if float(b["life"]) >= 1.0:
			b["life"] = 0.0
			b["x"] = randf_range(100.0, 260.0)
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
	return (-MARGIN - (_pan * depth).clamp(Vector2(-REACH_X, -LOOK_UP), Vector2(REACH_X, MARGIN.y))).round()


# Plano completo: su textura empieza PAD celdas antes que las coordenadas del pueblo.
func _plane(id: String, at: Vector2, tint: Color = Color.WHITE) -> void:
	_layer(id, at - Vector2(float(PAD), 0.0), tint)


func _layer(id: String, at: Vector2, tint: Color = Color.WHITE) -> void:
	var tex: Texture2D = _layers[id]
	draw_texture_rect(tex, Rect2(at * CELL, tex.get_size() * CELL), false, tint)


func _cell(p: Vector2, s: Vector2, col: Color) -> void:
	draw_rect(Rect2(p.floor() * CELL, s * CELL), col)


func _draw() -> void:
	if _layers.is_empty():
		return
	var sky: Vector2 = _at(0.15)
	sky.y = clampf(sky.y, -MARGIN.y * 2.0, 0.0)
	_plane("sky", sky)
	for s: Dictionary in _stars:
		var a: float = 0.30 + 0.70 * absf(sin(_t * float(s["speed"]) + float(s["phase"])))
		var c: Color = s["col"]
		var p: Vector2 = sky + (s["p"] as Vector2)
		if bool(s["big"]):
			_cell(p + Vector2.UP, Vector2(1.0, 3.0), Color(c, a * 0.35))
			_cell(p + Vector2.LEFT, Vector2(3.0, 1.0), Color(c, a * 0.35))
		_cell(p, Vector2.ONE, Color(c, a))
	_draw_aurora(_at(0.22))
	if _comet > 0.0:
		var head: Vector2 = sky + Vector2(60.0 + _comet * 120.0, 14.0 + _comet * 34.0)
		for i: int in range(16):
			_cell(head - Vector2(float(i) * 1.5, float(i) * 0.42), Vector2.ONE, Color(0.8, 1.0, 0.95, (1.0 - _comet) * (1.0 - float(i) / 16.0)))

	_draw_moon(_at(0.3))
	_plane("peaks", _at(0.4))
	_fog(0, _at(0.45) + Vector2(0.0, 96.0), 3.0, 0.50)
	_plane("far", _at(0.6))
	_draw_windows("far", _at(0.6))
	_fog(1, _at(0.8) + Vector2(0.0, 118.0), -5.0, 0.60)
	var mid: Vector2 = _at(1.0)
	_draw_smoke(mid)
	_plane("mid", mid)
	_draw_windows("mid", mid)
	_draw_wheel(mid)
	_draw_canal(_at(1.3))
	_fog(0, _at(1.5) + Vector2(0.0, 146.0), 8.0, 0.55)
	_draw_motes(_at(1.6))
	var near: Vector2 = _at(2.0)
	_plane("near", near)
	_draw_near(near)
	_plane("front", _at(2.8))
	if _dim > 0.01:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.016, 0.045, 0.62 * _dim))
	_layer("vignette", -MARGIN)


func _draw_aurora(at: Vector2) -> void:
	var tex: Texture2D = _layers["aurora"]
	const STRIP: float = 8.0
	for i: int in range(40):
		var u: float = fposmod(float(i) * STRIP - at.x * 0.5 + floorf(_t * 2.0), 256.0 - STRIP)
		var y: float = at.y + 18.0 + roundf(sin(_t * 0.35 + float(i) * 0.24) * 5.0)
		draw_texture_rect_region(tex, Rect2(Vector2(float(i) * STRIP, y) * CELL, Vector2(STRIP, 46.0) * CELL), Rect2(floorf(u), 0.0, STRIP, 46.0), Color(1.0, 1.0, 1.0, 0.62 + 0.18 * sin(_t * 0.6 + float(i) * 0.33)))


# Cuánto asoma el glorp vivo: 0 bajo la superficie, 1 fuera.
func _peek() -> float:
	var u: float = _lair_t / LAIR_TIME
	return smoothstep(0.04, 0.12, u) * (1.0 - smoothstep(0.84, 0.95, u))


# Canal de glorp delante del pueblo: corriente, desagües, burbujas y lo que vive dentro
func _draw_canal(at: Vector2) -> void:
	var top: float = at.y + 157.0
	_plane("canal_glow", Vector2(at.x, top - 46.0), Color(1.0, 1.0, 1.0, 0.75 + 0.15 * sin(_t * 1.3) + 0.25 * _awe))
	for i: int in range(2):
		var p: Vector2 = at + Vector2([128.0, 246.0][i], 146.0)
		_cell(p + Vector2(-3.0, -5.0), Vector2(9.0, 6.0), Color("#0c0a14"))
		_cell(p + Vector2(-2.0, -4.0), Vector2(7.0, 1.0), Color("#4c3818"))
		_layer("fall%d" % (int(_t * 11.0) % 4), p + Vector2(-2.0, -1.0))
	var peek: float = _peek()
	var c := Vector2(at.x + LAIRS[_lair], top + 2.0 + roundf((1.0 - peek) * 22.0))
	if peek > 0.0:
		_draw_live(c)
	_plane("canal%d" % (int(_t * 6.0) % TitleScenery.CANAL_FRAMES), Vector2(at.x, top))
	if peek > 0.0 and peek < 1.0:
		for i: int in range(5): # salpicadura al entrar y salir
			_cell(Vector2(c.x - 14.0 + float(i) * 7.0, top - 1.0 - absf(sin(_t * 13.0 + float(i) * 2.0)) * 4.0), Vector2(2.0, 1.0), Color("#7df5b4"))
	for b: Dictionary in _bubbles:
		var life: float = b["life"]
		var p := Vector2(at.x + float(b["x"]), top + 9.0 - life * 9.0)
		if life > 0.9:
			_cell(p + Vector2(-2.0, -1.0), Vector2(1.0, 1.0), Color("#c4ffd9"))
			_cell(p + Vector2(3.0, -1.0), Vector2(1.0, 1.0), Color("#c4ffd9"))
		else:
			var s: float = 1.0 + floorf(life * 2.5)
			_cell(p, Vector2(s, s), Color("#7df5b4"))


func _draw_live(foot: Vector2) -> void:
	var s := Vector2(TitleScenery.LIVE)
	_layer("goo_glow", foot - Vector2(44.0, 56.0), Color(1.0, 1.0, 1.0, 0.65))
	var at := Vector2(foot.x - s.x * 0.5, foot.y - s.y + 5.0).round()
	_layer("live%d" % (int(_t * 5.0) % 6), at)
	var blink: bool = fposmod(_t, 3.7) < 0.14
	var wide: float = 1.0 if _awe > 0.2 else 0.0
	for side: float in [-1.0, 1.0]:
		_draw_goo_eye(at + Vector2(16.0 + side * 6.0, 12.0), 3.0 + wide, blink)
	# Boca: una raya, o una O cuando algo le sorprende
	if wide > 0.0:
		_cell(at + Vector2(15.0, 18.0), Vector2(4.0, 3.0), Color("#07130f"))
	else:
		_cell(at + Vector2(13.0, 18.0), Vector2(8.0, 1.0), Color("#07130f"))


func _draw_goo_eye(c: Vector2, r: float, shut: bool) -> void:
	if shut:
		_cell(c - Vector2(r, 0.0), Vector2(r * 2.0, 1.0), Color("#07130f"))
		return
	_cell(c - Vector2(r - 1.0, r), Vector2(r * 2.0 - 2.0, r * 2.0), Color("#f4ecd0"))
	_cell(c - Vector2(r, r - 1.0), Vector2(r * 2.0, r * 2.0 - 2.0), Color("#f4ecd0"))
	_cell(c + Vector2(roundf(_eye.x * r * 2.0) - 1.0, roundf(_eye.y * r * 1.6) - 1.0), Vector2(2.0, 3.0), Color("#0c0a12"))


# Luna-ojo: la pupila sigue despacio al cursor y a veces parpadea.
func _draw_moon(at: Vector2) -> void:
	var c: Vector2 = at + MOON
	var breath: float = 0.5 + 0.5 * sin(_t * 0.9)
	_layer("halo", c - Vector2(100.0, 100.0), Color(1.0, 1.0, 1.0, 0.65 + 0.25 * breath))
	# Anillo de astrolabio: runas y tornillos que giran
	var r: float = MOON_R + 14.0
	_layer("ring%d" % (int(_t * 0.05 / (TAU / 12.0) * float(RING_FRAMES)) % RING_FRAMES), c - Vector2(r, r))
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
		for i: int in range(5):
			var life: float = fposmod(_t * 0.13 + float(i) / 5.0 + float(c) * 0.31, 1.0)
			var p: Vector2 = at + _chimneys[c] + Vector2(sin(life * 5.0 + float(c)) * 3.0 + life * 9.0, -life * 34.0)
			var s: float = floorf(1.0 + life * 4.0)
			_cell(p - Vector2(s, s) * 0.5, Vector2(s, s), Color(0.52, 0.42, 0.62, 0.30 * (1.0 - life)))


# Rueda dentada de la torre: gira detrás de su eje.
func _draw_wheel(at: Vector2) -> void:
	var turn: int = int(_t * 0.35 / (TAU / 4.0) * float(WHEEL_FRAMES)) % WHEEL_FRAMES
	_layer("wheel%d" % turn, at + Vector2(96.0 - 12.0, 112.0 - 12.0))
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
	var feet: Vector2 = at + Vector2(66.0, 157.0)
	_draw_pet(at + Vector2(88.0, 159.0))
	if hero_frames.is_empty():
		return
	var tex: Texture2D = hero_frames[int(_t * 3.0) % hero_frames.size()]
	var s: Vector2 = tex.get_size()
	# Filo de luna a un lado, reflejo del glorp al otro; encima, el personaje
	var r := Rect2((feet - Vector2(s.x * 0.5, s.y)) * CELL, s * CELL)
	draw_texture_rect(tex, Rect2(r.position + Vector2(CELL, 0.0), r.size), false, Color(0.45, 1.6, 1.0, 0.9))
	draw_texture_rect(tex, Rect2(r.position + Vector2(0.0, -CELL), r.size), false, Color(1.3, 1.1, 1.8, 0.8))
	draw_texture_rect(tex, r, false, Color(0.80, 0.77, 0.94))


# Pegote de glorp que acompaña al héroe: respira, da saltitos y lo mira todo
func _draw_pet(foot: Vector2) -> void:
	var hop: float = fposmod(_t, 4.2)
	var up: float = roundf(absf(sin(hop / 0.9 * PI * 2.0)) * 5.0) if hop < 0.9 or _awe > 0.4 else 0.0
	_layer("goo_glow", foot - Vector2(44.0, 50.0), Color(1.0, 1.0, 1.0, 0.70 + 0.12 * sin(_t * 2.1)))
	var s := Vector2(TitleScenery.PET)
	var at := Vector2(foot.x - s.x * 0.5, foot.y - s.y - up).round()
	_layer("pet%d" % (int(_t * 5.0) % 4), at)
	var blink: bool = fposmod(_t + 1.0, 2.9) < 0.12
	for side: float in [-1.0, 1.0]:
		var e: Vector2 = at + Vector2(7.0 + side * 2.0, 6.0)
		_cell(e, Vector2(2.0, 1.0 if blink else 3.0), Color("#07130f") if blink else Color("#f4ecd0"))
		if not blink:
			_cell(e + Vector2(1.0 if _eye.x > 0.0 else 0.0, 1.0), Vector2(1.0, 1.0 if _eye.y < 0.1 else 2.0), Color("#0c0a12"))


# --- Construcción ---

static func _tex(im: Image) -> Texture2D:
	return ImageTexture.create_from_image(im)


# Cada textura se pinta por separado, repartidas entre los hilos; el pueblo no, porque apunta sus ventanas.
static func _build_layers() -> void:
	var jobs: Dictionary = {
		"sky": _build_sky, "moon": _build_moon, "near": _build_near, "vignette": _build_vignette,
		"halo": _radial.bind(100, Color(0.55, 0.36, 0.86), 0.42, 0.42),
		"glow": _radial.bind(32, Color(1.0, 0.62, 0.22), 0.55, 0.0),
		"fog0": _build_fog.bind(3, Color("#5d4a80")), "fog1": _build_fog.bind(8, Color("#3f6277")),
	}
	for i: int in range(RING_FRAMES):
		jobs["ring%d" % i] = _build_ring.bind(float(i) / float(RING_FRAMES) * TAU / 12.0)
	for i: int in range(WHEEL_FRAMES):
		jobs["wheel%d" % i] = _build_wheel.bind(float(i) / float(WHEEL_FRAMES) * TAU / 4.0)
	jobs.merge(TitleScenery.jobs(W, H, PAD))
	var names: Array = jobs.keys()
	var made: Array[Image] = []
	made.resize(names.size())
	var task: int = WorkerThreadPool.add_group_task(func(i: int) -> void: made[i] = (jobs[names[i]] as Callable).call(), names.size(), -1, true, "Portada")
	_windows.clear()
	_chimneys.clear()
	var far: Image = _build_far()
	var mid: Image = _build_mid()
	_bake_windows({"far": far, "mid": mid})
	WorkerThreadPool.wait_for_group_task_completion(task)
	_layers["far"] = _tex(far)
	_layers["mid"] = _tex(mid)
	for i: int in range(names.size()):
		_layers[names[i]] = _tex(made[i])


# Rectángulo y píxel en las coordenadas del pueblo (la textura lleva PAD de más por la izquierda)
static func _r(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	UiArt.rect(im, x + PAD, y, w, h, c)


static func _p(im: Image, x: int, y: int, c: Color) -> void:
	UiArt.px(im, x + PAD, y, c)


# Tres de cada cuatro ventanas quedan pintadas en su plano; solo el resto titila.
static func _bake_windows(images: Dictionary) -> void:
	var live: Array[Dictionary] = []
	for i: int in range(_windows.size()):
		var w: Dictionary = _windows[i]
		if i % 4 == 0:
			live.append(w)
			continue
		var im: Image = images[w["layer"]]
		var r := Rect2i(w["r"] as Rect2)
		var col: Color = w["col"]
		var halo: Rect2i = r.grow(1)
		for y: int in range(halo.position.y, halo.end.y):
			for x: int in range(halo.position.x + PAD, halo.end.x + PAD):
				if x >= 0 and x < W and y >= 0 and y < H:
					im.set_pixel(x, y, im.get_pixel(x, y).lerp(col, 0.13))
		_r(im, r.position.x, r.position.y, r.size.x, r.size.y, col.darkened(0.16))
		_r(im, r.position.x, r.end.y - 1, r.size.x, 1, col.darkened(0.4))
	_windows = live


static func _build_ring(turn: float) -> Image:
	var half: int = int(MOON_R) + 14
	var im: Image = UiArt.blank(half * 2, half * 2)
	var c := Vector2(float(half), float(half))
	for i: int in range(48):
		var dir := Vector2.from_angle(turn + float(i) * TAU / 48.0)
		var p := Vector2i(c + dir * (MOON_R + 9.0))
		UiArt.px(im, p.x, p.y, Color(UiTheme.BRASS_BORDER, 0.55))
		if i % 4 == 0:
			p = Vector2i(c + dir * (MOON_R + 11.0))
			UiArt.rect(im, p.x, p.y, 2, 2, Color(UiTheme.BRASS_BRIGHT, 0.7))
	return im


static func _build_wheel(turn: float) -> Image:
	var im: Image = UiArt.blank(24, 24)
	var c := Vector2(12.0, 12.0)
	for i: int in range(48):
		var a: float = turn + float(i) * TAU / 48.0
		for r: float in ([8.0, 9.0, 10.0] if i % 6 < 2 else [8.0]):
			var p := Vector2i(c + Vector2.from_angle(a) * r)
			UiArt.px(im, p.x, p.y, Color("#8a672c"))
	for i: int in range(4):
		for r: int in range(8):
			var p := Vector2i(c + Vector2.from_angle(turn + float(i) * TAU / 4.0) * float(r))
			UiArt.px(im, p.x, p.y, Color("#6b5022"))
	UiArt.rect(im, 11, 11, 2, 2, UiTheme.BRASS_BRIGHT)
	return im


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
	var rng := RandomNumberGenerator.new()
	rng.seed = 918247
	for i: int in range(120):
		var c := Color(_star_color(rng.randf()), rng.randf_range(0.25, 0.9))
		var p := Vector2i(rng.randi_range(0, W - 1), rng.randi_range(0, 116))
		im.set_pixel(p.x, p.y, im.get_pixel(p.x, p.y).blend(c))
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
		_r(im, cx - hw, base - h + y, hw * 2 + 1, 1, col)


static func _window(layer: String, x: int, y: int, w: int, h: int, col: Color) -> void:
	_windows.append({"layer": layer, "r": Rect2(float(x), float(y), float(w), float(h)), "col": col, "phase": float(posmod(x * 37 + y * 11, 63)) * 0.1, "speed": 1.2 + float(posmod(x, 5)) * 0.7})


# Horizonte: sierra y catedral lejana a los lados de la luna
static func _build_far() -> Image:
	var im: Image = UiArt.blank(W, H)
	var noise := FastNoiseLite.new()
	noise.seed = 21
	noise.frequency = 0.022
	for x: int in range(-PAD, W - PAD):
		var edge: float = absf(float(x) - 176.0) / 176.0
		var top: int = int(134.0 - edge * 24.0 - noise.get_noise_1d(float(x)) * 15.0 - float(posmod(x * 7, 3)))
		_r(im, x, top, 1, H - top, FAR_COL)
		_p(im, x, top, Color("#33265a"))
	for s: Array in [[34, 128, 7, 46], [48, 128, 5, 30], [58, 130, 9, 22], [300, 126, 8, 52], [286, 128, 5, 34], [316, 126, 6, 30], [-14, 126, 7, 40], [368, 126, 7, 44], [214, 136, 4, 20], [132, 136, 4, 16]]:
		var cx: int = s[0]
		var hw: int = s[2]
		var top: int = int(s[1]) - int(s[3])
		_r(im, cx - hw, top, hw * 2 + 1, H - top, FAR_COL)
		_gable(im, cx, top, hw + 1, hw * 3, FAR_COL)
		_r(im, cx, top - hw * 3 - 4, 1, 5, FAR_COL)
		_r(im, cx + hw, top, 1, 30, Color("#2c2150"))
		_window("far", cx, top + 6, 1, 3, Color("#e08f5a"))
		if hw > 5:
			_window("far", cx - 3, top + 14, 1, 2, Color("#c97eff"))
			_window("far", cx + 3, top + 18, 1, 2, Color("#e08f5a"))
	return im


# Pueblo de Petrichor: casas torcidas, taberna, torre del engranaje y campanario con bobina
static func _build_mid() -> Image:
	var im: Image = UiArt.blank(W, H)
	var rim := Color("#33244e")
	_r(im, -PAD, 158, W, H - 158, MID_COL)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	# x, ancho, altura del muro, altura del tejado
	var houses: Array = [[-30, 22, 26, 13], [-8, 14, 18, 10], [350, 22, 22, 13], [370, 18, 30, 12], [4, 24, 22, 14], [28, 19, 32, 12], [48, 26, 19, 17], [74, 13, 27, 9], [112, 22, 21, 13], [134, 17, 15, 11], [153, 26, 17, 15], [180, 18, 24, 12], [226, 24, 24, 14], [276, 26, 29, 16], [304, 20, 21, 12], [326, 24, 34, 15]]
	for hs: Array in houses:
		var x: int = hs[0]
		var w: int = hs[1]
		var top: int = 158 - int(hs[2])
		var roof: int = hs[3]
		var cx: int = x + w / 2
		_r(im, x, top, w, H - top, MID_COL)
		_r(im, x + w - 1, top, 1, 20, rim)
		for y: int in range(roof):
			# Tejado con la cumbrera vencida
			var f: float = float(y) / float(roof - 1)
			var hw: float = (float(w) * 0.5 + 2.0) * pow(f, 0.8)
			var sag: float = (1.0 - f) * float(rng.seed % 3 + posmod(x, 5) - 2)
			var a: int = int(roundf(float(cx) + sag - hw))
			var b: int = int(roundf(float(cx) + sag + hw))
			_r(im, a, top - roof + y, b - a + 1, 1, MID_COL)
			_p(im, b, top - roof + y, rim)
		if w > 18:
			var ch: int = cx - w / 4
			_r(im, ch, top - roof - 3, 4, roof, MID_COL)
			_r(im, ch - 1, top - roof - 4, 6, 1, rim)
			_chimneys.append(Vector2(float(ch + 2), float(top - roof - 5)))
		for wy: int in range(top + 4, 154, 8):
			for wx: int in range(x + 3, x + w - 4, 6):
				if rng.randf() < 0.55:
					_window("mid", wx, wy, 2, 3, WARM if rng.randf() < 0.8 else Color("#6fe6d8"))
	# Torre del engranaje
	_r(im, 89, 104, 15, 60, MID_COL)
	_gable(im, 96, 104, 9, 20, MID_COL)
	_r(im, 96, 78, 1, 8, MID_COL)
	_r(im, 103, 104, 1, 40, rim)
	# Taberna: ancha, con buhardilla y rótulo
	_r(im, 196, 134, 42, 40, MID_COL)
	for y: int in range(17):
		_r(im, 193 + y / 3 * 2 - 0, 134 - y, 48 - y / 3 * 4, 1, MID_COL)
		_p(im, 193 + y / 3 * 2 + 47 - y / 3 * 4, 134 - y, rim)
	_gable(im, 207, 126, 6, 9, MID_COL)
	_window("mid", 206, 121, 2, 3, WARM)
	_chimneys.append(Vector2(228.0, 111.0))
	_r(im, 226, 113, 5, 10, MID_COL)
	for wx: int in [200, 207, 226, 232]:
		_window("mid", wx, 141, 4, 5, WARM)
	_window("mid", 216, 143, 5, 9, Color("#ff9238"))
	_r(im, 238, 138, 7, 1, Color("#6b5022"))
	_r(im, 241, 139, 5, 5, Color("#8a672c"))
	_r(im, 242, 140, 3, 3, Color("#3fd68a"))
	# Campanario de la bobina
	_r(im, 257, 92, 11, 70, MID_COL)
	_r(im, 255, 91, 15, 2, MID_COL)
	_gable(im, 262, 91, 6, 16, MID_COL)
	_r(im, 262, 71, 1, 8, Color("#6b5022"))
	_r(im, 267, 93, 1, 40, rim)
	_window("mid", 261, 98, 3, 6, Color("#c97eff"))
	# Puente entre casas y cables con banderines
	for i: int in range(28):
		var t: float = float(i) / 27.0
		_p(im, 268 + i, 104 + int(sin(t * PI) * 7.0 + t * 12.0), Color("#251a3c"))
	return im


# Primer término: colina, verja, árbol seco y lápidas
static func _build_near() -> Image:
	var im: Image = UiArt.blank(W, H)
	var rim := Color("#2a2140")
	for x: int in range(-PAD, W - PAD):
		var fx: float = float(x)
		var y: float = 174.0 - 19.0 * exp(-pow((fx - 62.0) / 58.0, 2.0)) - 15.0 * exp(-pow((fx - 306.0) / 46.0, 2.0)) + sin(fx * 0.31) * 0.8
		var top: int = int(y)
		_r(im, x, top, 1, H - top, NEAR_COL)
		_p(im, x, top, rim)
		if posmod(x * 13, 7) < 3:
			_r(im, x, top - 1 - posmod(x * 5, 3), 1, 3, NEAR_COL)
	# Verja victoriana en el centro
	for x: int in range(112, 246, 7):
		_r(im, x, 162, 1, 14, NEAR_COL)
		_p(im, x - 1, 163, NEAR_COL)
		_p(im, x + 1, 163, NEAR_COL)
	_r(im, 110, 166, 134, 1, NEAR_COL)
	_r(im, 110, 171, 134, 1, NEAR_COL)
	# Lápidas junto a la colina izquierda
	for s: Array in [[22, 157, 7, 10], [94, 161, 6, 9], [36, 154, 5, 7]]:
		_r(im, s[0], s[1], s[2], int(s[3]) + 6, NEAR_COL)
		_r(im, int(s[0]) + 1, int(s[1]) - 1, int(s[2]) - 2, 1, NEAR_COL)
		_r(im, int(s[0]) + int(s[2]) - 1, s[1], 1, 6, rim)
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
		_r(im, int(p.x) - w / 2, int(p.y), w, 1, NEAR_COL)


static func _build_vignette() -> Image:
	var im: Image = UiArt.blank(BASE_W, H)
	for y: int in range(H):
		for x: int in range(BASE_W):
			var q := Vector2((float(x) - 176.0) / 176.0, (float(y) - 96.0) / 96.0)
			var a: float = clampf((q.length() - 0.82) * 1.1, 0.0, 0.62)
			a = (floorf(a * 10.0) + (1.0 if fposmod(a * 10.0, 1.0) > _bayer(x, y) else 0.0)) / 10.0
			if a > 0.0:
				im.set_pixel(x, y, Color(0.02, 0.015, 0.04, a))
	return im
