class_name CameraDirector
extends RefCounted
## Movimientos breves de la cámara local (WorldRoot.play_camera). Lleva un acercamiento y un
## desplazamiento sobre la cámara normal; al acabar o cancelarse vuelve siempre a cero.
##
## Cada paso: {
##   "zoom": 1.0..MAX_ZOOM, "at": Vector2 (punto del mundo) o "follow": Node2D, "lead": 0..1 (cuánto se va hacia él),
##   "time": transición, "hold": espera, "shake": sacudida al empezar, "slow": [ms, escala] cámara lenta }

const SETTINGS_PATH: String = "user://settings.cfg"
const MAX_ZOOM: float = 1.5
const BACK_TIME: float = 0.40
const CANCEL_TIME: float = 0.16
## Más allá de esto un paso se corta: la cámara nunca se queda enganchada.
const MAX_STEP: float = 3.0
## Parte de la media pantalla que puede alejarse del jugador: nunca queda pegado al borde.
const LEASH: float = 0.45

static var _enabled: int = -1

## Recibe cada paso al empezar: ahí se lanzan su sacudida y su cámara lenta.
var on_step: Callable = Callable()
var zoom: float = 1.0
var shift: Vector2 = Vector2.ZERO

var _steps: Array[Dictionary] = []
var _step: Dictionary = {}
var _back: bool = false
var _t: float = 0.0
var _from_zoom: float = 1.0
var _from_shift: Vector2 = Vector2.ZERO
var _was_fighting: bool = false


## Opción «Movimiento de cámara», guardada con los demás ajustes.
static func is_enabled() -> bool:
	if _enabled < 0:
		var cfg := ConfigFile.new()
		cfg.load(SETTINGS_PATH)
		_enabled = 1 if bool(cfg.get_value("video", "camera_motion", true)) else 0
	return _enabled == 1


static func set_enabled(on: bool) -> void:
	_enabled = 1 if on else 0
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH) # conserva las otras secciones
	cfg.set_value("video", "camera_motion", on)
	if cfg.save(SETTINGS_PATH) != OK:
		push_warning("No se pudo guardar %s" % SETTINGS_PATH)


func is_active() -> bool:
	return not _step.is_empty()


func play(steps: Array[Dictionary], fighting: bool) -> void:
	_steps = steps.duplicate()
	_was_fighting = fighting
	_back = false
	_next()


## Vuelve deprisa a la vista normal.
func cancel() -> void:
	if not is_active() or (_back and float(_step["time"]) <= CANCEL_TIME):
		return
	_steps.clear()
	_return(CANCEL_TIME)


## Vista normal ya, sin transición (cambio de zona, pausa).
func reset() -> void:
	_steps.clear()
	_step = {}
	_back = false
	zoom = 1.0
	shift = Vector2.ZERO


func _next() -> void:
	if not _steps.is_empty():
		_begin(_steps.pop_front())
		if on_step.is_valid():
			on_step.call(_step)
	elif not _back:
		_return(BACK_TIME)
	else:
		reset()


func _return(time: float) -> void:
	_back = true
	_begin({"time": time, "lead": 0.0})


func _begin(step: Dictionary) -> void:
	_step = step
	_t = 0.0
	_from_zoom = zoom
	_from_shift = shift


## Avanza. `rest` es la cámara normal, `half` media pantalla sin acercar y `texel` los píxeles
## físicos por píxel del juego.
func tick(delta: float, rest: Vector2, half: Vector2, texel: float, fighting: bool) -> void:
	if not is_active():
		return
	if _was_fighting and not fighting:
		_was_fighting = false
		cancel()
	_t += delta
	var time: float = clampf(float(_step.get("time", 0.25)), 0.01, MAX_STEP)
	var k: float = smoothstep(0.0, 1.0, clampf(_t / time, 0.0, 1.0))
	var still: bool = _back or not is_enabled()
	var goal: float = 1.0 if still else crisp(clampf(float(_step.get("zoom", 1.0)), 1.0, MAX_ZOOM), texel)
	zoom = lerpf(_from_zoom, goal, k)
	shift = _from_shift.lerp(Vector2.ZERO if still else _pull(rest, half * LEASH / zoom), k)
	if _t >= time + clampf(float(_step.get("hold", 0.0)), 0.0, MAX_STEP):
		_next()


func _pull(rest: Vector2, room: Vector2) -> Vector2:
	var focus: Vector2 = rest
	if _step.has("follow") and is_instance_valid(_step["follow"]):
		focus = (_step["follow"] as Node2D).global_position
	elif _step.has("at"):
		focus = _step["at"] as Vector2
	return ((focus - rest) * clampf(float(_step.get("lead", 0.6)), 0.0, 1.0)).clamp(-room, room)


## Acercamiento en el que cada píxel del juego ocupa un número entero de píxeles físicos: así el
## pixel art no se deforma mientras la cámara está quieta. Si no llega al siguiente entero, no acerca.
static func crisp(z: float, texel: float) -> float:
	if z <= 1.001 or texel < 1.0:
		return z
	return minf(maxf(1.0, roundf(z * texel) / texel), MAX_ZOOM)
