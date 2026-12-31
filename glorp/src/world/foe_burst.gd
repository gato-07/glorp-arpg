class_name FoeBurst
extends RefCounted
## De qué está hecho cada enemigo con aspecto propio, y por tanto qué suelta al morir. DeathFx pone las
## partículas; aquí solo hay materiales y quién los lleva.

const K := DeathFx.Kind
## material -> tandas [clase, cuántas, colores, velocidad, vida, tamaño, cuánto le empuja el golpe].
const MATERIALS: Dictionary = {
	"glass": [
		[K.CHUNK, 13, ["#5be2d4", "#dcfff6", "#1f9c9c"], [40, 125], [0.9, 1.7], [2, 4], 55.0],
		[K.SPARK, 10, ["#ffffff", "#a8fff0"], [90, 185], [0.2, 0.45], [2, 2], 30.0]],
	"sand": [
		[K.SMOKE, 6, ["#e8ab92", "#c17a78"], [5, 22], [0.7, 1.3], [3, 6], 0.0],
		[K.CHUNK, 7, ["#ffdcba", "#e8ab92", "#c17a78"], [25, 85], [0.8, 1.4], [1, 3], 45.0]],
	"stone": [[K.CHUNK, 15, ["#d6bda2", "#a6877f", "#f8ead0"], [25, 100], [1.2, 2.1], [2, 5], 50.0]],
	"clay": [[K.CHUNK, 13, ["#e08852", "#b9583a", "#ffc48a"], [30, 110], [1.0, 1.8], [2, 5], 55.0]],
	"wax": [[K.GLOB, 12, ["#f7dc98", "#dcae5c", "#fff8d8"], [28, 95], [0.8, 1.4], [2, 4], 55.0]],
	"honey": [
		[K.GLOB, 11, ["#ffb52e", "#d87c14", "#ffec9a"], [28, 100], [0.8, 1.3], [2, 4], 60.0],
		[K.WISP, 5, ["#ffd257", "#ffec9a"], [5, 22], [1.0, 1.8], [1, 2], 0.0]],
	"chitin": [[K.CHUNK, 11, ["#43282c", "#6e4038", "#a8705a"], [30, 105], [1.0, 1.7], [2, 4], 50.0]],
	"paper": [
		[K.SHRED, 16, ["#f0e5c8", "#fffdf0", "#cfbe9c"], [22, 90], [1.2, 2.1], [3, 5], 40.0]],
	"ink": [
		[K.GLOB, 11, ["#1d2c5c", "#38549a", "#0d1430"], [30, 110], [0.7, 1.2], [2, 4], 60.0],
		[K.WISP, 5, ["#86acf0", "#a8ccff"], [5, 24], [0.9, 1.7], [1, 2], 0.0]],
	"tin": [
		[K.CHUNK, 14, ["#a9b5ac", "#6d7c78", "#b06a3a"], [28, 105], [1.1, 1.9], [2, 5], 48.0],
		[K.SPARK, 9, ["#ffffff", "#7fd4ff"], [90, 190], [0.2, 0.45], [2, 2], 30.0]],
	"frost": [
		[K.SMOKE, 5, ["#c8f4ff", "#7ba6d4"], [4, 18], [0.7, 1.3], [3, 5], 0.0],
		[K.WISP, 6, ["#e4f6ff", "#aee4ff"], [6, 26], [1.0, 1.8], [1, 2], 0.0]],
	"ice": [
		[K.CHUNK, 16, ["#aee4ff", "#ffffff", "#55a6e8"], [35, 120], [1.0, 1.8], [2, 5], 55.0],
		[K.SPARK, 10, ["#ffffff", "#aee4ff"], [90, 180], [0.22, 0.45], [2, 2], 30.0]],
	"reed": [[K.SHRED, 13, ["#5f8a3a", "#3c5e2c", "#a8c85a"], [24, 88], [1.0, 1.8], [2, 5], 45.0]],
	"volt": [[K.SPARK, 16, ["#c8f046", "#ffffff", "#e8ff80"], [95, 205], [0.2, 0.45], [2, 2], 30.0]],
	"brass": [
		[K.CHUNK, 11, ["#dca646", "#a06a2a", "#ffe69a"], [32, 112], [1.1, 1.9], [2, 4], 45.0],
		[K.SPARK, 7, ["#fff1a8", "#ffffff"], [90, 180], [0.2, 0.4], [2, 2], 30.0]],
	"bone": [[K.CHUNK, 13, ["#e2d2ae", "#fff6dc", "#b09a80"], [25, 100], [1.2, 2.1], [2, 5], 50.0]],
	"cloth": [[K.SHRED, 12, ["#2f5f5a", "#1f3f42", "#3f8a7c"], [22, 82], [1.0, 1.8], [3, 5], 42.0]],
	"dark_cloth": [[K.SHRED, 12, ["#4a2f5c", "#2c1a38", "#6e4a80"], [22, 82], [1.0, 1.8], [3, 5], 42.0]],
	"water": [[K.GLOB, 10, ["#6fe8c2", "#2f7f78", "#c8fff0"], [28, 100], [0.7, 1.2], [2, 3], 55.0]],
	"void": [
		[K.SHRED, 9, ["#54328c", "#7a4fc0", "#2c1a44"], [22, 85], [1.0, 1.8], [3, 5], 40.0],
		[K.WISP, 7, ["#c99bff", "#4ef2ff"], [6, 26], [0.9, 1.6], [1, 2], 0.0],
		[K.SPARK, 9, ["#e28eff", "#ffffff"], [90, 190], [0.25, 0.5], [2, 2], 20.0]],
	"spore": [
		[K.GLOB, 11, ["#62e08a", "#3fae6a", "#c8ff9e"], [35, 115], [0.7, 1.2], [2, 4], 60.0],
		[K.CHUNK, 6, ["#d98a3a", "#8c4a24", "#f4d9a8"], [30, 90], [0.9, 1.5], [2, 4], 70.0],
		[K.WISP, 8, ["#ffd361", "#d9ff9e"], [5, 24], [1.0, 1.9], [1, 1], 0.0]],
}
## estilo -> [color de la mancha, color del aro, materiales por tipo ("" = los demás)].
const STYLES: Dictionary = {
	"spore": ["#2f8a55", "#c8ff9e", {"": ["spore"]}],
	"fridge": ["#5a7f98", "#c8f4ff", {"": ["tin", "frost"]}],
	"ice": ["#7ba6d4", "#aee4ff", {"": ["ice", "frost"]}],
	"marsh": ["#2c4a26", "#e8ff80", {"": ["reed", "volt"], "coil_drone": ["glass", "volt"]}],
	"rails": ["#1d4a48", "#6fe8c2", {"": ["cloth", "water"], "coil_drone": ["tin", "brass"], "bone_sentinel": ["tin", "brass"]}],
	"bone": ["#5c4a3c", "#ffe69a", {"": ["bone", "brass"], "void_acolyte": ["bone", "dark_cloth"]}],
	"crypt": ["#3a1f5c", "#b46bff", {"": ["void"], "coil_drone": ["brass", "void"], "bone_sentinel": ["glass", "void"]}],
	"dune": ["#9a5a60", "#a8fff0", {"": ["stone", "glass"], "glass_scarab": ["glass", "sand"], "spore_crawler": ["clay", "sand"]}],
	"hive": ["#a85a12", "#ffec9a", {"": ["wax", "honey"], "amber_wasp": ["chitin", "honey"], "bone_sentinel": ["chitin", "wax"]}],
	"archive": ["#101a40", "#a8ccff", {"": ["paper", "ink"]}],
}


static func has(look: String) -> bool:
	return STYLES.has(FoeLooks.style_of_look(look))


## Suelta por el aire de qué estaba hecho.
static func play(fx: DeathFx, look: String, pos: Vector2, push: Vector2, m: float) -> void:
	var s: Array = STYLES[FoeLooks.style_of_look(look)]
	var made_of: Dictionary = s[2]
	for material: String in made_of.get(FoeLooks.base_of(look), made_of[""]):
		for b: Array in MATERIALS[material]:
			var colors: Array[Color] = []
			for c: String in b[2]:
				colors.append(Color(c))
			fx._emit(b[0], pos, roundi(float(b[1]) * m), colors, float(b[3][0]), float(b[3][1]), b[4][0], b[4][1], b[5][0], b[5][1], push * float(b[6]))
	fx._ring(pos, 23.0 * m, Color(str(s[1])), 0.22, 2)
	fx._stain(pos + Vector2(0.0, 6.0) + push * 4.0, Color(str(s[0])), 9.5 * m, roundi(10.0 * m))


## Sonido de la muerte según el material; los de siempre conservan el de su especie.
const SOUNDS: Dictionary = {
	"spore": {"": "die_spore_crawler"},
	"ember": {"": "die_ember", "coil_drone": "die_coil_drone"},
	"fridge": {"": "die_tin"},
	"ice": {"": "die_ice"},
	"marsh": {"": "die_reed", "coil_drone": "die_glass_scarab"},
	"rails": {"": "die_cloth", "coil_drone": "die_tin", "bone_sentinel": "die_tin"},
	"bone": {"": "die_bone_sentinel"},
	"crypt": {"": "die_void_acolyte", "coil_drone": "die_coil_drone", "bone_sentinel": "die_glass_scarab"},
	"dune": {"": "die_stone", "glass_scarab": "die_glass_scarab", "coil_drone": "die_glass_scarab"},
	"hive": {"": "die_wax", "amber_wasp": "die_amber_wasp", "bone_sentinel": "die_amber_wasp"},
	"archive": {"": "die_ink_tome"},
}


static func sound_of(look: String) -> String:
	var by_type: Dictionary = SOUNDS.get(FoeLooks.style_of_look(look), {})
	var type: String = FoeLooks.base_of(look)
	return str(by_type.get(type, by_type.get("", "die_" + type)))
