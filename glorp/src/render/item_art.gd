class_name ItemArt
extends RefCounted
## Iconos de objetos de 16x16. Cada base tiene su receta en ItemArtRecipes: una lista de trazos con
## material. El motor sombrea cada trazo (luz arriba-izquierda) y perfila la silueta.
##
## Trazos (coordenadas = índice de píxel, 0..15):
##   L x0 y0 x1 y1 ancho mat     línea          C cx cy r mat          disco
##   E cx cy rx ry mat           elipse         O cx cy r ancho mat    aro
##   A cx cy r ancho g0 g1 mat   arco (grados)  R x y w h mat          rectángulo
##   P mat x y x y ...           polígono       D mat x y x y ...      píxeles sueltos
##   X x y w h                   borra          S                      espeja la mitad izquierda
## Un tono fijo se pide con mat0 (oscuro) .. mat3 (brillo). En minúscula, el trazo solo pinta
## sobre lo ya dibujado.

const SIZE: int = 16
const SEED_VARIANTS: int = 6

const MATS: Dictionary = {
	"steel": ["#46566a", "#8297aa", "#c3d3dc", "#f4fbff"],
	"iron": ["#2b2f3c", "#4f5667", "#7f8899", "#b4bfcc"],
	"gold": ["#7d4a1c", "#c8862b", "#f2c14b", "#fff2a6"],
	"brass": ["#5b3b1f", "#96692f", "#cfa04e", "#f3d98c"],
	"copper": ["#5e2a20", "#a34f32", "#dd8350", "#ffc593"],
	"silver": ["#565f7d", "#98a5bf", "#d8e2ee", "#ffffff"],
	"leather": ["#3d2419", "#6d432a", "#9c6841", "#cb9864"],
	"dark": ["#17141f", "#2c2838", "#494358", "#716a83"],
	"wood": ["#3f2718", "#74492a", "#a8713d", "#d6a462"],
	"bone": ["#7d6a55", "#c0ab87", "#e9dcb9", "#fffaea"],
	"void": ["#2b1048", "#6a2bb0", "#a95cf0", "#ecc4ff"],
	"shadow": ["#120d20", "#2a2045", "#4a3a73", "#8168b8"],
	"blood": ["#4a0b18", "#99182a", "#de3b42", "#ff948a"],
	"fire": ["#8c2412", "#e0561c", "#ffa22e", "#fff0a0"],
	"holy": ["#a8791f", "#f0c850", "#fff1a4", "#ffffff"],
	"ice": ["#28598f", "#4fa3dc", "#a3e2fb", "#f2ffff"],
	"tech": ["#0e5a6b", "#1fb3bd", "#5ef4ea", "#e2fffb"],
	"moss": ["#22391f", "#487035", "#7fa84c", "#c1dd7d"],
	"toxic": ["#2b5616", "#5fae24", "#aaea3e", "#edffab"],
	"navy": ["#161f47", "#2b3f86", "#4d69bd", "#8da9e8"],
	"crimson": ["#481020", "#842038", "#bd3a4d", "#ea7d80"],
	"cloth": ["#5d5648", "#978c74", "#cbbf9f", "#f1e9cf"],
	"grey": ["#33363f", "#5b606c", "#888f9c", "#bac1cb"],
	"plum": ["#371a3f", "#633170", "#9552a0", "#cd8dd0"],
	"teal": ["#0f3a3d", "#1f6a69", "#3a9f94", "#83d8c3"],
	"pink": ["#7a2b57", "#c4517f", "#f088a6", "#ffc9d4"],
	"glass": ["#3f6d80", "#7db2c4", "#bfe6ee", "#ffffff"],
	"rust": ["#3f1f1a", "#76402c", "#a8633c", "#d1925c"],
	"stone": ["#363740", "#62636c", "#92929a", "#c6c5c8"],
	"ink": ["#07060d", "#12101c", "#221f31", "#3a3650"],
}

## Tema visual de cada afijo. Los no listados caen en el de su escuela.
const AFFIX_THEME: Dictionary = {
	"prefix_brutal": "fire", "prefix_fierce": "blood", "suffix_fury": "fire", "suffix_berserker": "blood",
	"prefix_ember": "fire", "suffix_pyre": "fire", "prefix_frost": "ice", "suffix_winter": "ice",
	"suffix_sanguine": "blood", "prefix_dawnbound": "ice", "suffix_aether": "ice",
	"prefix_viscous": "toxic", "prefix_biomech": "toxic", "suffix_fungus": "toxic",
}
const SCHOOL_THEME: Array[String] = ["steel", "holy", "void", "tech"]
const METALS: Array[String] = ["steel", "iron", "silver", "stone"]
const TRIMS: Array[String] = ["gold", "silver", "copper", "brass"]
const GRIPS: Array[String] = ["leather", "dark", "crimson", "navy", "wood", "teal"]
const CLOTHS: Array[String] = ["navy", "crimson", "cloth", "grey", "plum", "teal", "moss"]

static var _ramps: Dictionary = {}


static func has_icon(icon_id: String) -> bool:
	return ItemArtRecipes.ICONS.has(icon_id)


static func build_icon(icon_id: String) -> Image:
	return _paint(str(ItemArtRecipes.ICONS.get(icon_id, "C 7 7 4 stone")), {})


## Solo el equipo varía: consumibles y materiales se apilan y deben verse siempre igual.
static func varies(item: ItemInstance) -> bool:
	return item != null and item.is_equippable() and has_icon(item.base_data.icon_id)


static func has_unique_art(item: ItemInstance) -> bool:
	return item.rarity == GameEnums.ItemRarity.UNIQUE and ItemArtRecipes.UNIQUES.has(item.base_data.id)


## Acotada a propósito: base x rareza x tema x SEED_VARIANTS.
static func cache_key(item: ItemInstance) -> String:
	if has_unique_art(item):
		return "unique:" + item.base_data.id
	return "%s:%d:%s:%d" % [item.base_data.icon_id, item.rarity, theme_of(item), posmod(item.visual_seed, SEED_VARIANTS)]


## Elemento dominante según los afijos; "" si no tiene.
static func theme_of(item: ItemInstance) -> String:
	var votes: Dictionary = {}
	var best: String = ""
	for a: AffixData in item.affixes:
		var t: String = str(AFFIX_THEME.get(a.id, SCHOOL_THEME[clampi(a.school, 0, 3)]))
		# El acero es la ausencia de elemento: solo gana si no hay otro.
		votes[t] = int(votes.get(t, 0)) + (1 if t == "steel" else 3)
		if best == "" or int(votes[t]) > int(votes[best]):
			best = t
	return best


static func build_instance_icon(item: ItemInstance) -> Image:
	if has_unique_art(item):
		var uimg: Image = _paint(str(ItemArtRecipes.UNIQUES[item.base_data.id]), {}, "gold")
		return uimg
	var variant: int = posmod(item.visual_seed, SEED_VARIANTS)
	var theme: String = theme_of(item)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([item.base_data.icon_id, theme, variant])

	var swap: Dictionary = {}
	if variant > 0:
		swap["leather"] = GRIPS[rng.randi_range(0, GRIPS.size() - 1)]
		var cloth: String = CLOTHS[rng.randi_range(0, CLOTHS.size() - 1)]
		var trim: String = TRIMS[rng.randi_range(0, TRIMS.size() - 1)]
		if item.rarity != GameEnums.ItemRarity.COMMON:
			swap["gold"] = trim
			swap["brass"] = trim
		for c: String in CLOTHS:
			swap[c] = cloth
	var tint: float = [0.0, 0.30, 0.46, 0.46][clampi(item.rarity, 0, 3)]
	var img: Image = _paint(str(ItemArtRecipes.ICONS[item.base_data.icon_id]), swap,
		theme if item.rarity >= GameEnums.ItemRarity.RARE else "", theme, tint)
	if item.rarity != GameEnums.ItemRarity.COMMON:
		_ornament(img, item, theme if theme != "" else "gold", rng)
	return img


static func _ramp(mat: String) -> Array:
	if not _ramps.has(mat):
		var made: Array[Color] = []
		for hex: String in MATS[mat] as Array:
			made.append(Color(hex))
		_ramps[mat] = made
	return _ramps[mat] as Array


## Adornos sobre la silueta acabada: runas, gema y remates. Trabajan sobre el relleno, sin tocar el perfil.
static func _ornament(img: Image, item: ItemInstance, theme: String, rng: RandomNumberGenerator) -> void:
	var ramp: Array = _ramp(theme if theme != "steel" else "gold")
	var inner: Array[Vector2i] = []
	for y: int in range(1, SIZE - 1):
		for x: int in range(1, SIZE - 1):
			if _solid(img, x, y) and _solid(img, x - 1, y) and _solid(img, x + 1, y) and _solid(img, x, y - 1) and _solid(img, x, y + 1):
				inner.append(Vector2i(x, y))
	if inner.is_empty():
		return
	var rare: bool = item.rarity >= GameEnums.ItemRarity.RARE
	if item.base_data.category == GameEnums.ItemCategory.WEAPON:
		# Runas repartidas a lo largo del arma, del pomo a la punta.
		inner.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x - a.y < b.x - b.y)
		var count: int = 3 if rare else 1
		for i: int in range(count):
			var span: float = 0.42 + 0.5 * (float(i) + rng.randf_range(0.2, 0.8)) / float(count)
			var p: Vector2i = inner[clampi(int(span * float(inner.size())), 0, inner.size() - 1)]
			img.set_pixelv(p, ramp[3] if i % 2 == 0 else ramp[2])
	else:
		var center := Vector2i(7, 8)
		var best: Vector2i = inner[0]
		var spots: Array[Vector2i] = [center, center + Vector2i(0, 3), center + Vector2i(-3, 1), center + Vector2i(0, -3)]
		var want: Vector2i = spots[rng.randi_range(0, spots.size() - 1)]
		for p: Vector2i in inner:
			if (p - want).length_squared() < (best - want).length_squared():
				best = p
		img.set_pixelv(best, ramp[3])
		if rare:
			for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i(1, 1)]:
				if _solid(img, best.x + d.x, best.y + d.y):
					img.set_pixelv(best + d, ramp[1] if d == Vector2i(1, 1) else ramp[2])
	if rare:
		# Destellos sueltos junto a la silueta.
		var made: int = 0
		for _try: int in range(24):
			var q := Vector2i(rng.randi_range(0, 15), rng.randi_range(0, 15))
			if img.get_pixelv(q).a == 0.0 and _near(img, q, 2):
				img.set_pixelv(q, ramp[3] if made == 0 else ramp[2])
				made += 1
				if made >= 2:
					break


static func _solid(img: Image, x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < SIZE and y < SIZE and img.get_pixel(x, y).a > 0.0 and img.get_pixel(x, y).get_luminance() > 0.09


static func _near(img: Image, p: Vector2i, d: int) -> bool:
	for o: Vector2i in [Vector2i(d, 0), Vector2i(-d, 0), Vector2i(0, d), Vector2i(0, -d)]:
		if _solid(img, p.x + o.x, p.y + o.y):
			return true
	return false


static func _paint(recipe: String, swap: Dictionary, rim: String = "", theme: String = "", tint: float = 0.0) -> Image:
	var img: Image = Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for raw: String in recipe.split(";", false):
		var t: PackedStringArray = raw.strip_edges().split(" ", false)
		if t.is_empty():
			continue
		var op: String = t[0].to_upper()
		match op:
			"X":
				img.fill_rect(Rect2i(int(t[1]), int(t[2]), int(t[3]), int(t[4])), Color.TRANSPARENT)
				continue
			"S":
				for y: int in range(SIZE):
					for x: int in range(SIZE / 2):
						img.set_pixel(SIZE - 1 - x, y, img.get_pixel(x, y))
				continue
		var clipped: bool = op != t[0]
		var mat_at: int = 1 if op == "P" or op == "D" else t.size() - 1
		var mat: String = t[mat_at]
		var tone: int = -1
		var tail: String = mat.right(1)
		if tail.is_valid_int():
			tone = int(tail)
			mat = mat.left(-1)
		if swap.has(mat):
			mat = str(swap[mat])
		var ramp: Array = _ramp(mat)
		if tint > 0.0 and theme != "" and theme != "steel" and METALS.has(mat):
			var glow: Array = _ramp(theme)
			var mixed: Array[Color] = []
			for i: int in range(4):
				mixed.append((ramp[i] as Color).lerp(glow[i] as Color, tint))
			ramp = mixed
		var n: PackedFloat32Array = []
		for i: int in range(1, t.size()):
			if i != mat_at:
				n.append(t[i].to_float())
		_stroke(img, op, n, ramp, tone, clipped)
	_outline(img, _ramp(rim)[0] if rim != "" and rim != "steel" else Color(0.0, 0.0, 0.0, 0.0))
	return img


static func _stroke(img: Image, op: String, n: PackedFloat32Array, ramp: Array, tone: int, clipped: bool) -> void:
	var mask: PackedByteArray = []
	mask.resize(SIZE * SIZE)
	if op == "D":
		for i: int in range(0, n.size() - 1, 2):
			mask[int(n[i + 1]) * SIZE + int(n[i])] = 1
		if tone < 0:
			tone = 2
	else:
		var poly: PackedVector2Array = []
		if op == "P":
			for i: int in range(0, n.size() - 1, 2):
				poly.append(Vector2(n[i], n[i + 1]))
		for y: int in range(SIZE):
			for x: int in range(SIZE):
				if _inside(op, n, poly, float(x), float(y)):
					mask[y * SIZE + x] = 1
	for y: int in range(SIZE):
		for x: int in range(SIZE):
			var at: int = y * SIZE + x
			if mask[at] == 0 or (clipped and img.get_pixel(x, y).a == 0.0):
				continue
			var shade: int = tone
			if tone < 0:
				var lit: int = int(x == 0 or mask[at - 1] == 0) + int(y == 0 or mask[at - SIZE] == 0)
				var dim: int = int(x == SIZE - 1 or mask[at + 1] == 0) + int(y == SIZE - 1 or mask[at + SIZE] == 0)
				shade = 1
				if lit > 0 and dim == 0:
					shade = 3 if lit == 2 else 2
				elif lit > dim:
					shade = 2
				elif dim > 0 and lit == 0:
					shade = 0
			img.set_pixel(x, y, ramp[shade])


static func _inside(op: String, n: PackedFloat32Array, poly: PackedVector2Array, x: float, y: float) -> bool:
	match op:
		"L":
			var a := Vector2(n[0], n[1])
			var ab: Vector2 = Vector2(n[2], n[3]) - a
			var k: float = clampf((Vector2(x, y) - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
			return (a + ab * k).distance_to(Vector2(x, y)) <= n[4] * 0.5 + 0.05
		"C":
			return Vector2(x - n[0], y - n[1]).length() <= n[2] + 0.2
		"E":
			return Vector2((x - n[0]) / (n[2] + 0.2), (y - n[1]) / (n[3] + 0.2)).length() <= 1.0
		"O":
			return absf(Vector2(x - n[0], y - n[1]).length() - n[2]) <= n[3] * 0.5 + 0.05
		"A":
			var v := Vector2(x - n[0], y - n[1])
			return absf(v.length() - n[2]) <= n[3] * 0.5 + 0.05 and fposmod(rad_to_deg(v.angle()) - n[4], 360.0) <= n[5] - n[4]
		"R":
			return x >= n[0] and x < n[0] + n[2] and y >= n[1] and y < n[1] + n[3]
		"P":
			var p := Vector2(x, y)
			if Geometry2D.is_point_in_polygon(p, poly):
				return true
			for i: int in range(poly.size()):
				if Geometry2D.get_closest_point_to_segment(p, poly[i], poly[(i + 1) % poly.size()]).distance_to(p) <= 0.3:
					return true
	return false


static func _outline(img: Image, rim: Color) -> void:
	var src: Image = img.duplicate() as Image
	for y: int in range(SIZE):
		for x: int in range(SIZE):
			if src.get_pixel(x, y).a > 0.0:
				continue
			for o: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				var q := Vector2i(x, y) + o
				if q.x < 0 or q.y < 0 or q.x >= SIZE or q.y >= SIZE or src.get_pixelv(q).a == 0.0:
					continue
				var c: Color = src.get_pixelv(q)
				var edge := Color(c.r * 0.26 + 0.02, c.g * 0.22 + 0.015, c.b * 0.28 + 0.04, 1.0)
				img.set_pixel(x, y, edge if rim.a == 0.0 else edge.lerp(rim, 0.55))
				break
