class_name FloorDetails
extends RefCounted
## Menudencias pintadas en el suelo de cada zona: matas, grietas, guijarros, huesos, tuercas. Se
## estampan una vez en la imagen del suelo; no son props, no estorban y salen igual con la misma
## semilla. Contraste bajo a propósito: nada de esto debe parecer botín ni un aviso de peligro.

const TS: int = ZoneData.TILE_SIZE

## Dibujos: "a" sombra, "b" medio, "c" luz y "d" toque de color.
const SHAPES: Dictionary = {
	"tuft": ["....c.......", "..c.b..c....", "..b.b.cb..c.", "c.bab.b.a.b.", ".babbabaab..", "..aaaaaaa..."],
	"grass": ["...c....", ".c.b.c..", ".b.bab.c", "..babab.", "...aaa.."],
	"flowers": ["..d.......", ".dcd...d..", "..b...dcd.", "..b.d..b..", ".ab....b..", "..aa..aa.."],
	"caps": ["...cc.....", "..cddc....", "..aaaa.cc.", "...bb.cddc", "...bb..bb.", "..aaaaaaa."],
	"pebbles": ["..cc......", ".cbba..c..", "..aa..cba.", "....c..a..", "...cba....", "....a....."],
	"rubble": ["....ccb.....", "..ccbbba.cc.", ".cbbabba.cba", ".abba.aaccba", "..aaaccbbaa.", ".....aaaaa.."],
	"crack": ["a...........", ".aa.....a...", "...a..aa....", "...aaa......", ".....a......", "......aa....", "........aaa."],
	"crack2": [".......a....", "......a.....", "..aaaa......", ".a...a......", "......a.....", "......aaa...", ".........a.."],
	"drift": ["......cc......", "...cccccc..c..", ".ccccbccccc...", "..bcccbbcccbc.", "b..bbbb..bb..."],
	"shards": ["....c.......", "...cb....c..", "...cb.c..cb.", "..ccbacb.cb.", "..cbbacbacba", "...aaaaaaaa."],
	"puddle": ["....bbbbb....", "..bbbbbccbb..", ".bbccbbbbbbb.", ".bbbbbbbccbb.", "..abbbbbbba..", "....aaaaa...."],
	"bones": ["cc........", "ccb...cc..", "..bb.bcc..", "...bbb....", "..bb.bb...", ".cc...bcc.", ".cc....cc."],
	"ribs": [".c..c..c..", "c..c..c...", "bbbbbbbbb.", "c..c..c...", ".c..c..c.."],
	"cog": ["..b.b..", ".bcccb.", "bca.acb", ".c...b.", "bca.abb", ".bbbba.", "..b.b.."],
	"bolts": [".cc.......", "cbba......", ".aa...cc..", ".....cbba.", "..c...aa..", ".cba......", "..a......."],
	"plate": ["cccccccccc", "cdbbbbbbda", "cbbbabbbba", "cbbabbbbba", "cdbbbbbbda", "aaaaaaaaaa"],
	"cinders": ["..a.a.....", ".abda.a...", "..aba.ada.", ".a.a.aba..", "...ada.a..", "....a....."],
	"stain": ["...aaa......", ".aaaaaaa.a..", "aaaaaaaaaa..", ".aaaaaaaa...", "...aaa.a...."],
	"rune": ["..bbbb..", ".b....b.", "b..dd..b", "b.d..d.b", "b..dd..b", ".b....b.", "..bbbb.."],
	"splinter": ["cc..........", ".bbcc.......", "...abbcc..c.", "......abbcb.", ".........aa."],
	"scrap": ["ccccccc...", "cbabcbc...", "cccccccccc", "...cabbabc", "...ccccccc", "...cbbbacc", "....cccccc"],
	"drip": ["...bb....", "..bccb...", ".bbccbb..", ".bbbbbb.b", "..bbbb..."],
	"hexes": [".aa..aa...", "a..aa..a..", "a..aa..a..", ".aa..aa.a.", "..a...aa.a", "..a...aa.a", "...aaa..a."],
	"weed": [".c..c...", "..b..b..", ".b..b...", "..b..b.c", ".b..b.b.", "..a..a.."],
}

## Por zona: [dibujo, colores de "a" a "d", peso]. El tramo "base" va al pie de los muros y "road"
## sobre los caminos.
const SETS: Dictionary = {
	GameEnums.ZoneType.HUB: {
		"floor": [["crack", ["#23262f"], 4], ["crack2", ["#23262f"], 4], ["pebbles", ["#23262f", "#565c6b", "#7b8292"], 3], ["grass", ["#24352c", "#3c5a40", "#5f8454"], 2]],
		"base": [["rubble", ["#23262f", "#4c5160", "#737a8a"], 2], ["grass", ["#24352c", "#3c5a40", "#5f8454"], 3]],
		"road": [["crack", ["#474a56"], 1], ["crack2", ["#474a56"], 1]],
	},
	GameEnums.ZoneType.OVERWORLD: {
		"floor": [["tuft", ["#17382f", "#2f6b4c", "#5a9a5e"], 7], ["grass", ["#17382f", "#35704a", "#6aa862"], 7], ["flowers", ["#17382f", "#35704a", "#d8c890", "#b08a4a"], 2], ["caps", ["#1c2f2a", "#a89c80", "#d09a54", "#b8763c"], 2], ["pebbles", ["#152c2a", "#4d6660", "#728a7e"], 2]],
		"base": [["rubble", ["#152c2a", "#42584f", "#6b8272"], 3], ["tuft", ["#17382f", "#2f6b4c", "#5a9a5e"], 4]],
		"road": [["grass", ["#2a3a2c", "#3f6a44", "#6a9458"], 3], ["crack", ["#2c3029"], 2], ["pebbles", ["#2c3029", "#6a6c58", "#8c8c74"], 1]],
	},
	GameEnums.ZoneType.ASHEN_FOUNDRY: {
		"floor": [["cinders", ["#1c1514", "#4a3026", "#000000", "#b8501e"], 4], ["stain", ["#1f1716"], 4], ["bolts", ["#1c1514", "#5c4a42", "#8a7364"], 2], ["plate", ["#1c1514", "#42342e", "#5e4a40", "#7c6350"], 1], ["crack", ["#1a1211"], 3]],
		"base": [["rubble", ["#1c1514", "#46362f", "#6a5246"], 4], ["cinders", ["#1c1514", "#4a3026", "#000000", "#b8501e"], 2]],
		"road": [["stain", ["#3a211a"], 2], ["bolts", ["#2a1a15", "#6a4a38", "#a07850"], 1]],
	},
	GameEnums.ZoneType.CRYSTAL_GLACIER: {
		"floor": [["drift", ["#4a6a8c", "#7c9fbe", "#a9c8de"], 4], ["shards", ["#28486c", "#5c9ac8", "#b4e4f8"], 2], ["crack", ["#1c2c44"], 4], ["crack2", ["#1c2c44"], 3]],
		"base": [["drift", ["#4a6a8c", "#7c9fbe", "#a9c8de"], 4], ["shards", ["#28486c", "#5c9ac8", "#b4e4f8"], 2]],
		"road": [["crack", ["#6f95b8"], 2], ["crack2", ["#6f95b8"], 2]],
	},
	GameEnums.ZoneType.VOLT_MARSH: {
		"floor": [["weed", ["#1c2a1c", "#4a6a2c", "#7a9a3c"], 5], ["tuft", ["#1c2a1c", "#46662c", "#7c9a40"], 5], ["puddle", ["#17282a", "#1d3c42", "#3c6c6a"], 3], ["pebbles", ["#1c2a20", "#4c5c48", "#6c7c64"], 2]],
		"base": [["weed", ["#1c2a1c", "#4a6a2c", "#7a9a3c"], 3], ["rubble", ["#1c2a20", "#46543e", "#66765a"], 2]],
		"road": [["splinter", ["#33271f", "#6a5236", "#98794e"], 2], ["grass", ["#2a2c1c", "#4a6a2c", "#7a9a3c"], 2]],
	},
	GameEnums.ZoneType.BONE_CLOCKWORK: {
		"floor": [["bones", ["#3a3228", "#8c7e62", "#b8aa88"], 3], ["ribs", ["#3a3228", "#8c7e62", "#b8aa88"], 1], ["cog", ["#3a3228", "#7a5f34", "#a8854a"], 3], ["crack", ["#332c24"], 4], ["bolts", ["#332c24", "#7a6440", "#a88c58"], 2]],
		"base": [["rubble", ["#332c24", "#6c604e", "#8e806a"], 3], ["bones", ["#3a3228", "#8c7e62", "#b8aa88"], 2]],
		"road": [["bolts", ["#3a2a18", "#8a682e", "#b8924a"], 1], ["splinter", ["#3a2a18", "#6b4d22", "#94702f"], 1]],
	},
	GameEnums.ZoneType.ASHFROST_PASS: {
		"floor": [["drift", ["#34404e", "#5c7084", "#8ca4b8"], 5], ["cinders", ["#181b22", "#3c3430", "#000000", "#a8502a"], 3], ["pebbles", ["#1a1e26", "#4c5464", "#6e7a8c"], 3], ["crack", ["#191d25"], 3], ["weed", ["#1a1e26", "#4a5048", "#6c7466"], 1]],
		"base": [["drift", ["#34404e", "#5c7084", "#8ca4b8"], 4], ["rubble", ["#1a1e26", "#434a59", "#667286"], 3]],
		"road": [["drift", ["#4c5a6c", "#74889c", "#a0b6c8"], 2], ["crack", ["#1d212a"], 2]],
	},
	GameEnums.ZoneType.DROWNED_RAILS: {
		"floor": [["puddle", ["#182624", "#1f3f42", "#4a7c78"], 4], ["splinter", ["#1c1c18", "#54432f", "#7a6246"], 3], ["bolts", ["#1c1c18", "#5c4c3c", "#86705a"], 3], ["weed", ["#1a2420", "#3f5c44", "#64845c"], 4], ["pebbles", ["#1c1f1c", "#4c5450", "#6c7670"], 3]],
		"base": [["rubble", ["#1c1f1c", "#444c48", "#666f68"], 3], ["weed", ["#1a2420", "#3f5c44", "#64845c"], 3]],
		"road": [["weed", ["#1a2420", "#3f5c44", "#64845c"], 1], ["pebbles", ["#1c1f1c", "#4c5450", "#6c7670"], 1]],
	},
	GameEnums.ZoneType.GLASS_DUNES: {
		"floor": [["shards", ["#1d6670", "#3fb8b0", "#a8f4e8"], 2], ["pebbles", ["#5c4048", "#846460", "#ae8c7e"], 4], ["drift", ["#74535a", "#9a7870", "#b8968a"], 5], ["weed", ["#54403c", "#7c6448", "#a88c5c"], 2], ["bones", ["#5c4648", "#b09888", "#d8c4ac"], 1]],
		"base": [["drift", ["#74535a", "#9a7870", "#b8968a"], 4], ["rubble", ["#5c4048", "#846460", "#ae8c7e"], 2], ["shards", ["#1d6670", "#3fb8b0", "#a8f4e8"], 1]],
		"road": [["crack", ["#62464e"], 2], ["drift", ["#74535a", "#9a7870", "#b8968a"], 2]],
	},
	GameEnums.ZoneType.AMBER_HIVE: {
		"floor": [["hexes", ["#4c3014"], 4], ["drip", ["#6c3206", "#c26e0e", "#ffc848"], 3], ["stain", ["#4c3014"], 2], ["splinter", ["#4c3014", "#94682a", "#c4903e"], 2]],
		"base": [["drip", ["#6c3206", "#c26e0e", "#ffc848"], 4], ["rubble", ["#4c3014", "#94682a", "#c4903e"], 3]],
		"road": [["drip", ["#6c3206", "#c26e0e", "#ffc848"], 1], ["stain", ["#5c3a18"], 1]],
	},
	GameEnums.ZoneType.ENDLESS_ARCHIVE: {
		"floor": [["scrap", ["#4a5aa0", "#a89c7c", "#c4b896"], 4], ["stain", ["#1a1e3c"], 4], ["splinter", ["#32282a", "#6c564a", "#8c7460"], 1], ["crack", ["#32282a"], 2]],
		"base": [["scrap", ["#4a5aa0", "#a89c7c", "#c4b896"], 4], ["rubble", ["#32282a", "#7c3a44", "#b0a484"], 2]],
		"road": [["stain", ["#30386c"], 3], ["scrap", ["#4a5aa0", "#a89c7c", "#d0c4a2"], 1]],
	},
	GameEnums.ZoneType.DUNGEON_BOSS: {
		"floor": [["crack", ["#2a0f2c"], 4], ["crack2", ["#2a0f2c"], 4], ["rune", ["#2a0f2c", "#6c3a64", "#000000", "#8a5a96"], 2], ["stain", ["#34123a"], 3], ["pebbles", ["#2a0f2c", "#5c4668", "#80688c"], 1]],
		"base": [["rubble", ["#22112c", "#4c3a5c", "#705a84"], 3]],
		"road": [["crack", ["#1c1024"], 1]],
	},
}


static func stamp(img: Image, zone: ZoneData) -> void:
	var sets: Dictionary = SETS.get(zone.zone_type, SETS[GameEnums.ZoneType.HUB])
	var floor_set: Array[Image] = _bag(sets["floor"] as Array, zone)
	var base_set: Array[Image] = _bag(sets["base"] as Array, zone)
	var road_set: Array[Image] = _bag(sets["road"] as Array, zone)
	var w: int = zone.width
	for ty: int in range(1, zone.height - 1):
		for tx: int in range(1, w - 1):
			var i: int = ty * w + tx
			var kind: int = zone.tiles[i]
			if kind != ZoneData.TileType.FLOOR and kind != ZoneData.TileType.PATH:
				continue
			# Todo alrededor del mismo terreno, para que ningún dibujo pise un borde
			var at_foot: bool = zone.tiles[i - w] == ZoneData.TileType.WALL
			if zone.tiles[i - 1] != kind or zone.tiles[i + 1] != kind or zone.tiles[i + w] != kind or (zone.tiles[i - w] != kind and not at_foot):
				continue
			var roll: int = PixelArtFactory._hash2(tx, ty, zone.zone_seed + 5501)
			if roll % 100 >= _chance(zone, tx, ty, kind, at_foot):
				continue
			var bag: Array[Image] = road_set if kind == ZoneData.TileType.PATH else (base_set if at_foot else floor_set)
			var art: Image = bag[(roll >> 8) % bag.size()]
			if art == null: # esta la dibuja FoliageField, que la mueve
				continue
			var free: Vector2i = Vector2i(TS, TS) - art.get_size()
			var at := Vector2i(tx * TS, ty * TS) + Vector2i((roll >> 14) % (free.x + 1), (roll >> 19) % (free.y + 1))
			img.blend_rect(art, Rect2i(Vector2i.ZERO, art.get_size()), at)


static func _chance(zone: ZoneData, tx: int, ty: int, kind: int, at_foot: bool) -> int:
	if kind == ZoneData.TileType.PATH:
		return 7
	if at_foot:
		return 40
	# A corros: hay rincones poblados y otros casi pelados
	return [6, 11, 18, 30][PixelArtFactory._hash2(tx / 5, ty / 5, zone.zone_seed + 77) & 3]


## La mata que toca en esta baldosa, si es de las que se mueven: [dibujo, colores, punto del suelo
## dentro de la baldosa, del revés]. Vacío si no hay o si stamp() ya la pinta.
static func live_at(zone: ZoneData, tx: int, ty: int) -> Array:
	var kind: int = zone.get_tile(tx, ty)
	if kind != ZoneData.TileType.FLOOR and kind != ZoneData.TileType.PATH:
		return []
	var roll: int = PixelArtFactory._hash2(tx, ty, zone.zone_seed + 5501)
	var at_foot: bool = zone.get_tile(tx, ty - 1) == ZoneData.TileType.WALL
	if roll % 100 >= _chance(zone, tx, ty, kind, at_foot):
		return []
	if zone.get_tile(tx - 1, ty) != kind or zone.get_tile(tx + 1, ty) != kind or zone.get_tile(tx, ty + 1) != kind or (zone.get_tile(tx, ty - 1) != kind and not at_foot):
		return []
	var sets: Dictionary = SETS.get(zone.zone_type, SETS[GameEnums.ZoneType.HUB])
	var list: Array = sets["road" if kind == ZoneData.TileType.PATH else ("base" if at_foot else "floor")]
	var total: int = 0
	for e: Array in list:
		total += int(e[2]) * 2
	var pick: int = (roll >> 8) % total
	for e: Array in list:
		if pick < int(e[2]) * 2:
			if not FoliageArt.LIVE.has(e[0]):
				return []
			var free := Vector2i(TS - str(SHAPES[e[0]][0]).length(), TS - (SHAPES[e[0]] as Array).size())
			var at := Vector2((roll >> 14) % (free.x + 1), (roll >> 19) % (free.y + 1))
			return [e[0], e[1], at + Vector2(str(SHAPES[e[0]][0]).length() / 2, (SHAPES[e[0]] as Array).size() - 1), pick % 2 == 1]
		pick -= int(e[2]) * 2
	return []


## Cada dibujo, repetido según su peso, del derecho y del revés. null = lo lleva FoliageField.
static func _bag(entries: Array, zone: ZoneData) -> Array[Image]:
	var out: Array[Image] = []
	for e: Array in entries:
		if FoliageArt.LIVE.has(e[0]):
			for n: int in range(int(e[2]) * 2):
				out.append(null)
			continue
		var art: Image = _draw(str(e[0]), e[1] as Array, zone.underground)
		var turned: Image = art.duplicate() as Image
		turned.flip_x()
		for n: int in range(int(e[2])):
			out.append(art)
			out.append(turned)
	return out


static func _draw(shape: String, colors: Array, dim: bool) -> Image:
	var rows: Array = SHAPES[shape]
	var img: Image = Image.create_empty(str(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y: int in range(rows.size()):
		var row: String = rows[y]
		for x: int in range(row.length()):
			var c: int = "abcd".find(row[x])
			if c < 0:
				continue
			var col := Color(str(colors[mini(c, colors.size() - 1)]))
			if dim: # bajo tierra el suelo es más oscuro
				col = col.darkened(0.30)
			col.a = 0.55 if shape == "stain" or shape == "puddle" else 0.92
			img.set_pixel(x, y, col)
	return img
