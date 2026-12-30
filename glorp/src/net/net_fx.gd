class_name NetFx
extends RefCounted
## Efectos instantáneos que ven los compañeros: ráfagas, tajos, VfxArcane, VfxForge y proyectiles.
## Lo que sale en un fotograma viaja junto. Lo que llega pasa por tablas cerradas de tipos: un
## dato que no encaja se descarta, nunca se ejecuta.

const FORGE_KINDS: Array[String] = [
	"charge", "spark", "gears", "blast", "scorch", "dust", "smoke", "shock", "rocks", "crater", "bolt",
	"slash", "cut", "cross", "sil", "sigil", "roar", "fan", "paper", "plates", "trail", "reticle", "drops",
]
const SKINS: Array[String] = ["hammer", "lance", "glass", "bolt", "shard"]
## Opciones numéricas y sus límites. Las que no están en estas tablas no viajan.
const NUMBERS: Dictionary = {"life": [0.02, 6.0], "radius": [0.0, 400.0], "delay": [0.0, 3.0], "amount": [0, 40], "salt": [0, 100000]}
const FLAGS: Array[String] = ["flip", "gold", "ground", "mastered"]
const VECTORS: Array[String] = ["aim", "to", "dir"]
const FAR: float = 20000.0
const PER_PACKET: int = 6
const MAX_POINTS: int = 24
## Efectos por segundo y ráfaga máxima, al enviar y al recibir de cada compañero.
const SEND_RATE: Array = [120.0, 80.0]
const PLAY_RATE: Array = [200.0, 160.0]

## Lo que se cree mientras está a true es solo de este equipo.
static var hushed: bool = false
## Pruebas: recibe (kind, args) en vez de la red, sin límites.
static var capture: Callable = Callable()

static var _queue: Array = []
static var _next_shot: int = 0
## peer -> {id de disparo -> Projectile}
static var _shots: Dictionary = {}
## clave -> [fichas, instante]
static var _buckets: Dictionary = {}


static func active() -> bool:
	return not hushed and (Net.is_online() or capture.is_valid())


## Ejecuta algo que cada equipo ya hace por su cuenta, sin avisar a los demás.
static func local(action: Callable) -> void:
	var before: bool = hushed
	hushed = true
	action.call()
	hushed = before


static func forget(peer_id: int) -> void:
	_shots.erase(peer_id)
	_buckets.erase(peer_id)


# --- Envío --------------------------------------------------------------------------

static func emit(kind: String, args: Array) -> void:
	if active():
		_push([kind, args])


## Un VfxArcane ("arcane") o VfxForge ("forge") con sus opciones.
static func emit_vfx(kind: String, fx: String, at: Vector2, opts: Dictionary) -> void:
	if active():
		_push([kind, [fx, at, _pack(opts)]])


## Proyectil recién lanzado. Sus añadidos (boomerang, piel arcana) se leen al final del fotograma.
static func emit_shot(proj: Projectile) -> void:
	if not active():
		return
	_next_shot = (_next_shot + 1) % 1000000
	proj.net_shot = _next_shot
	_push(["shot", proj.net_write(), proj])


static func _push(entry: Array) -> void:
	if _queue.is_empty():
		_flush.call_deferred()
	_queue.append(entry)


static func _flush() -> void:
	var batch: Array = []
	for entry: Array in _queue:
		var args: Array = entry[1]
		if entry.size() > 2 and is_instance_valid(entry[2]):
			args.append_array((entry[2] as Projectile).net_write_extras())
		if capture.is_valid():
			capture.call(entry[0], args)
		elif _allow(0, SEND_RATE):
			batch.append([entry[0], args])
	_queue.clear()
	if not Net.is_online():
		return
	for i: int in range(0, batch.size(), PER_PACKET):
		Net.send_fx("many", batch.slice(i, i + PER_PACKET))


static func _allow(key: int, rate: Array) -> bool:
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	var b: Array = _buckets.get_or_add(key, [rate[1], now])
	b[0] = minf(rate[1], float(b[0]) + (now - float(b[1])) * float(rate[0]))
	b[1] = now
	if float(b[0]) < 1.0:
		return false
	b[0] = float(b[0]) - 1.0
	return true


# Nodos y texturas no viajan: se cambian por quién son.
static func _pack(opts: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: String in opts:
		var v: Variant = opts[k]
		match k:
			"follow":
				if v is Player:
					out[k] = 0
				elif is_instance_valid(v) and (v as Node).is_in_group("enemies") and int((v as Node).get("net_id")) > 0:
					out[k] = int((v as Node).get("net_id"))
			"tex", "texture":
				# De quién es la silueta: del héroe o de su clon de sombra.
				if v is Texture2D:
					out[k] = 0 if _is_hero(v as Texture2D) else 1
			"refs":
				out[k] = (v as Array).filter(func(p: Variant) -> bool: return is_instance_valid(p) and p is Projectile).map(func(p: Projectile) -> int: return p.net_shot)
			"points":
				out[k] = PackedVector2Array(v as Array)
			_:
				out[k] = v
	return out


static func _is_hero(tex: Texture2D) -> bool:
	var player: Player = (Engine.get_main_loop() as SceneTree).get_first_node_in_group("player") as Player
	return player != null and player.current_texture() == tex


# --- Recepción ----------------------------------------------------------------------

static func play(world: WorldRoot, peer_id: int, kind: String, args: Array) -> void:
	if kind == "many":
		for entry: Variant in args.slice(0, PER_PACKET):
			if entry is Array and entry.size() == 2 and entry[0] is String and entry[1] is Array and _allow(peer_id, PLAY_RATE):
				_play_one(world, peer_id, entry[0], entry[1])
	elif capture.is_valid():
		_play_one(world, peer_id, kind, args)


static func _play_one(world: WorldRoot, peer_id: int, kind: String, a: Array) -> void:
	var before: bool = hushed
	hushed = true
	match kind:
		"burst":
			if _fits(a, [TYPE_VECTOR2, TYPE_COLOR, TYPE_FLOAT]):
				world.spawn_burst(a[0], a[1], clampf(a[2], 0.0, 400.0))
		"beam":
			if _fits(a, [TYPE_VECTOR2, TYPE_VECTOR2, TYPE_COLOR]):
				world.spawn_beam_effect(a[0], a[1], a[2])
		"slash":
			if _fits(a, [TYPE_VECTOR2, TYPE_VECTOR2, TYPE_FLOAT, TYPE_COLOR]):
				world.spawn_slash_arc(a[0], a[1], clampf(a[2], 0.0, 400.0), a[3])
		"chain":
			if _fits(a, [TYPE_PACKED_VECTOR2_ARRAY]):
				var points: Array[Vector2] = []
				points.assign(Array(a[0] as PackedVector2Array))
				world.spawn_chain_lightning(points)
		"arcane":
			if _fits(a, [TYPE_STRING, TYPE_VECTOR2, TYPE_DICTIONARY]) and VfxArcane.LIFE.has(a[0]):
				var opts: Dictionary = _unpack(peer_id, a[2])
				if a[0] != "charge" or opts.has("glyph"):
					VfxArcane.play(world, a[0], a[1], opts)
		"forge":
			if _fits(a, [TYPE_STRING, TYPE_VECTOR2, TYPE_DICTIONARY]) and FORGE_KINDS.has(a[0]):
				var opts: Dictionary = _unpack(peer_id, a[2])
				if a[0] != "sil" or opts.has("tex"):
					VfxForge.play(a[0], a[1], opts)
		"weapon":
			if _fits(a, [TYPE_STRING, TYPE_VECTOR2, TYPE_VECTOR2, TYPE_FLOAT, TYPE_INT, TYPE_BOOL, TYPE_INT]) and WeaponFx.LIFE.has(a[0]) and WeaponFx.INKS.has(a[4]) and WeaponFlair.is_valid(a[6]):
				WeaponFx.play(world, a[0], a[1], a[2], clampf(a[3], 0.0, 200.0), a[4], a[5], a[6])
		"shot":
			_play_shot(world, peer_id, a)
	hushed = before


static func _play_shot(world: WorldRoot, peer_id: int, a: Array) -> void:
	if not _fits(a, [TYPE_INT, TYPE_VECTOR2, TYPE_VECTOR2, TYPE_FLOAT, TYPE_INT, TYPE_STRING, TYPE_FLOAT, TYPE_BOOL, TYPE_FLOAT, TYPE_STRING, TYPE_BOOL, TYPE_INT]) or not WeaponFlair.is_valid(a[11]):
		return
	if not ProjectileTuning.is_known(a[5]) or not GameEnums.DamageType.values().has(a[4]):
		return
	var proj: Projectile = Projectile.new()
	world.get_effects_layer().add_child(proj)
	proj.world_zone = world.get_current_zone()
	proj.net_read(a, Net.remote(peer_id))
	if SKINS.has(a[9]):
		ArcaneSkin.dress(proj, a[9], a[10])
	var mine: Dictionary = _shots.get_or_add(peer_id, {})
	for id: int in mine.keys():
		if not is_instance_valid(mine[id]):
			mine.erase(id)
	mine[a[0]] = proj


static func _unpack(peer_id: int, opts: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in opts:
		var v: Variant = opts[k]
		if not k is String:
			continue
		if NUMBERS.has(k):
			if (v is float and is_finite(v)) or v is int:
				out[k] = clamp(v, NUMBERS[k][0], NUMBERS[k][1])
		elif FLAGS.has(k):
			if v is bool:
				out[k] = v
		elif VECTORS.has(k):
			if _ok(v, TYPE_VECTOR2):
				out[k] = v
		else:
			_unpack_special(peer_id, k, v, out)
	return out


static func _unpack_special(peer_id: int, k: String, v: Variant, out: Dictionary) -> void:
	var remote: RemotePlayer = Net.remote(peer_id)
	match k:
		"ramp":
			if v is String and VfxForge.RAMPS.has(v):
				out[k] = v
		"glyph":
			if v is String and ArcaneInk.GLYPHS.has(v):
				out[k] = v
		"colors":
			if v is Array and v.size() >= 3 and v.size() <= 4 and v.all(func(c: Variant) -> bool: return _ok(c, TYPE_COLOR)):
				out[k] = v
		"points":
			if _ok(v, TYPE_PACKED_VECTOR2_ARRAY):
				out[k] = Array(v as PackedVector2Array)
		"follow":
			if v is int:
				var who: Node2D = remote if v == 0 else Net.world.foe(v)
				if who != null:
					out[k] = who
		"tex", "texture":
			if v is int and remote != null:
				var tex: Texture2D = remote.current_texture() if v == 0 else remote.shadow_texture()
				if tex != null:
					out[k] = tex
		"refs":
			if v is Array and v.size() <= MAX_POINTS:
				var mine: Dictionary = _shots.get(peer_id, {})
				out[k] = v.map(func(id: Variant) -> Variant: return mine.get(id)).filter(func(p: Variant) -> bool: return is_instance_valid(p))


## ¿Tiene la lista exactamente estos tipos, con valores finitos y razonables?
static func _fits(args: Array, types: Array) -> bool:
	if args.size() != types.size():
		return false
	for i: int in range(types.size()):
		if types[i] == TYPE_FLOAT and args[i] is int:
			args[i] = float(args[i])
		if not _ok(args[i], types[i]):
			return false
	return true


static func _ok(v: Variant, type: int) -> bool:
	if typeof(v) != type:
		return false
	match type:
		TYPE_FLOAT:
			return is_finite(v) and absf(v) <= FAR
		TYPE_VECTOR2:
			return (v as Vector2).is_finite() and (v as Vector2).length() <= FAR
		TYPE_COLOR:
			var c: Color = v
			for x: float in [c.r, c.g, c.b, c.a]:
				if not is_finite(x) or absf(x) > 8.0:
					return false
		TYPE_STRING:
			return (v as String).length() <= 32
		TYPE_PACKED_VECTOR2_ARRAY:
			var list: PackedVector2Array = v
			if list.size() < 2 or list.size() > MAX_POINTS:
				return false
			for p: Vector2 in list:
				if not _ok(p, TYPE_VECTOR2):
					return false
	return true
