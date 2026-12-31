class_name VfxArcane
extends Node2D
## Efectos de un solo uso de Clérigo, Mago y Brujo. Un nodo por efecto (más una capa de suelo
## bajo los personajes), a 20 fotogramas por segundo y sin estado: todo sale del tiempo.
## "kind" elige el dibujo: _d_<kind> por encima de los personajes y _u_<kind> en el suelo.

const FPS: float = 20.0
const MAX_ALIVE: int = 90
const HOLY: Array = [Color("#FFFBE0"), Color("#FFE27A"), Color("#E0A93A")]
const GLASS: Array = [Color("#FFE27A"), Color("#5CD6F5"), Color("#FF8A6A"), Color("#FFFBE0")]
const ASTRAL: Array = [Color("#EFFFFF"), Color("#A6E9FF"), Color("#74C7FF"), Color("#3B7FD6")]
const FROST: Array = [Color("#FFFFFF"), Color("#EFFFFF"), Color("#A6E9FF"), Color("#74C7FF")]
const EMBER: Array = [Color("#FFFBE0"), Color("#FFC45A"), Color("#FF8A3C"), Color("#C8372D")]
const VOID: Array = [Color("#FFD9F0"), Color("#B46BFF"), Color("#7A35C0"), Color("#37194F")]
const BLOOD: Array = [Color("#FFD9F0"), Color("#FF63A5"), Color("#B46BFF"), Color("#7A35C0")]
const GOLD: Color = Color("#F0CA74")
const INK: Color = Color("#14121D")
const SOOT: Color = Color("#2A1620")
const LIFE: Dictionary = {
	"charge": 0.40, "aegis": 0.58, "holy_nova": 0.62, "ward_pop": 0.32, "hammer_hit": 0.52, "judgment_land": 0.88,
	"guard_block": 0.48, "chain_snap": 0.50, "glass_burst": 0.52, "light_drop": 0.38, "martyr": 0.88,
	"muzzle": 0.26, "bolt_hit": 0.36, "nova": 0.66, "nova_back": 0.42, "blink_out": 0.40, "blink_in": 0.42,
	"shatter": 0.72, "meteor_land": 1.05, "implode": 0.80, "swallow": 0.34, "fizzle": 0.28,
	"lance_hit": 0.34, "entropy": 0.78, "wisp": 0.48, "brand": 0.52, "reap": 0.56, "rift": 0.55,
	"debt_sign": 0.40, "debt_pay": 0.76, "debt_fly": 0.32, "avatar_in": 0.78, "avatar_out": 0.50, "rip": 0.34, "hunt": 0.40,
	"seam_open": 0.50, "eye_open": 0.50, "tithe": 0.62,
}

## Luz y partículas de cada efecto: [colores, radio, parte del radio propio, fuerza, tipo, cuántas].
const SHINE: Dictionary = {
	"aegis": [HOLY, 40.0, 1.2, 0.7, "mote", 6], "holy_nova": [HOLY, 40.0, 1.6, 0.9, "mote", 9],
	"ward_pop": [HOLY, 34.0, 0.0, 0.5, "", 0], "hammer_hit": [HOLY, 34.0, 1.4, 0.9, "spark", 8],
	"judgment_land": [HOLY, 60.0, 2.0, 1.0, "ember", 12], "guard_block": [HOLY, 40.0, 1.2, 0.8, "shard", 6],
	"glass_burst": [HOLY, 30.0, 1.3, 0.7, "shard", 7], "light_drop": [HOLY, 34.0, 0.0, 0.5, "mote", 3],
	"martyr": [HOLY, 50.0, 1.7, 0.9, "mote", 10], "bolt_hit": [ASTRAL, 60.0, 0.0, 0.8, "spark", 6],
	"nova": [ASTRAL, 40.0, 1.6, 0.9, "mote", 10], "nova_back": [ASTRAL, 60.0, 0.0, 0.6, "mote", 4],
	"blink_out": [ASTRAL, 60.0, 0.0, 0.7, "mote", 6], "blink_in": [ASTRAL, 66.0, 0.0, 0.8, "mote", 6],
	"shatter": [FROST, 34.0, 1.5, 0.8, "shard", 9], "meteor_land": [EMBER, 60.0, 2.2, 1.0, "ember", 16],
	"implode": [ASTRAL, 50.0, 1.7, 0.9, "mote", 10], "lance_hit": [VOID, 54.0, 0.0, 0.7, "spark", 5],
	"entropy": [VOID, 34.0, 1.6, 0.8, "mote", 9], "wisp": [BLOOD, 32.0, 0.0, 0.4, "", 0],
	"brand": [VOID, 44.0, 0.0, 0.6, "mote", 4], "reap": [BLOOD, 60.0, 0.0, 0.8, "spark", 7],
	"rift": [VOID, 34.0, 1.8, 0.8, "mote", 7], "debt_pay": [BLOOD, 40.0, 1.6, 0.8, "ember", 9],
	"avatar_in": [BLOOD, 50.0, 1.6, 0.8, "mote", 9], "avatar_out": [VOID, 60.0, 0.0, 0.6, "smoke", 5],
	"rip": [BLOOD, 40.0, 0.0, 0.5, "spark", 4],
	"chain_snap": [HOLY, 48.0, 0.0, 0.6, "spark", 4], "swallow": [VOID, 46.0, 0.0, 0.6, "mote", 3], "fizzle": [ASTRAL, 40.0, 0.0, 0.4, "mote", 2],
	"seam_open": [BLOOD, 40.0, 0.0, 0.6, "spark", 4], "eye_open": [VOID, 34.0, 0.0, 0.4, "", 0], "tithe": [BLOOD, 44.0, 0.0, 0.6, "mote", 4],
	"hunt": [VOID, 40.0, 0.0, 0.5, "", 0], "debt_sign": [BLOOD, 40.0, 0.0, 0.5, "", 0], "debt_fly": [BLOOD, 40.0, 0.0, 0.6, "", 0],
}

var kind: String = "charge"
var life: float = 0.4
var radius: float = 40.0
var mastered: bool = false
var dir: Vector2 = Vector2.RIGHT
## Segundo punto (en local): destino de hilos, saltos y estelas.
var to: Vector2 = Vector2.ZERO
var glyph: String = ""
var colors: Array = HOLY
var salt: int = 0
var follow: Node2D = null
var texture: Texture2D = null
var flip: bool = false

var _elapsed: float = 0.0
var _frame: int = 0
var _under: _Under = null


class _Under:
	extends Node2D

	func _draw() -> void:
		(get_parent() as VfxArcane).paint("_u_", self)


## Lanza un efecto. `near` es cualquier nodo del árbol; opts asigna las variables de arriba.
static func play(near: Node, p_kind: String, pos: Vector2, opts: Dictionary = {}) -> VfxArcane:
	if near == null or not near.is_inside_tree():
		return null
	var world: Node = near.get_tree().get_first_node_in_group("world_root")
	if world == null or not world.has_method("get_effects_layer"):
		return null
	if near.get_tree().get_node_count_in_group("arcane_vfx") >= MAX_ALIVE:
		return null
	var fx := VfxArcane.new()
	fx.kind = p_kind
	fx.life = float(LIFE.get(p_kind, 0.4))
	fx.salt = int(pos.x * 3.0 + pos.y * 7.0) % 97
	for k: String in opts:
		fx.set(k, opts[k])
	fx.position = pos.round()
	(world.call("get_effects_layer") as Node).add_child(fx)
	NetFx.emit_vfx("arcane", p_kind, pos, opts)
	return fx


static func shake(near: Node, strength: float) -> void:
	var world: Node = near.get_tree().get_first_node_in_group("world_root")
	if world != null and world.has_method("add_shake"):
		world.call("add_shake", strength)


func _ready() -> void:
	add_to_group("arcane_vfx")
	_shine()
	EventBus.zone_changed.connect(_on_zone_changed)
	EventBus.player_died.connect(queue_free)
	if has_method("_u_" + kind):
		_under = _Under.new()
		_under.z_as_relative = false
		_under.z_index = -1
		add_child(_under)


func _shine() -> void:
	if kind == "charge" or kind == "muzzle":
		LightField.flash(self, global_position, 62.0, Color(colors[1] as Color, 0.6), life)
		return
	if not SHINE.has(kind):
		return
	var s: Array = SHINE[kind]
	var tones: Array = s[0]
	if kind == "fizzle":
		tones = colors
	# Los que van de un sitio a otro alumbran el recorrido
	var span: Vector2 = to if kind == "debt_fly" else Vector2.ZERO
	LightField.flash(self, global_position, float(s[1]) + radius * float(s[2]), Color(tones[1] as Color, float(s[3])), minf(0.7, life * 0.8), span)
	if int(s[5]) > 0:
		FxParticles.burst(str(s[4]), global_position, int(s[5]), tones, maxf(70.0, radius * 1.7))
	if kind == "meteor_land":
		FxParticles.burst("smoke", global_position, 6, FxParticles.SMOKE, radius * 1.4)
		FxParticles.burst("spark", global_position, 10, EMBER, radius * 3.0)


func _on_zone_changed(_zone_id: String, _zone_name: String) -> void:
	queue_free()


func _physics_process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= life:
		queue_free()
		return
	if is_instance_valid(follow):
		position = follow.global_position.round()
	var f: int = int(_elapsed * FPS)
	if f != _frame:
		_frame = f
		queue_redraw()
		if _under != null:
			_under.queue_redraw()


func _draw() -> void:
	paint("_d_", self)


func paint(prefix: String, ci: CanvasItem) -> void:
	if has_method(prefix + kind):
		# El fotograma en curso cuenta desde el primero: ninguno sale vacío.
		call(prefix + kind, ci, clampf((float(_frame) + 0.6) / (life * FPS), 0.0, 1.0))


func _fade(t: float, from: float = 0.6) -> float:
	return 1.0 if t < from else snappedf(1.0 - (t - from) / (1.0 - from), 0.25)


# --- Carga en el héroe ----------------------------------------------------------

func _u_charge(ci: CanvasItem, t: float) -> void:
	var main: Color = colors[1] as Color
	var r: float = 15.0
	ArcaneInk.arc(ci, Vector2.ZERO, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(t * 2.5, 0.0, 1.0), Color(main, _fade(t)), 2)
	ArcaneInk.ring(ci, Vector2.ZERO, r * (1.35 - 0.35 * minf(1.0, t * 2.0)), Color(colors[0] as Color, _fade(t, 0.4) * 0.75), 1, 8, -_frame)
	if t > 0.32:
		ArcaneInk.ring(ci, Vector2.ZERO, r + 11.0 * (t - 0.32), Color(colors[2] as Color, _fade(t, 0.5) * 0.85), 2, 6, _frame)
	if t > 0.68:
		ArcaneInk.disc(ci, Vector2.ZERO, r * 0.65, Color(colors[0] as Color, 0.26 * _fade(t, 0.68)))
	if mastered:
		ArcaneInk.ring(ci, Vector2.ZERO, 20.0, Color(colors[0] as Color, _fade(t) * 0.9), 1, 12, _frame)
		for i: int in range(4):
			var d := Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(i))
			ArcaneInk.dot(ci, Vector2(d.x, d.y * ArcaneInk.SQ) * 21.0, 3.0, Color(colors[1] as Color, _fade(t)))


func _d_charge(ci: CanvasItem, t: float) -> void:
	ArcaneInk.gather(ci, Vector2(0.0, -11.0), 14 if mastered else 10, 27.0, colors, clampf(t * 1.85, 0.0, 1.0), salt)
	if t > 0.55 and t < 0.92:
		var pulse: float = sin(((t - 0.55) / 0.37) * PI)
		var arm: float = 7.0 + 7.0 * pulse
		ArcaneInk.line(ci, Vector2(-arm, -11.0), Vector2(arm, -11.0), Color(colors[0] as Color, pulse), 2)
		ArcaneInk.line(ci, Vector2(0.0, -11.0 - arm), Vector2(0.0, -11.0 + arm), Color(colors[0] as Color, pulse), 2)
	var p := Vector2(0.0, -42.0)
	var fly: float = clampf((t - 0.55) / 0.45, 0.0, 1.0)
	if fly <= 0.0:
		for o: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			ArcaneInk.glyph(ci, glyph, p + o, t * 2.6, INK, 2)
	ArcaneInk.glyph(ci, glyph, p, t * 2.6, (colors[0] if t > 0.38 else colors[1]) as Color, 2, fly)
	if mastered and t < 0.7:
		for d: Vector2 in [Vector2(-14.0, 0.0), Vector2(14.0, 0.0), Vector2(0.0, -14.0)]:
			ArcaneInk.dot(ci, p + d, 4.0, INK)
			ArcaneInk.dot(ci, p + d, 2.0, colors[1] as Color)


# --- Clérigo --------------------------------------------------------------------

func _u_aegis(ci: CanvasItem, t: float) -> void:
	var a: float = _fade(t)
	var r: float = radius * ArcaneInk.ease_out(t)
	ArcaneInk.ring(ci, Vector2.ZERO, r, Color(HOLY[0] as Color, a), 3)
	ArcaneInk.ring(ci, Vector2.ZERO, r - 5.0, Color(HOLY[1] as Color, a * 0.8), 2, 16, _frame)
	ArcaneInk.ring(ci, Vector2.ZERO, r - 11.0, Color(HOLY[2] as Color, a * 0.5), 2, 10, -_frame)
	# Sol de ocho puntas grabado en el suelo
	var pts := PackedVector2Array()
	for i: int in range(17):
		var d := Vector2.from_angle(TAU * float(i) / 16.0)
		pts.append(Vector2(d.x, d.y * ArcaneInk.SQ) * minf(r, 34.0) * (1.0 if i % 2 == 0 else 0.52))
	ArcaneInk.path(ci, pts, Color(HOLY[1] as Color, a * 0.9), 2)
	if mastered:
		ArcaneInk.ring(ci, Vector2.ZERO, r * 0.72, Color(GLASS[1] as Color, a * 0.9), 2, 8, _frame)


func _d_aegis(ci: CanvasItem, t: float) -> void:
	# Seis vidrieras que se alzan y se cierran sobre el cuerpo
	var close: float = lerpf(26.0, 11.0, ArcaneInk.ease_out(t))
	for i: int in range(8 if mastered else 6):
		var an: float = TAU * float(i) / (8.0 if mastered else 6.0) + t * 1.6
		var p := Vector2(cos(an) * close, sin(an) * close * ArcaneInk.SQ - 10.0 - 6.0 * sin(t * PI))
		if t < 0.82 or (i + _frame) % 2 == 0:
			ArcaneInk.stamp(ci, "glass", p, 0.0, Color(1.0, 1.0, 1.0, _fade(t, 0.7)))
	ArcaneInk.debris(ci, Vector2(0.0, -4.0), 14, radius * 0.8, 20.0, GLASS if mastered else HOLY, 2.0, t, salt)


func _u_holy_nova(ci: CanvasItem, t: float) -> void:
	var wave_t: float = clampf(t * 1.45, 0.0, 1.0)
	var a: float = _fade(wave_t, 0.45)
	var r: float = radius * ArcaneInk.ease_out(wave_t)
	var res_a: float = _fade(t, 0.55)
	# Residuo sacro grabado en el suelo que se apaga despacio
	ArcaneInk.disc(ci, Vector2.ZERO, radius * 0.78 * minf(1.0, t * 3.5), Color(HOLY[2] as Color, 0.24 * res_a))
	for i: int in range(4):
		var d := Vector2.from_angle(PI * 0.5 * float(i))
		ArcaneInk.line(ci, Vector2.ZERO, Vector2(d.x, d.y * ArcaneInk.SQ) * radius * 0.85 * minf(1.0, t * 3.0), Color(HOLY[1] as Color, 0.65 * res_a), 2)
	if wave_t < 1.0:
		ArcaneInk.ring(ci, Vector2.ZERO, r, Color(HOLY[0] as Color, a), 3)
		ArcaneInk.ring(ci, Vector2.ZERO, maxf(2.0, r - 4.0), Color(HOLY[1] as Color, a * 0.9), 3, 12, _frame)
		if mastered:
			ArcaneInk.ring(ci, Vector2.ZERO, maxf(2.0, r - 9.0), Color(GLASS[2] as Color, a), 2, 12, -_frame)


func _d_holy_nova(ci: CanvasItem, t: float) -> void:
	if t < 0.16:
		ArcaneInk.disc(ci, Vector2(0.0, -4.0), radius * 0.45 * (1.0 - t * 3.5), Color.WHITE, true)
	var wave_t: float = clampf(t * 1.35, 0.0, 1.0)
	for i: int in range(8):
		var d := Vector2.from_angle(TAU * float(i) / 8.0 + 0.2)
		var p := Vector2(d.x, d.y * ArcaneInk.SQ) * radius * 0.92 * ArcaneInk.ease_out(wave_t) + Vector2(0.0, -8.0)
		ArcaneInk.stamp(ci, "cross", p, 0.0, Color(1.0, 1.0, 1.0, _fade(t, 0.55)))
	ArcaneInk.debris(ci, Vector2(0.0, -4.0), 14, radius * 0.9, 20.0, GLASS if mastered else HOLY, 2.0, t, salt)


func _d_ward_pop(ci: CanvasItem, t: float) -> void:
	ArcaneInk.ring(ci, Vector2.ZERO, 3.0 + 7.0 * t, Color(HOLY[0] as Color, _fade(t)), 2, 4, _frame, 1.0)
	ArcaneInk.debris(ci, Vector2.ZERO, 6, 12.0, 5.0, GLASS, 2.0, t, salt)
	# La luz robada vuelve al escudo
	ArcaneInk.dot(ci, to * t * t, 3.0, HOLY[0] as Color)
	ArcaneInk.dot(ci, to * maxf(0.0, t * t - 0.12), 2.0, HOLY[1] as Color)


func _u_hammer_hit(ci: CanvasItem, t: float) -> void:
	var wave_t: float = clampf(t * 1.5, 0.0, 1.0)
	var a: float = _fade(t, 0.55)
	ArcaneInk.disc(ci, Vector2(0.0, 6.0), radius * 0.55 * minf(1.0, t * 4.0), Color(HOLY[2] as Color, 0.30 * a))
	if wave_t < 1.0:
		ArcaneInk.ring(ci, Vector2(0.0, 6.0), radius * ArcaneInk.ease_out(wave_t), Color(HOLY[0] as Color, _fade(wave_t, 0.45)), 3)
	for i: int in range(6):
		var d := Vector2.from_angle(TAU * float(i) / 6.0 + float(salt))
		ArcaneInk.crack(ci, Vector2(0.0, 6.0), Vector2(0.0, 6.0) + Vector2(d.x, d.y * ArcaneInk.SQ) * radius * 0.92 * minf(1.0, t * 3.5), Color(HOLY[1 if t < 0.35 else 2] as Color, a), 3.0, salt + i, 2)


func _d_hammer_hit(ci: CanvasItem, t: float) -> void:
	if t < 0.45:
		var len: float = 20.0 * (1.0 - t * 1.5)
		for d: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP * 1.35, Vector2.DOWN]:
			ArcaneInk.line(ci, d * 2.0, d * len, HOLY[0] as Color, 3)
		ArcaneInk.dot(ci, Vector2.ZERO, 9.0, Color.WHITE)
	ArcaneInk.debris(ci, Vector2.ZERO, 16, radius, 18.0, GLASS if mastered else HOLY, 3.0, t, salt)


func _u_judgment_land(ci: CanvasItem, t: float) -> void:
	var a: float = _fade(t, 0.55)
	var wave_t: float = clampf(t * 1.5, 0.0, 1.0)
	ArcaneInk.disc(ci, Vector2.ZERO, radius * 0.95, Color(HOLY[1 if t < 0.25 else 2] as Color, 0.46 * a), t < 0.14)
	if wave_t < 1.0:
		ArcaneInk.ring(ci, Vector2.ZERO, radius * (0.45 + 0.55 * ArcaneInk.ease_out(wave_t)), Color(HOLY[0] as Color, _fade(wave_t, 0.4)), 4)
	ArcaneInk.ring(ci, Vector2.ZERO, radius * 0.72, Color(HOLY[1] as Color, 0.7 * a), 2, 12, _frame)
	for i: int in range(8):
		var d := Vector2.from_angle(TAU * float(i) / 8.0 + 0.4)
		ArcaneInk.crack(ci, Vector2.ZERO, Vector2(d.x, d.y * ArcaneInk.SQ) * radius * 0.98 * minf(1.0, t * 4.0), Color(HOLY[0 if t < 0.22 else 2] as Color, a), 4.5, salt + i, 2)


func _d_judgment_land(ci: CanvasItem, t: float) -> void:
	# Columna escalonada de gran impacto; fogonazo inicial blanco y brasas ascendentes
	var w: float = lerpf(radius * 0.78, 1.0, ArcaneInk.ease_out(clampf(t * 1.3, 0.0, 1.0)))
	var top: float = -260.0
	if t < 0.12:
		ci.draw_rect(Rect2(Vector2(-radius * 0.85, top).round(), Vector2(radius * 1.7, -top).round()), Color(1.0, 1.0, 0.94, 0.92))
	if t < 0.68:
		ci.draw_rect(Rect2(Vector2(-w, top).round(), Vector2(w * 2.0, -top).round()), Color(HOLY[1] as Color, 0.52 * _fade(t, 0.35)))
		ci.draw_rect(Rect2(Vector2(-w * 0.62, top).round(), Vector2(w * 1.24, -top).round()), Color(HOLY[0] as Color, 0.86 * _fade(t, 0.35)))
		for s: int in range(3):
			var half: float = roundf(w + 6.0 - 2.0 * float(s))
			ci.draw_rect(Rect2(-half, -8.0 - 7.0 * float(s), half * 2.0, 8.0), Color(HOLY[1] as Color, 0.60 * _fade(t, 0.35)))
		for i: int in range(20):
			var y: float = -fposmod(float(i) * 14.0 + _elapsed * 290.0, 260.0)
			ArcaneInk.dot(ci, Vector2((w + 2.0) * (1.0 if i % 2 == 0 else -1.0), y), 4.0, Color((GLASS if mastered else HOLY)[i % 3] as Color, _fade(t, 0.4)))
	ArcaneInk.debris(ci, Vector2.ZERO, 20, radius * 1.0, 32.0, GLASS if mastered else HOLY, 3.0, minf(1.0, t * 1.15), salt)


func _u_guard_block(ci: CanvasItem, t: float) -> void:
	ArcaneInk.ring(ci, Vector2.ZERO, radius * ArcaneInk.ease_out(t), Color(HOLY[0] as Color, _fade(t, 0.5)), 3, 14, _frame)
	ArcaneInk.ring(ci, Vector2.ZERO, radius * ArcaneInk.ease_out(t) * 0.8, Color(GLASS[1] as Color, _fade(t, 0.5) * 0.8), 2, 9, -_frame)


func _d_guard_block(ci: CanvasItem, t: float) -> void:
	# La vidriera salta en pedazos hacia fuera
	for i: int in range(12):
		var d := Vector2.from_angle(TAU * (float(i) + ArcaneInk.rnd(i, salt)) / 12.0)
		var p := Vector2(d.x, d.y * ArcaneInk.SQ) * (12.0 + (radius - 14.0) * ArcaneInk.ease_out(t)) + Vector2(0.0, -9.0 - 10.0 * sin(t * PI))
		ArcaneInk.stamp(ci, "glass", p, d.angle() + t * 5.0, Color(1.0, 1.0, 1.0, _fade(t)))
	if mastered and t < 0.8:
		# Hoja de luz: el siguiente golpe va armado
		var up: float = ArcaneInk.ease_out(minf(1.0, t * 2.0)) * 20.0
		ArcaneInk.line(ci, Vector2(0.0, -22.0), Vector2(0.0, -22.0 - up), HOLY[0] as Color, 3)
		ArcaneInk.line(ci, Vector2(-5.0, -22.0), Vector2(5.0, -22.0), HOLY[2] as Color, 2)


func _d_chain_snap(ci: CanvasItem, t: float) -> void:
	for i: int in range(8):
		var a: float = TAU * float(i) / 8.0
		var p := Vector2(cos(a) * 20.0 * t, sin(a) * 10.0 * t - 22.0 * 4.0 * t * (1.0 - t) * 0.6 + 10.0 * t * t)
		ArcaneInk.stamp(ci, "link_a" if i % 2 == 0 else "link_b", p, a + t * 6.0, Color(1.0, 1.0, 1.0, _fade(t)))


func _u_glass_burst(ci: CanvasItem, t: float) -> void:
	ArcaneInk.ring(ci, Vector2.ZERO, radius * ArcaneInk.ease_out(t), Color(HOLY[1] as Color, _fade(t, 0.5)), 2, 10, _frame)


func _d_glass_burst(ci: CanvasItem, t: float) -> void:
	for i: int in range(14):
		var a: float = TAU * (float(i) + 0.6 * ArcaneInk.rnd(i, salt)) / 14.0
		var d: float = radius * (0.5 + 0.5 * ArcaneInk.rnd(i, salt + 2)) * ArcaneInk.ease_out(t)
		ArcaneInk.stamp(ci, "glass", Vector2(cos(a) * d, sin(a) * d * ArcaneInk.SQ - 8.0 - 30.0 * t * (1.0 - t)), a + t * 4.0, Color(1.0, 1.0, 1.0, _fade(t)))


func _d_light_drop(ci: CanvasItem, t: float) -> void:
	# Gota de luz que salta del cáliz al enemigo
	for i: int in range(5):
		var k: float = clampf(t * 1.5 - float(i) * 0.06, 0.0, 1.0)
		ArcaneInk.dot(ci, to * k + Vector2(0.0, -26.0 * 4.0 * k * (1.0 - k)), 4.0 if i == 0 else 2.0, HOLY[mini(i, 2)] as Color)
	if t > 0.66:
		ArcaneInk.debris(ci, to, 8, 13.0, 9.0, HOLY, 2.0, (t - 0.66) / 0.34, salt)


func _u_martyr(ci: CanvasItem, t: float) -> void:
	ArcaneInk.disc(ci, Vector2.ZERO, radius * ArcaneInk.ease_out(t), Color(HOLY[1] as Color, 0.3 * _fade(t, 0.4)))
	ArcaneInk.ring(ci, Vector2.ZERO, radius * ArcaneInk.ease_out(t), Color(HOLY[0] as Color, _fade(t)), 3)


func _d_martyr(ci: CanvasItem, t: float) -> void:
	for side: float in [-1.0, 1.0]:
		for i: int in range(5):
			var a: float = -PI * 0.5 + side * (0.35 + 0.32 * float(i))
			var p := Vector2.from_angle(a) * (30.0 - 3.0 * float(i)) * minf(1.0, t * 3.0)
			ArcaneInk.line(ci, Vector2(side * 3.0, -12.0), Vector2(side * 3.0, -12.0) + p, Color(HOLY[i % 2] as Color, _fade(t)), 3)
	ArcaneInk.debris(ci, Vector2(0.0, -8.0), 16, radius, 26.0, HOLY, 3.0, t, salt)


# --- Mago -----------------------------------------------------------------------

func _d_muzzle(ci: CanvasItem, t: float) -> void:
	# Aro que se abre de cara al disparo
	var side: Vector2 = dir.orthogonal()
	var w: float = 4.0 + 7.0 * ArcaneInk.ease_out(t)
	var pts := PackedVector2Array()
	for i: int in range(13):
		var a: float = TAU * float(i) / 12.0
		pts.append(dir * cos(a) * w * 0.38 + side * sin(a) * w)
	ArcaneInk.path(ci, pts, Color(colors[1] as Color, _fade(t, 0.5)), 2)
	for i: int in range(3):
		var s: float = float(i - 1) * 0.5
		ArcaneInk.line(ci, dir * 4.0, (dir + side * s).normalized() * (9.0 + 12.0 * t), Color(colors[0] as Color, _fade(t, 0.4)), 2)
	if mastered:
		ArcaneInk.debris(ci, Vector2.ZERO, 6, 16.0, 6.0, colors, 2.0, t, salt)


func _d_bolt_hit(ci: CanvasItem, t: float) -> void:
	if t < 0.26:
		ArcaneInk.dot(ci, Vector2.ZERO, 8.0 * (1.0 - t * 2.5), Color.WHITE)
	for i: int in range(6):
		var d := Vector2.from_angle(TAU * float(i) / 6.0 + float(salt))
		var tip: Vector2 = d * (8.0 + 18.0 * ArcaneInk.ease_out(t)) * (1.0 if i % 2 == 0 else 0.72)
		ArcaneInk.line(ci, d * 14.0 * t, tip, Color(ASTRAL[i % 3] as Color, _fade(t, 0.5)), 2)
	if t < 0.38:
		ArcaneInk.stamp(ci, "bolt_m" if mastered else "bolt", Vector2.ZERO, PI * 0.25)
	ArcaneInk.debris(ci, Vector2.ZERO, 12, 22.0, 13.0, ASTRAL if not mastered else [GOLD, ASTRAL[0], ASTRAL[2]], 2.0, t, salt)


func _constellation(ci: CanvasItem, r: float, a: float, spin: float) -> void:
	var prev := Vector2.ZERO
	for i: int in range(10):
		var an: float = TAU * float(i) / 9.0 + spin
		var p := Vector2(cos(an), sin(an) * ArcaneInk.SQ) * r * (0.86 + 0.14 * ArcaneInk.rnd(i % 9, 3)) + Vector2(0.0, -4.0 - 7.0 * ArcaneInk.rnd(i % 9, 8))
		if i > 0:
			ArcaneInk.line(ci, prev, p, Color(ASTRAL[2] as Color, 0.55 * a), 1)
		ArcaneInk.dot(ci, p, 3.0 if (i + _frame) % 3 == 0 else 2.0, Color(ASTRAL[0] as Color, a))
		ArcaneInk.dot(ci, p + Vector2(0.0, -3.0), 1.0, Color(ASTRAL[1] as Color, a))
		ArcaneInk.dot(ci, p + Vector2(0.0, 3.0), 1.0, Color(ASTRAL[1] as Color, a))
		prev = p


func _u_nova(ci: CanvasItem, t: float) -> void:
	var wave_t: float = clampf(t * 1.4, 0.0, 1.0)
	var a: float = _fade(wave_t, 0.5)
	var res_a: float = _fade(t, 0.58)
	var r: float = radius * ArcaneInk.ease_out(wave_t)
	# Residuo estelar en el suelo (exactamente dentro de radius)
	ArcaneInk.disc(ci, Vector2.ZERO, radius * 0.90 * minf(1.0, t * 3.0), Color(ASTRAL[3] as Color, 0.28 * res_a))
	for i: int in range(8):
		var an: float = TAU * float(i) / 8.0 + float(salt)
		var dp: float = radius * (0.35 + 0.55 * ArcaneInk.rnd(i, salt))
		ArcaneInk.dot(ci, Vector2(cos(an) * dp, sin(an) * dp * ArcaneInk.SQ), 2.0, Color(ASTRAL[0 if (i + _frame) % 2 == 0 else 1] as Color, res_a * 0.85))
	if wave_t < 1.0:
		ArcaneInk.ring(ci, Vector2.ZERO, r, Color(ASTRAL[0] as Color, a), 3)
		ArcaneInk.ring(ci, Vector2.ZERO, maxf(2.0, r - 4.0), Color(ASTRAL[2] as Color, a * 0.85), 3, 20, _frame)
		ArcaneInk.ring(ci, Vector2.ZERO, maxf(2.0, r - 10.0), Color(ASTRAL[3] as Color, a * 0.6), 2, 14, -_frame)
		if mastered:
			ArcaneInk.ring(ci, Vector2.ZERO, r * 0.6, Color(GOLD, a), 2, 24, _frame)


func _d_nova(ci: CanvasItem, t: float) -> void:
	if t < 0.16:
		ArcaneInk.disc(ci, Vector2(0.0, -4.0), radius * 0.42 * (1.0 - t * 4.0), Color.WHITE, true)
	var wave_t: float = clampf(t * 1.35, 0.0, 1.0)
	_constellation(ci, radius * ArcaneInk.ease_out(wave_t), _fade(t, 0.55), t * 0.9)
	ArcaneInk.debris(ci, Vector2(0.0, -6.0), 14, radius * 0.95, 22.0, [GOLD, ASTRAL[0], ASTRAL[1]] if mastered else ASTRAL, 2.0, t, salt)


func _u_nova_back(ci: CanvasItem, t: float) -> void:
	ArcaneInk.ring(ci, Vector2.ZERO, 6.0 + 24.0 * ArcaneInk.ease_out(t), Color(GOLD, _fade(t, 0.4)), 2, 8, _frame)


func _d_nova_back(ci: CanvasItem, t: float) -> void:
	# La onda contraída se apaga en una estrella de cuatro puntas
	var c := Vector2(0.0, -8.0)
	for i: int in range(4):
		var d := Vector2.from_angle(PI * 0.5 * float(i))
		ArcaneInk.line(ci, c + d * 20.0 * t, c + d * (8.0 + 16.0 * ArcaneInk.ease_out(t)), Color(ASTRAL[0] as Color, _fade(t, 0.4)), 3)
	ArcaneInk.debris(ci, c, 12, 26.0, 16.0, [GOLD, ASTRAL[0], ASTRAL[2]], 2.0, t, salt)


# El cuerpo se rompe en tiras horizontales que se separan (salida) o encajan (llegada).
func _slices(ci: CanvasItem, k: float, a: float) -> void:
	if texture == null:
		return
	var sz: Vector2 = texture.get_size()
	for i: int in range(int(sz.y / 3.0)):
		var shift: float = (1.0 if i % 2 == 0 else -1.0) * (6.0 + 12.0 * ArcaneInk.rnd(i, salt)) * k
		var src := Rect2(0.0, float(i) * 3.0, sz.x, 3.0)
		var dst := Rect2(Vector2(-sz.x * 0.5 + shift, -sz.y + 2.0 + float(i) * 3.0).round(), Vector2(-sz.x if flip else sz.x, 3.0))
		ci.draw_texture_rect_region(texture, dst, src, Color(0.55, 1.25, 1.9, a))


func _u_blink_out(ci: CanvasItem, t: float) -> void:
	ArcaneInk.ring(ci, Vector2.ZERO, 4.0 + 16.0 * t, Color(ASTRAL[2] as Color, _fade(t, 0.4)), 2, 8, _frame)


func _d_blink_out(ci: CanvasItem, t: float) -> void:
	_slices(ci, t, _fade(t, 0.3) * 0.9)
	# Hilo de esquirlas hasta el destino
	for i: int in range(9):
		var f: float = (float(i) + 0.5) / 9.0
		if t > f * 0.7 and t < f * 0.7 + 0.35:
			ArcaneInk.stamp(ci, "shard", to * f + Vector2(0.0, -10.0 + 3.0 * sin(float(i) * 2.2)), to.angle(), Color(1.0, 1.0, 1.0, 0.9))


func _u_blink_in(ci: CanvasItem, t: float) -> void:
	ArcaneInk.ring(ci, Vector2.ZERO, 24.0 * (1.0 - t), Color((GOLD if mastered else ASTRAL[1]) as Color, 0.9), 2, 8, -_frame)
	ArcaneInk.ring(ci, Vector2.ZERO, 26.0 * ArcaneInk.ease_out(t), Color(ASTRAL[0] as Color, _fade(t, 0.3)), 2)


func _d_blink_in(ci: CanvasItem, t: float) -> void:
	for i: int in range(7):
		var a: float = TAU * float(i) / 7.0 + 0.3
		ArcaneInk.stamp(ci, "shard", Vector2(0.0, -10.0) + Vector2.from_angle(a) * 26.0 * (1.0 - ArcaneInk.ease_out(t)), a, Color(1.0, 1.0, 1.0, _fade(t, 0.5)))
	if t > 0.4:
		ArcaneInk.debris(ci, Vector2(0.0, -8.0), 8, 18.0, 12.0, ASTRAL, 2.0, (t - 0.4) / 0.6, salt)


func _u_shatter(ci: CanvasItem, t: float) -> void:
	var a: float = _fade(t, 0.55)
	var wave_t: float = clampf(t * 1.5, 0.0, 1.0)
	ArcaneInk.disc(ci, Vector2.ZERO, radius * minf(1.0, t * 4.5), Color(FROST[2] as Color, 0.40 * a))
	for i: int in range(6):
		var d := Vector2.from_angle(TAU * float(i) / 6.0 + 0.15)
		ArcaneInk.crack(ci, Vector2.ZERO, Vector2(d.x, d.y * ArcaneInk.SQ) * radius * 0.92 * minf(1.0, t * 3.5), Color(FROST[0 if t < 0.25 else 1] as Color, a * 0.85), 3.0, salt + i, 2)
	if wave_t < 1.0:
		ArcaneInk.ring(ci, Vector2.ZERO, radius * ArcaneInk.ease_out(wave_t), Color(FROST[0] as Color, _fade(wave_t, 0.45)), 3)


func _d_shatter(ci: CanvasItem, t: float) -> void:
	if t < 0.14:
		ArcaneInk.disc(ci, Vector2(0.0, -4.0), radius * 0.45, Color.WHITE, true)
	# Púas de hielo que brotan del suelo y esquirlas que vuelan
	var spikes: int = 11 if radius > 24.0 else 4
	for i: int in range(spikes):
		var a: float = TAU * float(i) / float(spikes) + 0.2
		var grow: float = clampf(t * 5.0 - 0.35 * ArcaneInk.rnd(i, salt), 0.0, 1.0)
		var sink: float = 6.0 * clampf((t - 0.62) / 0.38, 0.0, 1.0)
		if grow > 0.25 and t < 0.92:
			ArcaneInk.stamp(ci, "crystal", Vector2(cos(a), sin(a) * ArcaneInk.SQ) * radius * 0.66 + Vector2(0.0, -6.0 * grow + sink), 0.0, Color(1.0, 1.0, 1.0, _fade(t, 0.6)))
	for i: int in range(14):
		var an: float = TAU * (float(i) + ArcaneInk.rnd(i, salt)) / 14.0
		var d: float = radius * 0.98 * ArcaneInk.ease_out(minf(1.0, t * 1.25))
		ArcaneInk.stamp(ci, "shard", Vector2(cos(an) * d, sin(an) * d * ArcaneInk.SQ - 10.0 - 58.0 * t * (1.0 - t)), an + t * 3.5, Color(1.0, 1.0, 1.0, _fade(t)))


func _u_meteor_land(ci: CanvasItem, t: float) -> void:
	var a: float = _fade(t, 0.62)
	var wave_t: float = clampf(t * 1.85, 0.0, 1.0)
	ArcaneInk.disc(ci, Vector2.ZERO, radius * 0.72, Color(SOOT, 0.90 * a), true)
	ArcaneInk.disc(ci, Vector2.ZERO, radius * 0.56, Color(EMBER[3 if t > 0.55 else (2 if t > 0.25 else 1)] as Color, 0.78 * a))
	for i: int in range(10):
		var d := Vector2.from_angle(TAU * float(i) / 10.0 + 0.2)
		var reach: float = radius * (0.72 + 0.26 * ArcaneInk.rnd(i, 2))
		ArcaneInk.crack(ci, Vector2(d.x, d.y * ArcaneInk.SQ) * radius * 0.25, Vector2(d.x, d.y * ArcaneInk.SQ) * reach, Color(EMBER[0 if t < 0.18 else (1 if t < 0.45 else 3)] as Color, a), 5.0, i, 2)
	if wave_t < 1.0:
		ArcaneInk.ring(ci, Vector2.ZERO, radius * (0.25 + 0.75 * ArcaneInk.ease_out(wave_t)), Color(EMBER[0] as Color, _fade(wave_t, 0.35)), 4)
		ArcaneInk.ring(ci, Vector2.ZERO, radius * (0.18 + 0.68 * ArcaneInk.ease_out(wave_t)), Color(EMBER[1] as Color, _fade(wave_t, 0.35) * 0.85), 2, 10, _frame)


func _d_meteor_land(ci: CanvasItem, t: float) -> void:
	if t < 0.13:
		ArcaneInk.disc(ci, Vector2(0.0, -4.0), radius * (0.62 if t < 0.06 else 0.45), Color.WHITE if t < 0.06 else EMBER[0] as Color, t < 0.06)
	# Cascotes en parábola y columna de humo + brasas que suben
	for i: int in range(10):
		var a: float = TAU * (float(i) + ArcaneInk.rnd(i, salt)) / 10.0
		var d: float = radius * (0.55 + 0.45 * ArcaneInk.rnd(i, 4)) * minf(1.0, t * 1.2)
		var h: float = 165.0 * (0.6 + 0.5 * ArcaneInk.rnd(i, 6)) * t * (1.0 - t)
		if t < 0.95:
			ArcaneInk.stamp(ci, "rock", Vector2(cos(a) * d, sin(a) * d * ArcaneInk.SQ - h), a + t * 9.0)
	ArcaneInk.debris(ci, Vector2.ZERO, 22, radius * 1.0, 38.0, EMBER, 3.0, minf(1.0, t * 1.25), salt)
	if t > 0.16:
		for i: int in range(9):
			var k: float = (t - 0.16) / 0.84
			var p := Vector2((ArcaneInk.rnd(i, 1) - 0.5) * radius * 0.9, -6.0 - 40.0 * k * (0.5 + ArcaneInk.rnd(i, 3)))
			ArcaneInk.dot(ci, p, 8.0 - 4.5 * k, Color(SOOT, 0.60 * _fade(t, 0.55)))
			if i % 2 == 0 and t < 0.78:
				ArcaneInk.dot(ci, p + Vector2(2.0, -4.0), 2.0, Color(EMBER[1] as Color, _fade(t, 0.5)))


func _u_implode(ci: CanvasItem, t: float) -> void:
	if t < 0.30:
		var k0: float = t / 0.30
		ArcaneInk.ring(ci, Vector2.ZERO, radius * (1.0 - 0.82 * k0), Color(ASTRAL[0] as Color, 0.95), 3, 12, _frame)
		ArcaneInk.ring(ci, Vector2.ZERO, radius * 0.75 * (1.0 - 0.75 * k0), Color(GOLD, 0.85), 2, 8, -_frame)
	else:
		var k: float = (t - 0.30) / 0.70
		var wave_k: float = clampf(k * 1.45, 0.0, 1.0)
		ArcaneInk.disc(ci, Vector2.ZERO, radius * 0.85, Color(INK, 0.55 * _fade(k, 0.55)))
		if wave_k < 1.0:
			ArcaneInk.ring(ci, Vector2.ZERO, radius * ArcaneInk.ease_out(wave_k), Color(ASTRAL[0] as Color, _fade(wave_k, 0.45)), 4)
			ArcaneInk.ring(ci, Vector2.ZERO, radius * 0.82 * ArcaneInk.ease_out(wave_k), Color(VOID[1] as Color, _fade(wave_k, 0.45)), 3, 16, _frame)


func _d_implode(ci: CanvasItem, t: float) -> void:
	var c := Vector2(0.0, -10.0)
	if t < 0.30:
		var k0: float = t / 0.30
		ArcaneInk.ring(ci, c, 18.0 * (1.0 - k0 * 0.8), Color.WHITE, 3, 0, 0, 1.0)
		ArcaneInk.gather(ci, c, 12, radius * 0.85, [Color.WHITE, ASTRAL[0], GOLD, VOID[1]], k0, salt)
		return
	var k: float = (t - 0.30) / 0.70
	if k < 0.14:
		ArcaneInk.disc(ci, c, radius * 0.38, Color.WHITE, true)
	for i: int in range(10):
		var d := Vector2.from_angle(TAU * float(i) / 10.0 + 0.2)
		var col: Color = (GOLD if i % 2 == 0 else ASTRAL[1]) as Color
		ArcaneInk.line(ci, c + d * radius * 0.75 * k, c + d * (10.0 + radius * 0.9 * ArcaneInk.ease_out(k)), Color(col, _fade(k, 0.4)), 3 if i % 2 == 0 else 2)
	ArcaneInk.debris(ci, c, 20, radius, 26.0, [GOLD, ASTRAL[0], VOID[1], ASTRAL[2]], 3.0, k, salt)


func _d_swallow(ci: CanvasItem, t: float) -> void:
	# Un proyectil enemigo cae en espiral al pozo
	for i: int in range(5):
		var k: float = clampf(t - float(i) * 0.07, 0.0, 1.0)
		ArcaneInk.dot(ci, to + (-to).rotated(k * 3.6) * (1.0 - k), 4.0 - float(i) * 0.6, [Color.WHITE, GOLD, ASTRAL[1], ASTRAL[2], VOID[1]][i] as Color)


func _d_fizzle(ci: CanvasItem, t: float) -> void:
	ArcaneInk.debris(ci, Vector2.ZERO, 7, 11.0, 5.0, colors, 2.0, t, salt)


# --- Brujo ----------------------------------------------------------------------

func _d_lance_hit(ci: CanvasItem, t: float) -> void:
	# Tajo a lo largo del vuelo y sangre de sombra hacia atrás
	var side: Vector2 = dir.orthogonal()
	ArcaneInk.line(ci, -dir * 12.0 * (1.0 - t), dir * (10.0 + 16.0 * t), Color(BLOOD[0] as Color, _fade(t, 0.4)), 3)
	for s: float in [-1.0, 1.0]:
		ArcaneInk.line(ci, dir * 2.0, -dir * 9.0 * (0.4 + t) + side * s * 13.0 * ArcaneInk.ease_out(t), Color((BLOOD if mastered else VOID)[1] as Color, _fade(t, 0.4)), 2)
	ArcaneInk.debris(ci, Vector2.ZERO, 7, 16.0, 10.0, BLOOD if mastered else VOID, 2.0, t, salt)


func _u_entropy(ci: CanvasItem, t: float) -> void:
	var a: float = _fade(t, 0.60)
	var wave_t: float = clampf(t * 1.5, 0.0, 1.0)
	var r: float = radius * ArcaneInk.ease_out(wave_t)
	ArcaneInk.disc(ci, Vector2.ZERO, r, Color(VOID[3] as Color, 0.62 * a))
	for i: int in range(12):
		var d := Vector2.from_angle(TAU * float(i) / 12.0 + 0.13)
		var far: float = minf(radius, r * (0.82 + 0.18 * ArcaneInk.rnd(i, 5)))
		ArcaneInk.crack(ci, Vector2(d.x, d.y * ArcaneInk.SQ) * 7.0, Vector2(d.x, d.y * ArcaneInk.SQ) * far, Color(VOID[0 if t < 0.18 else (1 if i % 2 == 0 else 2)] as Color, a), 6.0, i + _frame / 3, 3 if i % 2 == 0 else 2)
	ArcaneInk.ring(ci, Vector2.ZERO, r, Color((BLOOD[1] if mastered else VOID[1]) as Color, a), 3, 18, _frame)
	if mastered:
		ArcaneInk.ring(ci, Vector2.ZERO, r * 0.55, Color(BLOOD[1] as Color, a), 2, 6, -_frame)


func _d_entropy(ci: CanvasItem, t: float) -> void:
	if t < 0.14:
		ArcaneInk.disc(ci, Vector2(0.0, -4.0), radius * 0.38, VOID[0] as Color, true)
	# Púas de sombra que asoman en el borde de la onda y volutas que suben del residuo
	for i: int in range(12):
		var d := Vector2.from_angle(TAU * float(i) / 12.0 + 0.13)
		var born: float = 0.12 + 0.18 * ArcaneInk.rnd(i, 2)
		if t < born or t > born + 0.55:
			continue
		var p := Vector2(d.x, d.y * ArcaneInk.SQ) * radius * (0.45 + 0.45 * ArcaneInk.rnd(i, 7))
		ArcaneInk.stamp(ci, "spike", p + Vector2(0.0, -4.0 + 4.0 * clampf((t - born - 0.35) / 0.2, 0.0, 1.0)), 0.0, Color(1.0, 1.0, 1.0, _fade(t)))
	if t > 0.28:
		for i: int in range(7):
			var an: float = TAU * float(i) / 7.0 + float(salt)
			var dist_w: float = radius * (0.25 + 0.6 * ArcaneInk.rnd(i, 9))
			var up: float = (t - 0.28) * 26.0 * (0.6 + ArcaneInk.rnd(i, 4))
			ArcaneInk.dot(ci, Vector2(cos(an) * dist_w, sin(an) * dist_w * ArcaneInk.SQ - up), 2.0, Color(VOID[1] as Color, _fade(t, 0.55)))


func _d_wisp(ci: CanvasItem, t: float) -> void:
	# Vida robada: tres hebras que vuelven al Errante trazando una curva
	var bend: Vector2 = to.orthogonal().normalized() * (14.0 if salt % 2 == 0 else -14.0)
	for i: int in range(6):
		var k: float = clampf(t * 1.25 - float(i) * 0.05, 0.0, 1.0)
		k *= k
		ArcaneInk.dot(ci, to * k + bend * sin(k * PI), 4.0 if i == 0 else 3.0 - float(i) * 0.35, (BLOOD[mini(i / 2, 2)]) as Color)


func _u_brand(ci: CanvasItem, t: float) -> void:
	ArcaneInk.ring(ci, Vector2.ZERO, 18.0 * (1.0 - t * 0.5), Color(VOID[1] as Color, _fade(t)), 2, 6, _frame)


func _d_brand(ci: CanvasItem, t: float) -> void:
	# El cráneo sale de la mano (to) y muerde al llegar
	if t < 0.40:
		var k: float = t / 0.40
		var from: Vector2 = to * (1.0 - k) + Vector2(0.0, -20.0 * k * (1.0 - k) * 2.0)
		for i: int in range(1, 5):
			var b: float = clampf(k - float(i) * 0.09, 0.0, 1.0)
			ArcaneInk.dot(ci, to * (1.0 - b) + Vector2(0.0, -40.0 * b * (1.0 - b)), 6.0 - float(i), Color(VOID[mini(i, 3)] as Color, 0.8))
		ArcaneInk.stamp(ci, "skull", from)
		return
	var f: float = (t - 0.40) / 0.60
	ArcaneInk.stamp(ci, "skull", Vector2(0.0, -14.0 - 12.0 * f), 0.0, Color(1.0, 1.0, 1.0, _fade(f, 0.4)))
	ArcaneInk.debris(ci, Vector2(0.0, -8.0), 12 if mastered else 8, 18.0, 14.0, BLOOD if mastered else VOID, 2.0, f, salt)


func _d_reap(ci: CanvasItem, t: float) -> void:
	# Deuda del estigma cobrada de golpe: la marca revienta en cruz
	for i: int in range(4):
		var d := Vector2.from_angle(PI * 0.25 + PI * 0.5 * float(i))
		ArcaneInk.crack(ci, d * 26.0 * t, d * (8.0 + 24.0 * ArcaneInk.ease_out(t)), Color(BLOOD[i % 2] as Color, _fade(t, 0.5)), 4.0, i + _frame, 3)
	ArcaneInk.debris(ci, Vector2.ZERO, 12, 26.0, 18.0, BLOOD, 3.0, t, salt)


func _u_rift(ci: CanvasItem, t: float) -> void:
	ArcaneInk.disc(ci, Vector2.ZERO, radius * minf(1.0, t * 3.0), Color(VOID[3] as Color, _fade(t)), true)
	for i: int in range(7):
		var d := Vector2.from_angle(TAU * float(i) / 7.0 + 0.5)
		ArcaneInk.crack(ci, Vector2.ZERO, Vector2(d.x, d.y * ArcaneInk.SQ) * radius * 1.7 * minf(1.0, t * 3.0), Color(VOID[1] as Color, _fade(t)), 4.0, i, 2)


func _d_rift(ci: CanvasItem, t: float) -> void:
	ArcaneInk.debris(ci, Vector2.ZERO, 14, radius * 1.4, 24.0, BLOOD if mastered else VOID, 3.0, t, salt)


func _d_debt_sign(ci: CanvasItem, t: float) -> void:
	# El pergamino se desenrolla y la pluma firma
	var p := Vector2(0.0, minf(-30.0, to.y))
	var open: float = clampf(t * 3.0, 0.15, 1.0)
	var h: float = 12.0 * open
	ci.draw_texture_rect_region(ArcaneInk.stamp_texture("scroll"), Rect2((p - Vector2(6.0, h * 0.5)).round(), Vector2(13.0, roundf(h))), Rect2(0.0, 0.0, 13.0, 12.0 * open))
	if t > 0.33:
		var k: float = (t - 0.33) / 0.67
		ArcaneInk.line(ci, p + Vector2(-4.0, 3.0), p + Vector2(-4.0 + 9.0 * k, 3.0 - 2.0 * sin(k * 12.0)), BLOOD[1] as Color, 1)
		ArcaneInk.line(ci, p + Vector2(-4.0 + 9.0 * k, 1.0), p + Vector2(1.0 + 9.0 * k, -8.0), BLOOD[0] as Color, 2)


func _d_seam_open(ci: CanvasItem, t: float) -> void:
	# La costura se raja de arriba abajo y los puntos saltan
	var long: float = 20.0 * ArcaneInk.ease_out(clampf(t * 2.5, 0.0, 1.0))
	var gap: float = 5.0 * clampf(t * 3.0 - 0.4, 0.0, 1.0)
	var a: float = _fade(t, 0.55)
	var top := Vector2(0.0, -18.0)
	for s: float in [-1.0, 1.0]:
		ArcaneInk.path(ci, PackedVector2Array([top, top + Vector2(s * gap, long * 0.5), top + Vector2(0.0, long)]), Color(BLOOD[1] as Color, a), 2)
	ArcaneInk.line(ci, top + Vector2(0.0, 2.0), top + Vector2(0.0, long - 2.0), Color(BLOOD[0] as Color, a), 2)
	for i: int in range(4):
		var side: float = 1.0 if i % 2 == 0 else -1.0
		var p: Vector2 = top + Vector2(side * (gap + 3.0 + 14.0 * t), 3.0 + 5.0 * float(i) + 16.0 * t * t)
		ArcaneInk.line(ci, p, p + Vector2(side * 4.0, -2.0), Color(VOID[1 if mastered else 0] as Color, a), 1)


func _d_eye_open(ci: CanvasItem, t: float) -> void:
	# Un ojo se abre sobre el enemigo, mira y se cierra
	var tex: Texture2D = ArcaneInk.stamp_texture("curse_eye")
	var sz: Vector2 = tex.get_size() * 2.0
	var open: float = clampf(minf(t * 5.0, (1.0 - t) * 5.0), 0.12, 1.0)
	ci.draw_texture_rect(tex, Rect2(Vector2(-sz.x * 0.5, -12.0 - sz.y * open * 0.5).round(), Vector2(sz.x, roundf(sz.y * open))), false, Color(1.0, 1.0, 1.0, _fade(t, 0.7) * 0.9))


func _d_tithe(ci: CanvasItem, t: float) -> void:
	# Tres monedas de sangre caen de la mano al deudor y salpican
	for i: int in range(3):
		var k: float = clampf(t * 2.2 - float(i) * 0.18, 0.0, 1.0)
		if k <= 0.0 or k >= 1.0:
			continue
		ArcaneInk.stamp(ci, "curse_tithe", (to * (1.0 - k) + Vector2(0.0, -8.0 - 60.0 * k * (1.0 - k))).round())
	if t > 0.42:
		var f: float = (t - 0.42) / 0.58
		ArcaneInk.ring(ci, Vector2.ZERO, 8.0 + 14.0 * ArcaneInk.ease_out(f), Color(BLOOD[1] as Color, _fade(f, 0.4)), 2)
		ArcaneInk.debris(ci, Vector2(0.0, -8.0), 12 if mastered else 8, 18.0, 16.0, BLOOD, 2.0, f, salt)


func _u_debt_pay(ci: CanvasItem, t: float) -> void:
	var a: float = _fade(t, 0.58)
	var wave_t: float = clampf(t * 1.45, 0.0, 1.0)
	ArcaneInk.disc(ci, Vector2.ZERO, radius * 0.90 * minf(1.0, t * 3.5), Color(BLOOD[3] as Color, 0.48 * a))
	for i: int in range(6):
		var d := Vector2.from_angle(TAU * float(i) / 6.0)
		ArcaneInk.crack(ci, Vector2.ZERO, Vector2(d.x, d.y * ArcaneInk.SQ) * radius * 0.88 * minf(1.0, t * 3.5), Color(BLOOD[1] as Color, a * 0.85), 4.0, salt + i, 2)
	if wave_t < 1.0:
		ArcaneInk.ring(ci, Vector2.ZERO, radius * ArcaneInk.ease_out(wave_t), Color(BLOOD[0] as Color, _fade(wave_t, 0.45)), 3)
		ArcaneInk.ring(ci, Vector2.ZERO, radius * 0.72 * ArcaneInk.ease_out(wave_t), Color(BLOOD[1] as Color, _fade(wave_t, 0.45)), 2, 10, _frame)


func _d_debt_pay(ci: CanvasItem, t: float) -> void:
	# El sello de lacre se parte y el pagaré vuela en trozos
	if t < 0.26:
		ArcaneInk.disc(ci, Vector2(0.0, -8.0), 22.0 * (1.0 - t * 2.4), Color.WHITE if t < 0.08 else BLOOD[0] as Color, true)
	for i: int in range(14):
		var a: float = TAU * (float(i) + ArcaneInk.rnd(i, salt)) / 14.0
		var d: float = radius * (0.4 + 0.55 * ArcaneInk.rnd(i, 3)) * ArcaneInk.ease_out(minf(1.0, t * 1.25))
		var flutter: float = 4.0 * sin(t * 14.0 + float(i))
		ArcaneInk.stamp(ci, "paper", Vector2(cos(a) * d + flutter, sin(a) * d * ArcaneInk.SQ - 14.0 - 95.0 * t * (1.0 - t) * 0.7), a + t * 6.0, Color(1.0, 1.0, 1.0, _fade(t)))
	ArcaneInk.debris(ci, Vector2(0.0, -8.0), 16, radius * 0.92, 26.0, BLOOD, 3.0, t, salt)


func _d_debt_fly(ci: CanvasItem, t: float) -> void:
	var p: Vector2 = to * t + Vector2(0.0, -30.0 - 60.0 * t * (1.0 - t))
	for i: int in range(1, 5):
		var k: float = maxf(0.0, t - float(i) * 0.07)
		ArcaneInk.dot(ci, to * k + Vector2(0.0, -30.0 - 60.0 * k * (1.0 - k)), 5.0 - float(i), BLOOD[mini(i, 3)] as Color)
	ArcaneInk.stamp(ci, "scroll", p, t * TAU)


func _u_avatar_in(ci: CanvasItem, t: float) -> void:
	var a: float = _fade(t, 0.6)
	ArcaneInk.disc(ci, Vector2.ZERO, radius * ArcaneInk.ease_out(t), Color(VOID[3] as Color, 0.6 * a))
	ArcaneInk.ring(ci, Vector2.ZERO, radius * ArcaneInk.ease_out(t), Color(BLOOD[1] as Color, a), 3, 9, _frame)
	for i: int in range(8):
		var d := Vector2.from_angle(TAU * float(i) / 8.0)
		ArcaneInk.crack(ci, Vector2.ZERO, Vector2(d.x, d.y * ArcaneInk.SQ) * radius * minf(1.0, t * 2.5), Color(VOID[1] as Color, a), 5.0, i, 2)


func _d_avatar_in(ci: CanvasItem, t: float) -> void:
	# Capullo de sombra que se cierra sobre el héroe y revienta en plumas
	if t < 0.42:
		var k: float = t / 0.42
		for i: int in range(10):
			var a: float = TAU * float(i) / 10.0 + k * 3.0
			var r: float = 24.0 * (1.0 - k)
			ArcaneInk.dot(ci, Vector2(cos(a) * r, sin(a) * r * 1.2 - 12.0), 7.0, VOID[2 + i % 2] as Color)
		ArcaneInk.disc(ci, Vector2(0.0, -12.0), 15.0 * k, INK, true)
		return
	var f: float = (t - 0.42) / 0.58
	if f < 0.3:
		ArcaneInk.stamp(ci, "mask", Vector2(0.0, -20.0 - 20.0 * f))
	for i: int in range(12):
		var an: float = TAU * float(i) / 12.0
		var d: float = radius * ArcaneInk.ease_out(f)
		ArcaneInk.stamp(ci, "spike", Vector2(cos(an) * d, sin(an) * d * 0.7 - 12.0), an + PI * 0.5, Color(1.0, 1.0, 1.0, _fade(f, 0.4)))
	ArcaneInk.debris(ci, Vector2(0.0, -10.0), 16, radius, 26.0, BLOOD, 3.0, f, salt)


func _d_avatar_out(ci: CanvasItem, t: float) -> void:
	for i: int in range(10):
		var a: float = TAU * float(i) / 10.0
		var p := Vector2(cos(a) * 20.0 * t, -10.0 + sin(a) * 8.0 - 26.0 * t)
		ArcaneInk.stamp(ci, "spike", p, a, Color(1.0, 1.0, 1.0, _fade(t, 0.3)))
	ArcaneInk.debris(ci, Vector2(0.0, -8.0), 12, 26.0, 18.0, VOID, 3.0, t, salt)


func _d_rip(ci: CanvasItem, t: float) -> void:
	ArcaneInk.stamp(ci, "claw", dir * 12.0 * t, dir.angle() + PI * 0.25, Color(1.0, 1.0, 1.0, _fade(t, 0.5)), dir.x < 0.0)
	ArcaneInk.debris(ci, Vector2.ZERO, 8, 20.0, 12.0, BLOOD, 2.0, t, salt)


func _u_hunt(ci: CanvasItem, t: float) -> void:
	ArcaneInk.ring(ci, Vector2.ZERO, 8.0 + 14.0 * t, Color(BLOOD[1] as Color, _fade(t, 0.4)), 2, 4, _frame)
