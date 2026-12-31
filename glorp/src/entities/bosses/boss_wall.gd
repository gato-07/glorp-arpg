class_name BossWall
extends StaticBody2D
## Muro que un jefe levanta en plena pelea: cristal (rebota los disparos de vidrio) o estantería.
## Corta el paso solo al jugador. Lo crea y lo quita HazardLayer en cada equipo a partir del mismo
## peligro, así que no viaja por la red. Se dibuja a trozos para que el orden de profundidad sea
## correcto con cualquier inclinación.

const THICK: float = 5.0
const RISE: float = 0.22
const FALL: float = 0.40
## Separación entre trozos según el tipo.
const KINDS: Dictionary = {"glass": 10.0, "shelf": 15.0}

var from: Vector2 = Vector2.ZERO
var to: Vector2 = Vector2.ZERO
var kind: String = "glass"

var _age: float = 0.0
var _fall: float = -1.0
var _spark: float = 0.0
var _pieces: Array[Piece] = []


class Piece extends Node2D:
	var tex: Texture2D = null
	var shown: float = 0.0
	var flip: bool = false
	var hot: float = 0.0

	func _draw() -> void:
		var sz: Vector2 = tex.get_size()
		var rows: float = roundf((sz.y - 2.0) * shown)
		if rows < 1.0:
			return
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, sz.x * 0.5, Color(0.0, 0.0, 0.0, 0.34 * shown))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
		draw_texture_rect_region(tex, Rect2(Vector2(-roundf(sz.x * 0.5), 3.0 - rows), Vector2(sz.x, rows)), Rect2(0.0, 0.0, sz.x, rows), Color.WHITE.lerp(Color(2.0, 2.0, 2.0), hot))


static func raise(parent: Node, h: Dictionary) -> BossWall:
	var w := BossWall.new()
	w.kind = str(h["solid"]) if KINDS.has(str(h["solid"])) else "glass"
	w.from = h["pos"] as Vector2
	w.to = w.from + Vector2.from_angle(float(h["dir"])) * clampf(float(h["len"]), 8.0, 200.0)
	parent.add_child(w)
	return w


func _ready() -> void:
	add_to_group("boss_walls")
	collision_layer = BreakableField.LAYER
	collision_mask = 0
	y_sort_enabled = true
	var along: Vector2 = to - from
	var box := RectangleShape2D.new()
	box.size = Vector2(along.length(), THICK * 2.0)
	var shape := CollisionShape2D.new()
	shape.shape = box
	shape.position = (from + to) * 0.5
	shape.rotation = along.angle()
	add_child(shape)
	var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames("boss_wall_" + kind, "idle")
	var n: int = maxi(2, roundi(along.length() / float(KINDS[kind])))
	for i: int in range(n):
		var p := Piece.new()
		p.position = (from + along * ((float(i) + 0.5) / float(n))).round()
		p.tex = frames[(i * 2 + int(absf(from.x))) % frames.size()]
		p.flip = i % 2 == 1 and kind == "glass"
		add_child(p)
		_pieces.append(p)
	_shove()


# Quien estaba justo encima queda al lado, nunca dentro.
func _shove() -> void:
	var player: Node2D = Targets.local(get_tree())
	if player == null or not player.has_method("last_walkable_between"):
		return
	var near: Vector2 = Geometry2D.get_closest_point_to_segment(player.global_position, from, to)
	var gap: float = THICK + 7.5
	if player.global_position.distance_to(near) >= gap:
		return
	var side: Vector2 = (to - from).normalized().orthogonal()
	if side.dot(player.global_position - near) < 0.0:
		side = -side
	for s: Vector2 in [side, -side]:
		var want: Vector2 = near + s * gap
		var got: Vector2 = player.call("last_walkable_between", near, want)
		if got.distance_to(want) < 3.0:
			player.global_position = got
			return


## Empieza a caer: deja de cortar el paso en el acto.
func lower() -> void:
	if _fall >= 0.0:
		return
	_fall = 0.0
	remove_from_group("boss_walls")
	collision_layer = 0
	if kind == "glass":
		for p: Piece in _pieces:
			FxParticles.burst("spark", p.global_position + Vector2(0.0, -8.0), 2, [Color.WHITE, Color("#8ff5e6"), Color("#38b8b4")], 70.0)


func ping() -> void:
	_spark = 0.16


func _physics_process(delta: float) -> void:
	_age += delta
	_spark = maxf(0.0, _spark - delta)
	var shown: float = clampf(_age / RISE, 0.0, 1.0)
	if _fall >= 0.0:
		_fall += delta
		shown = 1.0 - _fall / FALL
		if shown <= 0.0:
			queue_free()
			return
	var player: Node2D = Targets.local(get_tree())
	for p: Piece in _pieces:
		# Si te tapa, se transparenta
		var rel: Vector2 = player.global_position - p.global_position if player != null else Vector2.INF
		var hides: bool = absf(rel.x) < 16.0 and rel.y < 0.0 and rel.y > -30.0
		p.modulate.a = move_toward(p.modulate.a, 0.45 if hides else 1.0, delta * 5.0)
		var hot: float = _spark / 0.16
		if p.shown != shown or p.hot != hot:
			p.shown = shown
			p.hot = hot
			p.queue_redraw()


## Primer cristal que corta el camino de a hacia b: {at, normal, wall}, o vacío.
static func strike(tree: SceneTree, a: Vector2, b: Vector2) -> Dictionary:
	var best: Dictionary = {}
	for n: Node in tree.get_nodes_in_group("boss_walls"):
		var w: BossWall = n as BossWall
		if w == null or w.kind != "glass":
			continue
		var hit: Dictionary = cross(a, b, w.from, w.to)
		if not hit.is_empty() and (best.is_empty() or a.distance_squared_to(hit["at"]) < a.distance_squared_to(best["at"])):
			best = hit
			best["wall"] = w
	return best


static func cross(a: Vector2, b: Vector2, p: Vector2, q: Vector2) -> Dictionary:
	var at: Variant = Geometry2D.segment_intersects_segment(a, b, p, q)
	if at == null:
		return {}
	var normal: Vector2 = (q - p).normalized().orthogonal()
	return {"at": at, "normal": -normal if normal.dot(b - a) > 0.0 else normal}
