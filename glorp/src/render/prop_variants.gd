class_name PropVariants
extends RefCounted
## Variantes de dibujo de los props: que dos árboles vecinos no sean el mismo. El dibujo n de `prop_x`
## se pide a PixelArtFactory como `prop_x#n`; `prop_x` a secas es el 0. Cada proveedor da de alta los
## suyos con register(). El reparto depende solo de la zona y la casilla: es igual en todos los equipos
## y no toca el generador ni ZoneData.

## Cada uno define `static func register_variants() -> void`. Los que no existan se saltan.
const PROVIDERS: Array[String] = [
	"res://src/render/tree_art.gd", "res://src/render/common_prop_art.gd", "res://src/render/biome_art_variants.gd",
]
## Dos iguales a menos de esto (en casillas) se evitan.
const NEAR: int = 14
const SEP: String = "#"


## Lo que le toca a un prop concreto.
class Pick:
	extends RefCounted

	var prop_id: String = ""
	var variant: int = 0
	var flip: bool = false
	var tone: Color = Color.WHITE

	func sprite_id() -> String:
		return PropVariants.sprite_id(prop_id, variant)


static var _defs: Dictionary = {}
static var _booted: bool = false


## Da de alta los dibujos de un prop. `draw.call(variante, fotograma) -> Image` no debe leer ni escribir
## variables estáticas: se llama desde varios hilos. Opciones (todas con valor por defecto):
##  frames (1) y fps · sheet (false): draw.call(variante) devuelve todos los fotogramas de una vez · flip (true): se puede voltear; false si lleva letras o la luz de lado canta ·
##  tone (0.05): cuánto varía el tono, 0 si brilla · weights: frecuencia de cada variante ·
##  zones: {zona: [variantes permitidas]} · sway (false): la copa se mece · tall (false): se vuelve
##  translúcido si tapa a alguien · low (-1): variante para cuando las demás taparían algo importante
##  each: [{...}, ...] una ficha por variante, que manda sobre lo general. En ambas:
##  size (Vector2i; obligatorio si tall) · foot: píxeles del dibujo por debajo de la línea de apoyo ·
##  shadow (escala Vector2) · light (Vector2, píxel del dibujo donde nace la luz) ·
##  flame ([ancho, alto, fila de la base, colores, columna]) como ZoneRenderer.FLAMES
static func register(prop_id: String, amount: int, draw: Callable, opts: Dictionary = {}) -> void:
	_defs[prop_id] = {"count": maxi(1, amount), "draw": draw, "opts": opts}


static func _boot() -> void:
	if _booted:
		return
	_booted = true
	for path: String in PROVIDERS:
		if ResourceLoader.exists(path):
			var early: bool = ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
			var script: GDScript = (ResourceLoader.load_threaded_get(path) if early else load(path)) as GDScript
			if script != null and script.can_instantiate():
				script.call("register_variants")


## Desde la portada: compila los dibujos en otro hilo para que entrar a jugar no espere por ellos.
static func prepare() -> void:
	if not _booted:
		for path: String in PROVIDERS:
			if ResourceLoader.exists(path):
				ResourceLoader.load_threaded_request(path)


static func has(prop_id: String) -> bool:
	_boot()
	return _defs.has(prop_id)


static func ids() -> Array:
	_boot()
	return _defs.keys()


static func count(prop_id: String) -> int:
	return int(_defs[prop_id]["count"]) if has(prop_id) else 1


static func sprite_id(prop_id: String, variant: int) -> String:
	return prop_id if variant <= 0 else prop_id + SEP + str(variant)


static func base_of(id: String) -> String:
	return id.get_slice(SEP, 0)


static func variant_of(id: String) -> int:
	return int(id.get_slice(SEP, 1)) if id.contains(SEP) else 0


## Verdadero si `id` (con o sin número) es uno de los dibujos dados de alta.
static func has_sprite(id: String) -> bool:
	if not id.begins_with("prop_") or not has(base_of(id)):
		return false
	return variant_of(id) >= 0 and variant_of(id) < count(base_of(id))


static func option(prop_id: String, variant: int, key: String, other: Variant) -> Variant:
	if not has(prop_id):
		return other
	var opts: Dictionary = _defs[prop_id]["opts"]
	var each: Array = opts.get("each", [])
	if variant < each.size() and (each[variant] as Dictionary).has(key):
		return each[variant][key]
	return opts.get(key, other)


static func build(id: String) -> Array[Image]:
	var out: Array[Image] = []
	var base: String = base_of(id)
	var draw: Callable = _defs[base]["draw"]
	if bool(option(base, 0, "sheet", false)):
		out.assign(draw.call(variant_of(id)) as Array)
		return out
	for f: int in range(int(option(base, 0, "frames", 1))):
		out.append(draw.call(variant_of(id), f) as Image)
	return out


# --- Reparto --------------------------------------------------------------------------------

static func _hash(tile: Vector2i, zone_id: String, salt: int) -> int:
	return absi(hash(Vector4i(tile.x, tile.y, hash(zone_id) & 0xFFFFFF, salt)))


## La que le tocaría a una casilla sin mirar a sus vecinas.
static func pick(prop_id: String, tile: Vector2i, zone_id: String) -> Pick:
	var out: Pick = _dress(prop_id, tile, zone_id)
	if has(prop_id):
		out.variant = _order(prop_id, tile, zone_id)[0]
	return out


## Tono y volteo, que no dependen de los vecinos.
static func _dress(prop_id: String, tile: Vector2i, zone_id: String) -> Pick:
	var out := Pick.new()
	out.prop_id = prop_id
	var h: int = _hash(tile, zone_id, 1)
	var tone: float = float(option(prop_id, 0, "tone", 0.05))
	if tone > 0.0:
		var light: float = 1.0 - tone * float(h % 101) / 50.0
		var warm: float = tone * 0.6 * (float(h / 202 % 101) / 50.0 - 1.0)
		out.tone = Color(clampf(light + warm, 0.0, 1.0), clampf(light, 0.0, 1.0), clampf(light - warm, 0.0, 1.0))
	out.flip = has(prop_id) and h / 101 % 2 == 1 and bool(option(prop_id, 0, "flip", true))
	return out


## Las variantes permitidas, de más a menos preferida para esa casilla: sorteo con peso, sin repetir.
static func _order(prop_id: String, tile: Vector2i, zone_id: String) -> Array[int]:
	var opts: Dictionary = _defs[prop_id]["opts"]
	var weights: Array = opts.get("weights", [])
	var allowed: Array = (opts.get("zones", {}) as Dictionary).get(zone_id, range(count(prop_id)))
	var h: int = _hash(tile, zone_id, 2)
	var keyed := PackedInt64Array() # sorteo en las cifras altas, variante en las dos últimas
	for v: int in allowed:
		var w: float = float(weights[v]) if v < weights.size() else 1.0
		if w > 0.0:
			var roll: float = PropSculpt.noise(h & 0xFFFF, v, h >> 16 & 0x7FFF) * 0.998 + 0.001
			keyed.append(int(pow(roll, 1.0 / w) * 1000000.0) * 100 + v)
	keyed.sort()
	var out: Array[int] = []
	for i: int in range(keyed.size() - 1, -1, -1):
		out.append(keyed[i] % 100)
	return out if not out.is_empty() else [0]


## Un Pick por cada entrada de zone.props, en su orden. Una entrada puede fijar su dibujo con
## "variant" (y "flip"). Evita vecinos iguales y que una copa tape algo que hay que ver.
static func assign(zone: ZoneData) -> Array[Pick]:
	var out: Array[Pick] = []
	var placed: Dictionary = {} # prop -> bloque de NEAR casillas -> [[casilla, variante, volteado]]
	var spots: Dictionary = _spots(zone)
	for entry: Dictionary in zone.props:
		var tile: Vector2i = entry.get("tile", Vector2i.ZERO)
		var id: String = str(entry.get("prop_id", "prop_crystal"))
		var p: Pick = _dress(id, tile, zone.id)
		out.append(p)
		if not has(id):
			continue
		if entry.has("variant"):
			p.variant = clampi(int(entry["variant"]), 0, count(id) - 1)
			p.flip = bool(entry.get("flip", false))
		else:
			var near: Array = _near(placed.get_or_add(id, {}), tile)
			_settle(p, tile, zone, near, spots)
		var cell := Vector2i(tile.x / NEAR, tile.y / NEAR)
		((placed.get_or_add(id, {}) as Dictionary).get_or_add(cell, []) as Array).append([tile, p.variant, p.flip])
	return out


static func _near(cells: Dictionary, tile: Vector2i) -> Array:
	var out: Array = []
	var cell := Vector2i(tile.x / NEAR, tile.y / NEAR)
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			for n: Array in cells.get(cell + Vector2i(dx, dy), []):
				if ((n[0] as Vector2i) - tile).length_squared() < NEAR * NEAR:
					out.append(n)
	return out


static func _settle(p: Pick, tile: Vector2i, zone: ZoneData, near: Array, spots: Dictionary) -> void:
	var tall: bool = bool(option(p.prop_id, 0, "tall", false))
	var best: int = -1
	var best_cost: float = INF
	for v: int in _order(p.prop_id, tile, zone.id):
		if tall and covers_spot(p.prop_id, v, tile, spots):
			continue
		var cost: float = 0.0
		for n: Array in near:
			if n[1] == v:
				cost += 1.0 + float(NEAR) / maxf(1.0, ((n[0] as Vector2i) - tile).length())
		if cost < best_cost:
			best = v
			best_cost = cost
			if cost <= 0.0:
				break
	if best < 0:
		best = maxi(0, int(option(p.prop_id, 0, "low", 0)))
	p.variant = best
	# Si el vecino gemelo mira igual, este mira al otro lado
	if best_cost > 0.0 and bool(option(p.prop_id, 0, "flip", true)):
		for n: Array in near:
			if n[1] == best:
				p.flip = not bool(n[2])
				break


## Zona que tapa el dibujo, respecto al centro de su casilla y sin contar el pie.
static func cover(prop_id: String, variant: int) -> Rect2:
	var size := Vector2(option(prop_id, variant, "size", Vector2i(16, 16)) as Vector2i)
	var foot: float = float(option(prop_id, variant, "foot", size.y * 0.08))
	return Rect2(-size.x * 0.44, foot - size.y + 3.0, size.x * 0.88, maxf(0.0, size.y - foot - 11.0))


static func covers_spot(prop_id: String, variant: int, tile: Vector2i, spots: Dictionary) -> bool:
	var r: Rect2 = cover(prop_id, variant)
	var rows: int = ceili(-r.position.y / 16.0)
	var cols: int = ceili(r.end.x / 16.0)
	for dy: int in range(-rows, 1):
		for dx: int in range(-cols, cols + 1):
			if (dy < 0 or dx != 0) and spots.has(tile + Vector2i(dx, dy)) and r.has_point(Vector2(dx, dy) * 16.0 + Vector2(0.0, -4.0)):
				return true
	return false


## Casillas con algo que hay que ver: cofres, portales, bocas, lugares de interés, personajes.
static func _spots(zone: ZoneData) -> Dictionary:
	var out: Dictionary = {}
	for s: Variant in zone.spawns.values():
		out[s] = true
	for c: Vector2i in zone.chests + zone.dummy_tiles:
		out[c] = true
	for p: Dictionary in zone.portals + zone.pois:
		out[p["tile"]] = true
	for key: String in ["cave", "waypoint", "fountain", "dispenser", "merchant", "trainer", "codex", "room", "cook", "table", "juan", "stash", "slot", "blackjack", "roulette"]:
		var t: Variant = zone.get(key + "_tile")
		if t is Vector2i and (t as Vector2i).x >= 0:
			out[t] = true
	if zone.id == "hub":
		for p: Dictionary in zone.props:
			if str(p["prop_id"]) in ["prop_lamp", "prop_folding_chair", "prop_arch"]:
				out[p["tile"]] = true
	return out


static var _task: int = -1
static var _queue: Array[String] = []
## Lo que falta por adelantar, en tandas cortas: quien viaje enseguida solo espera a la que esté en marcha.
static var _rest: Array[String] = []
const BATCH: int = 6
static var _made: Dictionary = {}
static var _lock := Mutex.new()


## Dibuja repartido entre hilos lo que la zona va a usar y aún no está en la caché.
static func warm(picks: Array[Pick]) -> void:
	finish()
	var want: Array[String] = []
	for p: Pick in picks:
		if has(p.prop_id) and not want.has(p.sprite_id()):
			want.append(p.sprite_id())
	_launch(want, true)
	finish()


## Adelanta en segundo plano los dibujos que falten, para que la primera entrada a una zona no espere.
## Se recogen con collect().
static func warm_rest() -> void:
	_rest.clear()
	for id: String in ids():
		for v: int in range(count(id)):
			if not PixelArtFactory.has_frames(sprite_id(id, v)):
				_rest.append(sprite_id(id, v))


static func _launch(want: Array[String], hurry: bool) -> void:
	_queue = want.filter(func(id: String) -> bool: return not PixelArtFactory.has_frames(id) and not _made.has(id))
	if not _queue.is_empty():
		_task = WorkerThreadPool.add_group_task(_work, _queue.size(), -1 if hurry else 2, hurry, "props")


static func _work(i: int) -> void:
	var images: Array[Image] = build(_queue[i])
	_lock.lock()
	_made[_queue[i]] = images
	_lock.unlock()


## Pasa a texturas lo ya dibujado, unas pocas cada vez. Falso cuando no queda nada.
static func collect(most: int = 3) -> bool:
	if _task >= 0:
		if not WorkerThreadPool.is_group_task_completed(_task):
			return true
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1
	for id: String in _made.keys().slice(0, most):
		if not PixelArtFactory.has_frames(id):
			PixelArtFactory.store_frames(id, _made[id])
		_made.erase(id)
	if _made.is_empty() and not _rest.is_empty():
		_launch(_rest.slice(0, BATCH), false)
		_rest = _rest.slice(BATCH)
		return true
	return not _made.is_empty()


## Espera a los hilos y recoge todo.
static func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_task)
		_task = -1
	for id: String in _made:
		if not PixelArtFactory.has_frames(id):
			PixelArtFactory.store_frames(id, _made[id])
	_made.clear()
