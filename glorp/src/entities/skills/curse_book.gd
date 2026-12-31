class_name CurseBook
extends RefCounted
## Maldiciones del Brujo. Cada una cambia la pelea a su manera y todas caben a la vez en el mismo
## enemigo; repetir una la renueva, nunca la suma. El estado vive en StatusEffects.curses.
## Estigma Voraz sigue siendo un daño en el tiempo ("agony"), pero cuenta como maldición.

## power: tope de fuerza, también para lo que llegue por la red. time: tope de segundos.
## foes: enemigos que pueden llevarla a la vez. boss: parte que sufre un jefe.
const TABLE: Dictionary = {
	"entropy": {"power": 0.22, "time": 12.0, "foes": 10, "boss": 0.5}, # pega más flojo
	"seam": {"power": 0.10, "time": 14.0, "foes": 6, "boss": 0.5},     # recibe más de todos
	"eye": {"power": 0.18, "time": 12.0, "foes": 6, "boss": 0.5},      # va lento y falla
	"tithe": {"power": 0.010, "time": 12.0, "foes": 3, "boss": 0.5},   # cura a quien le pega
	"debt": {"power": 0.0, "time": 12.0, "foes": 6, "boss": 1.0},      # Pagaré: la deuda la lleva DebtMark
}
## Fuerza por rango.
const ENTROPY: Array[float] = [0.14, 0.18, 0.22]
const SEAM: Array[float] = [0.06, 0.08, 0.10]
const EYE: Array[float] = [0.10, 0.14, 0.18]
const TITHE: Array[float] = [0.006, 0.008, 0.010]
const ENTROPY_TIME: float = 8.0
const SEAM_TIME: float = 8.0
const EYE_TIME: float = 4.0
const TITHE_TIME: float = 10.0
## Enemigos por lanzamiento.
const ENTROPY_FOES: int = 8
const SEAM_FOES: int = 4
const SEAM_RADIUS: float = 44.0
## Maestrías: segundos de más por cada otra maldición, salto del mal de ojo y maná del diezmo.
const SEAM_EXTRA: float = 1.5
const SEAM_EXTRA_MAX: float = 6.0
const EYE_JUMP: float = 60.0
const TITHE_MANA: float = 0.01
## El diezmo se cobra como mucho cada tanto, y además pasa por el tope de curación del jugador.
const TITHE_EVERY: float = 0.5
## Cada cuánto decide el mal de ojo si el enemigo va a fallar.
const FUMBLE_EVERY: float = 0.5
## Miseria Compuesta: males que cuentan y tope de lo que suman ella y la Costura juntas.
const MAX_ILLS: int = 6
const MISERY: Array[float] = [0.01, 0.02, 0.03]
const MAX_OPEN: float = 0.30

const MARKS: Dictionary = {"agony": "curse_agony", "entropy": "curse_entropy", "seam": "curse_seam", "eye": "curse_eye", "tithe": "curse_tithe"}
const MARK_STEP: float = 10.0


static func fits(id: Variant, power: Variant, time: Variant) -> bool:
	return id is String and TABLE.has(id) and (power is float or power is int) and (time is float or time is int) and is_finite(power) and is_finite(time)


## ¿Cabe otro maldito de este tipo? Renovar siempre se puede.
static func has_room(id: String, status: StatusEffects, bearer: Node2D) -> bool:
	if status.has_curse(id) or bearer == null or not bearer.is_inside_tree():
		return true
	var n: int = 0
	for foe: Node in bearer.get_tree().get_nodes_in_group("enemies"):
		var other: StatusEffects = foe.get("status") as StatusEffects
		if foe != bearer and other != null and other.has_curse(id):
			n += 1
	return n < int(TABLE[id]["foes"])


## Maldice a los más cercanos al centro, hasta `most`. Devuelve los alcanzados.
static func spread(id: String, power: float, time: float, foes: Array[Node2D], center: Vector2, most: int) -> Array[Node2D]:
	foes.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
	var out: Array[Node2D] = []
	for foe: Node2D in foes:
		if out.size() >= most:
			break
		var status: StatusEffects = foe.get("status") as StatusEffects
		if status != null and SkillContext.is_alive(foe) and status.apply_curse(id, power, time):
			out.append(foe)
	return out


## El Estigma salta y arrastra las demás maldiciones con el tiempo que les quedaba.
static func hand_down(from: StatusEffects, to: StatusEffects) -> void:
	for id: String in from.curses:
		if id != "debt":
			to.apply_curse(id, float(from.curses[id]["power"]), float(from.curses[id]["time"]))


## Mal de Ojo: lo echa cada golpe directo del Brujo.
static func evil_eye(player: Player, enemy: Node2D) -> void:
	var rank: int = GameState.get_tag_rank("evil_eye")
	if rank <= 0:
		return
	var status: StatusEffects = enemy.get("status") as StatusEffects
	if status.curse_time("eye") < EYE_TIME - 1.0:
		_look(player, enemy, status, rank)
	if not GameState.is_mastered("warlock_eye"):
		return
	var next: Node2D = null
	for foe: Node2D in SkillContext.enemies_in(enemy.get_tree(), enemy.global_position, EYE_JUMP):
		if foe != enemy and not (foe.get("status") as StatusEffects).has_curse("eye"):
			if next == null or foe.global_position.distance_squared_to(enemy.global_position) < next.global_position.distance_squared_to(enemy.global_position):
				next = foe
	if next != null:
		_look(player, next, next.get("status") as StatusEffects, rank)


static func _look(player: Player, foe: Node2D, status: StatusEffects, rank: int) -> void:
	var fresh: bool = not status.has_curse("eye")
	if status.apply_curse("eye", EYE[mini(rank, 3) - 1], EYE_TIME) and fresh:
		VfxArcane.play(player, "eye_open", foe.global_position, {"follow": foe})


## Marcas sobre la barra de vida, una por maldición y siempre en el mismo orden. Parpadean al acabar.
static func draw_marks(ci: CanvasItem, status: StatusEffects, y: float) -> void:
	var shown: Array[String] = []
	for id: String in MARKS:
		if status.has_curse(id) or status.has_dot(id):
			shown.append(id)
	for i: int in range(shown.size()):
		var left: float = status.curse_time(shown[i]) if shown[i] != "agony" else float(status.dots["agony"]["time"])
		var x: float = (float(i) - float(shown.size() - 1) * 0.5) * MARK_STEP
		var dim: bool = left < 1.5 and fposmod(left, 0.4) < 0.2
		ArcaneInk.stamp(ci, str(MARKS[shown[i]]), Vector2(x, y), 0.0, Color(1.0, 1.0, 1.0, 0.35 if dim else 1.0))
