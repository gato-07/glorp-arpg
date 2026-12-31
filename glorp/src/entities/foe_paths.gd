class_name FoePaths
extends RefCounted
## Rodeos de los enemigos: una rejilla por zona, compartida, y un camino corto por enemigo que solo
## se pide cuando la línea recta no vale. Sin zona (pruebas sueltas) todo está despejado.

const TILE: float = 16.0
## Distancia a la que se da por pisado un punto del camino.
const NEAR: float = 9.0
## El destino tiene que moverse esto para volver a pedir camino.
const DRIFT: float = 24.0
## Más lejos que esto del punto siguiente es que un empujón o un salto lo sacó del camino.
const LOST: float = 34.0
const RETRY: float = 0.6
## Sin salida, buscar otra vez cuesta más: la rejilla se recorre entera.
const RETRY_BLOCKED: float = 1.6
const LINE_STEP: float = 6.0
## Los cuerpos anchos (jefes y guardianes) pasan así de apartados de muros y esquinas.
const BERTH: float = 8.0

static var _grid: AStarGrid2D = null
static var _grid_zone: WeakRef = null
static var _paid_frame: int = -1

## El camino acaba en el destino, y no en lo más cerca que se puede llegar.
var complete: bool = true
var wide: bool = false

var _points := PackedVector2Array()
var _next: int = 0
var _goal: Vector2 = Vector2.INF
var _wait: float = 0.0


static func zone_of(tree: SceneTree) -> ZoneData:
	var wr: Node = tree.get_first_node_in_group("world_root")
	return wr.call("get_current_zone") as ZoneData if wr != null and wr.has_method("get_current_zone") else null


## Deja lista la rejilla de la zona. Por tramos de fila: casilla a casilla tarda cinco veces más.
static func prepare(z: ZoneData) -> void:
	if _grid != null and _grid_zone != null and _grid_zone.get_ref() == z:
		return
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, z.width, z.height)
	g.cell_size = Vector2(TILE, TILE)
	g.offset = Vector2(TILE, TILE) * 0.5
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	g.fill_solid_region(g.region)
	for y: int in range(z.height):
		var from: int = -1
		for x: int in range(z.width + 1):
			var open: bool = x < z.width and z.is_walkable(x, y)
			if open and from < 0:
				from = x
			elif not open and from >= 0:
				g.fill_solid_region(Rect2i(from, y, x - from, 1), false)
				from = -1
	_grid = g
	_grid_zone = weakref(z)


## ¿Hay línea recta de a hasta b? flying: como los proyectiles, que pasan sobre el agua y los fosos.
static func clear(z: ZoneData, a: Vector2, b: Vector2, flying: bool) -> bool:
	if z == null:
		return true
	var steps: int = maxi(1, ceili(a.distance_to(b) / LINE_STEP))
	var last := Vector2i(-9999, -9999)
	for i: int in range(1, steps + 1):
		var t: Vector2i = z.world_to_tile(a.lerp(b, float(i) / float(steps)))
		if t == last:
			continue
		last = t
		if not (z.is_walkable(t.x, t.y) or (flying and z.get_tile(t.x, t.y) == ZoneData.TileType.GAP)):
			return false
	return true


## Hacia dónde andar para llegar a goal; cero si ya está o no puede acercarse más.
func toward(z: ZoneData, from: Vector2, goal: Vector2, delta: float) -> Vector2:
	if z == null:
		return from.direction_to(goal) if from.distance_to(goal) > NEAR else Vector2.ZERO
	_wait -= delta
	if _wait <= 0.0 and (arrived() or _goal.distance_to(goal) > DRIFT or from.distance_to(_points[_next]) > LOST) and from.distance_to(goal) > NEAR:
		if not _find(z, from, goal) and arrived():
			return from.direction_to(goal)
	while _next < _points.size() and from.distance_to(_points[_next]) < NEAR:
		_next += 1
	return Vector2.ZERO if arrived() else from.direction_to(_points[_next])


func arrived() -> bool:
	return _next >= _points.size()


func drop() -> void:
	_points.clear()
	_next = 0
	_goal = Vector2.INF
	_wait = 0.0
	complete = true


# Como mucho un camino por fotograma entre todos: el resto sigue con el que tenía y espera su turno.
func _find(z: ZoneData, from: Vector2, goal: Vector2) -> bool:
	var frame: int = Engine.get_physics_frames()
	if frame == _paid_frame and Engine.is_in_physics_frame():
		return false
	_paid_frame = frame
	prepare(z)
	var a: Vector2i = z.world_to_tile(from)
	var b: Vector2i = z.world_to_tile(goal)
	_goal = goal
	_next = 0
	_points.clear()
	complete = false
	if z.is_in_bounds(a.x, a.y) and z.is_in_bounds(b.x, b.y):
		_points = _grid.get_point_path(a, b, true)
		complete = not _points.is_empty() and z.world_to_tile(_points[-1]) == b
		if _points.size() > 1:
			_next = 1 # la primera es la casilla que ya pisa
		if wide:
			for i: int in range(_next, _points.size()):
				_points[i] += _berth(z, z.world_to_tile(_points[i]))
	_wait = (RETRY if complete else RETRY_BLOCKED) + randf() * 0.3
	return true


static func _berth(z: ZoneData, t: Vector2i) -> Vector2:
	var off := Vector2.ZERO
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not z.is_walkable(t.x + d.x, t.y + d.y):
			off -= Vector2(d)
	if off == Vector2.ZERO:
		for d: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
			if not z.is_walkable(t.x + d.x, t.y + d.y):
				off -= Vector2(d)
	return off.limit_length(1.0) * BERTH
