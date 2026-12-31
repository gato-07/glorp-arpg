class_name RouletteWheel
extends Control
## La rueda del panel de ruleta. El número ya viene decidido: el recorrido de la bola se calcula hacia
## atrás desde su casilla, así que siempre acaba en ella. Todo sale de una fórmula del tiempo: no
## acumula error y da igual a cuántos fotogramas vaya el juego.

signal pressed()
signal hopped(strength: float)
signal landed()

## Segundo en que la bola toca las casillas.
const CONTACT: float = 3.4
const SETTLE: float = 0.5
const HOP_TIMES: Array[float] = [0.34, 0.28, 0.22, 0.18, 0.14]
const HOP_HEIGHTS: Array[float] = [15.0, 10.0, 6.0, 3.0, 1.5]
const HOP_RADII: Array[float] = [65.0, 58.0, 55.0, 54.0, RouletteArt.R_POCKET]
## Casillas que le faltan en cada salto, contadas desde la suya. Siempre terminan en 0.
const HOPS: Array[Array] = [[10, 6, 3, 1, 0], [9, 5, 2, 0], [8, 4, -1, 0], [12, 7, 3, 0], [7, 3, 1, 0]]
const TOUCH_RADIUS: float = 71.0
## Radianes por segundo de la rueda en reposo, y lo que avanza de más con el empujón.
const IDLE: float = 0.14
const PUSH: float = 7.5
const BALL_FROM: float = -PI * 0.72
const TURNS: float = 5.0
const RUSH_TIME: float = 0.45

## Número en el que descansa la bola; -1 si aún no ha salido ninguno.
var number: int = -1
var spinning: bool = false
## Segundos de celebración que quedan sobre la casilla.
var glow: float = 0.0

var _angle: float = 0.6
var _from: float = 0.0
var _t: float = 0.0
var _rate: float = 1.0
var _time: float = 0.0
var _hops: Array = HOPS[0]
var _hop_done: int = 0
var _pull: float = 0.0 # aceleración de la bola, para que salga siempre del mismo sitio
var _rotor: ColorRect
var _top: Control
var _mat: ShaderMaterial


func _init() -> void:
	custom_minimum_size = Vector2(RouletteArt.BOWL)
	size = custom_minimum_size
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_mat = ShaderMaterial.new()
	_mat.shader = RouletteArt.SHADER
	_mat.set_shader_parameter("grid", RouletteArt.ROTOR)
	_mat.set_shader_parameter("radius", RouletteArt.R_ROTOR)
	_mat.set_shader_parameter("squash", RouletteArt.SQUASH)
	_mat.set_shader_parameter("cone", RouletteArt.R_CONE)
	_rotor = ColorRect.new()
	_rotor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotor.material = _mat
	_rotor.size = RouletteArt.ROTOR
	_rotor.position = RouletteArt.CENTER + Vector2(0.0, RouletteArt.SINK) - RouletteArt.ROTOR * 0.5
	_rotor.visible = false
	add_child(_rotor)
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.draw.connect(_draw_top)
	add_child(_top)


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


# --- Movimiento -----------------------------------------------------------------------

func duration() -> float:
	var sum: float = CONTACT + SETTLE
	for i: int in range(_hops.size() - 1):
		sum += HOP_TIMES[i]
	return sum


## Lanza la bola hacia un número ya sorteado.
func start(n: int, route: int = -1) -> void:
	number = n
	spinning = true
	glow = 0.0
	_hops = HOPS[(randi() if route < 0 else route) % HOPS.size()]
	_t = 0.0
	_rate = 1.0
	_hop_done = 0
	_from = _angle
	# Vueltas enteras más lo justo para salir de la mano de Bibb
	var touch: float = _rotor_at(CONTACT) + _pocket_angle() + float(_hops[0]) * RouletteArt.STEP
	var travel: float = TURNS * TAU + fposmod(BALL_FROM - touch, TAU)
	_pull = (travel - _touch_speed() * CONTACT) / (CONTACT * CONTACT)


## Lleva lo que queda del giro a menos de medio segundo; a la segunda, lo termina ya.
func rush() -> void:
	if not spinning:
		return
	if _rate > 1.0:
		finish()
	else:
		_rate = maxf(1.01, (duration() - _t) / RUSH_TIME)


func finish() -> void:
	if spinning:
		_advance(duration())


func is_rolling() -> bool:
	return spinning and _t < CONTACT


## De 1 (recién lanzada) a 0 (a punto de caer).
func ball_speed() -> float:
	return clampf(1.0 - _t / CONTACT, 0.0, 1.0)


func tick(delta: float) -> void:
	_time += delta
	glow = maxf(0.0, glow - delta)
	if spinning:
		_advance(delta * _rate)
	else:
		_angle = fposmod(_angle + IDLE * delta, TAU)
	if RouletteArt.is_ready():
		if not _rotor.visible:
			_mat.set_shader_parameter("strip", RouletteArt.texture("strip"))
			_rotor.visible = true
			queue_redraw()
		_mat.set_shader_parameter("spin", _angle)
		_mat.set_shader_parameter("blur", maxf(0.0, _rotor_speed() - 1.2) * 0.05)
		_top.queue_redraw()


func _advance(delta: float) -> void:
	_t = minf(_t + delta, duration())
	_angle = _rotor_at(_t)
	var at: float = CONTACT
	for i: int in range(_hops.size()):
		if _t >= at and _hop_done == i:
			_hop_done = i + 1
			hopped.emit(1.0 - float(i) / float(_hops.size()))
		at += HOP_TIMES[i]
	if _t >= duration():
		spinning = false
		_angle = fposmod(_angle, TAU)
		landed.emit()


func _rotor_at(t: float) -> float:
	var k: float = 1.0 - clampf(t / duration(), 0.0, 1.0)
	return _from + IDLE * t + PUSH * (1.0 - k * k * k)


func _rotor_speed() -> float:
	if not spinning:
		return IDLE
	var k: float = 1.0 - _t / duration()
	return IDLE + 3.0 * PUSH * k * k / duration()


func _pocket_angle() -> float:
	return float(Roulette.WHEEL.find(number)) * RouletteArt.STEP


## Velocidad con la que llega a las casillas: la misma con la que da el primer salto.
func _touch_speed() -> float:
	var k: float = 1.0 - CONTACT / duration()
	var rotor: float = IDLE + 3.0 * PUSH * k * k / duration()
	return maxf(0.6, float(int(_hops[0]) - int(_hops[1])) * RouletteArt.STEP / HOP_TIMES[0] - rotor)


## Bola: x = ángulo en pantalla, y = radio, z = altura.
func ball_state() -> Vector3:
	if not spinning:
		return Vector3(_angle + _pocket_angle(), RouletteArt.R_POCKET, 0.0)
	if _t < CONTACT:
		var left: float = CONTACT - _t
		var touch: float = _rotor_at(CONTACT) + _pocket_angle() + float(_hops[0]) * RouletteArt.STEP
		var fall: float = clampf((_t / CONTACT - 0.70) / 0.30, 0.0, 1.0)
		# Al bajar tropieza con un tope del cuenco y da un brinco
		var bump: float = maxf(0.0, sin(clampf((fall - 0.45) / 0.55, 0.0, 1.0) * PI)) * 7.0
		return Vector3(touch + left * (_touch_speed() + _pull * left), lerpf(RouletteArt.R_TRACK, TOUCH_RADIUS, fall * fall), bump)
	var at: float = CONTACT
	for i: int in range(_hops.size() - 1):
		if _t < at + HOP_TIMES[i]:
			var x: float = (_t - at) / HOP_TIMES[i]
			var off: float = lerpf(float(_hops[i]), float(_hops[i + 1]), x) * RouletteArt.STEP
			var from_r: float = TOUCH_RADIUS if i == 0 else HOP_RADII[i - 1]
			var to_r: float = RouletteArt.R_POCKET if i == _hops.size() - 2 else HOP_RADII[i]
			return Vector3(_angle + _pocket_angle() + off, lerpf(from_r, to_r, x), HOP_HEIGHTS[i] * 4.0 * x * (1.0 - x))
		at += HOP_TIMES[i]
	return Vector3(_angle + _pocket_angle(), RouletteArt.R_POCKET, 0.0)


## Número de la casilla que hay bajo la bola, leído de su sitio en pantalla.
func number_under_ball() -> int:
	var s: Vector3 = ball_state()
	var p: Vector2 = RouletteArt.project(s.x, s.y) - RouletteArt.CENTER
	var seen: float = atan2((p.y - RouletteArt.sink(s.y)) / RouletteArt.SQUASH, p.x)
	return Roulette.WHEEL[posmod(roundi((seen - _angle) / RouletteArt.STEP), Roulette.POCKETS)]


# --- Dibujo ---------------------------------------------------------------------------

func _draw() -> void:
	if _rotor.visible:
		draw_texture(RouletteArt.texture("bowl"), Vector2.ZERO)


func _draw_top() -> void:
	if not _rotor.visible:
		return
	if glow > 0.0 and number >= 0:
		_draw_pocket(_angle + _pocket_angle(), fposmod(_time, 0.44) < 0.28)
	var fade: float = 1.0 - clampf((_rotor_speed() - 1.4) / 2.6, 0.0, 0.7)
	for i: int in range(Roulette.POCKETS):
		var tex: Texture2D = RouletteArt.tag(str(Roulette.WHEEL[i]))
		var at: Vector2 = RouletteArt.project(_angle + float(i) * RouletteArt.STEP, RouletteArt.R_NUMBERS)
		_top.draw_texture(tex, (at - tex.get_size() * 0.5).round(), Color(1.0, 0.96, 0.86, fade))
	var ball: Vector3 = ball_state()
	var behind: bool = sin(ball.x) < 0.0
	if number >= 0 and behind:
		_draw_ball(ball)
	_draw_turret()
	if number >= 0 and not behind:
		_draw_ball(ball)


func _draw_pocket(mid: float, bright: bool) -> void:
	var pts := PackedVector2Array()
	for corner: Vector2 in [Vector2(-0.5, 79.0), Vector2(0.0, 79.0), Vector2(0.5, 79.0), Vector2(0.5, 46.0), Vector2(0.0, 46.0), Vector2(-0.5, 46.0)]:
		pts.append(RouletteArt.project(mid + corner.x * RouletteArt.STEP, corner.y))
	_top.draw_colored_polygon(pts, Color(1.0, 0.85, 0.35, 0.55 if bright else 0.22))
	pts.append(pts[0])
	_top.draw_polyline(pts, Color("#fff3b8") if bright else Color("#f4d069"), 1.0)


func _draw_ball(s: Vector3) -> void:
	var tex: Texture2D = RouletteArt.ball()
	var half := Vector2(3.5, 3.5)
	if is_rolling() and LightField.quality() > 0: # estela en la pista
		for i: int in range(5, 0, -1):
			var ghost: Vector2 = RouletteArt.project(s.x + float(i) * 0.075 * ball_speed(), s.y)
			_top.draw_rect(Rect2((ghost - Vector2(1.5, 2.5)).round(), Vector2(3.0, 3.0)), Color(0.93, 0.92, 1.0, 0.30 - 0.05 * float(i)))
	var ground: Vector2 = RouletteArt.project(s.x, s.y)
	_top.draw_rect(Rect2((ground + Vector2(-2.0, 1.0)).round(), Vector2(5.0, 2.0)), Color(0.0, 0.0, 0.0, 0.45))
	_top.draw_texture(tex, (ground - half - Vector2(0.0, 1.0 + s.z)).round())


func _draw_turret() -> void:
	var hub: Vector2 = RouletteArt.CENTER + Vector2(0.0, RouletteArt.SINK - 6.0)
	var turret: Texture2D = RouletteArt.texture("turret")
	# Cuatro brazos con pomo: los de atrás, la columna y los de delante
	for front: bool in [false, true]:
		if front:
			_top.draw_texture(turret, (hub + Vector2(-13.0, -24.0)).round())
		for i: int in range(4):
			var dir := Vector2.from_angle(_angle + TAU * float(i) / 4.0)
			if (dir.y >= 0.0) != front:
				continue
			for d: int in range(6, 22, 2):
				var p: Vector2 = (hub + Vector2(dir.x * float(d), dir.y * float(d) * RouletteArt.SQUASH - 5.0)).round()
				_top.draw_rect(Rect2(p - Vector2(1.0, 1.0), Vector2(3.0, 4.0)), RouletteArt.INK)
				_top.draw_rect(Rect2(p - Vector2(1.0, 0.0), Vector2(3.0, 2.0)), RouletteArt.BRASS[1])
			var knob: Vector2 = (hub + Vector2(dir.x * 23.0, dir.y * 23.0 * RouletteArt.SQUASH - 6.0)).round()
			_top.draw_rect(Rect2(knob - Vector2(3.0, 2.0), Vector2(7.0, 5.0)), RouletteArt.INK)
			_top.draw_rect(Rect2(knob - Vector2(2.0, 3.0), Vector2(5.0, 7.0)), RouletteArt.INK)
			_top.draw_rect(Rect2(knob - Vector2(2.0, 2.0), Vector2(5.0, 5.0)), RouletteArt.BRASS[1])
			_top.draw_rect(Rect2(knob - Vector2(1.0, 2.0), Vector2(2.0, 2.0)), RouletteArt.BRASS[3])
	# La punta chisporrotea mientras gira o celebra
	if (spinning or glow > 0.0) and LightField.quality() > 0:
		var tick_no: int = int(_time * 14.0)
		var p: Vector2 = hub + Vector2(0.0, -22.0)
		var side: float = 1.0 if tick_no % 2 == 0 else -1.0
		for i: int in range(6):
			var next: Vector2 = p + Vector2(side * float(2 + (tick_no * 7 + i * 5) % 3), float((tick_no * 5 + i * 3) % 5) - 2.5)
			_top.draw_line(p.round(), next.round(), Color(RouletteArt.CYAN, 0.9 - 0.12 * float(i)), 1.0)
			p = next
