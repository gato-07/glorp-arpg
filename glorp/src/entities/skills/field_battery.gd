class_name FieldBattery
extends SkillEntity
## Batería Glórpica de Campo: alimenta por cable los aparatos del Ingeniero que tenga cerca.
## Torretas y drones preguntan por rate_for(); minas y vallas, por is_fed().
## A su lado, el Ingeniero y sus compañeros corren más (haste_at).
## Con maestría los cables electrocutan a quien los cruza.

const GROUP: String = "field_batteries"
## Todas las que se ven aquí, también las de los compañeros.
const HASTE_GROUP: String = "haste_batteries"
const RANGE: float = 110.0
const SCAN: float = 0.2
const MINE_BOOST: float = 1.25
const FENCE_STRETCH: float = 1.5
const FENCE_BOOST: float = 1.3
const FENCE_ARC_EVERY: float = 0.6
const FENCE_ARC_RANGE: float = 70.0
const FENCE_ARCS: int = 3
const WIRE_EVERY: float = 0.5
const WIRE_TOUCH: float = 9.0

var boost: float = 0.25
var haste: float = 0.12
var damage: float = 8.0
var mastered: bool = false
## Aparatos conectados, para dibujar y para la red: x, y del mundo por cada uno.
var net_fed: PackedFloat32Array = PackedFloat32Array()

var _scan: float = 0.0
var _next_hit: Dictionary = {}


func _enter_tree() -> void:
	add_to_group(HASTE_GROUP)


func _start() -> void:
	add_to_group(GROUP)
	UnderPaint.attach(self)


## La batería propia que alcanza ese punto, o null.
static func feeding(tree: SceneTree, at: Vector2) -> FieldBattery:
	for n: Node in tree.get_nodes_in_group(GROUP):
		if not n.is_queued_for_deletion() and (n as Node2D).global_position.distance_to(at) <= RANGE:
			return n as FieldBattery
	return null


static func is_fed(tree: SceneTree, at: Vector2) -> bool:
	return feeding(tree, at) != null


## Multiplicador del ritmo de disparo de un aparato en ese punto.
static func rate_for(tree: SceneTree, at: Vector2) -> float:
	var b: FieldBattery = feeding(tree, at)
	return 1.0 if b == null else 1.0 + b.boost


## Velocidad de más al andar en ese punto. Entre varias cuenta solo la mejor.
static func haste_at(tree: SceneTree, at: Vector2) -> float:
	var best: float = 0.0
	for n: Node in tree.get_nodes_in_group(HASTE_GROUP):
		if not n.is_queued_for_deletion() and (n as Node2D).global_position.distance_to(at) <= RANGE:
			best = maxf(best, (n as FieldBattery).haste)
	return best


func _step(delta: float) -> void:
	if elapsed < 0.25:
		return
	_scan -= delta
	if _scan <= 0.0:
		_scan = SCAN
		_plug()
	if mastered:
		_shock_wires()


func _plug() -> void:
	var before: int = net_fed.size()
	var fed := PackedFloat32Array()
	for g: String in PlayerPassives.HIVE_GROUPS:
		for n: Node in get_tree().get_nodes_in_group(g):
			var d: Node2D = n as Node2D
			if not d.is_queued_for_deletion() and d.global_position.distance_to(global_position) <= RANGE:
				fed.append_array([d.global_position.x, d.global_position.y])
	net_fed = fed
	if fed.size() > before:
		SoundManager.play_sfx("sk_battery_plug", 0.10, -8.0)
		VfxForge.play("spark", Vector2(fed[-2], fed[-1]) + Vector2(0.0, -6.0), {"ramp": "gold", "radius": 12.0, "amount": 8})


func _shock_wires() -> void:
	for i: int in range(0, net_fed.size() - 1, 2):
		var to := Vector2(net_fed[i], net_fed[i + 1])
		for enemy: Node2D in enemies_around((to + global_position) * 0.5, to.distance_to(global_position) * 0.5 + WIRE_TOUCH):
			var id: int = enemy.get_instance_id()
			var c: Vector2 = Geometry2D.get_closest_point_to_segment(enemy.global_position, global_position, to)
			if float(_next_hit.get(id, 0.0)) > elapsed or c.distance_to(enemy.global_position) > WIRE_TOUCH + SkillContext.PAD:
				continue
			_next_hit[id] = elapsed + WIRE_EVERY
			VfxForge.play("spark", enemy.global_position + Vector2(0.0, -7.0), {"ramp": "tesla", "radius": 11.0, "amount": 6, "life": 0.24})
			strike(enemy, damage, GameEnums.DamageType.BIZARRE_TECH)


func _finish() -> void:
	VfxForge.play("gears", global_position, {"radius": 20.0, "amount": 6, "life": 0.6})
	VfxForge.play("spark", global_position + Vector2(0.0, -12.0), {"ramp": "tesla", "radius": 16.0, "amount": 9})


func draw_under(ci: CanvasItem) -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	VfxForge.ring(ci, Vector2.ZERO, RANGE, 1.0, Color("#42f5e6", 0.35), 2, frame / 3, ArcaneInk.SQ)
	# Chispas en los pies de quien corre con ella
	for g: String in ["player", "remote_players"]:
		for n: Node in get_tree().get_nodes_in_group(g):
			var at: Vector2 = (n as Node2D).global_position - global_position
			if at.length() <= RANGE:
				VfxForge.ring(ci, at + Vector2(0.0, 1.0), 9.0, 2.0, Color("#42f5e6", 0.8), 3, frame / 2)
	for i: int in range(0, net_fed.size() - 1, 2):
		_wire(ci, Vector2(net_fed[i], net_fed[i + 1]) - global_position, frame, i)


## Cable tendido por el suelo con pulsos de luz que van hacia el aparato.
func _wire(ci: CanvasItem, to: Vector2, frame: int, salt: int) -> void:
	var n: int = maxi(3, int(to.length() / 4.0))
	var bow: Vector2 = to.orthogonal().normalized() * (9.0 if salt % 4 == 0 else -9.0)
	var prev := Vector2.ZERO
	for i: int in range(1, n + 1):
		var u: float = float(i) / float(n)
		var p: Vector2 = to * u + bow * sin(u * PI)
		VfxForge.line(ci, prev, p, 4.0, VfxForge.INK)
		VfxForge.line(ci, prev, p, 2.0, Color("#8a5f24") if i % 4 < 2 else Color("#5a4326"))
		if posmod(i - frame, 7) == 0:
			VfxForge.px(ci, p - Vector2(2.0, 2.0), 4.0, 4.0, Color("#42f5e6"))
			VfxForge.px(ci, p - Vector2.ONE, 2.0, 2.0, Color("#e2fffb"))
		prev = p
	if mastered:
		VfxForge.bolt(ci, Vector2(0.0, -2.0), to + Vector2(0.0, -2.0), VfxForge.RAMPS["tesla"], frame / 2 + salt, 2.0, 0.75)
	VfxForge.ring(ci, to, 13.0, 2.0, Color("#ffd25a", 0.9), 2, frame / 2)


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	var drop: float = -roundf(40.0 * (1.0 - clampf(elapsed / 0.16, 0.0, 1.0)))
	var blink: bool = life - elapsed < 1.5 and frame % 4 < 2
	VfxForge.shadow(self, Vector2.ZERO, 10.0)
	var p := Vector2(0.0, drop)
	# Cuba de cobre con tres celdas, bornes y bobina
	VfxForge.px(self, p + Vector2(-10.0, -17.0), 20.0, 18.0, VfxForge.INK)
	VfxForge.px(self, p + Vector2(-9.0, -16.0), 18.0, 16.0, Color("#8a5f24"))
	VfxForge.px(self, p + Vector2(-9.0, -16.0), 18.0, 2.0, Color("#ffd25a"))
	VfxForge.px(self, p + Vector2(-9.0, -2.0), 18.0, 2.0, Color("#5a3a1a"))
	var left: float = clampf(1.0 - elapsed / maxf(0.1, life), 0.0, 1.0)
	for i: int in range(3):
		var x: float = -7.0 + 5.0 * float(i)
		VfxForge.px(self, p + Vector2(x, -13.0), 4.0, 10.0, Color("#14303a"))
		var fill: float = roundf(10.0 * clampf(left * 3.0 - float(i), 0.0, 1.0))
		if fill > 0.0 and not blink:
			VfxForge.px(self, p + Vector2(x, -3.0 - fill), 4.0, fill, Color("#42f5e6"))
			VfxForge.px(self, p + Vector2(x, -3.0 - fill), 1.0, fill, Color("#e2fffb"))
	for s: float in [-1.0, 1.0]:
		VfxForge.px(self, p + Vector2(s * 6.0 - 2.0, -23.0), 4.0, 7.0, VfxForge.INK)
		VfxForge.px(self, p + Vector2(s * 6.0 - 1.0, -22.0), 2.0, 6.0, Color("#d5dde8"))
		VfxForge.px(self, p + Vector2(s * 6.0 - 2.0, -25.0), 4.0, 3.0, Color("#e8452e") if s < 0.0 else Color("#42f5e6"))
	if elapsed > 0.2 and frame % 3 != 0:
		VfxForge.bolt(self, p + Vector2(-6.0, -25.0), p + Vector2(6.0, -25.0), VfxForge.RAMPS["tesla"], frame, 2.0)
	if not net_fed.is_empty() and frame % 9 < 2:
		VfxForge.star(self, p + Vector2(0.0, -26.0), 7.0, VfxForge.RAMPS["gold" if mastered else "tesla"], false)
