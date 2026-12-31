class_name HazardLayer
extends Node2D
## Peligros del suelo de un jefe o enemigo: aviso, estallido y zonas que persisten. La misma
## función contains() decide el daño y el contorno dibujado, así que lo que se ve es lo que hiere.
##
## Cada peligro es un diccionario: pos, elapsed, duration (s hasta el estallido), radius, damage,
## dmg_type, color, shape y style. Formas: circle; ring (inner..radius); cone (dir, spread = medio
## ángulo); line (dir, len, half) y hands (agujas que giran: dir, spin, half, arms = tramos
## radiales [desde, hasta] de cada aguja). Con linger > 0 la zona sigue activa ese tiempo y hiere
## con tick_damage a quien la toque. hex es una celda de panal de ese radio. Una zona con `solid` levanta
## un muro (BossWall) mientras dura, y con `slow` frena a quien la pisa.

const TICK_EVERY: float = 0.45
const IMPACT_TIME: float = 0.42

## Avisos pendientes. BossEntity._hazards apunta a esta misma lista.
var warnings: Array[Dictionary] = []
var zones: Array[Dictionary] = []

var _impacts: Array[Dictionary] = []
var _ghosts: Array[Dictionary] = []
var _time: float = 0.0
var _air: _AirLayer = null
var _dirty: bool = false
var _walls: Dictionary = {} # semilla del peligro -> su muro


## Impactos por encima de los personajes.
class _AirLayer extends Node2D:
	var host: HazardLayer = null

	func _draw() -> void:
		for im: Dictionary in host._impacts:
			HazardArt.draw_impact(self, im, float(im["age"]) / IMPACT_TIME, true)


func _init() -> void:
	top_level = true
	z_as_relative = false
	z_index = -3


func _ready() -> void:
	global_transform = Transform2D.IDENTITY
	_air = _AirLayer.new()
	_air.host = self
	_air.z_as_relative = false
	_air.z_index = 18
	add_child(_air)
	LightField.watch(self)
	tree_exiting.connect(_drop_walls)


func add(pos: Vector2, radius: float, duration: float, dmg: float, dmg_type: int, color: Color, extra: Dictionary = {}) -> Dictionary:
	var h: Dictionary = {
		"pos": pos, "elapsed": 0.0, "duration": duration, "radius": radius, "damage": dmg,
		"dmg_type": dmg_type, "color": color, "shape": "circle", "style": "volt", "seed": randi() % 1000,
	}
	h.merge(extra, true)
	warnings.append(h)
	return h


## Silueta que se desvanece tras una embestida o un salto. Reutiliza la textura del cuadro.
func add_ghost(tex: Texture2D, pos: Vector2, offset: Vector2, flip: bool, color: Color, life: float = 0.28) -> void:
	_ghosts.append({"tex": tex, "pos": pos, "offset": offset, "flip": flip, "color": color, "age": 0.0, "life": life})


func add_wave(pos: Vector2, radius: float, color: Color) -> void:
	_impacts.append({"pos": pos, "radius": radius, "shape": "wave", "color": color, "seed": randi() % 1000, "age": 0.0})


## Estallidos recientes, para alumbrarlos.
func impacts() -> Array[Dictionary]:
	return _impacts


func _drop_walls() -> void:
	for w: Variant in _walls.values():
		if is_instance_valid(w):
			(w as BossWall).lower()
	_walls.clear()


func _raise_wall(h: Dictionary) -> void:
	var holder: Node = get_parent().get_parent() if get_parent() != null else null
	if holder != null:
		h["wall_id"] = Time.get_ticks_usec() * 100 + _walls.size()
		_walls[h["wall_id"]] = BossWall.raise(holder, h)


func clear() -> void:
	_drop_walls()
	warnings.clear()
	zones.clear()
	_impacts.clear()
	_ghosts.clear()
	queue_redraw()
	if _air != null:
		_air.queue_redraw()


## Tiempo hasta el último estallido pendiente.
func fuse_left() -> float:
	var fuse: float = 0.0
	for h: Dictionary in warnings:
		fuse = maxf(fuse, float(h["duration"]) - float(h["elapsed"]))
	return fuse


## Avanza todo y devuelve los peligros que han estallado en este paso.
func advance(delta: float, player: Node2D) -> Array[Dictionary]:
	_time += delta
	var blown: Array[Dictionary] = []
	for i: int in range(warnings.size() - 1, -1, -1):
		var h: Dictionary = warnings[i]
		h["elapsed"] = float(h["elapsed"]) + delta
		if float(h["elapsed"]) < float(h["duration"]):
			continue
		warnings.remove_at(i)
		blown.append(h)
		if player != null and float(h["damage"]) > 0.0 and contains(h, player.global_position):
			hurt(player, float(h["damage"]), int(h["dmg_type"]))
		if h.has("guide"):
			continue # solo señala un camino: el golpe lo da quien lo recorre
		var im: Dictionary = h.duplicate()
		im["age"] = 0.0
		_impacts.append(im)
		_sparks(h)
		if float(h.get("linger", 0.0)) > 0.0:
			h["age"] = 0.0
			h["tick"] = TICK_EVERY
			zones.append(h)
			if h.has("solid"):
				_raise_wall(h)
	for i: int in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		z["age"] = float(z["age"]) + delta
		z["dir"] = float(z.get("dir", 0.0)) + float(z.get("spin", 0.0)) * delta
		z["tick"] = float(z["tick"]) - delta
		if z.has("slow") and player != null and player.has_method("mire") and contains(z, player.global_position):
			player.call("mire", float(z["slow"]))
		if float(z["age"]) >= float(z["linger"]):
			zones.remove_at(i)
			var wall: Variant = _walls.get(z.get("wall_id", 0))
			if is_instance_valid(wall):
				(wall as BossWall).lower()
			_walls.erase(z.get("wall_id", 0))
		elif float(z["tick"]) <= 0.0 and player != null and contains(z, player.global_position):
			z["tick"] = TICK_EVERY
			hurt(player, float(z.get("tick_damage", 0.0)), int(z["dmg_type"]))
	for list: Array[Dictionary] in [_impacts, _ghosts]:
		for i: int in range(list.size() - 1, -1, -1):
			list[i]["age"] = float(list[i]["age"]) + delta
			if float(list[i]["age"]) >= float(list[i].get("life", IMPACT_TIME)):
				list.remove_at(i)
	var busy: bool = not (warnings.is_empty() and zones.is_empty() and _impacts.is_empty() and _ghosts.is_empty())
	if busy or _dirty:
		queue_redraw()
		if _air != null:
			_air.queue_redraw()
	_dirty = busy
	return blown


# El estallido suelta brasas de su color a lo largo de lo que ha barrido.
func _sparks(h: Dictionary) -> void:
	var at: Vector2 = h["pos"] as Vector2
	var tone: Color = h["color"] as Color
	var colors: Array = [Color.WHITE, tone.lightened(0.4), tone, tone.darkened(0.45)]
	if str(h.get("shape", "circle")) == "line":
		for i: int in range(3):
			FxParticles.burst("spark", at + Vector2.from_angle(float(h["dir"])) * float(h["len"]) * (0.2 + 0.3 * float(i)), 3, colors, 90.0)
		return
	FxParticles.burst("spark", at, 5, colors, 60.0 + float(h["radius"]) * 1.2)
	FxParticles.burst("ember", at, 4, colors, 40.0 + float(h["radius"]) * 0.8)


static func hurt(player: Node2D, dmg: float, dmg_type: int) -> void:
	if dmg > 0.0 and player.has_method("receive_damage"):
		player.call("receive_damage", dmg, dmg_type)


## ¿Pisa este punto el peligro?
static func contains(h: Dictionary, point: Vector2) -> bool:
	var rel: Vector2 = point - (h["pos"] as Vector2)
	var dist: float = rel.length()
	match str(h.get("shape", "circle")):
		"ring":
			return dist >= float(h["inner"]) and dist <= float(h["radius"])
		"cone":
			if dist > float(h["radius"]):
				return false
			return dist < 1.0 or absf(angle_difference(rel.angle(), float(h["dir"]))) <= float(h["spread"])
		"hex":
			var q: Vector2 = rel.abs()
			var r: float = float(h["radius"])
			return q.x <= r * 0.866 and q.y <= r - q.x * 0.577
		"line":
			var local: Vector2 = rel.rotated(-float(h["dir"]))
			return local.x >= 0.0 and local.x <= float(h["len"]) and absf(local.y) <= float(h["half"])
		"hands":
			var arms: Array = h["arms"] as Array
			for k: int in range(arms.size()):
				var local: Vector2 = rel.rotated(-float(h["dir"]) - TAU * float(k) / float(arms.size()))
				if absf(local.y) > float(h["half"]):
					continue
				for seg: Vector2 in arms[k]:
					if local.x >= seg.x and local.x <= seg.y:
						return true
			return false
	return dist <= float(h["radius"])


func _draw() -> void:
	for g: Dictionary in _ghosts:
		var a: float = 1.0 - float(g["age"]) / float(g["life"])
		var tex: Texture2D = g["tex"] as Texture2D
		var c: Color = g["color"] as Color
		draw_set_transform((g["pos"] as Vector2).round(), 0.0, Vector2(-1.0 if g["flip"] else 1.0, 1.0))
		draw_texture(tex, -tex.get_size() * 0.5 + (g["offset"] as Vector2), Color(c.r * 1.4, c.g * 1.4, c.b * 1.4, 0.5 * a))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for z: Dictionary in zones:
		HazardArt.draw_zone(self, z, _time)
	for im: Dictionary in _impacts:
		HazardArt.draw_flash(self, im, float(im["age"]) / IMPACT_TIME)
	for h: Dictionary in warnings:
		HazardArt.draw_warning(self, h, _time)
