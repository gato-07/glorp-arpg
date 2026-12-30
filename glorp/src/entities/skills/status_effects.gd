class_name StatusEffects
extends RefCounted
## Estados alterados de un enemigo o jefe: ralentización, congelación y daño en el tiempo.
## Los jefes sufren el 40% de la ralentización y no se congelan (se ralentizan un 30%).

const TICK: float = 0.5
const BOSS_SLOW_FACTOR: float = 0.40
const BOSS_FREEZE_SLOW: float = 0.30
const DOT_COLORS: Dictionary = {
	"agony": Color("#C77DFF"),
	"burn": Color("#FF8A3C"),
	"poison": Color("#7CE85A"),
	"bleed": Color("#E8303C"),
}

var is_boss: bool = false
var slow_amount: float = 0.0
var slow_time: float = 0.0
var freeze_time: float = 0.0
## id -> {dps, time, tick, type, stacks, spread}
var dots: Dictionary = {}

var _owner: Node2D = null
## Lo que alumbra al portador mientras arde o está helado.
var _lamp: Node2D = null
var _lamp_tone: Color = Color.TRANSPARENT


func _init(p_owner: Node2D, p_is_boss: bool = false) -> void:
	_owner = p_owner
	is_boss = p_is_boss


## En un invitado el estado se muestra aquí, pero quien lo sufre es el enemigo del anfitrión.
func _forward(kind: String, args: Array) -> void:
	if _owner.get("puppet") == true:
		Net.world.send_status(_owner, kind, args)


## Estado que pide un invitado; los datos no son de fiar. Devuelve false si no valen.
static func apply_remote(to: StatusEffects, kind: String, args: Array) -> bool:
	for i: int in range(args.size()):
		if not (args[i] is float or args[i] is int or (i == 0 and args[i] is String)) or args[i] is float and not is_finite(args[i]):
			return false
	if args.is_empty() or (args[0] is String) != (kind == "dot"):
		return false
	match kind:
		"slow":
			if args.size() == 2:
				to.apply_slow(clampf(args[0], 0.0, 0.85), clampf(args[1], 0.0, 10.0))
				return true
		"freeze":
			if args.size() == 1:
				to.apply_freeze(clampf(args[0], 0.0, 5.0))
				return true
		"dot":
			if args.size() == 6 and DOT_COLORS.has(args[0]):
				to.apply_dot(args[0], clampf(args[1], 0.0, NetWorld.MAX_HIT), clampf(args[2], 0.0, 20.0), clampi(args[3], 0, GameEnums.DamageType.size() - 1), clampi(args[4], 1, 10), clampi(args[5], 0, 10))
				return true
	return false


## Lo que otro jugador le hizo a esta marioneta, según el anfitrión: solo se ve, no hiere.
func mirror(slowed: bool, frozen: bool, dot_bits: int) -> void:
	if slowed and slow_time < 0.15:
		slow_time = 0.15
		slow_amount = maxf(slow_amount, 0.2)
	if frozen:
		freeze_time = maxf(freeze_time, 0.15)
	var ids: Array = DOT_COLORS.keys()
	for i: int in range(ids.size()):
		if dot_bits & (1 << i) != 0 and not dots.has(ids[i]):
			dots[ids[i]] = {"dps": 0.0, "time": 0.2, "tick": TICK, "type": 0, "stacks": 1, "spread": 0}


func dot_bits() -> int:
	var bits: int = 0
	var ids: Array = DOT_COLORS.keys()
	for i: int in range(ids.size()):
		if dots.has(ids[i]):
			bits |= 1 << i
	return bits


func apply_slow(amount: float, duration: float) -> void:
	_forward("slow", [amount, duration])
	_set_slow(amount * (BOSS_SLOW_FACTOR if is_boss else 1.0), duration)


func apply_freeze(duration: float) -> void:
	_forward("freeze", [duration])
	if is_boss:
		_set_slow(BOSS_FREEZE_SLOW, duration)
	else:
		freeze_time = maxf(freeze_time, duration)


func _set_slow(amount: float, duration: float) -> void:
	if slow_time <= 0.0 or amount >= slow_amount:
		slow_amount = clampf(amount, 0.0, 0.85)
		slow_time = maxf(slow_time, duration)


## Reaplicar refresca la duración; cada pila añade su dps hasta max_stacks.
func apply_dot(id: String, dps: float, duration: float, dmg_type: int, max_stacks: int = 1, spread: int = 0) -> void:
	_forward("dot", [id, dps, duration, dmg_type, max_stacks, spread])
	var cur: Dictionary = dots.get(id, {}) as Dictionary
	if cur.is_empty():
		dots[id] = {"dps": dps, "time": duration, "tick": TICK, "type": dmg_type, "stacks": 1, "spread": spread}
		return
	cur["dps"] = maxf(float(cur["dps"]), dps)
	cur["time"] = maxf(float(cur["time"]), duration)
	cur["stacks"] = mini(max_stacks, int(cur["stacks"]) + 1)
	cur["spread"] = maxi(int(cur["spread"]), spread)


func has_dot(id: String) -> bool:
	return dots.has(id)


func is_frozen() -> bool:
	return freeze_time > 0.0


## Escala de tiempo del portador (movimiento y ataques).
func time_scale() -> float:
	if freeze_time > 0.0:
		return 0.0
	return 1.0 - slow_amount if slow_time > 0.0 else 1.0


func any_active() -> bool:
	return slow_time > 0.0 or freeze_time > 0.0 or not dots.is_empty()


func clear() -> void:
	slow_time = 0.0
	freeze_time = 0.0
	dots.clear()
	_shine()


func tick(delta: float) -> void:
	slow_time = maxf(0.0, slow_time - delta)
	freeze_time = maxf(0.0, freeze_time - delta)
	for id: Variant in dots.keys():
		if not dots.has(id):
			continue
		var d: Dictionary = dots[id] as Dictionary
		d["time"] = float(d["time"]) - delta
		d["tick"] = float(d["tick"]) - delta
		if float(d["tick"]) <= 0.0001:
			d["tick"] = float(d["tick"]) + TICK
			if id == "burn":
				FxParticles.burst("ember", _owner.global_position + Vector2(randf_range(-6.0, 6.0), 0.0), 2, FxParticles.HOT, 22.0)
			var amount: float = float(d["dps"]) * float(d["stacks"]) * TICK
			_owner.call("take_dot_damage", amount, int(d["type"]), DOT_COLORS.get(id, Color.WHITE) as Color)
			if float(_owner.get("hp")) <= 0.0:
				return
		if float(d["time"]) <= 0.0001:
			dots.erase(id)
	_shine()


## Luz del estado que más se ve: hielo, fuego y los demás. La sangre no brilla.
func _shine() -> void:
	var tone := Color.TRANSPARENT
	if freeze_time > 0.0:
		tone = LightSources.ICE
	else:
		for id: String in ["burn", "agony", "poison"]:
			if dots.has(id):
				tone = DOT_COLORS[id]
				break
	if tone == _lamp_tone:
		return
	_lamp_tone = tone
	if not is_instance_valid(_lamp):
		if tone.a <= 0.0 or _owner == null or not _owner.is_inside_tree():
			return
		_lamp = Node2D.new()
		_owner.add_child(_lamp)
		LightField.glow(_lamp, 46.0, tone, Vector2(0.0, -8.0), "blaze", 0.62)
	_lamp.visible = tone.a > 0.0
	LightField.tune(_lamp, tone)


func tint() -> Color:
	if freeze_time > 0.0:
		return Color(0.45, 0.80, 1.25)
	if slow_time > 0.0:
		return Color(0.68, 0.88, 1.10)
	if not dots.is_empty():
		return Color.WHITE.lerp(DOT_COLORS.get(dots.keys()[0], Color.WHITE) as Color, 0.40)
	return Color.WHITE


## Dibuja el estado sobre el portador (llamar desde su _draw).
func draw_on(canvas: CanvasItem, top_y: float, half_w: float, t: float) -> void:
	if slow_time > 0.0 or freeze_time > 0.0:
		canvas.draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.5))
		canvas.draw_arc(Vector2.ZERO, half_w + 3.0, 0.0, TAU, 18, Color(0.62, 0.90, 1.0, 0.75), 1.6)
		canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if freeze_time > 0.0:
		for i: int in range(5):
			var x: float = lerpf(-half_w, half_w, float(i) / 4.0)
			var h: float = 7.0 if i % 2 == 0 else 4.0
			canvas.draw_colored_polygon(PackedVector2Array([Vector2(x - 2.0, 2.0), Vector2(x, -h), Vector2(x + 2.0, 2.0)]), Color(0.78, 0.95, 1.0, 0.85))
	var idx: int = 0
	for id: Variant in dots.keys():
		var col: Color = DOT_COLORS.get(id, Color.WHITE) as Color
		var px: float = -float(dots.size() - 1) * 2.5 + float(idx) * 5.0
		canvas.draw_rect(Rect2(px - 1.5, top_y - 6.0, 3.0, 3.0), col)
		# Gotas/ascuas que se desprenden
		for k: int in range(2):
			var ph: float = fposmod(t * 1.3 + float(k) * 0.5 + float(idx) * 0.23, 1.0)
			var gx: float = sin(float(k * 7 + idx * 3)) * half_w * 0.8
			var gy: float = lerpf(-8.0, -20.0, ph) if id == "burn" or id == "agony" else lerpf(-10.0, 1.0, ph)
			canvas.draw_rect(Rect2(gx, gy, 1.5, 1.5), Color(col.r, col.g, col.b, 1.0 - ph))
		idx += 1
