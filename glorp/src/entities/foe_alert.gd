class_name FoeAlert
extends RefCounted
## Un enemigo herido, en guardia: a quién busca, dónde lo vio por última vez y cómo llega hasta él.
## Existe solo mientras hace falta y solo en quien simula (el anfitrión). El ataque sigue siendo el
## de su especie: aquí se decide si anda por su cuenta o si primero tiene que llegar.

## Segundos en guardia desde el último daño.
const TIME: float = 8.0
## Los suyos que se enteran, si no hay un muro por medio.
const PACK: float = 96.0
## Quien lo persigue desde más allá de su radio aprieta el paso.
const RUSH: float = 1.5
## Con dos jugadores pegándole no cambia de presa a cada golpe.
const GRUDGE_HOLD: float = 1.5
const LOOK_EVERY: float = 0.2
## Sin poder llegar ni disparar, tanto espera antes de cubrirse, y tanto aguanta a cubierto.
const GIVE_UP: float = 2.5
const HIDE_TIME: float = 4.0
const NOTICE: float = 0.7
## Atasco: en este rato no ha hecho ni la cuarta parte del camino.
const SAMPLE: float = 0.4
const SNAG_TIME: float = 1.2
## Desde dónde ataca cada uno.
const REACH: Dictionary = {
	"spore_crawler": 22.0, "void_acolyte": 150.0, "coil_drone": 158.0, "volt_leech": 84.0,
	"bone_sentinel": 34.0, "glass_scarab": 104.0, "amber_wasp": 122.0, "ink_tome": 145.0,
}
const SHOOTERS: Array[String] = ["void_acolyte", "coil_drone", "ink_tome"]
## Estados en los que anda; en los demás está a medio ataque.
const ROAMING: Array[String] = ["", "swim", "guard", "crawl", "hover", "shut"]

var left: float = 0.0
## Tiempo que le queda al aviso sobre su cabeza.
var notice: float = 0.0
var last_seen: Vector2 = Vector2.INF
var hiding: float = 0.0

var _culprit: Variant = null
var _culprit_age: float = 0.0
var _path := FoePaths.new()
var _look: float = 0.0
var _clear: bool = false
var _hopeless: float = 0.0
var _snag: float = 0.0
var _sample: float = 0.0
var _sample_at: Vector2 = Vector2.INF
var _cover: Vector2 = Vector2.INF


func active() -> bool:
	return left > 0.0


## El responsable, o null si se fue.
func culprit() -> Node2D:
	return _culprit as Node2D if left > 0.0 and is_instance_valid(_culprit) else null


static func hidden(who: Node2D) -> bool:
	return who.has_method("is_stealthed") and bool(who.call("is_stealthed"))


## Daño recibido, o aviso de un compañero (shout = false: no lo pasa a nadie más).
func raise(e: Enemy, who: Node2D, shout: bool) -> void:
	var fresh: bool = left <= 0.0
	if fresh:
		_culprit = null
		last_seen = Vector2.INF
		hiding = 0.0
		_hopeless = 0.0
		_snag = 0.0
		_look = 0.0
		_sample_at = Vector2.INF
		_path.drop()
		_path.wide = e.is_guardian()
	left = TIME
	var now: Node2D = culprit()
	if who != null and (now == null or now == who or hidden(now) or _culprit_age > GRUDGE_HOLD):
		_culprit = who
		_culprit_age = 0.0
		if not hidden(who):
			last_seen = who.global_position
	if e.process_mode == Node.PROCESS_MODE_DISABLED:
		e.set_deferred("process_mode", Node.PROCESS_MODE_INHERIT) # puede llegar en plena física
		e.visible = true
	if not fresh:
		return
	if shout:
		if who == null or e.global_position.distance_to(who.global_position) > e._aggro_range:
			warn(e)
			Net.world.foe_event(e, "alert", [])
		_call_pack(e, who)
	else:
		e._squash = Vector2(0.88, 1.14)


func warn(e: Enemy) -> void:
	notice = NOTICE
	e._squash = Vector2(0.84, 1.2)
	e.queue_redraw()


func _call_pack(e: Enemy, who: Node2D) -> void:
	var z: ZoneData = FoePaths.zone_of(e.get_tree())
	for n: Node in e.get_tree().get_nodes_in_group("enemies"):
		var other: Enemy = n as Enemy
		if other == null or other == e or other._dead or other.is_alert() or other.global_position.distance_squared_to(e.global_position) > PACK * PACK:
			continue
		if FoePaths.clear(z, e.global_position, other.global_position, true):
			other.join_alert(who)


## Reloj; sigue corriendo aunque esté congelado. Devuelve true si hay que repintarlo.
func tick(delta: float) -> bool:
	_culprit_age += delta
	left = maxf(0.0, left - delta)
	if notice <= 0.0:
		return false
	notice = maxf(0.0, notice - delta)
	return true


## Cuánto aprieta el paso.
func pace(e: Enemy, dist: float) -> float:
	return RUSH if left > 0.0 and ROAMING.has(e._state) and (dist > e._aggro_range or hiding > 0.0) else 1.0


## Hacia dónde anda si aún no puede hacer lo suyo, o INF si manda su especie.
func steer(e: Enemy, delta: float, prey: Node2D, dist: float) -> Vector2:
	if left <= 0.0 or not ROAMING.has(e._state):
		return Vector2.INF
	var z: ZoneData = FoePaths.zone_of(e.get_tree())
	if prey == null or not e._hunts(prey, dist):
		return _search(e, z, delta)
	last_seen = prey.global_position
	_look -= delta
	var fresh_look: bool = _look <= 0.0
	if fresh_look:
		_look = LOOK_EVERY
		_clear = _can_press(e, z, last_seen, dist)
	if hiding > 0.0:
		return _hide(e, z, delta, fresh_look)
	_snag = maxf(0.0, _snag - delta)
	var reach: float = REACH.get(e.enemy_type, 22.0)
	if _clear and dist <= reach:
		_hopeless = 0.0
		_sample_at = Vector2.INF
		return Vector2.INF
	var stuck: bool = _stuck(e, delta)
	if _clear and _snag <= 0.0:
		_hopeless = maxf(0.0, _hopeless - delta)
		if stuck:
			_snag = SNAG_TIME
			_path.drop()
		return Vector2.INF
	var way: Vector2 = _path.toward(z, e.global_position, last_seen, delta)
	if way == Vector2.ZERO or stuck:
		_hopeless += SAMPLE if stuck else delta
		if stuck:
			_path.drop()
	elif _path.complete:
		_hopeless = maxf(0.0, _hopeless - delta)
	if _hopeless >= GIVE_UP:
		_take_cover(e, z)
	return way


# Línea libre para embestir, o para disparar si ya lo tiene a tiro.
func _can_press(e: Enemy, z: ZoneData, at: Vector2, dist: float) -> bool:
	if SHOOTERS.has(e.enemy_type) and dist <= float(REACH[e.enemy_type]):
		return FoePaths.clear(z, e.global_position, at, true)
	return FoePaths.clear(z, e.global_position, at, false)


func _stuck(e: Enemy, delta: float) -> bool:
	_sample += delta
	if _sample_at == Vector2.INF:
		_sample = 0.0
		_sample_at = e.global_position
	if _sample < SAMPLE:
		return false
	var still: bool = _sample_at.distance_to(e.global_position) < e.move_speed * _sample * 0.25
	_sample = 0.0
	_sample_at = e.global_position
	return still


# No lo ve: va a donde lo vio por última vez y allí se queda mirando.
func _search(e: Enemy, z: ZoneData, delta: float) -> Vector2:
	hiding = 0.0
	if last_seen == Vector2.INF:
		return Vector2.INF
	var way: Vector2 = _path.toward(z, e.global_position, last_seen, delta)
	if e.global_position.distance_to(last_seen) < 14.0:
		last_seen = Vector2.INF
		return Vector2.ZERO
	return way


# --- A cubierto ---------------------------------------------------------------------------

func _take_cover(e: Enemy, z: ZoneData) -> void:
	_hopeless = 0.0
	hiding = HIDE_TIME
	_path.drop()
	_cover = find_cover(z, e.global_position, last_seen)


func _hide(e: Enemy, z: ZoneData, delta: float, fresh_look: bool) -> Vector2:
	hiding -= delta
	if _clear:
		hiding = 0.0 # se le ha puesto a mano
		return Vector2.INF
	var way: Vector2 = _path.toward(z, e.global_position, _cover, delta)
	if way == Vector2.ZERO and fresh_look and FoePaths.clear(z, e.global_position, last_seen, true):
		_path.drop()
		_cover = find_cover(z, e.global_position, last_seen) # lo han vuelto a descubrir
	return way


## El sitio más cercano sin línea de tiro desde threat; si no hay ninguno, lejos de él.
static func find_cover(z: ZoneData, from: Vector2, threat: Vector2) -> Vector2:
	var away: Vector2 = from + threat.direction_to(from) * 160.0
	if z == null:
		return away
	var t: Vector2i = z.world_to_tile(from)
	for r: int in [1, 2, 3, 5, 7, 9]:
		var best := Vector2.INF
		for i: int in range(12):
			var q: Vector2i = t + Vector2i((Vector2.from_angle(TAU * float(i) / 12.0) * float(r)).round())
			if not z.is_walkable(q.x, q.y):
				continue
			var at: Vector2 = z.tile_to_world(q)
			if FoePaths.clear(z, threat, at, true) or not (FoePaths.clear(z, from, at, false) or r <= 3):
				continue
			if best == Vector2.INF or at.distance_squared_to(threat) > best.distance_squared_to(threat):
				best = at
		if best != Vector2.INF:
			return best
	return away


## El «!» sobre su cabeza.
func draw_on(canvas: CanvasItem, top_y: float) -> void:
	if notice <= 0.0:
		return
	var y: float = roundf(top_y - 13.0 - sin(minf(1.0, (NOTICE - notice) * 5.0) * PI) * 3.0)
	canvas.draw_rect(Rect2(-2.0, y - 1.0, 4.0, 10.0), Color(0.04, 0.03, 0.06, 0.9))
	canvas.draw_rect(Rect2(-1.0, y, 2.0, 5.0), Color("#FFD94A"))
	canvas.draw_rect(Rect2(-1.0, y + 6.0, 2.0, 2.0), Color("#FFD94A"))
