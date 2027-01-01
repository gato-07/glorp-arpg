class_name Footsteps
extends Node
## Pisadas: las hace sonar con voces propias (en el bus SFX), así que nunca le quitan una a un golpe ni
## cuentan para los límites de SoundManager. El héroe suena siempre; de los demás, solo los WALKERS más
## cercanos a la vez, más bajo cuanto más lejos y con un poco de lado. Qué suena lo dice StepBook;
## cuándo, el cuadro que se está dibujando (Gait). Vive en SoundManager.steps.

const HERO_DB: float = -13.0
const HERO_HUSHED: float = -13.0 ## en sigilo, sobre lo anterior
const FOE_DB: float = -16.0
const ALLY_DB: float = -19.0
const BOSS_DB: float = -11.0
## Hasta dónde se oyen, en px a los lados y en vertical: la pantalla llega a 320 y 180 del jugador.
const REACH: Vector2 = Vector2(250.0, 145.0)
const BOSS_REACH: Vector2 = Vector2(305.0, 170.0)
const FALL: float = 1.3
## Cuántos caminantes se oyen a la vez, y cuánto guarda su sitio el que deja de pisar (s).
const WALKERS: int = 4
const HOLD: float = 1.0
## Más de BURST pisadas ajenas en BURST_TIME segundos no entran, salvo la del más cercano.
const BURST: int = 3
const BURST_TIME: float = 0.09
## Un jefe pasa por delante de sus esbirros; un compañero, por detrás de un enemigo a igual distancia.
const BOSS_RANK: float = 0.3
const ALLY_RANK: float = 1.25
## Para quitarle el sitio a otro hay que estar claramente más cerca: así no se turnan.
const TAKE_OVER: float = 0.85
const JITTER: float = 0.07
const GUARDIAN_PITCH: float = 0.82
## AudioStreamPlayer2D reparte entre los dos altavoces: en el centro pierde la mitad.
const PAN_DB: float = 6.02
const PAN: float = 0.9


## Compás de un cuerpo: mira qué cuadro del paso (0..7) se dibuja y dice cuándo apoya. Los que pisan
## tienen beats 2 (cuadros 0 y 4) o 4 (muchas patas); los que flotan, 1 por ciclo.
class Gait:
	extends RefCounted

	var id: String = ""
	var beats: int = 2
	var _at: int = -1

	func set_up(p_id: String, p_beats: int) -> void:
		id = p_id
		beats = p_beats
		_at = -1

	func lands(walking: bool, frame: int) -> bool:
		if not walking:
			_at = -1
			return false
		var now: int = (frame & 7) >> (1 if beats == 4 else 2)
		if now == _at:
			return false
		var began: bool = _at >= 0
		_at = now
		return began and (beats > 1 or now == 0)


class Walker:
	extends RefCounted

	var who: int = 0
	var rank: float = INF
	var until: float = -1.0
	var voices: Array[AudioStreamPlayer2D] = []
	var turn: int = 0


var bank: SfxBank = null
var muted: bool = false
## Solo pruebas: func(id: String, volume_db: float, pitch: float, who: Node2D), con cada pisada que suena.
var tap: Callable = Callable()

var _walkers: Array[Walker] = []
var _hero_voices: Array[AudioStreamPlayer] = []
var _hero_turn: int = 0
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _now: float = 0.0
var _burst_at: float = -1.0
var _burst: int = 0
var _ear: Node2D = null


func _ready() -> void:
	_rng.randomize()
	for i: int in range(2):
		var v := AudioStreamPlayer.new()
		v.bus = "SFX"
		add_child(v)
		_hero_voices.append(v)
	for i: int in range(WALKERS):
		var w := Walker.new()
		for k: int in range(2): # la segunda, para que el paso siguiente no corte la cola del anterior
			var v := AudioStreamPlayer2D.new()
			v.bus = "SFX"
			v.attenuation = 0.0 # el volumen lo pone _walk
			v.max_distance = 4000.0
			v.panning_strength = PAN
			v.area_mask = 0
			add_child(v)
			w.voices.append(v)
		_walkers.append(w)


func _process(delta: float) -> void:
	_now += delta


func _exit_tree() -> void:
	hush()


func hush() -> void:
	for v: AudioStreamPlayer in _hero_voices:
		v.stop()
	for w: Walker in _walkers:
		w.until = -1.0
		for v: AudioStreamPlayer2D in w.voices:
			v.stop()


## Cuántas veces por ciclo apoya un enemigo según su dibujo.
static func beats_of_foe(look: String) -> int:
	if look.begins_with("spore_crawler_hive"):
		return 1 # la larva se encoge y se estira
	for type: String in ["spore_crawler", "bone_sentinel", "glass_scarab", "ink_tome"]:
		if look.begins_with(type):
			return 2
	return 2 if look == "void_acolyte_ice_chief" else 1 # el ermitaño es el único acólito con pies


static func beats_of_boss(boss_type: String) -> int:
	if boss_type == "boss_scorpion":
		return 4 # ocho patas en cuatro tiempos
	return 2 if boss_type in ["boss_matriarch", "boss_colossus", "boss_bonewright", "boss_librarian"] else 1


# --- Quién pisa -----------------------------------------------------------------------------

func hero(id: String, hushed: bool) -> void:
	if muted or bank == null or not bank.has(id):
		return
	_hero_turn = (_hero_turn + 1) % _hero_voices.size()
	var v: AudioStreamPlayer = _hero_voices[_hero_turn]
	v.stream = bank.pick(id, _rng)
	v.volume_db = HERO_DB + (HERO_HUSHED if hushed else 0.0)
	v.pitch_scale = _pitch(1.0)
	v.play()
	if tap.is_valid():
		tap.call(id, v.volume_db, v.pitch_scale, null)


func foe(who: Node2D, id: String, pitch: float = 1.0) -> void:
	_walk(who, id, FOE_DB, REACH, 1.0, pitch)


func boss(who: Node2D, id: String) -> void:
	_walk(who, id, BOSS_DB, BOSS_REACH, BOSS_RANK, 1.0)


func ally(who: Node2D, id: String, hushed: bool) -> void:
	_walk(who, id, ALLY_DB + (HERO_HUSHED if hushed else 0.0), REACH, ALLY_RANK, 1.0)


func _walk(who: Node2D, id: String, db: float, reach: Vector2, weight: float, pitch: float) -> void:
	if muted or bank == null or not bank.has(id):
		return
	if not is_instance_valid(_ear) or not _ear.is_inside_tree():
		_ear = get_tree().get_first_node_in_group("player") as Node2D
		if _ear == null:
			return
	var far: float = ((who.global_position - _ear.global_position) / reach).length()
	if far >= 0.97:
		return
	var w: Walker = _claim(who.get_instance_id(), far * weight)
	if w == null or not _fits(w):
		return
	w.turn = (w.turn + 1) % w.voices.size()
	var v: AudioStreamPlayer2D = w.voices[w.turn]
	var heard: float = db + linear_to_db(pow(1.0 - far, FALL))
	v.global_position = who.global_position
	v.stream = bank.pick(id, _rng)
	v.volume_db = heard + PAN_DB
	v.pitch_scale = _pitch(pitch)
	v.play()
	if tap.is_valid():
		tap.call(id, heard, v.pitch_scale, who)


func _pitch(base: float) -> float:
	return base * (1.0 + _rng.randf_range(-JITTER, JITTER))


# El sitio que ya tenía, uno libre o el del más lejano si este está más cerca; null si no le toca.
func _claim(who: int, rank: float) -> Walker:
	var free: Walker = null
	var worst: Walker = null
	for w: Walker in _walkers:
		if w.until < _now:
			w.who = 0
			free = w
		elif w.who == who:
			free = w
			break
		elif worst == null or w.rank > worst.rank:
			worst = w
	if free == null and worst != null and rank < worst.rank * TAKE_OVER:
		free = worst
	if free != null:
		free.who = who
		free.rank = rank
		free.until = _now + HOLD
	return free


func _fits(mine: Walker) -> bool:
	if _now - _burst_at > BURST_TIME:
		_burst_at = _now
		_burst = 0
	if _burst >= BURST:
		for w: Walker in _walkers:
			if w != mine and w.until >= _now and w.rank < mine.rank:
				return false
	_burst += 1
	return true
