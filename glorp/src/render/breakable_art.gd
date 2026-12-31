class_name BreakableArt
extends RefCounted
## Objetos que se rompen: qué hay en cada bioma y su dibujo (entero, tocado y restos).

const SIZE: Vector2i = Vector2i(20, 24)
## Fila del dibujo que pisa el suelo.
const FOOT: int = 21

## shape: dibujo. tone y mark: color del cuerpo y del detalle. hits: golpes que aguanta.
## sfx: [sonido, tono, volumen]. glow: luz propia (radio, 0 = nada). puff: qué suelta al romperse,
## además de polvo (tipo de FxParticles.burst; "" = nada).
const KINDS: Dictionary = {
	"spore_pod": {"shape": "pod", "tone": "#b8763c", "mark": "#8ff0b4", "hits": 1, "sfx": ["die_spore_crawler", 1.25, -13.0], "glow": 26.0, "puff": "mote"},
	"field_crate": {"shape": "crate", "tone": "#7d5c3a", "mark": "#b08a56", "hits": 2, "sfx": ["hit", 0.72, -7.0], "glow": 0.0, "puff": ""},
	"clay_pot": {"shape": "pot", "tone": "#9c5f42", "mark": "#d8b27c", "hits": 1, "sfx": ["hit", 1.45, -8.0], "glow": 0.0, "puff": ""},
	"oil_drum": {"shape": "drum", "tone": "#8a4a2a", "mark": "#e0a040", "hits": 2, "sfx": ["die_coil_drone", 0.90, -13.0], "glow": 0.0, "puff": "spark"},
	"iron_crate": {"shape": "crate", "tone": "#5e5450", "mark": "#a07850", "hits": 2, "sfx": ["hit", 0.60, -6.5], "glow": 0.0, "puff": "spark"},
	"slag_heap": {"shape": "heap", "tone": "#4c3c38", "mark": "#ff8a30", "hits": 1, "sfx": ["slam", 1.35, -13.0], "glow": 24.0, "puff": "ember"},
	"ice_crystal": {"shape": "crystal", "tone": "#3a7cb0", "mark": "#9adcf4", "hits": 1, "sfx": ["frost", 1.20, -10.0], "glow": 18.0, "puff": "shard"},
	"frozen_pot": {"shape": "pot", "tone": "#6a86a8", "mark": "#d2ecfa", "hits": 1, "sfx": ["hit", 1.55, -8.0], "glow": 0.0, "puff": "shard"},
	"cool_box": {"shape": "cooler", "tone": "#8a9088", "mark": "#7fd4ff", "hits": 2, "sfx": ["die_coil_drone", 1.15, -14.0], "glow": 0.0, "puff": "shard"},
	"snow_crate": {"shape": "crate", "tone": "#665a50", "mark": "#9a8c7c", "hits": 2, "sfx": ["hit", 0.72, -7.0], "glow": 0.0, "puff": ""},
	"volt_pod": {"shape": "bulb", "tone": "#5c7a34", "mark": "#d8ff60", "hits": 1, "sfx": ["tesla_zap", 1.15, -13.0], "glow": 28.0, "puff": "spark"},
	"bog_barrel": {"shape": "barrel", "tone": "#6a5236", "mark": "#7c8a4a", "hits": 2, "sfx": ["hit", 0.66, -7.0], "glow": 0.0, "puff": ""},
	"specimen_jar": {"shape": "jar", "tone": "#78a098", "mark": "#b8e060", "hits": 1, "sfx": ["frost", 1.45, -11.0], "glow": 0.0, "puff": "mote"},
	"suitcase": {"shape": "suitcase", "tone": "#7a4c34", "mark": "#c89a58", "hits": 1, "sfx": ["hit", 0.85, -8.0], "glow": 0.0, "puff": ""},
	"old_clock": {"shape": "clock", "tone": "#6b4a30", "mark": "#e8dcb0", "hits": 1, "sfx": ["boss_tick", 1.00, -9.0], "glow": 0.0, "puff": "spark"},
	"bone_heap": {"shape": "bones", "tone": "#b8aa88", "mark": "#efe4c4", "hits": 1, "sfx": ["die_bone_sentinel", 1.30, -13.0], "glow": 0.0, "puff": ""},
	"brass_barrel": {"shape": "drum", "tone": "#8a682e", "mark": "#f0cf78", "hits": 2, "sfx": ["die_coil_drone", 0.85, -13.0], "glow": 0.0, "puff": "spark"},
	"ash_urn": {"shape": "pot", "tone": "#6c604e", "mark": "#c8a860", "hits": 1, "sfx": ["hit", 1.30, -8.0], "glow": 0.0, "puff": ""},
	"void_urn": {"shape": "pot", "tone": "#4a3664", "mark": "#d49aff", "hits": 1, "sfx": ["hit", 1.20, -8.0], "glow": 0.0, "puff": "mote"},
	"dark_crystal": {"shape": "crystal", "tone": "#8450c0", "mark": "#f0c8ff", "hits": 1, "sfx": ["frost", 0.90, -10.0], "glow": 26.0, "puff": "shard"},
	"coil_can": {"shape": "drum", "tone": "#3c4664", "mark": "#42e8dc", "hits": 2, "sfx": ["tesla_zap", 0.90, -13.0], "glow": 0.0, "puff": "spark"},
	"glass_bulb": {"shape": "crystal", "tone": "#2f8f94", "mark": "#d8fff6", "hits": 1, "sfx": ["frost", 1.35, -10.0], "glow": 22.0, "puff": "shard"},
	"sand_urn": {"shape": "pot", "tone": "#a07468", "mark": "#e0b898", "hits": 1, "sfx": ["hit", 1.38, -8.0], "glow": 0.0, "puff": ""},
	"dig_crate": {"shape": "crate", "tone": "#8a6a50", "mark": "#c8a070", "hits": 2, "sfx": ["hit", 0.76, -7.0], "glow": 0.0, "puff": ""},
	"wax_cell": {"shape": "comb", "tone": "#b8802c", "mark": "#ffc848", "hits": 1, "sfx": ["hit", 1.60, -9.0], "glow": 22.0, "puff": "mote"},
	"honey_jar": {"shape": "jar", "tone": "#d8b468", "mark": "#f09018", "hits": 1, "sfx": ["frost", 1.10, -11.0], "glow": 18.0, "puff": "mote"},
	"amber_lump": {"shape": "crystal", "tone": "#a85a0c", "mark": "#ffd66a", "hits": 1, "sfx": ["frost", 0.80, -10.0], "glow": 24.0, "puff": "shard"},
	"book_pile": {"shape": "books", "tone": "#6a4a3c", "mark": "#d8ccaa", "hits": 1, "sfx": ["hit", 0.95, -8.0], "glow": 0.0, "puff": "mote"},
	"ink_barrel": {"shape": "barrel", "tone": "#4a3c40", "mark": "#4a5aa0", "hits": 2, "sfx": ["hit", 0.62, -7.0], "glow": 0.0, "puff": "mote"},
	"paper_box": {"shape": "crate", "tone": "#9a8c6c", "mark": "#d8ccaa", "hits": 1, "sfx": ["hit", 1.12, -9.0], "glow": 0.0, "puff": ""},
}

const SETS: Dictionary = {
	GameEnums.ZoneType.OVERWORLD: ["spore_pod", "field_crate", "clay_pot"],
	GameEnums.ZoneType.ASHEN_FOUNDRY: ["oil_drum", "iron_crate", "slag_heap"],
	GameEnums.ZoneType.CRYSTAL_GLACIER: ["ice_crystal", "frozen_pot"],
	GameEnums.ZoneType.ASHFROST_PASS: ["cool_box", "snow_crate", "ice_crystal"],
	GameEnums.ZoneType.VOLT_MARSH: ["volt_pod", "bog_barrel", "specimen_jar"],
	GameEnums.ZoneType.DROWNED_RAILS: ["suitcase", "old_clock", "bog_barrel", "field_crate"],
	GameEnums.ZoneType.BONE_CLOCKWORK: ["bone_heap", "ash_urn", "brass_barrel"],
	GameEnums.ZoneType.DUNGEON_BOSS: ["void_urn", "dark_crystal", "coil_can"],
	GameEnums.ZoneType.GLASS_DUNES: ["sand_urn", "glass_bulb", "dig_crate"],
	GameEnums.ZoneType.AMBER_HIVE: ["wax_cell", "honey_jar", "amber_lump"],
	GameEnums.ZoneType.ENDLESS_ARCHIVE: ["book_pile", "paper_box", "ink_barrel"],
}
## Bajo tierra cambia el surtido donde el sitio lo pide.
const CAVE_SETS: Dictionary = {
	GameEnums.ZoneType.OVERWORLD: ["spore_pod", "clay_pot"],
	GameEnums.ZoneType.BONE_CLOCKWORK: ["bone_heap", "ash_urn"],
}

static var _cache: Dictionary = {}


static func kinds_of(zone: ZoneData) -> Array:
	if zone.underground and CAVE_SETS.has(zone.zone_type):
		return CAVE_SETS[zone.zone_type]
	return SETS.get(zone.zone_type, [])


## Colores de los pedazos, de luz a sombra, y el del detalle al final.
static func colors(kind: String) -> Array[Color]:
	var r: Array[Color] = PixelBrush.ramp(Color(str(KINDS[kind]["tone"])))
	return [r[2], r[1], r[0], Color(str(KINDS[kind]["mark"]))]


## state: 0 entero, 1 tocado, 2 restos en el suelo.
static func texture(kind: String, state: int) -> Texture2D:
	var key: String = "%s_%d" % [kind, state]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(draw(kind, state))
	return _cache[key]


static func draw(kind: String, state: int) -> Image:
	var img: Image = PixelBrush.canvas(SIZE.x, SIZE.y)
	var r: Array[Color] = PixelBrush.ramp(Color(str(KINDS[kind]["tone"])))
	var m: Array[Color] = PixelBrush.ramp(Color(str(KINDS[kind]["mark"])))
	if state == 2:
		_remains(img, r, m, kind.hash())
		return img
	match str(KINDS[kind]["shape"]):
		"crate": _crate(img, r, m)
		"barrel": _barrel(img, r, m)
		"drum": _drum(img, r, m)
		"pot": _pot(img, r, m)
		"pod": _pod(img, r, m)
		"crystal": _crystal(img, r, m)
		"bulb": _bulb(img, r, m)
		"comb": _comb(img, r, m)
		"books": _books(img, r, m)
		"heap": _heap(img, r, m)
		"bones": _bones(img, r, m)
		"cooler": _cooler(img, r, m)
		"jar": _jar(img, r, m)
		"suitcase": _suitcase(img, r, m)
		"clock": _clock(img, r, m)
	if state == 1:
		_crack(img)
	PixelBrush.outline(img)
	return img


static func _crate(img: Image, r: Array[Color], m: Array[Color]) -> void:
	PixelBrush.rect(img, 3, 7, 14, 4, r[2]) # tapa
	PixelBrush.rect(img, 3, 11, 14, 10, r[1])
	for y: int in [13, 16, 19]:
		PixelBrush.rect(img, 4, y, 12, 1, r[0])
	PixelBrush.line(img, Vector2(5, 19), Vector2(14, 12), m[1])
	for x: int in [3, 15]:
		PixelBrush.rect(img, x, 11, 2, 10, m[0])
	PixelBrush.rect(img, 3, 10, 14, 1, m[1])
	PixelBrush.rect(img, 3, 8, 14, 1, r[1])
	for x: int in [3, 16]:
		PixelBrush.px(img, x, 12, m[3])
		PixelBrush.px(img, x, 19, m[2])


static func _barrel(img: Image, r: Array[Color], m: Array[Color]) -> void:
	for y: int in range(6, 21):
		var bulge: int = 6 if absi(y - 13) < 5 else 5
		for x: int in range(10 - bulge, 10 + bulge):
			var k: int = 2 if x < 8 else (0 if x > 13 else 1)
			PixelBrush.px(img, x, y, r[0] if (x - 4) % 3 == 0 else r[k])
	PixelBrush.disc(img, 10.0, 6.0, 5.0, 2.0, r[0])
	for y: int in [9, 17]:
		PixelBrush.rect(img, 4, y, 12, 1, m[1])
		PixelBrush.rect(img, 5, y, 3, 1, m[3])
	PixelBrush.rect(img, 9, 12, 2, 2, m[0])


static func _drum(img: Image, r: Array[Color], m: Array[Color]) -> void:
	for x: int in range(4, 16):
		var k: int = 2 if x == 5 or x == 6 else (0 if x > 12 else 1)
		PixelBrush.rect(img, x, 6, 1, 15, r[k])
	PixelBrush.disc(img, 10.0, 6.0, 6.0, 2.5, r[2])
	PixelBrush.disc(img, 10.0, 6.0, 4.5, 1.5, r[0])
	for y: int in [10, 16]:
		PixelBrush.rect(img, 4, y, 12, 1, r[0])
		PixelBrush.rect(img, 5, y - 1, 3, 1, r[3])
	PixelBrush.rect(img, 7, 12, 5, 3, m[1])
	PixelBrush.rect(img, 9, 12, 1, 3, PixelBrush.INK)
	PixelBrush.px(img, 13, 5, m[2])


static func _pot(img: Image, r: Array[Color], m: Array[Color]) -> void:
	PixelBrush.blob(img, 10.0, 15.0, 6.5, 6.0, r)
	PixelBrush.rect(img, 8, 7, 5, 3, r[1])
	PixelBrush.rect(img, 7, 6, 7, 2, r[2])
	PixelBrush.rect(img, 8, 6, 5, 1, PixelBrush.INK)
	for x: int in range(4, 16):
		PixelBrush.px(img, x, 13 + (x % 2), m[1] if x < 13 else m[0])
	PixelBrush.px(img, 7, 11, r[3])


static func _pod(img: Image, r: Array[Color], m: Array[Color]) -> void:
	PixelBrush.rect(img, 8, 14, 4, 7, Color("#b8ac94"))
	PixelBrush.rect(img, 11, 14, 1, 7, Color("#7c7264"))
	PixelBrush.blob(img, 10.0, 11.0, 7.0, 6.0, r)
	for p: Vector2i in [Vector2i(6, 10), Vector2i(10, 7), Vector2i(13, 11), Vector2i(9, 12)]:
		PixelBrush.rect(img, p.x, p.y, 2, 2, m[1])
		PixelBrush.px(img, p.x, p.y, m[3])
	PixelBrush.blob(img, 15.5, 18.0, 2.5, 2.5, r)
	PixelBrush.px(img, 15, 17, m[2])


## Bulbo eléctrico de la ciénaga: vaina en el suelo, entre hojas.
static func _bulb(img: Image, r: Array[Color], m: Array[Color]) -> void:
	for s: int in [-1, 1]:
		PixelBrush.line(img, Vector2(10, 20), Vector2(10 + s * 8, 14), r[0], 2)
		PixelBrush.line(img, Vector2(10, 20), Vector2(10 + s * 7, 18), r[1], 2)
	PixelBrush.blob(img, 10.0, 13.0, 5.5, 7.0, r)
	for x: int in [7, 10, 13]:
		PixelBrush.line(img, Vector2(10, 6), Vector2(x, 19), r[0])
	PixelBrush.disc(img, 10.0, 13.0, 2.0, 3.0, m[1])
	PixelBrush.px(img, 9, 12, m[3])


static func _comb(img: Image, r: Array[Color], m: Array[Color]) -> void:
	for c: Array in [[6, 16], [14, 16], [10, 9]]:
		for dx: int in range(-4, 5):
			var tall: int = 5 - absi(dx) / 2
			PixelBrush.rect(img, int(c[0]) + dx, int(c[1]) - tall, 1, tall * 2, r[2] if dx < -1 else r[1])
		PixelBrush.disc(img, float(c[0]) + 0.5, float(c[1]), 2.6, 3.0, r[0])
		PixelBrush.disc(img, float(c[0]) + 0.5, float(c[1]) + 1.0, 2.0, 2.0, m[1])
		PixelBrush.px(img, int(c[0]) - 1, int(c[1]), m[3])
	PixelBrush.line(img, Vector2(12, 13), Vector2(12, 17), m[2])


static func _books(img: Image, r: Array[Color], m: Array[Color]) -> void:
	var covers: Array[Color] = [Color("#3c5890"), Color("#8c3a44"), Color("#4a7258"), r[1]]
	var y: int = 17
	for i: int in range(4):
		var x: int = [2, 4, 2, 5][i]
		var w: int = [16, 13, 14, 11][i]
		PixelBrush.rect(img, x, y, w, 4, covers[i])
		PixelBrush.rect(img, x, y, w, 1, covers[i].lightened(0.25))
		PixelBrush.rect(img, x + w - 3, y + 1, 3, 2, m[1])
		PixelBrush.rect(img, x + 2, y + 1, 1, 3, covers[i].lightened(0.4))
		y -= 4
	PixelBrush.line(img, Vector2(12, 5), Vector2(15, 9), m[2])


static func _crystal(img: Image, r: Array[Color], m: Array[Color]) -> void:
	for s: Array in [[6, 9, 2, -2], [14, 11, 2, 2], [10, 3, 3, 0]]:
		for y: int in range(int(s[1]), 21):
			var u: float = float(y - int(s[1])) / float(21 - int(s[1]))
			var half: int = mini(int(s[2]), (y - int(s[1])) / 2 + 1)
			var cx: int = int(s[0]) + roundi(float(s[3]) * (1.0 - u))
			PixelBrush.rect(img, cx - half, y, half, 1, r[2])
			PixelBrush.rect(img, cx, y, half + 1, 1, r[1] if y % 5 != 0 else r[0])
			PixelBrush.px(img, cx - 1, y, m[1] if y % 4 != 0 else m[3])
	PixelBrush.rect(img, 4, 19, 12, 2, r[0])


static func _heap(img: Image, r: Array[Color], m: Array[Color]) -> void:
	PixelBrush.blob(img, 10.0, 18.0, 8.0, 5.0, r)
	PixelBrush.blob(img, 8.0, 13.0, 4.5, 4.0, r)
	PixelBrush.blob(img, 13.0, 15.0, 3.5, 3.0, r)
	PixelBrush.line(img, Vector2(5, 18), Vector2(10, 16), m[1])
	PixelBrush.line(img, Vector2(10, 16), Vector2(15, 19), m[1])
	PixelBrush.line(img, Vector2(8, 12), Vector2(10, 16), m[2])
	PixelBrush.px(img, 10, 16, m[3])
	PixelBrush.rect(img, 1, 21, 18, 3, Color.TRANSPARENT)


static func _bones(img: Image, r: Array[Color], m: Array[Color]) -> void:
	PixelBrush.blob(img, 10.0, 18.5, 8.0, 4.0, PixelBrush.ramp(Color(r[0])))
	for b: Array in [[3, 19, 11, 14], [16, 19, 8, 13], [5, 14, 15, 17], [7, 20, 16, 15]]:
		PixelBrush.line(img, Vector2(b[0], b[1]), Vector2(b[2], b[3]), r[1], 2)
		PixelBrush.rect(img, b[0] - 1, b[1] - 1, 2, 2, m[1])
		PixelBrush.rect(img, b[2], b[3] - 1, 2, 2, m[1])
	PixelBrush.blob(img, 10.0, 10.0, 4.5, 4.0, m) # calavera
	PixelBrush.rect(img, 8, 13, 5, 2, m[1])
	for x: int in [8, 11]:
		PixelBrush.rect(img, x, 10, 2, 2, PixelBrush.INK)
	PixelBrush.rect(img, 1, 21, 18, 3, Color.TRANSPARENT)


static func _cooler(img: Image, r: Array[Color], m: Array[Color]) -> void:
	PixelBrush.rect(img, 3, 10, 14, 11, r[1])
	PixelBrush.rect(img, 3, 8, 14, 3, r[2])
	PixelBrush.rect(img, 14, 11, 3, 10, r[0])
	PixelBrush.rect(img, 3, 11, 14, 1, m[1]) # la junta deja escapar el frío
	PixelBrush.rect(img, 7, 7, 6, 1, r[0])
	PixelBrush.rect(img, 6, 14, 5, 3, m[0])
	PixelBrush.rect(img, 6, 14, 5, 1, m[3])
	PixelBrush.rect(img, 3, 18, 2, 2, Color("#8a4a2a"))


static func _jar(img: Image, r: Array[Color], m: Array[Color]) -> void:
	PixelBrush.rect(img, 5, 8, 10, 13, r[1])
	PixelBrush.rect(img, 6, 11, 8, 9, m[0])
	PixelBrush.blob(img, 10.0, 15.0, 2.5, 2.5, m)
	PixelBrush.px(img, 10, 15, PixelBrush.INK)
	PixelBrush.rect(img, 6, 9, 1, 10, r[3])
	PixelBrush.rect(img, 13, 9, 1, 11, r[0])
	PixelBrush.rect(img, 5, 6, 10, 2, Color("#6a5236"))
	PixelBrush.rect(img, 6, 6, 4, 1, Color("#98794e"))


static func _suitcase(img: Image, r: Array[Color], m: Array[Color]) -> void:
	PixelBrush.rect(img, 2, 10, 16, 11, r[1])
	PixelBrush.rect(img, 2, 10, 16, 2, r[2])
	PixelBrush.rect(img, 2, 15, 16, 1, r[0])
	PixelBrush.rect(img, 7, 7, 6, 1, r[0])
	PixelBrush.rect(img, 7, 7, 1, 3, r[0])
	PixelBrush.rect(img, 12, 7, 1, 3, r[0])
	for x: int in [5, 13]:
		PixelBrush.rect(img, x, 10, 2, 11, m[0])
		PixelBrush.rect(img, x, 14, 2, 2, m[3])
	PixelBrush.rect(img, 9, 17, 3, 2, Color("#6fc2a8")) # etiqueta de viaje


static func _clock(img: Image, r: Array[Color], m: Array[Color]) -> void:
	PixelBrush.rect(img, 4, 8, 12, 13, r[1])
	PixelBrush.rect(img, 14, 9, 2, 12, r[0])
	PixelBrush.rect(img, 6, 5, 8, 3, r[2])
	PixelBrush.rect(img, 3, 19, 14, 2, r[2])
	PixelBrush.disc(img, 10.0, 12.5, 4.5, 4.5, m[1])
	PixelBrush.line(img, Vector2(10, 12), Vector2(10, 9), PixelBrush.INK)
	PixelBrush.line(img, Vector2(10, 12), Vector2(12, 13), PixelBrush.INK)


## Primer golpe: una grieta y un trozo que falta.
static func _crack(img: Image) -> void:
	for p: Vector2i in [Vector2i(9, 8), Vector2i(9, 9), Vector2i(10, 10), Vector2i(11, 11), Vector2i(10, 12), Vector2i(9, 13), Vector2i(10, 14), Vector2i(12, 12), Vector2i(13, 13), Vector2i(8, 14), Vector2i(7, 15)]:
		if img.get_pixelv(p).a > 0.0:
			img.set_pixelv(p, PixelBrush.INK)
	for p: Vector2i in [Vector2i(14, 6), Vector2i(15, 6), Vector2i(15, 7), Vector2i(16, 7), Vector2i(14, 7), Vector2i(16, 8)]:
		img.set_pixelv(p, Color.TRANSPARENT)


static func _remains(img: Image, r: Array[Color], m: Array[Color], salt: int) -> void:
	for i: int in range(11):
		var h: int = PixelArtFactory._hash2(i, salt & 1023, 41)
		var x: int = 2 + (h & 15)
		var y: int = 16 + ((h >> 5) % 6)
		var w: int = 1 + ((h >> 9) & 3)
		PixelBrush.rect(img, x, y + 1, mini(w, 19 - x), 1, Color(PixelBrush.INK, 0.5))
		PixelBrush.rect(img, x, y, mini(w, 19 - x), 1, r[(h >> 12) % 3] if i % 4 != 0 else m[0])
