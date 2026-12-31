class_name MapAtlas
extends RefCounted
## Lo que el personaje recuerda de cada mapa, de una expedición a otra y entre sesiones. Cada mundo
## (semilla) tiene su trazado fijo; se guardan el propio y los de las últimas salas visitadas.

## Mundos ajenos que se recuerdan; el más antiguo se olvida.
const GUEST_WORLDS: int = 2
const MAX_SIDE: int = 512

# "semilla:zona" -> {seed, zone, w, h, sig, data (bits comprimidos), at, live (ZoneData o null), version}
var _pages: Dictionary = {}
var _clock: int = 0


static func _key(world: int, zone_id: String) -> String:
	return "%d:%s" % [world, zone_id]


## Devuelve a una zona recién trazada lo ya explorado y sigue apuntando lo que se descubra en ella.
func open(zone: ZoneData, world: int, own_world: int) -> void:
	var key: String = _key(world, zone.id)
	_flush(key)
	var sig: int = _signature(zone)
	var page: Dictionary = _pages.get(key, {}) as Dictionary
	# Si una versión nueva del juego traza la zona de otra manera, lo recordado ya no sirve
	if not page.is_empty() and page["w"] == zone.width and page["h"] == zone.height and page["sig"] == sig:
		zone.recall(_unpack(page["data"] as PackedByteArray, zone.width * zone.height))
	else:
		page = {"seed": world, "zone": zone.id, "w": zone.width, "h": zone.height, "sig": sig, "data": PackedByteArray()}
	_clock += 1
	page["at"] = _clock
	page["live"] = zone
	page["version"] = zone.explored_version
	_pages[key] = page
	_forget_old_worlds(own_world)


## Apunta lo descubierto y suelta las zonas; se llama al cerrar una expedición.
func settle() -> void:
	for key: String in _pages:
		_flush(key)
		_pages[key]["live"] = null


func to_list() -> Array:
	var out: Array = []
	for key: String in _pages:
		_flush(key)
		var p: Dictionary = _pages[key]
		if not (p["data"] as PackedByteArray).is_empty():
			out.append({"seed": str(p["seed"]), "zone": p["zone"], "w": p["w"], "h": p["h"], "sig": p["sig"], "at": p["at"], "map": Marshalls.raw_to_base64(p["data"] as PackedByteArray)})
	return out


## Tolera cualquier cosa: una página ilegible se ignora y esa zona se vuelve a explorar.
func load_list(raw: Variant) -> void:
	_pages.clear()
	_clock = 0
	if not raw is Array:
		return
	for v: Variant in raw as Array:
		if not v is Dictionary:
			continue
		var d: Dictionary = v
		if not (d.get("seed") is String and d.get("zone") is String and d.get("map") is String and _is_num(d.get("w")) and _is_num(d.get("h")) and _is_num(d.get("sig")) and _is_num(d.get("at"))):
			continue
		var w: int = int(d["w"])
		var h: int = int(d["h"])
		if w < 1 or h < 1 or w > MAX_SIDE or h > MAX_SIDE or ZoneRegistry.get_zone(d["zone"]).is_empty() or not (d["seed"] as String).is_valid_int():
			continue
		var data: PackedByteArray = Marshalls.base64_to_raw(d["map"])
		if data.is_empty() or _unpack(data, w * h).is_empty():
			continue
		var world: int = (d["seed"] as String).to_int()
		_clock = maxi(_clock, int(d["at"]))
		_pages[_key(world, d["zone"])] = {"seed": world, "zone": d["zone"], "w": w, "h": h, "sig": int(d["sig"]), "data": data, "at": int(d["at"]), "live": null, "version": 0}


static func _is_num(v: Variant) -> bool:
	return v is int or v is float


# 31 bits: pasa por JSON sin perder cifras
static func _signature(zone: ZoneData) -> int:
	return hash(zone.tiles) & 0x7FFFFFFF


func _flush(key: String) -> void:
	var page: Dictionary = _pages.get(key, {}) as Dictionary
	var zone: ZoneData = page.get("live") as ZoneData
	if zone == null or (page["version"] == zone.explored_version and not (page["data"] as PackedByteArray).is_empty()):
		return
	page["data"] = _pack(zone.explored)
	page["version"] = zone.explored_version


func _forget_old_worlds(own_world: int) -> void:
	var last: Dictionary = {} # semilla ajena -> última visita
	for p: Dictionary in _pages.values():
		if p["seed"] != own_world:
			last[p["seed"]] = maxi(int(last.get(p["seed"], 0)), int(p["at"]))
	while last.size() > GUEST_WORLDS:
		var oldest: int = last.keys().reduce(func(a: int, b: int) -> int: return a if last[a] < last[b] else b)
		last.erase(oldest)
		for key: String in _pages.keys():
			if _pages[key]["seed"] == oldest:
				_pages.erase(key)


static func _pack(cells: PackedByteArray) -> PackedByteArray:
	var bits := PackedByteArray()
	bits.resize(ceili(cells.size() / 8.0))
	for i: int in range(cells.size()):
		if cells[i] != 0:
			bits[i >> 3] |= 1 << (i & 7)
	return bits.compress(FileAccess.COMPRESSION_DEFLATE)


## Una casilla por byte, o vacío si los datos no cuadran con ese tamaño.
static func _unpack(data: PackedByteArray, total: int) -> PackedByteArray:
	var size: int = ceili(total / 8.0)
	var bits: PackedByteArray = data.decompress(size, FileAccess.COMPRESSION_DEFLATE) if not data.is_empty() else PackedByteArray()
	var cells := PackedByteArray()
	if bits.size() != size:
		return cells
	cells.resize(total)
	for i: int in range(total):
		cells[i] = (bits[i >> 3] >> (i & 7)) & 1
	return cells
