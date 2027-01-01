extends Node
# Efectos de sonido (pregrabados en SfxBank; el resto, sintetizados por SfxSynth) + mezcla (buses Master / Music / SFX) y sus ajustes persistentes.

const SfxSynth := preload("res://src/core/audio/sfx_synth.gd")
const SETTINGS_PATH: String = "user://settings.cfg"
const BUS_NAMES: Array[String] = ["Master", "Music", "SFX"]
const DEFAULT_VOLUMES: Dictionary = {"Master": 0.8, "Music": 0.6, "SFX": 0.8}
const POOL_SIZE: int = 12
const MAX_POOL_SIZE: int = 36
const BANK_PER_FRAME: int = 4
const SAVE_DELAY: float = 0.6
# Un golpe en area dispara el mismo efecto muchas veces en el mismo instante: se limita.
const SAME_SFX_WINDOW_MS: int = 40
const SAME_SFX_MAX: int = 3

var muted: bool = false
## Último cuadro en que se pidió un efecto: los botones no repiten el clic si la acción ya suena
var last_sfx_frame: int = -1
## Pisadas de todos, con sus propias voces
var steps: Footsteps = Footsteps.new()

var _volumes: Dictionary = DEFAULT_VOLUMES.duplicate()
var _streams: Dictionary = {}
var _streams_mutex: Mutex = Mutex.new()
var _synth: RefCounted = SfxSynth.new()
var _bank: SfxBank = SfxBank.new()
var _bank_pending: bool = true
var _warm_tasks: Array[int] = []
var _quitting: bool = false
var _pool: Array[AudioStreamPlayer] = []
var _pool_cursor: int = 0
var _pitch_rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _recent: Dictionary = {}
var _save_timer: float = -1.0
var _saved_state: Dictionary = {}


func _ready() -> void:
	_pitch_rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	_load_settings()
	for _i: int in range(POOL_SIZE):
		_add_voice()
	steps.name = "Footsteps"
	steps.bank = _bank
	add_child(steps)
	warm(SfxSynth.IDS)


func _exit_tree() -> void:
	_quitting = true
	for task: int in _warm_tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	_warm_tasks.clear()
	if _save_timer >= 0.0:
		save_settings()
	for p: AudioStreamPlayer in _pool:
		p.stop()


func _process(delta: float) -> void:
	if _bank_pending:
		_bank_pending = _bank.load_some(BANK_PER_FRAME)
	if _save_timer >= 0.0:
		_save_timer -= delta
		if _save_timer < 0.0:
			save_settings()


# --- Buses y ajustes ------------------------------------------------------

func _setup_buses() -> void:
	for bus: String in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var idx: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(idx, bus)
			AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter: AudioEffectHardLimiter = AudioEffectHardLimiter.new()
		limiter.ceiling_db = -0.5
		limiter.release = 0.12
		AudioServer.add_bus_effect(0, limiter)


func get_bus_volume(bus: String) -> float:
	return float(_volumes.get(bus, 0.0))


# linear: posicion del slider 0..1. Curva cuadratica para que se perciba uniforme.
func set_bus_volume(bus: String, linear: float) -> void:
	if not _volumes.has(bus):
		return
	_volumes[bus] = clampf(linear, 0.0, 1.0)
	_apply_volumes()
	_queue_save()


func _apply_volumes() -> void:
	for bus: String in BUS_NAMES:
		var idx: int = AudioServer.get_bus_index(bus)
		if idx == -1:
			continue
		var v: float = float(_volumes[bus])
		AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(v * v, 0.00001)))
		AudioServer.set_bus_mute(idx, v <= 0.001 or (bus == "Master" and muted))


func toggle_mute() -> bool:
	set_muted(not muted)
	return muted


func set_muted(val: bool) -> void:
	muted = val
	steps.muted = val
	_apply_volumes()
	_queue_save()
	if muted:
		steps.hush()
		for p: AudioStreamPlayer in _pool:
			if p.playing:
				p.stop()


func _current_state() -> Dictionary:
	var state: Dictionary = _volumes.duplicate()
	state["muted"] = muted
	return state


func _queue_save() -> void:
	_save_timer = -1.0 if _current_state() == _saved_state else SAVE_DELAY


func save_settings() -> void:
	_save_timer = -1.0
	var cfg: ConfigFile = ConfigFile.new()
	cfg.load(SETTINGS_PATH) # conserva otras secciones; si no existe se crea
	for bus: String in BUS_NAMES:
		cfg.set_value("audio", bus.to_lower(), _volumes[bus])
	cfg.set_value("audio", "muted", muted)
	if cfg.save(SETTINGS_PATH) == OK:
		_saved_state = _current_state()
	else:
		push_warning("No se pudo guardar %s" % SETTINGS_PATH)


func _load_settings() -> void:
	var cfg: ConfigFile = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		for bus: String in BUS_NAMES:
			var raw: Variant = cfg.get_value("audio", bus.to_lower(), DEFAULT_VOLUMES[bus])
			if raw is float or raw is int:
				_volumes[bus] = clampf(float(raw), 0.0, 1.0)
		muted = bool(cfg.get_value("audio", "muted", false))
		steps.muted = muted
	_saved_state = _current_state()
	_apply_volumes()


# --- Efectos --------------------------------------------------------------

func bank() -> SfxBank:
	return _bank


func has_sfx(sfx_id: String) -> bool:
	return _bank.has(sfx_id) or SfxSynth.IDS.has(sfx_id)


func play_sfx(sfx_id: String, pitch_jitter: float = 0.06, volume_db: float = -7.0, pitch: float = 1.0) -> void:
	last_sfx_frame = Engine.get_process_frames()
	if muted or not is_inside_tree() or not has_sfx(sfx_id) or _is_throttled(sfx_id):
		return
	var voice: AudioStreamPlayer = _get_voice()
	voice.stream = _bank.pick(sfx_id, _pitch_rng) if _bank.has(sfx_id) else get_stream(sfx_id)
	voice.volume_db = volume_db
	var jitter: float = clampf(pitch_jitter, 0.0, 0.35)
	voice.pitch_scale = pitch * (1.0 + _pitch_rng.randf_range(-jitter, jitter))
	voice.play()


## Solo los sintetizados; los pregrabados se piden a bank().
func get_stream(sfx_id: String) -> AudioStreamWAV:
	_streams_mutex.lock()
	var stream: AudioStreamWAV = _streams.get(sfx_id) as AudioStreamWAV
	_streams_mutex.unlock()
	if stream == null:
		# Aun no lo preparo el hilo de fondo: se genera al momento.
		stream = _synth.call("build", sfx_id) as AudioStreamWAV
		_streams_mutex.lock()
		_streams[sfx_id] = stream
		_streams_mutex.unlock()
	return stream


## Sintetiza esos efectos en otro hilo; los que ya están no se repiten.
func warm(ids: Array[String]) -> void:
	var missing: Array[String] = ids.filter(func(id: String) -> bool: return not _bank.has(id) and not _has_stream(id))
	if missing.is_empty():
		return
	_warm_tasks.append(WorkerThreadPool.add_task(_warm_up.bind(missing), false, "SFX synth"))


func _has_stream(id: String) -> bool:
	_streams_mutex.lock()
	var has: bool = _streams.has(id)
	_streams_mutex.unlock()
	return has


func _warm_up(ids: Array[String]) -> void:
	var synth: RefCounted = SfxSynth.new()
	for id: String in ids:
		if _quitting:
			return
		if _has_stream(id):
			continue
		var stream: AudioStreamWAV = synth.call("build", id) as AudioStreamWAV
		_streams_mutex.lock()
		if not _streams.has(id):
			_streams[id] = stream
		_streams_mutex.unlock()


func _is_throttled(sfx_id: String) -> bool:
	var now: int = Time.get_ticks_msec()
	var entry: Vector2i = _recent.get(sfx_id, Vector2i(-1000, 0))
	if now - entry.x > SAME_SFX_WINDOW_MS:
		_recent[sfx_id] = Vector2i(now, 1)
		return false
	if entry.y >= SAME_SFX_MAX:
		return true
	_recent[sfx_id] = Vector2i(entry.x, entry.y + 1)
	return false


func _add_voice() -> AudioStreamPlayer:
	var p: AudioStreamPlayer = AudioStreamPlayer.new()
	p.name = "SfxVoice%d" % _pool.size()
	p.bus = "SFX"
	add_child(p)
	_pool.append(p)
	return p


func _get_voice() -> AudioStreamPlayer:
	for p: AudioStreamPlayer in _pool:
		if not p.playing:
			return p
	if _pool.size() < MAX_POOL_SIZE:
		return _add_voice()
	_pool_cursor = (_pool_cursor + 1) % _pool.size()
	return _pool[_pool_cursor]
