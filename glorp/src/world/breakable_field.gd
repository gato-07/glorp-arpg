class_name BreakableField
extends Node2D
## Objetos que se rompen de una zona: dónde van, golpes, pedazos y botín. No son enemigos: están fuera
## de todos los grupos y solo les llega lo que pasa por Scenery. En una sala decide el anfitrión qué
## se rompe; el botín es de cada jugador. Los ya rotos se apuntan en ZoneMemory.broken.

## Capa de colisión propia: solo frena al jugador. Enemigos, disparos y botín pasan.
const LAYER: int = 32
## Uno por cada tantas baldosas pisables, entre MIN y MAX.
const TILES_EACH: int = 200
const MIN: int = 14
const MAX: int = 46
const TRIES: int = 1400
const RADIUS: float = 7.0
## Lo que tarda un mismo objeto en notar otro golpe: un tajo no cuenta dos veces.
const REHIT_MS: int = 130
## Sin respuesta del anfitrión en este tiempo se puede volver a pedir.
const ASK_MS: int = 1200
const MAX_PIECES: int = 140
const PIECE_LIFE: float = 7.0
const GRAVITY: float = 330.0

## Botín, sobre 1: lo que falta es nada. Una zona principal entera ronda 9 Esquirlas, una poción y
## media y media pieza común; ver breakables_suite.
const SHARDS_CHANCE: float = 0.14
const POTION_CHANCE: float = 0.032
const COMMON_CHANCE: float = 0.012
const MAGIC_CHANCE: float = 0.001


class Item:
	extends RefCounted

	var kind: String = ""
	var at: Vector2 = Vector2.ZERO
	var hits: int = 1
	var broken: bool = false
	var last_hit: int = -10000
	var asked: int = -10000
	var sprite: Sprite2D = null


class Piece:
	extends RefCounted

	var at: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var height: float = 0.0
	var climb: float = 0.0
	var size: Vector2 = Vector2.ONE
	var color: Color = Color.WHITE
	var age: float = 0.0


var items: Array[Item] = []

var _zone: ZoneData = null
var _memory: ZoneMemory = null
var _body: StaticBody2D = null
var _pieces: Array[Piece] = []
var _air: Node2D = null
## Rotos por el jugador local en este paso, a la espera de anunciarlos.
var _pending: PackedInt32Array = PackedInt32Array()
## 1 en las baldosas con algo cerca: descarta casi todo disparo sin mirar la lista.
var _near: PackedByteArray = PackedByteArray()


func _init() -> void:
	z_index = -3


func _ready() -> void:
	_air = Node2D.new()
	_air.z_as_relative = false
	_air.z_index = 4
	_air.draw.connect(_draw_pieces.bind(true))
	add_child(_air)


func _enter_tree() -> void:
	Scenery.breakables = self


func _exit_tree() -> void:
	if Scenery.breakables == self:
		Scenery.breakables = null


# --- Reparto --------------------------------------------------------------------------------

## Dónde va cada uno: [{tile, kind}]. Sale solo de la zona y su semilla, con generador propio, así que
## es igual en todos los equipos y no mueve nada de lo que ya se genera.
static func spread(zone: ZoneData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var kinds: Array = BreakableArt.kinds_of(zone)
	if kinds.is_empty() or ZoneRegistry.tier_of(zone.id) == 0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("breakables:%s:%d" % [zone.id, zone.zone_seed])
	var floors: int = zone.tiles.count(ZoneData.TileType.FLOOR) + zone.tiles.count(ZoneData.TileType.PATH)
	var want: int = clampi(floors / TILES_EACH, MIN, MAX)
	var keep: Array = _keep_clear(zone)
	var used: Dictionary = {}
	var taken: Dictionary = {}
	for p: Dictionary in zone.props:
		if str(p.get("prop_id", "")).begins_with("decal_"):
			continue
		var reach: int = 1 if (p.get("solid", Vector2.ZERO) as Vector2) != Vector2.ZERO else 0
		for dy: int in range(-reach, reach + 1):
			for dx: int in range(-reach, reach + 1):
				taken[(p["tile"] as Vector2i) + Vector2i(dx, dy)] = true
	for i: int in range(TRIES):
		if out.size() >= want:
			break
		# Primero contra los muros; donde casi no hay (ciénaga, vías), también a la orilla
		var shore: bool = i > TRIES / 2
		var t := Vector2i(rng.randi_range(2, zone.width - 3), rng.randi_range(2, zone.height - 3))
		var group: int = rng.randi_range(2, 4)
		var main: int = rng.randi_range(0, kinds.size() - 1)
		if not _wall_beside(zone, t, shore) or not _fits(zone, t, used, taken, keep):
			continue
		# Un corro lejos de los demás
		if out.any(func(o: Dictionary) -> bool: return ((o["tile"] as Vector2i) - t).length_squared() < 49):
			continue
		for off: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP, Vector2i(1, 1), Vector2i(-1, 1)]:
			if group == 0 or out.size() >= want:
				break
			if not _fits(zone, t + off, used, taken, keep):
				continue
			used[t + off] = true
			group -= 1
			var kind: int = main if rng.randf() < 0.65 else rng.randi_range(0, kinds.size() - 1)
			out.append({"tile": t + off, "kind": str(kinds[kind]), "nudge": Vector2(rng.randi_range(-2, 2), rng.randi_range(-1, 2))})
	return out


## [baldosa, distancia] de todo lo que necesita sitio alrededor.
static func _keep_clear(zone: ZoneData) -> Array:
	var out: Array = []
	for s: Variant in zone.spawns.values():
		out.append([s, 6])
	for p: Dictionary in zone.portals:
		out.append([p["tile"], 6])
	for c: Vector2i in zone.chests:
		out.append([c, 3])
	for p: Dictionary in zone.pois:
		out.append([p["tile"], 6])
	for h: Dictionary in zone.hazards:
		out.append([h["tile"], 2])
	for t: Array in [[zone.cave_tile, 6], [zone.waypoint_tile, 5], [zone.guardian_tile, 9], [zone.boss_spawn, 14], [zone.fountain_tile, 4]]:
		if (t[0] as Vector2i).x >= 0:
			out.append(t)
	return out


static func _wall_beside(zone: ZoneData, t: Vector2i, shore: bool) -> bool:
	for d: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN]:
		var side: int = zone.get_tile(t.x + d.x, t.y + d.y)
		if side == ZoneData.TileType.WALL or shore and side == ZoneData.TileType.GAP:
			# Con cuatro baldosas libres enfrente: en un pasillo no estorba
			for k: int in range(1, 5):
				if not zone.is_walkable(t.x - d.x * k, t.y - d.y * k):
					return false
			return true
	return false


static func _fits(zone: ZoneData, t: Vector2i, used: Dictionary, taken: Dictionary, keep: Array) -> bool:
	if zone.get_tile(t.x, t.y) != ZoneData.TileType.FLOOR or used.has(t) or taken.has(t):
		return false
	if zone.boss_room_rect.has_area() and zone.boss_room_rect.grow(2).has_point(t):
		return false
	for k: Array in keep:
		if (t - (k[0] as Vector2i)).length_squared() < int(k[1]) * int(k[1]):
			return false
	return _leaves_way(zone, t, used)


## Quitar esta baldosa no parte en dos lo que la rodea: así ningún camino se corta, ni de uno en uno
## ni entre varios.
static func _leaves_way(zone: ZoneData, t: Vector2i, used: Dictionary) -> bool:
	const RING: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, -1), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1)]
	var open: Array[bool] = []
	for d: Vector2i in RING:
		open.append(zone.is_walkable(t.x + d.x, t.y + d.y) and not used.has(t + d))
	if not open.has(false):
		return true
	var start: int = open.find(false)
	var runs: int = 0
	var counts: bool = false
	for i: int in range(1, 9):
		var k: int = (start + i) % 8
		if open[k]:
			counts = counts or k % 2 == 0 # solo se pasa por los lados, no por las esquinas
		else:
			runs += 1 if counts else 0
			counts = false
	return runs == 1


func build(memory: ZoneMemory, holder: Node2D) -> void:
	clear()
	_memory = memory
	_zone = memory.zone
	_near.resize(_zone.width * _zone.height)
	_near.fill(0)
	_body = StaticBody2D.new()
	_body.name = "BreakableBody"
	_body.collision_layer = LAYER
	_body.collision_mask = 0
	add_child(_body)
	for d: Dictionary in spread(_zone):
		var tile: Vector2i = d["tile"]
		var it := Item.new()
		it.kind = d["kind"]
		it.hits = int(BreakableArt.KINDS[it.kind]["hits"])
		it.at = _zone.tile_to_world(tile) + Vector2(0.0, 4.0) + (d["nudge"] as Vector2)
		it.broken = memory.broken.has(items.size())
		it.sprite = Sprite2D.new()
		it.sprite.texture = BreakableArt.texture(it.kind, 2 if it.broken else 0)
		it.sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		it.sprite.offset = Vector2(0.0, float(BreakableArt.SIZE.y) * 0.5 - float(BreakableArt.FOOT))
		it.sprite.position = it.at
		var shadow := Sprite2D.new()
		shadow.name = "Shadow"
		shadow.texture = PixelArtFactory.get_sprite("shadow")
		shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shadow.show_behind_parent = true
		shadow.visible = not it.broken
		it.sprite.add_child(shadow)
		it.sprite.z_index = -3 if it.broken else 0
		holder.add_child(it.sprite)
		var box := RectangleShape2D.new()
		box.size = Vector2(11.0, 6.0)
		var id: int = _body.create_shape_owner(_body)
		_body.shape_owner_set_transform(id, Transform2D(0.0, it.at + Vector2(0.0, -3.0)))
		_body.shape_owner_add_shape(id, box)
		_body.shape_owner_set_disabled(id, it.broken)
		items.append(it)
		for y: int in range(maxi(0, tile.y - 1), mini(_zone.height, tile.y + 2)):
			for x: int in range(maxi(0, tile.x - 1), mini(_zone.width, tile.x + 2)):
				_near[y * _zone.width + x] = 1


## Las luces se piden aparte: LightField las olvida al montar la zona.
func light() -> void:
	var lit: Array[Vector2] = []
	for it: Item in items:
		var glow: float = float(BreakableArt.KINDS[it.kind]["glow"])
		# Uno por corro: varias luces juntas queman el dibujo
		if glow > 0.0 and not it.broken and not lit.any(func(p: Vector2) -> bool: return p.distance_to(it.at) < 40.0):
			lit.append(it.at)
			var bulb := Node2D.new()
			bulb.name = "Bulb"
			it.sprite.add_child(bulb)
			LightField.glow(bulb, glow, Color(str(BreakableArt.KINDS[it.kind]["mark"])), Vector2(0.0, -10.0))


func clear() -> void:
	for it: Item in items:
		if is_instance_valid(it.sprite):
			it.sprite.queue_free()
	items.clear()
	_pieces.clear()
	_pending.clear()
	if is_instance_valid(_body):
		_body.queue_free()
	_body = null
	_memory = null
	_zone = null
	queue_redraw()
	if _air != null:
		_air.queue_redraw()


func whole_count() -> int:
	return items.filter(func(it: Item) -> bool: return not it.broken).size()


# --- Golpes ---------------------------------------------------------------------------------

## aim distinto de cero: solo lo que queda delante, más lo pegado.
func hit_area(center: Vector2, radius: float, aim: Vector2 = Vector2.ZERO) -> void:
	for i: int in range(items.size()):
		var to: Vector2 = items[i].at + Vector2(0.0, -4.0) - center
		var reach: float = radius + RADIUS
		if items[i].broken or to.length_squared() > reach * reach:
			continue
		if aim != Vector2.ZERO and to.length() > 20.0 and to.normalized().dot(aim) < 0.12:
			continue
		_hit(i, to)


func hit_line(from: Vector2, to: Vector2, half: float) -> void:
	for i: int in range(items.size()):
		if items[i].broken:
			continue
		var mid: Vector2 = items[i].at + Vector2(0.0, -5.0)
		if Geometry2D.get_closest_point_to_segment(mid, from, to).distance_to(mid) <= half + RADIUS:
			_hit(i, to - from)


## Ver Scenery.shot.
func hit_shot(at: Vector2, radius: float, seen: Dictionary, mute: bool) -> bool:
	if _zone == null:
		return false
	var t: Vector2i = _zone.world_to_tile(at)
	if not _zone.is_in_bounds(t.x, t.y) or _near[t.y * _zone.width + t.x] == 0:
		return false
	for i: int in range(items.size()):
		var it: Item = items[i]
		# Clave negativa: no choca con los identificadores de los enemigos golpeados
		if it.broken or seen.has(-1 - i):
			continue
		if (it.at + Vector2(0.0, -6.0)).distance_to(at) <= radius + RADIUS:
			seen[-1 - i] = true
			if not mute:
				_hit(i, Vector2.ZERO)
			return true
	return false


func _hit(index: int, dir: Vector2) -> void:
	var it: Item = items[index]
	var now: int = Time.get_ticks_msec()
	if it.broken or now - it.last_hit < REHIT_MS or now - it.asked < ASK_MS:
		return
	it.last_hit = now
	it.hits -= 1
	_jolt(it, signf(dir.x) if dir.x != 0.0 else 1.0)
	if it.hits > 0:
		it.sprite.texture = BreakableArt.texture(it.kind, 1)
		_sound(it, 1.25, -4.0)
		_scatter(it, 3, 45.0)
		return
	it.asked = now
	_pending.append(index)


func _jolt(it: Item, side: float) -> void:
	var tw: Tween = it.sprite.create_tween()
	for x: float in [2.0 * side, -1.0 * side, 0.0]:
		tw.tween_property(it.sprite, "position:x", it.at.x + x, 0.035)


## Rompe para todos. Solo tiene efecto en quien manda (en solitario, tú).
func break_all(list: PackedInt32Array) -> void:
	var done := PackedInt32Array()
	for i: int in list:
		if i >= 0 and i < items.size() and not items[i].broken:
			_shatter(i)
			done.append(i)
	if not done.is_empty():
		Net.world.share_broken(done)


## Orden del anfitrión, ya comprobada: rompe aquí, con botín propio.
func net_break(list: PackedInt32Array) -> void:
	for i: int in list:
		if i >= 0 and i < items.size() and not items[i].broken:
			_shatter(i)


## Puesta al día de quien acaba de llegar: sin ruido ni botín.
func net_already(list: PackedInt32Array) -> void:
	for i: int in list:
		if i >= 0 and i < items.size() and not items[i].broken:
			_flatten(i)


func broken_list() -> PackedInt32Array:
	var out := PackedInt32Array()
	for i: int in range(items.size()):
		if items[i].broken:
			out.append(i)
	return out


## Un invitado dice que ha roto algo: vale si existe y está a la vista desde donde él está.
func can_break(index: int, from: Vector2, reach: float) -> bool:
	return index >= 0 and index < items.size() and not items[index].broken and items[index].at.distance_to(from) <= reach


func _flatten(index: int) -> void:
	var it: Item = items[index]
	it.broken = true
	if _memory != null:
		_memory.broken[index] = true
	it.sprite.texture = BreakableArt.texture(it.kind, 2)
	it.sprite.z_index = -3
	(it.sprite.get_node("Shadow") as Node2D).visible = false
	var bulb: Node = it.sprite.get_node_or_null("Bulb")
	if bulb != null:
		bulb.queue_free()
	_body.shape_owner_set_disabled.call_deferred(_body.get_shape_owners()[index], true)


func _shatter(index: int) -> void:
	var it: Item = items[index]
	_flatten(index)
	_scatter(it, 11, 95.0)
	_sound(it, 1.0, 0.0)
	var info: Dictionary = BreakableArt.KINDS[it.kind]
	var tones: Array[Color] = BreakableArt.colors(it.kind)
	var mid: Vector2 = it.at + Vector2(0.0, -4.0)
	FxParticles.burst("dust", mid, 6, [tones[0], tones[1], tones[2]], 42.0)
	if str(info["puff"]) != "":
		FxParticles.burst(str(info["puff"]), mid, 9, [tones[3].lightened(0.5), tones[3], tones[3].darkened(0.4)], 85.0)
		LightField.flash(self, mid, 46.0, tones[3], 0.18)
	Scenery.thump(it.at, 22.0)
	var wr: WorldRoot = get_parent() as WorldRoot
	if wr == null:
		return
	if wr.get_player() != null and wr.get_player().global_position.distance_to(it.at) < 260.0:
		wr.add_shake(0.9)
	var level: int = LootGenerator.drop_level(_memory.level if _memory != null else 1, GameState.level, "normal")
	var got: Dictionary = roll_loot(level, ZoneRegistry.tier_of(_zone.id), null)
	if int(got["shards"]) > 0:
		wr.drop_shards.call_deferred(int(got["shards"]), it.at)
	if got["item"] != null:
		wr.drop_item.call_deferred(got["item"], it.at)


## Lo que suelta uno: {shards, item (o null)}. Nunca más de una cosa ni por encima de mágico.
static func roll_loot(level: int, tier: int, rng: RandomNumberGenerator) -> Dictionary:
	var r: RandomNumberGenerator = rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	var roll: float = r.randf()
	if roll < SHARDS_CHANCE:
		return {"shards": r.randi_range(1, 2), "item": null}
	roll -= SHARDS_CHANCE
	if roll < POTION_CHANCE:
		return {"shards": 0, "item": LootGenerator.create_instance("potion_hp" if r.randf() < 0.6 else "potion_mana")}
	roll -= POTION_CHANCE
	if roll < COMMON_CHANCE + MAGIC_CHANCE:
		var rarity: int = GameEnums.ItemRarity.COMMON if roll < COMMON_CHANCE else GameEnums.ItemRarity.MAGIC
		return {"shards": 0, "item": LootGenerator.generate_item(level, rarity, r, GameState.skill_tree.get_all_tree_points() if GameState.skill_tree != null else {}, tier)}
	return {"shards": 0, "item": null}


func _sound(it: Item, pitch: float, volume: float) -> void:
	var wr: WorldRoot = get_parent() as WorldRoot
	if wr != null and wr.get_player() != null and wr.get_player().global_position.distance_to(it.at) > 420.0:
		return
	var s: Array = BreakableArt.KINDS[it.kind]["sfx"]
	SoundManager.play_sfx(s[0], 0.08, float(s[2]) + volume, float(s[1]) * pitch)


# --- Pedazos --------------------------------------------------------------------------------

func _scatter(it: Item, count: int, force: float) -> void:
	var tones: Array[Color] = BreakableArt.colors(it.kind)
	for i: int in range(count):
		if _pieces.size() >= MAX_PIECES:
			_pieces.pop_front()
		var p := Piece.new()
		var ang: float = randf() * TAU
		p.at = it.at + Vector2(randf_range(-4.0, 4.0), randf_range(-1.0, 1.0))
		p.vel = Vector2(cos(ang), sin(ang) * 0.6) * force * randf_range(0.3, 1.0)
		p.height = randf_range(3.0, 12.0)
		p.climb = randf_range(45.0, 125.0)
		p.size = Vector2(randi_range(1, 4), randi_range(1, 2)) if i % 3 != 0 else Vector2(2, 3)
		p.color = tones[3] if i % 5 == 4 else tones[i % 3]
		p.age = randf_range(0.0, 1.2)
		_pieces.append(p)


func _process(delta: float) -> void:
	if not _pending.is_empty():
		var list: PackedInt32Array = _pending
		_pending = PackedInt32Array()
		if Net.is_client():
			Net.world.ask_break(list)
		else:
			break_all(list)
	if _pieces.is_empty():
		return
	for p: Piece in _pieces:
		p.age += delta
		if p.height <= 0.0 and p.climb == 0.0:
			continue
		p.climb -= GRAVITY * delta
		p.height += p.climb * delta
		var next: Vector2 = p.at + p.vel * delta
		var t: Vector2i = _zone.world_to_tile(next)
		if _zone.is_walkable(t.x, t.y):
			p.at = next
		else:
			p.vel = -p.vel * 0.4
		if p.height <= 0.0:
			p.height = 0.0
			p.climb = -p.climb * 0.35 if p.climb < -45.0 else 0.0
			p.vel *= 0.5
	_pieces = _pieces.filter(func(p: Piece) -> bool: return p.age < PIECE_LIFE)
	queue_redraw()
	_air.queue_redraw()


func _draw() -> void:
	_draw_pieces(false)


## En el aire van por delante de los personajes; en el suelo, por debajo de todo.
func _draw_pieces(flying: bool) -> void:
	var ci: Node2D = _air if flying else self
	for p: Piece in _pieces:
		if (p.height > 0.0) != flying:
			continue
		var fade: float = clampf((PIECE_LIFE - p.age) / 1.2, 0.0, 1.0)
		var size: Vector2 = p.size if not flying or int(p.age * 14.0) % 2 == 0 else Vector2(p.size.y, p.size.x)
		var at: Vector2 = (p.at - size * 0.5).round()
		ci.draw_rect(Rect2(at + Vector2(0.0, 1.0), size), Color(PixelBrush.INK, 0.45 * fade))
		ci.draw_rect(Rect2(at - Vector2(0.0, roundf(p.height)), size), Color(p.color, fade))
