class_name ZoneData
extends RefCounted

const TILE_SIZE: int = 16

enum TileType {
	VOID = 0,
	FLOOR = 1,
	PATH = 2,
	WALL = 3,
	ACCENT = 4,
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
var portals: Array[Dictionary] = []
var enemy_packs: Array[Dictionary] = []
var chests: Array[Vector2i] = []
var props: Array[Dictionary] = []
var boss_spawn: Vector2i = Vector2i(-1, -1)
var boss_type: String = ""
var boss_room_rect: Rect2i = Rect2i()
var explored: PackedByteArray = PackedByteArray()


func init_buffers(w: int, h: int, fill_tile: int = TileType.WALL) -> void:
	width = maxi(1, w)
	height = maxi(1, h)
	var total: int = width * height
	tiles.resize(total)
	tiles.fill(fill_tile)
	explored.resize(total)
	explored.fill(0)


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
			if dx * dx + dy * dy <= r_sq:
				explored[row_offset + x] = 1


func is_explored(x: int, y: int) -> bool:
	if not is_in_bounds(x, y):
		return false
	var idx: int = y * width + x
	if idx < 0 or idx >= explored.size():
		return false
	return explored[idx] != 0
