class_name FoliageArt
extends RefCounted
## Follaje de cada bioma: dibujos, colores, qué crece sobre qué suelo y de qué está hecho el suelo.
## El reparto y el movimiento son de FoliageField.

const CELL: Vector2i = Vector2i(14, 13)
const COLUMNS: int = 16
const PRINT: int = 8

## Dibujos: "a" sombra, "b" medio, "c" luz, "d" toque. La última fila pisa el suelo.
const SHAPES: Dictionary = {
	"blades": ["...c......", ".c.b...c..", ".b.b.c.b..", ".b.bab.b.c", "..bbabbab.", "...aaaaa.."],
	"tall": ["....c.......", ".c..b...c...", ".b..b...b...", ".b..bc.cb.c.", ".bb.bb.b.bb.", "..b.abbb.b..", "..babbabab..", "...aaaaaa..."],
	"reed": ["...d.......", "...d...d...", "...b...d...", ".c.b...b.c.", ".b.b.c.b.b.", ".b.b.b.b.b.", ".b.bab.b.b.", "..bbabbab..", "..bbabbab..", "...aaaaa..."],
	"bloom": ["..d....", ".dcd...", "..b..d.", "..b.dcd", ".cb..b.", ".babab.", "..aaa.."],
	"stalks": [".cc.......", "cddc..cc..", ".bb..cddc.", ".b....bb..", ".b.cc.b...", ".b.dd.b...", ".ab.b.ba..", "..aaaaa..."],
	"fern": ["c...c...c..", ".b..b..b...", ".cb.b.bc...", "..bbbbb.c..", "c..bab.b...", ".bbbabb....", "...aaa....."],
	"mound": ["....ccc.....", "..cccccc.c..", ".cbccbcccc..", ".bbbbbbbcbb.", "aabbbbbbbbaa"],
	"dune": ["...cc....", ".cccbcc..", "bbbbbbbbb"],
	"bonelet": ["..cc....", "..bc.cc.", ".c.bbc..", "cbbbb...", ".b.bbcb.", "..aaaa.."],
	"wire": ["...d......", "..b..d....", ".b...b..d.", ".b..b..b..", "..b.b.b...", "..bab.b...", "...aaab..."],
	"papers": ["......cc..", "..cc..bcc.", ".cbbc.cbbc", "cbbbbccbbb", ".aaaaaaaa."],
	"sprigs": ["c.......c..", ".c..c..c...", "..b.b.b..c.", "...bbb..b..", "c...b.bb...", ".bb.bb.....", "...aaaa...."],
	"twigs": [".c.....c.", "..b.c.b..", "..bb.b...", "...bbb.c.", ".c.bab...", "..baab..."],
}
## Lo que se balancea; el resto son montones que se aplastan.
const STIFF: Array[String] = ["mound", "dune", "bonelet", "papers"]

## Color de cada material de suelo: luz, medio y sombra. soft: guarda huellas. splash: cómo salpica.
const GROUNDS: Dictionary = {
	"grass": {"tones": ["#7ab068", "#3f7a4c", "#1d3f34"], "soft": false, "splash": "leaf"},
	"moss": {"tones": ["#8fae48", "#4a6a2c", "#1f2e20"], "soft": true, "splash": "drop"},
	"dirt": {"tones": ["#a8987a", "#75664e", "#403829"], "soft": false, "splash": "dust"},
	"snow": {"tones": ["#eaf6ff", "#b4d0e4", "#5f86a8"], "soft": true, "splash": "snow"},
	"ash": {"tones": ["#8c7c74", "#5c4c46", "#251c1b"], "soft": true, "splash": "ash"},
	"mud": {"tones": ["#7c7c5c", "#4a4c38", "#1c211b"], "soft": true, "splash": "drop"},
	"stone": {"tones": ["#a4a4a8", "#74747c", "#3a3a44"], "soft": false, "splash": "dust"},
	"wood": {"tones": ["#b08c5c", "#7c6040", "#3c2c20"], "soft": false, "splash": "dust"},
	"bone": {"tones": ["#d8caa4", "#8c7e62", "#3a3228"], "soft": false, "splash": "dust"},
	"sand": {"tones": ["#c8a08c", "#9a7870", "#5c4048"], "soft": true, "splash": "dust"},
	"wax": {"tones": ["#d8a04c", "#94682a", "#4c3014"], "soft": true, "splash": "drop"},
	"paper": {"tones": ["#d8ccaa", "#978c70", "#54443f"], "soft": false, "splash": "dust"},
	"metal": {"tones": ["#c0a070", "#7c6048", "#2c2220"], "soft": false, "splash": "dust"},
}

## Por zona: material de cada baldosa y lo que crece. plants: [dibujo, colores "a" a "d", peso];
## fill: matas por baldosa en un corro (0 a 1 por hueco). shore: solo junto al agua.
const LOOKS: Dictionary = {
	GameEnums.ZoneType.HUB: {
		"floor": "stone", "path": "stone", "accent": "stone", "fill": 0.0, "plants": [], "shore": [],
	},
	GameEnums.ZoneType.OVERWORLD: {
		"floor": "grass", "path": "dirt", "accent": "stone", "fill": 0.62,
		"plants": [["blades", ["#17382f", "#2f6b4c", "#5a9a5e"], 6], ["tall", ["#17382f", "#35704a", "#6aa862"], 4], ["fern", ["#17382f", "#2c6450", "#4f9070"], 2], ["bloom", ["#17382f", "#35704a", "#d8c890", "#b08a4a"], 1], ["stalks", ["#1c2f2a", "#a89c80", "#d09a54", "#b8763c"], 1]],
		"shore": [["reed", ["#17382f", "#3a7450", "#6aa862", "#8a6a42"], 1]],
	},
	GameEnums.ZoneType.ASHEN_FOUNDRY: {
		"floor": "ash", "path": "metal", "accent": "metal", "fill": 0.34,
		"plants": [["mound", ["#241b1a", "#493b37", "#6c5a53"], 5], ["dune", ["#241b1a", "#40332f", "#5e4d47"], 4], ["twigs", ["#1c1514", "#3c2a23", "#6a4634"], 2]],
		"shore": [],
	},
	GameEnums.ZoneType.CRYSTAL_GLACIER: {
		"floor": "snow", "path": "stone", "accent": "stone", "fill": 0.27,
		"plants": [["mound", ["#4a6a8c", "#86a8c4", "#b8d4e6"], 5], ["dune", ["#4a6a8c", "#7c9fbe", "#a9c8de"], 5], ["blades", ["#3a5878", "#6f98b8", "#c0e0f0"], 3]],
		"shore": [],
	},
	GameEnums.ZoneType.VOLT_MARSH: {
		"floor": "mud", "path": "wood", "accent": "stone", "fill": 0.55,
		"plants": [["tall", ["#1c2a1c", "#46662c", "#7c9a40"], 5], ["blades", ["#1c2a1c", "#4a6a2c", "#7a9a3c"], 4], ["fern", ["#1c2a1c", "#3c5c34", "#668a44"], 2]],
		"shore": [["reed", ["#1c2a1c", "#54702e", "#8aa844", "#8c6a3c"], 1]],
	},
	GameEnums.ZoneType.BONE_CLOCKWORK: {
		"floor": "bone", "path": "metal", "accent": "metal", "fill": 0.26,
		"plants": [["bonelet", ["#3a3228", "#8c7e62", "#b8aa88"], 3], ["dune", ["#463e33", "#74694f", "#94876a"], 4], ["twigs", ["#332c24", "#6b5a3c", "#94845c"], 2]],
		"shore": [],
	},
	GameEnums.ZoneType.ASHFROST_PASS: {
		"floor": "snow", "path": "dirt", "accent": "stone", "fill": 0.42,
		"plants": [["mound", ["#34404e", "#64788c", "#94acc0"], 5], ["dune", ["#34404e", "#5c7084", "#8ca4b8"], 5], ["twigs", ["#1a1e26", "#4a4440", "#7c7068"], 2], ["blades", ["#1a1e26", "#4a5048", "#7c8474"], 2]],
		"shore": [],
	},
	GameEnums.ZoneType.DROWNED_RAILS: {
		"floor": "mud", "path": "wood", "accent": "stone", "fill": 0.40,
		"plants": [["blades", ["#1a2420", "#3f5c44", "#64845c"], 5], ["tall", ["#1a2420", "#3a5846", "#6a8a64"], 3], ["fern", ["#1a2420", "#35544a", "#54786a"], 1]],
		"shore": [["reed", ["#1a2420", "#466450", "#749470", "#7a6246"], 1]],
	},
	GameEnums.ZoneType.GLASS_DUNES: {
		"floor": "sand", "path": "stone", "accent": "stone", "fill": 0.30,
		"plants": [["dune", ["#74535a", "#a07e74", "#c09c8c"], 5], ["sprigs", ["#4c3a38", "#80684c", "#b09460"], 3], ["blades", ["#54403c", "#8a7050", "#bca070"], 2]],
		"shore": [],
	},
	GameEnums.ZoneType.AMBER_HIVE: {
		"floor": "wax", "path": "wax", "accent": "stone", "fill": 0.22,
		"plants": [["mound", ["#4c3014", "#946228", "#c08c3c"], 4], ["dune", ["#4c3014", "#845624", "#ac7a34"], 3], ["wire", ["#4c3014", "#a86a18", "#d89430", "#ffc848"], 2]],
		"shore": [["wire", ["#6c3206", "#c26e0e", "#ffc848", "#fff0a0"], 1]],
	},
	GameEnums.ZoneType.ENDLESS_ARCHIVE: {
		"floor": "wood", "path": "paper", "accent": "stone", "fill": 0.15,
		"plants": [["papers", ["#2e2628", "#a89c7c", "#d0c4a2"], 6], ["wire", ["#14182c", "#28305c", "#4a5aa0", "#8fa8ff"], 2]],
		"shore": [],
	},
	GameEnums.ZoneType.DUNGEON_BOSS: {
		"floor": "stone", "path": "stone", "accent": "stone", "fill": 0.20,
		"plants": [["wire", ["#22112c", "#5a3a74", "#8a5ca8", "#c890f0"], 3], ["dune", ["#2c1a36", "#4c3a5c", "#6a5280"], 3]],
		"shore": [],
	},
}

## Partes de los FloorDetails que aquí están vivas: su dibujo -> el nuestro.
const LIVE: Dictionary = {"tuft": "blades", "grass": "blades", "weed": "tall", "flowers": "bloom"}

static var _sheets: Dictionary = {}
static var _prints: ImageTexture = null


## Todo lo que puede crecer en la zona, en el orden de las columnas de su lámina.
static func plants_of(zone: ZoneData) -> Array:
	var look: Dictionary = look_of(zone)
	var out: Array = (look["plants"] as Array) + (look["shore"] as Array)
	var sets: Dictionary = FloorDetails.SETS.get(zone.zone_type, FloorDetails.SETS[GameEnums.ZoneType.HUB])
	for part: String in ["floor", "base", "road"]:
		for e: Array in sets[part]:
			if LIVE.has(e[0]):
				out.append([LIVE[e[0]], e[1], 0])
	return out


static func look_of(zone: ZoneData) -> Dictionary:
	return LOOKS.get(zone.zone_type, LOOKS[GameEnums.ZoneType.HUB])


## Material de una baldosa; "" en muros y agua.
static func ground_of(zone: ZoneData, t: Vector2i) -> String:
	var look: Dictionary = look_of(zone)
	match zone.get_tile(t.x, t.y):
		ZoneData.TileType.FLOOR:
			return look["floor"]
		ZoneData.TileType.PATH:
			return look["path"]
		ZoneData.TileType.ACCENT:
			return look["accent"]
	return ""


static func tones(ground: String) -> Array[Color]:
	var out: Array[Color] = []
	for c: String in (GROUNDS.get(ground, GROUNDS["dirt"]) as Dictionary)["tones"]:
		out.append(Color(c))
	return out


## Lámina de la zona: arriba enteras, debajo cortadas.
static func sheet(zone: ZoneData) -> ImageTexture:
	var key: int = zone.zone_type | (64 if zone.underground else 0)
	if _sheets.has(key):
		return _sheets[key]
	var img: Image = Image.create_empty(CELL.x * COLUMNS, CELL.y * 2, false, Image.FORMAT_RGBA8)
	var plants: Array = plants_of(zone)
	for i: int in range(mini(plants.size(), COLUMNS)):
		var rows: Array = SHAPES[plants[i][0]]
		var stub: int = maxi(2, rows.size() / 3)
		for cut: int in range(2):
			for y: int in range(rows.size()):
				if cut == 1 and y < rows.size() - stub:
					continue
				var row: String = rows[y]
				for x: int in range(row.length()):
					var c: int = "abcd".find(row[x])
					if c < 0:
						continue
					var col := Color(str(plants[i][1][mini(c, (plants[i][1] as Array).size() - 1)]))
					if zone.underground:
						col = col.darkened(0.30)
					if cut == 1 and y == rows.size() - stub:
						col = col.lightened(0.18) # el corte fresco
					img.set_pixel(i * CELL.x + (CELL.x - row.length()) / 2 + x, cut * CELL.y + CELL.y - rows.size() + y, col)
	_sheets[key] = ImageTexture.create_from_image(img)
	return _sheets[key]


## Hueco de las huellas en los suelos que las guardan, más oscuro que el suelo pintado.
const HOLES: Dictionary = {
	GameEnums.ZoneType.ASHEN_FOUNDRY: "#0e0a0a", GameEnums.ZoneType.CRYSTAL_GLACIER: "#0c1830", GameEnums.ZoneType.VOLT_MARSH: "#101a12",
	GameEnums.ZoneType.ASHFROST_PASS: "#121824", GameEnums.ZoneType.DROWNED_RAILS: "#101614",
}

enum { FOOT_L, FOOT_R, GROOVE_H, GROOVE_V, GROOVE_D, GROOVE_U, DENT, PAW }

## Huellas: "a" hueco, "b" el canto iluminado de lo apartado.
const STAMPS: Array = [
	["........", "..bb....", ".baab...", ".baaab..", "..aaab..", "..baa...", "...bb...", "........"],
	["........", "....bb..", "...baab.", "..baaab.", "..baaa..", "...aab..", "...bb...", "........"],
	["........", "........", "..bbbb..", "aaaaaaaa", "aaaaaaaa", ".bb..bb.", "........", "........"],
	["...aa...", "...aab..", "..baab..", "..baa...", "...aa...", "...aab..", "..baab..", "...aa..."],
	["aa......", "aaab....", ".baaa...", "...aaa..", "..b.aaa.", ".....aaa", "....b.aa", "........"],
	["......aa", "....baaa", "...aaab.", "..aaa...", ".aaa.b..", "aaa.....", "aa.b....", "........"],
	["........", "..aaaa..", ".aaaaaa.", "aaaaaaaa", "aaaaaaaa", "baaaaaab", ".bbbbbb.", "........"],
	["........", "..a..a..", "........", "..aaaa..", "..aaaa..", "...bb...", "........", "........"],
]


## Rojo: hueco; verde: canto.
static func print_sheet() -> ImageTexture:
	if _prints == null:
		var img: Image = Image.create_empty(PRINT * STAMPS.size(), PRINT, false, Image.FORMAT_RGBA8)
		for i: int in range(STAMPS.size()):
			for y: int in range(PRINT):
				for x: int in range(PRINT):
					match (STAMPS[i][y] as String)[x]:
						"a": img.set_pixel(i * PRINT + x, y, Color.RED)
						"b": img.set_pixel(i * PRINT + x, y, Color.GREEN)
		_prints = ImageTexture.create_from_image(img)
	return _prints
