extends Node
## Personajes guardados: un JSON por personaje en user://characters/ más su copia .bak.
## Solo se escribe si hay un personaje activo (current_id != ""), así que los tests y las partidas
## lanzadas sin pasar por la selección no tocan el disco.

signal saved(id: String)

const FORMAT_VERSION: int = 1
const NAME_MAX: int = 16
const STORY_MAX: int = 600
const AUTOSAVE_SECONDS: float = 60.0
## Los cambios seguidos (comprar varias cosas, repartir puntos) se agrupan en una sola escritura.
const DIRTY_DELAY: float = 1.5

## Armas entre las que se elige al crear el personaje. Las que no existan en el catálogo se omiten.
const START_WEAPONS: Array[String] = [
	"iron_blade_1h", "solar_mace_1h", "void_dagger_1h", "void_wand_1h", "tesla_baton_1h", "war_axe_orc_2h",
]

var current_id: String = ""
## Los tests lo cambian para no mezclarse con partidas de verdad.
var save_dir: String = "user://characters"

var _dirty_in: float = -1.0
var _since_save: float = 0.0
var _seen_level: int = -1
var _seen_points: int = -1
# true cuando el archivo principal es legible y por tanto puede pasar a ser la copia .bak
var _main_ok: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.zone_changed.connect(func(_id: String, _n: String) -> void: _mark_dirty(0.0))
	EventBus.player_level_changed.connect(_on_level_changed)
	for sig: Signal in [EventBus.skill_tree_changed, EventBus.skill_slots_changed, EventBus.merchant_stock_changed,
			EventBus.equipment_changed, EventBus.inventory_changed]:
		sig.connect(_mark_dirty.bind(DIRTY_DELAY))
	EventBus.boss_defeated.connect(func(_n: String) -> void: _mark_dirty(DIRTY_DELAY))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_current()


func _process(delta: float) -> void:
	if current_id == "" or not is_inside_tree():
		return
	if not get_tree().paused and get_tree().get_first_node_in_group("world_root") != null:
		GameState.play_time += delta
		_since_save += delta
	if _dirty_in >= 0.0:
		_dirty_in -= delta
		if _dirty_in <= 0.0:
			save_current()
	elif _since_save >= AUTOSAVE_SECONDS:
		save_current()


func _mark_dirty(delay: float) -> void:
	if current_id != "":
		_dirty_in = delay if _dirty_in < 0.0 else minf(_dirty_in, delay)


func _on_level_changed(level: int, _xp: int, _next: int, points: int) -> void:
	# También se emite con cada gota de experiencia: solo interesan nivel y puntos.
	if level != _seen_level or points != _seen_points:
		_seen_level = level
		_seen_points = points
		_mark_dirty(DIRTY_DELAY)


func has_current() -> bool:
	return current_id != ""


## Suelta el personaje activo (al volver al título). No guarda.
func release_current() -> void:
	current_id = ""
	_dirty_in = -1.0
	_since_save = 0.0


## Resúmenes para la pantalla de selección, del más reciente al más antiguo. Los ilegibles
## llevan "corrupt": true y no se tocan.
func list_characters() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Dictionary = {}
	for f: String in DirAccess.get_files_at(save_dir) if DirAccess.dir_exists_absolute(save_dir) else PackedStringArray():
		for ext: String in [".json", ".json.bak"]:
			if f.ends_with(ext) and _valid_id(f.trim_suffix(ext)):
				ids[f.trim_suffix(ext)] = true
	for id: String in ids:
		var d: Dictionary = _read_best(id)
		if d.is_empty():
			var when: int = int(FileAccess.get_modified_time(_path(id)))
			out.append({"id": id, "corrupt": true, "name": id, "updated": when})
			continue
		var g: Dictionary = d["game"] as Dictionary
		out.append({
			"id": id, "corrupt": false,
			"name": str(d.get("name", id)),
			"updated": _num(d.get("updated"), 0),
			"created": _num(d.get("created"), 0),
			"level": maxi(1, _num(g.get("level"), 1)),
			"zone": str(g.get("zone", "hub")),
			"play_time": float(_num(g.get("play_time"), 0)),
			"bosses": _size_of(g.get("bosses")),
			"deaths": _num(g.get("deaths"), 0),
			"appearance": GameState.sanitize_appearance(g.get("appearance")),
			"origin_story": clean_story(g.get("origin_story", "")),
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["updated"]) > int(b["updated"]) if a["updated"] != b["updated"] else str(a["id"]) < str(b["id"]))
	return out


## El personaje jugable usado más recientemente, o {} si no hay ninguno.
func last_character() -> Dictionary:
	for c: Dictionary in list_characters():
		if not bool(c["corrupt"]):
			return c
	return {}


## Devuelve "" si el nombre vale, o el motivo por el que no.
static func name_problem(raw: String) -> String:
	var n: String = clean_name(raw)
	if n.length() < 2:
		return "Al menos 2 letras"
	if n.length() > NAME_MAX:
		return "Máximo %d letras" % NAME_MAX
	var re := RegEx.create_from_string("^[\\p{L}\\p{N}][\\p{L}\\p{N} '\\-]*$")
	if re.search(n) == null:
		return "Solo letras, números, espacio, ' y -"
	return ""


static func clean_name(raw: String) -> String:
	var parts: PackedStringArray = raw.strip_edges().split(" ", false)
	return " ".join(parts)


static func clean_story(raw: Variant) -> String:
	if not raw is String:
		return ""
	var story: String = (raw as String).replace("\r\n", "\n").replace("\r", "\n")
	var filtered: String = ""
	for i: int in range(story.length()):
		var code: int = story.unicode_at(i)
		if code == 10 or code >= 32 and code != 127 and not (code >= 128 and code <= 159):
			filtered += story.substr(i, 1)
	return filtered.substr(0, STORY_MAX)


## Empieza una partida nueva con ese personaje y la guarda. Devuelve su id o "" si no se pudo.
func create_character(char_name: String, appearance: Dictionary, start_weapon: String = "iron_blade_1h", origin_story: String = "") -> String:
	if name_problem(char_name) != "" or not START_WEAPONS.has(start_weapon):
		return ""
	var id: String = _new_id(char_name)
	GameState.start_new_run(-1, start_weapon)
	GameState.character_name = clean_name(char_name)
	GameState.origin_story = clean_story(origin_story)
	GameState.appearance = GameState.sanitize_appearance(appearance)
	GameState.created_at = int(Time.get_unix_time_from_system())
	current_id = id
	_main_ok = false
	if not save_current():
		release_current()
		return ""
	return id


func load_character(id: String) -> bool:
	if not _valid_id(id):
		return false
	var d: Dictionary = _read(_path(id))
	var main_ok: bool = not d.is_empty()
	if not main_ok:
		d = _read(_path(id) + ".bak")
	if d.is_empty():
		return false
	current_id = "" # las señales de la carga no deben programar un guardado
	GameState.load_dict(d["game"] as Dictionary)
	GameState.character_name = str(d.get("name", id))
	GameState.created_at = _num(d.get("created"), 0)
	current_id = id
	_main_ok = main_ok
	_dirty_in = -1.0
	_since_save = 0.0
	_seen_level = GameState.level
	_seen_points = GameState.unspent_attr_points
	return true


func save_current() -> bool:
	if current_id == "":
		return false
	_dirty_in = -1.0
	_since_save = 0.0
	var doc: Dictionary = {
		"version": FORMAT_VERSION,
		"name": GameState.character_name,
		"created": GameState.created_at,
		"updated": int(Time.get_unix_time_from_system()),
		"game": GameState.to_dict(),
	}
	if not _write(_path(current_id), JSON.stringify(doc, "\t", false, true)):
		push_warning("No se pudo guardar el personaje %s" % current_id)
		EventBus.toast_message.emit("No se pudo guardar la partida", Color("#FF8A94"))
		return false
	saved.emit(current_id)
	return true


func delete_character(id: String) -> bool:
	if not _valid_id(id):
		return false
	var any: bool = false
	for ext: String in ["", ".bak", ".tmp"]:
		var p: String = _path(id) + ext
		if FileAccess.file_exists(p):
			any = DirAccess.remove_absolute(p) == OK or any
	if current_id == id:
		release_current()
	return any and not FileAccess.file_exists(_path(id))


static func format_time(seconds: float) -> String:
	var m: int = int(seconds) / 60
	return "%d h %02d min" % [m / 60, m % 60] if m >= 60 else "%d min" % m


# --- Archivos ---

func _path(id: String) -> String:
	return save_dir.path_join(id + ".json")


# El id acaba en una ruta: nada de barras, puntos ni nombres vacíos.
static func _valid_id(id: String) -> bool:
	if id == "" or id.length() > 48:
		return false
	for c: String in id:
		if not "abcdefghijklmnopqrstuvwxyz0123456789_".contains(c):
			return false
	return true


func _new_id(char_name: String) -> String:
	var slug: String = ""
	for c: String in char_name.to_lower():
		if "abcdefghijklmnopqrstuvwxyz0123456789".contains(c):
			slug += c
	while true:
		# Prefijo fijo: evita nombres reservados de Windows como "con" o "nul"
		var id: String = "pj_%s_%06x" % [slug.left(16), randi() & 0xFFFFFF]
		if not FileAccess.file_exists(_path(id)) and not FileAccess.file_exists(_path(id) + ".bak"):
			return id
	return ""


func _read_best(id: String) -> Dictionary:
	var d: Dictionary = _read(_path(id))
	return d if not d.is_empty() else _read(_path(id) + ".bak")


# {} si falta, está dañado o lo escribió una versión posterior del juego.
func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return {}
	var d: Dictionary = parser.data as Dictionary
	var version: int = _num(d.get("version"), 0)
	if version < 1 or version > FORMAT_VERSION or not d.get("game") is Dictionary:
		return {}
	return d


# Escribe aparte y renombra: un corte a mitad nunca deja el único archivo a medias.
func _write(path: String, text: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(save_dir) != OK:
		return false
	var tmp: String = path + ".tmp"
	var f: FileAccess = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.flush()
	var ok: bool = f.get_error() == OK
	f.close()
	if not ok:
		return false
	if FileAccess.file_exists(path):
		# Un archivo dañado se aparta sin pisar la copia buena
		var keep: String = path + ".bak" if _main_ok else "%s.danado_%d" % [path, int(Time.get_unix_time_from_system())]
		if DirAccess.rename_absolute(path, keep) != OK:
			return false
	if DirAccess.rename_absolute(tmp, path) != OK:
		return false
	_main_ok = true
	return true


static func _num(v: Variant, fallback: int) -> int:
	return int(v) if v is float or v is int else fallback


static func _size_of(v: Variant) -> int:
	return (v as Array).size() if v is Array else 0
