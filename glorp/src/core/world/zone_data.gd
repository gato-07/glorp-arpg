class_name ZoneData
extends RefCounted

const TILE_SIZE: int = 16

enum TileType {
	VOID = 0,
	FLOOR = 1,
	PATH = 2,
	WALL = 3,
	ACCENT = 4,
	GAP = 5, ## Agua o foso: no se pisa, pero los proyectiles pasan por encima
}

var id: String = ""
var display_name: String = ""
var subtitle: String = ""
var zone_type: int = GameEnums.ZoneType.HUB
var width: int = 32
var height: int = 24
var zone_seed: int = 0
var tiles: PackedInt32Array = PackedInt32Array()
var spawns: Dictionary = {}
var waypoint_tile: Vector2i = Vector2i(-1, -1)
var fountain_tile: Vector2i = Vector2i(-1, -1)
var dispenser_tile: Vector2i = Vector2i(-1, -1)
var merchant_tile: Vector2i = Vector2i(-1, -1)
var trainer_tile: Vector2i = Vector2i(-1, -1)
var codex_tile: Vector2i = Vector2i(-1, -1)
var room_tile: Vector2i = Vector2i(-1, -1)
var cook_tile: Vector2i = Vector2i(-1, -1)
var table_tile: Vector2i = Vector2i(-1, -1)
var juan_tile: Vector2i = Vector2i(-1, -1)
var slot_tile: Vector2i = Vector2i(-1, -1)
var stash_tile: Vector2i = Vector2i(-1, -1)
var blackjack_tile: Vector2i = Vector2i(-1, -1)
var roulette_tile: Vector2i = Vector2i(-1, -1)
## Salón de juego: mientras el jugador está dentro, Bibb atiende la mesa y no el puesto.
var casino_rect: Rect2i = Rect2i()
## Muñecos de prácticas (TrainingDummy).
var dummy_tiles: Array[Vector2i] = []
## Boca de la caverna de esta zona (o de la planta siguiente, dentro de una caverna).
var cave_tile: Vector2i = Vector2i(-1, -1)
## Caverna: mismo bioma que su zona principal (zone_type), pero bajo tierra y a oscuras.
var underground: bool = false
var portals: Array[Dictionary] = []
var enemy_packs: Array[Dictionary] = []
var chests: Array[Vector2i] = []
## Lugares de interés (ver PoiCatalog): {"kind": String, "tile": Vector2i, "variant": String}
var pois: Array[Dictionary] = []
var props: Array[Dictionary] = []
var boss_spawn: Vector2i = Vector2i(-1, -1)
var boss_type: String = ""
## Guardián de las zonas sin jefe; quién es lo dice ZoneRegistry.guardian_of().
var guardian_tile: Vector2i = Vector2i(-1, -1)
var boss_room_rect: Rect2i = Rect2i()
## Peligros de suelo: {"tile": Vector2i, "kind": String, "phase": float}
var hazards: Array[Dictionary] = []
## Lo que se recuerda del mapa: lo visto ahora y en expediciones anteriores (MapAtlas)
var explored: PackedByteArray = PackedByteArray()
## Lo visto en esta expedición: cofres y demás cosas que cambian de una a otra
var seen: PackedByteArray = PackedByteArray()
## Sube con cada casilla nueva explorada, para redibujar el minimapa solo cuando cambia
var explored_version: int = 0


func init_buffers(w: int, h: int, fill_tile: int = TileType.WALL) -> void:
	width = maxi(1, w)
	height = maxi(1, h)
	var total: int = width * height
	tiles.resize(total)
	tiles.fill(fill_tile)
	explored.resize(total)
	explored.fill(0)
	seen.resize(total)
	seen.fill(0)


func is_in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


func get_tile(x: int, y: int) -> int:
	if not is_in_bounds(x, y):
		return TileType.VOID
	var idx: int = y * width + x
	if idx < 0 or idx >= tiles.size():
		return TileType.VOID
	return tiles[idx]


func set_tile(x: int, y: int, val: int) -> void:
	if not is_in_bounds(x, y):
		return
	var idx: int = y * width + x
	if idx < 0 or idx >= tiles.size():
		return
	tiles[idx] = val


func is_walkable(x: int, y: int) -> bool:
	var t: int = get_tile(x, y)
	return t == TileType.FLOOR or t == TileType.PATH or t == TileType.ACCENT


## Lo consultan los proyectiles: vuelan sobre el agua y los fosos.
func is_walkable_world(world_pos: Vector2) -> bool:
	var t: Vector2i = world_to_tile(world_pos)
	return is_walkable(t.x, t.y) or get_tile(t.x, t.y) == TileType.GAP


## Clave con la que se guarda un cofre abierto. El "2" separa estos mapas de los antiguos: las claves
## de partidas viejas ya no coinciden con ningún cofre.
func chest_key(tile: Vector2i) -> String:
	return "%s@2:%d,%d" % [id, tile.x, tile.y]


func tile_to_world(tile: Vector2i) -> Vector2:
	return Vector2(
		(float(tile.x) + 0.5) * float(TILE_SIZE),
		(float(tile.y) + 0.5) * float(TILE_SIZE)
	)


func world_to_tile(world_pos: Vector2) -> Vector2i:
	return Vector2i(
		int(floor(world_pos.x / float(TILE_SIZE))),
		int(floor(world_pos.y / float(TILE_SIZE)))
	)


func reveal_around(tile: Vector2i, radius: int = 7) -> void:
	if explored.size() != width * height:
		return
	var r: int = maxi(0, radius)
	var r_sq: int = r * r
	var min_x: int = maxi(0, tile.x - r)
	var max_x: int = mini(width - 1, tile.x + r)
	var min_y: int = maxi(0, tile.y - r)
	var max_y: int = mini(height - 1, tile.y + r)
	for y: int in range(min_y, max_y + 1):
		var dy: int = y - tile.y
		var row_offset: int = y * width
		for x: int in range(min_x, max_x + 1):
			var dx: int = x - tile.x
			if dx * dx + dy * dy <= r_sq and seen[row_offset + x] == 0:
				seen[row_offset + x] = 1
				explored[row_offset + x] = 1
				explored_version += 1


## Lo explorado en otras expediciones. Se ignora si no cuadra con el tamaño del mapa.
func recall(cells: PackedByteArray) -> void:
	if cells.size() != explored.size():
		return
	for i: int in range(cells.size()):
		explored[i] |= cells[i]
	explored_version += 1


## ¿Se ha visto en esta misma expedición?
func is_seen(x: int, y: int) -> bool:
	return is_in_bounds(x, y) and seen.size() == width * height and seen[y * width + x] != 0


func is_explored(x: int, y: int) -> bool:
	if not is_in_bounds(x, y):
		return false
	var idx: int = y * width + x
	if idx < 0 or idx >= explored.size():
		return false
	return explored[idx] != 0
