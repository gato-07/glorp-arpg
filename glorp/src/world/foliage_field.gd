class_name FoliageField
extends Node2D
## Follaje y huellas de la zona. Las matas van en un MultiMesh por bloque de 16 x 16 baldosas, que se
## llena la primera vez que asoma por pantalla; las mueve un shader con quién las pisa y las ondas
## recientes. Todo se dibuja bajo personajes, botín, avisos y peligros. Es solo dibujo: no toca
## colisiones ni daño, y cada equipo lleva el suyo.

const BLOCK: int = 16
const PAD: int = 6
const MAX_PRESS: int = 20
const MAX_WAVES: int = 32
const MAX_PRINTS: int = 260
const PRINT_LIFE: float = 9.0
const VIEW_CHECK: float = 0.2
## Baldosas de lado de cada corro.
const PATCH: int = 5
const WAVE_LIFE: float = 0.75
const CUT_CHANCE: float = 0.6
const MAX_CUT_FX: int = 7

const CODE: String = "shader_type canvas_item;
uniform float now;
uniform float wind;
uniform vec4 press[20]; // x, y, radio, fuerza
uniform int presses;
uniform vec4 waves[32];
uniform int wave_count;
const vec2 CELL = vec2(14.0, 13.0);
const float PAD = 6.0;
varying flat vec4 look; // columna, doblez en píxeles, aplastado, cortada

void vertex() {
	vec2 foot = COLOR.rg * 4096.0;
	float bend = 0.0;
	float low = 0.0;
	for (int i = 0; i < presses; i++) {
		vec2 d = foot - press[i].xy;
		float r = press[i].z;
		float k = 1.0 - clamp(length(d * vec2(1.0, 1.5)) / r, 0.0, 1.0);
		if (k > 0.0) {
			bend += (d.x < 0.0 ? -1.0 : 1.0) * press[i].w * min(1.0, k * 1.7);
			low = max(low, k);
		}
	}
	for (int i = 0; i < wave_count; i++) {
		vec2 d = foot - waves[i].xy;
		float k = 1.0 - clamp(length(d * vec2(1.0, 1.4)) / waves[i].z, 0.0, 1.0);
		bend += (d.x < 0.0 ? -1.0 : 1.0) * waves[i].w * k;
	}
	float gust = sin(now * 0.55 + foot.x * 0.011 + foot.y * 0.007) * 0.5 + 0.5;
	float sway = sin(now * 1.9 + foot.x * 0.05 + INSTANCE_CUSTOM.y) * (0.6 + gust * 1.5) + gust * 0.7;
	float cut = INSTANCE_CUSTOM.w;
	bend = clamp(bend + sway * wind, -5.0, 5.0) * INSTANCE_CUSTOM.z * (1.0 - cut * 0.7);
	look = vec4(INSTANCE_CUSTOM.x, bend, clamp(low, 0.0, 1.0) * (INSTANCE_CUSTOM.z > 0.5 ? 0.35 : 0.65), cut);
	COLOR = vec4(1.0);
}

void fragment() {
	vec2 p = floor(UV * vec2(CELL.x + PAD * 2.0, CELL.y));
	float up = CELL.y - 1.0 - p.y; // filas por encima del suelo
	up = floor(up / (1.0 - look.z) + 0.01);
	float x = p.x - PAD - floor(look.y * pow(up / 8.0, 1.4) + 0.5);
	vec4 c = vec4(0.0);
	float col = abs(look.x) - 1.0;
	if (x >= 0.0 && x < CELL.x && up < CELL.y) {
		if (look.x < 0.0) { x = CELL.x - 1.0 - x; }
		c = texelFetch(TEXTURE, ivec2(int(col * CELL.x + x), int(CELL.y - 1.0 - up + look.w * CELL.y)), 0);
	}
	COLOR = c;
}
"
const PRINT_CODE: String = "shader_type canvas_item;
uniform float now;
uniform float life;
varying flat vec3 tone;
varying flat vec3 info; // columna, edad (0 a 1), blancura del canto
void vertex() {
	info = vec3(INSTANCE_CUSTOM.x, clamp((now - INSTANCE_CUSTOM.y) / life, 0.0, 1.0), INSTANCE_CUSTOM.z);
	tone = COLOR.rgb;
	if (INSTANCE_CUSTOM.y < 0.0) { VERTEX = vec2(0.0); }
	COLOR = vec4(1.0);
}
void fragment() {
	ivec2 p = ivec2(floor(UV * 8.0));
	vec4 t = texelFetch(TEXTURE, ivec2(p.x + int(info.x) * 8, p.y), 0);
	float left = ceil((1.0 - info.y) * 5.0) / 5.0; // se borra a escalones
	COLOR = t.r > 0.5 ? vec4(tone, 0.75 * left) : vec4(mix(tone, vec3(0.86, 0.94, 1.0), info.z), t.g * (0.1 + info.z * 0.8) * left);
}
"


class Block:
	extends RefCounted

	var node: MultiMeshInstance2D = null
	var spots: PackedVector2Array = PackedVector2Array()
	var custom: PackedColorArray = PackedColorArray()


## Alguien que pisa: posición anterior, lo andado desde la última onda y la última huella.
class Walker:
	extends RefCounted

	var node: Node2D = null
	var last: Vector2 = Vector2.ZERO
	var wake: float = 0.0
	var stride: float = 0.0
	var left: bool = false
	var hero: bool = false
	var floats: bool = false
	var size: float = 11.0


class Wave:
	extends RefCounted

	var at: Vector2 = Vector2.ZERO
	var radius: float = 20.0
	var force: float = 3.0
	var born: float = 0.0


static var _shader: Shader = null
static var _print_shader: Shader = null
static var _quad: ArrayMesh = null
static var _print_quad: ArrayMesh = null

var _zone: ZoneData = null
var _plants: Array = []
## Índices de la lámina repetidos según su peso, para lo que crece en el suelo y en la orilla.
var _bag: PackedInt32Array = PackedInt32Array()
var _shore: PackedInt32Array = PackedInt32Array()
var _live_from: Dictionary = {}
var _bare: Dictionary = {}
var _fill: float = 0.0
var _blocks: Dictionary = {}
var _mat: ShaderMaterial = null
var _walkers: Array[Walker] = []
var _waves: Array[Wave] = []
var _prints: MultiMeshInstance2D = null
var _next_print: int = 0
var _now: float = 1.0
var _scan: float = 0.0
var _air_ms: int = 0
var _view: Rect2 = Rect2()


func _init() -> void:
	z_index = -5


func _enter_tree() -> void:
	Scenery.foliage = self


func _exit_tree() -> void:
	if Scenery.foliage == self:
		Scenery.foliage = null


# --- Montaje --------------------------------------------------------------------------------

func build(zone: ZoneData) -> void:
	clear()
	_zone = zone
	_plants = FoliageArt.plants_of(zone)
	var look: Dictionary = FoliageArt.look_of(zone)
	_fill = float(look["fill"]) * (0.7 if zone.underground else 1.0) * (0.6 if LightField.quality() == LightField.OFF else 1.0)
	var own: int = (look["plants"] as Array).size()
	var wet: int = (look["shore"] as Array).size()
	for i: int in range(_plants.size()):
		if i >= own + wet:
			_live_from["%s%s" % [_plants[i][0], _plants[i][1]]] = i
			continue
		for n: int in range(int(_plants[i][2])):
			(_bag if i < own else _shore).append(i)
	for t: Vector2i in _busy(zone):
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				_bare[t + Vector2i(dx, dy)] = true
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
		_print_shader = Shader.new()
		_print_shader.code = PRINT_CODE
		var wide: float = float(FoliageArt.CELL.x + PAD * 2)
		_quad = _make_quad(Rect2(-wide * 0.5, -float(FoliageArt.CELL.y) + 1.0, wide, float(FoliageArt.CELL.y)))
		_print_quad = _make_quad(Rect2(-4.0, -4.0, 8.0, 8.0))
	_mat = ShaderMaterial.new()
	_mat.shader = _shader
	_mat.set_shader_parameter("wind", 0.3 if zone.underground else 1.0)
	_prints = _make_batch(_print_quad, MAX_PRINTS, FoliageArt.print_sheet())
	_prints.z_index = -1 # bajo las matas
	var mat := ShaderMaterial.new()
	mat.shader = _print_shader
	mat.set_shader_parameter("life", PRINT_LIFE)
	_prints.material = mat
	for i: int in range(MAX_PRINTS):
		_prints.multimesh.set_instance_custom_data(i, Color(0.0, -100.0, 0.0, 0.0))
	add_child(_prints)
	_scan = 0.0


func clear() -> void:
	for key: Vector2i in _blocks:
		if (_blocks[key] as Block).node != null:
			(_blocks[key] as Block).node.queue_free()
	_blocks.clear()
	if is_instance_valid(_prints):
		_prints.queue_free()
	_prints = null
	_walkers.clear()
	_waves.clear()
	_bag.clear()
	_shore.clear()
	_live_from.clear()
	_bare.clear()
	_next_print = 0
	_now = 1.0
	_zone = null


## Baldosas donde no debe crecer nada: hay algo que leer o que usar.
static func _busy(zone: ZoneData) -> Array[Vector2i]:
	var out: Array[Vector2i] = zone.chests.duplicate()
	for list: Array in [zone.portals, zone.pois, zone.hazards]:
		for d: Dictionary in list:
			out.append(d["tile"] as Vector2i)
	out.append_array([zone.cave_tile, zone.waypoint_tile, zone.boss_spawn])
	return out


static func _make_quad(r: Rect2) -> ArrayMesh:
	var data: Array = []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	data[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.ONE, Vector2.DOWN])
	data[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return mesh


static func _make_batch(mesh: Mesh, count: int, tex: Texture2D) -> MultiMeshInstance2D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	var node := MultiMeshInstance2D.new()
	node.multimesh = mm
	node.texture = tex
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return node


## Matas de una baldosa: [punto, columna (negativa = del revés), fase]. Sale solo de la semilla.
func sprouts(tx: int, ty: int) -> Array:
	var out: Array = []
	var t := Vector2i(tx, ty)
	var kind: int = _zone.get_tile(tx, ty)
	if kind != ZoneData.TileType.FLOOR and kind != ZoneData.TileType.PATH or _bare.has(t):
		return out
	var foot := Vector2(tx, ty) * 16.0
	# Lo que FloorDetails pintaba quieto, ahora vivo y en el mismo sitio
	var pinned: Array = FloorDetails.live_at(_zone, tx, ty)
	if not pinned.is_empty():
		var col: int = int(_live_from.get("%s%s" % [FoliageArt.LIVE[pinned[0]], pinned[1]], -1))
		if col >= 0:
			out.append([foot + (pinned[2] as Vector2), (col + 1) * (-1 if pinned[3] else 1), 0.0])
	if kind != ZoneData.TileType.FLOOR or _fill <= 0.0:
		return out
	var wet: bool = false
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.UP]:
		var near: int = _zone.get_tile(tx + d.x, ty + d.y)
		if near == ZoneData.TileType.GAP:
			wet = true
		elif near == ZoneData.TileType.WALL and d != Vector2i.UP or near == ZoneData.TileType.VOID:
			return out # el muro desgastado se come este borde
	var roll: int = PixelArtFactory._hash2(tx, ty, _zone.zone_seed + 9103)
	var bag: PackedInt32Array = _bag
	var chance: float = _fill
	if wet:
		if _shore.is_empty():
			return out
		bag = _shore
		chance = 0.55
	else:
		# A corros, más espesos en el centro; fuera de ellos, alguna suelta
		var c := Vector2i(floori(float(tx) / PATCH), floori(float(ty) / PATCH))
		var best: float = 0.0
		for cy: int in range(-1, 2):
			for cx: int in range(-1, 2):
				var h: int = PixelArtFactory._hash2(c.x + cx, c.y + cy, _zone.zone_seed + 611)
				if h & 7 > 4:
					continue
				var mid := Vector2(c + Vector2i(cx, cy)) * PATCH + Vector2((h >> 4) % PATCH, (h >> 8) % PATCH)
				best = maxf(best, 1.0 - mid.distance_to(Vector2(t)) / (2.0 + float((h >> 12) & 3)))
		chance *= 0.06 + best * 1.5
	for k: int in range(3):
		var h: int = PixelArtFactory._hash2(tx * 3 + k, ty, _zone.zone_seed + 4211)
		if float(h % 1000) * 0.001 >= chance:
			continue
		var at := Vector2(2 + k * 5 + ((h >> 10) & 3), 5 + ((h >> 13) % 11))
		# Un corro es casi todo de lo mismo
		var pick: int = bag[(PixelArtFactory._hash2(tx / PATCH, ty / PATCH, _zone.zone_seed + 88) if (h >> 17) & 3 else roll + k * 7) % bag.size()]
		out.append([foot + at, (pick + 1) * (-1 if (h >> 19) & 1 else 1), float(h & 63) * 0.1])
	return out


func _grow(key: Vector2i) -> void:
	var b := Block.new()
	_blocks[key] = b
	for ty: int in range(key.y * BLOCK, mini(_zone.height, (key.y + 1) * BLOCK)):
		for tx: int in range(key.x * BLOCK, mini(_zone.width, (key.x + 1) * BLOCK)):
			for s: Array in sprouts(tx, ty):
				b.spots.append(s[0])
				var shape: String = _plants[absi(s[1]) - 1][0]
				b.custom.append(Color(float(s[1]), float(s[2]), 0.0 if FoliageArt.STIFF.has(shape) else 1.0, 0.0))
	if b.spots.is_empty():
		return
	b.node = _make_batch(_quad, b.spots.size(), FoliageArt.sheet(_zone))
	b.node.material = _mat
	for i: int in range(b.spots.size()):
		b.node.multimesh.set_instance_transform_2d(i, Transform2D(0.0, b.spots[i]))
		b.node.multimesh.set_instance_color(i, Color(b.spots[i].x / 4096.0, b.spots[i].y / 4096.0, 0.0, 1.0))
		b.node.multimesh.set_instance_custom_data(i, b.custom[i])
	add_child(b.node)


## Matas ya crecidas, en total o cortadas (para las pruebas).
func count(only_cut: bool = false) -> int:
	var n: int = 0
	for key: Vector2i in _blocks:
		for c: Color in (_blocks[key] as Block).custom:
			n += 1 if not only_cut or c.a > 0.5 else 0
	return n


# --- Lo que le pasa -------------------------------------------------------------------------

## aim distinto de cero: solo hacia delante.
func cut(center: Vector2, radius: float, aim: Vector2 = Vector2.ZERO) -> void:
	_wave(center, radius + 14.0, 4.0)
	_mow(Rect2(center, Vector2.ZERO).grow(radius), func(p: Vector2) -> bool:
		var to: Vector2 = p - center
		return to.length() <= radius and (aim == Vector2.ZERO or to.normalized().dot(aim) > 0.1))


func cut_line(from: Vector2, to: Vector2, half: float) -> void:
	for i: int in range(3):
		_wave(from.lerp(to, float(i + 1) / 3.0), half + 20.0, 3.5)
	# El tajo va a la altura del cuerpo; las matas, a la de los pies
	var low := Vector2(0.0, 6.0)
	_mow(Rect2(from + low, Vector2.ZERO).expand(to + low).grow(half), func(p: Vector2) -> bool:
		return Geometry2D.get_closest_point_to_segment(p, from + low, to + low).distance_to(p) <= half)


func _mow(area: Rect2, touches: Callable) -> void:
	if _zone == null:
		return
	var shown: int = 0
	for key: Vector2i in _keys(area):
		var b: Block = _blocks.get(key) as Block
		if b == null or b.node == null:
			continue
		for i: int in range(b.spots.size()):
			var c: Color = b.custom[i]
			if c.a > 0.5 or not area.has_point(b.spots[i]) or not touches.call(b.spots[i]):
				continue
			var h: int = PixelArtFactory._hash2(int(b.spots[i].x), int(b.spots[i].y), 71)
			if float(h % 100) * 0.01 > CUT_CHANCE:
				continue
			c.a = 1.0
			b.custom[i] = c
			b.node.multimesh.set_instance_custom_data(i, c)
			if shown < MAX_CUT_FX:
				shown += 1
				var tones: Array = _plants[absi(int(c.r)) - 1][1]
				FxParticles.burst("shard" if c.b > 0.5 else "dust", b.spots[i], 2, [Color(str(tones[2])), Color(str(tones[1])), Color(str(tones[1]))], 48.0)


func breeze(at: Vector2, dir: Vector2) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _air_ms < 45 or not _view.has_point(at):
		return
	_air_ms = now
	_wave(at + Vector2(0.0, 6.0) - dir * 4.0, 20.0, 2.6)


func thump(at: Vector2, radius: float) -> void:
	if _zone == null or not _view.has_point(at):
		return
	_wave(at, radius + 22.0, 4.5)
	splash(at, clampi(int(radius / 5.0), 3, 12), 30.0 + radius)
	if radius >= 30.0:
		for i: int in range(5):
			_print(at + Vector2.from_angle(TAU * float(i) / 5.0) * radius * 0.35 * Vector2(1.0, 0.6), FoliageArt.DENT)


func _wave(at: Vector2, radius: float, force: float) -> void:
	# Lo que golpea a cada paso en el mismo sitio (orbes, rayos) no llena la lista
	for i: int in range(maxi(0, _waves.size() - 6), _waves.size()):
		if _now - _waves[i].born < 0.12 and _waves[i].at.distance_squared_to(at) < 100.0:
			return
	if _waves.size() >= MAX_WAVES:
		_waves.pop_front()
	var w := Wave.new()
	w.at = at
	w.radius = radius
	w.force = force
	w.born = _now
	_waves.append(w)


## Salpica el material del suelo. dir en cero reparte en redondo.
func splash(at: Vector2, amount: int, force: float, dir: Vector2 = Vector2.ZERO) -> void:
	var ground: String = ground_at(at)
	if ground == "":
		return
	var tones: Array[Color] = FoliageArt.tones(ground)
	match str(FoliageArt.GROUNDS[ground]["splash"]):
		"snow":
			FxParticles.burst("dust", at, ceili(amount * 0.6), [tones[0], tones[1], tones[1]], force * 0.7, dir)
			FxParticles.burst("mote", at, ceili(amount * 0.5), [Color.WHITE, tones[0], tones[1]], force * 0.8, dir)
		"ash":
			FxParticles.burst("dust", at, ceili(amount * 0.8), [tones[0], tones[1], tones[2]], force * 0.7, dir)
			if amount > 3 or randf() < 0.2:
				FxParticles.burst("ember", at, 1 + amount / 5, FxParticles.HOT, force * 0.6, dir)
		"drop":
			FxParticles.burst("spark", at, amount, [tones[0], tones[1], tones[2]], force * 0.7, dir)
		"leaf":
			FxParticles.burst("shard", at, ceili(amount * 0.5), [tones[0], tones[1], tones[1]], force * 0.6, dir)
			FxParticles.burst("dust", at, ceili(amount * 0.3), [tones[1], tones[2]], force * 0.5, dir)
		_:
			FxParticles.burst("dust", at, ceili(amount * 0.7), [tones[0], tones[1], tones[2]], force * 0.7, dir)


func ground_at(at: Vector2) -> String:
	return FoliageArt.ground_of(_zone, _zone.world_to_tile(at)) if _zone != null else ""


func _is_soft(at: Vector2) -> bool:
	var g: String = ground_at(at)
	return g != "" and bool(FoliageArt.GROUNDS[g]["soft"])


func _print(at: Vector2, stamp: int) -> void:
	if _prints == null or not _is_soft(at):
		return
	var i: int = _next_print
	_next_print = (_next_print + 1) % MAX_PRINTS
	var tone := Color(str(FoliageArt.HOLES.get(_zone.zone_type, "#141418")))
	_prints.multimesh.set_instance_transform_2d(i, Transform2D(0.0, at.round()))
	_prints.multimesh.set_instance_color(i, tone.darkened(0.3) if _zone.underground else tone)
	_prints.multimesh.set_instance_custom_data(i, Color(float(stamp), _now, 0.95 if ground_at(at) == "snow" else 0.5, 0.0))


# --- Quién pisa -----------------------------------------------------------------------------

func _keys(area: Rect2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var from := Vector2i((area.position / float(BLOCK * 16)).floor()).max(Vector2i.ZERO)
	var to := Vector2i((area.end / float(BLOCK * 16)).floor()).min(Vector2i((_zone.width - 1) / BLOCK, (_zone.height - 1) / BLOCK))
	for y: int in range(from.y, to.y + 1):
		for x: int in range(from.x, to.x + 1):
			out.append(Vector2i(x, y))
	return out


func _look_around() -> void:
	var seen: Array[Vector2i] = _keys(_view)
	# Al entrar crecen todos los que se ven; andando, uno por fotograma para que no haya tirones
	var first: bool = _blocks.is_empty()
	for key: Vector2i in seen:
		if not _blocks.has(key):
			_grow(key)
			if not first:
				_scan = 0.0
				break
	for key: Vector2i in _blocks:
		if (_blocks[key] as Block).node != null:
			(_blocks[key] as Block).node.visible = seen.has(key)
	# Los que pisan: el jugador, los compañeros y los enemigos más cercanos al centro
	var near: Array[Node2D] = []
	for group: String in ["player", "remote_players", "enemies"]:
		for n: Node in get_tree().get_nodes_in_group(group):
			var who: Node2D = n as Node2D
			if who != null and who.visible and _view.has_point(who.global_position):
				near.append(who)
	var mid: Vector2 = _view.get_center()
	if near.size() > MAX_PRESS:
		near.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(mid) < b.global_position.distance_squared_to(mid))
		near.resize(MAX_PRESS)
	var kept: Array[Walker] = []
	for w: Walker in _walkers:
		if is_instance_valid(w.node) and near.has(w.node):
			kept.append(w)
			near.erase(w.node)
	for who: Node2D in near:
		var w := Walker.new()
		w.node = who
		w.last = who.global_position
		w.hero = who.is_in_group("player") or who.is_in_group("remote_players")
		w.floats = str(who.get("enemy_type")) in ["coil_drone", "void_acolyte", "amber_wasp"]
		w.size = 20.0 if who.is_in_group("boss") else 11.0
		kept.append(w)
	_walkers = kept


func _process(delta: float) -> void:
	if _zone == null:
		return
	_now += delta
	_scan -= delta
	var view: Rect2 = (get_viewport().get_canvas_transform().affine_inverse() * get_viewport_rect()).grow(40.0)
	if _scan <= 0.0 or view.get_center().distance_squared_to(_view.get_center()) > 1600.0:
		_scan = VIEW_CHECK
		_view = view
		_look_around()
	var press := PackedVector4Array()
	press.resize(MAX_PRESS)
	var n: int = 0
	for w: Walker in _walkers:
		if not is_instance_valid(w.node) or w.node.is_queued_for_deletion():
			continue
		var lifted: bool = w.floats or w.node is Player and (w.node as Player)._jump_height() > 4.0
		_walk(w, lifted)
		if not lifted and n < MAX_PRESS:
			press[n] = Vector4(w.last.x, w.last.y, w.size + 3.0, 4.6)
			n += 1
	_waves = _waves.filter(func(v: Wave) -> bool: return _now - v.born < WAVE_LIFE)
	var waves := PackedVector4Array()
	waves.resize(MAX_WAVES)
	for i: int in range(_waves.size()):
		var age: float = _now - _waves[i].born
		waves[i] = Vector4(_waves[i].at.x, _waves[i].at.y, _waves[i].radius, _waves[i].force * exp(-age * 4.6) * cos(age * 19.0))
	_mat.set_shader_parameter("now", _now)
	_mat.set_shader_parameter("press", press)
	_mat.set_shader_parameter("presses", n)
	_mat.set_shader_parameter("waves", waves)
	_mat.set_shader_parameter("wave_count", _waves.size())
	(_prints.material as ShaderMaterial).set_shader_parameter("now", _now)


func _walk(w: Walker, lifted: bool) -> void:
	var at: Vector2 = w.node.global_position
	var step: Vector2 = at - w.last
	w.last = at
	var far: float = step.length()
	if far < 0.05 or far > 60.0:
		return
	w.wake += far
	if w.wake > 13.0:
		w.wake = 0.0
		_wave(at - step.normalized() * 6.0, w.size + 5.0, 1.4 if lifted else 3.0)
	if lifted:
		return
	w.stride += far
	var dash: bool = w.hero and _dashing(w.node)
	if w.stride < (6.0 if dash else 11.0):
		return
	w.stride = 0.0
	w.left = not w.left
	var dir: Vector2 = step.normalized()
	if dash or str(w.node.get("enemy_type")) == "volt_leech" or str(w.node.get("_state")) in ["roll", "glide"]:
		_print(at + Vector2(0.0, 1.0), _groove(dir))
	elif w.hero:
		_print(at + dir.orthogonal() * (3.0 if w.left else -3.0), FoliageArt.FOOT_L if w.left else FoliageArt.FOOT_R)
	else:
		_print(at + dir.orthogonal() * (w.size * 0.3 if w.left else -w.size * 0.3), FoliageArt.DENT if w.size > 15.0 else FoliageArt.PAW)
	# El jugador local ya levanta su polvo en HeroTrail; aquí, lo que suelta un suelo blando y los demás
	if dash:
		splash(at, 2, 55.0, -dir)
	elif randf() < (0.6 if _is_soft(at) else 0.0 if w.node is Player else 0.35):
		splash(at, 1, 26.0, -dir)


static func _dashing(who: Node2D) -> bool:
	if who is Player:
		return (who as Player).is_dashing()
	return who is RemotePlayer and (who as RemotePlayer)._flag(RemotePlayer.F_DASH)


static func _groove(dir: Vector2) -> int:
	if absf(dir.x) > absf(dir.y) * 2.4:
		return FoliageArt.GROOVE_H
	if absf(dir.y) > absf(dir.x) * 2.4:
		return FoliageArt.GROOVE_V
	return FoliageArt.GROOVE_D if dir.x * dir.y > 0.0 else FoliageArt.GROOVE_U
