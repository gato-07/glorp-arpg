class_name LevelUpFx
extends Node2D
## Subida de nivel: la luz se recoge a los pies, estalla en una columna dorada y sube en espiral
## mientras gira un sello en el suelo. Acompaña a quien sube, propio o compañero. Solo se ve.

const CHARGE: float = 0.38
const HOLD: float = 2.05
const LIFE: float = 2.9
const HEIGHT: float = 150.0
const RADIUS: float = 34.0
const GOLD: Array[Color] = [Color("#fffbe6"), Color("#ffe27a"), Color("#f2a93b"), Color("#a65a1c")]
const NODE: String = "LevelUpFx"

var level: int = 1
var is_mine: bool = true

var _time: float = 0.0
var _clock: float = 0.0
var _burst_done: bool = false
var _spray: float = 0.0
var _under: Node2D = null
var _title: Label = null


## Si ya hay uno en marcha (dos niveles seguidos), empieza de nuevo con el número nuevo.
static func play(who: Node2D, p_level: int, mine: bool = true) -> LevelUpFx:
	if who == null or not who.is_inside_tree() or not who.is_visible_in_tree():
		return null
	var old: Node = who.get_node_or_null(NODE)
	if old != null:
		old.name = NODE + "Old"
		old.queue_free()
	var fx := LevelUpFx.new()
	fx.name = NODE
	fx.level = p_level
	fx.is_mine = mine
	who.add_child(fx)
	return fx


func _ready() -> void:
	z_as_relative = false
	z_index = 21 # sobre la luz del mundo, bajo los números de daño
	UnderPaint.attach(self)
	var light := CanvasItemMaterial.new()
	light.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = light
	_title = Label.new()
	_title.text = "NIVEL %d" % level
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.size = Vector2(160.0, 28.0)
	_title.pivot_offset = _title.size * 0.5
	_title.add_theme_font_size_override("font_size", 20 if is_mine else 10)
	_title.add_theme_color_override("font_color", GOLD[1])
	_title.add_theme_color_override("font_outline_color", Color("#4a2208"))
	_title.add_theme_constant_override("outline_size", 6 if is_mine else 4)
	_title.z_index = 5
	_title.visible = false
	add_child(_title)
	LightField.glow(self, 150.0, Color(GOLD[1], 0.9), Vector2(0.0, -14.0))


func _process(delta: float) -> void:
	_time += delta
	if not _burst_done and _time >= CHARGE:
		_burst_done = true
		_burst()
	if _burst_done and _time < HOLD:
		_spray -= delta
		if _spray <= 0.0:
			_spray = 0.07
			FxParticles.burst("ember", global_position + Vector2(randf_range(-20.0, 20.0), randf_range(-4.0, 6.0)), 1, [GOLD[0], GOLD[1], GOLD[2]], 26.0)
	_place_title()
	_clock += delta
	if _clock >= 0.04:
		_clock = 0.0
		queue_redraw()
	if _time >= LIFE:
		queue_free()


func _burst() -> void:
	var at: Vector2 = global_position
	LightField.flash(self, at + Vector2(0.0, -10.0), 280.0, GOLD[1], 0.7)
	FxParticles.burst("spark", at, 26 if is_mine else 14, [GOLD[0], GOLD[1], GOLD[2]], 190.0)
	FxParticles.burst("ember", at, 16 if is_mine else 8, [GOLD[1], GOLD[2], GOLD[3]], 80.0)
	FxParticles.burst("dust", at, 12 if is_mine else 6, [Color("#d9c08a"), Color("#8d6f45")], 150.0)
	if is_mine:
		var wr: WorldRoot = get_tree().get_first_node_in_group("world_root") as WorldRoot
		if wr != null:
			wr.add_shake(5.0, Vector2.UP)


# Aparece de golpe, se asienta y sube despacio hasta apagarse.
func _place_title() -> void:
	var t: float = _time - CHARGE
	_title.visible = t >= 0.0
	if t < 0.0:
		return
	var pop: float = 1.0 + 0.9 * pow(1.0 - clampf(t / 0.22, 0.0, 1.0), 2.0)
	_title.scale = Vector2.ONE * pop
	_title.position = Vector2(-80.0, -84.0 - 10.0 * clampf(t / (LIFE - CHARGE), 0.0, 1.0))
	_title.modulate.a = _fade()


func _fade() -> float:
	return clampf((LIFE - _time) / (LIFE - HOLD), 0.0, 1.0)


## Sello del suelo, bajo los personajes (lo llama UnderPaint).
func draw_under(ci: CanvasItem) -> void:
	var a: float = _fade()
	if _time < CHARGE:
		var k: float = _time / CHARGE
		ArcaneInk.ring(ci, Vector2.ZERO, lerpf(74.0, 12.0, k * k), Color(GOLD[1], 0.25 + 0.7 * k), 2, 18, int(_time * 40.0))
		ArcaneInk.disc(ci, Vector2.ZERO, 6.0 + 12.0 * k, Color(GOLD[2], 0.5 * k))
		return
	var t: float = _time - CHARGE
	# Ondas de choque
	for i: int in range(3):
		var u: float = (t - 0.10 * float(i)) / 0.55
		if u > 0.0 and u < 1.0:
			ArcaneInk.ring(ci, Vector2.ZERO, 14.0 + 120.0 * ArcaneInk.ease_out(u), Color(GOLD[i], (1.0 - u) * 0.95), 3 - i)
	var grow: float = ArcaneInk.ease_out(clampf(t / 0.25, 0.0, 1.0))
	var turn: int = int(_time * 10.0)
	var pulse: float = 0.80 + 0.20 * sin(_time * 9.0)
	ArcaneInk.disc(ci, Vector2.ZERO, RADIUS * grow, Color(GOLD[2], 0.38 * a * pulse))
	ArcaneInk.ring(ci, Vector2.ZERO, RADIUS * grow, Color(GOLD[1], a), 2)
	ArcaneInk.ring(ci, Vector2.ZERO, (RADIUS + 5.0) * grow, Color(GOLD[2], 0.85 * a), 2, 14, turn)
	ArcaneInk.ring(ci, Vector2.ZERO, RADIUS * 0.60 * grow, Color(GOLD[0], 0.8 * a), 1, 10, -turn)
	# Ocho rayos que salen del sello
	for i: int in range(8):
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / 8.0 + _time * 0.5) * Vector2(1.0, 0.5)
		var reach: float = (RADIUS + 8.0 + (12.0 if i % 2 == 0 else 5.0) * pulse) * grow
		ArcaneInk.line(ci, dir * RADIUS * 0.72 * grow, dir * reach, Color(GOLD[1], 0.75 * a), 2 if i % 2 == 0 else 1)


func _draw() -> void:
	if _time < CHARGE:
		_draw_gather(_time / CHARGE)
		return
	var t: float = _time - CHARGE
	var a: float = _fade()
	var rise: float = ArcaneInk.ease_out(clampf(t / 0.20, 0.0, 1.0))
	_draw_column(rise, a, t)
	_draw_spiral(t, a)


func _draw_gather(k: float) -> void:
	for i: int in range(22):
		var from: float = ArcaneInk.rnd(i, 3)
		var u: float = clampf((k - from * 0.35) / 0.65, 0.0, 1.0)
		if u <= 0.0:
			continue
		var ang: float = TAU * ArcaneInk.rnd(i, 1) + u * 1.6
		var r: float = lerpf(48.0 + 40.0 * ArcaneInk.rnd(i, 2), 3.0, u * u)
		_px(Vector2(cos(ang) * r, sin(ang) * r * 0.55 - 9.0 * u), 2.0 if i % 3 == 0 else 1.0, Color(GOLD[i % 3], 0.4 + 0.6 * u))


# Haces verticales que tiemblan; el centro queda despejado para que se vea al héroe.
func _draw_column(rise: float, a: float, t: float) -> void:
	var open: float = clampf(1.0 - t / (LIFE - CHARGE), 0.0, 1.0)
	var flick: int = int(_time * 18.0)
	for i: int in range(21):
		var u: float = float(i) / 20.0 * 2.0 - 1.0
		var edge: float = absf(u)
		var tall: float = HEIGHT * rise * (0.50 + 0.50 * ArcaneInk.rnd(i, flick / 3)) * (0.40 + 0.60 * open)
		var foot: float = sqrt(maxf(0.0, 1.0 - u * u)) * 12.0
		var power: float = a * (0.16 + 0.42 * edge) * (0.60 + 0.40 * ArcaneInk.rnd(i, flick)) * (0.55 + 0.45 * open)
		_beam(roundf(u * RADIUS * 0.90), foot, tall, 4.0 if i % 3 == 0 else 2.0, power)
	# Chorros sueltos que brotan alrededor, uno tras otro
	for i: int in range(10):
		var u: float = fposmod(t * 1.5 + ArcaneInk.rnd(i, 5), 1.0)
		var ang: float = TAU * ArcaneInk.rnd(i, 6 + int(t * 1.5 + ArcaneInk.rnd(i, 5)))
		var r: float = RADIUS + 6.0 + 20.0 * ArcaneInk.rnd(i, 7)
		_beam(roundf(cos(ang) * r), roundf(sin(ang) * r * 0.5) - 24.0 * u, 34.0 * (1.0 - u) * open + 4.0, 2.0, a * 0.75 * (1.0 - u))
	if t < 0.34:
		_draw_blast(t / 0.34)


# Un haz en tramos cada vez más tenues y finos: se deshace hacia arriba.
func _beam(x: float, foot: float, tall: float, wide: float, power: float) -> void:
	var part: float = ceilf(tall / 5.0)
	for s: int in range(5):
		var w: float = maxf(1.0, wide - float(s / 2))
		var tone: Color = GOLD[0] if s == 0 else GOLD[1] if s < 3 else GOLD[2]
		draw_rect(Rect2(x - floorf(w * 0.5), roundf(foot) - part * float(s + 1), w, part), Color(tone, power * (1.0 - 0.19 * float(s))))


# Estallido: un huso de luz que se estrecha y rayos en todas direcciones.
func _draw_blast(k: float) -> void:
	var f: float = 1.0 - k
	for s: int in range(42):
		var h: float = float(s) / 41.0
		var top: float = roundf(8.0 - (HEIGHT + 20.0) * float(s + 1) / 42.0)
		var low: float = roundf(8.0 - (HEIGHT + 20.0) * float(s) / 42.0)
		var w: float = roundf(RADIUS * 1.5 * f * pow(1.0 - h, 0.7)) + 2.0
		for core: int in range(2):
			var cw: float = maxf(1.0, roundf(w * (1.0 if core == 0 else 0.45)))
			draw_rect(Rect2(-cw, top, cw * 2.0, low - top), Color(GOLD[1 - core], (0.34 if core == 0 else 0.60) * f))
	for i: int in range(18):
		var dir: Vector2 = Vector2.from_angle(TAU * (float(i) + 0.5 * ArcaneInk.rnd(i, 8)) / 18.0) * Vector2(1.0, 0.72)
		var far: float = (46.0 + 62.0 * ArcaneInk.rnd(i, 9)) * ArcaneInk.ease_out(k)
		ArcaneInk.line(self, Vector2(0.0, -10.0) + dir * far * (0.25 + 0.6 * k), Vector2(0.0, -10.0) + dir * far, Color(GOLD[i % 3], f), 2)


# Dos hebras de motas que trepan enroscadas; la mitad de atrás, apagada.
func _draw_spiral(t: float, a: float) -> void:
	for strand: int in range(2):
		for i: int in range(30):
			var u: float = fposmod(float(i) / 30.0 + t * 0.62, 1.0)
			if u > t * 2.4:
				continue
			var ang: float = u * TAU * 2.4 + PI * float(strand) - t * 2.2
			var r: float = lerpf(RADIUS * 0.85, RADIUS * 0.30, u)
			var front: bool = sin(ang) > 0.0
			var p := Vector2(cos(ang) * r, sin(ang) * r * 0.35 - u * HEIGHT * 0.72)
			var tone: Color = GOLD[0] if front else GOLD[2]
			_px(p, 3.0 if front and i % 3 == 0 else 2.0, Color(tone, a * (1.0 - u * 0.75) * (1.0 if front else 0.6)))
			if front and i % 5 == 0:
				_px(p + Vector2(0.0, -2.0), 1.0, Color(GOLD[1], a * 0.8))
				_px(p + Vector2(0.0, 3.0), 1.0, Color(GOLD[1], a * 0.8))


func _px(p: Vector2, s: float, col: Color) -> void:
	draw_rect(Rect2(p.round(), Vector2(s, s)), col)
