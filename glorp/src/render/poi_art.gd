class_name PoiArt
extends RefCounted
## Dibujo de los lugares de interés y del portal al Bastión. La forma la pone el tipo; la piedra,
## los adornos y la luz, la zona. Cada combinación se dibuja una vez y se guarda.

const W: int = 52
const H: int = 54
## Línea del suelo dentro del lienzo.
const G: int = 49
const COUNT: int = 4

## stone: material del pedestal. trim: remates. glow: luz de la zona.
const BIOMES: Dictionary = {
	"overworld": {"stone": Color("#77715f"), "trim": Color("#5f8f4a"), "glow": Color("#7cff9e")},
	"ashen_foundry": {"stone": Color("#5e4c4a"), "trim": Color("#a4532c"), "glow": Color("#ff8a3c")},
	"ashfrost_pass": {"stone": Color("#5c6372"), "trim": Color("#86aec4"), "glow": Color("#ff944d")},
	"crystal_glacier": {"stone": Color("#7c92ae"), "trim": Color("#b9e6f5"), "glow": Color("#a6f0ff")},
	"volt_marsh": {"stone": Color("#58644c"), "trim": Color("#8a5a30"), "glow": Color("#c8f046")},
	"drowned_rails": {"stone": Color("#595c57"), "trim": Color("#8a5738"), "glow": Color("#6fc2a8")},
	"bone_clockwork": {"stone": Color("#b4a27e"), "trim": Color("#b98a3c"), "glow": Color("#ffb347")},
	"dungeon_boss": {"stone": Color("#524a6c"), "trim": Color("#7a6cae"), "glow": Color("#b46bff")},
	"glass_dunes": {"stone": Color("#a08a80"), "trim": Color("#3aa8a0"), "glow": Color("#7cf0e4")},
	"amber_hive": {"stone": Color("#9a6a34"), "trim": Color("#d9a441"), "glow": Color("#ffc23e")},
	"endless_archive": {"stone": Color("#6a5a5c"), "trim": Color("#b08848"), "glow": Color("#ffcf80")},
	"cave": {"stone": Color("#524d58"), "trim": Color("#746b7d"), "glow": Color("#8fd8ff")},
}

static var _cache: Dictionary = {}


static func _cave_parent(biome: String) -> String:
	if biome.ends_with("_cave2"):
		return biome.trim_suffix("_cave2")
	if biome.ends_with("_cave"):
		return biome.trim_suffix("_cave")
	return ""


static func _palette_for(biome: String) -> Dictionary:
	if BIOMES.has(biome):
		return BIOMES[biome] as Dictionary
	var parent: String = _cave_parent(biome)
	if parent != "" and BIOMES.has(parent):
		var base: Dictionary = BIOMES[parent] as Dictionary
		var cave_base: Dictionary = BIOMES["cave"] as Dictionary
		return {
			"stone": (cave_base["stone"] as Color).lerp((base["stone"] as Color).darkened(0.28), 0.45),
			"trim": (base["trim"] as Color).darkened(0.18),
			"glow": base["glow"] as Color,
		}
	return BIOMES["overworld"] as Dictionary


static func frames(kind: String, variant: String, biome: String, stage: int) -> Array[Texture2D]:
	var key: String = "%s:%s:%s:%d" % [kind, variant, biome, stage]
	if not _cache.has(key):
		var made: Array[Texture2D] = []
		var b: Dictionary = _palette_for(biome)
		for f: int in range(1 if stage == PoiDirector.DONE else COUNT):
			made.append(ImageTexture.create_from_image(_draw(kind, variant, biome, b, stage, f)))
		_cache[key] = made
	return _cache[key] as Array[Texture2D]


## Señal de 7×7 para el minimapa, distinta por tipo.
const MARKS: Dictionary = {
	"shrine": ["...#...", "..###..", ".#####.", "...#...", "...#...", "..###..", "......."],
	"cursed_chest": ["#######", "#.....#", "#######", "#..#..#", "#..#..#", "#######", "......."],
	"camp": ["...#...", "..###..", "..#.#..", ".##.##.", ".#...#.", "##...##", "......."],
	"well": [".#####.", "#.....#", "#.....#", "#.....#", "#.....#", ".#####.", "......."],
	"totem": ["#######", ".#.#.#.", ".#####.", ".#.#.#.", ".#####.", ".#.#.#.", ".#####."],
	"vending": [".#####.", ".#..##.", ".#..##.", ".#####.", ".#...#.", ".#####.", "......."],
	"stash": ["#.....#", ".#...#.", "..#.#..", "...#...", "..#.#..", ".#...#.", "#.....#"],
	"graveyard": ["...#...", "...#...", ".#####.", "...#...", "...#...", "...#...", "......."],
}


static func mark(kind: String, color: Color) -> Texture2D:
	var key: String = "mark:%s:%s" % [kind, color.to_html()]
	if not _cache.has(key):
		var img: Image = PixelBrush.canvas(9, 9)
		var rows: Array = MARKS[kind]
		for y: int in range(7):
			for x: int in range(7):
				if str(rows[y])[x] == "#":
					img.set_pixel(x + 1, y + 1, color)
		PixelBrush.outline(img)
		_cache[key] = ImageTexture.create_from_image(img)
	return _cache[key] as Texture2D


static func portal_frames() -> Array[Texture2D]:
	if not _cache.has("portal"):
		var made: Array[Texture2D] = []
		for f: int in range(8):
			made.append(ImageTexture.create_from_image(_portal(f)))
		_cache["portal"] = made
	return _cache["portal"] as Array[Texture2D]


static func _draw(kind: String, variant: String, biome: String, b: Dictionary, stage: int, f: int) -> Image:
	var img: Image = PixelBrush.canvas(W, H)
	var stone: Array[Color] = PixelBrush.ramp(b["stone"])
	var trim: Array[Color] = PixelBrush.ramp(b["trim"])
	var done: bool = stage == PoiDirector.DONE
	var glow: Color = Color("#4a4658") if done else b["glow"] as Color
	match kind:
		"shrine":
			if variant == "idol":
				_idol(img, stone, trim, done, f)
			else:
				_shrine(img, stone, trim, variant, done, f)
		"cursed_chest":
			_cursed_chest(img, stone, trim, stage, f)
		"camp":
			_camp(img, trim, glow, done, f)
		"well":
			_well(img, stone, trim, done, f)
		"totem":
			_totem(img, stone, trim, stage, f)
		"vending":
			_vending(img, trim, done, f)
		"stash":
			_stash(img, stone, trim, done, f)
		"graveyard":
			_graveyard(img, stone, trim, glow, stage, f)
	_dress(img, biome, b, glow, f)
	PixelBrush.outline(img)
	if done:
		_fade(img)
	return img


# Lo agotado pierde color, pero se sigue reconociendo.
static func _fade(img: Image) -> void:
	for y: int in range(H):
		for x: int in range(W):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.0:
				var v: float = c.get_luminance() * 0.8
				img.set_pixel(x, y, Color(lerpf(c.r, v, 0.6) * 0.82, lerpf(c.g, v, 0.6) * 0.82, lerpf(c.b, v, 0.6) * 0.86, c.a))


## Lo que la zona le ha hecho al lugar con los años.
static func _dress(img: Image, biome: String, b: Dictionary, glow: Color, f: int) -> void:
	var trim: Array[Color] = PixelBrush.ramp(b["trim"])
	match biome:
		"overworld":
			for m: Vector3 in [Vector3(7, G - 1, 4), Vector3(45, G - 1, 5), Vector3(13, G, 3)]:
				PixelBrush.blob(img, m.x, m.y, m.z, 2.2, trim)
			# Setas
			PixelBrush.rect(img, 5, G - 6, 2, 4, Color("#e8dcc0"))
			PixelBrush.blob(img, 6.0, G - 7.0, 3.4, 2.2, PixelBrush.ramp(Color("#e8963b")))
			PixelBrush.px(img, 5, G - 8, Color("#fff3d0"))
		"ashen_foundry":
			for x: int in [6, 10, 43, 47]:
				PixelBrush.rect(img, x, G - 1 - x % 3, 3, 2 + x % 3, Color("#2c2226"))
			for i: int in range(3):
				PixelBrush.px(img, 7 + i * 19, G - 1, glow if (f + i) % 4 < 2 else Color("#a4361c"))
		"ashfrost_pass":
			# Basalto escarchado y brasas atrapadas en hielo junto al pedestal
			for st: Vector3i in [Vector3i(5, 8, 1), Vector3i(45, 9, -1)]:
				PixelBrush.rect(img, st.x, G - st.y, 4, st.y, Color("#3a4150"))
				PixelBrush.rect(img, st.x, G - st.y, 3, 2, trim[2])
				PixelBrush.px(img, st.x + 1, G - st.y, Color("#dff6ff"))
			PixelBrush.blob(img, 9.0, G - 1.0, 4.0, 2.0, trim)
			PixelBrush.px(img, 7, G - 2, glow if f % 2 == 0 else Color("#b8431c"))
			PixelBrush.px(img, 46, G - 3, glow if f % 2 == 1 else Color("#b8431c"))
		"crystal_glacier":
			for s: Vector3 in [Vector3(5, 9, 1), Vector3(9, 5, 0), Vector3(46, 11, 1), Vector3(42, 5, 0)]:
				PixelBrush.line(img, Vector2(s.x, G), Vector2(s.x + s.z, G - s.y), trim[2], 2)
				PixelBrush.px(img, int(s.x + s.z), G - int(s.y), Color.WHITE)
		"volt_marsh":
			for r: Vector3 in [Vector3(4, 12, -1), Vector3(7, 8, 1), Vector3(47, 13, 1), Vector3(44, 7, -1)]:
				PixelBrush.line(img, Vector2(r.x, G), Vector2(r.x + r.z, G - r.y), Color("#4f7038"))
				PixelBrush.rect(img, int(r.x + r.z), G - int(r.y) - 2, 2, 3, trim[2])
			PixelBrush.px(img, 5 + f % 3, G - 15, glow)
		"drowned_rails":
			# Traviesas rotas, trozo de raíl oxidado y pequeño engranaje húmedo
			PixelBrush.rect(img, 4, G - 2, 8, 2, Color("#4c3a2a"))
			PixelBrush.line(img, Vector2(6, G), Vector2(4, G - 9), Color("#6d7780"), 2)
			PixelBrush.line(img, Vector2(6, G), Vector2(4, G - 9), trim[2], 1)
			PixelBrush.blob(img, 45.0, G - 1.0, 4.5, 2.0, PixelBrush.ramp(Color("#38543d")))
			_gear(img, Vector2(46, G - 4), 3.2, trim, f)
			PixelBrush.px(img, 5, G - 9, glow if f % 2 == 0 else Color("#e8b85a"))
		"bone_clockwork":
			PixelBrush.blob(img, 6.0, G - 2.0, 3.5, 3.0, PixelBrush.ramp(Color("#e8d9b0")))
			PixelBrush.px(img, 5, G - 2, PixelBrush.INK)
			PixelBrush.px(img, 7, G - 2, PixelBrush.INK)
			_gear(img, Vector2(46, G - 3), 4.0, trim, f)
		"dungeon_boss":
			for s: int in [-1, 1]:
				PixelBrush.line(img, Vector2(26 + s * 24, G), Vector2(26 + s * 17, G - 3), trim[1], 2)
				PixelBrush.px(img, 26 + s * (18 + f), G - 2, glow)
		"glass_dunes":
			# Arena arrimada y esquirlas
			for s: Vector3 in [Vector3(4, 9, 1), Vector3(47, 11, 0), Vector3(43, 5, 1)]:
				PixelBrush.line(img, Vector2(s.x, G), Vector2(s.x + s.z, G - s.y), trim[2], 2)
				PixelBrush.px(img, int(s.x + s.z), G - int(s.y) + f % 2, Color("#e0fff8"))
			PixelBrush.blob(img, 9.0, G - 0.5, 7.0, 2.4, PixelBrush.ramp(Color("#b98a78")))
			PixelBrush.blob(img, 43.0, G, 6.0, 2.0, PixelBrush.ramp(Color("#b98a78")))
		"amber_hive":
			# Chorreones de cera y un charquito de miel
			PixelBrush.blob(img, 7.0, G - 1.0, 5.0, 3.0, trim)
			PixelBrush.blob(img, 6.0, G - 4.0, 2.6, 2.4, trim)
			PixelBrush.disc(img, 45.0, G, 5.0, 1.8, Color("#f0930c"))
			PixelBrush.px(img, 43 + f, G - 1, Color("#ffe9a0"))
		"endless_archive":
			# Libros amontonados y una hoja suelta
			for i: int in range(3):
				var cover: Color = [Color("#8c3a44"), Color("#3c5890"), Color("#4a7258")][i]
				PixelBrush.rect(img, 3 + i % 2, G - 2 - i * 3, 9, 3, cover)
				PixelBrush.rect(img, 9 + i % 2, G - 1 - i * 3, 3, 1, Color("#e6d8b4"))
			PixelBrush.rect(img, 42, G - 2, 6, 3, Color("#e6d8b4"))
			PixelBrush.rect(img, 43, G - 1, 4, 1, Color("#3c4a8c"))
			PixelBrush.px(img, 47, G - 3 - f % 2, glow)
		_:
			# Cavernas ("cave" y cualquier "<zona>_cave[2]"): estalagmitas y rastro mineral del bioma madre
			var rock: Array[Color] = PixelBrush.ramp(Color("#46424d"))
			for st: Vector3i in [Vector3i(5, 10, 0), Vector3i(9, 6, 0), Vector3i(46, 11, 0), Vector3i(42, 6, 0)]:
				PixelBrush.line(img, Vector2(st.x, G), Vector2(st.x, G - st.y), rock[1], 3)
				PixelBrush.line(img, Vector2(st.x - 1, G), Vector2(st.x - 1, G - st.y + 1), rock[2], 1)
			var parent: String = _cave_parent(biome)
			if parent == "overworld":
				PixelBrush.rect(img, 7, G - 5, 2, 4, Color("#dcd2b4"))
				PixelBrush.blob(img, 8.0, G - 6.0, 3.0, 2.0, PixelBrush.ramp(glow))
			elif parent == "bone_clockwork":
				PixelBrush.blob(img, 8.0, G - 2.0, 3.0, 2.6, PixelBrush.ramp(Color("#d8caa4")))
				PixelBrush.px(img, 7, G - 2, PixelBrush.INK)
			else:
				PixelBrush.px(img, 5, G - 10, glow if f % 2 == 0 else Color.WHITE)
				PixelBrush.px(img, 46, G - 11, glow if f % 2 == 1 else Color.WHITE)


static func _gear(img: Image, c: Vector2, r: float, ramp: Array[Color], f: int) -> void:
	for i: int in range(6):
		var a: float = TAU * (float(i) + float(f) * 0.25) / 6.0
		PixelBrush.rect(img, roundi(c.x + cos(a) * r) - 1, roundi(c.y + sin(a) * r) - 1, 2, 2, ramp[1])
	PixelBrush.blob(img, c.x, c.y, r - 0.4, r - 0.4, ramp)
	PixelBrush.px(img, int(c.x), int(c.y), PixelBrush.INK)


## Losa escalonada sobre la que se apoya casi todo.
static func _slab(img: Image, half: int, stone: Array[Color], tall: int = 5) -> void:
	PixelBrush.rect(img, 26 - half, G - 2, half * 2, 3, stone[0])
	PixelBrush.rect(img, 26 - half, G - 2, half * 2, 1, stone[1])
	PixelBrush.rect(img, 28 - half, G - tall, half * 2 - 4, tall - 2, stone[1])
	PixelBrush.rect(img, 28 - half, G - tall, half * 2 - 4, 1, stone[2])
	PixelBrush.rect(img, 25, G - tall + 1, 1, tall - 2, stone[0])


# --- Santuarios ----------------------------------------------------------------------------

static func _shrine(img: Image, stone: Array[Color], trim: Array[Color], variant: String, done: bool, f: int) -> void:
	var c: Color = PoiCatalog.SHRINES[variant]["color"] as Color
	var lit: Array[Color] = PixelBrush.ramp(Color("#4a4658") if done else c)
	_slab(img, 17, stone, 7)
	# Hornacina de dos columnas con tejadillo
	for x: int in [13, 34]:
		PixelBrush.rect(img, x, 17, 5, 26, stone[1])
		PixelBrush.rect(img, x, 17, 1, 26, stone[2])
		PixelBrush.rect(img, x + 4, 17, 1, 26, stone[0])
		PixelBrush.rect(img, x - 1, 40, 7, 3, stone[2])
		PixelBrush.rect(img, x - 1, 16, 7, 2, trim[2])
	PixelBrush.rect(img, 18, 18, 16, 25, Color("#1c1830"))
	for i: int in range(8):
		PixelBrush.rect(img, 10 + i * 2, 15 - i, 32 - i * 4, 1, stone[2 if i % 3 == 0 else 1])
	PixelBrush.rect(img, 24, 5, 4, 4, trim[2])
	# Llama u ofrenda flotante con el emblema del santuario
	var y: float = 29.0 + ([0.0, -1.0, -1.0, 0.0][f] as float)
	if not done:
		PixelBrush.disc(img, 26.0, y, 7.5, 8.5, Color(c, 0.30))
	match variant:
		"fury":
			PixelBrush.blob(img, 26.0, y + 2.0, 4.6, 5.0, lit)
			PixelBrush.line(img, Vector2(26, y), Vector2(25 + f % 3, y - 9.0), lit[2], 3)
			PixelBrush.line(img, Vector2(23, y + 1), Vector2(22 + f % 2, y - 5.0), lit[1], 2)
			PixelBrush.disc(img, 26.0, y + 3.0, 2.0, 2.6, lit[3])
		"stone":
			PixelBrush.rect(img, 21, int(y) - 5, 10, 8, lit[1])
			PixelBrush.rect(img, 21, int(y) - 5, 10, 2, lit[3])
			PixelBrush.rect(img, 23, int(y) + 3, 6, 3, lit[1])
			PixelBrush.rect(img, 25, int(y) + 6, 2, 2, lit[0])
			PixelBrush.rect(img, 25, int(y) - 4, 2, 9, lit[0])
		"haste":
			for i: int in range(3):
				var o: int = (i * 4 + f) % 12 - 6
				PixelBrush.line(img, Vector2(21, y + o - 3.0), Vector2(26, y + o), lit[2 if i == 0 else 1], 2)
				PixelBrush.line(img, Vector2(26, y + o), Vector2(30, y + o - 3.0), lit[2 if i == 0 else 1], 2)
		_:
			# Copa
			PixelBrush.rect(img, 21, int(y) - 5, 10, 2, lit[3])
			PixelBrush.blob(img, 26.0, y - 2.0, 5.0, 4.0, lit)
			PixelBrush.rect(img, 25, int(y) + 1, 2, 5, lit[1])
			PixelBrush.rect(img, 22, int(y) + 6, 8, 2, lit[1])
			PixelBrush.px(img, 26, int(y) - 7 - f % 2, lit[2])
	if not done:
		for i: int in range(4):
			PixelBrush.px(img, 20 + (i * 5 + f * 3) % 13, 39 - (i * 7 + f * 4) % 20, lit[3])


static func _idol(img: Image, stone: Array[Color], trim: Array[Color], done: bool, f: int) -> void:
	var dark: Array[Color] = PixelBrush.ramp(Color("#3c3050"))
	var eye: Color = Color("#4a4658") if done else ([Color("#c24bff"), Color("#e08bff"), Color("#ffd8ff"), Color("#e08bff")][f] as Color)
	_slab(img, 15, stone, 6)
	PixelBrush.blob(img, 26.0, 36.0, 11.0, 8.5, dark)
	PixelBrush.blob(img, 26.0, 21.0, 9.0, 10.0, dark)
	# Cuernos y tres ojos que no parpadean a la vez
	for s: int in [-1, 1]:
		PixelBrush.line(img, Vector2(26 + s * 7, 15), Vector2(26 + s * 13, 9), trim[2], 3)
		PixelBrush.line(img, Vector2(26 + s * 13, 9), Vector2(26 + s * 11, 3), trim[3], 2)
		PixelBrush.rect(img, 26 + s * 4 - 1, 21, 3, 3, eye)
		PixelBrush.line(img, Vector2(26 + s * 9, 33), Vector2(26 + s * 4, 39), dark[2], 3)
	PixelBrush.rect(img, 25, 14, 3, 4, eye)
	PixelBrush.rect(img, 22, 27, 9, 2, PixelBrush.INK)
	for x: int in [23, 26, 29]:
		PixelBrush.px(img, x, 27, Color("#e8dcc0"))
	# Cuenco del pago
	PixelBrush.blob(img, 26.0, 39.0, 6.0, 2.8, PixelBrush.ramp(Color("#8a1f3c") if not done else Color("#4a4658")))
	if not done:
		PixelBrush.px(img, 22 + f * 2, 36 - f, Color("#ff5e7a"))


# --- Retos ---------------------------------------------------------------------------------

static func _cursed_chest(img: Image, stone: Array[Color], trim: Array[Color], stage: int, f: int) -> void:
	var wood: Array[Color] = PixelBrush.ramp(Color("#4a2338"))
	var iron: Array[Color] = PixelBrush.ramp(Color("#6b6478"))
	var awake: bool = stage == PoiDirector.ACTIVE
	var open: bool = stage == PoiDirector.DONE
	_slab(img, 19, stone, 6)
	PixelBrush.rect(img, 12, 29, 28, 14, wood[1])
	PixelBrush.rect(img, 12, 40, 28, 3, wood[0])
	var lid: int = 14 if open else (20 - ([0, 2, 1, 3][f] if awake else 0))
	PixelBrush.rect(img, 12, lid + 1, 28, 8, wood[2])
	PixelBrush.rect(img, 14, lid - 1, 24, 2, wood[2])
	PixelBrush.rect(img, 12, lid + 7, 28, 2, wood[0])
	if open:
		PixelBrush.rect(img, 13, 23, 26, 6, PixelBrush.INK)
	elif awake:
		PixelBrush.rect(img, 13, lid + 9, 26, 29 - lid - 9, Color("#ff5e7a"))
		for x: int in range(14, 38, 4):
			PixelBrush.px(img, x + f % 2, lid + 9, Color("#fff0e0"))
	for x: int in [14, 35]:
		PixelBrush.rect(img, x, lid, 3, 9, iron[2])
		PixelBrush.rect(img, x, 29, 3, 14, iron[1])
	PixelBrush.rect(img, 22, 31, 8, 7, iron[2])
	PixelBrush.rect(img, 25, 33, 2, 3, PixelBrush.INK)
	if stage == PoiDirector.IDLE:
		# Precinto de papel y cadenas
		PixelBrush.line(img, Vector2(12, 22), Vector2(39, 42), iron[3], 2)
		PixelBrush.line(img, Vector2(39, 22), Vector2(12, 42), iron[3], 2)
		PixelBrush.rect(img, 21, 27, 10, 9, Color("#f0e2b8"))
		PixelBrush.rect(img, 23, 29, 6, 1, Color("#8a1f3c"))
		PixelBrush.rect(img, 23, 31, 4, 1, Color("#8a1f3c"))
		PixelBrush.disc(img, 29.0, 35.0, 2.6, 2.6, Color("#ff5e7a") if f < 2 else Color("#c93444"))
	for x: int in [9, 41]:
		PixelBrush.rect(img, x, 33, 3, 10, Color("#e8dcc0"))
		PixelBrush.rect(img, x + 1, 30 - (f + x) % 2, 1, 3, Color("#ff5e7a") if not open else trim[0])


static func _camp(img: Image, trim: Array[Color], glow: Color, done: bool, f: int) -> void:
	var cloth: Array[Color] = PixelBrush.ramp(Color("#8a3b34"))
	# Tienda con estandarte
	for i: int in range(24):
		var half: int = 2 + int(float(i) * 0.72)
		PixelBrush.rect(img, 18 - half, 21 + i, half, 1, cloth[2 if i % 6 < 3 else 1])
		PixelBrush.rect(img, 18, 21 + i, half, 1, cloth[1 if i % 6 < 3 else 0])
	for i: int in range(14):
		PixelBrush.rect(img, 18 - i / 3, 31 + i, i / 3 * 2 + 1, 1, PixelBrush.INK)
	PixelBrush.line(img, Vector2(18, 22), Vector2(18, 6), Color("#6a4a30"), 2)
	var wave: int = [0, 1, 0, -1][f]
	PixelBrush.rect(img, 20, 7, 11, 8, trim[2])
	PixelBrush.rect(img, 29, 8 + wave, 5, 6, trim[1])
	PixelBrush.rect(img, 23, 9, 4, 4, PixelBrush.INK)
	# Tesoro
	var gold: Array[Color] = PixelBrush.ramp(Color("#e8b642"))
	if not done:
		PixelBrush.blob(img, 40.0, 45.0, 8.0, 4.5, gold)
		PixelBrush.rect(img, 35, 35, 11, 8, Color("#6a4228"))
		PixelBrush.rect(img, 35, 34, 11, 3, Color("#8f5c36"))
		PixelBrush.rect(img, 39, 36, 3, 4, gold[2])
		PixelBrush.px(img, 36 + f * 3, 44, Color("#fffbe0"))
		PixelBrush.px(img, 45 - f * 2, 42, Color("#fffbe0"))
	else:
		PixelBrush.rect(img, 35, 39, 11, 7, Color("#6a4228"))
		PixelBrush.rect(img, 36, 40, 9, 3, PixelBrush.INK)
	# Hoguera
	PixelBrush.line(img, Vector2(26, 48), Vector2(33, 46), Color("#5a3c28"), 2)
	PixelBrush.line(img, Vector2(33, 48), Vector2(26, 46), Color("#6a4a30"), 2)
	if not done:
		PixelBrush.blob(img, 29.5, 43.0, 3.0, 3.6, PixelBrush.ramp(Color("#ff8a2e")))
		PixelBrush.line(img, Vector2(29, 42), Vector2(28 + f % 3, 36), glow.lerp(Color("#ffd25a"), 0.6), 2)


static func _totem(img: Image, stone: Array[Color], trim: Array[Color], stage: int, f: int) -> void:
	var wood: Array[Color] = PixelBrush.ramp(Color("#6a4a7a"))
	var hot: Color = Color("#d07bff") if stage == PoiDirector.IDLE else (Color("#ff5e7a") if stage == PoiDirector.ACTIVE else Color("#4a4658"))
	_slab(img, 14, stone, 6)
	# Tres caras apiladas, cada una con peor humor
	for i: int in range(3):
		var y: int = 31 - i * 12
		var half: int = 9 - i
		PixelBrush.rect(img, 26 - half, y, half * 2, 11, wood[1])
		PixelBrush.rect(img, 26 - half, y, 2, 11, wood[2])
		PixelBrush.rect(img, 24 + half, y, 2, 11, wood[0])
		PixelBrush.rect(img, 26 - half - 1, y, half * 2 + 2, 2, trim[2])
		var lit: Color = hot if stage != PoiDirector.IDLE or (f + i) % 4 < 3 else hot.darkened(0.4)
		for s: int in [-1, 1]:
			PixelBrush.rect(img, 26 + s * 4 - 1, y + 4, 3, 2, lit)
			PixelBrush.line(img, Vector2(26 + s * 6, y + 2), Vector2(26 + s * 3, y + 3 + i % 2), PixelBrush.INK)
		PixelBrush.rect(img, 23, y + 8, 6, 2 if i != 1 else 1, PixelBrush.INK)
		if i == 0:
			PixelBrush.px(img, 24, y + 8, Color("#e8dcc0"))
			PixelBrush.px(img, 27, y + 8, Color("#e8dcc0"))
	for s: int in [-1, 1]:
		PixelBrush.line(img, Vector2(26 + s * 8, 25), Vector2(26 + s * 17, 20 - f % 2), trim[1], 3)
		PixelBrush.line(img, Vector2(26 + s * 17, 20 - f % 2), Vector2(26 + s * 15, 27), trim[2], 2)
	# El botón de atención al público
	PixelBrush.rect(img, 22, 42, 8, 3, Color("#2a2438"))
	PixelBrush.rect(img, 24, 41 if stage == PoiDirector.IDLE else 42, 4, 2, Color("#ff5e5e") if stage == PoiDirector.IDLE else Color("#6a3038"))


# --- Apuestas ------------------------------------------------------------------------------

static func _well(img: Image, stone: Array[Color], trim: Array[Color], done: bool, f: int) -> void:
	var goo: Array[Color] = PixelBrush.ramp(Color("#3f4a48") if done else Color("#42d66a"))
	# Arco con cubo
	for x: int in [9, 41]:
		PixelBrush.rect(img, x, 14, 3, 24, Color("#6a4a30"))
		PixelBrush.rect(img, x, 14, 1, 24, Color("#8f6a44"))
	for i: int in range(6):
		PixelBrush.rect(img, 6 + i * 2, 14 - i, 40 - i * 4, 1, trim[2 if i % 2 == 0 else 1])
	PixelBrush.line(img, Vector2(26, 14), Vector2(26, 22), Color("#c9b78c"))
	PixelBrush.rect(img, 23, 22, 7, 5, Color("#7a5232"))
	PixelBrush.rect(img, 23, 22, 7, 1, Color("#b08050"))
	# Brocal
	PixelBrush.blob(img, 26.0, 41.0, 19.0, 8.5, stone)
	PixelBrush.rect(img, 7, 36, 38, 5, stone[1])
	for x: int in range(9, 44, 6):
		PixelBrush.rect(img, x, 40, 1, 5, stone[0])
	PixelBrush.disc(img, 26.0, 35.5, 19.0, 6.0, stone[2])
	PixelBrush.disc(img, 26.0, 35.5, 16.0, 4.4, PixelBrush.INK)
	PixelBrush.disc(img, 26.0, 36.5 if done else 35.5, 14.5, 3.2, goo[1])
	if not done:
		PixelBrush.disc(img, 23.0, 34.8, 6.0, 1.4, goo[2])
		for i: int in range(3):
			var x: int = 16 + i * 9
			var up: int = (f + i) % 4
			PixelBrush.disc(img, float(x), 34.0 - float(up), 2.0 - 0.3 * float(up), 1.8, goo[3 if up < 2 else 2])
		# A la izquierda, sangre; a la derecha, Esquirlas
		PixelBrush.rect(img, 4, 41, 5, 5, stone[0])
		PixelBrush.disc(img, 6.5, 41.0, 3.0, 1.6, Color("#d0304a"))
		PixelBrush.rect(img, 43, 41, 5, 5, stone[0])
		PixelBrush.line(img, Vector2(45, 41), Vector2(46, 36), Color("#42f5e6"), 2)
		PixelBrush.px(img, 45, 37, Color.WHITE)


static func _vending(img: Image, trim: Array[Color], done: bool, f: int) -> void:
	var body: Array[Color] = PixelBrush.ramp(Color("#2f6f9a"))
	var flick: bool = not done and f != 2
	PixelBrush.rect(img, 12, 6, 28, 42, body[1])
	PixelBrush.rect(img, 12, 6, 2, 42, body[2])
	PixelBrush.rect(img, 37, 6, 3, 42, body[0])
	PixelBrush.rect(img, 12, 6, 28, 2, body[3])
	# Rótulo torcido, vitrina con latas y monedero
	PixelBrush.rect(img, 14, 9, 23, 6, Color("#ffd94a") if flick else Color("#6a5a34"))
	for x: int in [16, 20, 24, 28, 32]:
		PixelBrush.rect(img, x, 10 + x % 3, 3, 3, Color("#8a1f3c"))
	PixelBrush.rect(img, 14, 17, 16, 19, Color("#bfeaff") if flick else Color("#3a4a5c"))
	PixelBrush.rect(img, 15, 18, 14, 17, Color("#16324a"))
	for row: int in range(3):
		PixelBrush.rect(img, 15, 23 + row * 6, 14, 1, body[3])
		for k: int in range(3):
			if (row * 3 + k) % 4 != 1:
				PixelBrush.rect(img, 16 + k * 5, 19 + row * 6, 3, 4, [Color("#7cff9e"), Color("#ff7fa8"), Color("#ffb347")][(row + k) % 3] as Color)
	PixelBrush.line(img, Vector2(18, 18), Vector2(23, 26), Color("#e8faff"))
	PixelBrush.line(img, Vector2(23, 26), Vector2(20, 33), Color("#e8faff"))
	PixelBrush.rect(img, 32, 18, 4, 7, Color("#1a2434"))
	PixelBrush.rect(img, 33, 19, 2, 1, Color("#7cff9e") if flick else Color("#ff5e5e"))
	PixelBrush.rect(img, 33, 22, 2, 2, trim[3])
	PixelBrush.rect(img, 32, 28, 4, 4, trim[2])
	PixelBrush.rect(img, 16, 39, 19, 6, PixelBrush.INK)
	PixelBrush.rect(img, 17, 40, 17, 2, Color("#4a5a70"))
	# Cable suelto con chispa
	PixelBrush.line(img, Vector2(40, 38), Vector2(45, 44), Color("#2a2438"), 2)
	if flick and f % 2 == 1:
		for d: Vector2 in [Vector2(3, -2), Vector2(3, 2), Vector2(0, 4)]:
			PixelBrush.line(img, Vector2(45, 44), Vector2(45, 44) + d, Color("#fff3a8"))


static func _stash(img: Image, stone: Array[Color], trim: Array[Color], done: bool, f: int) -> void:
	# Losa levantada sobre un hoyo, con lona y sacos
	PixelBrush.blob(img, 26.0, 44.0, 17.0, 5.5, PixelBrush.ramp(Color("#4a3a30")))
	PixelBrush.disc(img, 26.0, 43.5, 13.0, 3.6, PixelBrush.INK)
	PixelBrush.line(img, Vector2(14, 41), Vector2(20, 27), stone[1], 6)
	PixelBrush.line(img, Vector2(12, 40), Vector2(18, 26), stone[2], 2)
	if done:
		return
	var sack: Array[Color] = PixelBrush.ramp(Color("#a8875a"))
	PixelBrush.blob(img, 25.0, 39.0, 6.0, 6.5, sack)
	PixelBrush.rect(img, 23, 32, 4, 2, trim[2])
	PixelBrush.blob(img, 34.0, 41.0, 5.0, 5.0, sack)
	PixelBrush.rect(img, 32, 35, 4, 2, trim[2])
	for s: Vector2 in [Vector2(28, 43), Vector2(20, 44), Vector2(39, 44)]:
		PixelBrush.line(img, s, s + Vector2(1, -5), Color("#2fd4c8"), 2)
		PixelBrush.px(img, int(s.x) + 1, int(s.y) - 5, Color("#e2fffb"))
	var spark: Vector2 = [Vector2(28, 34), Vector2(38, 38), Vector2(21, 38), Vector2(33, 32)][f]
	PixelBrush.rect(img, int(spark.x) - 1, int(spark.y), 3, 1, Color.WHITE)
	PixelBrush.rect(img, int(spark.x), int(spark.y) - 1, 1, 3, Color.WHITE)


static func _graveyard(img: Image, stone: Array[Color], trim: Array[Color], glow: Color, stage: int, f: int) -> void:
	# Lápidas con pantalla, un robot a medio enterrar y la torreta tumbada
	for t: Vector3 in [Vector3(6, 24, 11), Vector3(20, 16, 12)]:
		var x: int = int(t.x)
		var y: int = int(t.y)
		PixelBrush.rect(img, x, y + 3, int(t.z), G - y - 3, stone[1])
		PixelBrush.rect(img, x + 2, y, int(t.z) - 4, 3, stone[2])
		PixelBrush.rect(img, x + int(t.z) - 2, y + 3, 2, G - y - 3, stone[0])
		PixelBrush.rect(img, x + 2, y + 5, int(t.z) - 5, 6, Color("#10202a"))
		PixelBrush.rect(img, x + 3, y + 7 + (f + x) % 2, int(t.z) - 7, 1, glow)
	PixelBrush.blob(img, 13.0, 47.0, 7.0, 3.5, PixelBrush.ramp(Color("#5a4a3c")))
	PixelBrush.blob(img, 13.0, 41.0, 4.5, 4.5, PixelBrush.ramp(Color("#8a94a4")))
	PixelBrush.px(img, 11, 41, Color("#ff5e5e") if f == 0 and stage != PoiDirector.DONE else PixelBrush.INK)
	PixelBrush.px(img, 15, 41, PixelBrush.INK)
	PixelBrush.line(img, Vector2(13, 37), Vector2(15, 33), trim[2])
	if stage == PoiDirector.IDLE:
		var steel: Array[Color] = PixelBrush.ramp(Color("#4d8f9a"))
		PixelBrush.blob(img, 38.0, 42.0, 6.5, 5.0, steel)
		PixelBrush.line(img, Vector2(41, 39), Vector2(48, 33), steel[2], 3)
		PixelBrush.line(img, Vector2(34, 45), Vector2(30, 48), steel[0], 2)
		PixelBrush.line(img, Vector2(42, 46), Vector2(46, 48), steel[0], 2)
		PixelBrush.rect(img, 36, 40, 4, 3, glow if f % 2 == 0 else Color("#1a3038"))
	else:
		PixelBrush.blob(img, 38.0, 47.0, 7.0, 2.5, PixelBrush.ramp(Color("#5a4a3c")))
		PixelBrush.line(img, Vector2(35, 46), Vector2(41, 43), trim[1], 2)


# --- Portal --------------------------------------------------------------------------------

static func _portal(f: int) -> Image:
	var img: Image = PixelBrush.canvas(40, 50)
	var c := Vector2(20.0, 23.0)
	for y: int in range(50):
		for x: int in range(40):
			var u: float = (float(x) + 0.5 - c.x) / 14.5
			var v: float = (float(y) + 0.5 - c.y) / 21.0
			var d: float = sqrt(u * u + v * v)
			var rim: float = 1.0 + 0.05 * sin(atan2(v, u) * 6.0 + TAU * float(f) / 8.0)
			if d > rim:
				continue
			# Remolino de dos brazos que gira una vuelta por ciclo
			var arm: float = sin(atan2(v, u) * 2.0 + d * 7.0 - TAU * float(f) / 8.0)
			var col: Color = Color("#123a7a").lerp(Color("#3f8ff0"), clampf(0.5 + 0.5 * arm, 0.0, 1.0))
			if d > 0.84:
				col = Color("#dff2ff") if d > 0.93 else Color("#7cc4ff")
			elif arm > 0.75:
				col = Color("#a8dcff")
			elif d < 0.22:
				col = Color("#eaf7ff")
			img.set_pixel(x, y, Color(col, 0.94))
	for i: int in range(6):
		var a: float = TAU * (float(i) / 6.0 + float(f) / 48.0)
		PixelBrush.rect(img, roundi(c.x + cos(a) * 17.0), roundi(c.y + sin(a) * 22.5), 1 + i % 2, 1 + i % 2, Color("#a8dcff"))
	PixelBrush.outline(img, Color("#0c1838"))
	return img
