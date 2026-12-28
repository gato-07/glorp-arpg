class_name SkillGhosts
extends Node
## Entidades de habilidad que perduran (torretas, zonas, tótems...) vistas por los compañeros.
## El dueño manda su estado y cada equipo crea la misma clase en modo fantasma: solo dibuja.

const DIR: String = "res://src/entities/"
const EVERY: float = 1.0 / 12.0
## Cada tanto se repite el alta: cubre a quien aún cargaba la zona cuando salió.
const REPEAT: float = 2.0
const FORGET: float = 7.0
const MAX_PER_PEER: int = 48
const PER_PACKET: int = 8
const MAX_FLOATS: int = 240

## Campos: path (desde src/entities; no se precargan, que cerraría un ciclo con Net), alta (fijo), estado (cambia). Opciones: under (pinta suelo), on (pegado a su
## dueño, con ese desplazamiento), clock (variable del tiempo si no es elapsed), z.
const TYPES: Dictionary = {
	"debt": {"path": "skills/debt_mark.gd", "add": ["radius", "damage", "jumps", "inherited"], "live": ["life", "_stored"], "under": true},
	"strike": {"path": "skills/delayed_strike.gd", "add": ["kind", "delay", "radius", "mastered"], "live": ["life", "_landed"], "under": true, "z": 21},
	"zone": {"path": "skills/ground_zone.gd", "add": ["kind", "radius", "mastered"], "live": ["life"], "under": true},
	"guard": {"path": "skills/holy_guard.gd", "add": ["radius", "mastered"], "live": ["life", "_flash"], "under": true, "on": Vector2.ZERO},
	"drone": {"path": "skills/hornet_drone.gd", "add": ["interceptor"], "live": ["life", "_flip", "_kick", "_muzzle_dir", "_beam_to", "_beam_time"]},
	"hook": {"path": "skills/magnet_hook.gd", "add": ["dir", "max_catch"], "live": ["life", "_state"]},
	"mirror": {"path": "skills/mirror_echo.gd", "add": ["radius", "flip", "mastered"], "live": ["life", "_burst", "_used"], "under": true},
	"chains": {"path": "skills/penance_chains.gd", "add": ["mastered"], "live": ["life", "_pulse", "net_bound"], "under": true},
	"mine": {"path": "skills/percussive_mine.gd", "add": ["hunter", "thrown_from", "arm_delay"], "live": ["life", "_leap"]},
	"soul": {"path": "skills/reaped_soul.gd", "add": [], "live": ["life", "_vel"]},
	"fissure": {"path": "skills/seismic_fissure.gd", "add": ["net_steps"], "live": ["life"], "z": -1},
	"echo": {"path": "skills/shadow_echo.gd", "add": ["line_to"], "live": ["life"]},
	"well": {"path": "skills/singularity.gd", "add": ["radius", "mastered"], "live": ["life", "_fed"], "under": true},
	"smoke": {"path": "skills/smoke_cloud.gd", "add": ["radius", "lasting"], "live": ["life"]},
	"swap_bomb": {"path": "skills/swap_bomb.gd", "add": ["radius"], "live": ["life"]},
	"swap_mark": {"path": "skills/swap_mark.gd", "add": [], "live": ["life"], "z": -1},
	"charge": {"path": "skills/tesla_charge.gd", "add": [], "live": ["life"]},
	"fence": {"path": "skills/tesla_fence.gd", "add": ["mirror"], "live": ["life", "half", "powered", "_flare", "_flare_at"]},
	"thousand": {"path": "skills/thousand_shadows.gd", "add": ["radius"], "live": ["life", "_extra", "_done"], "z": -1},
	"tentacle": {"path": "skills/umbral_tentacle.gd", "add": ["mastered"], "live": ["life", "_lash_cd", "_lash_anim", "_lash_target", "_lashes", "_sweeping"], "under": true},
	"rage": {"path": "skills/undying_rage.gd", "add": ["radius", "max_hp"], "live": ["life", "stored", "on_demand"], "on": Vector2(0.0, -1.0)},
	"avatar": {"path": "skills/void_avatar.gd", "add": ["radius", "mastered"], "live": ["life"], "under": true, "on": Vector2(0.0, -1.0)},
	"totem": {"path": "skills/war_totem.gd", "add": ["radius", "stomp_damage"], "live": ["life", "_landed", "_stomp_in"]},
	"bell": {"path": "skills/dawn_bell.gd", "add": ["radius", "tolls", "mastered", "mend", "boon"], "live": ["life"], "under": true},
	"prism": {"path": "skills/prism_ray.gd", "add": ["mastered"], "live": ["life", "_angle", "_length", "_split"], "on": Vector2.ZERO},
	"maw": {"path": "skills/abyss_maw.gd", "add": ["radius", "mastered"], "live": ["life", "bites"], "under": true},
	"express": {"path": "skills/scrap_express.gd", "add": ["dir", "length", "mastered"], "live": ["life", "rider"], "under": true},
	"onecut": {"path": "skills/single_cut.gd", "add": ["mastered"], "live": ["life", "line_to"]},
	"boulder": {"path": "skills/mountain_boulder.gd", "add": ["mastered"], "live": ["life", "_height"]},
	"battery": {"path": "skills/field_battery.gd", "add": ["mastered", "haste"], "live": ["life", "net_fed"], "under": true},
	"twin": {"path": "skills/spell_twin.gd", "add": ["mastered"], "live": ["life", "charges", "_flash"], "on": Vector2.ZERO},
	"choir": {"path": "skills/dawn_choir.gd", "add": ["radius", "ratio", "mastered"], "live": ["life", "_notes", "_waves"], "under": true, "on": Vector2.ZERO},
	"step": {"path": "skills/endless_step.gd", "add": ["mastered"], "live": ["life", "charges", "net_marks"], "under": true, "on": Vector2.ZERO},
	"bomb": {"path": "thrown_bomb.gd", "add": ["from", "icon_id", "net_radius", "net_color"], "live": ["life"]},
	"turret": {"path": "turret.gd", "add": ["_burst", "_thrown_from"], "live": ["_remaining", "_duration", "_attack_anim_timer", "_aim", "_shots", "_facing_left"], "clock": "_anim_time"},
	"clone": {"path": "shadow_clone.gd", "add": ["_guardian", "_split_from", "_orbit_speed"], "live": ["_remaining", "_duration", "_attack_anim_timer", "_lunge_offset", "_facing_left", "_moving"], "clock": "_anim_time"},
	"orbs": {"path": "skills/arcane_orbs.gd", "add": [], "live": ["_count", "_mastered", "_flare"], "clock": "_time", "on": Vector2(0.0, 0.5)},
}
## Puntos del mundo; los demás vectores son desplazamientos cortos.
const PLACES: Array[String] = ["thrown_from", "_thrown_from", "_split_from", "line_to", "_beam_to", "from"]
## Puntos que pueden estar "sin poner": su dibujo lo comprueba.
const UNSET_OK: Array[String] = ["thrown_from", "_thrown_from", "_split_from", "line_to"]
## Límites propios {variable: [mínimo, máximo]}
const LIMITS: Dictionary = {
	"radius": [0.0, 400.0], "net_radius": [0.0, 400.0], "life": [0.05, 60.0], "delay": [0.05, 10.0], "damage": [1.0, 1000000.0], "stored": [0.0, 1000000.0],
	"inherited": [0.0, 1000000.0], "_stored": [0.0, 1000000.0], "max_hp": [1.0, 1000000.0], "stomp_damage": [0.0, 1000000.0],
	"jumps": [0, 8], "_count": [0, 12], "_fed": [0, 50], "max_catch": [1, 8], "_duration": [0.1, 60.0],
	"tolls": [1, 6], "bites": [1, 12], "length": [1.0, 600.0], "_length": [0.0, 400.0], "_split": [0.0, 400.0], "charges": [0, 8], "_notes": [0, 4], "ratio": [0.0, 0.05], "haste": [0.0, 0.18], "mend": [0.0, 0.025], "boon": [0.0, 0.15], "_height": [0.0, 80.0],
}

## Pruebas: recibe (op, payload) en vez de la red.
var capture: Callable = Callable()

## Entidades propias: {node, id, type, said, last}
var _own: Array[Dictionary] = []
## peer -> {id -> {node, type, glide, seen}}
var _ghosts: Dictionary = {}
var _next_id: int = 0
var _left: float = 0.0
var _repeat_left: float = REPEAT


# --- Las propias --------------------------------------------------------------------

func active() -> bool:
	return Net.is_online() or capture.is_valid()


## Cada entidad se apunta sola al nacer.
func track(node: Node2D) -> void:
	if not active():
		return
	var path: String = (node.get_script() as Script).resource_path.trim_prefix(DIR)
	for type: String in TYPES:
		if TYPES[type]["path"] == path:
			_next_id += 1
			_own.append({"node": node, "id": _next_id, "type": type, "said": false, "last": 0})
			return


## Sigue viva pero ya no hay nada que enseñar.
func untrack(node: Node2D) -> void:
	for o: Dictionary in _own:
		if o["node"] == node:
			o["node"] = null


func tick(delta: float) -> void:
	_left -= delta
	_repeat_left -= delta
	var update: bool = _left <= 0.0
	var repeat: bool = _repeat_left <= 0.0
	if update:
		_left = EVERY
	if repeat:
		_repeat_left = REPEAT
	var gone: Array = []
	var moved: Array = []
	for i: int in range(_own.size() - 1, -1, -1):
		var o: Dictionary = _own[i]
		var node: Variant = o["node"]
		if not is_instance_valid(node) or not (node as Node).is_inside_tree() or (node as Node).is_queued_for_deletion():
			if o["said"]:
				gone.append(o["id"])
			_own.remove_at(i)
			continue
		if not o["said"] or repeat:
			_send("add", [_epoch(), o["type"], o["id"], _clock_of(o), (node as Node2D).global_position, _is_over(node as Node2D), _values(o, "add"), _values(o, "live")], not o["said"])
			o["said"] = true
		elif update:
			var state: Array = [(node as Node2D).global_position, _values(o, "live")]
			if state.hash() != int(o["last"]):
				o["last"] = state.hash()
				moved.append([o["id"], _clock_of(o), state[0], state[1]])
	if not gone.is_empty():
		_send("del", [_epoch(), gone], true)
	for i: int in range(0, moved.size(), PER_PACKET):
		_send("mov", [_epoch(), moved.slice(i, i + PER_PACKET)], false)
	_move_ghosts(delta)


## Vuelve a anunciarlas todas: ha entrado alguien.
func resend() -> void:
	for o: Dictionary in _own:
		o["said"] = false


func _send(op: String, payload: Array, reliable: bool) -> void:
	if capture.is_valid():
		capture.call(op, payload)
	else:
		Net.send_ghost(op, payload, reliable)


func _epoch() -> int:
	return Net.world.loaded_epoch


func _clock_of(o: Dictionary) -> float:
	return float((o["node"] as Node).get(TYPES[o["type"]].get("clock", "elapsed")))


func _is_over(node: Node2D) -> bool:
	var wr: WorldRoot = Net.world.root()
	return wr != null and node.get_parent() == wr.get_effects_layer()


func _values(o: Dictionary, part: String) -> Array:
	var out: Array = []
	for prop: String in TYPES[o["type"]][part]:
		var v: Variant = (o["node"] as Node).get(prop)
		if v is Vector2 and not (v as Vector2).is_finite() and not UNSET_OK.has(prop):
			v = Vector2.ZERO
		out.append(v)
	return out


# --- Las de los demás ---------------------------------------------------------------

func receive(peer_id: int, op: String, payload: Array) -> void:
	if payload.is_empty() or not payload[0] is int or payload[0] != _epoch() or Net.remote(peer_id) == null:
		return
	match op:
		"add":
			_add(peer_id, payload)
		"mov":
			if payload.size() == 2 and payload[1] is Array:
				for m: Variant in payload[1].slice(0, PER_PACKET):
					if m is Array and m.size() == 4 and m[0] is int:
						_update(peer_id, m[0], m[1], m[2], m[3])
		"del":
			if payload.size() == 2 and payload[1] is Array:
				for id: Variant in payload[1].slice(0, 256):
					if id is int:
						_drop(peer_id, id)


func _add(peer_id: int, p: Array) -> void:
	if p.size() != 8 or not p[1] is String or not TYPES.has(p[1]) or not p[2] is int or not p[5] is bool or not p[6] is Array:
		return
	var mine: Dictionary = _ghosts.get_or_add(peer_id, {})
	if mine.has(p[2]):
		_update(peer_id, p[2], p[3], p[4], p[7])
		return
	var t: Dictionary = TYPES[p[1]]
	var wr: WorldRoot = Net.world.root()
	if wr == null or mine.size() >= MAX_PER_PEER:
		return
	var node: Node2D = (load(DIR + t["path"]) as GDScript).new() as Node2D
	if not _is_state(p[3], p[4]) or not _assign(node, t["add"], p[6]) or not _assign(node, t["live"], p[7]):
		node.free()
		return
	var remote: RemotePlayer = Net.remote(peer_id)
	node.set("ghost_of", peer_id)
	node.set(t.get("clock", "elapsed"), clampf(p[3], 0.0, 600.0))
	node.position = p[4]
	if p[1] == "mirror":
		node.set("texture", remote.current_texture())
	if t.has("z"):
		node.z_index = t["z"]
		node.z_as_relative = p[1] != "strike"
	var glide := Glide.new()
	glide.push(p[4])
	mine[p[2]] = {"node": node, "type": p[1], "glide": glide, "seen": 0.0}
	if p[5]:
		wr.get_effects_layer().add_child(node)
	else:
		wr.add_actor(node)
	if t.get("under", false):
		UnderPaint.attach(node)


func _update(peer_id: int, id: int, clock: Variant, at: Variant, live: Variant) -> void:
	var g: Variant = _ghosts.get(peer_id, {}).get(id)
	if g == null or not is_instance_valid(g["node"]) or not live is Array or not _is_state(clock, at):
		return
	var t: Dictionary = TYPES[g["type"]]
	var node: Node2D = g["node"]
	if not _assign(node, t["live"], live):
		return
	g["seen"] = 0.0
	(g["glide"] as Glide).push(at)
	# El reloj avanza solo; se corrige si se desvía.
	var key: String = t.get("clock", "elapsed")
	if absf(float(node.get(key)) - float(clock)) > 0.12:
		node.set(key, clampf(clock, 0.0, 600.0))


func _is_state(clock: Variant, at: Variant) -> bool:
	return clock is float and is_finite(clock) and at is Vector2 and (at as Vector2).is_finite() and (at as Vector2).length() <= NetFx.FAR


## Copia los valores si todos tienen el tipo de su variable. False = paquete inválido.
func _assign(node: Node2D, props: Array, values: Array) -> bool:
	if values.size() != props.size():
		return false
	var clean: Array = []
	for i: int in range(props.size()):
		var v: Variant = values[i]
		if not _is_valid(props[i], v, typeof(node.get(props[i]))):
			return false
		if LIMITS.has(props[i]):
			v = clamp(v, LIMITS[props[i]][0], LIMITS[props[i]][1])
		elif v is Vector2 and not PLACES.has(props[i]):
			v = (v as Vector2).limit_length(600.0)
		clean.append(v)
	for i: int in range(props.size()):
		node.set(props[i], clean[i])
	return true


func _is_valid(prop: String, v: Variant, type: int) -> bool:
	if typeof(v) != type:
		return false
	match type:
		TYPE_FLOAT:
			return is_finite(v) and absf(v) <= 1000000.0
		TYPE_INT:
			return v >= 0 and v <= 1000000
		TYPE_VECTOR2:
			return (v == Vector2.INF and UNSET_OK.has(prop)) or ((v as Vector2).is_finite() and (v as Vector2).length() <= NetFx.FAR)
		TYPE_STRING:
			return (v as String).length() <= 32
		TYPE_COLOR:
			return NetFx._ok(v, TYPE_COLOR)
		TYPE_PACKED_FLOAT32_ARRAY:
			var list: PackedFloat32Array = v
			if list.size() > MAX_FLOATS:
				return false
			for x: float in list:
				if not is_finite(x) or absf(x) > NetFx.FAR:
					return false
	return true


func _move_ghosts(delta: float) -> void:
	for peer_id: int in _ghosts.keys():
		var remote: RemotePlayer = Net.remote(peer_id)
		if remote == null:
			clear_peer(peer_id)
			continue
		for id: int in _ghosts[peer_id].keys():
			var g: Dictionary = _ghosts[peer_id][id]
			g["seen"] = float(g["seen"]) + delta
			if not is_instance_valid(g["node"]) or float(g["seen"]) > FORGET:
				_drop(peer_id, id)
				continue
			var on: Variant = TYPES[g["type"]].get("on")
			var at: Vector2 = (g["glide"] as Glide).step(delta)
			(g["node"] as Node2D).global_position = at if on == null else remote.global_position + (on as Vector2)


func _drop(peer_id: int, id: int) -> void:
	var mine: Dictionary = _ghosts.get(peer_id, {})
	if mine.has(id):
		if is_instance_valid(mine[id]["node"]):
			(mine[id]["node"] as Node).queue_free()
		mine.erase(id)


func clear_peer(peer_id: int) -> void:
	for id: int in _ghosts.get(peer_id, {}).keys():
		_drop(peer_id, id)
	_ghosts.erase(peer_id)
	NetFx.forget(peer_id)


## Cambio de zona o fin de la sala.
func clear() -> void:
	for peer_id: int in _ghosts.keys():
		clear_peer(peer_id)
	resend()


func count(peer_id: int) -> int:
	return _ghosts.get(peer_id, {}).size()
