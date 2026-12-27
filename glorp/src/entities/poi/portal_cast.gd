class_name PortalCast
extends Node2D
## Conjuro del portal: un círculo que se cierra a los pies del héroe. Moverse o encajar un golpe
## lo rompe.

signal finished()
signal broken()

const TIME: float = 1.5
const MOVE_LIMIT: float = 4.0

var _player: Player = null
var _from: Vector2 = Vector2.ZERO
var _elapsed: float = -1.0
var _hurt: float = 0.0


func _ready() -> void:
	z_index = -1
	set_physics_process(false)


func is_casting() -> bool:
	return _elapsed >= 0.0


func start(player: Player) -> void:
	_player = player
	_from = player.global_position
	global_position = _from
	_hurt = _hurt_now()
	_elapsed = 0.0
	set_physics_process(true)
	SoundManager.play_sfx("void_summon", 0.05, -12.0)


func stop() -> void:
	_elapsed = -1.0
	set_physics_process(false)
	queue_redraw()


# El destello de herido solo sube cuando entra un golpe, también si se lo come el escudo.
func _hurt_now() -> float:
	return float(_player.get("_hurt_timer"))


func _physics_process(delta: float) -> void:
	var hurt: float = _hurt_now()
	if hurt > _hurt or _player.is_down() or _player.global_position.distance_to(_from) > MOVE_LIMIT:
		stop()
		broken.emit()
		return
	_hurt = hurt
	_elapsed += delta
	queue_redraw()
	if _elapsed >= TIME:
		stop()
		finished.emit()


func _draw() -> void:
	if _elapsed < 0.0:
		return
	var t: float = clampf(_elapsed / TIME, 0.0, 1.0)
	var blue := Color("#6CB8FF")
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 22.0, Color(blue, 0.10 + 0.12 * t))
	draw_arc(Vector2.ZERO, 22.0, 0.0, TAU, 32, Color(blue, 0.30), 1.0)
	draw_arc(Vector2.ZERO, 22.0, -PI * 0.5, -PI * 0.5 + TAU * t, 32, Color("#DFF2FF"), 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i: int in range(10):
		var a: float = TAU * float(i) / 10.0 + _elapsed * 4.0
		var r: float = 22.0 * (1.0 - 0.5 * t)
		var lift: float = fposmod(_elapsed * 1.4 + float(i) * 0.31, 1.0) * 26.0
		draw_rect(Rect2((Vector2(cos(a) * r, sin(a) * r * 0.5 - lift)).round(), Vector2(2.0, 2.0)), Color(blue.lerp(Color.WHITE, 0.4), 0.85 * t))
