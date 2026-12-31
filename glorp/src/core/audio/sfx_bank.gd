class_name SfxBank
extends RefCounted
## Efectos pregrabados de res://assets/sfx (los genera tools/sfx/build.py). `golpe.ogg` es un efecto;
## `golpe_1.ogg`, `golpe_2.ogg`... son variantes del mismo, que se alternan sin repetir la última.

const DIR: String = "res://assets/sfx/"

var _paths: Dictionary = {} # id -> Array[String]
var _streams: Dictionary = {} # ruta -> AudioStream
var _last: Dictionary = {}
var _pending: Array[String] = []


func _init() -> void:
	for file: String in ResourceLoader.list_directory(DIR):
		if file.get_extension() != "ogg":
			continue
		var id: String = id_of(file)
		if not _paths.has(id):
			_paths[id] = [] as Array[String]
		(_paths[id] as Array[String]).append(DIR + file)
		_pending.append(DIR + file)
	for id: String in _paths:
		(_paths[id] as Array[String]).sort()


static func id_of(file: String) -> String:
	var stem: String = file.get_basename()
	var cut: int = stem.rfind("_")
	return stem.left(cut) if cut > 0 and stem.substr(cut + 1).is_valid_int() else stem


func has(id: String) -> bool:
	return _paths.has(id)


func ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(_paths.keys())
	return out


func count(id: String) -> int:
	return (_paths[id] as Array[String]).size() if _paths.has(id) else 0


func stream(id: String, variant: int = 0) -> AudioStream:
	return _load((_paths[id] as Array[String])[variant])


## Una variante al azar, nunca la misma dos veces seguidas.
func pick(id: String, rng: RandomNumberGenerator) -> AudioStream:
	var total: int = count(id)
	var v: int = 0
	if total > 1:
		v = rng.randi_range(0, total - 1) if not _last.has(id) else (int(_last[id]) + rng.randi_range(1, total - 1)) % total
	_last[id] = v
	return stream(id, v)


## Trae a memoria unos pocos; falso cuando no queda ninguno.
func load_some(most: int) -> bool:
	for _i: int in range(mini(most, _pending.size())):
		_load(_pending.pop_back())
	return not _pending.is_empty()


func _load(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path) as AudioStream
	return _streams[path]
