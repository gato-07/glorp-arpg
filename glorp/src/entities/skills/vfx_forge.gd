class_name VfxForge
extends Node2D
## Efectos de pixel art de Ingeniero, Ninja y Orco.
## play() crea un efecto suelto que se borra solo; las funciones estáticas de dibujo también las
## usan las entidades (minas, valla, tótem...). Todo avanza a FPS fijos y en bloques enteros.

const FPS: float = 18.0
const GROUP: String = "forge_fx"
## Por encima de este número los efectos nuevos se descartan: la pantalla ya está llena.
const MAX_ALIVE: int = 90
const FLAT: float = 0.62
const INK: Color = Color("#14121d")

## Rampas {oscuro, medio, claro}
const RAMPS: Dictionary = {
	"tesla": [Color("#176a78"), Color("#42f5e6"), Color("#e2fffb")],
	"forge": [Color("#7a2f14"), Color("#ff9f43"), Color("#fff0b8")],
	"steel": [Color("#3a4152"), Color("#8592a6"), Color("#d5dde8")],
	"gold": [Color("#8a5f24"), Color("#ffd25a"), Color("#fff8d6")],
	"jade": [Color("#1a6b4a"), Color("#48e59b"), Color("#e0ffec")],
	"violet": [Color("#43207a"), Color("#b46bff"), Color("#f0dcff")],
	"smoke": [Color("#1c1828"), Color("#3d3654"), Color("#6f6790")],
	"blood": [Color("#6b1614"), Color("#e8452e"), Color("#ffc08a")],
	"ember": [Color("#8a2c12"), Color("#ff8a34"), Color("#ffe08a")],
	"dust": [Color("#4a3b30"), Color("#8c7458"), Color("#c9b28a")],
	"rock": [Color("#3b2a22"), Color("#7d5a40"), Color("#b98a5e")],
	"paper": [Color("#8a6f4a"), Color("#efe3c8"), Color("#ffffff")],
}

const SPRITES: Dictionary = {
	"gear0": [
		"...oo...", ".oommoo.", ".ommllo.", "omlddlmo", "ommddmmo", ".ommmmo.", ".oommoo.", "...oo...",
	],
	"gear1": [
		".oo..oo.", "ommoommo", "ommmllmo", ".omddlo.", ".omddmo.", "ommmmmmo", "ommoommo", ".oo..oo.",
	],
	"nut": [".oo.", "olmo", "omdo", ".oo."],
	"casing": ["olmo", "olmo", "oddo"],
	"rock0": ["..oooo.", ".ollmmo", "olmmmdo", "ommmddo", ".ooooo."],
	"rock1": [".ooo.", "ollmo", "ommdo", ".ooo."],
	"rock2": [".oo.", "olmo", "omdo", ".oo."],
	"tag": ["ooooo", "ollmo", "olmmo", "omlmo", "olmmo", "ooooo"],
	"plate": ["..oo..", ".olmo.", "olmmmo", "olmmdo", ".omdo.", "..oo.."],
	"kunai": ["......oo.", "ooooollmo", "ommdollmo", "ooooollmo", "......oo."],
	"skull": [
		"..oooooooo..", ".ollllllmmo.", "ollllllllmmo", "olllllllmmmo", "oloodmmoodmo", "olooomoooomo",
		"olloommoommo", ".ommmoommmo.", "..omlmlmmo..", "..olololmo..", "...oooooo...",
	],
	"cap": ["..oo..", ".ollo.", "olmmmo", "ommmdo", "oddddo", ".oooo."],
}

## Lo que alumbra y suelta cada efecto: [radio, parte del radio propio, segundos, fuerza, partículas...].
## Cada partícula: tipo, cuántas y empuje. Humo, polvo y metal frío no dan luz.
const SHINE: Dictionary = {
	"charge": [30.0, 1.4, 0.30, 0.55], "spark": [24.0, 1.4, 0.18, 0.60, ["spark", 4, 90.0]],
	"gears": [0.0, 0.0, 0.0, 0.0, ["spark", 3, 80.0]],
	"blast": [30.0, 2.3, 0.45, 1.0, ["spark", 9, 170.0], ["ember", 10, 95.0], ["smoke", 4, 60.0]],
	"scorch": [16.0, 1.3, 0.9, 0.45, ["ember", 4, 24.0]],
	"dust": [0.0, 0.0, 0.0, 0.0, ["dust", 4, 90.0]],
	"shock": [20.0, 1.5, 0.30, 0.70, ["mote", 5, 120.0]],
	"rocks": [0.0, 0.0, 0.0, 0.0, ["dust", 5, 110.0]],
	"crater": [24.0, 1.7, 0.50, 0.85, ["ember", 8, 70.0], ["dust", 5, 130.0]],
	"slash": [24.0, 1.4, 0.18, 0.60], "cut": [40.0, 0.4, 0.20, 0.70, ["spark", 3, 100.0]],
	"cross": [30.0, 1.2, 0.18, 0.55, ["spark", 5, 110.0]], "fan": [30.0, 1.4, 0.14, 0.75, ["spark", 5, 130.0]],
	"sigil": [24.0, 1.3, 0.40, 0.45], "roar": [20.0, 1.2, 0.35, 0.50, ["dust", 5, 120.0]],
	"sil": [30.0, 0.6, 0.30, 0.50, ["mote", 3, 40.0]], "plates": [44.0, 0.0, 0.30, 0.45], "drops": [26.0, 0.8, 0.30, 0.40],
	"reticle": [22.0, 1.1, 0.30, 0.35],
}
const UNLIT: Array[String] = ["steel", "smoke", "dust", "rock", "paper"]

static var _tex: Dictionary = {}

var kind: String = ""
var life: float = 0.3
var age: float = 0.0
var ramp: Array = []
var radius: float = 16.0
var amount: int = 8
var aim: Vector2 = Vector2.RIGHT
var to: Vector2 = Vector2.ZERO
var points: Array[Vector2] = []
var tex: Texture2D = null
var flip: bool = false
var follow: Node2D = null
var gold: bool = false
var delay: float = 0.0
var salt: int = 0
var refs: Array = []

var _step: int = -1
var _trail: Array = []
var _shone: bool = false
var _ramp_id: String = "tesla"
## Lo manda un compañero: el remate de la estela ya llega por su lado.
var _remote: bool = false


# --- Lanzamiento ----------------------------------------------------------------

## opts: life, ramp, radius, amount, aim, to, points, tex, flip, follow, gold, delay, refs, ground.
static func play(p_kind: String, at: Vector2, opts: Dictionary = {}) -> VfxForge:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var world: Node = tree.get_first_node_in_group("world_root")
	var hero: Node2D = tree.get_first_node_in_group("player") as Node2D
	if world == null or hero == null or tree.get_node_count_in_group(GROUP) >= MAX_ALIVE:
		return null
	var fx := VfxForge.new()
	fx.kind = p_kind
	fx._ramp_id = str(opts.get("ramp", "tesla"))
	fx.ramp = RAMPS[fx._ramp_id]
	for key: String in ["life", "radius", "amount", "aim", "to", "tex", "flip", "follow", "gold", "delay", "refs"]:
		if opts.has(key):
			fx.set(key, opts[key])
	if opts.has("points"):
		fx.points.assign(opts["points"] as Array)
	fx.salt = randi() % 9973
	fx._remote = NetFx.hushed
	fx.position = at.round()
	var parent: Node = world.call("get_effects_layer") as Node
	if bool(opts.get("ground", false)):
		parent = hero.get_parent()
		fx.z_index = -1
	parent.add_child(fx)
	fx.reset_physics_interpolation()
	NetFx.emit_vfx("forge", p_kind, at, opts)
	return fx


func _ready() -> void:
	add_to_group(GROUP)
	visible = delay <= 0.0
	EventBus.zone_changed.connect(_on_cleared)
	EventBus.player_died.connect(_on_cleared.bind("", ""))


func _on_cleared(_id: String, _name: String) -> void:
	queue_free()


func _physics_process(delta: float) -> void:
	if delay > 0.0:
		delay -= delta
		visible = delay <= 0.0
		return
	if not _shone:
		_shone = true
		_shine()
	age += delta
	if follow != null:
		if not is_instance_valid(follow):
			queue_free()
			return
		position = follow.global_position.round()
	if kind == "trail":
		_track()
	if age >= life:
		queue_free()
		return
	var s: int = int(age * FPS)
	if s != _step:
		_step = s
		queue_redraw()


func _shine() -> void:
	var glow: Color = ramp[1] as Color
	var lit: bool = not UNLIT.has(_ramp_id)
	if kind == "bolt":
		for i: int in range(mini(points.size(), 7)):
			if i > 0:
				LightField.flash(self, points[i - 1], 62.0, Color(glow, 0.9), maxf(0.22, life * 0.7), points[i] - points[i - 1])
				FxParticles.burst("spark", points[i], 4, [Color.WHITE, ramp[2], ramp[1], ramp[0]], 90.0)
		return
	if not SHINE.has(kind):
		return
	var s: Array = SHINE[kind]
	if lit and kind == "cut": # `to` va en coordenadas del mundo: alumbra todo el tajo
		LightField.flash(self, global_position, 44.0, Color(glow, float(s[3])), float(s[2]), to - global_position)
	elif lit and float(s[2]) > 0.0:
		LightField.flash(self, global_position, float(s[0]) + radius * float(s[1]), Color(glow, float(s[3])), float(s[2]))
	for i: int in range(4, s.size()):
		var bits: Array = s[i]
		var colors: Array = [Color.WHITE, ramp[2], ramp[1], ramp[0]]
		if bits[0] == "smoke":
			colors = FxParticles.SMOKE
		elif bits[0] == "dust":
			colors = FxParticles.DUST
		FxParticles.burst(bits[0], global_position, bits[1], colors, bits[2], aim if kind == "fan" else Vector2.ZERO)


# --- Primitivas (sirven a cualquier CanvasItem) -----------------------------------

static func rnd(seed_i: int, k: int) -> float:
	return fposmod(sin(float(seed_i * 37 + k * 101) * 12.9898) * 43758.5453, 1.0)


static func px(c: CanvasItem, p: Vector2, w: float, h: float, col: Color) -> void:
	c.draw_rect(Rect2(p.round(), Vector2(w, h)), col)


## Línea de bloques cuadrados.
static func line(c: CanvasItem, a: Vector2, b: Vector2, size: float, col: Color) -> void:
	var n: int = maxi(1, int(ceil(a.distance_to(b) / maxf(1.0, size * 0.8))))
	var off := Vector2(size, size) * 0.5
	for i: int in range(n + 1):
		c.draw_rect(Rect2((a.lerp(b, float(i) / float(n)) - off).round(), Vector2(size, size)), col)


## Rayo quebrado con funda oscura y alma clara. Cambia de forma con `seed_i`.
static func bolt(c: CanvasItem, a: Vector2, b: Vector2, colors: Array, seed_i: int, size: float = 3.0, alpha: float = 1.0) -> void:
	var segs: int = maxi(2, int(a.distance_to(b) / 10.0))
	var side: Vector2 = (b - a).normalized().orthogonal()
	var pts: Array[Vector2] = [a]
	for i: int in range(1, segs):
		pts.append(a.lerp(b, float(i) / float(segs)) + side * (rnd(seed_i, i) - 0.5) * 11.0)
	pts.append(b)
	for i: int in range(segs):
		line(c, pts[i], pts[i + 1], size, Color(colors[1] as Color, alpha * 0.85))
	for i: int in range(segs):
		line(c, pts[i], pts[i + 1], maxf(1.0, size - 2.0), Color(colors[2] as Color, alpha))
	# Una ramita suelta
	var k: int = 1 + int(rnd(seed_i, 77) * float(segs - 1))
	line(c, pts[k], pts[k] + (side if rnd(seed_i, 5) > 0.5 else -side) * 7.0 + (b - a).normalized() * 4.0, 1.0, Color(colors[1] as Color, alpha))


## Anillo de bloques en perspectiva 3/4. dash 0 = continuo. squash 1.0 = alcance real de un área.
static func ring(c: CanvasItem, center: Vector2, r: float, size: float, col: Color, dash: int = 0, phase: int = 0, squash: float = FLAT) -> void:
	var n: int = clampi(int(r * 4.6 / size), 8, 96)
	var off := Vector2(size, size) * 0.5
	for i: int in range(n):
		if dash > 0 and posmod(i + phase, dash * 2) >= dash:
			continue
		var a: float = TAU * float(i) / float(n)
		c.draw_rect(Rect2((center + Vector2(cos(a) * r, sin(a) * r * squash) - off).round(), Vector2(size, size)), col)


## Destello de cuatro puntas.
static func star(c: CanvasItem, p: Vector2, r: float, colors: Array, diag: bool = true) -> void:
	var arm: float = roundf(r)
	px(c, p - Vector2(arm, 1.0), arm * 2.0, 2.0, colors[1] as Color)
	px(c, p - Vector2(1.0, arm), 2.0, arm * 2.0, colors[1] as Color)
	var half: float = roundf(arm * 0.5)
	if diag:
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			line(c, p, p + d * half * 0.9, 1.0, colors[1] as Color)
	px(c, p - Vector2(half, half * 0.5), half * 2.0, half, colors[2] as Color)
	px(c, p - Vector2(half * 0.5, half), half, half * 2.0, colors[2] as Color)


## Media luna de tajo que avanza con q (0..1). squash aplasta el eje vertical.
static func crescent(c: CanvasItem, center: Vector2, ang: float, r: float, sweep: float, thick: float, colors: Array, q: float, squash: float = 1.0) -> void:
	var n: int = clampi(int(r * sweep * 2.0 / 2.0), 8, 48)
	var head: float = clampf(q * 2.2, 0.0, 1.0)
	var tail: float = clampf(q * 2.2 - 0.95, 0.0, 1.0)
	for i: int in range(n + 1):
		var u: float = float(i) / float(n)
		if u > head or u < tail:
			continue
		var a: float = ang + lerpf(-sweep, sweep, u)
		var layers: int = int(ceil(thick * sin(clampf((u - tail) / maxf(0.05, head - tail), 0.0, 1.0) * PI * 0.92 + 0.12)))
		var d := Vector2(cos(a), sin(a) * squash)
		for k: int in range(maxi(1, layers)):
			var col: Color = colors[2 if k == 0 else (1 if k < 3 else 0)] as Color
			px(c, center + d * (r - float(k) * 2.0) - Vector2.ONE, 2.0, 2.0, col)


## Grieta quebrada: borde oscuro y, si glow > 0, brasa dentro.
static func crack(c: CanvasItem, a: Vector2, b: Vector2, seed_i: int, width: float, glow: Color, alpha: float) -> void:
	var segs: int = maxi(2, int(a.distance_to(b) / 7.0))
	var side: Vector2 = (b - a).normalized().orthogonal()
	var prev: Vector2 = a
	for i: int in range(1, segs + 1):
		var u: float = float(i) / float(segs)
		var p: Vector2 = a.lerp(b, u) + (side * (rnd(seed_i, i) - 0.5) * 7.0 if i < segs else Vector2.ZERO)
		var w: float = maxf(1.0, roundf(width * (1.0 - u * 0.7)))
		line(c, prev, p, w, Color(INK, 0.92 * alpha))
		if glow.a > 0.0 and w >= 2.0:
			line(c, prev, p, maxf(1.0, w - 2.0), Color(glow, glow.a * alpha))
		prev = p


## Bocanada de humo o polvo; q 0..1 la hace crecer y deshacerse en trama.
static func puff(c: CanvasItem, p: Vector2, size: float, colors: Array, q: float, seed_i: int = 0) -> void:
	var grown: float = size * (0.55 + 0.45 * minf(1.0, q * 3.0)) * (1.0 - maxf(0.0, q - 0.55) * 0.9)
	var d: int = clampi(int(round(grown / 3.0)) * 3, 3, 21)
	var stage: int = 0 if q < 0.45 else (1 if q < 0.75 else 2)
	var t: Texture2D = _puff_texture(d, stage, seed_i % 3, colors)
	c.draw_texture(t, (p - t.get_size() * 0.5).round())


static func _puff_texture(d: int, stage: int, variant: int, colors: Array) -> Texture2D:
	var key: String = "puff:%d:%d:%d:%s" % [d, stage, variant, (colors[1] as Color).to_html()]
	if _tex.has(key):
		return _tex[key] as Texture2D
	var img: Image = Image.create(d + 2, d + 2, false, Image.FORMAT_RGBA8)
	var r: float = float(d) * 0.5
	var mid := Vector2(r + 0.5, r + 0.5)
	# Cúmulo de bolas: una central y cinco alrededor, cada una con su luz arriba a la izquierda
	var balls: Array[Vector3] = [Vector3(0.0, 0.0, r * 0.66)]
	for i: int in range(5):
		var a: float = TAU * (float(i) + 0.33 * float(variant)) / 5.0
		var br: float = r * (0.40 + 0.10 * float((i + variant) % 3) * 0.5)
		balls.append(Vector3(cos(a) * (r - br), sin(a) * (r - br), br))
	for y: int in range(d + 2):
		for x: int in range(d + 2):
			var v: Vector2 = Vector2(x, y) - mid
			var depth: float = 0.0
			var shade: float = 0.0
			for ball: Vector3 in balls:
				var rel: Vector2 = v - Vector2(ball.x, ball.y)
				var h: float = ball.z - rel.length()
				if h > depth:
					depth = h
					shade = (-rel.x * 0.5 - rel.y) / ball.z
			if depth <= 0.0:
				continue
			if stage == 1 and depth < r * 0.30 and (x + y) % 2 == 0:
				continue
			if stage == 2 and (x + y + variant) % 2 == 0:
				continue
			shade -= v.y / r * 0.35
			img.set_pixel(x, y, colors[2 if shade > 0.55 else (1 if shade > -0.40 else 0)] as Color)
	_tex[key] = ImageTexture.create_from_image(img)
	return _tex[key] as Texture2D


## Penumbra circular tramada, blanca para teñirla al dibujar; más rala hacia el borde.
static func veil(r: int) -> Texture2D:
	var key: String = "veil:%d" % r
	if not _tex.has(key):
		var img: Image = Image.create(r * 2, r * 2, false, Image.FORMAT_RGBA8)
		for y: int in range(r * 2):
			for x: int in range(r * 2):
				var d: float = Vector2(x - r, y - r).length() / float(r)
				var cell: int = (x / 2 + y / 2) % 2
				if d < 0.72 or (d < 0.88 and cell == 0) or (d < 1.0 and cell == 0 and (y / 2) % 2 == 0):
					img.set_pixel(x, y, Color.WHITE)
		_tex[key] = ImageTexture.create_from_image(img)
	return _tex[key] as Texture2D


## Pieza de SPRITES coloreada con una rampa (se genera una sola vez).
static func piece(id: String, ramp_id: String) -> Texture2D:
	var key: String = id + ":" + ramp_id
	if not _tex.has(key):
		var r: Array = RAMPS[ramp_id]
		_tex[key] = ImageTexture.create_from_image(SkillSprites.from_rows(SPRITES[id] as Array, {"o": INK, "d": r[0], "m": r[1], "l": r[2]}))
	return _tex[key] as Texture2D


static func stamp(c: CanvasItem, p: Vector2, id: String, ramp_id: String, alpha: float = 1.0) -> void:
	var t: Texture2D = piece(id, ramp_id)
	c.draw_texture(t, (p - t.get_size() * 0.5).round(), Color(1.0, 1.0, 1.0, alpha))


## Sombra ovalada en bloques.
static func shadow(c: CanvasItem, p: Vector2, r: float, alpha: float = 0.36) -> void:
	var col := Color(0.0, 0.0, 0.0, alpha)
	px(c, p + Vector2(-r, -1.0), r * 2.0, 2.0, col)
	px(c, p + Vector2(-r + 2.0, -2.0), r * 2.0 - 4.0, 1.0, col)
	px(c, p + Vector2(-r + 2.0, 1.0), r * 2.0 - 4.0, 1.0, col)


## Cuña de piedra por hileras de 2 px: cara clara, cara en sombra y contorno. glow tiñe la base.
static func slab(c: CanvasItem, base: Vector2, height: float, width: float, lean: float, glow: Color = Color.TRANSPARENT, alpha: float = 1.0) -> void:
	var rows: int = int(height / 2.0)
	for r: int in range(rows):
		var u: float = float(r) / float(maxi(1, rows))
		var w: float = maxf(2.0, roundf(width * (1.0 - u * 0.85)))
		var x: float = base.x + lean * u * 5.0 - w * 0.5
		var y: float = base.y - float(r + 1) * 2.0
		px(c, Vector2(x - 1.0, y), w + 2.0, 2.0, Color(INK, alpha))
		px(c, Vector2(x, y), w, 2.0, Color("#7d5a40", alpha))
		px(c, Vector2(x, y), maxf(1.0, w * 0.4), 2.0, Color("#c08a5a", alpha))
		if glow.a > 0.0 and r < 2:
			px(c, Vector2(x, y), w, 2.0, Color(glow, glow.a * alpha))
	if rows > 1:
		px(c, Vector2(base.x + lean * 5.0 - 1.0, base.y - float(rows) * 2.0 - 2.0), 2.0, 2.0, Color(INK, alpha))


## Barra de vida útil segmentada para torretas, dron y tótem.
static func gauge(c: CanvasItem, top_y: float, ratio: float, col: Color) -> void:
	px(c, Vector2(-8.0, top_y - 1.0), 16.0, 4.0, Color(INK, 0.85))
	for i: int in range(7):
		var on: bool = float(i) < ratio * 7.0
		px(c, Vector2(-7.0 + float(i) * 2.0, top_y), 1.0 if i < 6 else 2.0, 2.0, col if on else Color(0.25, 0.25, 0.32))


## Llamas de bloques apoyadas en y=0; frame cambia la silueta.
static func flames(c: CanvasItem, p: Vector2, half_w: float, height: float, colors: Array, frame: int, alpha: float = 1.0) -> void:
	var n: int = maxi(3, int(half_w * 2.0 / 3.0))
	for i: int in range(n):
		var x: float = lerpf(-half_w, half_w - 3.0, float(i) / float(n - 1))
		var h: float = height * (1.0 - pow(absf(x + 1.5) / (half_w + 2.0), 2.0) * 0.7) * (0.55 + 0.6 * rnd(frame, i))
		px(c, p + Vector2(x, -h), 3.0, h, Color(colors[1] as Color, alpha * 0.85))
		px(c, p + Vector2(x + 1.0, -h - 2.0), 1.0, 2.0, Color(colors[1] as Color, alpha * 0.85))
		px(c, p + Vector2(x + 1.0, -h * 0.55), 1.0 if i % 2 == 0 else 2.0, h * 0.55, Color(colors[2] as Color, alpha))


# --- Efectos sueltos --------------------------------------------------------------

func _q() -> float:
	return clampf(float(_step) / maxf(1.0, life * FPS - 1.0), 0.0, 1.0)


func _hold() -> float:
	return clampf((1.0 - _q()) * 3.0, 0.0, 1.0)


func _draw() -> void:
	if _step < 0:
		return
	match kind:
		"charge":
			_draw_charge()
		"spark":
			_draw_spark()
		"gears":
			_draw_gears()
		"blast":
			_draw_blast()
		"scorch":
			_draw_scorch()
		"dust":
			_draw_dust()
		"smoke":
			_draw_smoke()
		"shock":
			_draw_shock()
		"rocks":
			_draw_rocks()
		"crater":
			_draw_crater()
		"bolt":
			_draw_bolt()
		"slash":
			crescent(self, Vector2.ZERO, aim.angle(), radius, 1.15, 5.0 if gold else 4.0, ramp, _q())
			if gold:
				crescent(self, Vector2.ZERO, aim.angle(), radius + 4.0, 0.9, 1.0, RAMPS["gold"], _q())
		"cut":
			_draw_cut()
		"cross":
			_draw_cross()
		"sil":
			_draw_silhouette()
		"sigil":
			_draw_sigil()
		"roar":
			_draw_roar()
		"fan":
			_draw_fan()
		"paper":
			_draw_paper()
		"plates":
			_draw_plates()
		"trail":
			_draw_trail()
		"reticle":
			_draw_reticle()
		"drops":
			_draw_drops()


# Motas que se juntan en la mano con aro luminoso de anticipación y destello final.
func _draw_charge() -> void:
	var q: float = _q()
	var hand: Vector2 = Vector2(0.0, -10.0) + aim * 6.0
	ring(self, Vector2.ZERO, radius * (1.0 - 0.55 * q), 2.0, Color(ramp[1] as Color, 0.78 * (1.0 - q * 0.5)), 2, _step)
	if q >= 0.80:
		star(self, hand, radius * (0.42 + 0.26 * (1.0 - q) * 5.0), [ramp[1], ramp[2], Color.WHITE])
		return
	for i: int in range(amount):
		var a: float = TAU * float(i) / float(amount) + rnd(salt, i) * 0.7
		var d: float = radius * (1.0 - q) * (0.7 + 0.5 * rnd(salt, i + 20))
		var p: Vector2 = hand + Vector2.from_angle(a + q * 1.4) * d
		px(self, p, 2.0, 2.0, ramp[1 if i % 2 == 0 else 2] as Color)
		px(self, p + Vector2.from_angle(a) * 3.0, 1.0, 1.0, ramp[0] as Color)
	var core_s: float = 2.0 + roundf(q * 3.0)
	px(self, hand - Vector2(core_s, core_s) * 0.5, core_s, core_s, Color.WHITE if q > 0.55 else ramp[2] as Color)


# Chispazo: destello y esquirlas que caen.
func _draw_spark() -> void:
	var q: float = _q()
	if q < 0.45:
		star(self, Vector2.ZERO, radius * (0.7 if q < 0.2 else 1.0) * 0.8, ramp)
	for i: int in range(amount):
		var a: float = TAU * rnd(salt, i)
		var v: Vector2 = Vector2(cos(a), sin(a) * 0.8) * radius * (1.2 + rnd(salt, i + 9))
		var p: Vector2 = v * sqrt(q) + Vector2(0.0, 16.0 * q * q)
		var s: float = 2.0 if q < 0.6 else 1.0
		px(self, p, s, s, ramp[2 if q < 0.3 else (1 if q < 0.75 else 0)] as Color)
		if q < 0.5:
			px(self, p - v * 0.12, 1.0, 1.0, ramp[1] as Color)


# Engranajes, tuercas y casquillos que saltan y rebotan.
func _draw_gears() -> void:
	var t: float = float(_step) / FPS
	for i: int in range(amount):
		var a: float = TAU * float(i) / float(amount) + rnd(salt, i) * 0.8
		var reach: float = radius * (0.5 + 0.6 * rnd(salt, i + 7))
		var q: float = _q()
		var ground: Vector2 = Vector2(cos(a), sin(a) * FLAT) * reach * (1.0 - pow(1.0 - q, 2.0))
		var hop: float = absf(sin(minf(1.0, q * 1.35) * PI * (1.0 if i % 2 == 0 else 2.0))) * (16.0 - 9.0 * q)
		if q > 0.8 and (_step + i) % 2 == 0:
			continue
		px(self, ground - Vector2(2.0, 0.0), 4.0, 1.0, Color(0, 0, 0, 0.35))
		var id: String = ["gear", "nut", "casing"][i % 3]
		if id == "gear":
			id = "gear%d" % (int(t * 10.0 + float(i)) % 2)
		stamp(self, ground - Vector2(0.0, hop + 2.0), id, "gold" if gold and i % 3 == 0 else ("steel" if i % 2 == 0 else "gold"))


# Explosión: fogonazo blanco intenso, onda al radio exacto, bola de fuego y humo con brasas.
func _draw_blast() -> void:
	var q: float = _q()
	if _step <= 1:
		star(self, Vector2.ZERO, radius * (0.62 + 0.25 * float(_step)), [ramp[1], ramp[2], Color.WHITE])
		puff(self, Vector2.ZERO, radius * (0.72 + 0.25 * float(_step)), [ramp[1], ramp[2], Color.WHITE], 0.25, _step)
		ring(self, Vector2.ZERO, radius * (0.45 + 0.30 * float(_step)), 3.0, Color.WHITE)
		return
	if q < 0.55:
		var rq: float = q / 0.55
		ring(self, Vector2.ZERO, radius * (0.35 + 0.65 * (1.0 - pow(1.0 - rq, 2.2))), 3.0, Color(ramp[2] as Color, 1.0 - rq))
	for i: int in range(amount):
		var a: float = TAU * float(i) / float(amount) + rnd(salt, i) * 0.6
		var d: float = radius * (0.28 + 0.62 * sqrt(q)) * (0.65 + 0.35 * rnd(salt, i + 3))
		var p := Vector2(cos(a) * d, sin(a) * d * 0.7 - q * 14.0)
		var hot: bool = q < 0.48 + 0.2 * rnd(salt, i + 11)
		puff(self, p, radius * 0.40, ramp if hot else RAMPS["smoke"], q, i)
	if q < 0.45:
		puff(self, Vector2(0.0, -4.0 * q), radius * 0.48, [ramp[1], ramp[2], Color.WHITE], q, 1)
	for i: int in range(10):
		var v: Vector2 = Vector2.from_angle(TAU * rnd(salt, i + 40)) * radius * 0.96
		px(self, v * sqrt(q) + Vector2(0.0, 14.0 * q * q), 2.0 if q < 0.65 else 1.0, 2.0 if q < 0.65 else 1.0, Color.WHITE if q < 0.25 and i % 2 == 0 else ramp[1 if q < 0.65 else 0] as Color)


# Quemadura en el suelo con brasas que se enfrían y se apagan en trama.
func _draw_scorch() -> void:
	var q: float = _q()
	for i: int in range(30):
		var a: float = float(i) * 2.399
		var d: float = radius * sqrt(float(i) / 30.0)
		if rnd(salt, i) < maxf(0.0, q - 0.40) * 1.65:
			continue
		var s: float = 3.0 if i < 16 else 2.0
		px(self, Vector2(cos(a) * d, sin(a) * d * FLAT), s + 1.0, s - 1.0, Color(INK, 0.62))
	if q < 0.72:
		for i: int in range(8):
			var p := Vector2(cos(float(i) * 1.7), sin(float(i) * 1.7) * FLAT) * radius * (0.25 + 0.45 * rnd(salt, i + 9))
			var hot_col: Color = ramp[2] as Color if q < 0.25 else (ramp[1] as Color if (_step + i) % 3 != 0 else ramp[0] as Color)
			px(self, p, 2.0 if q < 0.35 else 1.0, 1.0, Color(hot_col, clampf((0.72 - q) * 2.2, 0.0, 1.0)))


# Corona de polvo que rueda a ras de suelo.
func _draw_dust() -> void:
	var q: float = _q()
	for i: int in range(amount):
		var a: float = TAU * float(i) / float(amount) + rnd(salt, i) * 0.4
		var d: float = radius * (0.35 + 0.65 * (1.0 - pow(1.0 - q, 2.2)))
		puff(self, Vector2(cos(a) * d, sin(a) * d * FLAT - 3.0 * q), 7.0 + 5.0 * rnd(salt, i + 5), ramp, q, i)


func _draw_smoke() -> void:
	var q: float = _q()
	for i: int in range(amount):
		var a: float = float(i) * 2.399 + float(salt)
		var d: float = radius * sqrt(float(i + 1) / float(amount)) * (0.4 + 0.6 * (1.0 - pow(1.0 - q, 3.0)))
		puff(self, Vector2(cos(a) * d, sin(a) * d * 0.7 - 10.0 * q), 9.0 + 6.0 * rnd(salt, i), ramp, clampf(q + 0.12 * rnd(salt, i + 8), 0.0, 1.0), i)


# Onda a ras de suelo: frente blanco brillante, cuerpo dentado al radio exacto y cola a trazos.
func _draw_shock() -> void:
	var q: float = _q()
	var r: float = radius * (0.22 + 0.78 * (1.0 - pow(1.0 - q, 2.3)))
	var fade: float = _hold()
	if _step <= 1:
		ring(self, Vector2.ZERO, r, 3.0, Color.WHITE)
	ring(self, Vector2.ZERO, r, 3.0, Color(ramp[1] as Color, fade), 3, _step)
	ring(self, Vector2.ZERO, maxf(2.0, r - 3.0), 2.0, Color(ramp[2] as Color, fade), 2, _step)
	ring(self, Vector2.ZERO, r * 0.76, 2.0, Color(ramp[0] as Color, fade * 0.85), 2, -_step)
	if gold:
		ring(self, Vector2.ZERO, r, 2.0, Color("#ffd25a", fade), 1, _step)


# Cascotes en parábola que caen con polvo al aterrizar y quedan un momento.
func _draw_rocks() -> void:
	var q: float = _q()
	for i: int in range(amount):
		var a: float = TAU * float(i) / float(amount) + rnd(salt, i) * 0.7
		var fly: float = clampf(q * 1.65, 0.0, 1.0)
		var ground: Vector2 = Vector2(cos(a), sin(a) * FLAT) * radius * (0.42 + 0.56 * rnd(salt, i + 6)) * fly
		var up: float = sin(fly * PI) * (18.0 + 18.0 * rnd(salt, i + 12))
		if q > 0.84 and (_step + i) % 2 == 0:
			continue
		px(self, ground - Vector2(2.0, 0.0), 4.0, 1.0, Color(0, 0, 0, 0.40))
		stamp(self, ground - Vector2(0.0, up + 1.0), "rock%d" % (i % 3), "gold" if gold and i % 4 == 0 else "rock")
		if fly >= 0.95 and q < 0.78:
			px(self, ground + Vector2(-3.0, -1.0), 2.0, 1.0, Color("#c9b28a", 0.65))
			px(self, ground + Vector2(2.0, -1.0), 2.0, 1.0, Color("#c9b28a", 0.65))
		if gold and fly < 1.0:
			px(self, ground - Vector2(0.0, up - 4.0), 1.0, 2.0, Color("#ff8a34"))


# Cráter: fogonazo inicial, grietas radiales con brasa que se enfría y losas levantadas.
func _draw_crater() -> void:
	var q: float = _q()
	var grow: float = minf(1.0, float(_step + 1) / 2.5)
	var fade: float = clampf((1.0 - q) * 2.5, 0.0, 1.0)
	var glow := Color(ramp[2 if q < 0.20 else 1] as Color, clampf(1.35 - q * (1.05 if gold else 2.2), 0.0, 1.0))
	if _step <= 1:
		star(self, Vector2.ZERO, radius * 0.48, [ramp[1], ramp[2], Color.WHITE])
	for i: int in range(22):
		var a: float = float(i) * 2.399
		var d: float = radius * 0.46 * sqrt(float(i) / 22.0) * grow
		px(self, Vector2(cos(a) * d, sin(a) * d * FLAT) - Vector2(2, 1), 5.0, 3.0, Color(INK, 0.60 * fade))
	for i: int in range(amount):
		var a: float = TAU * float(i) / float(amount) + (rnd(salt, i) - 0.5) * 0.45
		var len_r: float = radius * grow * (0.78 + 0.22 * rnd(salt, i + 4))
		crack(self, Vector2(cos(a), sin(a) * FLAT) * 4.0, Vector2(cos(a), sin(a) * FLAT) * len_r, salt + i, 5.0, glow, fade)
	for i: int in range(amount):
		var a: float = TAU * (float(i) + 0.5) / float(amount)
		var p: Vector2 = Vector2(cos(a), sin(a) * FLAT) * radius * 0.52 * grow
		var h: float = roundf((6.0 + 3.0 * rnd(salt, i)) * clampf(2.6 - q * 2.6, 0.0, 1.0))
		slab(self, p, h * 1.65, 8.0, signf(p.x), Color("#ff9f43", glow.a) if gold else Color(ramp[1] as Color, glow.a * 0.65), fade)


# Rayo por una lista de puntos del mundo: el arco recorre los saltos y luego parpadea.
func _draw_bolt() -> void:
	var n: int = points.size() - 1
	var shown: int = mini(n, (_step + 1) * 2)
	var q: float = _q()
	var alpha: float = 1.0 if q < 0.6 else 0.55
	for i: int in range(shown):
		var a: Vector2 = points[i] - global_position
		var b: Vector2 = points[i + 1] - global_position
		bolt(self, a, b, ramp, salt + _step * 13 + i, 4.0 if i == 0 and q < 0.6 else 3.0, alpha)
		if gold:
			bolt(self, a, b, RAMPS["gold"], salt + _step * 7 + i + 50, 1.0, alpha)
		star(self, b, 6.0 - 3.0 * q, ramp, i % 2 == 0)


# Tajo recto: lente afilada que se cierra hacia el final.
func _draw_cut() -> void:
	var q: float = _q()
	var b: Vector2 = to - global_position
	var n: int = maxi(4, int(b.length() / 3.0))
	var side: Vector2 = b.normalized().orthogonal()
	for i: int in range(n + 1):
		var u: float = float(i) / float(n)
		if u < q * 1.25 - 0.25:
			continue
		var w: float = roundf(sin(u * PI) * (6.0 if gold else 4.5) * (1.0 - q))
		var p: Vector2 = b * u
		px(self, p - Vector2.ONE, 3.0, 3.0, ramp[1] as Color)
		for k: int in range(1, int(w)):
			px(self, p + side * float(k), 2.0, 2.0, ramp[1 if k < 3 else 0] as Color)
			px(self, p - side * float(k), 2.0, 2.0, ramp[1 if k < 3 else 0] as Color)
		px(self, p, 2.0, 1.0, ramp[2] as Color)
	for i: int in range(6):
		var u: float = rnd(salt, i)
		px(self, b * u + side * (rnd(salt, i + 6) - 0.5) * 22.0 * q, 2.0, 1.0, ramp[2 if i % 2 == 0 else 1] as Color)


# Aspa de dos tajos sobre un objetivo.
func _draw_cross() -> void:
	var q: float = _q()
	for k: int in range(2):
		var late: float = clampf(q * 2.0 - 0.35 * float(k), 0.0, 1.0)
		if late <= 0.0 or (q > 0.75 and k == 0):
			continue
		var d: Vector2 = aim.rotated(0.75 if k == 0 else -0.75)
		var n: int = int(radius)
		for i: int in range(n + 1):
			var u: float = float(i) / float(n)
			if u > late * 1.4:
				break
			var w: float = maxf(1.0, roundf(sin(u * PI) * 4.0 * (1.0 - q * 0.6)))
			px(self, d * (u - 0.5) * radius * 2.0 - Vector2(w, w) * 0.5, w, w, ramp[2 if w >= 3.0 else 1] as Color)
	if q < 0.35:
		star(self, Vector2.ZERO, radius * 0.5, ramp)


# Silueta del héroe que se deshace por tiras.
func _draw_silhouette() -> void:
	if tex == null:
		return
	var q: float = _q()
	var sz: Vector2 = tex.get_size()
	var tint := Color((ramp[1] as Color).r * 0.75, (ramp[1] as Color).g * 0.75, (ramp[1] as Color).b * 0.95, 0.9 - 0.45 * q)
	if q < 0.12:
		tint = Color((ramp[2] as Color).r * 1.5, (ramp[2] as Color).g * 1.5, (ramp[2] as Color).b * 1.5, 0.75)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	for y: int in range(0, int(sz.y), 2):
		var r: float = rnd(salt, y)
		if r < q * 1.15 - 0.15:
			continue
		var slip: float = roundf((r - 0.5) * 16.0 * maxf(0.0, q - 0.2)) + aim.x * roundf(q * radius)
		draw_texture_rect_region(tex, Rect2(-sz.x * 0.5 + slip, -sz.y + 2.0 + float(y) - roundf(q * 4.0 * r), sz.x, 2.0), Rect2(0.0, float(y), sz.x, 2.0), tint)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Sello en el suelo: estrella de shuriken con trazos de tinta alrededor.
func _draw_sigil() -> void:
	draw_sigil(self, radius * minf(1.0, float(_step + 1) / 3.0), ramp, _step, _hold())


static func draw_sigil(c: CanvasItem, r: float, colors: Array, frame: int, alpha: float) -> void:
	var turn: float = float(frame / 2) * 0.13
	for i: int in range(4):
		var a: float = turn + PI * 0.5 * float(i)
		var tip := Vector2(cos(a), sin(a) * FLAT) * r * 0.86
		var hip := Vector2(cos(a + 0.62), sin(a + 0.62) * FLAT) * r * 0.30
		var hip2 := Vector2(cos(a - PI * 0.5 + 0.62), sin(a - PI * 0.5 + 0.62) * FLAT) * r * 0.30
		line(c, tip, hip, 2.0, Color(colors[1] as Color, alpha))
		line(c, tip, hip2, 2.0, Color(colors[0] as Color, alpha))
		px(c, tip - Vector2.ONE, 3.0, 2.0, Color(colors[2] as Color, alpha))
	ring(c, Vector2.ZERO, r, 2.0, Color(colors[1] as Color, alpha * 0.8), 3, frame / 2)
	ring(c, Vector2.ZERO, r * 0.16, 2.0, Color(colors[2] as Color, alpha))


# Rugido: hileras de dientes que se abren hacia fuera.
func _draw_roar() -> void:
	var q: float = _q()
	for wave: int in range(3):
		var w: float = clampf(q * 1.5 - 0.22 * float(wave), 0.0, 1.0)
		if w <= 0.0 or w >= 1.0:
			continue
		var r: float = radius * (0.18 + 0.82 * w)
		var n: int = clampi(int(r / 2.6), 10, 30)
		var fade: float = clampf((1.0 - w) * 2.4, 0.0, 1.0)
		for i: int in range(n):
			var a: float = TAU * (float(i) + 0.5 * float(wave % 2)) / float(n)
			var d := Vector2(cos(a), sin(a) * FLAT)
			var p: Vector2 = d * r
			var tooth: float = 6.0 - 1.5 * float(wave)
			line(self, p, p + d * tooth, 3.0, Color(ramp[1] as Color, fade))
			line(self, p + d * tooth, p + d * (tooth + 3.0), 1.0, Color(ramp[2] as Color, fade))
			if wave == 0:
				px(self, p - d * 3.0, 2.0, 2.0, Color(ramp[0] as Color, fade))
	if gold and q < 0.7:
		stamp(self, Vector2(0.0, -30.0 - 8.0 * q), "skull", "gold")


# Fogonazo en cono: tres lenguas y pavesas.
func _draw_fan() -> void:
	var q: float = _q()
	for k: int in range(3):
		var d: Vector2 = aim.rotated((float(k) - 1.0) * 0.42)
		var reach: float = radius * (1.0 if k == 1 else 0.7)
		var n: int = int(reach / 2.0)
		for i: int in range(n):
			var u: float = float(i) / float(n)
			if u < q * 1.1:
				continue
			var w: float = maxf(1.0, roundf(4.0 * (1.0 - u) * (1.0 - q * 0.5)))
			px(self, d * u * reach - Vector2(w, w) * 0.5, w, w, ramp[2 if u < 0.4 and q < 0.5 else 1] as Color)


# Sellos de papel que revolotean.
func _draw_paper() -> void:
	var q: float = _q()
	for i: int in range(amount):
		var a: float = TAU * float(i) / float(amount) + rnd(salt, i)
		var d: float = radius * sqrt(q) * (0.5 + 0.6 * rnd(salt, i + 2))
		var p := Vector2(cos(a) * d + sin(q * 9.0 + float(i)) * 3.0, sin(a) * d * 0.7 - 12.0 * sin(q * PI) + 10.0 * q)
		if q > 0.7 and (_step + i) % 2 == 0:
			continue
		if (_step + i) % 3 == 0:
			px(self, p - Vector2(1.0, 3.0), 2.0, 6.0, Color("#efe3c8"))
		else:
			stamp(self, p, "tag", "paper")


# Placas de escudo que se ensamblan alrededor del héroe.
func _draw_plates() -> void:
	var q: float = _q()
	var out: float = lerpf(20.0, 11.0, minf(1.0, q * 2.5))
	for i: int in range(amount):
		var a: float = TAU * float(i) / float(amount) - PI * 0.5
		if q > 0.65 and (_step + i) % 2 == 0:
			continue
		stamp(self, Vector2(cos(a) * out, sin(a) * out * 0.95 - 8.0), "plate", "gold" if gold else "tesla", 0.9)


# Mira luminosa que se cierra con chispas de anticipación donde va a caer algo.
func _draw_reticle() -> void:
	var q: float = _q()
	var r: float = radius * (1.28 - 0.28 * q)
	ring(self, Vector2.ZERO, r, 2.0, Color(ramp[1] as Color, 0.85), 2, _step)
	if q > 0.55:
		ring(self, Vector2.ZERO, radius * (1.0 - (q - 0.55) * 1.6), 1.0, Color(ramp[2] as Color, 0.9), 0, 0)
	shadow(self, Vector2.ZERO, 4.0 + 5.0 * q, 0.48)
	for i: int in range(4):
		var a: float = PI * 0.25 + PI * 0.5 * float(i)
		var d := Vector2(cos(a), sin(a) * FLAT)
		line(self, d * r * 0.68, d * r * 0.96, 2.0, Color.WHITE if q > 0.78 else ramp[2] as Color)
	if q > 0.6:
		star(self, Vector2.ZERO, 3.0 + 4.0 * ((q - 0.6) / 0.4), ramp, false)


# Gotas que salpican y dejan mancha.
func _draw_drops() -> void:
	var q: float = _q()
	for i: int in range(amount):
		var v: Vector2 = aim.rotated((rnd(salt, i) - 0.5) * 2.2) * radius * (0.5 + 0.7 * rnd(salt, i + 3))
		var fly: float = minf(1.0, q * 1.6)
		var p := Vector2(v.x * fly, v.y * FLAT * fly - sin(fly * PI) * 12.0 + 6.0 * fly)
		var s: float = 2.0 if i % 3 != 0 else 3.0
		px(self, p, s + (1.0 if fly >= 1.0 else 0.0), s if fly < 1.0 else 1.0, Color(ramp[1 if i % 2 == 0 else 0] as Color, _hold()))


# --- Estela de proyectiles propios ------------------------------------------------

func _track() -> void:
	var alive: bool = false
	while _trail.size() < refs.size():
		_trail.append([])
	for i: int in range(refs.size()):
		var spots: Array = _trail[i]
		if is_instance_valid(refs[i]) and not (refs[i] as Node).is_queued_for_deletion():
			alive = true
			spots.push_front((refs[i] as Node2D).global_position)
			if spots.size() > 9:
				spots.pop_back()
		elif not spots.is_empty():
			if refs[i] != null:
				var last: Vector2 = spots[0]
				refs[i] = null
				if not _remote:
					VfxForge.play("spark", last, {"ramp": "gold" if gold else "jade", "radius": 8.0, "amount": 5, "life": 0.22})
			spots.pop_back()
	if not alive and age > 0.1 and _trail.all(func(s: Array) -> bool: return s.is_empty()):
		age = life


func _draw_trail() -> void:
	for spots: Array in _trail:
		for k: int in range(2, spots.size(), 2):
			var p: Vector2 = (spots[k] as Vector2) - global_position
			var s: float = 4.0 - float(k) * 0.4
			px(self, p - Vector2(s, 0.5), s * 2.0, 1.0, ramp[1 if k < 5 else 0] as Color)
			px(self, p - Vector2(0.5, s), 1.0, s * 2.0, ramp[1 if k < 5 else 0] as Color)
			if gold:
				px(self, p, 1.0, 1.0, Color("#fff8d6"))
