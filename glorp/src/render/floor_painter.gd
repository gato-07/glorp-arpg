class_name FloorPainter
extends RefCounted
## Suelo de zona por baldosas: pinta una sola vez cada baldosa distinta (tipo + vecinos + variante)
## y compone el mapa copiando bloques de 16x16. Sin hilos a propósito: con WorkerThreadPool el motor
## se cerraba de forma intermitente (2 de 20 arranques) y el ahorro no lo compensa.

const TS: int = ZoneData.TILE_SIZE

# Vecinos que cambian el dibujo de una baldosa
const S_WALK: int = 1
const N_WALL: int = 2
const W_WALL: int = 4
const E_WALL: int = 8
const ACC_N: int = 16
const ACC_S: int = 32
const ACC_W: int = 64
const ACC_E: int = 128
const PB_N: int = 256
const PB_S: int = 512
const PB_W: int = 1024
const PB_E: int = 2048
const GAP_N: int = 4096
const GAP_S: int = 8192
const GAP_W: int = 16384
const GAP_E: int = 32768

const AO_BITS: int = N_WALL | W_WALL | E_WALL
const ACC_BITS: int = ACC_N | ACC_S | ACC_W | ACC_E
const PB_BITS: int = PB_N | PB_S | PB_W | PB_E
const GAP_BITS: int = GAP_N | GAP_S | GAP_W | GAP_E

## (zone_type | bandera de caverna) -> {clave de baldosa: Image}. Sirve para cualquier semilla.
static var _atlas: Dictionary = {}

var _ztype: int = 0
var _zseed: int = 0
var _underground: bool = false


static func paint(zone: ZoneData) -> Image:
	var painter: FloorPainter = FloorPainter.new()
	return painter._paint(zone)


func _paint(zone: ZoneData) -> Image:
	_ztype = zone.zone_type
	_zseed = zone.zone_seed
	_underground = zone.underground
	var atlas_key: int = _ztype | (32 if _underground else 0)
	if not _atlas.has(atlas_key):
		_atlas[atlas_key] = {}
	var atlas: Dictionary = _atlas[atlas_key]

	var w: int = zone.width
	var h: int = zone.height
	var keys: PackedInt64Array = PackedInt64Array()
	keys.resize(w * h)
	for ty: int in range(h):
		for tx: int in range(w):
			var tile: int = zone.tiles[ty * w + tx]
			var mask: int = _mask_of(zone, tx, ty, tile)
			var th: int = PixelArtFactory._hash2(tx, ty, _zseed)
			var key: int = tile | (mask << 3) | (_variant(tile, mask, tx, ty, th) << 19)
			keys[ty * w + tx] = key
			if not atlas.has(key):
				atlas[key] = _paint_tile(tx, ty, tile, mask, th)

	var img: Image = Image.create_empty(w * TS, h * TS, false, Image.FORMAT_RGBA8)
	var src: Rect2i = Rect2i(0, 0, TS, TS)
	for ty: int in range(h):
		for tx: int in range(w):
			img.blit_rect(atlas[keys[ty * w + tx]] as Image, src, Vector2i(tx * TS, ty * TS))
	FloorDetails.stamp(img, zone)
	return img


static func _mask_of(zone: ZoneData, tx: int, ty: int, tile: int) -> int:
	var n: int = zone.get_tile(tx, ty - 1)
	var s: int = zone.get_tile(tx, ty + 1)
	var w: int = zone.get_tile(tx - 1, ty)
	var e: int = zone.get_tile(tx + 1, ty)
	var m: int = 0
	if n == ZoneData.TileType.GAP: m |= GAP_N
	if s == ZoneData.TileType.GAP: m |= GAP_S
	if w == ZoneData.TileType.GAP: m |= GAP_W
	if e == ZoneData.TileType.GAP: m |= GAP_E
	if tile == ZoneData.TileType.WALL or tile == ZoneData.TileType.VOID:
		# Tras un muro solo importa si enseña la cara
		return S_WALK if _is_floor(s) or s == ZoneData.TileType.GAP else 0
	if tile == ZoneData.TileType.GAP:
		return m
	if n == ZoneData.TileType.WALL or n == ZoneData.TileType.VOID: m |= N_WALL
	if w == ZoneData.TileType.WALL or w == ZoneData.TileType.VOID: m |= W_WALL
	if e == ZoneData.TileType.WALL or e == ZoneData.TileType.VOID: m |= E_WALL
	if tile == ZoneData.TileType.ACCENT:
		if n == tile: m |= ACC_N
		if s == tile: m |= ACC_S
		if w == tile: m |= ACC_W
		if e == tile: m |= ACC_E
	elif tile == ZoneData.TileType.PATH:
		if n == ZoneData.TileType.FLOOR: m |= PB_N
		if s == ZoneData.TileType.FLOOR: m |= PB_S
		if w == ZoneData.TileType.FLOOR: m |= PB_W
		if e == ZoneData.TileType.FLOOR: m |= PB_E
	return m


static func _is_floor(t: int) -> bool:
	return t == ZoneData.TileType.FLOOR or t == ZoneData.TileType.PATH or t == ZoneData.TileType.ACCENT


## Lo que los pintores leen de la posición, reducido a unas pocas variantes por caso.
func _variant(tile: int, mask: int, tx: int, ty: int, th: int) -> int:
	var parity: int = (tx + ty) & 1
	match tile:
		ZoneData.TileType.WALL:
			if (mask & S_WALK) != 0:
				# Pilastras cada 3 y nichos cada 4 en lobby y osario; las demás alternan cada 2 o 4
				var span: int = 12 if _ztype == GameEnums.ZoneType.HUB or _ztype == GameEnums.ZoneType.BONE_CLOCKWORK else 4
				return (tx % span) | (parity << 4) | ((th & 1) << 5)
			return parity | ((th & 7) << 1)
		ZoneData.TileType.FLOOR:
			var v: int = parity | (((th & 15) if mask == 0 else (th & 3)) << 1)
			return v
		ZoneData.TileType.PATH:
			if _ztype == GameEnums.ZoneType.ASHEN_FOUNDRY:
				return (tx + ty) & 7
			return parity | (((th & 7) if mask == 0 else (th & 1)) << 1)
		ZoneData.TileType.ACCENT:
			return parity | ((tx & 1) << 1) | ((th & 1) << 2)
	return parity | ((th & 7) << 1)


func _paint_tile(tx: int, ty: int, tile: int, m: int, th: int) -> Image:
	var checker: bool = ((tx + ty) & 1) == 0
	var biome: bool = (
		_underground
		or _ztype == GameEnums.ZoneType.VOLT_MARSH
		or _ztype == GameEnums.ZoneType.BONE_CLOCKWORK
		or _ztype == GameEnums.ZoneType.ASHFROST_PASS
		or _ztype == GameEnums.ZoneType.DROWNED_RAILS
		or _ztype == GameEnums.ZoneType.GLASS_DUNES
		or _ztype == GameEnums.ZoneType.AMBER_HIVE
		or _ztype == GameEnums.ZoneType.ENDLESS_ARCHIVE
	)
	var sampler: Callable
	if _underground:
		sampler = BiomeFloors.cave_pixel
	else:
		match _ztype:
			GameEnums.ZoneType.HUB:
				sampler = PixelArtFactory._sample_hub_pixel
			GameEnums.ZoneType.OVERWORLD:
				sampler = PixelArtFactory._sample_overworld_pixel
			GameEnums.ZoneType.ASHEN_FOUNDRY:
				sampler = PixelArtFactory._sample_foundry_pixel
			GameEnums.ZoneType.CRYSTAL_GLACIER:
				sampler = PixelArtFactory._sample_glacier_pixel
			GameEnums.ZoneType.VOLT_MARSH:
				sampler = BiomeFloors.marsh_pixel
			GameEnums.ZoneType.BONE_CLOCKWORK:
				sampler = BiomeFloors.clockwork_pixel
			GameEnums.ZoneType.ASHFROST_PASS:
				sampler = BiomeFloors.ashfrost_pixel
			GameEnums.ZoneType.DROWNED_RAILS:
				sampler = BiomeFloors.rails_pixel
			GameEnums.ZoneType.GLASS_DUNES:
				sampler = FarFloors.dunes_pixel
			GameEnums.ZoneType.AMBER_HIVE:
				sampler = FarFloors.hive_pixel
			GameEnums.ZoneType.ENDLESS_ARCHIVE:
				sampler = FarFloors.archive_pixel
			_:
				sampler = PixelArtFactory._sample_dungeon_pixel

	var far: bool = _underground and _ztype >= GameEnums.ZoneType.GLASS_DUNES
	var far_tones: Dictionary = FarFloors.cave_palette(_ztype) if far else {}
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(TS * TS * 4)
	var off: int = 0
	for ly: int in range(TS):
		for lx: int in range(TS):
			var h: int = PixelArtFactory._hash2(tx * TS + lx, ty * TS + ly, _zseed)
			var col: Color
			if _underground:
				col = BiomeFloors.cave_pixel(_ztype, tile, lx, ly, tx, ty, h, th, m)
				if far:
					col = FarFloors.cave_touch(_ztype, tile, lx, ly, tx, th, m, col, far_tones)
			elif tile == ZoneData.TileType.GAP and not biome:
				col = BiomeFloors.gap_pixel(_ztype, lx, ly, tx, ty, h, th, m)
			elif biome:
				col = sampler.call(tile, lx, ly, tx, ty, h, th, m)
			else:
				col = sampler.call(
					tile, lx, ly, tx, ty, h, th, checker,
					(m & S_WALK) != 0, (m & N_WALL) != 0, (m & W_WALL) != 0, (m & E_WALL) != 0,
					(m & ACC_N) != 0, (m & ACC_S) != 0, (m & ACC_W) != 0, (m & ACC_E) != 0,
					(m & PB_N) != 0, (m & PB_S) != 0, (m & PB_W) != 0, (m & PB_E) != 0
				)
			buf[off] = col.r8
			buf[off + 1] = col.g8
			buf[off + 2] = col.b8
			buf[off + 3] = 255
			off += 4
	return Image.create_from_data(TS, TS, false, Image.FORMAT_RGBA8, buf)
