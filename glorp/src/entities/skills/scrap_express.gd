class_name ScrapExpress
extends SkillEntity
## Expreso Errante: tiende una vía, la recorre arrollando a cada enemigo una vez y revienta
## al llegar. Quien la lanza viaja en el primer vagón y salta al final de la vía. Con maestría vuelve
## marcha atrás, ya sin él, con la mitad de daño.

const LAY: float = 0.34
const SPEED: float = 330.0
const TOUCH: float = 19.0
const BLAST_RADIUS: float = 50.0
const BLAST_SHARE: float = 0.60
const CAR_GAP: float = 25.0
const FADE: float = 0.45
## Altura del asiento y lo que tarda en subirse antes de que arranque.
const SEAT: float = 16.0
const HOP: float = 0.20
## La vía empieza este trecho por delante de quien la lanza.
const LEAD: float = 12.0

var dir: Vector2 = Vector2.RIGHT
var length: float = 280.0
var damage: float = 50.0
var mastered: bool = false
## Su dueño va montado.
var rider: bool = false

var _hit: Dictionary = {}
var _blown: bool = false
var _puff: float = 0.0
## Fantasma: lo que se corrige la máquina para ir justo debajo de su pasajero.
var _lag: float = 0.0


func _start() -> void:
	life = LAY + travel() * (2.0 if mastered else 1.0) + FADE
	UnderPaint.attach(self)
	var player: Player = player_node()
	if player != null:
		player.board(self)
		rider = true


func _exit_tree() -> void:
	var player: Player = player_node() if ghost_of == 0 else null
	if player != null and player.is_aboard(self):
		player.leave_ride()


## El faro va con la máquina y alumbra por delante de ella.
func light_shape() -> Array:
	return [dir * head(), dir * (-46.0 if _backing() else 46.0), 1.0 if _running() else 0.0]


func travel() -> float:
	return length / SPEED


## Distancia de la máquina al origen de la vía.
func head() -> float:
	var t: float = elapsed - LAY
	if t <= travel():
		return clampf(t * SPEED + _lag, 0.0, length)
	return maxf(0.0, length - (t - travel()) * SPEED) if mastered else length


func _backing() -> bool:
	return mastered and elapsed > LAY + travel()


func _running() -> bool:
	return elapsed >= LAY and elapsed < life - FADE


## Altura del pasajero: salta al vagón y luego traquetea con él.
func _seat() -> float:
	var k: float = clampf((elapsed - LAY + HOP) / HOP, 0.0, 1.0)
	return roundf(SEAT * k + sin(k * PI) * 9.0) + (_jolt(1) if k >= 1.0 else 0.0)


func _jolt(car: int) -> float:
	return 1.0 if (int(elapsed * 20.0) + car) % 3 == 0 else 0.0


## Lleva al pasajero en el primer vagón. Al llegar salta por encima de la máquina, que revienta detrás.
func _carry() -> void:
	var player: Player = player_node()
	rider = player != null and player.is_aboard(self)
	if not rider:
		return
	if elapsed >= LAY + travel():
		rider = false
		player.force_move(player.footing(global_position + dir * length), 0.22, 12.0, Callable())
		return
	player.ride_along(global_position + dir * maxf(-LEAD, head() - CAR_GAP), _seat(), elapsed >= LAY)


func _step(delta: float) -> void:
	_carry()
	if not _running():
		if not mastered and not _blown and elapsed >= LAY:
			_blast()
		return
	if _backing() and not _blown:
		_blast()
		_hit.clear()
	var at: Vector2 = global_position + dir * head()
	Scenery.line(at, at - dir * CAR_GAP, TOUCH)
	for enemy: Node2D in enemies_around(at - dir * CAR_GAP * 0.5, TOUCH + CAR_GAP * 0.5):
		var id: int = enemy.get_instance_id()
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.global_position, at, at - dir * CAR_GAP)
		if _hit.has(id) or c.distance_to(enemy.global_position) > TOUCH + (SkillContext.BOSS_PAD if enemy.is_in_group("boss") else 0.0):
			continue
		_hit[id] = true
		var side: Vector2 = dir.orthogonal() * (1.0 if (enemy.global_position - at).dot(dir.orthogonal()) >= 0.0 else -1.0)
		if enemy.has_method("apply_knockback"): # a un jefe no se le empuja
			enemy.call("apply_knockback", (side + dir * 0.7).normalized() * 230.0)
		VfxForge.play("gears", enemy.global_position, {"radius": 22.0, "amount": 5, "life": 0.5, "gold": mastered})
		VfxForge.play("spark", enemy.global_position + Vector2(0.0, -8.0), {"ramp": "forge", "radius": 15.0, "amount": 8})
		SoundManager.play_sfx("sk_express_hit", 0.12, -6.0)
		shake(2.6)
		strike_direct(enemy, damage * (0.5 if _backing() else 1.0), GameEnums.DamageType.BIZARRE_TECH)
	_puff -= delta
	if _puff <= 0.0:
		_puff = 0.07
		VfxForge.play("smoke", at + Vector2(0.0, -26.0), {"ramp": "smoke", "radius": 8.0, "amount": 1 if rider else 2, "life": 0.3 if rider else 0.55}) # que no tape al pasajero


func _blast() -> void:
	_blown = true
	var at: Vector2 = global_position + dir * length
	Scenery.area(at, BLAST_RADIUS)
	for enemy: Node2D in enemies_around(at, BLAST_RADIUS):
		if enemy.has_method("apply_knockback"): # a un jefe no se le empuja
			enemy.call("apply_knockback", (enemy.global_position - at).normalized() * 150.0)
		strike(enemy, damage * BLAST_SHARE, GameEnums.DamageType.BIZARRE_TECH)
	VfxForge.play("scorch", at, {"ramp": "forge", "radius": BLAST_RADIUS * 0.7, "life": 1.8, "ground": true})
	VfxForge.play("shock", at, {"ramp": "tesla", "radius": BLAST_RADIUS, "life": 0.34, "ground": true, "gold": true})
	VfxForge.play("blast", at + Vector2(0.0, -8.0), {"ramp": "forge", "radius": BLAST_RADIUS * 0.8, "amount": 10, "life": 0.55})
	VfxForge.play("gears", at, {"radius": BLAST_RADIUS, "amount": 12, "life": 0.8, "gold": true})
	SoundManager.play_sfx("sk_express_blast", 0.04, -3.5)
	shake(6.0)
	LightField.flash(self, at, 150.0, Color("#ff9f43"), 0.4)


## El pasajero llega por otro mensaje que el reloj del tren: manda su posición.
func _process(delta: float) -> void:
	if ghost_of == 0:
		return
	var mate: RemotePlayer = owner_node() as RemotePlayer
	if not rider or mate == null or elapsed > LAY + travel():
		_lag = move_toward(_lag, 0.0, 90.0 * delta)
		return
	mate.lift = _seat()
	var at: float = (mate.global_position - global_position).dot(dir) + CAR_GAP
	_lag = clampf(at, 0.0, length) - clampf((elapsed - LAY) * SPEED, 0.0, length)
	queue_redraw()


func _ghost_step(_delta: float) -> void:
	if not _blown and elapsed >= LAY + travel():
		_blown = true
		LightField.flash(self, global_position + dir * length, 150.0, Color("#ff9f43"), 0.4)


func draw_under(ci: CanvasItem) -> void:
	var laid: float = length * clampf(elapsed / LAY, 0.0, 1.0)
	var fade: float = clampf((life - elapsed) / FADE, 0.0, 1.0)
	# Traviesas y dos raíles; al rojo por donde acaba de pasar el tren
	var side: Vector2 = Vector2(-dir.y, dir.x * 0.75) * 7.0
	for i: int in range(int(laid / 11.0) + 1):
		var p: Vector2 = dir * (float(i) * 11.0)
		if VfxForge.rnd(7, i) > fade * 1.2:
			continue
		VfxForge.line(ci, p - side * 1.45, p + side * 1.45, 4.0, VfxForge.INK)
		VfxForge.line(ci, p - side * 1.35, p + side * 1.35, 2.0, Color("#6b4a30"))
	for s: float in [-1.0, 1.0]:
		VfxForge.line(ci, side * s + Vector2(0.0, 1.0), side * s + dir * laid + Vector2(0.0, 1.0), 3.0, Color(VfxForge.INK, fade))
		VfxForge.line(ci, side * s, side * s + dir * laid, 2.0, Color("#8592a6", fade))
		var h: float = head()
		if _running():
			var back: float = clampf(h + (60.0 if _backing() else -60.0), 0.0, length)
			VfxForge.line(ci, side * s + dir * back, side * s + dir * h, 2.0, Color("#ff9f43"))
	if elapsed < LAY:
		VfxForge.star(ci, dir * laid, 6.0, VfxForge.RAMPS["tesla"])


func _draw() -> void:
	if elapsed < LAY or (elapsed >= life - FADE and not mastered):
		return
	var alpha: float = clampf((life - elapsed) / FADE, 0.0, 1.0)
	if alpha < 1.0 and int(elapsed * 30.0) % 2 == 0:
		return
	var cars: Array[Vector2] = []
	for i: int in range(3):
		cars.append(dir * (head() - CAR_GAP * float(i)))
	var order: Array = [0, 1, 2] if dir.y < 0.0 else [2, 1, 0]
	for i: int in order:
		if head() - CAR_GAP * float(i) > -LEAD - 1.0:
			_car(cars[i].round(), i)


## Vagón i: 0 = la máquina. Caja en 3/4 cuya anchura depende de hacia dónde mira.
func _car(p: Vector2, i: int) -> void:
	var frame: int = int(elapsed * 20.0)
	var flat_x: float = absf(dir.x)
	var w: float = roundf(lerpf(16.0, 24.0, flat_x))
	var tall: float = 15.0 if i == 0 else 11.0
	var jolt: float = _jolt(i)
	VfxForge.shadow(self, p, w * 0.6)
	# Ruedas
	for k: int in range(3 if flat_x > 0.5 else 2):
		var x: float = lerpf(-w * 0.5 + 3.0, w * 0.5 - 3.0, float(k) / (2.0 if flat_x > 0.5 else 1.0))
		VfxForge.px(self, p + Vector2(x - 3.0, -5.0), 6.0, 6.0, VfxForge.INK)
		VfxForge.px(self, p + Vector2(x - 2.0, -4.0), 4.0, 4.0, Color("#8592a6"))
		VfxForge.px(self, p + Vector2(x - (1.0 if (frame + k) % 2 == 0 else 0.0), -3.0), 1.0, 2.0, Color("#3a4152"))
	var top: Vector2 = p + Vector2(-w * 0.5, -tall - 4.0 - jolt)
	VfxForge.px(self, top - Vector2(1.0, 1.0), w + 2.0, tall + 2.0, VfxForge.INK)
	var body: Color = [Color("#b4542a"), Color("#5a6478"), Color("#7a5a38")][i]
	VfxForge.px(self, top, w, tall, body)
	VfxForge.px(self, top, w, 3.0, body.lightened(0.35)) # techo
	VfxForge.px(self, top + Vector2(0.0, tall - 3.0), w, 3.0, body.darkened(0.35))
	for k: int in range(int(w / 5.0)): # remaches
		VfxForge.px(self, top + Vector2(2.0 + 5.0 * float(k), 5.0), 1.0, 1.0, Color("#ffd25a"))
	if i > 0:
		# Montón de chatarra
		for k: int in range(4):
			VfxForge.stamp(self, top + Vector2(3.0 + (w - 6.0) * float(k) / 3.0, -1.0 - 2.0 * float(k % 2)), "gear0" if k % 2 == 0 else "nut", "gold" if (k + i) % 3 == 0 else "steel")
		return
	var ahead: float = (1.0 if dir.x >= 0.0 else -1.0) * flat_x
	# Chimenea, cabina encendida y faro
	var stack: Vector2 = p + Vector2(roundf(ahead * w * 0.28), -tall - 4.0 - jolt)
	VfxForge.px(self, stack + Vector2(-4.0, -9.0), 8.0, 10.0, VfxForge.INK)
	VfxForge.px(self, stack + Vector2(-2.0, -7.0), 4.0, 8.0, Color("#3a4152"))
	VfxForge.px(self, stack + Vector2(-3.0, -8.0), 6.0, 2.0, Color("#ffd25a"))
	VfxForge.px(self, p + Vector2(roundf(-ahead * w * 0.28) - 3.0, -tall - jolt), 6.0, 5.0, Color("#fff0b8") if frame % 4 < 3 else Color("#ff9f43"))
	var front: Vector2 = p + Vector2(roundf(ahead * w * 0.5), -9.0 - jolt + 5.0 * maxf(0.0, dir.y))
	if dir.y > -0.7:
		VfxForge.star(self, front, 5.0 if frame % 2 == 0 else 6.0, VfxForge.RAMPS["gold"], false)
		# Quitapiedras
		for k: int in range(3):
			VfxForge.line(self, front + Vector2(0.0, 3.0 + 2.0 * float(k)), front + Vector2(ahead * (3.0 + 2.0 * float(k)), 4.0 + 2.0 * float(k)), 2.0, Color("#d5dde8"))
