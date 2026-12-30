class_name FxParticles
extends Node2D
## Partículas del mundo en un solo nodo: las de cada fuente de luz (brasas y humo del fuego, esporas,
## destellos de cristal, chispas eléctricas, polillas...) y las que sueltan los golpes y habilidades.
## Van a pasos fijos y en píxeles enteros, con inercia, altura, gravedad y rebote. Tienen tope.

const MAX_ALIVE: int = 420
## Hueco reservado a los golpes: el ambiente nunca los deja sin sitio.
const MAX_AMBIENT: int = 170
const MAX_SOURCES: int = 16
const STEP: float = 1.0 / 30.0
const SCAN_EVERY: float = 0.25
const GRAVITY: float = 300.0
## Con tantas vivas se ahorran las de puro adorno (estela y roce de proyectil).
const BUSY: int = 130
const MAX_PUFFS: int = 4
## Brasas que hacen falta para que la luz de un puñado llegue a su tope.
const PUFF_FULL: float = 9.0

const HOT: Array = [Color("#fff3b8"), Color("#ffc850"), Color("#ff8a30"), Color("#d8481c"), Color("#6e2418")]
const SMOKE: Array = [Color("#4a4450"), Color("#5c5664"), Color("#6c6674")]
const DUST: Array = [Color("#c9b28a"), Color("#8c7458"), Color("#5c4a3c")]
const VOLT: Array = [Color("#ffffff"), Color("#eaff90"), Color("#a8d83a"), Color("#4c7420")]
const TESLA: Array = [Color("#ffffff"), Color("#a8f4ff"), Color("#42cdf5"), Color("#1c6a90")]
const FROST: Array = [Color("#ffffff"), Color("#cdf0ff"), Color("#84c8f0"), Color("#4888b8")]
const SPORE: Array = [Color("#c8ffe0"), Color("#6ceaac"), Color("#38a87c"), Color("#1c5c4c")]

## tipo de fuente -> lista de [qué suelta, cuántas por segundo]
const EMITS: Dictionary = {
	"fire": [["ember", 3.4], ["smoke", 1.5]],
	"torch": [["ember", 2.4], ["smoke", 1.0]],
	"candle": [["ember", 0.9], ["wisp", 0.8]],
	"frostfire": [["ember", 2.2], ["flake", 1.6], ["smoke", 0.7]],
	"forge": [["spit", 2.6], ["ember", 2.0], ["smoke", 1.6]],
	"ember": [["ember", 1.4]],
	"chimney": [["smoke", 2.6]],
	"lamp": [["moth", 0.35]],
	"tesla": [["arc_tesla", 1.6], ["spit_tesla", 1.0]],
	"volt": [["arc_volt", 1.5], ["spit_volt", 1.4]],
	"bulb": [["arc_volt", 0.6], ["mote_volt", 1.2]],
	"signal": [["spit_volt", 0.5]],
	"shroom": [["spore", 2.6]],
	"crystal": [["glint", 1.0], ["mote_frost", 0.7]],
	"ice": [["glint", 1.0], ["flake", 1.8], ["mist", 0.7]],
	"orrery": [["mote_tesla", 1.2]],
	"arch": [["mote_violet", 1.2]],
}


class Bit:
	extends RefCounted

	var shape: int = 0
	var at: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var height: float = 0.0
	var climb: float = 0.0
	var pull: float = 0.0
	var drag: float = 0.0
	var sway: float = 0.0
	var bounce: float = 0.0
	var life: float = 1.0
	var total: float = 1.0
	var size: float = 1.0
	var colors: Array = HOT
	var alpha: float = 1.0
	var phase: float = 0.0
	var ambient: bool = false
	## Puñado al que pertenece, si alumbra.
	var puff: Puff = null


## Brasas o chispas de un mismo golpe: dan UNA luz, en medio de las que quedan vivas.
class Puff:
	extends RefCounted

	var at: Vector2 = Vector2.ZERO
	var color: Color = Color.WHITE
	var radius: float = 30.0
	var power: float = 0.0
	var sum: Vector2 = Vector2.ZERO
	var spread: float = 0.0
	var heat: float = 0.0


enum { DOT, STREAK, PUFF, GLINT, ARC, MOTH, SHARD, CLOUD }

static var _live: FxParticles = null

var _bits: Array[Bit] = []
var _spare: Array[Bit] = []
var _ambient: int = 0
var _sources: Array[LightSources.Source] = []
var _seen: Array[LightSources.Source] = []
var _scan: float = 0.0
var _clock: float = 0.0
var _dim: float = 1.0
var _puffs: Array[Puff] = []


func _init() -> void:
	z_index = 18


func _enter_tree() -> void:
	_live = self


func _exit_tree() -> void:
	if _live == self:
		_live = null


func build(sources: Array[LightSources.Source], dark: bool) -> void:
	_sources = sources
	_seen.clear()
	_scan = 0.0
	_dim = 0.55 if dark else 1.0
	clear()


func clear() -> void:
	_bits.clear()
	_puffs.clear()
	_ambient = 0
	queue_redraw()


func alive() -> int:
	return _bits.size()


static func crowded() -> bool:
	return is_instance_valid(_live) and _live._bits.size() > BUSY


## Puñados encendidos, para que LightField los alumbre.
static func embers() -> Array[Puff]:
	return _live._puffs if is_instance_valid(_live) else ([] as Array[Puff])


# --- Golpes y habilidades -----------------------------------------------------------------

## Suelta un puñado desde un golpe. `what`: "spark" (chispas que caen y rebotan), "ember" (pavesas
## que suben), "dust" (polvo a ras de suelo), "smoke", "shard" (esquirlas que giran) y "mote" (motas
## de magia que flotan). `dir` en cero reparte en círculo. No hace nada si no hay mundo.
static func burst(what: String, at: Vector2, count: int, colors: Array, force: float = 90.0, dir: Vector2 = Vector2.ZERO) -> void:
	if not is_instance_valid(_live) or not at.is_finite():
		return
	# Con mucho en pantalla se suelta menos, en vez de cortar de golpe
	var room: float = clampf(2.0 - 2.0 * float(_live._bits.size()) / float(MAX_ALIVE), 0.0, 1.0)
	var puff: Puff = _live._puff_for(at, colors) if count >= 3 and (what == "spark" or what == "ember") else null
	for i: int in range(int(ceilf(float(count) * room))):
		var b: Bit = _live._add()
		if b == null:
			return
		var ang: float = randf() * TAU if dir == Vector2.ZERO else dir.angle() + randf_range(-0.75, 0.75)
		b.at = at
		b.vel = Vector2(cos(ang), sin(ang) * 0.66) * force * randf_range(0.35, 1.15)
		b.colors = colors
		b.puff = puff
		match what:
			"spark":
				b.shape = STREAK
				b.climb = randf_range(20.0, 105.0)
				b.height = 5.0
				b.pull = GRAVITY
				b.bounce = 0.45
				b.drag = 1.6
				b.life = randf_range(0.30, 0.75)
				b.size = 2.0 if randf() < 0.35 else 1.0
			"ember":
				b.climb = randf_range(16.0, 58.0)
				b.pull = -10.0
				b.drag = 3.2
				b.sway = 16.0
				b.life = randf_range(0.6, 1.5)
				b.size = 2.0 if randf() < 0.2 else 1.0
			"dust":
				if i % 3 == 2: # entre el polvo saltan piedrecitas
					b.shape = SHARD
					b.climb = randf_range(35.0, 85.0)
					b.height = 1.0
					b.pull = GRAVITY
					b.bounce = 0.4
					b.drag = 0.6
					b.life = randf_range(0.45, 0.8)
				else:
					b.shape = CLOUD
					b.vel *= 1.25
					b.climb = randf_range(2.0, 9.0)
					b.drag = 5.0
					b.life = randf_range(0.45, 0.95)
					b.size = randf_range(2.0, 4.0)
					b.alpha = 0.40 * _live._dim
			"smoke":
				b.shape = PUFF
				b.vel *= 0.35
				b.climb = randf_range(12.0, 30.0)
				b.drag = 1.8
				b.sway = 7.0
				b.life = randf_range(0.6, 1.3)
				b.size = randf_range(2.0, 5.0)
				b.alpha = 0.34 * lerpf(1.0, _live._dim, 0.7)
			"shard":
				b.shape = SHARD
				b.climb = randf_range(40.0, 120.0)
				b.height = 4.0
				b.pull = GRAVITY
				b.bounce = 0.35
				b.drag = 0.8
				b.life = randf_range(0.5, 1.0)
				b.size = float(randi_range(2, 3))
			_:
				b.climb = randf_range(4.0, 22.0)
				b.drag = 3.4
				b.sway = 20.0
				b.life = randf_range(0.5, 1.2)
				b.size = 2.0 if randf() < 0.3 else 1.0
		b.total = b.life


func _add(ambient: bool = false) -> Bit:
	if _bits.size() >= MAX_ALIVE or (ambient and _ambient >= MAX_AMBIENT):
		return null
	var b: Bit = _spare.pop_back() if not _spare.is_empty() else Bit.new()
	b.shape = DOT
	b.vel = Vector2.ZERO
	b.height = 0.0
	b.climb = 0.0
	b.pull = 0.0
	b.drag = 0.0
	b.sway = 0.0
	b.bounce = 0.0
	b.size = 1.0
	b.alpha = 1.0
	b.phase = randf() * TAU
	b.ambient = ambient
	b.puff = null
	if ambient:
		_ambient += 1
	_bits.append(b)
	return b


# Un golpe junto a otro recién dado aviva su luz en vez de abrir una nueva.
func _puff_for(at: Vector2, colors: Array) -> Puff:
	for p: Puff in _puffs:
		if p.at.distance_squared_to(at) < 1600.0:
			return p
	if _puffs.size() >= MAX_PUFFS:
		return null
	var p := Puff.new()
	p.at = at
	var mid: Color = colors[mini(colors.size() - 1, colors.size() / 2)] as Color
	p.color = mid.lightened(0.15)
	_puffs.append(p)
	return p


# Los proyectiles de fuego sueltan pavesas y los eléctricos, chispas, por el camino.
func _shed(dt: float) -> void:
	for s: Array in LightField.shedding():
		if randf() > 4.0 * dt or _bits.size() > BUSY:
			continue
		var b: Bit = _add()
		if b == null:
			return
		var tone: Color = s[2]
		b.at = (s[0] as Vector2) + Vector2(randf_range(-3.0, 3.0), 7.0 + randf_range(-3.0, 3.0))
		b.height = 7.0
		b.colors = [tone.lightened(0.6), tone.lightened(0.2), tone, tone.darkened(0.5)]
		b.vel = Vector2(randf_range(-12.0, 12.0), randf_range(-6.0, 6.0))
		if s[1] == "blaze":
			b.climb = randf_range(4.0, 20.0)
			b.pull = -8.0
			b.sway = 12.0
			b.life = randf_range(0.35, 0.8)
		else:
			b.shape = STREAK
			b.vel *= 3.0
			b.climb = randf_range(5.0, 40.0)
			b.pull = GRAVITY
			b.bounce = 0.4
			b.life = randf_range(0.2, 0.4)
		b.total = b.life


# --- Fuentes de luz -----------------------------------------------------------------------

func _look_around() -> void:
	var view: Rect2 = (get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(24.0)
	_seen.clear()
	for s: LightSources.Source in _sources:
		if EMITS.has(s.style) and view.has_point(s.tip):
			_seen.append(s)
	if _seen.size() > MAX_SOURCES: # con muchas a la vista, turnos: ninguna se queda siempre sin las suyas
		_seen.shuffle()
		_seen.resize(MAX_SOURCES)


func _emit(what: String, s: LightSources.Source) -> void:
	var b: Bit = _add(true)
	if b == null:
		return
	# El suelo de la fuente está bajo la llama: la altura cuenta desde ahí
	var foot: Vector2 = s.at + Vector2(0.0, 8.0)
	b.at = Vector2(s.tip.x + randf_range(-3.0, 3.0), foot.y)
	b.height = foot.y - s.tip.y
	var ramp: Array = HOT
	for id: String in ["volt", "tesla", "frost"]:
		if what.ends_with(id):
			ramp = {"volt": VOLT, "tesla": TESLA, "frost": FROST}[id]
	if what.ends_with("violet"):
		ramp = [Color("#fff0ff"), Color("#d8b0ff"), Color("#8c5cd8")]
	b.colors = ramp
	b.life = randf_range(0.8, 1.7)
	match what.get_slice("_", 0):
		"ember":
			b.vel.x = randf_range(-9.0, 9.0)
			b.climb = randf_range(15.0, 34.0)
			b.pull = -6.0
			b.sway = 12.0
			b.drag = 0.8
		"smoke":
			b.shape = PUFF
			b.colors = SMOKE
			b.vel.x = randf_range(2.0, 7.0)
			b.climb = randf_range(11.0, 18.0)
			b.height += 7.0
			b.sway = 4.0
			b.size = randf_range(1.5, 2.6)
			b.alpha = 0.26 * _dim
			b.life = randf_range(1.2, 2.2)
		"wisp":
			b.colors = SMOKE
			b.climb = 14.0
			b.height += 5.0
			b.sway = 9.0
			b.alpha = 0.45 * _dim
		"spit": # salta de la boca y rebota en el suelo
			b.shape = STREAK
			b.vel = Vector2(randf_range(-32.0, 32.0), randf_range(2.0, 12.0))
			b.climb = randf_range(20.0, 62.0)
			b.pull = GRAVITY * 0.7
			b.bounce = 0.5
			b.life = randf_range(0.5, 1.0)
		"arc":
			b.shape = ARC
			b.at.x = s.tip.x
			b.vel = Vector2.ZERO
			b.size = randf_range(5.0, 9.0)
			b.life = randf_range(0.07, 0.14)
		"mote":
			b.at.x += randf_range(-9.0, 9.0)
			b.height = randf_range(0.0, b.height)
			b.climb = randf_range(5.0, 12.0)
			b.sway = 10.0
			b.alpha = 0.8
		"spore":
			b.colors = SPORE
			b.at.x += randf_range(-6.0, 6.0)
			b.vel.x = randf_range(-3.0, 6.0)
			b.climb = randf_range(3.0, 11.0)
			b.sway = 13.0
			b.life = randf_range(1.6, 3.2)
			b.size = 2.0 if randf() < 0.25 else 1.0
		"flake":
			b.colors = FROST
			b.at.x += randf_range(-10.0, 10.0)
			b.vel.x = randf_range(-6.0, 2.0)
			b.height += 6.0
			b.climb = -randf_range(5.0, 12.0)
			b.sway = 12.0
			b.life = randf_range(1.2, 2.2)
		"mist": # vaho frío a ras de suelo
			b.shape = PUFF
			b.colors = FROST
			b.height = 0.0
			b.vel.x = randf_range(-9.0, 9.0)
			b.climb = 1.0
			b.drag = 0.8
			b.size = randf_range(2.0, 3.5)
			b.alpha = 0.13
		"glint":
			b.shape = GLINT
			b.colors = [Color.WHITE, s.color.lightened(0.5), s.color]
			b.at.x += randf_range(-3.0, 3.0)
			b.height = randf_range(3.0, b.height + 5.0)
			b.life = randf_range(0.35, 0.6)
		"moth":
			b.shape = MOTH
			b.colors = [Color("#fff0c8"), Color("#d8b880")]
			b.at.x = s.tip.x
			b.size = randf_range(6.0, 12.0)
			b.life = randf_range(3.0, 6.0)
	b.total = b.life


# --- Simulación y dibujo --------------------------------------------------------------------

func _process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = SCAN_EVERY
		_look_around()
	_clock += delta
	if _clock < STEP:
		return
	var dt: float = minf(_clock, 0.1)
	_clock = 0.0
	for s: LightSources.Source in _seen:
		for e: Array in EMITS[s.style]:
			if randf() < float(e[1]) * dt:
				_emit(e[0], s)
	_shed(dt)
	if _bits.is_empty():
		_puffs.clear()
		return
	for p: Puff in _puffs:
		p.sum = Vector2.ZERO
		p.heat = 0.0
	var keep: int = 0
	for b: Bit in _bits:
		b.life -= dt
		if b.life <= 0.0:
			if b.ambient:
				_ambient -= 1
			b.puff = null
			_spare.append(b)
			continue
		_step(b, dt)
		if b.puff != null:
			var left: float = b.life / b.total
			b.puff.heat += left
			b.puff.sum += Vector2(b.at.x, b.at.y - b.height * 0.5) * left
		_bits[keep] = b
		keep += 1
	_bits.resize(keep)
	for i: int in range(_puffs.size() - 1, -1, -1):
		var p: Puff = _puffs[i]
		if p.heat < 0.15:
			_puffs.remove_at(i)
			continue
		var full: float = minf(1.0, p.heat / PUFF_FULL)
		p.at = p.at.lerp(p.sum / p.heat, 0.5)
		p.radius = 34.0 + 34.0 * full
		p.power = lerpf(p.power, 0.62 * sqrt(full), 0.6) # sin saltos al sumarse otro golpe
	queue_redraw()


func _step(b: Bit, dt: float) -> void:
	b.climb -= b.pull * dt
	b.height += b.climb * dt
	b.at += b.vel * dt
	if b.sway != 0.0:
		b.at.x += sin(b.phase + b.life * 5.0) * b.sway * dt
	if b.drag != 0.0:
		b.vel *= maxf(0.0, 1.0 - b.drag * dt)
	if b.height < 0.0 and b.climb < 0.0:
		b.height = 0.0
		if b.bounce > 0.0 and b.climb < -22.0:
			b.climb *= -b.bounce
			b.vel *= 0.6
			if b.shape == STREAK: # cada bote la enfría y la desvía un poco
				b.life = maxf(b.life - b.total * 0.10, 0.01)
				b.vel = b.vel.rotated(randf_range(-0.5, 0.5))
		else:
			b.climb = 0.0
			b.pull = 0.0
			b.vel *= 0.3
			b.sway *= 0.2 # posada en el suelo ya no se mece


func _draw() -> void:
	for b: Bit in _bits:
		var q: float = 1.0 - b.life / b.total
		var col: Color = b.colors[mini(b.colors.size() - 1, int(q * float(b.colors.size())))]
		var p := Vector2(roundf(b.at.x), roundf(b.at.y - b.height))
		var a: float = b.alpha * minf(1.0, (1.0 - q) * 3.0)
		match b.shape:
			DOT:
				# La pavesa late: se aviva y se apaga mientras sube
				if b.sway > 0.0 and b.life < b.total * 0.7 and sin(b.phase + b.life * 19.0) < -0.35:
					a *= 0.45
				draw_rect(Rect2(p, Vector2(b.size, b.size)), Color(col, a))
			STREAK:
				var tail := Vector2(b.vel.x, b.vel.y - b.climb) * 0.028
				if tail.length_squared() > 2.0:
					draw_rect(Rect2((p - tail).round(), Vector2.ONE), Color(col, a * 0.45))
					draw_rect(Rect2((p - tail * 0.5).round(), Vector2.ONE), Color(col, a * 0.75))
				draw_rect(Rect2(p, Vector2(b.size, b.size)), Color(col, a))
			PUFF:
				# Crece y se deshace; dos rectángulos sin solaparse dan una silueta redonda
				var r: float = roundf(b.size * (1.0 + q * 1.3))
				var c := Color(col, b.alpha * minf(1.0, q * 6.0) * (1.0 - q))
				var half: float = floorf(r * 0.5)
				draw_rect(Rect2(p.x - r, p.y - half, r * 2.0, maxf(1.0, half * 2.0)), c)
				draw_rect(Rect2(p.x - half, p.y - r, maxf(1.0, half * 2.0), r - half), c)
				draw_rect(Rect2(p.x - half, p.y + half, maxf(1.0, half * 2.0), r - half), c)
			CLOUD:
				# Polvo a ras de suelo: se abre a lo ancho, plano por abajo, y se deshace por los lados
				var w: float = roundf(b.size * (1.0 + q * 1.6))
				var h: float = maxf(1.0, roundf(b.size * (0.8 + q * 0.3)))
				var dust := Color(col, b.alpha * minf(1.0, q * 8.0) * (1.0 - q))
				draw_rect(Rect2(p.x - w, p.y - h, w * 2.0, h), dust)
				draw_rect(Rect2(p.x - roundf(w * 0.55), p.y - h * 2.0, roundf(w * 1.1), h), dust)
			GLINT:
				var arm: float = roundf(sin(q * PI) * 3.0)
				draw_rect(Rect2(p.x - arm, p.y, arm * 2.0 + 1.0, 1.0), Color(col, 0.8))
				draw_rect(Rect2(p.x, p.y - arm, 1.0, arm * 2.0 + 1.0), Color(col, 0.8))
				draw_rect(Rect2(p, Vector2.ONE), Color.WHITE)
			ARC:
				# Dos o tres quiebros que nacen de la punta
				var from: Vector2 = p
				var way := Vector2.from_angle(b.phase)
				for k: int in range(3):
					var to: Vector2 = from + way * b.size * 0.4 + way.orthogonal() * (2.5 if k % 2 == 0 else -2.5)
					var n: int = maxi(1, int(from.distance_to(to)))
					for i: int in range(n):
						draw_rect(Rect2(from.lerp(to, float(i) / float(n)).round(), Vector2.ONE), Color(b.colors[mini(k, 1)] as Color, a))
					from = to
			MOTH:
				var w: float = b.phase + b.life * 3.1
				var m := Vector2(cos(w) * b.size + sin(w * 2.7) * 3.0, sin(w * 1.6) * b.size * 0.5).round() + p
				draw_rect(Rect2(m, Vector2(2.0 if int(b.life * 16.0) % 2 == 0 else 1.0, 1.0)), Color(col, a * 0.85))
			SHARD:
				var flip: bool = sin(b.phase + b.life * 24.0) > 0.0
				if b.height > 1.0:
					draw_rect(Rect2(roundf(b.at.x), roundf(b.at.y), b.size, 1.0), Color(0.0, 0.0, 0.0, 0.22 * a))
				draw_rect(Rect2(p, Vector2(b.size, 1.0) if flip else Vector2(1.0, b.size)), Color(col, a))
