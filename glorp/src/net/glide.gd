class_name Glide
extends RefCounted
## Une las posiciones que llegan por la red a saltos en un movimiento continuo: recorre cada tramo
## en lo que tardó en llegar. Los saltos grandes (teletransporte, zona nueva) no se suavizan.

const SNAP: float = 110.0

var at: Vector2 = Vector2.INF
var velocity: Vector2 = Vector2.ZERO

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _span: float = 0.066
var _since: float = 0.0


func push(target: Vector2) -> void:
	if not at.is_finite() or at.distance_to(target) > SNAP:
		at = target
	_from = at
	_to = target
	_span = lerpf(_span, clampf(_since, 0.03, 0.2), 0.3)
	_since = 0.0
	_t = 0.0
	velocity = (_to - _from) / _span


func step(delta: float) -> Vector2:
	_since += delta
	_t += delta
	if _t >= _span * 1.5:
		velocity = Vector2.ZERO
	at = _from.lerp(_to, clampf(_t / _span, 0.0, 1.0))
	return at


## Cuánto se ha recorrido del último tramo (0..1), para acompañar giros.
func progress() -> float:
	return clampf(_t / _span, 0.0, 1.0)
