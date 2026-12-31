extends Node
# Musica procedural: compone cada tema en un hilo y hace crossfade cuando esta listo.
# Uso: MusicManager.play_theme("title"). Zonas y jefes se siguen solos via EventBus.

const Composer := preload("res://src/core/audio/music_composer.gd")
const Themes := preload("res://src/core/audio/music_themes.gd")
const ChipComposer := preload("res://src/core/audio/chip_composer.gd")
const BossScores := preload("res://src/core/audio/boss_scores.gd") # un tema de 8 bits por jefe
const JINGLE: String = "meal" # pieza suelta de la cocina: no es un tema, se pide con jingle()
const DECK_BUS: String = "Theme" # cuelga de Music y permite callar el tema sin tocar el resto
const FADE_TIME: float = 1.8
const BOSS_FADE_TIME: float = 0.7
const MAX_CACHED: int = 4 # ~5 MB por tema
const SILENT_DB: float = -60.0

# Que conviene tener listo despues de cada tema.
const NEXT_THEMES: Dictionary = {
	"title": ["hub"],
	"hub": ["overworld"],
	"overworld": ["boss_matriarch", "cave_overworld", "ashen_foundry"],
	"ashen_foundry": ["boss_colossus", "cave_ashen_foundry", "ashfrost_pass"],
	"ashfrost_pass": ["crystal_glacier"],
	"crystal_glacier": ["boss_seraph", "cave_crystal_glacier", "volt_marsh"],
	"volt_marsh": ["boss_eel", "cave_volt_marsh", "drowned_rails"],
	"drowned_rails": ["bone_clockwork"],
	"bone_clockwork": ["boss_bonewright", "cave_bone_clockwork", "dungeon_boss"],
	"dungeon_boss": ["boss_archon", "cave_dungeon_boss", "glass_dunes"],
	"glass_dunes": ["boss_scorpion", "cave_glass_dunes", "amber_hive"],
	"amber_hive": ["boss_queen", "cave_amber_hive", "endless_archive"],
	"endless_archive": ["boss_librarian", "cave_endless_archive", "hub"],
	"cave": ["hub"],
	"cave_overworld": ["overworld"],
	"cave_ashen_foundry": ["ashen_foundry"],
	"cave_crystal_glacier": ["crystal_glacier"],
	"cave_volt_marsh": ["volt_marsh"],
	"cave_bone_clockwork": ["bone_clockwork"],
	"cave_dungeon_boss": ["dungeon_boss"],
	"cave_glass_dunes": ["glass_dunes"],
	"cave_amber_hive": ["amber_hive"],
	"cave_endless_archive": ["endless_archive"],
	"boss": [],
}

var current_theme: String = "" # lo ultimo pedido
var playing_theme: String = "" # lo que suena

var _seed: int = 0
var _zone_theme: String = ""
var _cache: Dictionary = {}
var _cache_order: Array[String] = []
var _players: Array[AudioStreamPlayer] = []
var _active: int = 0
var _fade: Tween = null
var _hush: Tween = null
var _jingle: AudioStreamWAV = null

var _thread: Thread = null
var _composer: RefCounted = null
var _rendering: String = ""
var _queue: Array[String] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_seed = randi()
	if AudioServer.get_bus_index(DECK_BUS) == -1:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, DECK_BUS)
		AudioServer.set_bus_send(AudioServer.bus_count - 1, "Music") # SoundManager se carga antes y lo crea
	for i: int in range(2):
		var p: AudioStreamPlayer = AudioStreamPlayer.new()
		p.name = "MusicDeck%d" % i
		p.bus = DECK_BUS
		p.volume_db = SILENT_DB
		add_child(p)
		_players.append(p)
	EventBus.zone_changed.connect(_on_zone_changed)
	EventBus.boss_spawned.connect(_on_boss_spawned)
	EventBus.boss_defeated.connect(_on_boss_defeated)


func _exit_tree() -> void:
	_queue.clear()
	if _composer != null:
		_composer.set("abort", true)
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	for p: AudioStreamPlayer in _players:
		p.stop()
		p.stream = null
	_cache.clear()


func play_theme(theme_id: String) -> void:
	if not has_theme(theme_id):
		push_warning("Tema musical desconocido: %s" % theme_id)
		return
	if theme_id == current_theme:
		return
	current_theme = theme_id
	_queue.assign([theme_id] + (NEXT_THEMES.get(theme_id, []) as Array))
	if theme_id == "hub":
		_queue.insert(1, JINGLE) # antes de llegar a la mesa ya está lista
	if _cache.has(theme_id):
		_start(theme_id)
	elif _rendering != "" and _rendering != theme_id:
		_composer.set("abort", true) # lo pedido tiene prioridad sobre el adelanto


func has_theme(theme_id: String) -> bool:
	return Themes.THEMES.has(theme_id) or BossScores.SCORES.has(theme_id)


## Música de la escena de comer; null si aún se está componiendo.
func jingle() -> AudioStreamWAV:
	return _jingle


## Baja el tema de fondo mientras suena otra pieza y lo recupera después.
func hush(on: bool) -> void:
	if _hush != null:
		_hush.kill()
	var idx: int = AudioServer.get_bus_index(DECK_BUS)
	_hush = create_tween()
	_hush.tween_method(func(v: float) -> void: AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v, 0.001))),
		db_to_linear(AudioServer.get_bus_volume_db(idx)), 0.0 if on else 1.0, 0.25 if on else 1.2)


func is_theme_ready(theme_id: String) -> bool:
	return _cache.has(theme_id)


func _process(_delta: float) -> void:
	if _thread != null:
		if _thread.is_alive():
			return
		var stream: AudioStreamWAV = _thread.wait_to_finish() as AudioStreamWAV
		var id: String = _rendering
		_thread = null
		_composer = null
		_rendering = ""
		if id == JINGLE:
			_jingle = stream
		elif stream != null:
			_store(id, stream)
			if id == current_theme and playing_theme != id:
				_start(id)
	while not _queue.is_empty():
		var next: String = _queue.pop_front()
		if next == JINGLE:
			if _jingle != null:
				continue
			_rendering = next
			_composer = MealJingle.new()
			_thread = Thread.new()
			_thread.start(_composer.render, Thread.PRIORITY_LOW)
			return
		if _cache.has(next):
			_touch(next)
			continue
		_rendering = next
		_composer = ChipComposer.new() if BossScores.SCORES.has(next) else Composer.new()
		_thread = Thread.new()
		_thread.start(_composer.render.bind(next, _seed), Thread.PRIORITY_LOW)
		return


func _touch(id: String) -> void:
	_cache_order.erase(id)
	_cache_order.append(id)


func _store(id: String, stream: AudioStreamWAV) -> void:
	_cache[id] = stream
	_touch(id)
	for old: String in _cache_order.duplicate():
		if _cache_order.size() <= MAX_CACHED:
			break
		if old != current_theme and old != playing_theme and old != id:
			_cache_order.erase(old)
			_cache.erase(old)


func _start(id: String) -> void:
	_touch(id)
	if playing_theme == id:
		return
	var fade: float = BOSS_FADE_TIME if id.begins_with("boss") else FADE_TIME
	playing_theme = id
	var from: AudioStreamPlayer = _players[_active]
	_active = 1 - _active
	var to: AudioStreamPlayer = _players[_active]
	to.stop()
	to.stream = _cache[id] as AudioStreamWAV
	to.volume_db = SILENT_DB
	to.play()
	if _fade != null:
		_fade.kill()
	_fade = create_tween().set_parallel(true)
	# Entrada rapida y salida lenta en dB: se cruzan cerca de -6 dB, sin hueco.
	_fade.tween_property(to, "volume_db", 0.0, fade).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_fade.tween_property(from, "volume_db", SILENT_DB, fade).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_IN)
	_fade.chain().tween_callback(from.stop)


static func theme_for_zone(zone_id: String) -> String:
	if Themes.THEMES.has(zone_id):
		return zone_id
	if ZoneRegistry.is_cave(zone_id):
		var cid: String = "cave_" + ZoneRegistry.parent_of(zone_id)
		return cid if Themes.THEMES.has(cid) else "cave"
	return "overworld"


func _on_zone_changed(zone_id: String, _zone_name: String) -> void:
	_zone_theme = theme_for_zone(zone_id)
	play_theme(_zone_theme)


func _on_boss_spawned(_name: String, _subtitle: String, _hp: float, _max_hp: float) -> void:
	var boss_id: String = str(ZoneRegistry.get_zone(_zone_theme).get("boss", ""))
	play_theme(boss_id if BossScores.SCORES.has(boss_id) else "boss")


func _on_boss_defeated(_name: String) -> void:
	if _zone_theme != "":
		play_theme(_zone_theme)
