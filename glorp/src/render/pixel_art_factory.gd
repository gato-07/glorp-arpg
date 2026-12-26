class_name PixelArtFactory
extends RefCounted

const OUTLINE_COLOR: Color = Color("#14121d")

static var _cache: Dictionary = {}


static func get_sprite(sprite_id: String) -> Texture2D:
	var sid: String = _resolve_sprite_id(sprite_id)
	var key: String = "spr:" + sid
	if _cache.has(key):
		return _cache[key] as Texture2D

	var img: Image = NpcArt.build_sprite(sid) if NpcArt.has_sprite(sid) else _build_sprite_image(sid)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_animation_frames(sprite_id: String, anim_name: String) -> Array[Texture2D]:
	var sid: String = _resolve_sprite_id(sprite_id)
	var key: String = "anim:%s:%s" % [sid, anim_name]
	if _cache.has(key):
		var cached: Array = _cache[key] as Array
		var out: Array[Texture2D] = []
		for item: Variant in cached:
			out.append(item as Texture2D)
		return out

	var images: Array[Image] = NpcArt.build_animation(sid, anim_name) if NpcArt.has_sprite(sid) else _build_animation_images(sid, anim_name)
	var frames: Array[Texture2D] = []
	if images.is_empty():
		frames.append(get_sprite(sid))
	else:
		for img: Image in images:
			frames.append(ImageTexture.create_from_image(img))
	_cache[key] = frames
	return frames


static func get_item_icon(icon_id: String) -> Texture2D:
	var key: String = "ico:" + icon_id
	if _cache.has(key):
		return _cache[key] as Texture2D

	var img: Image = _build_item_icon_image(icon_id)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func get_skill_icon(icon_id: String) -> Texture2D:
	var key: String = "sk:" + icon_id
	if _cache.has(key):
		return _cache[key] as Texture2D

	var img: Image = SkillIconArt.build_icon(icon_id) if SkillIconArt.has_icon(icon_id) else _build_skill_icon_image(icon_id)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _resolve_sprite_id(sprite_id: String) -> String:
	if sprite_id == "warrior":
		return "adventurer"
	return sprite_id


static func build_zone_floor_texture(zone: ZoneData) -> ImageTexture:
	var key: String = "floor:%s:%d:%d:%dx%d" % [
		zone.id,
		zone.zone_type,
		zone.zone_seed,
		zone.width,
		zone.height,
	]
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var ts: int = ZoneData.TILE_SIZE
	var img_w: int = zone.width * ts
	var img_h: int = zone.height * ts
	var buf: PackedByteArray = PackedByteArray()
	buf.resize(img_w * img_h * 4)

	var ztype: int = zone.zone_type
	var zseed: int = zone.zone_seed

	for ty: int in range(zone.height):
		for tx: int in range(zone.width):
			var tile: int = zone.get_tile(tx, ty)
			var south_walk: bool = zone.is_walkable(tx, ty + 1)
			var north_wall: bool = not zone.is_walkable(tx, ty - 1)
			var west_wall: bool = not zone.is_walkable(tx - 1, ty)
			var east_wall: bool = not zone.is_walkable(tx + 1, ty)
			var north_t: int = zone.get_tile(tx, ty - 1)
			var south_t: int = zone.get_tile(tx, ty + 1)
			var west_t: int = zone.get_tile(tx - 1, ty)
			var east_t: int = zone.get_tile(tx + 1, ty)

			var acc_n: bool = north_t == ZoneData.TileType.ACCENT
			var acc_s: bool = south_t == ZoneData.TileType.ACCENT
			var acc_w: bool = west_t == ZoneData.TileType.ACCENT
			var acc_e: bool = east_t == ZoneData.TileType.ACCENT

			var path_border_n: bool = tile == ZoneData.TileType.PATH and north_t == ZoneData.TileType.FLOOR
			var path_border_s: bool = tile == ZoneData.TileType.PATH and south_t == ZoneData.TileType.FLOOR
			var path_border_w: bool = tile == ZoneData.TileType.PATH and west_t == ZoneData.TileType.FLOOR
			var path_border_e: bool = tile == ZoneData.TileType.PATH and east_t == ZoneData.TileType.FLOOR

			var th: int = _hash2(tx, ty, zseed)
			var checker: bool = ((tx + ty) & 1) == 0

			for ly: int in range(ts):
				var py: int = ty * ts + ly
				var row_byte: int = py * img_w * 4
				for lx: int in range(ts):
					var px: int = tx * ts + lx
					var h: int = _hash2(px, py, zseed)
					var col: Color = Color(0.0, 0.0, 0.0)
					if ztype == GameEnums.ZoneType.HUB:
						col = _sample_hub_pixel(
							tile, lx, ly, tx, ty, h, th, checker,
							south_walk, north_wall, west_wall, east_wall,
							acc_n, acc_s, acc_w, acc_e,
							path_border_n, path_border_s, path_border_w, path_border_e
						)
					elif ztype == GameEnums.ZoneType.OVERWORLD:
						col = _sample_overworld_pixel(
							tile, lx, ly, tx, ty, h, th, checker,
							south_walk, north_wall, west_wall, east_wall,
							acc_n, acc_s, acc_w, acc_e,
							path_border_n, path_border_s, path_border_w, path_border_e
						)
					elif ztype == GameEnums.ZoneType.ASHEN_FOUNDRY:
						col = _sample_foundry_pixel(
							tile, lx, ly, tx, ty, h, th, checker,
							south_walk, north_wall, west_wall, east_wall,
							acc_n, acc_s, acc_w, acc_e,
							path_border_n, path_border_s, path_border_w, path_border_e
						)
					elif ztype == GameEnums.ZoneType.CRYSTAL_GLACIER:
						col = _sample_glacier_pixel(
							tile, lx, ly, tx, ty, h, th, checker,
							south_walk, north_wall, west_wall, east_wall,
							acc_n, acc_s, acc_w, acc_e,
							path_border_n, path_border_s, path_border_w, path_border_e
						)
					else:
						col = _sample_dungeon_pixel(
							tile, lx, ly, tx, ty, h, th, checker,
							south_walk, north_wall, west_wall, east_wall,
							acc_n, acc_s, acc_w, acc_e,
							path_border_n, path_border_s, path_border_w, path_border_e
						)

					var off: int = row_byte + px * 4
					buf[off] = col.r8
					buf[off + 1] = col.g8
					buf[off + 2] = col.b8
					buf[off + 3] = 255

	var img: Image = Image.create_empty(img_w, img_h, false, Image.FORMAT_RGBA8)
	img.set_data(img_w, img_h, false, Image.FORMAT_RGBA8, buf)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


# =============================================================================
# FLOOR PALETTES & TILE PIXEL SAMPLERS (MEDIEVAL x EPIC x BIZARRE-TECH)
# =============================================================================

# --- HUB: Bastión de Petrichor ---
const H_VOID_A: Color = Color(0.063, 0.086, 0.110)
const H_VOID_B: Color = Color(0.090, 0.125, 0.153)
const H_VOID_C: Color = Color(0.114, 0.165, 0.192)
const H_FL_A: Color = Color(0.220, 0.259, 0.278)
const H_FL_B: Color = Color(0.243, 0.286, 0.306)
const H_FL_WARM: Color = Color(0.263, 0.294, 0.298)
const H_FL_SEAM: Color = Color(0.129, 0.157, 0.176)
const H_FL_HI: Color = Color(0.329, 0.380, 0.400)
const H_FL_MOSS_D: Color = Color(0.169, 0.278, 0.247)
const H_FL_MOSS_L: Color = Color(0.255, 0.424, 0.353)
const H_FL_PEB: Color = Color(0.384, 0.439, 0.459)
const H_FL_RIVET: Color = Color(0.682, 0.549, 0.290)
const H_PT_A: Color = Color(0.345, 0.384, 0.416)
const H_PT_B: Color = Color(0.384, 0.424, 0.455)
const H_PT_SEAM: Color = Color(0.196, 0.227, 0.255)
const H_PT_HI: Color = Color(0.506, 0.553, 0.588)
const H_PT_CARV: Color = Color(0.290, 0.325, 0.361)
const H_BRASS_D: Color = Color(0.424, 0.294, 0.106)
const H_BRASS_M: Color = Color(0.761, 0.573, 0.227)
const H_BRASS_B: Color = Color(0.957, 0.816, 0.412)
const H_ACC_BG: Color = Color(0.204, 0.239, 0.278)
const H_ACC_OUT: Color = Color(0.114, 0.129, 0.161)
const H_ACC_GLOW: Color = Color(0.125, 0.443, 0.494)
const H_ACC_CYAN: Color = Color(0.290, 0.918, 0.969)
const H_ACC_CORE: Color = Color(0.980, 0.945, 0.686)
const H_W_TOP_A: Color = Color(0.329, 0.376, 0.400)
const H_W_TOP_B: Color = Color(0.416, 0.467, 0.486)
const H_W_CREN: Color = Color(0.153, 0.184, 0.208)
const H_W_BEVEL: Color = Color(0.600, 0.659, 0.675)
const H_W_EDGE: Color = Color(0.118, 0.145, 0.169)
const H_W_LIP: Color = Color(0.463, 0.514, 0.537)
const H_W_FACE_A: Color = Color(0.251, 0.290, 0.322)
const H_W_FACE_B: Color = Color(0.208, 0.243, 0.275)
const H_W_MORT: Color = Color(0.118, 0.141, 0.165)
const H_W_HI: Color = Color(0.345, 0.392, 0.427)
const H_W_SHD: Color = Color(0.102, 0.118, 0.141)
const H_W_MOSS: Color = Color(0.192, 0.329, 0.275)
const H_W_BK_A: Color = Color(0.110, 0.133, 0.157)
const H_W_BK_B: Color = Color(0.129, 0.157, 0.184)
const H_W_BK_C: Color = Color(0.169, 0.208, 0.235)
const H_W_BK_D: Color = Color(0.196, 0.267, 0.259)

# --- OVERWORLD: Páramo de Esporas ---
const O_VOID_A: Color = Color(0.055, 0.094, 0.110)
const O_VOID_B: Color = Color(0.086, 0.149, 0.165)
const O_FL_A: Color = Color(0.129, 0.247, 0.243)
const O_FL_B: Color = Color(0.149, 0.271, 0.263)
const O_FL_P0A: Color = Color(0.165, 0.306, 0.275)
const O_FL_P0B: Color = Color(0.184, 0.333, 0.294)
const O_FL_P1A: Color = Color(0.204, 0.259, 0.212)
const O_FL_P1B: Color = Color(0.231, 0.282, 0.220)
const O_FL_GR1: Color = Color(0.216, 0.412, 0.357)
const O_FL_GR2: Color = Color(0.294, 0.518, 0.427)
const O_FL_DK: Color = Color(0.090, 0.176, 0.188)
const O_FL_SP1: Color = Color(0.847, 0.525, 0.149)
const O_FL_SP2: Color = Color(1.000, 0.824, 0.380)
const O_FL_FLW: Color = Color(0.678, 0.914, 0.910)
const O_FL_PEB: Color = Color(0.322, 0.384, 0.400)
const O_PT_A: Color = Color(0.325, 0.325, 0.294)
const O_PT_B: Color = Color(0.369, 0.365, 0.322)
const O_PT_HI: Color = Color(0.455, 0.443, 0.388)
const O_PT_MORT: Color = Color(0.180, 0.208, 0.192)
const O_PT_MOSS: Color = Color(0.196, 0.333, 0.282)
const O_PT_BRASS: Color = Color(0.690, 0.518, 0.204)
const O_ACC_BG: Color = Color(0.212, 0.259, 0.271)
const O_ACC_STONE: Color = Color(0.302, 0.357, 0.365)
const O_ACC_OUT: Color = Color(0.106, 0.145, 0.153)
const O_ACC_BRASS_D: Color = Color(0.478, 0.345, 0.125)
const O_ACC_BRASS_B: Color = Color(0.878, 0.690, 0.286)
const O_ACC_CYAN: Color = Color(0.251, 0.898, 0.949)
const O_ACC_CORE: Color = Color(0.996, 0.914, 0.584)
const O_W_TOP_A: Color = Color(0.169, 0.325, 0.294)
const O_W_TOP_B: Color = Color(0.243, 0.443, 0.380)
const O_W_BEVEL: Color = Color(0.396, 0.533, 0.490)
const O_W_AMB: Color = Color(0.882, 0.584, 0.204)
const O_W_EDGE: Color = Color(0.086, 0.161, 0.169)
const O_W_LIP: Color = Color(0.255, 0.325, 0.345)
const O_W_F1: Color = Color(0.173, 0.216, 0.239)
const O_W_F2: Color = Color(0.122, 0.157, 0.180)
const O_W_HI: Color = Color(0.275, 0.333, 0.361)
const O_W_DK: Color = Color(0.075, 0.106, 0.125)
const O_W_MOSS: Color = Color(0.165, 0.310, 0.267)
const O_W_BK_A: Color = Color(0.082, 0.129, 0.145)
const O_W_BK_B: Color = Color(0.106, 0.165, 0.180)
const O_W_BK_C: Color = Color(0.149, 0.239, 0.247)
const O_W_BK_D: Color = Color(0.188, 0.286, 0.275)

# --- DUNGEON_BOSS: Catedral de la Bobina Oscura ---
const D_VOID_A: Color = Color(0.039, 0.027, 0.067)
const D_VOID_B: Color = Color(0.075, 0.051, 0.125)
const D_FL_A: Color = Color(0.106, 0.090, 0.157)
const D_FL_B: Color = Color(0.129, 0.110, 0.188)
const D_FL_SEAM: Color = Color(0.059, 0.047, 0.094)
const D_FL_HI: Color = Color(0.192, 0.161, 0.282)
const D_FL_CRK: Color = Color(0.251, 0.157, 0.376)
const D_FL_SP1: Color = Color(0.173, 0.137, 0.251)
const D_FL_SP2: Color = Color(0.078, 0.067, 0.118)
const D_FL_COP: Color = Color(0.569, 0.365, 0.200)
const D_CARP_A: Color = Color(0.294, 0.110, 0.208)
const D_CARP_B: Color = Color(0.353, 0.137, 0.255)
const D_CARP_D: Color = Color(0.200, 0.071, 0.145)
const D_CARP_M: Color = Color(0.451, 0.188, 0.333)
const D_GOLD_D: Color = Color(0.498, 0.349, 0.114)
const D_GOLD_B: Color = Color(0.878, 0.690, 0.267)
const D_PT_EDGE: Color = Color(0.165, 0.141, 0.235)
const D_ACC_BG: Color = Color(0.098, 0.082, 0.149)
const D_ACC_SEAM: Color = Color(0.055, 0.043, 0.090)
const D_ACC_COP_D: Color = Color(0.412, 0.239, 0.125)
const D_ACC_COP_B: Color = Color(0.761, 0.482, 0.255)
const D_ACC_GLOW: Color = Color(0.078, 0.427, 0.514)
const D_ACC_CORE: Color = Color(0.243, 0.918, 0.976)
const D_ACC_HI: Color = Color(0.824, 1.000, 1.000)
const D_W_TOP: Color = Color(0.145, 0.114, 0.216)
const D_W_BEVEL: Color = Color(0.424, 0.337, 0.569)
const D_W_MID: Color = Color(0.239, 0.188, 0.349)
const D_W_EDGE: Color = Color(0.063, 0.043, 0.098)
const D_W_LIP: Color = Color(0.306, 0.243, 0.431)
const D_W_F1: Color = Color(0.122, 0.094, 0.180)
const D_W_F2: Color = Color(0.090, 0.067, 0.137)
const D_W_NICHE: Color = Color(0.063, 0.047, 0.102)
const D_W_PIL_L: Color = Color(0.220, 0.173, 0.314)
const D_W_PIL_D: Color = Color(0.075, 0.055, 0.118)
const D_W_MORT: Color = Color(0.059, 0.043, 0.090)
const D_W_RUNE: Color = Color(0.180, 0.784, 0.878)
const D_W_GOLD: Color = Color(0.718, 0.541, 0.208)
const D_W_BK_A: Color = Color(0.063, 0.043, 0.098)
const D_W_BK_B: Color = Color(0.082, 0.059, 0.125)
const D_W_BK_C: Color = Color(0.133, 0.098, 0.200)
const D_W_BK_D: Color = Color(0.165, 0.114, 0.243)

# --- ASHEN_FOUNDRY: Fundición de Ceniza ---
const F_VOID_A: Color = Color(0.055, 0.031, 0.027)
const F_VOID_B: Color = Color(0.090, 0.047, 0.035)
const F_VOID_EMB: Color = Color(0.243, 0.075, 0.035)
const F_FL_A: Color = Color(0.145, 0.125, 0.125)
const F_FL_B: Color = Color(0.173, 0.149, 0.145)
const F_FL_WARM: Color = Color(0.212, 0.165, 0.149)
const F_FL_SEAM: Color = Color(0.251, 0.220, 0.208)
const F_FL_HI: Color = Color(0.247, 0.212, 0.204)
const F_FL_CRK: Color = Color(0.086, 0.067, 0.067)
const F_FL_ASH: Color = Color(0.329, 0.294, 0.278)
const F_FL_EMBER: Color = Color(0.890, 0.349, 0.102)
const F_PT_IRON_D: Color = Color(0.133, 0.114, 0.122)
const F_PT_IRON_M: Color = Color(0.243, 0.212, 0.220)
const F_PT_IRON_L: Color = Color(0.376, 0.337, 0.341)
const F_PT_SLOT: Color = Color(0.082, 0.047, 0.039)
const F_PT_GLOW: Color = Color(0.455, 0.137, 0.055)
const F_BRASS_D: Color = Color(0.467, 0.310, 0.110)
const F_BRASS_M: Color = Color(0.776, 0.545, 0.204)
const F_BRASS_B: Color = Color(0.976, 0.784, 0.353)
const F_ACC_BG: Color = Color(0.118, 0.094, 0.094)
const F_ACC_IRON_D: Color = Color(0.075, 0.059, 0.063)
const F_ACC_IRON_L: Color = Color(0.294, 0.243, 0.231)
const F_ACC_LAVA_D: Color = Color(0.580, 0.125, 0.043)
const F_ACC_LAVA_M: Color = Color(0.922, 0.329, 0.078)
const F_ACC_LAVA_B: Color = Color(1.000, 0.678, 0.165)
const F_ACC_CORE: Color = Color(1.000, 0.941, 0.608)
const F_W_TOP_A: Color = Color(0.184, 0.153, 0.157)
const F_W_TOP_B: Color = Color(0.243, 0.196, 0.196)
const F_W_BEVEL: Color = Color(0.427, 0.345, 0.314)
const F_W_EDGE: Color = Color(0.075, 0.059, 0.063)
const F_W_LIP: Color = Color(0.322, 0.255, 0.235)
const F_W_F1: Color = Color(0.145, 0.118, 0.125)
const F_W_F2: Color = Color(0.106, 0.086, 0.094)
const F_W_MORT: Color = Color(0.067, 0.051, 0.055)
const F_W_PIL_L: Color = Color(0.259, 0.216, 0.216)
const F_W_PIL_D: Color = Color(0.078, 0.063, 0.067)
const F_W_EMB_D: Color = Color(0.659, 0.196, 0.059)
const F_W_EMB_B: Color = Color(0.980, 0.569, 0.165)
const F_W_BK_A: Color = Color(0.071, 0.055, 0.059)
const F_W_BK_B: Color = Color(0.098, 0.075, 0.075)
const F_W_BK_C: Color = Color(0.149, 0.102, 0.094)
const F_W_BK_D: Color = Color(0.251, 0.102, 0.063)

# --- CRYSTAL_GLACIER: Glaciar de Cristal ---
const G_VOID_A: Color = Color(0.039, 0.067, 0.118)
const G_VOID_B: Color = Color(0.067, 0.114, 0.184)
const G_VOID_GLINT: Color = Color(0.169, 0.306, 0.427)
const G_FL_A: Color = Color(0.184, 0.255, 0.337)
const G_FL_B: Color = Color(0.216, 0.294, 0.384)
const G_FL_SNOW: Color = Color(0.663, 0.784, 0.875)
const G_FL_SEAM: Color = Color(0.114, 0.165, 0.231)
const G_FL_HI: Color = Color(0.353, 0.455, 0.553)
const G_FL_CRK: Color = Color(0.278, 0.424, 0.541)
const G_FL_GLINT: Color = Color(0.847, 0.961, 1.000)
const G_FL_PEB: Color = Color(0.455, 0.580, 0.686)
const G_PT_A: Color = Color(0.467, 0.588, 0.690)
const G_PT_B: Color = Color(0.549, 0.678, 0.776)
const G_PT_HI: Color = Color(0.753, 0.875, 0.957)
const G_PT_VEIN: Color = Color(0.314, 0.455, 0.584)
const G_PT_EDGE: Color = Color(0.184, 0.271, 0.365)
const G_SILV_D: Color = Color(0.384, 0.471, 0.553)
const G_SILV_M: Color = Color(0.698, 0.784, 0.855)
const G_SILV_B: Color = Color(0.933, 0.976, 1.000)
const G_ACC_BG: Color = Color(0.145, 0.220, 0.306)
const G_ACC_EDGE: Color = Color(0.094, 0.153, 0.224)
const G_ACC_SILV: Color = Color(0.635, 0.753, 0.843)
const G_ACC_GLOW: Color = Color(0.114, 0.478, 0.659)
const G_ACC_CYAN: Color = Color(0.278, 0.894, 0.988)
const G_ACC_CORE: Color = Color(0.745, 0.988, 1.000)
const G_ACC_WHITE: Color = Color(0.957, 1.000, 1.000)
const G_W_TOP_A: Color = Color(0.224, 0.337, 0.447)
const G_W_TOP_B: Color = Color(0.345, 0.506, 0.643)
const G_W_BEVEL: Color = Color(0.761, 0.914, 0.992)
const G_W_EDGE: Color = Color(0.098, 0.157, 0.227)
const G_W_LIP: Color = Color(0.525, 0.725, 0.863)
const G_W_F1: Color = Color(0.173, 0.271, 0.376)
const G_W_F2: Color = Color(0.125, 0.204, 0.294)
const G_W_ICE_L: Color = Color(0.455, 0.710, 0.875)
const G_W_ICE_M: Color = Color(0.267, 0.478, 0.655)
const G_W_ICE_D: Color = Color(0.106, 0.184, 0.278)
const G_W_CRK: Color = Color(0.086, 0.145, 0.216)
const G_W_GLOW: Color = Color(0.353, 0.933, 1.000)
const G_W_BK_A: Color = Color(0.090, 0.145, 0.216)
const G_W_BK_B: Color = Color(0.125, 0.200, 0.290)
const G_W_BK_C: Color = Color(0.208, 0.337, 0.455)
const G_W_BK_D: Color = Color(0.314, 0.514, 0.659)


static func _sample_hub_pixel(
	tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, checker: bool,
	south_walk: bool, north_wall: bool, west_wall: bool, east_wall: bool,
	acc_n: bool, acc_s: bool, acc_w: bool, acc_e: bool,
	pb_n: bool, pb_s: bool, pb_w: bool, pb_e: bool
) -> Color:
	var n: int = h & 31
	var col: Color = H_VOID_A

	match tile:
		ZoneData.TileType.VOID:
			var ripple: int = (lx + ly * 2 + (tx ^ ty) * 3) & 15
			col = H_VOID_A if n < 22 else H_VOID_B
			if ripple == 0 and n < 10:
				col = H_VOID_C
		ZoneData.TileType.FLOOR:
			var row_idx: int = ly >> 3
			var shift: int = 8 if (row_idx == 1) else 0
			var sx: int = (lx + shift) & 15
			var is_mortar: bool = (ly == 0 or ly == 8 or sx == 0)
			if is_mortar:
				col = H_FL_SEAM
				if n < 5 and (th & 3) == 0:
					col = H_FL_MOSS_D
			else:
				var stone_hash: int = _hash2(tx * 2 + (1 if sx >= 8 else 0), ty * 2 + row_idx, 911)
				col = H_FL_A if (stone_hash & 1) == 0 else H_FL_B
				if (stone_hash & 7) == 0:
					col = H_FL_WARM
				if ly == 1 or ly == 9 or sx == 1:
					col = H_FL_HI if n < 22 else col
				elif n == 0:
					col = H_FL_PEB
				elif n == 1 and (ly <= 2 or ly >= 14 or lx <= 2 or lx >= 14):
					col = H_FL_MOSS_L if (th & 1) == 0 else H_FL_MOSS_D
				elif n == 2 and (th & 15) == 0 and lx == 7 and ly == 4:
					col = H_FL_RIVET
		ZoneData.TileType.PATH:
			col = H_PT_A if checker else H_PT_B
			if lx == 0 or ly == 0 or (lx == 8 and ly < 8) or (ly == 8 and lx >= 8):
				col = H_PT_SEAM
			elif lx == 1 or ly == 1 or (lx == 9 and ly < 8) or (ly == 9 and lx >= 8):
				col = H_PT_HI
			elif (lx == 7 or lx == 8) and (ly == 7 or ly == 8):
				col = H_PT_CARV if ((tx + ty) & 1) == 0 else H_BRASS_D
			if n == 0:
				col = H_PT_HI
			elif n == 1:
				col = H_PT_CARV
			# Worn brass inlay borders along edges touching FLOOR
			var b_n: bool = pb_n and ly <= 1
			var b_s: bool = pb_s and ly >= 14
			var b_w: bool = pb_w and lx <= 1
			var b_e: bool = pb_e and lx >= 14
			if b_n or b_s or b_w or b_e:
				var outer_edge: bool = (pb_n and ly == 0) or (pb_s and ly == 15) or (pb_w and lx == 0) or (pb_e and lx == 15)
				if outer_edge:
					col = H_BRASS_D
				else:
					col = H_BRASS_B if ((lx + ly) & 3) == 0 else H_BRASS_M
			# Corner brass studs
			if (pb_n and pb_w and lx == 2 and ly == 2) or (pb_n and pb_e and lx == 13 and ly == 2):
				col = H_BRASS_B
			if (pb_s and pb_w and lx == 2 and ly == 13) or (pb_s and pb_e and lx == 13 and ly == 13):
				col = H_BRASS_B
		ZoneData.TileType.ACCENT:
			col = H_ACC_BG
			if lx == 0 or ly == 0 or lx == 15 or ly == 15:
				col = H_ACC_OUT
			elif lx == 1 or ly == 1 or lx == 14 or ly == 14:
				col = H_BRASS_M if ((lx + ly) & 3) != 0 else H_BRASS_B
			else:
				var cx_band: bool = lx == 7 or lx == 8
				var cy_band: bool = ly == 7 or ly == 8
				var on_runic_arm: bool = false
				if (acc_n and ly <= 8 and cx_band) or (acc_s and ly >= 7 and cx_band):
					on_runic_arm = true
				if (acc_w and lx <= 8 and cy_band) or (acc_e and lx >= 7 and cy_band):
					on_runic_arm = true
				var in_glow_halo: bool = false
				if (acc_n and ly <= 9 and (lx == 6 or lx == 9)) or (acc_s and ly >= 6 and (lx == 6 or lx == 9)):
					in_glow_halo = true
				if (acc_w and lx <= 9 and (ly == 6 or ly == 9)) or (acc_e and lx >= 6 and (ly == 6 or ly == 9)):
					in_glow_halo = true
				if (lx == 3 or lx == 12) and (ly == 3 or ly == 12):
					col = H_ACC_CYAN
				elif (lx == 7 or lx == 8) and (ly == 7 or ly == 8):
					col = H_ACC_CORE
				elif absi(lx - 7) + absi(ly - 7) == 3 and lx >= 4 and lx <= 11 and ly >= 4 and ly <= 11:
					col = H_ACC_CYAN
				elif on_runic_arm:
					col = H_ACC_CORE if ((lx + ly) & 3) == 0 else H_ACC_CYAN
				elif in_glow_halo:
					col = H_ACC_GLOW
				elif lx >= 4 and lx <= 11 and ly >= 4 and ly <= 11 and (lx == 4 or lx == 11 or ly == 4 or ly == 11):
					col = H_BRASS_D
		ZoneData.TileType.WALL:
			if south_walk:
				var wx: int = tx * 16 + lx
				var is_merlon: bool = ((wx + 2) % 8) < 5
				if ly <= 4:
					if ly == 0:
						col = H_W_EDGE
					elif ly <= 2 and not is_merlon:
						col = H_W_CREN
					else:
						col = H_W_TOP_B if is_merlon else H_W_TOP_A
						if ly == 4:
							col = H_W_BEVEL if is_merlon else H_W_LIP
				elif ly == 5:
					col = H_W_LIP if (lx % 4 != 0) else H_W_MORT
				else:
					var buttress: bool = (tx % 3 == 0) and (lx == 0 or lx == 1 or lx == 14 or lx == 15)
					var mort_h: bool = (ly == 10 or ly == 15)
					var mort_v: bool = (ly < 10 and ((lx + (tx & 1) * 4) % 8 == 0)) or (ly >= 10 and (lx % 8 == 0))
					if buttress:
						col = H_W_HI if (lx == 1 or lx == 14) else H_W_SHD
						if ly == 15:
							col = H_W_SHD
					elif mort_h or mort_v:
						col = H_W_MORT
					else:
						col = H_W_FACE_A if ly < 10 else H_W_FACE_B
						if (ly == 6 or ly == 11) and n < 22:
							col = H_W_HI
					if ly == 14 or ly == 15:
						col = H_W_SHD if mort_h else Color(col.r * 0.72, col.g * 0.74, col.b * 0.78)
					if n == 0 and ly > 6 and not buttress:
						col = H_W_MOSS
					# Periodic small brass/cyan bastion bracket
					if (tx % 4 == 2) and ly >= 8 and ly <= 11 and (lx == 7 or lx == 8):
						col = H_BRASS_M if (ly == 8 or ly == 11) else H_ACC_GLOW
			else:
				col = H_W_BK_A if checker else H_W_BK_B
				if lx == 0 or ly == 0:
					col = H_W_SHD
				elif n == 0:
					col = H_W_BK_C
				elif n == 1:
					col = H_W_BK_D

	return _apply_wall_ao(col, tile, lx, ly, north_wall, west_wall, east_wall, 0.66)


static func _sample_overworld_pixel(
	tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, checker: bool,
	south_walk: bool, north_wall: bool, west_wall: bool, east_wall: bool,
	acc_n: bool, acc_s: bool, acc_w: bool, acc_e: bool,
	pb_n: bool, pb_s: bool, pb_w: bool, pb_e: bool
) -> Color:
	var n: int = h & 31
	var col: Color = O_VOID_A

	match tile:
		ZoneData.TileType.VOID:
			col = O_VOID_A if n < 25 else O_VOID_B
		ZoneData.TileType.FLOOR:
			var patch: int = _hash2(tx >> 1, ty >> 1, 713) & 7
			if patch == 0:
				col = O_FL_P0A if checker else O_FL_P0B
			elif patch == 1:
				col = O_FL_P1A if checker else O_FL_P1B
			else:
				col = O_FL_A if checker else O_FL_B
			if n == 0:
				col = O_FL_GR1
			elif n == 1:
				col = O_FL_GR2
			elif n == 2:
				col = O_FL_DK
			elif n == 3:
				col = O_FL_PEB
			# Seeded wildflower / glowing amber fungal clusters
			if (th & 7) == 0:
				var fx: int = 3 + (th & 7)
				var fy: int = 3 + ((th >> 3) & 7)
				if lx == fx and ly == fy:
					col = O_FL_SP2
				elif (lx == fx + 1 and ly == fy) or (lx == fx and ly == fy + 1):
					col = O_FL_SP1
				elif lx == fx + 3 and ly == fy + 2:
					col = O_FL_FLW
			elif (th & 15) == 3 and lx == 11 and ly == 6:
				col = O_FL_FLW
		ZoneData.TileType.PATH:
			# Ruined cobblestone imperial highway
			var row_i: int = ly / 5
			var off_x: int = (row_i * 3) % 6
			var cx: int = (lx + off_x) % 6
			var cy: int = ly % 5
			var is_gap: bool = (cx == 0 or cy == 0)
			if is_gap:
				col = O_PT_MOSS if (n < 10) else O_PT_MORT
			else:
				var cob_h: int = _hash2(tx * 4 + ((lx + off_x) / 6), ty * 4 + row_i, 439)
				col = O_PT_A if (cob_h & 1) == 0 else O_PT_B
				if cy == 1 and cx <= 3:
					col = O_PT_HI
				elif n == 0 and (cob_h & 7) == 0:
					col = O_PT_BRASS
			var edge: bool = (pb_n and ly == 0) or (pb_s and ly == 15) or (pb_w and lx == 0) or (pb_e and lx == 15)
			if edge:
				col = O_PT_MOSS if ((lx + ly + th) & 3) != 0 else O_FL_B
			elif ((pb_n and ly == 1) or (pb_s and ly == 14) or (pb_w and lx == 1) or (pb_e and lx == 14)) and n < 8:
				col = O_PT_HI
		ZoneData.TileType.ACCENT:
			# Ancient brass-trimmed glowing rune stone
			col = O_ACC_BG
			if lx == 0 or ly == 0 or lx == 15 or ly == 15:
				col = O_ACC_OUT
			elif lx == 1 or ly == 1 or lx == 14 or ly == 14:
				col = O_ACC_STONE
				if (lx == 1 or lx == 14) and (ly == 1 or ly == 14):
					col = O_ACC_BRASS_B
			elif lx == 2 or ly == 2 or lx == 13 or ly == 13:
				col = O_ACC_BRASS_D if ((lx + ly) & 1) == 0 else O_ACC_BRASS_B
			else:
				var manhattan: int = absi(lx - 7) + absi(ly - 7)
				if (lx == 7 or lx == 8) and (ly == 7 or ly == 8):
					col = O_ACC_CORE
				elif manhattan == 4 or manhattan == 5:
					col = O_ACC_CYAN if ((lx + ly) & 1) == 0 else O_ACC_BRASS_D
				elif (acc_n and ly <= 7 and (lx == 7 or lx == 8)) or (acc_s and ly >= 8 and (lx == 7 or lx == 8)):
					col = O_ACC_CYAN
				elif (acc_w and lx <= 7 and (ly == 7 or ly == 8)) or (acc_e and lx >= 8 and (ly == 7 or ly == 8)):
					col = O_ACC_CYAN
				elif n == 0:
					col = O_FL_GR1
		ZoneData.TileType.WALL:
			if south_walk:
				if ly <= 4:
					col = O_W_TOP_A if n < 17 else O_W_TOP_B
					if ly == 4:
						col = O_W_BEVEL
					elif ly == 3 and ((lx + (tx & 1) * 2) % 5 == 0):
						col = O_W_AMB
					elif ly == 0:
						col = O_W_EDGE
				elif ly == 5 or ly == 6:
					col = O_W_LIP if ((lx + th) & 3) != 0 else O_W_MOSS
				else:
					var ridge: int = (lx + ly * 2 + th) & 7
					var ruin_block: bool = (ty + tx) % 2 == 0 and ly >= 7 and ly <= 12
					if ruin_block and (lx % 8 == 0 or ly == 10):
						col = O_W_DK
					else:
						col = O_W_F1 if ly < 11 else O_W_F2
						if ridge == 0:
							col = O_W_HI
						elif ridge == 3 or ly == 15:
							col = O_W_DK
					if n == 0 and ly > 7:
						col = O_W_MOSS
			else:
				col = O_W_BK_A if checker else O_W_BK_B
				if n == 0:
					col = O_W_BK_C
				elif n == 1:
					col = O_W_BK_D

	return _apply_wall_ao(col, tile, lx, ly, north_wall, west_wall, east_wall, 0.62)


static func _sample_dungeon_pixel(
	tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, checker: bool,
	south_walk: bool, north_wall: bool, west_wall: bool, east_wall: bool,
	acc_n: bool, acc_s: bool, acc_w: bool, acc_e: bool,
	pb_n: bool, pb_s: bool, pb_w: bool, pb_e: bool
) -> Color:
	var n: int = h & 31
	var col: Color = D_VOID_A

	match tile:
		ZoneData.TileType.VOID:
			col = D_VOID_A if n < 25 else D_VOID_B
		ZoneData.TileType.FLOOR:
			col = D_FL_A if checker else D_FL_B
			if lx == 0 or ly == 0:
				col = D_FL_SEAM
			elif (lx == 1 or ly == 1) and n < 18:
				col = D_FL_HI
			elif lx == 15 and ly == 15 and (th & 3) == 0:
				col = D_FL_COP
			# Fine violet specular cracks
			if (th & 3) == 0 and lx > 2 and lx < 13 and ly > 2 and ly < 13:
				if (lx == ly + (th & 1)) or (lx + ly == 15 and (th & 4) != 0):
					col = D_FL_CRK
			if n == 0:
				col = D_FL_SP1
			elif n == 1:
				col = D_FL_SP2
		ZoneData.TileType.PATH:
			# Royal red-violet runner carpet trimmed in tarnished gold
			var outer_edge: bool = (pb_n and ly == 0) or (pb_s and ly == 15) or (pb_w and lx == 0) or (pb_e and lx == 15)
			var gold_edge: bool = (pb_n and ly == 1) or (pb_s and ly == 14) or (pb_w and lx == 1) or (pb_e and lx == 14)
			var inner_line: bool = (pb_n and ly == 2) or (pb_s and ly == 13) or (pb_w and lx == 2) or (pb_e and lx == 13)
			if outer_edge:
				col = D_PT_EDGE
			elif gold_edge:
				col = D_GOLD_B if ((lx + ly) & 3) == 0 else D_GOLD_D
			elif inner_line:
				col = D_CARP_D
			else:
				col = D_CARP_A if checker else D_CARP_B
				var d_pat: int = absi(lx - 7) + absi(ly - 7)
				if d_pat == 5 or d_pat == 0:
					col = D_CARP_M
				elif lx == 0 or ly == 0:
					col = D_CARP_D
				if (lx == 7 or lx == 8) and (ly == 7 or ly == 8) and ((tx + ty) & 1) == 0:
					col = D_GOLD_D
		ZoneData.TileType.ACCENT:
			# Luminous cyan Tesla circuit conduits framed in copper borders
			col = D_ACC_BG
			if lx == 0 or ly == 0 or lx == 15 or ly == 15:
				col = D_ACC_SEAM
			elif lx == 1 or ly == 1 or lx == 14 or ly == 14:
				col = D_ACC_COP_B if ((lx + ly) & 3) == 0 else D_ACC_COP_D
			var cx_band: bool = lx == 7 or lx == 8
			var cy_band: bool = ly == 7 or ly == 8
			var glow: bool = false
			var core: bool = false
			if acc_n and ly <= 8 and cx_band:
				core = true
			if acc_s and ly >= 7 and cx_band:
				core = true
			if acc_w and lx <= 8 and cy_band:
				core = true
			if acc_e and lx >= 7 and cy_band:
				core = true
			if lx >= 6 and lx <= 9 and ly >= 6 and ly <= 9:
				if cx_band and cy_band:
					core = true
				else:
					glow = true
			if not core:
				if (acc_n and ly <= 9 and (lx == 6 or lx == 9)) or (acc_s and ly >= 6 and (lx == 6 or lx == 9)):
					glow = true
				if (acc_w and lx <= 9 and (ly == 6 or ly == 9)) or (acc_e and lx >= 6 and (ly == 6 or ly == 9)):
					glow = true
			if not acc_n and not acc_s and not acc_w and not acc_e:
				if cx_band and (ly >= 3 and ly <= 12):
					core = true
				elif cy_band and (lx >= 3 and lx <= 12):
					core = true
			if core:
				col = D_ACC_HI if ((lx + ly) & 3) == 0 else D_ACC_CORE
			elif glow:
				col = D_ACC_GLOW
			elif (lx == 3 or lx == 12) and (ly == 3 or ly == 12):
				col = D_ACC_COP_B
		ZoneData.TileType.WALL:
			if south_walk:
				if ly <= 4:
					col = D_W_TOP
					if ly == 4:
						col = D_W_BEVEL
					elif ly == 3:
						col = D_W_MID
					elif ly == 0:
						col = D_W_EDGE
				elif ly == 5:
					col = D_W_LIP
				else:
					# Ribbed gothic pilasters flanking every tile edge + recessed arch niche
					var is_pil: bool = (lx <= 2 or lx >= 13)
					var in_niche: bool = lx >= 5 and lx <= 10 and ly >= 7 and ly <= 13 and ((ly >= 9) or (absi(lx - 7) <= (ly - 6)))
					if is_pil:
						if lx == 0 or lx == 15:
							col = D_W_PIL_D
						elif lx == 1 or lx == 14:
							col = D_W_PIL_L
						else:
							col = D_W_MORT
					elif in_niche:
						col = D_W_NICHE
						if (tx % 2 == 0) and (lx == 7 or lx == 8) and ly >= 8 and ly <= 12:
							col = D_W_RUNE if ly != 8 else D_W_GOLD
					else:
						var mortar: bool = (ly == 10 or ly == 15)
						col = D_W_MORT if mortar else (D_W_F1 if ly < 11 else D_W_F2)
					# Vertical base shadow darkening
					if ly >= 13:
						var f: float = 0.80 if ly == 13 else (0.64 if ly == 14 else 0.50)
						col = Color(col.r * f, col.g * f, col.b * f, 1.0)
			else:
				col = D_W_BK_A if checker else D_W_BK_B
				if n == 0:
					col = D_W_BK_C
				elif n == 1:
					col = D_W_BK_D

	return _apply_wall_ao(col, tile, lx, ly, north_wall, west_wall, east_wall, 0.56)


static func _sample_foundry_pixel(
	tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, checker: bool,
	south_walk: bool, north_wall: bool, west_wall: bool, east_wall: bool,
	acc_n: bool, acc_s: bool, acc_w: bool, acc_e: bool,
	pb_n: bool, pb_s: bool, pb_w: bool, pb_e: bool
) -> Color:
	var n: int = h & 31
	var col: Color = F_VOID_A

	match tile:
		ZoneData.TileType.VOID:
			col = F_VOID_A if n < 23 else F_VOID_B
			if n == 0 and (th & 7) == 0:
				col = F_VOID_EMB
		ZoneData.TileType.FLOOR:
			var row_idx: int = ly >> 3
			var shift: int = 8 if (row_idx == 1) else 0
			var sx: int = (lx + shift) & 15
			var is_mortar: bool = (ly == 0 or ly == 8 or sx == 0)
			if is_mortar:
				col = F_FL_SEAM if n < 18 else F_FL_CRK
				if n == 0 and (th & 3) == 0:
					col = F_FL_EMBER
			else:
				var stone_hash: int = _hash2(tx * 2 + (1 if sx >= 8 else 0), ty * 2 + row_idx, 1301)
				col = F_FL_A if (stone_hash & 1) == 0 else F_FL_B
				if (stone_hash & 7) == 0:
					col = F_FL_WARM
				if ly == 1 or ly == 9 or sx == 1:
					col = F_FL_HI if n < 20 else col
				elif (th & 3) == 0 and lx > 3 and lx < 12 and ly > 2 and ly < 13:
					if lx == ly + (th & 1):
						col = F_FL_EMBER if n < 3 else F_FL_CRK
				if n == 0:
					col = F_FL_ASH
				elif n == 1 and (ly <= 2 or ly >= 14):
					col = F_FL_ASH
		ZoneData.TileType.PATH:
			# Iron grated bridge walkways with molten underglow and brass riveted rails
			var outer_edge: bool = (pb_n and ly == 0) or (pb_s and ly == 15) or (pb_w and lx == 0) or (pb_e and lx == 15)
			var rail_band: bool = (pb_n and ly <= 2) or (pb_s and ly >= 13) or (pb_w and lx <= 2) or (pb_e and lx >= 13)
			if outer_edge:
				col = F_ACC_IRON_D
			elif rail_band:
				var rivet: bool = ((lx == 2 or lx == 13) and (ly == 2 or ly == 13)) or ((pb_n and ly == 1 and (lx == 5 or lx == 10)) or (pb_s and ly == 14 and (lx == 5 or lx == 10)) or (pb_w and lx == 1 and (ly == 5 or ly == 10)) or (pb_e and lx == 14 and (ly == 5 or ly == 10)))
				if rivet:
					col = F_BRASS_B
				else:
					col = F_BRASS_M if ((lx + ly) & 3) != 0 else F_BRASS_D
			else:
				var bar_x: bool = (lx % 4) == 0
				var bar_y: bool = (ly % 4) == 0
				if bar_x or bar_y:
					col = F_PT_IRON_L if (bar_x and bar_y) else F_PT_IRON_M
					if (lx == 4 or lx == 12) and (ly == 4 or ly == 12):
						col = F_BRASS_D
				else:
					col = F_PT_GLOW if ((tx + ty + lx + ly) & 7) < 2 else F_PT_SLOT
					if n == 0:
						col = F_FL_EMBER
					elif (lx & 3) == 1 and (ly & 3) == 1:
						col = F_PT_IRON_D
		ZoneData.TileType.ACCENT:
			# Glowing molten lava/magma veins framed by forged dark iron
			col = F_ACC_BG
			if lx == 0 or ly == 0 or lx == 15 or ly == 15:
				col = F_ACC_IRON_D
			elif lx == 1 or ly == 1 or lx == 14 or ly == 14:
				col = F_ACC_IRON_L if ((lx + ly) & 3) == 0 else F_PT_IRON_M
			else:
				var cx_band: bool = lx >= 6 and lx <= 9
				var cy_band: bool = ly >= 6 and ly <= 9
				var inner_x: bool = lx == 7 or lx == 8
				var inner_y: bool = ly == 7 or ly == 8
				var lava_mid: bool = false
				var lava_hot: bool = false
				if acc_n and ly <= 9 and cx_band:
					lava_mid = true
					if inner_x and ly <= 8:
						lava_hot = true
				if acc_s and ly >= 6 and cx_band:
					lava_mid = true
					if inner_x and ly >= 7:
						lava_hot = true
				if acc_w and lx <= 9 and cy_band:
					lava_mid = true
					if inner_y and lx <= 8:
						lava_hot = true
				if acc_e and lx >= 6 and cy_band:
					lava_mid = true
					if inner_y and lx >= 7:
						lava_hot = true
				if lx >= 5 and lx <= 10 and ly >= 5 and ly <= 10:
					lava_mid = true
					if cx_band and cy_band:
						lava_hot = true
				if not acc_n and not acc_s and not acc_w and not acc_e:
					if (cx_band and ly >= 3 and ly <= 12) or (cy_band and lx >= 3 and lx <= 12):
						lava_mid = true
					if (inner_x and ly >= 4 and ly <= 11) or (inner_y and lx >= 4 and lx <= 11):
						lava_hot = true
				if lava_hot:
					col = F_ACC_CORE if (inner_x and inner_y and ((lx + ly + tx) & 1) == 0) else F_ACC_LAVA_B
				elif lava_mid:
					col = F_ACC_LAVA_M if ((lx + ly) & 3) != 0 else F_ACC_LAVA_D
				elif (lx == 3 or lx == 12) and (ly == 3 or ly == 12):
					col = F_BRASS_M
		ZoneData.TileType.WALL:
			if south_walk:
				var wx: int = tx * 16 + lx
				var is_buttress: bool = (wx % 8) < 2
				if ly <= 4:
					if ly == 0:
						col = F_W_EDGE
					elif ly == 4:
						col = F_W_BEVEL
					else:
						col = F_W_TOP_B if is_buttress else F_W_TOP_A
				elif ly == 5:
					col = F_W_LIP
				else:
					# Forged obsidian-iron wall plates with glowing molten ember crevices
					var is_pil: bool = lx <= 2 or lx >= 13
					var crevice: bool = (ly == 9 and lx >= 4 and lx <= 11) or ((lx == 7 or lx == 8) and ly >= 8 and ly <= 12 and (tx & 1) == 0)
					if is_pil:
						if lx == 0 or lx == 15:
							col = F_W_PIL_D
						elif lx == 1 or lx == 14:
							col = F_W_PIL_L
							if ly == 7 or ly == 11:
								col = F_BRASS_D
						else:
							col = F_W_MORT
					elif crevice:
						col = F_W_EMB_B if ((lx + ly + tx) & 3) == 0 else F_W_EMB_D
					else:
						var mortar: bool = (ly == 11 or ly == 15)
						col = F_W_MORT if mortar else (F_W_F1 if ly < 11 else F_W_F2)
						if n == 0 and ly < 13:
							col = F_FL_ASH
					if ly >= 13:
						var f: float = 0.78 if ly == 13 else (0.62 if ly == 14 else 0.48)
						col = Color(col.r * f, col.g * f, col.b * f, 1.0)
			else:
				col = F_W_BK_A if checker else F_W_BK_B
				if n == 0:
					col = F_W_BK_C
				elif n == 1 and (th & 3) == 0:
					col = F_W_BK_D

	return _apply_wall_ao(col, tile, lx, ly, north_wall, west_wall, east_wall, 0.56)


static func _sample_glacier_pixel(
	tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, checker: bool,
	south_walk: bool, north_wall: bool, west_wall: bool, east_wall: bool,
	acc_n: bool, acc_s: bool, acc_w: bool, acc_e: bool,
	pb_n: bool, pb_s: bool, pb_w: bool, pb_e: bool
) -> Color:
	var n: int = h & 31
	var col: Color = G_VOID_A

	match tile:
		ZoneData.TileType.VOID:
			col = G_VOID_A if n < 24 else G_VOID_B
			if n == 0 and ((lx + ly + tx) & 7) == 0:
				col = G_VOID_GLINT
		ZoneData.TileType.FLOOR:
			var row_idx: int = ly >> 3
			var shift: int = 8 if (row_idx == 1) else 0
			var sx: int = (lx + shift) & 15
			var is_mortar: bool = (ly == 0 or ly == 8 or sx == 0)
			if is_mortar:
				col = G_FL_SNOW if (n < 7 and (th & 1) == 0) else G_FL_SEAM
			else:
				var stone_hash: int = _hash2(tx * 2 + (1 if sx >= 8 else 0), ty * 2 + row_idx, 1777)
				col = G_FL_A if (stone_hash & 1) == 0 else G_FL_B
				if ly == 1 or ly == 9 or sx == 1:
					col = G_FL_HI if n < 22 else G_FL_SNOW
				elif (th & 3) == 0 and lx > 2 and lx < 13 and ly > 2 and ly < 13:
					if lx + ly == 14 + (th & 1):
						col = G_FL_CRK
				if n == 0:
					col = G_FL_GLINT
				elif n == 1:
					col = G_FL_SNOW
				elif n == 2:
					col = G_FL_PEB
		ZoneData.TileType.PATH:
			# Polished ice-marble cathedral avenues trimmed in bright silver
			var outer_edge: bool = (pb_n and ly == 0) or (pb_s and ly == 15) or (pb_w and lx == 0) or (pb_e and lx == 15)
			var silv_edge: bool = (pb_n and ly == 1) or (pb_s and ly == 14) or (pb_w and lx == 1) or (pb_e and lx == 14)
			if outer_edge:
				col = G_PT_EDGE
			elif silv_edge:
				col = G_SILV_B if ((lx + ly) & 3) == 0 else G_SILV_M
			else:
				col = G_PT_A if checker else G_PT_B
				if lx == 0 or ly == 0:
					col = G_SILV_D
				elif lx == 1 or ly == 1:
					col = G_PT_HI
				elif (lx + ly * 2 + (th & 7)) % 13 == 0:
					col = G_PT_VEIN
				if (lx == 7 or lx == 8) and (ly == 7 or ly == 8) and ((tx + ty) & 1) == 0:
					col = G_ACC_CYAN
				elif n == 0:
					col = G_PT_HI
			if (pb_n and pb_w and lx == 2 and ly == 2) or (pb_n and pb_e and lx == 13 and ly == 2):
				col = G_ACC_WHITE
			if (pb_s and pb_w and lx == 2 and ly == 13) or (pb_s and pb_e and lx == 13 and ly == 13):
				col = G_ACC_WHITE
		ZoneData.TileType.ACCENT:
			# Luminous crystalline cyan-blue Aether fissures
			col = G_ACC_BG
			if lx == 0 or ly == 0 or lx == 15 or ly == 15:
				col = G_ACC_EDGE
			elif lx == 1 or ly == 1 or lx == 14 or ly == 14:
				col = G_SILV_B if ((lx + ly) & 3) == 0 else G_ACC_SILV
			else:
				var cx_band: bool = lx == 7 or lx == 8
				var cy_band: bool = ly == 7 or ly == 8
				var core: bool = false
				var glow: bool = false
				if acc_n and ly <= 8 and cx_band:
					core = true
				if acc_s and ly >= 7 and cx_band:
					core = true
				if acc_w and lx <= 8 and cy_band:
					core = true
				if acc_e and lx >= 7 and cy_band:
					core = true
				if absi(lx - 7) + absi(ly - 7) <= 2:
					core = true
				elif absi(lx - 7) + absi(ly - 7) == 3:
					glow = true
				if not core:
					if (acc_n and ly <= 9 and (lx == 6 or lx == 9)) or (acc_s and ly >= 6 and (lx == 6 or lx == 9)):
						glow = true
					if (acc_w and lx <= 9 and (ly == 6 or ly == 9)) or (acc_e and lx >= 6 and (ly == 6 or ly == 9)):
						glow = true
				if not acc_n and not acc_s and not acc_w and not acc_e:
					if (cx_band and ly >= 3 and ly <= 12) or (cy_band and lx >= 3 and lx <= 12):
						core = true
					elif absi(lx - 7) + absi(ly - 7) == 4:
						glow = true
				if core:
					col = G_ACC_WHITE if ((lx == 7 or lx == 8) and (ly == 7 or ly == 8)) else (G_ACC_CORE if ((lx + ly) & 1) == 0 else G_ACC_CYAN)
				elif glow:
					col = G_ACC_GLOW
				elif (lx == 3 or lx == 12) and (ly == 3 or ly == 12):
					col = G_SILV_B
		ZoneData.TileType.WALL:
			if south_walk:
				var wx: int = tx * 16 + lx
				var jag: int = (wx * 3 + (th & 3)) % 5
				if ly <= 4:
					if ly == 0:
						col = G_W_EDGE
					elif ly == 4:
						col = G_W_BEVEL
					elif ly == 1 and jag == 0:
						col = G_W_BEVEL
					else:
						col = G_W_TOP_B if jag < 2 else G_W_TOP_A
				elif ly == 5:
					col = G_W_LIP
				else:
					# Faceted jagged blue-slate ice crystal wall with pale specular veins
					var shard_idx: int = (lx + (tx & 1) * 3) % 6
					if shard_idx == 0:
						col = G_W_CRK
					elif shard_idx == 1:
						col = G_W_ICE_L
					elif shard_idx == 2:
						col = G_W_ICE_M
					elif shard_idx == 3:
						col = G_W_F1
					elif shard_idx == 4:
						col = G_W_F2
					else:
						col = G_W_ICE_D
					if (lx == 4 or lx == 11) and ly >= 7 and ly <= 11 and (tx & 1) == 0:
						col = G_W_GLOW if ly == 9 else G_W_ICE_L
					if ly >= 13:
						var f: float = 0.80 if ly == 13 else (0.65 if ly == 14 else 0.52)
						col = Color(col.r * f, col.g * f, col.b * f, 1.0)
			else:
				col = G_W_BK_A if checker else G_W_BK_B
				if n == 0:
					col = G_W_BK_C
				elif n == 1:
					col = G_W_BK_D

	return _apply_wall_ao(col, tile, lx, ly, north_wall, west_wall, east_wall, 0.58)


static func _apply_wall_ao(
	col: Color, tile: int, lx: int, ly: int,
	north_wall: bool, west_wall: bool, east_wall: bool, mult: float
) -> Color:
	if tile == ZoneData.TileType.WALL or tile == ZoneData.TileType.VOID:
		return col
	var factor: float = 1.0
	if north_wall:
		if ly == 0:
			factor = minf(factor, mult * 0.78)
		elif ly == 1:
			factor = minf(factor, mult)
		elif ly == 2:
			factor = minf(factor, lerpf(mult, 1.0, 0.45))
		elif ly == 3:
			factor = minf(factor, lerpf(mult, 1.0, 0.78))
	if west_wall and lx == 0:
		factor = minf(factor, 0.78)
	elif west_wall and lx == 1:
		factor = minf(factor, 0.90)
	if east_wall and lx == 15:
		factor = minf(factor, 0.82)
	if factor >= 0.999:
		return col
	return Color(col.r * factor, col.g * factor, col.b * factor, col.a)


static func _hash2(x: int, y: int, seed_val: int) -> int:
	var n: int = (x * 374761393) + (y * 668265263) + (seed_val * 1442695041)
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return absi(n)


# =============================================================================
# PIXEL DRAWING PRIMITIVES
# =============================================================================

static func _new_img(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func _px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for dy: int in range(h):
		for dx: int in range(w):
			_px(img, x + dx, y + dy, c)


static func _ellipse(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	var min_x: int = maxi(0, int(floor(cx - rx - 1.0)))
	var max_x: int = mini(img.get_width() - 1, int(ceil(cx + rx + 1.0)))
	var min_y: int = maxi(0, int(floor(cy - ry - 1.0)))
	var max_y: int = mini(img.get_height() - 1, int(ceil(cy + ry + 1.0)))
	for y: int in range(min_y, max_y + 1):
		var dy: float = (float(y) - cy) / ry
		for x: int in range(min_x, max_x + 1):
			var dx: float = (float(x) - cx) / rx
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, c)


static func _line(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	var dx: int = absi(x1 - x0)
	var dy: int = -absi(y1 - y0)
	var sx: int = 1 if x0 < x1 else -1
	var sy: int = 1 if y0 < y1 else -1
	var err: int = dx + dy
	var cx: int = x0
	var cy: int = y0
	while true:
		_px(img, cx, cy, c)
		if cx == x1 and cy == y1:
			break
		var e2: int = 2 * err
		if e2 >= dy:
			err += dy
			cx += sx
		if e2 <= dx:
			err += dx
			cy += sy


static func _draw_ascii(img: Image, rows: Array[String], palette: Dictionary, ox: int = 0, oy: int = 0) -> void:
	for y: int in range(rows.size()):
		var row: String = rows[y]
		for x: int in range(row.length()):
			var ch: String = row[x]
			if ch == "." or ch == " ":
				continue
			if palette.has(ch):
				var col: Color = palette[ch] as Color
				_px(img, ox + x, oy + y, col)


static func _outline(img: Image, outline_col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var copy: Image = img.duplicate() as Image
	for y: int in range(h):
		for x: int in range(w):
			if copy.get_pixel(x, y).a > 0.1:
				continue
			var hit: bool = false
			if x > 0 and copy.get_pixel(x - 1, y).a > 0.5:
				hit = true
			elif x < w - 1 and copy.get_pixel(x + 1, y).a > 0.5:
				hit = true
			elif y > 0 and copy.get_pixel(x, y - 1).a > 0.5:
				hit = true
			elif y < h - 1 and copy.get_pixel(x, y + 1).a > 0.5:
				hit = true
			if hit:
				img.set_pixel(x, y, outline_col)


# =============================================================================
# WORLD & CHARACTER SPRITES
# =============================================================================

static func _build_sprite_image(sprite_id: String) -> Image:
	match sprite_id:
		"adventurer":
			return _spr_adventurer(0, 0, 0, 0, "idle", 0)
		"spore_crawler":
			return _spr_spore_crawler(0, 0, 0, false)
		"void_acolyte":
			return _spr_void_acolyte(0, 0, 0, false)
		"coil_drone":
			return _spr_coil_drone(0, 0, false, false)
		"boss_archon":
			return _spr_boss_archon(0, 0, 0, false)
		"boss_matriarch":
			return _spr_boss_matriarch(0, 0, 0, false)
		"boss_colossus":
			return _spr_boss_colossus(0, 0, 0, false)
		"boss_seraph":
			return _spr_boss_seraph(0, 0, 0, false)
		"shadow_clone":
			return _spr_shadow_clone(0, 0, 0, 0)
		"turret":
			return _spr_turret(0, 0, false)
		"waypoint":
			return _spr_waypoint()
		"fountain":
			return _spr_fountain()
		"dispenser":
			return _spr_dispenser()
		"portal":
			return _spr_portal()
		"chest_closed":
			return _spr_chest_closed()
		"chest_open":
			return _spr_chest_open()
		"prop_tree":
			return _spr_prop_tree()
		"prop_crystal":
			return _spr_prop_crystal()
		"prop_obelisk":
			return _spr_prop_obelisk()
		"prop_pillar":
			return _spr_prop_pillar()
		"prop_arch":
			return _spr_prop_arch()
		"prop_brazier":
			return _spr_prop_brazier(0)
		"prop_pylon":
			return _spr_prop_pylon(0)
		"prop_forge":
			return _spr_prop_forge(0)
		"prop_ice_spire":
			return _spr_prop_ice_spire(0)
		"proj_void":
			return _spr_proj_void()
		"proj_tech":
			return _spr_proj_tech()
		"proj_wave":
			return _spr_proj_wave()
		"proj_holy":
			return _spr_proj_holy()
		"proj_arcane":
			return _spr_proj_arcane()
		"proj_shuriken":
			return _spr_proj_shuriken()
		"proj_spore":
			return _spr_proj_spore()
		"proj_magma":
			return _spr_proj_magma()
		"proj_ice":
			return _spr_proj_ice()
		"proj_boomerang":
			return _spr_proj_boomerang()
		"shadow":
			return _spr_shadow()
		_:
			return _spr_fallback()


static func _build_animation_images(sid: String, anim_name: String) -> Array[Image]:
	var frames: Array[Image] = []
	match sid:
		"adventurer":
			match anim_name:
				"idle":
					frames.append(_spr_adventurer(0, 0, 0, 0, "idle", 0))
					frames.append(_spr_adventurer(1, 0, 0, 0, "idle", 1))
					frames.append(_spr_adventurer(1, -1, 0, 0, "idle", 2))
					frames.append(_spr_adventurer(-1, 0, 0, 0, "idle", 1))
				"walk":
					frames.append(_spr_adventurer(-1, 0, 1, -1, "walk", 0))
					frames.append(_spr_adventurer(0, -1, 0, 0, "walk", 1))
					frames.append(_spr_adventurer(1, 0, 2, 1, "walk", 0))
					frames.append(_spr_adventurer(0, -1, 0, 0, "walk", 1))
				"attack":
					frames.append(_spr_adventurer(-2, 1, 1, -1, "attack", 0))
					frames.append(_spr_adventurer(2, 0, 2, 2, "attack", 1))
					frames.append(_spr_adventurer(1, 0, 2, 1, "attack", 2))
				"dash":
					frames.append(_spr_adventurer(-2, 1, 1, -1, "dash", 0))
					frames.append(_spr_adventurer(-3, 0, 2, -1, "dash", 1))
				"cast":
					frames.append(_spr_adventurer(0, -1, 0, 1, "cast", 0))
					frames.append(_spr_adventurer(1, -1, 0, 2, "cast", 1))
		"spore_crawler":
			match anim_name:
				"idle":
					frames.append(_spr_spore_crawler(0, 0, 0, false))
					frames.append(_spr_spore_crawler(-1, 0, 1, false))
				"walk":
					frames.append(_spr_spore_crawler(0, 1, 0, false))
					frames.append(_spr_spore_crawler(-1, 2, 1, false))
					frames.append(_spr_spore_crawler(0, 3, 0, false))
					frames.append(_spr_spore_crawler(-1, 0, 1, false))
				"attack":
					frames.append(_spr_spore_crawler(1, 1, 0, false))
					frames.append(_spr_spore_crawler(-1, 2, 2, true))
		"void_acolyte":
			match anim_name:
				"idle":
					frames.append(_spr_void_acolyte(0, 0, 0, false))
					frames.append(_spr_void_acolyte(-1, 1, 1, false))
					frames.append(_spr_void_acolyte(0, -1, 2, false))
				"walk":
					frames.append(_spr_void_acolyte(0, -1, 0, false))
					frames.append(_spr_void_acolyte(-1, -2, 1, false))
					frames.append(_spr_void_acolyte(0, 0, 2, false))
				"cast":
					frames.append(_spr_void_acolyte(-1, 0, 1, false))
					frames.append(_spr_void_acolyte(-1, 1, 2, true))
		"coil_drone":
			match anim_name:
				"idle":
					frames.append(_spr_coil_drone(0, 0, false, false))
					frames.append(_spr_coil_drone(-1, 1, false, false))
					frames.append(_spr_coil_drone(0, 2, false, false))
					frames.append(_spr_coil_drone(1, 3, false, false))
				"walk":
					frames.append(_spr_coil_drone(0, 0, true, false))
					frames.append(_spr_coil_drone(-1, 1, true, false))
					frames.append(_spr_coil_drone(0, 2, true, false))
					frames.append(_spr_coil_drone(-1, 3, true, false))
				"attack":
					frames.append(_spr_coil_drone(0, 1, false, false))
					frames.append(_spr_coil_drone(-1, 2, false, true))
		"boss_archon":
			match anim_name:
				"idle":
					frames.append(_spr_boss_archon(0, 0, 0, false))
					frames.append(_spr_boss_archon(-1, 1, 1, false))
					frames.append(_spr_boss_archon(-1, 0, 2, false))
					frames.append(_spr_boss_archon(0, -1, 3, false))
				"walk":
					frames.append(_spr_boss_archon(0, -1, 0, false))
					frames.append(_spr_boss_archon(-1, -2, 1, false))
					frames.append(_spr_boss_archon(0, -1, 2, false))
					frames.append(_spr_boss_archon(1, 0, 3, false))
				"cast":
					frames.append(_spr_boss_archon(0, 0, 1, false))
					frames.append(_spr_boss_archon(0, 0, 2, true))
		"boss_matriarch":
			match anim_name:
				"idle":
					frames.append(_spr_boss_matriarch(0, 0, 0, false))
					frames.append(_spr_boss_matriarch(-1, 0, 1, false))
					frames.append(_spr_boss_matriarch(-1, 0, 2, false))
					frames.append(_spr_boss_matriarch(0, 0, 3, false))
				"walk":
					frames.append(_spr_boss_matriarch(0, 1, 0, false))
					frames.append(_spr_boss_matriarch(-1, 2, 1, false))
					frames.append(_spr_boss_matriarch(0, 3, 2, false))
					frames.append(_spr_boss_matriarch(-1, 0, 3, false))
				"cast":
					frames.append(_spr_boss_matriarch(1, 0, 1, false))
					frames.append(_spr_boss_matriarch(-1, 0, 2, true))
		"boss_colossus":
			match anim_name:
				"idle":
					frames.append(_spr_boss_colossus(0, 0, 0, false))
					frames.append(_spr_boss_colossus(-1, 0, 1, false))
					frames.append(_spr_boss_colossus(-1, 0, 2, false))
					frames.append(_spr_boss_colossus(0, 0, 3, false))
				"walk":
					frames.append(_spr_boss_colossus(0, 1, 0, false))
					frames.append(_spr_boss_colossus(-1, 2, 1, false))
					frames.append(_spr_boss_colossus(0, 3, 2, false))
					frames.append(_spr_boss_colossus(-1, 0, 3, false))
				"cast":
					frames.append(_spr_boss_colossus(-1, 0, 1, false))
					frames.append(_spr_boss_colossus(0, 0, 2, true))
		"boss_seraph":
			match anim_name:
				"idle":
					frames.append(_spr_boss_seraph(0, 0, 0, false))
					frames.append(_spr_boss_seraph(-1, 1, 1, false))
					frames.append(_spr_boss_seraph(-1, 0, 2, false))
					frames.append(_spr_boss_seraph(0, -1, 3, false))
				"walk":
					frames.append(_spr_boss_seraph(0, -1, 0, false))
					frames.append(_spr_boss_seraph(-1, -2, 1, false))
					frames.append(_spr_boss_seraph(0, -1, 2, false))
					frames.append(_spr_boss_seraph(1, 0, 3, false))
				"cast":
					frames.append(_spr_boss_seraph(-1, 0, 1, false))
					frames.append(_spr_boss_seraph(-1, 0, 2, true))
		"shadow_clone":
			match anim_name:
				"idle":
					frames.append(_spr_shadow_clone(0, 0, 0, 0))
					frames.append(_spr_shadow_clone(1, 0, 0, 0))
					frames.append(_spr_shadow_clone(1, -1, 0, 0))
					frames.append(_spr_shadow_clone(-1, 0, 0, 0))
				"walk":
					frames.append(_spr_shadow_clone(-1, 0, 1, 0))
					frames.append(_spr_shadow_clone(0, -1, 0, 0))
					frames.append(_spr_shadow_clone(1, 0, 2, 0))
					frames.append(_spr_shadow_clone(0, -1, 0, 0))
				"attack":
					frames.append(_spr_shadow_clone(-1, 0, 1, 1))
					frames.append(_spr_shadow_clone(2, 0, 2, 2))
		"turret":
			match anim_name:
				"idle":
					frames.append(_spr_turret(0, 0, false))
					frames.append(_spr_turret(1, 0, false))
				"attack":
					frames.append(_spr_turret(1, -2, false))
					frames.append(_spr_turret(2, 1, true))
		"prop_brazier":
			match anim_name:
				"idle":
					frames.append(_spr_prop_brazier(0))
					frames.append(_spr_prop_brazier(1))
					frames.append(_spr_prop_brazier(2))
					frames.append(_spr_prop_brazier(3))
		"prop_pylon":
			match anim_name:
				"idle":
					frames.append(_spr_prop_pylon(0))
					frames.append(_spr_prop_pylon(1))
					frames.append(_spr_prop_pylon(2))
					frames.append(_spr_prop_pylon(3))
		"prop_forge":
			match anim_name:
				"idle":
					frames.append(_spr_prop_forge(0))
					frames.append(_spr_prop_forge(1))
					frames.append(_spr_prop_forge(2))
					frames.append(_spr_prop_forge(3))
		"prop_ice_spire":
			match anim_name:
				"idle":
					frames.append(_spr_prop_ice_spire(0))
					frames.append(_spr_prop_ice_spire(1))
					frames.append(_spr_prop_ice_spire(2))
					frames.append(_spr_prop_ice_spire(3))
	return frames


static func _spr_adventurer(cape_dx: int, body_dy: int, leg_phase: int, arm_phase: int, pose: String, flash: int) -> Image:
	# 24x24 Medieval-tech wanderer of Petrichor:
	# steel pauldrons, royal slate-blue cape w/ brass clasp, glowing teal visor, leather belt w/ arcane buckle
	var img: Image = _new_img(24, 24)
	var steel_d: Color = Color("#31424d")
	var steel_m: Color = Color("#65808f")
	var steel_l: Color = Color("#a8c4d1")
	var cape_d: Color = Color("#1e324f")
	var cape_m: Color = Color("#2f5380")
	var cape_l: Color = Color("#4d7ab0")
	var brass_d: Color = Color("#94681c")
	var brass_m: Color = Color("#d9a232")
	var brass_b: Color = Color("#ffe375")
	var leather_d: Color = Color("#422a1b")
	var leather_l: Color = Color("#734c31")
	var visor_d: Color = Color("#1bb2bf")
	var visor_m: Color = Color("#36edf5")
	var visor_c: Color = Color("#d9ffff")
	var blade_w: Color = Color("#e3f7fa")
	var blade_s: Color = Color("#7da6b5")
	var violet: Color = Color("#c266ff")

	var ox: int = 1 if (pose == "dash" or (pose == "attack" and flash == 1)) else 0
	var lean_x: int = 1 if pose == "dash" else 0
	var hy: int = body_dy
	var ty: int = body_dy

	if pose == "dash":
		# Trailing cyan & gold Aether speed streaks
		_line(img, 1, 7 + hy, 6, 7 + hy, visor_m)
		_line(img, 2, 11 + hy, 7, 11 + hy, brass_b)
		_line(img, 1, 15 + hy, 6, 15 + hy, visor_d)
		if flash == 1:
			_px(img, 1, 9 + hy, visor_c)
			_px(img, 3, 13 + hy, brass_b)
			_line(img, 1, 18, 5, 18, visor_m)

	# 1. Back royal slate-blue cape (flowing dynamically with cape_dx)
	var cx_l: int = clampi(5 + cape_dx + ox - lean_x, 1, 10)
	var cx_r: int = clampi(18 + cape_dx + ox, 13, 22)
	for y: int in range(8 + ty, 19 + ty):
		var spread: int = (y - 8 - ty) >> 2
		var lx: int = clampi(cx_l - spread + (1 if pose == "dash" and y > 13 else 0), 1, 11)
		var rx: int = clampi(cx_r + spread - (2 if pose == "dash" else 0), 12, 22)
		for x: int in range(lx, rx + 1):
			var c: Color = cape_m
			if x == lx or y >= 17 + ty:
				c = cape_d
			elif x == lx + 1 or (x == rx - 1 and y < 14 + ty):
				c = cape_l
			elif (x + y) % 5 == 0:
				c = cape_d
			_px(img, x, y, c)
	# Brass cape hem pip
	_px(img, clampi(cx_l + 1, 1, 22), 18 + ty, brass_d)
	_px(img, clampi(cx_r - 1, 1, 22), 18 + ty, brass_d)

	# 2. Armored legs & leather-cuffed boots (stride varies clearly)
	var l_dy: int = 0
	var r_dy: int = 0
	var l_dx: int = 0
	var r_dx: int = 0
	if leg_phase == 1:
		l_dx = -1
		r_dx = 1
		l_dy = -1
		r_dy = 0
	elif leg_phase == 2:
		l_dx = 1
		r_dx = -1
		l_dy = 0
		r_dy = -1
	if pose == "dash":
		l_dx = -2
		r_dx = 1
		l_dy = -1
		r_dy = -1
	elif pose == "attack" and flash == 0:
		l_dx = -1
		r_dx = 1
	elif pose == "attack" and flash == 1:
		l_dx = -2
		r_dx = 2

	# Left leg
	var llx: int = clampi(9 + l_dx + ox, 2, 19)
	_rect(img, llx, 15 + l_dy, 3, 4, steel_d)
	_px(img, llx + 1, 15 + l_dy, steel_l)
	_px(img, llx + 1, 16 + l_dy, steel_m)
	_rect(img, llx, 19 + l_dy, 3, 1, brass_m)
	_rect(img, clampi(llx - 1, 1, 20), 20 + l_dy, 4, 2, leather_d)
	_px(img, llx, 20 + l_dy, leather_l)

	# Right leg
	var rlx: int = clampi(13 + r_dx + ox, 3, 19)
	_rect(img, rlx, 15 + r_dy, 3, 4, steel_d)
	_px(img, rlx + 1, 15 + r_dy, steel_l)
	_px(img, rlx + 1, 16 + r_dy, steel_m)
	_rect(img, rlx, 19 + r_dy, 3, 1, brass_m)
	_rect(img, rlx, 20 + r_dy, 4, 2, leather_d)
	_px(img, rlx + 2, 20 + r_dy, leather_l)

	# 3. Torso cuirass, royal blue tabard, leather belt & arcane glowing buckle
	var bx: int = 8 + ox
	_rect(img, bx, 8 + ty, 8, 7, steel_d)
	_rect(img, bx + 1, 9 + ty, 6, 4, steel_m)
	_line(img, bx + 1, 9 + ty, bx + 3, 9 + ty, steel_l)
	# Royal slate-blue tabard strip down center
	_rect(img, bx + 3, 9 + ty, 2, 8, cape_m)
	_px(img, bx + 3, 10 + ty, cape_l)
	_rect(img, bx + 3, 16 + ty, 2, 1, brass_m)
	# Leather belt
	_rect(img, bx, 13 + ty, 8, 2, leather_d)
	_px(img, bx + 1, 13 + ty, leather_l)
	_px(img, bx + 6, 13 + ty, leather_l)
	# Arcane glowing belt buckle
	var buckle_col: Color = visor_m if (flash != 2) else visor_c
	_rect(img, bx + 3, 13 + ty, 2, 2, brass_m)
	_px(img, bx + 3, 13 + ty, brass_b)
	_px(img, bx + 4, 14 + ty, buckle_col)
	if pose == "cast":
		_px(img, bx + 3, 14 + ty, visor_c)

	# 4. Steel shoulder pauldrons with brass trim + clasp
	_rect(img, bx - 3, 8 + ty, 4, 3, steel_m)
	_rect(img, bx - 2, 8 + ty, 3, 1, steel_l)
	_line(img, bx - 3, 8 + ty, bx - 3, 10 + ty, brass_m)
	_px(img, bx - 2, 8 + ty, brass_b)
	_rect(img, bx + 7, 8 + ty, 4, 3, steel_m)
	_rect(img, bx + 7, 8 + ty, 3, 1, steel_l)
	_line(img, bx + 10, 8 + ty, bx + 10, 10 + ty, brass_m)
	_px(img, bx + 9, 8 + ty, brass_b)
	# Brass cloak clasp at gorget
	_rect(img, bx + 2, 8 + ty, 4, 1, brass_m)
	_px(img, bx + 3, 8 + ty, brass_b)
	_px(img, bx + 4, 8 + ty, brass_b)

	# 5. Gauntleted arms & weapon stance
	var la_y: int = 11 + ty + (1 if arm_phase < 0 else (-1 if pose == "cast" else 0))
	var ra_y: int = 11 + ty + (-1 if arm_phase > 0 else (-1 if pose == "cast" else 0))
	if pose == "cast":
		# Raised arms gathering tri-arcane glow
		_rect(img, bx - 3, 6 + ty, 2, 3, steel_m)
		_px(img, bx - 3, 5 + ty, brass_b)
		_rect(img, bx + 9, 6 + ty, 2, 3, steel_m)
		_px(img, bx + 10, 5 + ty, brass_b)
		# Tri-arcane orbiting sparks (cyan, gold, violet)
		var g_col1: Color = visor_c if flash == 1 else visor_m
		var g_col2: Color = brass_b if flash == 1 else brass_m
		_px(img, bx - 4, 4 + ty, g_col1)
		_px(img, bx + 11, 4 + ty, g_col2)
		_px(img, bx + 3, maxi(1, 0 + ty), violet if flash == 0 else visor_c)
		_px(img, bx + 4, maxi(1, 0 + ty), brass_b)
		if flash == 1:
			_px(img, bx - 5, 6 + ty, violet)
			_px(img, bx + 12, 6 + ty, visor_m)
			_px(img, bx - 4, 12 + ty, brass_b)
			_px(img, bx + 11, 12 + ty, violet)
			_px(img, bx - 3, 3 + ty, visor_c)
			_px(img, bx + 10, 3 + ty, violet)
	else:
		_rect(img, bx - 2, la_y, 2, 3, steel_d)
		_px(img, bx - 2, la_y + 2, leather_l)
		_rect(img, bx + 8, ra_y, 2, 3, steel_d)
		_px(img, bx + 9, ra_y + 2, leather_l)

	# Sword / slash by pose
	if pose == "attack":
		if flash == 0:
			# Windup blade pulled high-left
			_line(img, bx - 2, 10 + ty, bx - 5, 4 + ty, blade_s)
			_line(img, bx - 1, 10 + ty, bx - 4, 4 + ty, blade_w)
			_px(img, bx - 2, 11 + ty, brass_b)
		elif flash == 1:
			# Forward lunge bright arc strike flash
			_line(img, bx + 9, 10 + ty, 22, 6 + ty, blade_w)
			_line(img, bx + 9, 11 + ty, 22, 7 + ty, visor_m)
			_line(img, 19, 3, 22, 12, brass_b)
			_line(img, 20, 4, 22, 11, visor_c)
			_px(img, 18, 2, visor_m)
			_px(img, 19, 14, visor_m)
		else:
			# Recovery lowered blade
			_line(img, bx + 9, 12 + ty, 21, 16 + ty, blade_s)
			_line(img, bx + 9, 13 + ty, 21, 17 + ty, blade_w)
			_px(img, 20, 15, visor_m)
	elif pose != "cast":
		# Resting blade edge glimpsed on right hip
		_line(img, bx + 9, 13 + ty, bx + 11, 18 + ty, blade_s)
		_px(img, bx + 11, 18 + ty, blade_w)
		_px(img, bx + 9, 12 + ty, brass_m)

	# 6. Medieval-tech sallet helm + brass ridge + glowing teal visor
	var hx: int = 8 + ox + lean_x
	_rect(img, hx + 1, 2 + hy, 6, 5, steel_m)
	_rect(img, hx + 2, 2 + hy, 4, 1, steel_l)
	_rect(img, hx + 1, 3 + hy, 2, 2, steel_l)
	# Hooded slate-blue trim & brass crest finial
	_line(img, hx + 3, 1 + hy, hx + 4, 1 + hy, brass_m)
	_px(img, hx + 4, 1 + hy, brass_b)
	_rect(img, hx + 1, 7 + hy, 6, 1, steel_d)
	_px(img, hx, 3 + hy, steel_d)
	_px(img, hx, 4 + hy, steel_d)
	_px(img, hx + 7, 3 + hy, steel_d)
	_px(img, hx + 7, 4 + hy, steel_d)
	# Dark eye slit + glowing teal visor pulse
	_rect(img, hx + 1, 5 + hy, 6, 2, Color("#182029"))
	var vc: Color = visor_c if (flash >= 2 or (pose == "attack" and flash == 1) or (pose == "cast" and flash == 1)) else (visor_m if flash == 1 else visor_d)
	_px(img, hx + 2, 5 + hy, vc)
	_px(img, hx + 3, 5 + hy, visor_c)
	_px(img, hx + 4, 5 + hy, visor_c if flash != 0 else visor_m)
	_px(img, hx + 5, 5 + hy, vc)
	_px(img, hx + 2, 6 + hy, visor_d)
	_px(img, hx + 5, 6 + hy, visor_d)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_spore_crawler(cap_dy: int, walk_step: int, mouth_flare: int, lunge: bool) -> Image:
	# 18x18 Alien mushroom beast with glowing amber spores
	var img: Image = _new_img(18, 18)
	var cap_d: Color = Color("#7a371c")
	var cap_m: Color = Color("#c76220")
	var spore_m: Color = Color("#f0a22e")
	var spore_b: Color = Color("#ffe375")
	var gill_d: Color = Color("#362647")
	var gill_l: Color = Color("#583f73")
	var stalk_d: Color = Color("#3a6e63")
	var stalk_l: Color = Color("#5ea38c")
	var eye_c: Color = Color("#ffe866") if not lunge else Color("#fff8b0")

	var ox: int = 1 if lunge else 0
	var cy: float = 5.5 + float(cap_dy)

	# 4 scuttling legs with clear alternating step
	var off0: int = -1 if (walk_step == 0 or walk_step == 1) else 0
	var off1: int = -1 if (walk_step == 1 or walk_step == 2) else 0
	var off2: int = -1 if (walk_step == 2 or walk_step == 3) else 0
	var off3: int = -1 if (walk_step == 3 or walk_step == 0) else 0
	_line(img, 4 + ox, 11, 2 + ox, 14 + off0, stalk_d)
	_line(img, 6 + ox, 12, 5 + ox, 15 + off1, stalk_d)
	_line(img, 11 + ox, 12, 12 + ox, 15 + off2, stalk_d)
	_line(img, 13 + ox, 11, 15 + ox, 14 + off3, stalk_d)

	# Alien stalk body & fierce eyes
	_ellipse(img, 8.5 + float(ox), 10.5, 4.0, 2.8, stalk_d)
	_ellipse(img, 8.5 + float(ox), 10.0, 3.0, 1.8, stalk_l)
	_px(img, 6 + ox, 10, eye_c)
	_px(img, 11 + ox, 10, eye_c)
	if mouth_flare > 0:
		_rect(img, 7 + ox, 11, 3, 2, Color("#241219"))
		_px(img, 8 + ox, 11, spore_b if mouth_flare == 2 else spore_m)

	# Purple gill underside
	_ellipse(img, 8.5 + float(ox), cy + 2.8, 6.2, 1.6, gill_d)
	for gx: int in range(4, 14, 2):
		_px(img, gx + ox, int(cy) + 3, gill_l)

	# Thick amber spotted mushroom cap
	_ellipse(img, 8.5 + float(ox), cy, 7.2, 4.2, cap_d)
	_ellipse(img, 8.5 + float(ox), cy - 0.5, 6.2, 3.2, cap_m)
	# Glowing amber spore pustules
	var sp_col: Color = spore_b if mouth_flare >= 1 else spore_m
	_rect(img, 5 + ox, int(cy) - 2, 2, 2, sp_col)
	_px(img, 5 + ox, int(cy) - 2, spore_b)
	_rect(img, 10 + ox, int(cy) - 3, 2, 2, spore_m)
	_px(img, 11 + ox, int(cy) - 3, spore_b)
	_px(img, 13 + ox, int(cy), sp_col)
	_px(img, 3 + ox, int(cy), spore_m)

	if lunge:
		# Bursting glowing spore flare puff
		_px(img, 15, 4, spore_b)
		_px(img, 16, 6, spore_m)
		_px(img, 2, 3, spore_m)
		_px(img, 1, 6, spore_b)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_void_acolyte(bob_dy: int, sway_dx: int, rune_phase: int, cast_flare: bool) -> Image:
	# 20x24 Hooded dark-magic cultist with purple floating rune
	var img: Image = _new_img(20, 24)
	var robe_d: Color = Color("#2a1640")
	var robe_m: Color = Color("#4e2973")
	var robe_l: Color = Color("#7d48ad")
	var gold: Color = Color("#d9a232")
	var void_p: Color = Color("#a94ff7")
	var white_v: Color = Color("#f0ccff")
	var cowl: Color = Color("#190c26")

	var y0: int = bob_dy
	var cx: int = 9

	# Flowing lower robe hem with gentle sway
	for y: int in range(10 + y0, 22 + y0):
		var t: float = float(y - 10 - y0) / 11.0
		var hw: int = 3 + int(round(t * 2.5))
		var rx: int = cx + int(round(float(sway_dx) * t))
		for x: int in range(rx - hw, rx + hw + 1):
			var c: Color = robe_m
			if x == rx - hw or x == rx + hw:
				c = robe_d
			elif x == rx - hw + 1:
				c = robe_l
			elif x == rx and y < 18 + y0:
				c = gold if (y % 3 == 0) else robe_d
			if y >= 20 + y0 and (x == rx - hw + 1 or x == rx + hw - 1):
				c = gold
			_px(img, x, y, c)
	# Split lower hem tip
	_px(img, cx + sway_dx, 21 + y0, Color(0, 0, 0, 0))

	# Raised sleeves in cast
	if cast_flare:
		_line(img, cx - 3, 10 + y0, cx - 7, 7 + y0, robe_m)
		_line(img, cx - 3, 11 + y0, cx - 7, 8 + y0, robe_l)
		_line(img, cx + 3, 10 + y0, cx + 7, 7 + y0, robe_m)
		_line(img, cx + 3, 11 + y0, cx + 7, 8 + y0, robe_l)
		_px(img, cx - 7, 6 + y0, white_v)
		_px(img, cx + 7, 6 + y0, white_v)

	# Shoulder mantle & gold clasp
	_ellipse(img, float(cx), 9.5 + float(y0), 4.8, 2.2, robe_m)
	_line(img, cx - 3, 8 + y0, cx + 3, 8 + y0, gold)

	# Pointed cultist hood & glowing eyes inside dark cowl
	_ellipse(img, float(cx), 5.5 + float(y0), 3.6, 3.8, robe_m)
	_px(img, cx, 1 + y0, robe_l)
	_rect(img, cx - 1, 2 + y0, 3, 1, robe_l)
	_ellipse(img, float(cx), 5.8 + float(y0), 2.3, 2.5, cowl)
	var eye_c: Color = white_v if cast_flare else void_p
	_px(img, cx - 1, 6 + y0, eye_c)
	_px(img, cx + 1, 6 + y0, eye_c)
	if cast_flare:
		_px(img, cx - 1, 5 + y0, void_p)
		_px(img, cx + 1, 5 + y0, void_p)

	# Orbiting floating violet rune
	var rx_orb: int = 16 if rune_phase == 0 else (15 if rune_phase == 1 else 16)
	var ry_orb: int = 7 + y0 + (1 if rune_phase == 1 else (-1 if rune_phase == 2 else 0))
	_px(img, rx_orb, ry_orb - 1, void_p)
	_px(img, rx_orb - 1, ry_orb, void_p)
	_px(img, rx_orb + 1, ry_orb, void_p)
	_px(img, rx_orb, ry_orb + 1, void_p)
	_px(img, rx_orb, ry_orb, white_v)

	if cast_flare:
		# Bright violet cast energy ring
		for ang_i: int in range(0, 12):
			var a: float = float(ang_i) * (TAU / 12.0)
			var gx: int = cx + int(round(cos(a) * 6.5))
			var gy: int = 9 + y0 + int(round(sin(a) * 6.0))
			_px(img, gx, gy, white_v if (ang_i & 1) == 0 else void_p)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_coil_drone(bob_dy: int, spark_phase: int, tilted: bool, overcharge: bool) -> Image:
	# 18x18 Floating biomechanical Tesla drone with cyan arc
	var img: Image = _new_img(18, 18)
	var brass_d: Color = Color("#6e4c23")
	var brass_l: Color = Color("#d1a141")
	var slate_d: Color = Color("#384a54")
	var slate_m: Color = Color("#6b8391")
	var slate_l: Color = Color("#a5c2cf")
	var cyan_d: Color = Color("#139ab5")
	var cyan_b: Color = Color("#4ef2ff")
	var spark_w: Color = Color("#e8ffff")

	var cy: float = 8.5 + float(bob_dy)
	var tilt_dx: int = 1 if tilted else 0

	# Top copper antenna finial
	_line(img, 8 + tilt_dx, int(cy) - 6, 8 + tilt_dx, int(cy) - 4, brass_d)
	_px(img, 8 + tilt_dx, int(cy) - 6, brass_l)
	_px(img, 9 + tilt_dx, int(cy) - 6, spark_w if overcharge else cyan_b)

	# Side oxidized brass rotor coils
	_rect(img, 3, int(cy) - 2, 2, 5, brass_d)
	_px(img, 3, int(cy) - 1, brass_l)
	_rect(img, 13, int(cy) - 2, 2, 5, brass_d)
	_px(img, 14, int(cy) - 1, brass_l)

	# Slate biomechanical sphere chassis
	_ellipse(img, 8.5, cy, 4.4, 4.2, slate_d)
	_ellipse(img, 8.5, cy - 0.5, 3.4, 3.0, slate_m)
	_px(img, 7, int(cy) - 2, slate_l)
	_px(img, 8, int(cy) - 2, slate_l)

	# Central glowing Tesla eye lens
	var eye_outer: Color = cyan_b if overcharge else cyan_d
	var eye_inner: Color = spark_w if overcharge else cyan_b
	_ellipse(img, 8.5 + float(tilt_dx), cy, 2.1, 2.1, eye_outer)
	_ellipse(img, 8.5 + float(tilt_dx), cy, 1.0, 1.0, eye_inner)
	_px(img, 8 + tilt_dx, int(cy), spark_w)

	# Bottom brass vent ring
	_rect(img, 7, int(cy) + 4, 4, 1, brass_l)

	# Rotating cyan spark arcs around chassis
	var ring_pts: Array[Vector2i] = [
		Vector2i(8, int(cy) - 7),
		Vector2i(15, int(cy)),
		Vector2i(8, int(cy) + 6),
		Vector2i(2, int(cy)),
		Vector2i(13, int(cy) - 5),
		Vector2i(13, int(cy) + 4),
		Vector2i(4, int(cy) + 4),
		Vector2i(4, int(cy) - 5),
	]
	for i: int in range(2):
		var p1: Vector2i = ring_pts[(spark_phase + i * 4) % ring_pts.size()]
		var p2: Vector2i = ring_pts[(spark_phase + i * 4 + 2) % ring_pts.size()]
		_px(img, p1.x, p1.y, cyan_b)
		_px(img, p2.x, p2.y, spark_w)

	if tilted:
		# Thrust exhaust spark trail on left
		_px(img, 1, int(cy) + 2, cyan_b)
		_px(img, 2, int(cy) + 3, brass_l)
		if (spark_phase & 1) == 0:
			_px(img, 0, int(cy) + 1, spark_w)

	if overcharge:
		# Overcharged crackling discharge arcs outward
		_line(img, 2, int(cy), 0, int(cy) - 2, cyan_b)
		_line(img, 15, int(cy), 17, int(cy) + 2, cyan_b)
		_line(img, 8, int(cy) + 5, 11, int(cy) + 7, spark_w)
		_line(img, 8, int(cy) - 5, 5, int(cy) - 7, spark_w)
		_px(img, 1, int(cy) + 3, spark_w)
		_px(img, 16, int(cy) - 3, spark_w)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_boss_archon(bob_dy: int, sway_dx: int, phase: int, cast_flare: bool) -> Image:
	# 36x36 Imposing Chronos-Viscous Archon with floating crown, breathing core, detached gauntlets
	var img: Image = _new_img(36, 36)
	var obsidian: Color = Color("#241836")
	var steel_d: Color = Color("#393152")
	var steel_l: Color = Color("#6f6099")
	var void_p: Color = Color("#8f3de6")
	var void_b: Color = Color("#cc8cff")
	var gold_d: Color = Color("#a8741e")
	var gold_b: Color = Color("#ffdc6b")
	var cyan_d: Color = Color("#169fb5")
	var cyan_b: Color = Color("#4ef2ff")
	var white_c: Color = Color("#e3ffff")

	var cy: int = bob_dy
	var cx_off: int = sway_dx

	# Lower spectral tattered mantle & levitating tendrils
	_ellipse(img, 17.5 + float(cx_off), 23.0 + float(cy), 9.0, 9.5, obsidian)
	_ellipse(img, 17.5 + float(cx_off), 22.0 + float(cy), 7.5, 7.5, steel_d)
	var tendril_xs: Array[int] = [11, 14, 17, 20, 23]
	for ti: int in range(tendril_xs.size()):
		var tx: int = tendril_xs[ti] + cx_off
		var wv: int = 1 if ((phase + ti) % 2 == 0) else 0
		var h: int = (33 if tx == 17 + cx_off else (31 if (ti == 1 or ti == 3) else 29)) + wv - 1
		_line(img, tx, 24 + cy, tx + (1 if ti > 2 and wv == 1 else (-1 if ti < 2 and wv == 1 else 0)), h, steel_d)
		_px(img, tx, mini(34, h - 1), cyan_d if not cast_flare else void_b)
		_px(img, tx, mini(34, h), void_p if not cast_flare else cyan_b)
	_line(img, 11 + cx_off, 21 + cy, 15 + cx_off, 28 + cy, gold_d)
	_line(img, 24 + cx_off, 21 + cy, 20 + cx_off, 28 + cy, gold_d)

	# Broad shoulder mantle / carapace
	_ellipse(img, 17.5 + float(cx_off), 14.5 + float(cy), 11.0, 4.5, steel_d)
	_ellipse(img, 17.5 + float(cx_off), 13.5 + float(cy), 9.5, 3.0, steel_l)
	_line(img, 8 + cx_off, 13 + cy, 13 + cx_off, 16 + cy, gold_b)
	_line(img, 27 + cx_off, 13 + cy, 22 + cx_off, 16 + cy, gold_b)

	# Central armored torso & breathing magenta/cyan core
	_rect(img, 12 + cx_off, 13 + cy, 12, 11, obsidian)
	_rect(img, 13 + cx_off, 14 + cy, 10, 9, steel_d)
	_line(img, 13 + cx_off, 14 + cy, 22 + cx_off, 14 + cy, gold_b)
	_line(img, 13 + cx_off, 22 + cy, 22 + cx_off, 22 + cy, gold_d)
	var core_r: float = 4.6 if cast_flare else (4.1 if (phase == 1 or phase == 2) else 3.6)
	_ellipse(img, 17.5 + float(cx_off), 18.0 + float(cy), core_r, core_r, void_b if cast_flare else void_p)
	_ellipse(img, 17.5 + float(cx_off), 18.0 + float(cy), core_r - 1.2, core_r - 0.9, cyan_d)
	_ellipse(img, 17.5 + float(cx_off), 18.0 + float(cy), 1.8 if cast_flare else 1.4, 2.2 if cast_flare else 1.8, cyan_b)
	_px(img, 17 + cx_off, 18 + cy, white_c)
	_px(img, 18 + cx_off, 18 + cy, white_c)
	if cast_flare or phase == 2:
		_px(img, 17 + cx_off, 17 + cy, white_c)
		_px(img, 18 + cx_off, 17 + cy, white_c)

	# Head & menacing void visor
	_ellipse(img, 17.5 + float(cx_off), 9.5 + float(cy), 3.8, 4.0, obsidian)
	_ellipse(img, 17.5 + float(cx_off), 9.0 + float(cy), 3.0, 3.2, steel_l)
	_rect(img, 15 + cx_off, 9 + cy, 6, 2, obsidian)
	_px(img, 16 + cx_off, 9 + cy, white_c if cast_flare else cyan_b)
	_px(img, 19 + cx_off, 9 + cy, white_c if cast_flare else cyan_b)
	_px(img, 17 + cx_off, 10 + cy, void_b)
	_px(img, 18 + cx_off, 10 + cy, void_b)

	# Floating horned crown (offset slightly out-of-phase for mystical float)
	var crown_dy: int = maxi(0, cy + (1 if phase == 3 else (-1 if (phase == 1 or cast_flare) else 0)))
	_line(img, 12 + cx_off, 6 + crown_dy, 10 + cx_off, 2 + crown_dy, void_b if cast_flare else void_p)
	_line(img, 23 + cx_off, 6 + crown_dy, 25 + cx_off, 2 + crown_dy, void_b if cast_flare else void_p)
	_line(img, 14 + cx_off, 5 + crown_dy, 13 + cx_off, 1 + crown_dy, cyan_b)
	_line(img, 21 + cx_off, 5 + crown_dy, 22 + cx_off, 1 + crown_dy, cyan_b)
	_line(img, 17 + cx_off, 4 + crown_dy, 17 + cx_off, 1 + crown_dy, gold_b)
	_line(img, 18 + cx_off, 4 + crown_dy, 18 + cx_off, 1 + crown_dy, gold_b)
	_px(img, 10 + cx_off, 2 + crown_dy, white_c if cast_flare else void_b)
	_px(img, 25 + cx_off, 2 + crown_dy, white_c if cast_flare else void_b)
	_px(img, 13 + cx_off, 1 + crown_dy, white_c)
	_px(img, 22 + cx_off, 1 + crown_dy, white_c)

	# Halo arc behind head
	for ang_i: int in range(-6, 7):
		var a: float = float(ang_i) * 0.25 - PI * 0.5
		var hx: int = int(round(17.5 + float(cx_off) + cos(a) * 6.5))
		var hy: int = int(round(8.5 + float(cy) + sin(a) * 4.5))
		_px(img, hx, hy, cyan_b if cast_flare else (cyan_d if (ang_i & 1) == 0 else gold_d))

	# Twin detached floating gauntlets (raised during cast!)
	var gl_y: float = (11.5 if cast_flare else (18.0 + float(cy) + (1.0 if phase == 1 else (-1.0 if phase == 3 else 0.0))))
	var gr_y: float = (11.5 if cast_flare else (18.0 + float(cy) + (-1.0 if phase == 1 else (1.0 if phase == 3 else 0.0))))

	# Left gauntlet
	_ellipse(img, 4.5 + float(cx_off), gl_y, 2.8, 3.8, steel_d)
	_ellipse(img, 4.5 + float(cx_off), gl_y - 0.5, 1.8, 2.6, steel_l)
	_rect(img, 3 + cx_off, int(gl_y) + 3, 1, 3, white_c if cast_flare else cyan_b)
	_rect(img, 5 + cx_off, int(gl_y) + 4, 1, 3, void_b)
	_px(img, 4 + cx_off, int(gl_y) - 1, gold_b)
	_line(img, 7 + cx_off, int(gl_y) - 2, 10 + cx_off, 15 + cy, cyan_b if cast_flare else cyan_d)

	# Right gauntlet
	_ellipse(img, 30.5 + float(cx_off), gr_y, 2.8, 3.8, steel_d)
	_ellipse(img, 30.5 + float(cx_off), gr_y - 0.5, 1.8, 2.6, steel_l)
	_rect(img, 31 + cx_off, int(gr_y) + 3, 1, 3, white_c if cast_flare else cyan_b)
	_rect(img, 29 + cx_off, int(gr_y) + 4, 1, 3, void_b)
	_px(img, 30 + cx_off, int(gr_y) - 1, gold_b)
	_line(img, 28 + cx_off, int(gr_y) - 2, 25 + cx_off, 15 + cy, cyan_b if cast_flare else cyan_d)

	# Energy wisps around floating base & cast bursts
	_px(img, 10 + cx_off, 27 + cy, cyan_b)
	_px(img, 25 + cx_off, 27 + cy, cyan_b)
	_px(img, 13 + cx_off, 30 + cy, void_b)
	_px(img, 22 + cx_off, 30 + cy, void_b)
	if cast_flare:
		_line(img, 4, 6, 9, 10, cyan_b)
		_line(img, 31, 6, 26, 10, cyan_b)
		_px(img, 3, 5, white_c)
		_px(img, 32, 5, white_c)
		_px(img, 17, 25, cyan_b)
		_px(img, 18, 26, void_b)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_boss_matriarch(bob_dy: int, step_phase: int, pulse: int, cast_flare: bool) -> Image:
	# 38x38 Matriarca Fúngica: giant alien fungal monarch w/ amber-crimson spore cap, chitin legs, spore sacs
	var img: Image = _new_img(38, 38)
	var chitin_d: Color = Color("#241b24")
	var chitin_m: Color = Color("#45313d")
	var chitin_l: Color = Color("#6e4e5c")
	var stalk_d: Color = Color("#7a5c53")
	var stalk_m: Color = Color("#b58c76")
	var stalk_l: Color = Color("#dec0a4")
	var cap_d: Color = Color("#5c1125")
	var cap_m: Color = Color("#ab2236")
	var cap_l: Color = Color("#e3523b")
	var amber_m: Color = Color("#f59929")
	var amber_b: Color = Color("#ffde66")
	var lime_g: Color = Color("#8ef257")
	var lime_b: Color = Color("#e3ffbd")

	var cy: int = bob_dy

	# 1. Six dark chitinous spider-like legs underneath the stalk
	var step_a: int = -1 if step_phase == 1 else (1 if step_phase == 3 else 0)
	var step_b: int = -step_a
	var leg_roots_l: Array[int] = [13, 14, 15]
	var leg_roots_r: Array[int] = [24, 23, 22]
	var leg_tips_x_l: Array[int] = [3, 6, 10]
	var leg_tips_x_r: Array[int] = [34, 31, 27]
	var leg_tips_y: Array[int] = [31, 34, 35]
	for li: int in range(3):
		var dy_l: int = step_a if (li % 2 == 0) else step_b
		var dy_r: int = step_b if (li % 2 == 0) else step_a
		var knee_lx: int = leg_tips_x_l[li] + 3
		var knee_ly: int = 23 + li + cy
		var knee_rx: int = leg_tips_x_r[li] - 3
		var knee_ry: int = 23 + li + cy
		# Left chitin leg
		_line(img, leg_roots_l[li], 26 + cy, knee_lx, knee_ly, chitin_m)
		_line(img, knee_lx, knee_ly, leg_tips_x_l[li], mini(36, leg_tips_y[li] + dy_l), chitin_d)
		_line(img, leg_roots_l[li], 25 + cy, knee_lx, knee_ly - 1, chitin_l)
		_px(img, knee_lx, knee_ly, amber_m if cast_flare else chitin_l)
		# Right chitin leg
		_line(img, leg_roots_r[li], 26 + cy, knee_rx, knee_ry, chitin_m)
		_line(img, knee_rx, knee_ry, leg_tips_x_r[li], mini(36, leg_tips_y[li] + dy_r), chitin_d)
		_line(img, leg_roots_r[li], 25 + cy, knee_rx, knee_ry - 1, chitin_l)
		_px(img, knee_rx, knee_ry, amber_m if cast_flare else chitin_l)

	# 2. Thick gnarled monarch stalk torso
	_ellipse(img, 18.5, 25.0 + float(cy), 5.6, 7.6, stalk_d)
	_ellipse(img, 18.0, 24.5 + float(cy), 4.4, 6.8, stalk_m)
	_ellipse(img, 17.5, 23.0 + float(cy), 2.5, 5.0, stalk_l)
	# Chitinous waist collar & crown-ribs
	_ellipse(img, 18.5, 29.0 + float(cy), 5.8, 2.0, chitin_d)
	_line(img, 14, 28 + cy, 23, 28 + cy, chitin_l)

	# Glowing monarch eyes & spore maw on stalk face
	var eye_c: Color = lime_b if cast_flare else (amber_b if pulse % 2 == 0 else lime_g)
	_rect(img, 14, 20 + cy, 9, 3, chitin_d)
	_px(img, 15, 21 + cy, eye_c)
	_px(img, 16, 21 + cy, amber_b)
	_px(img, 21, 21 + cy, amber_b)
	_px(img, 22, 21 + cy, eye_c)
	_px(img, 18, 20 + cy, amber_b)
	_px(img, 19, 20 + cy, amber_b)
	_line(img, 17, 25 + cy, 20, 25 + cy, cap_d)
	_px(img, 18, 25 + cy, amber_m if cast_flare else cap_l)

	# 3. Pulsing lateral amber-lime spore sacs
	var sac_r: float = 3.6 if cast_flare else (3.1 if (pulse == 1 or pulse == 2) else 2.7)
	_ellipse(img, 7.5, 19.5 + float(cy), sac_r, sac_r * 0.9, chitin_d)
	_ellipse(img, 7.5, 19.0 + float(cy), sac_r - 0.8, sac_r - 0.9, amber_b if cast_flare else lime_g)
	_px(img, 7, 18 + cy, lime_b)
	_ellipse(img, 29.5, 19.5 + float(cy), sac_r, sac_r * 0.9, chitin_d)
	_ellipse(img, 29.5, 19.0 + float(cy), sac_r - 0.8, sac_r - 0.9, amber_b if cast_flare else lime_g)
	_px(img, 29, 18 + cy, lime_b)

	# 4. Luminous underside gills under giant cap
	_ellipse(img, 18.5, 16.5 + float(cy), 14.5, 4.4, cap_d)
	_ellipse(img, 18.5, 16.8 + float(cy), 12.6, 3.0, amber_b if cast_flare else amber_m)
	for gx: int in range(8, 30, 3):
		_line(img, gx, 16 + cy, gx + (1 if gx < 18 else -1), 19 + cy, cap_d)

	# 5. Giant alien crimson-amber spotted monarch cap dome
	_ellipse(img, 18.5, 11.2 + float(cy), 15.8, 7.2, cap_d)
	_ellipse(img, 18.5, 10.6 + float(cy), 14.6, 6.2, cap_m)
	_ellipse(img, 18.5, 9.0 + float(cy), 12.0, 4.4, cap_l)
	# Royal crested apex spike
	_ellipse(img, 18.5, 4.5 + float(cy), 4.0, 2.8, cap_m)
	_line(img, 18, 2 + cy, 19, 2 + cy, amber_b)
	_px(img, 18, 3 + cy, cap_l)
	# Glowing amber-lime monarch spots
	_ellipse(img, 11.5, 10.5 + float(cy), 2.3, 1.8, amber_m)
	_px(img, 11, 10 + cy, amber_b)
	_ellipse(img, 25.5, 10.0 + float(cy), 2.4, 1.9, amber_m)
	_px(img, 25, 9 + cy, amber_b)
	_ellipse(img, 18.5, 7.5 + float(cy), 2.1, 1.6, lime_b if cast_flare else amber_b)
	_ellipse(img, 7.5, 13.0 + float(cy), 1.6, 1.3, lime_g if (pulse & 1) == 0 else amber_m)
	_ellipse(img, 29.5, 13.0 + float(cy), 1.6, 1.3, lime_g if (pulse & 1) == 1 else amber_m)
	_px(img, 15, 12 + cy, amber_b)
	_px(img, 22, 12 + cy, amber_b)

	# 6. Flaring spore cloud particles on cast / subtle ambient drift
	if cast_flare:
		_ellipse(img, 4.5, 7.5, 2.2, 1.8, lime_g)
		_px(img, 4, 7, lime_b)
		_ellipse(img, 32.5, 7.5, 2.2, 1.8, lime_g)
		_px(img, 32, 7, lime_b)
		_px(img, 11, 3, amber_b)
		_px(img, 26, 3, amber_b)
		_px(img, 3, 15, amber_b)
		_px(img, 34, 15, amber_b)
		_px(img, 18, 1, lime_b)
	elif pulse == 1 or pulse == 2:
		_px(img, 5, 8 + cy, lime_g)
		_px(img, 32, 9 + cy, amber_b)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_boss_colossus(bob_dy: int, step_phase: int, pulse: int, cast_flare: bool) -> Image:
	# 42x42 Coloso de Escoria: hulking molten iron & magma golem w/ horned furnace helm, core grate & warhammer
	var img: Image = _new_img(42, 42)
	var iron_d: Color = Color("#241e21")
	var iron_m: Color = Color("#42383a")
	var iron_l: Color = Color("#6e5f61")
	var brass_d: Color = Color("#8c5c1c")
	var brass_b: Color = Color("#f2c252")
	var magma_d: Color = Color("#8f1e0d")
	var magma_m: Color = Color("#eb5414")
	var magma_b: Color = Color("#ffad29")
	var core_w: Color = Color("#fff4a3")

	var cy: int = bob_dy
	var l_leg_y: int = -1 if step_phase == 1 else (1 if step_phase == 3 else 0)
	var r_leg_y: int = -l_leg_y

	# 1. Heavy pillar-like iron legs w/ molten knee vents
	_rect(img, 12, 29 + cy + l_leg_y, 7, 10, iron_d)
	_rect(img, 13, 29 + cy + l_leg_y, 5, 8, iron_m)
	_rect(img, 12, 37 + cy + l_leg_y, 8, 2, iron_l)
	_rect(img, 14, 32 + cy + l_leg_y, 3, 2, magma_b if cast_flare else magma_m)
	_rect(img, 23, 29 + cy + r_leg_y, 7, 10, iron_d)
	_rect(img, 24, 29 + cy + r_leg_y, 5, 8, iron_m)
	_rect(img, 22, 37 + cy + r_leg_y, 8, 2, iron_l)
	_rect(img, 25, 32 + cy + r_leg_y, 3, 2, magma_b if cast_flare else magma_m)

	# 2. Hulking broad torso & furnace core grate
	_ellipse(img, 20.5, 20.0 + float(cy), 12.2, 10.2, iron_d)
	_ellipse(img, 20.5, 19.5 + float(cy), 10.8, 9.0, iron_m)
	_ellipse(img, 20.5, 16.5 + float(cy), 9.4, 5.2, iron_l)
	# Brass belt & slag loinplate
	_rect(img, 12, 26 + cy, 18, 3, brass_d)
	_line(img, 13, 26 + cy, 28, 26 + cy, brass_b)
	_rect(img, 18, 28 + cy, 6, 4, iron_d)
	_rect(img, 19, 29 + cy, 4, 2, magma_m)

	# Glowing chest forge core behind iron bars
	var core_r: float = 5.4 if cast_flare else (4.8 if (pulse == 1 or pulse == 2) else 4.3)
	_ellipse(img, 20.5, 20.0 + float(cy), core_r, core_r * 0.85, magma_d)
	_ellipse(img, 20.5, 20.0 + float(cy), core_r - 1.0, core_r * 0.72, magma_m)
	_ellipse(img, 20.5, 20.0 + float(cy), core_r - 2.2, core_r * 0.50, magma_b)
	_rect(img, 19, 19 + cy, 4, 2, core_w)
	# Ribbed grate bars across the furnace window
	_line(img, 18, 16 + cy, 18, 24 + cy, iron_d)
	_line(img, 23, 16 + cy, 23, 24 + cy, iron_d)

	# 3. Massive spiked iron pauldrons with glowing magma cracks
	_ellipse(img, 8.5, 14.0 + float(cy), 5.8, 4.6, iron_d)
	_ellipse(img, 8.5, 13.5 + float(cy), 4.8, 3.6, iron_l)
	_line(img, 5, 14 + cy, 9, 16 + cy, magma_b if cast_flare else magma_m)
	_line(img, 5, 10 + cy, 3, 7 + cy, brass_b)
	_ellipse(img, 32.5, 14.0 + float(cy), 5.8, 4.6, iron_d)
	_ellipse(img, 32.5, 13.5 + float(cy), 4.8, 3.6, iron_l)
	_line(img, 36, 14 + cy, 32, 16 + cy, magma_b if cast_flare else magma_m)
	_line(img, 36, 10 + cy, 38, 7 + cy, brass_b)

	# 4. Horned furnace helm & glowing visor grate
	_rect(img, 15, 6 + cy, 12, 8, iron_d)
	_rect(img, 16, 7 + cy, 10, 6, iron_m)
	_line(img, 16, 6 + cy, 25, 6 + cy, iron_l)
	# Furnace vent horns
	_line(img, 15, 7 + cy, 11, 2 + cy, iron_l)
	_line(img, 14, 7 + cy, 11, 3 + cy, brass_d)
	_px(img, 11, 2 + cy, magma_b if cast_flare else core_w)
	_line(img, 26, 7 + cy, 30, 2 + cy, iron_l)
	_line(img, 27, 7 + cy, 30, 3 + cy, brass_d)
	_px(img, 30, 2 + cy, magma_b if cast_flare else core_w)
	# Blazing furnace visor slit
	_rect(img, 17, 9 + cy, 8, 2, magma_d)
	_rect(img, 18, 9 + cy, 6, 1, core_w if cast_flare else magma_b)
	_px(img, 20, 9 + cy, iron_d)
	_px(img, 21, 9 + cy, iron_d)

	# 5. Left massive molten gauntlet fist
	var lf_y: int = 12 if cast_flare else (21 + cy + (1 if pulse == 1 else 0))
	_rect(img, 2, lf_y - 3, 6, 8, iron_d)
	_rect(img, 3, lf_y - 2, 4, 6, iron_m)
	_rect(img, 2, lf_y + 2, 6, 2, magma_b if cast_flare else magma_m)
	_px(img, 4, lf_y + 2, core_w)

	# 6. Right colossal forged warhammer / furnace slam fist
	var arm_y: int = 8 if cast_flare else (19 + cy + (-1 if pulse == 2 else 0))
	_rect(img, 32, arm_y, 7, 7, iron_d)
	_rect(img, 33, arm_y + 1, 5, 5, iron_m)
	_line(img, 35, arm_y - 6, 35, arm_y + 11, brass_d)
	_line(img, 36, arm_y - 6, 36, arm_y + 11, brass_b)
	# Heavy glowing molten hammerhead
	var hy: int = maxi(1, arm_y - 10) if cast_flare else mini(30, arm_y + 8)
	_rect(img, 30, hy, 11, 7, iron_d)
	_rect(img, 31, hy + 1, 9, 5, iron_l)
	_rect(img, 30, hy + 2, 11, 2, magma_m)
	_rect(img, 32, hy + 2, 7, 2, core_w if cast_flare else magma_b)

	# 7. Erupting slag sparks on cast / furnace glow
	if cast_flare:
		_line(img, 20, 2, 20, 5, magma_b)
		_px(img, 20, 1, core_w)
		_px(img, 8, 5, magma_b)
		_px(img, 33, 3, core_w)
		_px(img, 5, 22, magma_m)
		_px(img, 39, 24, magma_b)
		_px(img, 14, 1, magma_m)
	elif pulse == 2:
		_px(img, 19, 3 + cy, magma_b)
		_px(img, 22, 4 + cy, magma_m)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_boss_seraph(bob_dy: int, sway_dx: int, wing_phase: int, cast_flare: bool) -> Image:
	# 38x38 Serafín Criogénico: floating ice angel w/ segmented prism wings, white-blue halo & frost lance
	var img: Image = _new_img(38, 38)
	var ice_d: Color = Color("#1e3d59")
	var ice_m: Color = Color("#3a79a8")
	var ice_l: Color = Color("#74c6f2")
	var cyan_b: Color = Color("#54f0ff")
	var white_c: Color = Color("#f0fcff")
	var silv_d: Color = Color("#6a8296")
	var silv_b: Color = Color("#d9eefc")

	var cy: int = bob_dy
	var cx: int = sway_dx
	var spread_y: int = -3 if cast_flare else (-1 if wing_phase == 1 else (1 if wing_phase == 3 else 0))

	# 1. Segmented crystalline prism wings (3 crystal feather tiers per side)
	var wing_ys: Array[int] = [9, 15, 21]
	var wing_lens: Array[int] = [14, 12, 9]
	for wi: int in range(3):
		var wy: int = clampi(wing_ys[wi] + cy + (spread_y if wi < 2 else -spread_y), 2, 28)
		var wl: int = wing_lens[wi] + (2 if cast_flare else 0)
		var lx_end: int = maxi(1, 16 + cx - wl)
		var rx_end: int = mini(36, 21 + cx + wl)
		# Left prism wing shard
		_line(img, 16 + cx, 13 + wi * 2 + cy, lx_end, wy, ice_m)
		_line(img, 16 + cx, 12 + wi * 2 + cy, lx_end + 1, maxi(1, wy - 1), white_c if cast_flare else ice_l)
		_line(img, 15 + cx, 14 + wi * 2 + cy, lx_end + 2, mini(35, wy + 2), ice_d)
		_px(img, lx_end, wy, white_c if cast_flare else cyan_b)
		# Right prism wing shard
		_line(img, 21 + cx, 13 + wi * 2 + cy, rx_end, wy, ice_m)
		_line(img, 21 + cx, 12 + wi * 2 + cy, rx_end - 1, maxi(1, wy - 1), white_c if cast_flare else ice_l)
		_line(img, 22 + cx, 14 + wi * 2 + cy, rx_end - 2, mini(35, wy + 2), ice_d)
		_px(img, rx_end, wy, white_c if cast_flare else cyan_b)

	# 2. Glowing white-blue geometric halo behind head
	for ang_i: int in range(16):
		var a: float = float(ang_i) * (TAU / 16.0)
		var hx: int = int(round(18.5 + float(cx) + cos(a) * 6.0))
		var hy: int = int(round(6.5 + float(cy) + sin(a) * 3.8))
		_px(img, hx, hy, white_c if (cast_flare or (ang_i & 1) == 0) else cyan_b)

	# 3. Flowing crystalline ice-marble robe & levitating lower shards
	_ellipse(img, 18.5 + float(cx), 23.0 + float(cy), 4.6, 8.8, ice_d)
	_ellipse(img, 18.5 + float(cx), 22.0 + float(cy), 3.6, 7.6, ice_m)
	_line(img, 18 + cx, 15 + cy, 18 + cx, 32 + cy, silv_b)
	_line(img, 19 + cx, 15 + cy, 19 + cx, 31 + cy, white_c)
	# Floating lower ice skirt crystals
	_line(img, 13 + cx, 26 + cy, 11 + cx, 34 + cy, ice_l)
	_px(img, 11 + cx, 34 + cy, white_c)
	_line(img, 24 + cx, 26 + cy, 26 + cx, 34 + cy, ice_l)
	_px(img, 26 + cx, 34 + cy, white_c)
	_line(img, 18 + cx, 30 + cy, 18 + cx, 36 + cy, cyan_b)
	_px(img, 19 + cx, 35 + cy, white_c)

	# 4. Silver-plated seraph bodice & glowing prism core
	_ellipse(img, 18.5 + float(cx), 16.5 + float(cy), 5.2, 3.6, silv_d)
	_ellipse(img, 18.5 + float(cx), 15.8 + float(cy), 4.4, 2.8, silv_b)
	var cr: float = 2.6 if cast_flare else 2.0
	_ellipse(img, 18.5 + float(cx), 17.5 + float(cy), cr, cr, cyan_b)
	_px(img, 18 + cx, 17 + cy, white_c)
	_px(img, 19 + cx, 17 + cy, white_c)

	# 5. Faceted porcelain-ice head & serene glowing visor
	_ellipse(img, 18.5 + float(cx), 9.0 + float(cy), 3.2, 3.8, silv_d)
	_ellipse(img, 18.5 + float(cx), 8.6 + float(cy), 2.5, 3.1, silv_b)
	_rect(img, 16 + cx, 8 + cy, 6, 2, ice_d)
	_px(img, 17 + cx, 8 + cy, white_c)
	_px(img, 20 + cx, 8 + cy, white_c)
	# Vertical crown crest spire
	_line(img, 18 + cx, 5 + cy, 18 + cx, 1 + cy, cyan_b)
	_px(img, 18 + cx, 1 + cy, white_c)
	_px(img, 19 + cx, 3 + cy, ice_l)

	# 6. Crystalline frost lance held diagonally
	var l_dy: int = -2 if cast_flare else 0
	_line(img, 10 + cx, 29 + cy + l_dy, 31 + cx, 7 + cy + l_dy, ice_m)
	_line(img, 11 + cx, 28 + cy + l_dy, 32 + cx, 6 + cy + l_dy, silv_b)
	# Broad crystalline spearhead tip
	_line(img, 29 + cx, 8 + cy + l_dy, 34 + cx, 3 + cy + l_dy, cyan_b)
	_line(img, 30 + cx, 9 + cy + l_dy, 34 + cx, 3 + cy + l_dy, white_c)
	_px(img, 35 + cx, 2 + cy + l_dy, white_c)
	_rect(img, 27 + cx, 10 + cy + l_dy, 3, 2, ice_l)

	# 7. Prism sparkles on cast
	if cast_flare:
		_px(img, 4, 4, white_c)
		_px(img, 33, 18, cyan_b)
		_px(img, 7, 25, cyan_b)
		_px(img, 18, 0, white_c)
		_px(img, 25, 3, white_c)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_shadow_clone(scarf_dx: int, body_dy: int, leg_phase: int, attack_frame: int) -> Image:
	# 24x24 Clon de Sombra: ghostly jade-violet ninja silhouette w/ emerald eyes, flowing scarf & dark kunai
	var img: Image = _new_img(24, 24)
	var shadow_d: Color = Color("#1d162e")
	var violet_m: Color = Color("#3b2859")
	var violet_l: Color = Color("#63468f")
	var jade_d: Color = Color("#144d47")
	var jade_m: Color = Color("#248f77")
	var jade_b: Color = Color("#46f5a3")
	var eye_w: Color = Color("#e3fff0")
	var blade_s: Color = Color("#87a8b0")
	var blade_w: Color = Color("#e8ffff")

	var ox: int = 1 if attack_frame == 2 else 0
	var hy: int = body_dy

	# 1. Flowing jade-violet shinobi scarf streaming behind
	var sx: int = clampi(4 + scarf_dx + ox, 1, 8)
	_line(img, 10 + ox, 9 + hy, sx, 10 + hy, jade_m)
	_line(img, 9 + ox, 10 + hy, maxi(1, sx - 1), 12 + hy, violet_l)
	_px(img, sx, 10 + hy, jade_b)
	_px(img, maxi(1, sx - 1), 13 + hy, jade_d)

	# 2. Agile crouched ninja legs
	var l_step: int = -1 if leg_phase == 1 else (1 if leg_phase == 2 else 0)
	_line(img, 10 + ox, 15 + hy, 8 + ox + l_step, 20, shadow_d)
	_line(img, 11 + ox, 15 + hy, 9 + ox + l_step, 20, violet_m)
	_line(img, 13 + ox, 15 + hy, 15 + ox - l_step, 20, shadow_d)
	_line(img, 12 + ox, 15 + hy, 14 + ox - l_step, 20, violet_m)
	_px(img, 8 + ox + l_step, 20, jade_d)
	_px(img, 15 + ox - l_step, 20, jade_d)

	# 3. Sleek wrapped shinobi torso & jade sash
	_rect(img, 9 + ox, 10 + hy, 6, 6, shadow_d)
	_rect(img, 10 + ox, 11 + hy, 4, 4, violet_m)
	_line(img, 9 + ox, 14 + hy, 14 + ox, 14 + hy, jade_m)
	_px(img, 11 + ox, 14 + hy, jade_b)
	_px(img, 12 + ox, 11 + hy, violet_l)

	# 4. Hooded ninja head & glowing emerald eyes
	_ellipse(img, 12.0 + float(ox), 7.2 + float(hy), 3.6, 3.6, shadow_d)
	_ellipse(img, 12.0 + float(ox), 6.8 + float(hy), 2.8, 2.8, violet_m)
	_line(img, 10 + ox, 5 + hy, 14 + ox, 5 + hy, violet_l)
	# Mask band & piercing emerald eyes
	_rect(img, 9 + ox, 7 + hy, 6, 2, shadow_d)
	_px(img, 11 + ox, 7 + hy, jade_b)
	_px(img, 13 + ox, 7 + hy, eye_w)
	_px(img, 14 + ox, 7 + hy, jade_b)

	# 5. Dark kunai arm & attack slash arc
	if attack_frame == 1:
		# Windup pulling kunai back
		_line(img, 9 + ox, 11 + hy, 6, 13 + hy, violet_m)
		_line(img, 6, 13 + hy, 4, 15 + hy, blade_s)
		_px(img, 4, 15 + hy, blade_w)
	elif attack_frame == 2:
		# Lunging emerald slash arc
		_line(img, 14 + ox, 12 + hy, 18, 12 + hy, violet_l)
		_line(img, 18, 12 + hy, 22, 11 + hy, blade_w)
		_line(img, 16, 7, 21, 10, jade_b)
		_line(img, 21, 10, 18, 17, jade_m)
		_px(img, 22, 11, eye_w)
	else:
		# Poised dark kunai posture
		_line(img, 14 + ox, 12 + hy, 16 + ox, 14 + hy, violet_l)
		_line(img, 16 + ox, 14 + hy, 19 + ox, 13 + hy, blade_s)
		_px(img, 19 + ox, 13 + hy, jade_b)

	# Wispy ghostly aura specks at hem
	_px(img, 7 + ox, 17, jade_d)
	_px(img, 16 + ox, 16, jade_m)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_turret(pulse: int, recoil_dx: int, muzzle_arc: bool) -> Image:
	# 20x20 Biomechanical brass-and-slate Tesla turret with glowing cyan coil bulb
	var img: Image = _new_img(20, 20)
	var slate_d: Color = Color("#2f3e47")
	var slate_m: Color = Color("#576e7a")
	var slate_l: Color = Color("#8fa9b5")
	var brass_d: Color = Color("#7a531d")
	var brass_m: Color = Color("#cc9735")
	var brass_b: Color = Color("#ffde70")
	var cyan_d: Color = Color("#1393ad")
	var cyan_b: Color = Color("#4ef2ff")
	var white_c: Color = Color("#e8ffff")

	# Heavy tripod legs & brass anchor feet
	_line(img, 8, 12, 4, 17, slate_d)
	_line(img, 10, 12, 10, 17, slate_m)
	_line(img, 12, 12, 15, 17, slate_d)
	_rect(img, 3, 17, 3, 1, brass_m)
	_rect(img, 9, 17, 3, 1, brass_m)
	_rect(img, 14, 17, 3, 1, brass_m)
	_rect(img, 7, 12, 6, 2, brass_d)

	# Rotating housing shifted slightly by recoil_dx
	var ox: int = recoil_dx
	# Top glowing cyan coil bulb
	var bulb_c: Color = white_c if pulse >= 2 else (cyan_b if pulse == 1 else cyan_d)
	_ellipse(img, 9.5 + float(ox), 4.5, 2.5, 2.2, cyan_d)
	_ellipse(img, 9.5 + float(ox), 4.3, 1.5, 1.3, bulb_c)
	_px(img, 9 + ox, 4, white_c)
	_rect(img, 8 + ox, 6, 3, 1, brass_b)

	# Armored chassis box
	_rect(img, 5 + ox, 7, 8, 5, slate_d)
	_rect(img, 6 + ox, 8, 6, 3, slate_m)
	_line(img, 6 + ox, 8, 11 + ox, 8, slate_l)
	# Brass frame & cyan indicator window
	_rect(img, 5 + ox, 7, 8, 1, brass_m)
	_px(img, 6 + ox, 9, cyan_b if pulse > 0 else cyan_d)
	_px(img, 7 + ox, 9, brass_b)

	# Coil barrel projecting right
	_rect(img, 13 + ox, 8, 4, 3, slate_d)
	_rect(img, 13 + ox, 9, 4, 1, slate_l)
	_rect(img, 14 + ox, 8, 1, 3, brass_b)
	_rect(img, 16 + ox, 8, 1, 3, brass_m)
	_px(img, 17 + ox, 9, cyan_b)

	if muzzle_arc:
		# Bright muzzle discharge lightning arc
		_line(img, 16, 9, 19, 7, cyan_b)
		_line(img, 16, 9, 19, 11, cyan_b)
		_px(img, 18, 9, white_c)
		_px(img, 17, 6, white_c)
		_px(img, 17, 12, white_c)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_waypoint() -> Image:
	# 24x24 Stone circle with glowing cyan runes
	var img: Image = _new_img(24, 24)
	_ellipse(img, 11.5, 12.5, 10.2, 8.2, Color("#3b4a52"))
	_ellipse(img, 11.5, 11.5, 9.8, 7.6, Color("#60737a"))
	_ellipse(img, 11.5, 11.5, 7.4, 5.6, Color("#314047"))
	_ellipse(img, 11.5, 11.5, 6.2, 4.6, Color("#4b616b"))
	_ellipse(img, 11.5, 11.5, 3.4, 2.5, Color("#126d80"))
	_ellipse(img, 11.5, 11.5, 2.1, 1.6, Color("#45edff"))
	_px(img, 11, 11, Color("#e3ffff"))
	_px(img, 12, 11, Color("#e3ffff"))
	_rect(img, 11, 5, 2, 2, Color("#45edff"))
	_rect(img, 11, 16, 2, 2, Color("#45edff"))
	_rect(img, 4, 11, 2, 1, Color("#45edff"))
	_rect(img, 18, 11, 2, 1, Color("#45edff"))
	_px(img, 6, 7, Color("#2ac5d9"))
	_px(img, 17, 7, Color("#2ac5d9"))
	_px(img, 6, 15, Color("#2ac5d9"))
	_px(img, 17, 15, Color("#2ac5d9"))
	_px(img, 11, 4, Color("#e0b243"))
	_px(img, 12, 18, Color("#e0b243"))
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_fountain() -> Image:
	# 24x24 Aether sanctuary fountain with golden-white glowing basin
	var img: Image = _new_img(24, 24)
	_ellipse(img, 11.5, 17.5, 9.8, 4.2, Color("#47565e"))
	_ellipse(img, 11.5, 15.5, 9.6, 5.2, Color("#73878c"))
	_ellipse(img, 11.5, 14.5, 9.0, 4.6, Color("#d9aa3f"))
	_ellipse(img, 11.5, 14.0, 7.6, 3.6, Color("#f2c852"))
	_ellipse(img, 11.5, 13.7, 5.8, 2.5, Color("#fff3ad"))
	_rect(img, 10, 6, 4, 8, Color("#8aa1a8"))
	_rect(img, 11, 6, 2, 8, Color("#c7d9de"))
	_rect(img, 9, 5, 6, 2, Color("#e8b948"))
	_ellipse(img, 11.5, 3.5, 2.2, 2.0, Color("#fff6bd"))
	_px(img, 11, 3, Color("#ffffff"))
	_line(img, 9, 6, 7, 12, Color("#fff1a3"))
	_line(img, 14, 6, 16, 12, Color("#fff1a3"))
	_px(img, 7, 13, Color("#ffffff"))
	_px(img, 16, 13, Color("#ffffff"))
	_px(img, 6, 9, Color("#fff6c4"))
	_px(img, 17, 8, Color("#fff6c4"))
	_px(img, 11, 1, Color("#4ef2ff"))
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_dispenser() -> Image:
	# 22x24 Bizarre alien vending/gamble pod with neon coils
	var img: Image = _new_img(22, 24)
	_rect(img, 2, 10, 2, 8, Color("#485b66"))
	_rect(img, 18, 10, 2, 8, Color("#485b66"))
	_rect(img, 2, 9, 2, 1, Color("#4ef2ff"))
	_rect(img, 18, 9, 2, 1, Color("#4ef2ff"))
	_px(img, 2, 12, Color("#4ef2ff"))
	_px(img, 19, 12, Color("#4ef2ff"))
	_px(img, 2, 15, Color("#b866ff"))
	_px(img, 19, 15, Color("#b866ff"))
	_rect(img, 5, 6, 12, 15, Color("#3f4f59"))
	_rect(img, 6, 7, 10, 13, Color("#607680"))
	_ellipse(img, 10.5, 6.0, 5.5, 3.0, Color("#b87c2b"))
	_ellipse(img, 10.5, 5.5, 4.2, 1.8, Color("#f2bc4b"))
	_line(img, 11, 1, 11, 4, Color("#8ea4ad"))
	_px(img, 11, 1, Color("#4ef2ff"))
	_rect(img, 7, 8, 8, 6, Color("#153e4a"))
	_rect(img, 8, 9, 6, 4, Color("#1fa8bd"))
	_ellipse(img, 10.5, 10.5, 2.0, 1.5, Color("#ffdf6b"))
	_px(img, 10, 10, Color("#ffffff"))
	_px(img, 7, 15, Color("#4ef2ff"))
	_px(img, 9, 15, Color("#ff8a3d"))
	_px(img, 11, 15, Color("#cc66ff"))
	_px(img, 13, 15, Color("#4ef2ff"))
	_rect(img, 7, 17, 8, 3, Color("#1b2129"))
	_rect(img, 8, 18, 6, 1, Color("#4d3817"))
	_px(img, 10, 18, Color("#ffdc6b"))
	_rect(img, 5, 21, 12, 1, Color("#8f6224"))
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_portal() -> Image:
	# 24x28 Swirling arcane rift with purple/cyan rings
	var img: Image = _new_img(24, 28)
	_ellipse(img, 11.5, 14.0, 9.8, 11.8, Color("#3a344d"))
	_ellipse(img, 11.5, 13.5, 8.8, 10.8, Color("#5a5178"))
	_ellipse(img, 11.5, 13.5, 7.2, 9.2, Color("#341459"))
	_ellipse(img, 11.5, 13.5, 5.8, 7.8, Color("#7e34cf"))
	_ellipse(img, 11.5, 13.5, 4.4, 6.2, Color("#24b8d1"))
	_ellipse(img, 11.5, 13.5, 3.0, 4.5, Color("#c980ff"))
	_ellipse(img, 11.5, 13.5, 1.8, 3.2, Color("#85fbff"))
	_line(img, 11, 11, 12, 16, Color("#ffffff"))
	_px(img, 7, 10, Color("#4ef2ff"))
	_px(img, 16, 16, Color("#4ef2ff"))
	_px(img, 15, 8, Color("#d499ff"))
	_px(img, 8, 18, Color("#d499ff"))
	_rect(img, 10, 1, 4, 2, Color("#877ca8"))
	_px(img, 11, 2, Color("#4ef2ff"))
	_rect(img, 9, 25, 6, 2, Color("#595070"))
	_px(img, 11, 25, Color("#e0b243"))
	_px(img, 2, 13, Color("#cc8cff"))
	_px(img, 21, 13, Color("#4ef2ff"))
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_chest_closed() -> Image:
	var img: Image = _new_img(18, 16)
	var pal: Dictionary = {
		"g": Color("#b88225"),
		"G": Color("#ffdc6b"),
		"d": Color("#2c3c45"),
		"m": Color("#486970"),
		"l": Color("#6e9c9e"),
		"c": Color("#4ef2ff"),
	}
	var rows: Array[String] = [
		"..................",
		"..................",
		"...gggggggggggg...",
		"..gGmmmlmlmmmgGg..",
		"..gGddddddddddGg..",
		"..gGmmmlmlmmmgGg..",
		"..gGGggGGggGGGgg..",
		"..gGddgGcGgdgdGg..",
		"..gGddgGGGgdddGg..",
		"..gGmmmgggmmmdGg..",
		"..gGmmmmdmmmmdGg..",
		"..gGdddddddddGGg..",
		"..gggggggggggggg..",
		"..................",
		"..................",
		"..................",
	]
	_draw_ascii(img, rows, pal)
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_chest_open() -> Image:
	var img: Image = _new_img(18, 16)
	var pal: Dictionary = {
		"g": Color("#b88225"),
		"G": Color("#ffdc6b"),
		"d": Color("#2c3c45"),
		"m": Color("#486970"),
		"k": Color("#1b1724"),
		"y": Color("#fff3a3"),
		"c": Color("#4ef2ff"),
	}
	var rows: Array[String] = [
		"..................",
		"...gggggggggggg...",
		"..gGddddddddddGg..",
		"..gGmmmmmmmmmmGg..",
		"..gGkkkkkkkkkkGg..",
		"..gGkkkyycykkkGg..",
		"..gGGkkyGyykkGGg..",
		"..gGddgGycGgdGGg..",
		"..gGddgGGGgdddGg..",
		"..gGmmmmmmmmmdGg..",
		"..gGddddddddddGg..",
		"..gGdddddddddGGg..",
		"..gggggggggggggg..",
		"..................",
		"..................",
		"..................",
	]
	_draw_ascii(img, rows, pal)
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_prop_tree() -> Image:
	var img: Image = _new_img(24, 30)
	_rect(img, 10, 16, 4, 11, Color("#3d3538"))
	_rect(img, 11, 16, 2, 10, Color("#5c4d4d"))
	_line(img, 10, 25, 7, 27, Color("#3d3538"))
	_line(img, 13, 25, 16, 27, Color("#3d3538"))
	_px(img, 11, 20, Color("#d99a38"))
	_ellipse(img, 11.5, 13.5, 10.0, 4.5, Color("#1f4d4b"))
	_ellipse(img, 11.5, 12.0, 9.2, 4.0, Color("#2f7069"))
	_ellipse(img, 11.5, 9.5, 7.6, 4.0, Color("#265e59"))
	_ellipse(img, 11.5, 8.2, 6.8, 3.2, Color("#409180"))
	_ellipse(img, 11.5, 5.2, 4.8, 2.8, Color("#5ab095"))
	var buds: Array[Vector2i] = [
		Vector2i(4, 14), Vector2i(7, 15), Vector2i(16, 15), Vector2i(19, 14),
		Vector2i(6, 10), Vector2i(17, 10), Vector2i(11, 4), Vector2i(13, 5),
	]
	for b: Vector2i in buds:
		_px(img, b.x, b.y, Color("#f29d2e"))
		_px(img, b.x, b.y - 1, Color("#ffe075"))
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_prop_crystal() -> Image:
	var img: Image = _new_img(16, 22)
	_ellipse(img, 7.5, 18.5, 5.5, 2.0, Color("#3b444f"))
	for y: int in range(3, 19):
		var half: int = 1 if y < 6 else (2 if y < 13 else 3)
		for x: int in range(8 - half, 8 + half):
			var c: Color = Color("#7e38cc") if x >= 8 else Color("#30c2db")
			if x == 8 - half:
				c = Color("#b8fbff")
			elif x == 8 + half - 1:
				c = Color("#4d217d")
			_px(img, x, y, c)
	_line(img, 4, 10, 5, 18, Color("#a552f2"))
	_line(img, 5, 9, 6, 18, Color("#5c2494"))
	_px(img, 4, 10, Color("#e8c7ff"))
	_line(img, 12, 11, 10, 18, Color("#24bdd4"))
	_line(img, 11, 12, 9, 18, Color("#157487"))
	_px(img, 12, 11, Color("#c9ffff"))
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_prop_obelisk() -> Image:
	var img: Image = _new_img(16, 28)
	_rect(img, 3, 23, 10, 3, Color("#3b434f"))
	_rect(img, 4, 22, 8, 2, Color("#576273"))
	for y: int in range(4, 23):
		var half: int = 2 if y < 7 else (3 if y < 12 else 4)
		for x: int in range(8 - half, 8 + half):
			var c: Color = Color("#241e33")
			if x == 8 - half:
				c = Color("#453a61")
			elif x == 8 + half - 1:
				c = Color("#161221")
			_px(img, x, y, c)
	_px(img, 7, 2, Color("#5c4d80"))
	_px(img, 8, 2, Color("#5c4d80"))
	_px(img, 7, 3, Color("#453a61"))
	_px(img, 8, 3, Color("#241e33"))
	var glyph_ys: Array[int] = [7, 8, 10, 12, 13, 16, 17, 19]
	for gy: int in glyph_ys:
		_px(img, 7, gy, Color("#4ef2ff") if (gy % 2 == 0) else Color("#c980ff"))
		_px(img, 8, gy, Color("#c9ffff") if gy == 12 else Color("#2ab5cc"))
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_prop_pillar() -> Image:
	var img: Image = _new_img(16, 28)
	_rect(img, 3, 23, 10, 3, Color("#455057"))
	_rect(img, 4, 22, 8, 1, Color("#73848c"))
	for y: int in range(6, 22):
		for x: int in range(4, 12):
			if y == 6 and x > 8:
				continue
			if y == 7 and x > 10:
				continue
			var c: Color = Color("#6a7b82")
			if x == 4 or x == 5:
				c = Color("#8fa3ab")
			elif x == 10 or x == 11:
				c = Color("#414e54")
			elif x == 7:
				c = Color("#516066")
			_px(img, x, y, c)
	_rect(img, 3, 12, 10, 2, Color("#b88228"))
	_rect(img, 3, 12, 10, 1, Color("#f2c752"))
	_rect(img, 3, 16, 10, 2, Color("#9c6b1c"))
	_rect(img, 4, 16, 8, 1, Color("#d9a93b"))
	_px(img, 3, 14, Color("#4ef2ff"))
	_px(img, 12, 15, Color("#4ef2ff"))
	_px(img, 7, 14, Color("#b8ffff"))
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_prop_arch() -> Image:
	# 32x34 Ruined gothic stone arch wrapped with brass conduits & faint teal/gold moss runes
	var img: Image = _new_img(32, 34)
	var stone_d: Color = Color("#343e47")
	var stone_m: Color = Color("#566670")
	var stone_l: Color = Color("#8698a3")
	var brass_d: Color = Color("#7a541d")
	var brass_m: Color = Color("#c9942c")
	var brass_b: Color = Color("#f5d262")
	var moss_d: Color = Color("#1e4740")
	var moss_l: Color = Color("#3f8270")
	var rune_t: Color = Color("#3ce8eb")
	var rune_g: Color = Color("#ffd96b")

	# Pointed gothic arch stonework (open transparent center)
	for y: int in range(2, 30):
		var outer_hw: float = 12.8
		if y < 13:
			var t_out: float = float(13 - y) / 11.0
			outer_hw = 12.8 - t_out * t_out * 9.8
		var inner_hw: float = 5.8
		if y < 16:
			var t_in: float = float(16 - y) / 9.0
			if y < 7:
				inner_hw = -1.0
			else:
				inner_hw = 5.8 * (1.0 - t_in * t_in * 0.88)
		for x: int in range(2, 30):
			var dist: float = absf(float(x) - 15.5)
			if dist > outer_hw or (inner_hw >= 0.0 and dist < inner_hw):
				continue
			# Ruined chip out of upper-right shoulder
			if y <= 6 and x >= 20 and (x + y) >= 24:
				continue
			if y == 2 and (x < 14 or x > 17):
				continue
			var c: Color = stone_m
			if (y % 5 == 0) or ((x + (y / 5) * 4) % 7 == 0 and y > 8):
				c = stone_d
			elif x < 15 and dist >= outer_hw - 1.5:
				c = stone_l
			elif inner_hw >= 0.0 and dist <= inner_hw + 1.2:
				c = stone_l if y < 13 else stone_d
			elif x > 17 and dist >= outer_hw - 1.5:
				c = stone_d
			_px(img, x, y, c)

	# Stepped plinth bases
	_rect(img, 2, 29, 8, 3, stone_d)
	_rect(img, 3, 29, 6, 1, stone_l)
	_rect(img, 22, 29, 8, 3, stone_d)
	_rect(img, 23, 29, 6, 1, stone_l)

	# Brass conduits coiled around piers and running up to keystone
	for by: int in [15, 21, 26]:
		_rect(img, 3, by, 7, 1, brass_m)
		_px(img, 4, by, brass_b)
		_px(img, 9, by, brass_d)
		_rect(img, 22, by - 1, 7, 1, brass_m)
		_px(img, 23, by - 1, brass_b)
		_px(img, 28, by - 1, brass_d)
	_line(img, 6, 12, 13, 5, brass_d)
	_line(img, 6, 11, 13, 4, brass_m)
	_line(img, 25, 13, 18, 5, brass_d)
	_line(img, 25, 12, 18, 4, brass_m)
	# Keystone medallion
	_rect(img, 14, 3, 4, 4, brass_m)
	_rect(img, 15, 4, 2, 2, rune_t)
	_px(img, 15, 3, brass_b)

	# Faint teal/gold carved runes down inner pier faces
	for ry: int in [17, 19, 23, 24]:
		_px(img, 8, ry, rune_t if (ry & 1) == 1 else rune_g)
		_px(img, 23, ry, rune_g if (ry & 1) == 1 else rune_t)

	# Moss drapes over ruins & plinth crevices
	for mp: Vector2i in [
		Vector2i(10, 5), Vector2i(11, 6), Vector2i(12, 5),
		Vector2i(4, 13), Vector2i(4, 14), Vector2i(5, 13),
		Vector2i(26, 10), Vector2i(27, 11), Vector2i(26, 12),
		Vector2i(3, 28), Vector2i(27, 28), Vector2i(28, 28),
	]:
		_px(img, mp.x, mp.y, moss_l if (mp.x & 1) == 0 else moss_d)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_prop_brazier(flame_frame: int) -> Image:
	# 16x22 Medieval wrought-iron brazier bowl with animated amber/cyan-core arcane fire
	var img: Image = _new_img(16, 22)
	var iron_d: Color = Color("#262930")
	var iron_m: Color = Color("#4a515c")
	var iron_l: Color = Color("#7c8796")
	var brass_m: Color = Color("#c9942c")
	var brass_b: Color = Color("#ffd966")
	var fire_r: Color = Color("#c44314")
	var fire_o: Color = Color("#f5831d")
	var fire_y: Color = Color("#ffde66")
	var core_c: Color = Color("#3cf2ff")
	var core_w: Color = Color("#e3ffff")

	# Wrought-iron clawed tripod legs & ring
	_line(img, 5, 14, 3, 19, iron_d)
	_line(img, 10, 14, 12, 19, iron_d)
	_line(img, 7, 15, 7, 19, iron_m)
	_line(img, 8, 15, 8, 19, iron_d)
	_rect(img, 4, 17, 8, 1, iron_m)
	_px(img, 2, 19, iron_l)
	_px(img, 13, 19, iron_l)

	# Flared riveted brazier bowl
	_ellipse(img, 7.5, 13.0, 5.2, 2.4, iron_d)
	_rect(img, 3, 11, 10, 2, iron_m)
	_line(img, 3, 11, 12, 11, brass_m)
	_px(img, 5, 11, brass_b)
	_px(img, 10, 11, brass_b)
	_px(img, 6, 13, iron_l)

	# Glowing ember bed
	_ellipse(img, 7.5, 10.5, 4.0, 1.3, fire_r)

	# Animated flickering arcane flame tongues (4 distinct frames)
	var sway_a: int = -1 if flame_frame == 1 else (1 if flame_frame == 3 else 0)
	var tall_dy: int = -1 if flame_frame == 2 else (1 if flame_frame == 0 else 0)
	# Outer burnt-orange silhouette
	_ellipse(img, 7.5 + float(sway_a) * 0.5, 8.0 + float(tall_dy) * 0.3, 3.6, 3.0, fire_r)
	_ellipse(img, 7.5 + float(sway_a), 6.2 + float(tall_dy) * 0.5, 2.4, 2.6, fire_o)
	_line(img, 7 + sway_a, 4 + tall_dy, 7 + sway_a + (1 if flame_frame == 1 else 0), 2 + tall_dy, fire_o)
	if flame_frame == 2:
		_line(img, 9, 6, 10, 3, fire_o)
		_px(img, 5, 5, fire_y)
	elif flame_frame == 0:
		_line(img, 5, 6, 4, 4, fire_o)
	# Golden mid tongue
	_ellipse(img, 7.5 + float(sway_a) * 0.4, 8.2, 2.2, 2.2, fire_y)
	_px(img, 7 + sway_a, 5 + tall_dy, fire_y)
	# Electric cyan arcane flame core
	_ellipse(img, 7.5, 9.2, 1.5, 1.3, core_c)
	_px(img, 7 + (1 if flame_frame == 2 else 0), 9, core_w)
	_px(img, 8, 9, core_c if flame_frame == 1 else core_w)

	# Rising ember sparks
	var sp_x: int = 4 + ((flame_frame * 3) % 8)
	var sp_y: int = 1 + (flame_frame % 3)
	_px(img, sp_x, sp_y, core_c if (flame_frame & 1) == 0 else fire_y)
	_px(img, 11 - (flame_frame * 2 % 6), 2 + ((flame_frame + 1) % 3), fire_y)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_prop_pylon(frame: int) -> Image:
	# 16x28 Bizarre brass/obsidian Tesla pylon with glowing cyan capacitor rings & side sparks
	var img: Image = _new_img(16, 28)
	var obs_d: Color = Color("#1d1729")
	var obs_m: Color = Color("#342b47")
	var obs_l: Color = Color("#594b78")
	var brass_d: Color = Color("#7a541d")
	var brass_m: Color = Color("#cc9632")
	var brass_b: Color = Color("#ffe070")
	var cyan_d: Color = Color("#127e96")
	var cyan_b: Color = Color("#45f0ff")
	var white_c: Color = Color("#e8ffff")

	# Stepped obsidian & brass base plinth
	_rect(img, 2, 23, 12, 3, obs_d)
	_rect(img, 3, 22, 10, 2, obs_m)
	_rect(img, 2, 25, 12, 1, brass_d)
	_px(img, 3, 22, brass_b)
	_px(img, 12, 22, brass_b)

	# Tapered obsidian spire shaft + vertical brass rails
	for y: int in range(6, 22):
		var hw: int = 2 if y < 12 else 3
		_rect(img, 8 - hw, y, hw * 2, 1, obs_m)
		_px(img, 8 - hw, y, brass_d if (y & 1) == 0 else obs_l)
		_px(img, 7 + hw, y, obs_d)

	# 3 glowing cyan Tesla capacitor rings (traveling upward pulse across 4 frames!)
	var ring_ys: Array[int] = [19, 14, 9]
	for ri: int in range(ring_ys.size()):
		var ry: int = ring_ys[ri]
		var lit: bool = (frame == ri) or (frame == 3 and ri == 2)
		var ring_c: Color = white_c if lit else cyan_b
		var rim_c: Color = brass_b if lit else brass_m
		_rect(img, 4, ry, 8, 1, rim_c)
		_rect(img, 3, ry + 1, 10, 1, ring_c)
		if not lit:
			_px(img, 3, ry + 1, cyan_d)
			_px(img, 12, ry + 1, cyan_d)
		else:
			_px(img, 2, ry + 1, cyan_b)
			_px(img, 13, ry + 1, cyan_b)

	# Top copper Tesla torus bulb / finial
	_ellipse(img, 7.5, 4.0, 2.8, 2.2, brass_d)
	_ellipse(img, 7.5, 3.8, 2.2, 1.5, brass_m)
	_ellipse(img, 7.5, 3.5, 1.4, 1.0, white_c if frame == 3 else cyan_b)
	_px(img, 7, 2, white_c if frame == 3 else brass_b)

	# Crawling jagged cyan side sparks shifting per frame
	if frame == 0:
		_px(img, 2, 18, cyan_b)
		_px(img, 13, 12, cyan_b)
	elif frame == 1:
		_line(img, 2, 15, 1, 13, cyan_b)
		_px(img, 13, 16, white_c)
	elif frame == 2:
		_line(img, 13, 9, 14, 7, cyan_b)
		_px(img, 2, 10, white_c)
	else:
		_line(img, 5, 2, 3, 1, cyan_b)
		_line(img, 10, 2, 12, 1, cyan_b)
		_px(img, 13, 5, white_c)
		_px(img, 2, 5, white_c)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_prop_forge(frame: int) -> Image:
	# 24x26 Medieval-tech molten furnace hearth & riveted anvil brazier w/ flickering ember grate
	var img: Image = _new_img(24, 26)
	var iron_d: Color = Color("#241e21")
	var iron_m: Color = Color("#453a3d")
	var iron_l: Color = Color("#736366")
	var brass_d: Color = Color("#87591c")
	var brass_m: Color = Color("#c9912b")
	var brass_b: Color = Color("#ffe070")
	var fire_d: Color = Color("#8f1e0d")
	var fire_m: Color = Color("#eb5917")
	var fire_b: Color = Color("#ffbe3b")
	var core_w: Color = Color("#fff5b8")

	# Heavy stone/iron hearth plinth
	_rect(img, 2, 20, 20, 5, iron_d)
	_rect(img, 3, 19, 18, 4, iron_m)
	_line(img, 3, 19, 20, 19, iron_l)
	# Twin brass corner rivets
	_px(img, 4, 22, brass_b)
	_px(img, 19, 22, brass_b)

	# Upper furnace chimney hood & brass vent bands
	_rect(img, 5, 5, 14, 14, iron_d)
	_rect(img, 6, 6, 12, 13, iron_m)
	_rect(img, 7, 2, 10, 4, iron_d)
	_rect(img, 8, 3, 8, 3, iron_m)
	_line(img, 6, 6, 17, 6, brass_m)
	_line(img, 7, 3, 16, 3, brass_d)
	_px(img, 7, 6, brass_b)
	_px(img, 16, 6, brass_b)

	# Arched glowing molten ember grate window
	_ellipse(img, 11.5, 14.5, 4.8, 4.4, fire_d)
	var flare: int = 1 if (frame == 1 or frame == 2) else 0
	_ellipse(img, 11.5, 15.0 - float(flare) * 0.4, 3.8, 3.4, fire_m)
	_ellipse(img, 11.5, 15.8 - float(flare) * 0.3, 2.5, 2.1, fire_b)
	_rect(img, 10 + (1 if frame == 2 else 0), 15, 2, 2, core_w)
	# Vertical forged iron grate bars
	_line(img, 9, 11, 9, 18, iron_d)
	_line(img, 14, 11, 14, 18, iron_d)

	# Side mounted mini forged anvil horn
	_rect(img, 17, 15, 5, 2, iron_l)
	_line(img, 21, 15, 23, 14, iron_l)
	_rect(img, 18, 17, 3, 2, iron_d)

	# Rising flickering sparks / chimney smoke glow per frame
	if frame == 0:
		_px(img, 10, 1, fire_b)
		_px(img, 13, 0, fire_m)
		_px(img, 4, 12, fire_b)
	elif frame == 1:
		_px(img, 12, 1, core_w)
		_px(img, 9, 0, fire_b)
		_px(img, 19, 12, fire_m)
	elif frame == 2:
		_px(img, 11, 0, fire_b)
		_px(img, 14, 1, core_w)
		_px(img, 5, 10, fire_m)
	else:
		_px(img, 10, 2, fire_m)
		_px(img, 13, 1, fire_b)
		_px(img, 18, 11, fire_b)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_prop_ice_spire(frame: int) -> Image:
	# 20x32 Tall jagged translucent cyan-white Aether crystal glacier spire w/ shimmering gleam
	var img: Image = _new_img(20, 32)
	var slate_d: Color = Color("#1d2d40")
	var slate_m: Color = Color("#344e69")
	var snow_l: Color = Color("#b8dcf2")
	var ice_d: Color = Color("#1e5b8a")
	var ice_m: Color = Color("#32a0db")
	var cyan_b: Color = Color("#54f0ff")
	var white_c: Color = Color("#f0fcff")

	# Frosted slate base mound
	_ellipse(img, 9.5, 27.5, 7.6, 3.0, slate_d)
	_ellipse(img, 9.5, 26.8, 6.4, 2.2, slate_m)
	_line(img, 4, 26, 15, 26, snow_l)

	# Secondary flanking crystal shards
	for y: int in range(15, 27):
		var t: float = float(y - 15) / 12.0
		var w: int = maxi(1, int(round(1.0 + t * 2.2)))
		var half_w: int = w >> 1
		_rect(img, 5 - half_w, y, w, 1, ice_d)
		_px(img, 5 - half_w, y, ice_m)
		_rect(img, 14 - half_w, y + 1, w, 1, ice_d)
		_px(img, 14 - half_w + w - 1, y + 1, cyan_b)

	# Tall central jagged Aether crystal spire
	for y: int in range(3, 27):
		var t: float = float(y - 3) / 24.0
		var hw: int = maxi(1, int(round(0.6 + t * 3.8)))
		var sx: int = 10 - hw
		_rect(img, sx, y, hw * 2, 1, ice_m)
		# Shaded right facet, gleaming left specular ridge
		_rect(img, 10, y, hw, 1, ice_d)
		_px(img, sx, y, cyan_b)
		if hw >= 2:
			_px(img, sx + 1, y, white_c if (y < 10) else ice_m)
		# Center facet line
		_px(img, 9, y, cyan_b if ((y + frame) % 5 == 0) else ice_m)

	# Tip apex pixel
	_px(img, 9, 2, white_c)
	_px(img, 10, 2, cyan_b)
	_px(img, 9, 1, cyan_b if frame == 2 else white_c)

	# Animated traveling shimmer glint band across the 4 frames
	var gleam_y: int = 22 - frame * 5
	_line(img, 7, gleam_y, 12, gleam_y - 2, white_c)
	_px(img, 9, gleam_y - 1, white_c)
	if frame == 1:
		_px(img, 3, 18, white_c)
	elif frame == 2:
		_px(img, 16, 17, white_c)
	elif frame == 3:
		_px(img, 7, 5, white_c)
	else:
		_px(img, 12, 10, cyan_b)

	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_proj_void() -> Image:
	var img: Image = _new_img(10, 10)
	_ellipse(img, 4.5, 4.5, 3.6, 3.6, Color("#561c8f"))
	_ellipse(img, 4.5, 4.5, 2.4, 2.4, Color("#a94ff7"))
	_ellipse(img, 4.5, 4.5, 1.2, 1.2, Color("#f2ccff"))
	_px(img, 1, 2, Color("#cc8cff"))
	_px(img, 8, 7, Color("#cc8cff"))
	_outline(img, Color("#1f0836"))
	return img


static func _spr_proj_tech() -> Image:
	var img: Image = _new_img(12, 12)
	_line(img, 2, 6, 9, 5, Color("#19b5cf"))
	_line(img, 5, 2, 6, 9, Color("#19b5cf"))
	_ellipse(img, 5.5, 5.5, 2.6, 2.6, Color("#4ef2ff"))
	_ellipse(img, 5.5, 5.5, 1.3, 1.3, Color("#ffffff"))
	_px(img, 1, 4, Color("#4ef2ff"))
	_px(img, 10, 7, Color("#4ef2ff"))
	_px(img, 7, 1, Color("#c9ffff"))
	_px(img, 4, 10, Color("#c9ffff"))
	return img


static func _spr_proj_wave() -> Image:
	var img: Image = _new_img(18, 14)
	for y: int in range(14):
		for x: int in range(18):
			var dx: float = (float(x) - 6.0) / 9.5
			var dy: float = (float(y) - 6.5) / 6.0
			var d2: float = dx * dx + dy * dy
			if x >= 7 and d2 >= 0.42 and d2 <= 1.0:
				if d2 >= 0.80:
					_px(img, x, y, Color("#e8ffff"))
				elif d2 >= 0.62:
					_px(img, x, y, Color("#4ef2ff"))
				else:
					_px(img, x, y, Color("#f2c84b"))
	return img


static func _spr_proj_holy() -> Image:
	# 14x14 Glowing golden-white radiant hammer/star
	var img: Image = _new_img(14, 14)
	var gold_d: Color = Color("#c78114")
	var gold_m: Color = Color("#ffcb47")
	var gold_b: Color = Color("#fff2a6")
	var white_c: Color = Color("#ffffff")
	# Radiant cross star rays
	_line(img, 6, 1, 7, 12, gold_m)
	_line(img, 1, 6, 12, 7, gold_m)
	_line(img, 3, 3, 10, 10, gold_d)
	_line(img, 10, 3, 3, 10, gold_d)
	# Bright glowing warhammer/star crest head
	_ellipse(img, 6.5, 6.5, 3.6, 3.6, gold_m)
	_rect(img, 4, 4, 6, 3, gold_b)
	_rect(img, 6, 7, 2, 4, gold_b)
	_ellipse(img, 6.5, 6.2, 2.0, 2.0, gold_b)
	_px(img, 6, 6, white_c)
	_px(img, 7, 6, white_c)
	_px(img, 6, 5, white_c)
	_px(img, 7, 5, white_c)
	_outline(img, Color("#472606"))
	return img


static func _spr_proj_arcane() -> Image:
	# 12x12 Bright azure-white starlight bolt
	var img: Image = _new_img(12, 12)
	var azure_d: Color = Color("#1e63db")
	var azure_m: Color = Color("#4cb8ff")
	var cyan_b: Color = Color("#a8f4ff")
	var white_c: Color = Color("#ffffff")
	_line(img, 5, 1, 6, 10, azure_d)
	_line(img, 1, 5, 10, 6, azure_d)
	_ellipse(img, 5.5, 5.5, 3.2, 3.2, azure_m)
	_line(img, 3, 3, 8, 8, azure_m)
	_line(img, 8, 3, 3, 8, azure_m)
	_ellipse(img, 5.5, 5.5, 1.9, 1.9, cyan_b)
	_rect(img, 5, 5, 2, 2, white_c)
	_outline(img, Color("#0f1a3d"))
	return img


static func _spr_proj_shuriken() -> Image:
	# 12x12 Crisp spinning steel-green 4-point ninja star
	var img: Image = _new_img(12, 12)
	var steel_d: Color = Color("#2f4a45")
	var steel_m: Color = Color("#7da6a1")
	var jade_b: Color = Color("#46f5a3")
	var white_c: Color = Color("#ecffff")
	_line(img, 5, 1, 5, 10, steel_m)
	_line(img, 6, 1, 6, 10, steel_d)
	_line(img, 1, 5, 10, 5, steel_m)
	_line(img, 1, 6, 10, 6, steel_d)
	_rect(img, 4, 4, 4, 4, steel_m)
	_px(img, 5, 1, white_c)
	_px(img, 10, 5, white_c)
	_px(img, 6, 10, white_c)
	_px(img, 1, 6, white_c)
	_px(img, 4, 2, jade_b)
	_px(img, 9, 4, jade_b)
	_px(img, 7, 9, jade_b)
	_px(img, 2, 7, jade_b)
	_rect(img, 5, 5, 2, 2, Color(0.0, 0.0, 0.0, 0.0))
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_proj_spore() -> Image:
	# 12x12 Glowing amber-lime fungal spore pod
	var img: Image = _new_img(12, 12)
	var rim_d: Color = Color("#61261a")
	var amber_m: Color = Color("#f59929")
	var lime_g: Color = Color("#8ef257")
	var core_w: Color = Color("#f5ffd1")
	_ellipse(img, 5.5, 5.5, 3.6, 3.6, rim_d)
	_ellipse(img, 5.5, 5.5, 2.8, 2.8, amber_m)
	_ellipse(img, 5.5, 5.0, 2.0, 2.0, lime_g)
	_px(img, 5, 4, core_w)
	_px(img, 6, 5, core_w)
	_px(img, 1, 3, lime_g)
	_px(img, 10, 8, amber_m)
	_px(img, 9, 2, core_w)
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_proj_magma() -> Image:
	# 12x12 Blazing orange-red molten fireball
	var img: Image = _new_img(12, 12)
	var red_d: Color = Color("#8c1b0e")
	var org_m: Color = Color("#f25c16")
	var yel_b: Color = Color("#ffcf40")
	var white_c: Color = Color("#fff7cc")
	_ellipse(img, 6.2, 5.5, 3.8, 3.6, red_d)
	_ellipse(img, 5.8, 5.5, 3.0, 2.8, org_m)
	_ellipse(img, 5.5, 5.5, 2.0, 1.9, yel_b)
	_px(img, 5, 5, white_c)
	_px(img, 6, 5, white_c)
	_px(img, 1, 4, org_m)
	_px(img, 2, 7, yel_b)
	_px(img, 1, 6, red_d)
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_proj_ice() -> Image:
	# 14x10 Sharp crystalline frost spear pointing right
	var img: Image = _new_img(14, 10)
	var ice_d: Color = Color("#1b5280")
	var ice_m: Color = Color("#34a8eb")
	var cyan_b: Color = Color("#6bf5ff")
	var white_c: Color = Color("#f0fcff")
	_line(img, 1, 4, 12, 4, ice_m)
	_line(img, 1, 5, 11, 5, ice_d)
	_line(img, 6, 2, 12, 4, cyan_b)
	_line(img, 6, 7, 12, 5, ice_m)
	_rect(img, 5, 3, 5, 3, ice_m)
	_line(img, 4, 4, 12, 4, white_c)
	_px(img, 13, 4, white_c)
	_px(img, 2, 2, cyan_b)
	_px(img, 2, 7, cyan_b)
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_proj_boomerang() -> Image:
	# 14x14 Curved metallic-cyan Tesla blade
	var img: Image = _new_img(14, 14)
	var steel_d: Color = Color("#2f4252")
	var steel_l: Color = Color("#8fb2c9")
	var cyan_b: Color = Color("#45f0ff")
	var brass_m: Color = Color("#d9a232")
	var white_c: Color = Color("#edffff")
	_line(img, 9, 2, 4, 5, cyan_b)
	_line(img, 4, 5, 3, 8, cyan_b)
	_line(img, 3, 8, 9, 11, cyan_b)
	_line(img, 10, 3, 5, 6, steel_l)
	_line(img, 5, 6, 5, 8, steel_l)
	_line(img, 5, 8, 10, 10, steel_d)
	_px(img, 4, 6, brass_m)
	_px(img, 4, 7, brass_m)
	_px(img, 9, 2, white_c)
	_px(img, 9, 11, white_c)
	_px(img, 3, 6, white_c)
	_outline(img, OUTLINE_COLOR)
	return img


static func _spr_shadow() -> Image:
	var img: Image = _new_img(16, 8)
	for y: int in range(8):
		var dy: float = (float(y) - 3.5) / 3.4
		for x: int in range(16):
			var dx: float = (float(x) - 7.5) / 7.2
			var d: float = dx * dx + dy * dy
			if d <= 1.0:
				var alpha: float = 0.42 if d <= 0.48 else (0.28 if d <= 0.78 else 0.14)
				_px(img, x, y, Color(0.04, 0.03, 0.08, alpha))
	return img


static func _spr_fallback() -> Image:
	var img: Image = _new_img(16, 16)
	_ellipse(img, 7.5, 7.5, 5.0, 5.0, Color("#4ef2ff"))
	_ellipse(img, 7.5, 7.5, 2.5, 2.5, Color("#ffffff"))
	_outline(img, OUTLINE_COLOR)
	return img


# =============================================================================
# 16x16 ITEM ICONS
# =============================================================================

static func _build_item_icon_image(icon_id: String) -> Image:
	var img: Image = _new_img(16, 16)
	var rows: Array[String] = []
	var pal: Dictionary = {}

	match icon_id:
		"sword_1h":
			pal = {"w": Color("#d9eef2"), "s": Color("#7e98a6"), "d": Color("#465963"), "g": Color("#e8b948"), "b": Color("#6e4427")}
			rows = [
				"................",
				"............ww..",
				"...........wsw..",
				"..........wswd..",
				".........wswd...",
				"........wswd....",
				".......wswd.....",
				"...g..wswd......",
				"....gwsdg.......",
				".....ggd........",
				"....b.g.........",
				"...b............",
				"..g.............",
				"................",
				"................",
				"................",
			]
		"dagger_void":
			pal = {"v": Color("#e099ff"), "p": Color("#8f3de6"), "d": Color("#3b1a59"), "g": Color("#c99834"), "b": Color("#21122e")}
			rows = [
				"................",
				"................",
				"...........v....",
				"..........vp....",
				".........vpd....",
				"........vpd.....",
				".......vpd......",
				".....ggpd.......",
				"......gg........",
				".....b.g........",
				"....b...........",
				"...p............",
				"................",
				"................",
				"................",
				"................",
			]
		"baton_tech":
			pal = {"c": Color("#4ef2ff"), "w": Color("#e0ffff"), "b": Color("#d49e39"), "d": Color("#455661"), "s": Color("#7b92a1")}
			rows = [
				"................",
				"..........ccc...",
				".........cwwcc..",
				".........cwccc..",
				"........bbccc...",
				".......bsb......",
				"......dsd.......",
				".....dsb........",
				"....dsd.........",
				"...dbd..........",
				"..bd............",
				"..d.............",
				"................",
				"................",
				"................",
				"................",
			]
		"greatsword_2h":
			pal = {"w": Color("#e6f5f7"), "s": Color("#8aa4b3"), "d": Color("#435561"), "g": Color("#f0c04a"), "b": Color("#5c3621")}
			rows = [
				".............w..",
				"...........www..",
				"..........wswd..",
				".........wswd...",
				"........wswd....",
				".......wswd.....",
				"......wswd......",
				"..g..wswd.......",
				"...gwsdd........",
				"....ggdg........",
				"...b..g.g.......",
				"..b.............",
				".g..............",
				"................",
				"................",
				"................",
			]
		"halberd_tech":
			pal = {"w": Color("#c9f8ff"), "c": Color("#38dce8"), "s": Color("#6d8b94"), "d": Color("#394b54"), "b": Color("#8f6224")}
			rows = [
				"...........ww...",
				"..........wsw...",
				"........sswsc...",
				".......scwwc....",
				".......s..dc....",
				"........sb......",
				".......sb.......",
				"......sb........",
				".....sb.........",
				"....sb..........",
				"...sb...........",
				"..sb............",
				".b..............",
				"................",
				"................",
				"................",
			]
		"shield":
			pal = {"s": Color("#6c8591"), "l": Color("#a8c3cf"), "d": Color("#384a54"), "g": Color("#e8b948"), "t": Color("#38c9c2")}
			rows = [
				"................",
				"..gggggggggggg..",
				"..gllssggssllg..",
				"..glsllttllslg..",
				"..gllsttttsslg..",
				"..gllsttttsslg..",
				"..gsssggggsssg..",
				"...gssstttssg...",
				"...gddsttsddg...",
				"....gddggddg....",
				".....gddddg.....",
				"......gddg......",
				".......gg.......",
				"................",
				"................",
				"................",
			]
		"focus_void":
			pal = {"g": Color("#e0ae3f"), "d": Color("#754d17"), "v": Color("#b35cff"), "p": Color("#612699"), "w": Color("#f5d9ff")}
			rows = [
				"................",
				".......gg.......",
				".....g....g.....",
				"....g.pppp.g....",
				"....gpvwwvpg....",
				"....gpvvvvpg....",
				"....g.pppp.g....",
				".....g.dd.g.....",
				"......gggg......",
				".......gg.......",
				".......dd.......",
				"......gddg......",
				"................",
				"................",
				"................",
				"................",
			]
		"helm":
			pal = {"s": Color("#6b8391"), "l": Color("#a8c3cf"), "d": Color("#384a54"), "g": Color("#e8b948"), "t": Color("#42f2eb")}
			rows = [
				"................",
				".......gg.......",
				".....gllllg.....",
				"....gllssslg....",
				"...gllssssslg...",
				"...gdsstttsdg...",
				"...gdsttttsdg...",
				"...gddggggddg...",
				"....gdssssdg....",
				"....gd.dd.dg....",
				".....g....g.....",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"chest":
			pal = {"s": Color("#6b8391"), "l": Color("#a8c3cf"), "d": Color("#384a54"), "g": Color("#e8b948"), "G": Color("#ffea8f"), "c": Color("#4ef2ff")}
			rows = [
				"................",
				"..ggg.dddd.ggg..",
				".gllggssssggllg.",
				".gllssgGGgssllg.",
				".gddssgccgssddg.",
				"...dssgGGgssd...",
				"...dlssggssld...",
				"...dssssssssd...",
				"...dggssssggd...",
				"....dssssssd....",
				"....dddddddd....",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"gloves":
			pal = {"s": Color("#6b8391"), "l": Color("#a8c3cf"), "d": Color("#384a54"), "g": Color("#e8b948")}
			rows = [
				"................",
				"................",
				"....g.g..g.g....",
				"...glglg.glglg..",
				"...gsssg.gsssg..",
				"...gllsg.gllsg..",
				"...ggggg.ggggg..",
				"...dsssd.dsssd..",
				"....ddd...ddd...",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"boots":
			pal = {"s": Color("#6b8391"), "l": Color("#a8c3cf"), "d": Color("#384a54"), "g": Color("#e8b948")}
			rows = [
				"................",
				"...ggg...ggg....",
				"...gsl...gsl....",
				"...gsl...gsl....",
				"...gss...gss....",
				"...gslg..gslg...",
				"..gllss..gllss..",
				"..ddddg..ddddg..",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"amulet":
			pal = {"g": Color("#f0c04a"), "d": Color("#996a1c"), "c": Color("#4ef2ff"), "w": Color("#e3ffff")}
			rows = [
				"................",
				"....g......g....",
				"...g........g...",
				"...g........g...",
				"....g......g....",
				".....g....g.....",
				"......gggg......",
				"......gwwg......",
				".....gcwwcg.....",
				".....gccccg.....",
				"......gddg......",
				".......gg.......",
				"................",
				"................",
				"................",
				"................",
			]
		"ring":
			pal = {"g": Color("#f0c04a"), "d": Color("#996a1c"), "v": Color("#b866ff"), "w": Color("#f5d9ff")}
			rows = [
				"................",
				"......wwww......",
				".....gvvvvg.....",
				".....gvwwvg.....",
				"....g.dddd.g....",
				"...g........g...",
				"...g........g...",
				"...g........g...",
				"....g......g....",
				".....gggggg.....",
				"......dddd......",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"relic":
			pal = {"g": Color("#f0c04a"), "d": Color("#8f621e"), "c": Color("#4ef2ff"), "w": Color("#e6ffff"), "p": Color("#a955f7")}
			rows = [
				"................",
				"....gggggggg....",
				".....dcwwcd.....",
				"......gccg......",
				".......gg.......",
				"......gppg......",
				".....gpwwpg.....",
				"....gggggggg....",
				".....dccccd.....",
				"......gwwg......",
				"....gggggggg....",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"potion_hp":
			pal = {"b": Color("#9e6b3f"), "g": Color("#b8d4db"), "r": Color("#de314b"), "l": Color("#ff6b81"), "w": Color("#ffffff")}
			rows = [
				"................",
				"......bbbb......",
				"......bbbb......",
				".......gg.......",
				"......g..g......",
				".....g.ww.g.....",
				"....gllrrrlg....",
				"...glwrrrrrrg...",
				"...grrrrrrrrg...",
				"...grrrrrrrrg...",
				"....grrrrrrg....",
				".....gggggg.....",
				"................",
				"................",
				"................",
				"................",
			]
		"potion_mana":
			pal = {"b": Color("#9e6b3f"), "g": Color("#b8d4db"), "c": Color("#1d9bf0"), "l": Color("#54e6ff"), "w": Color("#ffffff")}
			rows = [
				"................",
				"......bbbb......",
				"......bbbb......",
				".......gg.......",
				"......g..g......",
				".....g.ww.g.....",
				"....gllccclg....",
				"...glwccccccg...",
				"...gccccccccg...",
				"...gccccccccg...",
				"....gccccccg....",
				".....gggggg.....",
				"................",
				"................",
				"................",
				"................",
			]
		"shard":
			pal = {"g": Color("#f5c749"), "d": Color("#a87018"), "c": Color("#4ef2ff"), "w": Color("#fffbe0")}
			rows = [
				"................",
				".......ww.......",
				"......gwcg......",
				".....gwccgg.....",
				"....gwcgcgdg....",
				"...gwcgcccgdg...",
				"...gccgggggdg...",
				"....gccccgdg....",
				".....gccgdg.....",
				"......ggdg......",
				".......gg.......",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"axe_orc":
			pal = {
				"w": Color("#d6e9f0"),
				"s": Color("#758994"),
				"d": Color("#38464f"),
				"g": Color("#45b858"),
				"b": Color("#693f22"),
				"l": Color("#9c6438"),
				"r": Color("#d9922b"),
			}
			rows = [
				"................",
				"........w..w....",
				".......wswssw...",
				"......wgsrbssw..",
				".....wgsbbdsdw..",
				".....wsbbrbsdw..",
				"......wblb.wd...",
				".....blb..wsw...",
				"....blb....w....",
				"...blb..........",
				"..blb...........",
				".rbr............",
				".rr.............",
				"................",
				"................",
				"................",
			]
		"katana":
			pal = {
				"w": Color("#f0fbff"),
				"s": Color("#9bb7c4"),
				"e": Color("#47e0b0"),
				"g": Color("#f0c243"),
				"v": Color("#5d3478"),
				"d": Color("#291838"),
			}
			rows = [
				"................",
				".............ww.",
				"............wsw.",
				"...........wse..",
				"..........wse...",
				".........wse....",
				"........wse.....",
				".......wse......",
				".....gwse.......",
				"....ggge........",
				"...dvgg.........",
				"..vdv...........",
				".dvd............",
				".gg.............",
				"................",
				"................",
			]
		"shuriken_icon":
			pal = {
				"w": Color("#ecffff"),
				"s": Color("#7f9fa8"),
				"d": Color("#374c54"),
				"e": Color("#34d99b"),
				"c": Color("#157054"),
			}
			rows = [
				"................",
				".......ww.......",
				"......wsw.......",
				"......ese.......",
				".....dsssd......",
				"....dse.esd.....",
				"..wwss...ssww...",
				".wsee..c..eesw..",
				"..wwss...ssww...",
				"....dse.esd.....",
				".....dsssd......",
				"......ese.......",
				"......wsw.......",
				".......ww.......",
				"................",
				"................",
			]
		"shotgun":
			pal = {
				"w": Color("#f0fbff"),
				"s": Color("#7f94a1"),
				"d": Color("#39464f"),
				"b": Color("#c9912b"),
				"g": Color("#ffe070"),
				"c": Color("#45f0ff"),
				"k": Color("#7d4c29"),
				"m": Color("#4f2e18"),
			}
			rows = [
				"................",
				"................",
				"................",
				"..........gg..w.",
				"...bbsssssbb.ww.",
				"..bwwcccccbbwww.",
				"..bsssssssssdww.",
				"..bdddddbbbdd...",
				"..mkmm..b.b.....",
				".mkmm...b.......",
				".kmm............",
				".mm.............",
				"................",
				"................",
				"................",
				"................",
			]
		"wand_beam":
			pal = {
				"w": Color("#ffffff"),
				"c": Color("#47f0ff"),
				"a": Color("#1d98cf"),
				"g": Color("#ffd966"),
				"b": Color("#b57e22"),
				"k": Color("#633d28"),
				"m": Color("#3b2217"),
			}
			rows = [
				"................",
				".............w..",
				"...........w.c.w",
				"..........acwwwc",
				".........gawcw..",
				"........bbgcag..",
				".......k..gbb...",
				"......km........",
				".....km.........",
				"....km..........",
				"...km...........",
				"..km............",
				"..b.............",
				"................",
				"................",
				"................",
			]
		"staff_arcane":
			pal = {
				"w": Color("#f0fbff"),
				"c": Color("#4ef2ff"),
				"v": Color("#a84ef7"),
				"p": Color("#591f8c"),
				"g": Color("#f0c243"),
				"b": Color("#a8751d"),
				"k": Color("#5c3b28"),
				"m": Color("#382216"),
			}
			rows = [
				"................",
				"..........g.g...",
				".........gvwvg..",
				"........gvcwcvg.",
				"........gvpcpvg.",
				".........gbbbg..",
				"........bk.b....",
				".......km.......",
				"......km........",
				".....km.........",
				"....km..........",
				"...km...........",
				"..km............",
				".gb.............",
				"................",
				"................",
			]
		"boomerang_icon":
			pal = {
				"w": Color("#ecffff"),
				"c": Color("#45f0ff"),
				"s": Color("#7e9ca8"),
				"d": Color("#39505c"),
				"b": Color("#c9912b"),
				"g": Color("#ffe070"),
			}
			rows = [
				"................",
				"..........wcw...",
				"........wccssw..",
				"......wccsddsw..",
				".....wcsd...dw..",
				"....wcsd........",
				"...wcgb.........",
				"...wcbg.........",
				"...wcgb.........",
				"....wcsd........",
				".....wcsd...dw..",
				"......wccsddsw..",
				"........wccssw..",
				"..........wcw...",
				"................",
				"................",
			]
		"scythe":
			pal = {
				"w": Color("#f0fbff"),
				"s": Color("#8ba1b2"),
				"d": Color("#475469"),
				"v": Color("#a855f7"),
				"k": Color("#5c3d2e"),
				"m": Color("#332018"),
				"g": Color("#d9a638"),
			}
			rows = [
				"................",
				".....wwwwwww....",
				"...wwsssssssw...",
				"..wsvdd...dgkk..",
				".wsv......gkm...",
				".wv.......km....",
				".v.......km.....",
				"........km......",
				".......km.......",
				"......km........",
				".....km.........",
				"....km..........",
				"...km...........",
				"..gg............",
				"................",
				"................",
			]
		"hoof_boots":
			pal = {
				"b": Color("#c9912b"),
				"g": Color("#ffe070"),
				"d": Color("#4a3022"),
				"m": Color("#754d33"),
				"k": Color("#261e24"),
				"h": Color("#4a3d42"),
				"e": Color("#52e892"),
			}
			rows = [
				"................",
				"................",
				"....gg....gg....",
				"...bmmb..bmmb...",
				"...beeb..beeb...",
				"...bmmb..bmmb...",
				"...dmmb..dmmb...",
				"...dmmb..dmmb...",
				"..bdddg..bdddg..",
				"..hkkhh..hkkhh..",
				".hkk.kh.hkk.kh..",
				".kkk.kk.kkk.kk..",
				"................",
				"................",
				"................",
				"................",
			]
		"lens_helm":
			pal = {
				"b": Color("#c9912b"),
				"g": Color("#ffe070"),
				"s": Color("#708694"),
				"d": Color("#36454f"),
				"l": Color("#a8c2cf"),
				"c": Color("#45f0ff"),
				"a": Color("#1682a6"),
				"w": Color("#ffffff"),
			}
			rows = [
				"................",
				"......gggg......",
				"....bbssssbb....",
				"...blssslsssb...",
				"...bsggbggssb...",
				"..bdsgwccgaadb..",
				"..bdsgwcwaaadb..",
				"..bdsgcccaaad...",
				"..bdssgbbgssd...",
				"...bdssssssdb...",
				"...bddddddddb...",
				"....bb....bb....",
				"................",
				"................",
				"................",
				"................",
			]
		"wisp_relic":
			pal = {
				"g": Color("#ffe070"),
				"b": Color("#b07b20"),
				"d": Color("#3d4d57"),
				"e": Color("#4cf2a8"),
				"c": Color("#3ce6ff"),
				"w": Color("#f0ffff"),
				"s": Color("#78a3ad"),
			}
			rows = [
				"................",
				".......gg.......",
				"......b..b......",
				"......gggg......",
				".....bssbsb.....",
				"....bs.ec.sb....",
				"....bs.ww.sb....",
				"....b.ecce.b....",
				"....b.seec.b....",
				"....bs.ee.sb....",
				".....bssssb.....",
				"......gggg......",
				".......bb.......",
				"................",
				"................",
				"................",
			]
		"mushroom_amulet":
			pal = {
				"g": Color("#ffe070"),
				"b": Color("#b57e22"),
				"r": Color("#d92b48"),
				"o": Color("#f27a24"),
				"w": Color("#fff0c2"),
				"k": Color("#c9b08f"),
				"m": Color("#876d50"),
				"e": Color("#7df056"),
			}
			rows = [
				"................",
				"...g........g...",
				"....g......g....",
				".....g.bb.g.....",
				"......bggb......",
				".....rrwwrr.....",
				"...rrwroorrwr...",
				"..rroorrwrrorr..",
				"..oooorrrroooo..",
				"...oekkkkkkeo...",
				"......kmmk......",
				"......kmmk......",
				".......kk.......",
				"................",
				"................",
				"................",
			]
		_:
			pal = {"g": Color("#e0ae3f"), "c": Color("#4ef2ff"), "s": Color("#5a7380"), "w": Color("#e6ffff")}
			rows = [
				"................",
				".......gg.......",
				"......gssg......",
				".....gsccsg.....",
				"....gscwwcsg....",
				"...gscwwwwcsg...",
				"...gsccwwccsg...",
				"....gsccccsg....",
				".....gssssg.....",
				"......gssg......",
				".......gg.......",
				"................",
				"................",
				"................",
				"................",
				"................",
			]

	_draw_ascii(img, rows, pal)
	_outline(img, OUTLINE_COLOR)
	return img


# =============================================================================
# 16x16 SKILL & TREE ICONS (ALL 23 IDs)
# =============================================================================

static func _build_skill_icon_image(icon_id: String) -> Image:
	var img: Image = _new_img(16, 16)
	var rows: Array[String] = []
	var pal: Dictionary = {}

	match icon_id:
		# --- Universal ---
		"skill_weapon":
			pal = {
				"w": Color("#eefaff"),
				"s": Color("#95b2c2"),
				"d": Color("#4c6270"),
				"g": Color("#e8b642"),
				"b": Color("#6e4326"),
				"c": Color("#4ef2ff"),
			}
			rows = [
				"................",
				"...........cww..",
				"..........cwsww.",
				".........cwswd..",
				"........cwswd...",
				".......cwswd....",
				"..g...cwswd.....",
				"...g.cwswd......",
				"....gwswg.......",
				"....ggdg........",
				"...b..g.........",
				"..bg............",
				".g..............",
				"................",
				"................",
				"................",
			]
		"skill_dash":
			pal = {
				"c": Color("#38ebff"),
				"w": Color("#e6ffff"),
				"s": Color("#7c99ab"),
				"d": Color("#3a4f5e"),
				"g": Color("#f5c84c"),
			}
			rows = [
				"................",
				"................",
				"....cccccw......",
				"..cccc..gws.....",
				".......ggwsd....",
				".gggggg.ggsd....",
				"..gg...gsssd....",
				"....cccc.gssd...",
				"..ccc..gsssdss..",
				".......ggwwssd..",
				"........dddddd..",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_empty":
			pal = {
				"d": Color("#212733"),
				"m": Color("#343d4f"),
				"l": Color("#4d5970"),
			}
			rows = [
				"................",
				"................",
				".......mm.......",
				"......mddm......",
				".....md..dm.....",
				"....md.ll.dm....",
				"...md.l..l.dm...",
				"..md.l.dd.l.dm..",
				"..md.l.dd.l.dm..",
				"...md.l..l.dm...",
				"....md.ll.dm....",
				".....md..dm.....",
				"......mddm......",
				".......mm.......",
				"................",
				"................",
			]
		# --- Tree emblems ---
		"tree_cleric":
			pal = {
				"g": Color("#e8b642"),
				"d": Color("#8f6219"),
				"y": Color("#ffec94"),
				"w": Color("#ffffff"),
				"s": Color("#7f97a6"),
			}
			rows = [
				"................",
				".......yy.......",
				"......gwwg......",
				"..ss..gwwg..ss..",
				"...sggyyyyggs...",
				".yggwwwwwwwwggy.",
				".gwwyyyyyyyywwg.",
				"...sggyyyyggs...",
				"....ddgwwgdd....",
				"......gwwg......",
				"......gyyg......",
				"......gddg......",
				".......gg.......",
				"................",
				"................",
				"................",
			]
		"tree_mage":
			pal = {
				"a": Color("#3084eb"),
				"c": Color("#47e8ff"),
				"C": Color("#a8f9ff"),
				"w": Color("#e6ffff"),
				"g": Color("#e8b642"),
				"d": Color("#7d581b"),
			}
			rows = [
				"................",
				".......cc.......",
				"......cwwc..g...",
				".....acwwca.g...",
				"..g..acwwca.....",
				"..d.g.aCCa.g....",
				"....gcwwwwcg....",
				"...g.awwwwa.g...",
				"....g.acca.g....",
				".....d.cc.d.....",
				"....g..aa..g....",
				"...g..dggd..g...",
				"................",
				"................",
				"................",
				"................",
			]
		"tree_warlock":
			pal = {
				"p": Color("#7c2dc7"),
				"v": Color("#c86bff"),
				"w": Color("#f5d9ff"),
				"r": Color("#de356d"),
				"d": Color("#2d1345"),
			}
			rows = [
				"................",
				"..v..........v..",
				"..pv........vp..",
				"...pv.pppp.vp...",
				"...pdpvwwvpdp...",
				"...dpvrwwrvpd...",
				"....pvvrrvvp....",
				"....dppppppd....",
				".....p.vv.p.....",
				"....d..ww..d....",
				".....p.vv.p.....",
				"......pppp......",
				"................",
				"................",
				"................",
				"................",
			]
		"tree_engineer":
			pal = {
				"b": Color("#c9912b"),
				"y": Color("#ffde6b"),
				"d": Color("#6e4815"),
				"c": Color("#47f0ff"),
				"w": Color("#e6ffff"),
			}
			rows = [
				"................",
				".....bb..bb.....",
				"...bbyyyyyybb...",
				"...byddccddyb...",
				"..byydcwwcdyyb..",
				"..bydcwwwwcdyb..",
				"...bdcwcwccdb...",
				"...bdccwwccdb...",
				"..bydcwcccdyyb..",
				"..byydccccdyyb..",
				"...byddbbddyb...",
				"...bbyyyyyybb...",
				".....bb..bb.....",
				"................",
				"................",
				"................",
			]
		# --- Cleric ---
		"skill_cleric_aegis":
			pal = {
				"g": Color("#ebba44"),
				"y": Color("#fff09c"),
				"w": Color("#ffffff"),
				"s": Color("#7391a1"),
				"d": Color("#384c59"),
			}
			rows = [
				"................",
				"..yyyyyyyyyyyy..",
				"..gsssgyygsssg..",
				"..gssywwwwyssg..",
				"..gsywwwwwwysg..",
				"..gsssgyygsssg..",
				"..gssgwwwwgssg..",
				"...gdgwwwwgdg...",
				"...gddgyygddg...",
				"....gddwwddg....",
				".....gdyydg.....",
				"......gddg......",
				".......gg.......",
				"................",
				"................",
				"................",
			]
		"skill_cleric_vow":
			pal = {
				"g": Color("#ebb83f"),
				"y": Color("#ffed91"),
				"w": Color("#ffffff"),
				"d": Color("#8c5e16"),
				"a": Color("#d47e28"),
			}
			rows = [
				"................",
				".......w........",
				"....y..w..y.....",
				".....y.w.y......",
				"......ywy.......",
				"...yygwwwgyy....",
				"....gwywwyg.....",
				"....gyywwyg.....",
				".....gwwwg......",
				"......gyg.......",
				"......gwg.......",
				".....dgagd......",
				"....ggyyggg.....",
				"................",
				"................",
				"................",
			]
		"skill_cleric_hammer":
			pal = {
				"g": Color("#ebb83f"),
				"y": Color("#ffea82"),
				"w": Color("#ffffff"),
				"b": Color("#6e4326"),
				"d": Color("#8a5c14"),
			}
			rows = [
				"................",
				"....yyyyyy......",
				"...gwwwwwwg.y...",
				"...gwwyyyyg..y..",
				"...gwwwwwwgd....",
				"....ggggggb.w...",
				"......b..b.ww...",
				".....b...bw.w...",
				"....b...y..y....",
				"...b...y..y.....",
				"..b.............",
				"..d.............",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_cleric_consecration":
			pal = {
				"g": Color("#e8b63c"),
				"y": Color("#ffef96"),
				"w": Color("#ffffff"),
				"s": Color("#536873"),
				"d": Color("#8c5e16"),
			}
			rows = [
				"................",
				"......ywwy......",
				"......gwwg......",
				"......gwwg......",
				"......ywwy......",
				".....ygwwgy.....",
				"...yyggwwggyy...",
				"..yggsswwssggy..",
				"..gdsygwwgysdg..",
				"..gdsggggggsdg..",
				"...yygssssgyy...",
				"....dggggggd....",
				"................",
				"................",
				"................",
				"................",
			]
		# --- Mage ---
		"skill_mage_bolt":
			pal = {
				"a": Color("#2a7ceb"),
				"c": Color("#4ceeff"),
				"w": Color("#ffffff"),
				"d": Color("#1d3e8f"),
			}
			rows = [
				"................",
				"............cc..",
				"..........cwwwc.",
				".........cwwwwwc",
				"........acwwwwwc",
				".......aacwwwwa.",
				"......caacwwca..",
				".....dc.accac...",
				"....dc.a.aa.....",
				"...dc..a........",
				"..c...d.........",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_mage_mind":
			pal = {
				"a": Color("#2c80eb"),
				"c": Color("#4cf0ff"),
				"w": Color("#ffffff"),
				"d": Color("#1b356e"),
				"v": Color("#9a6bff"),
			}
			rows = [
				"................",
				".......vv.......",
				"....vv.cc.vv....",
				"...v..aaaa..v...",
				"..c.aawwwwaa.c..",
				".c.aawccccwaa.c.",
				".c.awcwccwcwa.c.",
				".c.aawccccwaa.c.",
				"..c.aawwwwaa.c..",
				"...d..aaaa..d...",
				"....dd.cc.dd....",
				".......vv.......",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_mage_nova":
			pal = {
				"w": Color("#ffffff"),
				"c": Color("#4cf0ff"),
				"C": Color("#a8f9ff"),
				"a": Color("#2e88ff"),
				"v": Color("#b266ff"),
			}
			rows = [
				"................",
				".......ww.......",
				"..v....cc....v..",
				"...v..aCCa..v...",
				"....vcwwwwcv....",
				"..aaacwwwwcaaa..",
				".cwwwwwwwwwwwwc.",
				".cwwwwwwwwwwwwc.",
				"..aaacwwwwcaaa..",
				"....vcwwwwcv....",
				"...v..acca..v...",
				"..v....cc....v..",
				".......ww.......",
				"................",
				"................",
				"................",
			]
		"skill_mage_echo":
			pal = {
				"c": Color("#4cf0ff"),
				"w": Color("#e8ffff"),
				"a": Color("#3085ff"),
				"v": Color("#b86bff"),
				"p": Color("#6c2db5"),
			}
			rows = [
				"................",
				"....cc..........",
				"...cwwc...pp....",
				"..cw..wc.pvvp...",
				"..cw..wcpv..vp..",
				"..cwwwwcpv..vp..",
				"...cwwc.pv..vp..",
				"....cc..pvvvpp..",
				".........pvvp...",
				"....aa....pp....",
				"...a..a.........",
				"..a.ww.a........",
				"...a..a.........",
				"................",
				"................",
				"................",
			]
		# --- Warlock ---
		"skill_warlock_lance":
			pal = {
				"d": Color("#38114d"),
				"p": Color("#8b2ec7"),
				"v": Color("#d878ff"),
				"r": Color("#eb386e"),
				"w": Color("#ffe3f2"),
			}
			rows = [
				"................",
				"............rw..",
				"...........rvw..",
				"..........rvp...",
				".........rvp....",
				"....d...rvp.....",
				"...dp..rvp......",
				"....p.rvp.......",
				"...d.rvp........",
				"..d.rvp.........",
				"...rpd..........",
				"..pd............",
				".d..............",
				"................",
				"................",
				"................",
			]
		"skill_warlock_pact":
			pal = {
				"r": Color("#de285c"),
				"v": Color("#d473ff"),
				"p": Color("#7524a8"),
				"g": Color("#ebb842"),
				"w": Color("#ffe0ee"),
			}
			rows = [
				"................",
				".....gggggg.....",
				"...ggpvvvvrgg...",
				"..gpvrrrrrrvpg..",
				"..gpvrwwwwrvpg..",
				"..g.pvrwwrvp.g..",
				"..g..pvrrvp..g..",
				"...g..pppp..g...",
				"...gg..rr..gg...",
				"....gg.ww.gg....",
				".....gg..gg.....",
				"......gggg......",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_warlock_entropy":
			pal = {
				"d": Color("#2a0f40"),
				"p": Color("#7d2ec2"),
				"v": Color("#d478ff"),
				"w": Color("#f5d9ff"),
				"r": Color("#cf3261"),
			}
			rows = [
				"................",
				"....vvvvvv......",
				"..vvppppppv.r...",
				".vpdd....ddvp...",
				".vpd.vvvv.dvp...",
				"..pdvwwwwvdpp...",
				"..pdvwddwvd.p...",
				"...pvvwwvvp.d...",
				"...ddppppd..d...",
				".r...dddd..v....",
				"......vv..v.....",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_warlock_harvest":
			pal = {
				"d": Color("#2e2040"),
				"p": Color("#7c35bf"),
				"v": Color("#cb75ff"),
				"g": Color("#54f0b4"),
				"w": Color("#e6fff5"),
				"b": Color("#573a2b"),
			}
			rows = [
				"................",
				"....ppppvvv.....",
				"..ppvvvvvwwv....",
				".pdvv..bb.vvp...",
				".pd...bb..p.d...",
				"..p..bb..gw.....",
				"....bb..gwwg....",
				"...bb....gg.....",
				"..bb............",
				"..b......g......",
				".b......gwg.....",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		# --- Engineer ---
		"skill_eng_tesla":
			pal = {
				"b": Color("#c9912b"),
				"y": Color("#ffde6b"),
				"c": Color("#47f0ff"),
				"w": Color("#e8ffff"),
				"s": Color("#5c7482"),
			}
			rows = [
				"................",
				".......cc..w....",
				"......cwwcc.....",
				"...cc..cc..c....",
				"..w...yyyy..c...",
				".....bssssb.....",
				".....bccccb.....",
				".....bssssb.....",
				"....bbcyycbb....",
				"....bssssssb....",
				"...bbssssssbb...",
				"...byyyyyyyyb...",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_eng_coil":
			pal = {
				"b": Color("#b87a24"),
				"y": Color("#ffcf54"),
				"c": Color("#47f0ff"),
				"w": Color("#e8ffff"),
				"d": Color("#593a14"),
			}
			rows = [
				"................",
				".......cw.......",
				"....bbbbbbbb....",
				"...byyyyyyyyb...",
				"..c.dddddddd.c..",
				"...byyyyyyyyb...",
				"..w.dddddddd.w..",
				"...byyyyyyyyb...",
				"..c.dddddddd.c..",
				"...byyyyyyyyb...",
				"....dddddddd....",
				"......cwwc......",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_eng_turret":
			pal = {
				"s": Color("#637d8c"),
				"d": Color("#34444f"),
				"b": Color("#c9912b"),
				"y": Color("#ffde6b"),
				"c": Color("#47f0ff"),
				"w": Color("#e8ffff"),
			}
			rows = [
				"................",
				"......cc........",
				".....cwwc.......",
				"......yy........",
				"...bbbbbbbb.....",
				"...bssssssb..w..",
				"...bsbssbssswww.",
				"...bssssssdd.w..",
				"...dddddddd.....",
				"....d.d..d......",
				"...d..d...d.....",
				"..bb..bb..bb....",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_eng_swarm":
			pal = {
				"s": Color("#6b8594"),
				"b": Color("#c9912b"),
				"c": Color("#47f0ff"),
				"w": Color("#e8ffff"),
			}
			rows = [
				"................",
				"....b.c.........",
				"...sswsc........",
				"....bbb...b.c...",
				".........sswsc..",
				"..c.......bbb...",
				".b.c.c..........",
				"sswsc..c..b.....",
				".bbb..c..sswsc..",
				"..........bbb...",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		# --- Ninja ---
		"tree_ninja":
			pal = {
				"d": Color("#1d162e"),
				"v": Color("#472e66"),
				"p": Color("#784fa8"),
				"e": Color("#3df5a2"),
				"w": Color("#e3fff0"),
				"s": Color("#8fa8b5"),
			}
			rows = [
				"................",
				".....vvvvv......",
				"...vvppppvv.....",
				"...vpddddpv.....",
				"..vvdd.ddvv.....",
				"..vdewe.ewdv....",
				"..vvdd...dvv....",
				"...vvddddddvp...",
				"..eepvvvvvvpppp.",
				".eeepppvvppppp..",
				"...ssppppvv..pp.",
				"..ss..vvvv...p..",
				".s....v..v......",
				"................",
				"................",
				"................",
			]
		"skill_ninja_clones":
			pal = {
				"d": Color("#1f1833"),
				"v": Color("#4b306e"),
				"p": Color("#7d56ad"),
				"e": Color("#3df5a2"),
				"w": Color("#e3fff0"),
				"c": Color("#1a6b54"),
			}
			rows = [
				"................",
				"...vvv....ppp...",
				"..vdddv..pvvvp..",
				"..vwewv..pewep..",
				"..vdddv..pvvvp..",
				"..vvvvc..cpppp..",
				".vvcvvv..ppcppp.",
				".v.cvvc..p.cpcp.",
				"...c.c...c..c.c.",
				"..cc.cc..cc..cc.",
				"...c........c...",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_ninja_agility":
			pal = {
				"e": Color("#3df5a2"),
				"c": Color("#36e0f5"),
				"w": Color("#e8ffff"),
				"v": Color("#5c3a85"),
				"d": Color("#241838"),
			}
			rows = [
				"................",
				".........ww.....",
				".......wwvv.....",
				"......cevvvd....",
				"....cceevvv.....",
				"...cee..ddd.....",
				"..cc...dvvd.....",
				".cc..ddvv..ee...",
				"....dwww..eww...",
				"...d...cee......",
				".....ccc........",
				"...eee..........",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_ninja_shuriken":
			pal = {
				"w": Color("#ecffff"),
				"s": Color("#82a3ab"),
				"d": Color("#395057"),
				"e": Color("#3df5a2"),
				"c": Color("#20c2c9"),
			}
			rows = [
				"................",
				"...cc..w...cc...",
				"..c...wsw....c..",
				".c....ese.....c.",
				".....dsssd......",
				"....dse.esd.....",
				"..wwss...ssww...",
				".wsee..c..eesw..",
				"..wwss...ssww...",
				"....dse.esd.....",
				".....dsssd......",
				".c....ese.....c.",
				"..c...wsw....c..",
				"...cc..w...cc...",
				"................",
				"................",
			]
		"skill_ninja_ambush":
			pal = {
				"d": Color("#1d142b"),
				"v": Color("#522f78"),
				"r": Color("#e62e4d"),
				"w": Color("#f5ffff"),
				"s": Color("#8fa3b0"),
				"g": Color("#ffd966"),
			}
			rows = [
				"................",
				".....vvvvv..ww..",
				"...vvdddd..wsw..",
				"..vdd.....wswr..",
				".vdd.....wswr...",
				".vd.....wswr....",
				".vd...ggswr.....",
				".vd....dgg......",
				".vdd..d.r.......",
				"..vdd..r........",
				"...vvddd..g.....",
				".....vvvvvv.....",
				"................",
				"................",
				"................",
				"................",
			]
		# --- Orc ---
		"tree_orc":
			pal = {
				"g": Color("#4eb54c"),
				"d": Color("#255c2b"),
				"r": Color("#d93232"),
				"w": Color("#f7f0d4"),
				"s": Color("#7c878f"),
				"b": Color("#c9912b"),
				"k": Color("#2b1e1c"),
			}
			rows = [
				"................",
				"..ss........ss..",
				"..sbs.gggg.sbs..",
				"...ssgggrggss...",
				"...gggrgggrgg...",
				"...gdkkggkkdg...",
				"...ggdggggdgg...",
				"...gdwddddwdg...",
				"...gdwwddwwdg...",
				"....dggggggd....",
				".....dddddd.....",
				"......b..b......",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_orc_whirlwind":
			pal = {
				"w": Color("#fff5db"),
				"o": Color("#f57c1f"),
				"r": Color("#c92a2a"),
				"s": Color("#8fa3ad"),
				"d": Color("#3f4f59"),
				"g": Color("#ffd452"),
			}
			rows = [
				"................",
				"....rrrrrww.....",
				"..rroooowssw....",
				".ro....wgsdsw...",
				".ro..ss.ggd.r...",
				".r..wsswws..o...",
				".o...ddgg...o...",
				".o...r.gg...r...",
				".r..swggss..r...",
				"..r.wdsgw..or...",
				"...rwsswoooor...",
				"....wwrrrrr.....",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_orc_thick_skin":
			pal = {
				"g": Color("#46ab52"),
				"d": Color("#23592c"),
				"s": Color("#768794"),
				"l": Color("#b8ccd9"),
				"b": Color("#c9912b"),
				"y": Color("#ffe070"),
			}
			rows = [
				"................",
				"...s..yyyy..s...",
				"..ssbbbbbbbbss..",
				"...bsggggggsb...",
				"..sbgydggdygbs..",
				"...bggdggdggb...",
				"...bsggyyggsb...",
				"...bddggggddb...",
				"....bdggggdb....",
				".....bdggdb.....",
				"......bddb......",
				".......yy.......",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_orc_warcry":
			pal = {
				"r": Color("#e03131"),
				"o": Color("#ff922b"),
				"y": Color("#ffe066"),
				"g": Color("#4cb856"),
				"d": Color("#25592b"),
				"w": Color("#fff4cc"),
			}
			rows = [
				"................",
				"..w...gg...y..r.",
				".ww..gggg..yo..r",
				"...gggdgg...y.r.",
				"...gdwwwd..yo..r",
				"...gdw.wd..y..r.",
				"...gdwwwd..yo..r",
				"...ggdggd...y.r.",
				"....dddd...yo..r",
				"............y.r.",
				"................",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		"skill_orc_bloodfury":
			pal = {
				"r": Color("#d92121"),
				"o": Color("#ff6f1c"),
				"y": Color("#ffd94d"),
				"w": Color("#fff8d6"),
				"s": Color("#82929e"),
				"d": Color("#38434d"),
			}
			rows = [
				"................",
				".......rr.......",
				"......rorr..r...",
				"..r..rooyr.ro...",
				".ro..ooyyoro....",
				".roo.wywyyoo....",
				".rso.dsssd.o....",
				"..swsdwwdswr....",
				"..rysdwwdsyr....",
				"...r.dddd.r.....",
				"....rr..rr......",
				"................",
				"................",
				"................",
				"................",
				"................",
			]
		_:
			pal = {"g": Color("#e8b642"), "c": Color("#4ef2ff"), "w": Color("#e8ffff"), "s": Color("#556d7a")}
			rows = [
				"................",
				".......gg.......",
				"......gssg......",
				".....gsccsg.....",
				"....gscwwcsg....",
				"...gscwwwwcsg...",
				"...gsccwwccsg...",
				"....gsccccsg....",
				".....gssssg.....",
				"......gssg......",
				".......gg.......",
				"................",
				"................",
				"................",
				"................",
				"................",
			]

	_draw_ascii(img, rows, pal)
	_outline(img, OUTLINE_COLOR)
	return img
