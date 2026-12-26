class_name SkillSprites
extends RefCounted

static var _cache: Dictionary = {}

const PALETTE: Dictionary = {
	"o": Color("#14121d"), "i": Color("#3a4152"), "m": Color("#6d7789"), "l": Color("#a9b4c4"),
	"b": Color("#8a5f24"), "g": Color("#e8b642"), "c": Color("#42f5e6"), "r": Color("#c8372d"),
	"w": Color("#efe3c8"), "n": Color("#5b3826"), "h": Color("#8a5836"), "e": Color("#ffd25a"),
}

const ROWS: Dictionary = {
	"mine": [
		"....oooo....",
		"..oomllmoo..",
		".oimloolmio.",
		".oimloolmio.",
		"obgimmmmigbo",
		"obbgggggggbo",
		".ooiiiiiioo.",
		"..o.oooo.o..",
		"..o......o..",
	],
	"drone": [
		"....oooo....",
		"..oogggboo..",
		".ogggooggbo.",
		".ogolccogbo.",
		".oboccccobo.",
		".oiggggggio.",
		"..oooiiooo..",
		"....oggo....",
		".....oo.....",
	],
	"totem": [
		".o............o.",
		".oo..........oo.",
		".owo..oooo..owo.",
		"..owoohhhhoowo..",
		"..oowhhhhhhwoo..",
		"...ohhhhhhhho...",
		"...oheehheeho...",
		"...oheohhoeho...",
		"...ohhhnnhhho...",
		"...ohwnnnnwho...",
		"...ohwwnnwwho...",
		"...oohhhhhhoo...",
		"....orrrrrro....",
		"...onnnnnnnno...",
		"...oheehheeho...",
		"...ohoohhooho...",
		"...ohhnwwnhho...",
		"...oohnnnnhoo...",
		"....orrrrrro....",
		"....onhhhhno....",
		"....onhgghno....",
		"....onhgghno....",
		"....onhhhhno....",
		"...oonnnnnnoo...",
		"..oimmmmmmmmio..",
		"..oiiiiiiiiiio..",
		"...oooooooooo...",
	],
}


static func get_sprite(id: String) -> Texture2D:
	if not _cache.has(id):
		_cache[id] = ImageTexture.create_from_image(from_rows(ROWS[id] as Array, PALETTE))
	return _cache[id] as Texture2D


static func from_rows(rows: Array, palette: Dictionary) -> Image:
	var img: Image = Image.create(String(rows[0]).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y: int in range(rows.size()):
		var row: String = rows[y] as String
		for x: int in range(mini(row.length(), img.get_width())):
			var ch: String = row[x]
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch] as Color)
	return img
