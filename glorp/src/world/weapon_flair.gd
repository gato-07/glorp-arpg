class_name WeaponFlair
extends RefCounted
## Firma visual de cada arma: colores, clase de motas, filo, remate, proyectil, fogonazo y tono. Sale
## de sus datos y siempre es la misma. El tipo de daño manda en el color; el arma pone los detalles;
## la rareza, la riqueza; los Únicos llevan además un dibujo propio (FlairArt.unique).
## Por la red viaja como un entero (code_of) que solo sabe señalar filas de esta tabla.

const PHYS: int = GameEnums.DamageType.PHYSICAL
const WHITE: int = GameEnums.DamageType.WHITE_MAGIC
const DARK: int = GameEnums.DamageType.DARK_MAGIC
const TECH: int = GameEnums.DamageType.BIZARRE_TECH

## Motas: qué son y, por tanto, cómo se mueven (FlairArt.fleck).
const MATTERS: Array[String] = ["clean", "spark", "splinter", "ember", "frost", "arc", "drip", "void", "cross", "soul", "paper", "bubble"]
const EDGES: Array[String] = ["plain", "double", "frayed", "dashed", "teeth", "claws", "beads", "wave", "thorn"]
const FINISHES: Array[String] = ["none", "star", "ring", "hook", "fork", "cross", "splash", "sun"]
const MUZZLES: Array[String] = ["tongue", "star", "fork", "flower", "ring", "burst"]

## Lo que trae cada tipo de daño si el arma no dice otra cosa: [motas, filo].
const BY_TYPE: Dictionary = {PHYS: ["spark", "plain"], WHITE: ["cross", "double"], DARK: ["void", "frayed"], TECH: ["arc", "dashed"]}

## arma -> [cuerpo, motas (color), motas (clase), filo, grosor extra, largo, nº de motas, remate, proyectil, fogonazo, tono]
const ROWS: Dictionary = {
	# Tajo ligero
	"iron_blade_1h": ["#cdd6e2", "#ffe9b0", "spark", "plain", 0, 1.00, 3, "none", "", "tongue", 1.00],
	"cleaver_1h": ["#dccbbd", "#b3202c", "drip", "plain", 2, 0.95, 5, "hook", "", "tongue", 0.92],
	"claws_1h": ["#d9e2f4", "#8fa3cc", "clean", "claws", 0, 0.97, 3, "none", "", "tongue", 1.10],
	"tuna_1h": ["#b9d2da", "#7cc3e0", "drip", "wave", 1, 0.95, 7, "splash", "", "tongue", 0.86],
	"solar_mace_1h": ["#ffc758", "#ff9a3c", "ember", "double", 1, 0.96, 6, "star", "", "tongue", 0.95],
	"katana_shadow_1h": ["#a067ff", "#5a2aa8", "void", "plain", -1, 1.06, 4, "hook", "", "tongue", 1.08],
	"bone_whip_1h": ["#c08be8", "#e8dcc4", "splinter", "beads", 0, 1.06, 5, "none", "", "tongue", 1.03],
	# Tajo pesado
	"greatsword_2h": ["#d3dcea", "#ffd58a", "spark", "plain", 1, 1.03, 8, "star", "", "tongue", 1.00],
	"war_axe_orc_2h": ["#e3bfae", "#c4222e", "drip", "teeth", 2, 0.97, 9, "hook", "", "tongue", 0.92],
	"chain_saw_2h": ["#4fe0c8", "#fff0a0", "spark", "teeth", -1, 1.00, 12, "none", "", "tongue", 1.10],
	# Estocada
	"void_dagger_1h": ["#a95cff", "#4a1a86", "void", "frayed", 0, 1.00, 4, "hook", "", "tongue", 1.04],
	"astral_rapier_1h": ["#fff0a8", "#bfe6ff", "cross", "double", -1, 1.05, 4, "star", "", "tongue", 1.09],
	"umbrella_1h": ["#d5d9e6", "#8fb4dc", "drip", "plain", 0, 0.96, 6, "ring", "", "tongue", 0.94],
	# Lanza
	"coil_halberd_2h": ["#4cd2ff", "#e6fbff", "arc", "dashed", 1, 1.00, 5, "fork", "", "tongue", 1.05],
	"ashen_spear_2h": ["#ddd3bd", "#a87f52", "splinter", "plain", 0, 1.03, 6, "none", "", "tongue", 1.03],
	"harpoon_2h": ["#7f5cf0", "#2c1a5c", "drip", "frayed", 1, 0.98, 7, "hook", "", "tongue", 0.90],
	# Impacto en el suelo
	"crag_maul_2h": ["#d2c4ac", "#8a7252", "splinter", "plain", 2, 1.00, 10, "ring", "", "tongue", 0.90],
	"anchor_2h": ["#b4c4cc", "#5f9fbc", "drip", "wave", 2, 1.00, 11, "splash", "", "tongue", 0.84],
	"eclipse_hammer_2h": ["#8a45f0", "#2a0c52", "void", "frayed", 2, 1.00, 10, "ring", "", "tongue", 0.88],
	"grim_scythe_2h": ["#bb7cf4", "#e4ccff", "soul", "frayed", 0, 1.00, 6, "hook", "", "tongue", 1.04],
	"mop_staff_2h": ["#a27ad0", "#c4e8b8", "bubble", "wave", 0, 1.00, 9, "splash", "", "tongue", 1.10],
	"dawn_censer_2h": ["#ffd27c", "#ff9c58", "ember", "double", 0, 1.00, 9, "sun", "", "tongue", 1.06],
	"judgment_hammer_2h": ["#fff0a6", "#ffd040", "cross", "double", 2, 1.00, 7, "cross", "", "tongue", 0.90],
	# Lanzadas
	"shuriken_pouch_1h": ["#d6e2ea", "#f4fbff", "clean", "plain", 0, 1.00, 2, "star", "", "tongue", 1.06],
	"kunai_set_1h": ["#e4d2d6", "#b8324a", "splinter", "plain", 0, 1.00, 3, "fork", "", "tongue", 0.95],
	# Bumeranes
	"saw_boomerang_1h": ["#5cf0c0", "#fff2a6", "spark", "teeth", 0, 1.00, 6, "none", "saw", "tongue", 1.08],
	"crescent_glaive_1h": ["#c077ff", "#3c1470", "void", "frayed", 0, 1.05, 5, "ring", "moon", "tongue", 0.94],
	"frost_sickle_1h": ["#e6f5ff", "#a8dcff", "frost", "double", 0, 1.00, 6, "star", "sickle", "tongue", 1.02],
	# Varitas y bastones
	"void_wand_1h": ["#ad5cff", "#4a1a86", "void", "frayed", 0, 1.00, 4, "none", "dart", "tongue", 1.04],
	"tesla_baton_1h": ["#48e8f8", "#f0ffff", "arc", "dashed", 0, 1.00, 4, "fork", "volt", "tongue", 1.08],
	"grimoire_1h": ["#c58af2", "#efe2c6", "paper", "plain", 0, 1.00, 5, "none", "page", "tongue", 0.90],
	"sun_scepter_1h": ["#ffc26a", "#ff8f4c", "ember", "double", 0, 1.00, 5, "sun", "dawn", "tongue", 0.98],
	"stapler_1h": ["#7ce6dc", "#d4dfe6", "splinter", "plain", 0, 1.00, 4, "cross", "staple", "tongue", 1.18],
	"arcane_staff_2h": ["#ffe27a", "#bfe2ff", "cross", "double", 0, 1.00, 6, "star", "astro", "tongue", 1.04],
	"tuning_fork_2h": ["#fff4c4", "#e8d49a", "frost", "plain", 1, 1.00, 7, "ring", "wave", "tongue", 1.16],
	# Rayos
	"prism_emitter_2h": ["#fff2b4", "#ff9ab8", "cross", "double", 0, 1.00, 6, "fork", "", "tongue", 1.00],
	"void_siphon_2h": ["#9250ff", "#d4a8ff", "void", "frayed", 1, 1.00, 9, "ring", "", "tongue", 0.88],
	"star_orb_1h": ["#ffdc6a", "#ffffff", "spark", "double", 0, 1.00, 8, "star", "", "tongue", 1.12],
	# De fuego
	"flint_pistol_1h": ["#f6c257", "#ff8a30", "spark", "plain", 0, 0.92, 4, "none", "", "star", 1.00],
	"coil_revolver_1h": ["#56e6ff", "#f0ffff", "arc", "dashed", 0, 1.00, 3, "none", "", "ring", 1.08],
	"mourning_pistol_1h": ["#b884e8", "#3a2450", "soul", "frayed", 0, 1.08, 4, "none", "", "flower", 0.94],
	"notary_rifle_2h": ["#f2e2b4", "#f6efdc", "paper", "plain", 0, 1.15, 4, "ring", "", "fork", 0.94],
	"storm_crossbow_2h": ["#6ad8ff", "#ffffff", "arc", "dashed", 0, 1.10, 5, "fork", "", "ring", 1.05],
	"scrap_shotgun_2h": ["#58ead2", "#ffcf70", "spark", "dashed", 0, 0.90, 9, "none", "", "burst", 1.04],
	"ember_blunderbuss_2h": ["#ff9c3e", "#ff5a24", "ember", "plain", 1, 1.00, 9, "none", "", "burst", 0.94],
}

## Únicos, a mano: base -> [dibujo de FlairArt.unique, cuerpo, motas (color), motas (clase), filo, remate, proyectil]
const UNIQUES: Dictionary = {
	"greatsword_2h": ["spine", "#b9cc9c", "#54306e", "drip", "thorn", "hook", ""],
	"void_dagger_1h": ["chrono", "#8f6cff", "#8ff0d8", "void", "frayed", "ring", ""],
	"scrap_shotgun_2h": ["gears", "#3ef0ee", "#ffc24a", "arc", "dashed", "none", ""],
	"war_axe_orc_2h": ["crimson", "#f0a89a", "#d01028", "drip", "frayed", "hook", ""],
	"shuriken_pouch_1h": ["echo", "#d8d4ee", "#9a5cf0", "void", "plain", "ring", "voidstar"],
	"arcane_staff_2h": ["horizon", "#e8f6ff", "#9cd4ff", "frost", "double", "star", "flake"],
	"grim_scythe_2h": ["choir", "#c490ff", "#f2e6ff", "soul", "frayed", "ring", ""],
	"dawn_censer_2h": ["vitrail", "#ffd880", "#ff7a5c", "frost", "double", "none", ""],
	"saw_boomerang_1h": ["jitter", "#66ffb4", "#f4ffd0", "arc", "dashed", "fork", "plasma"],
	"solar_mace_1h": ["noon", "#ffd23c", "#fff6c0", "ember", "double", "sun", ""],
	"bone_whip_1h": ["crown", "#d09cf0", "#f2e6c8", "soul", "beads", "none", ""],
	"storm_crossbow_2h": ["rod", "#58c4ff", "#ffffff", "arc", "dashed", "fork", ""],
	"cleaver_1h": ["jaws", "#e6d2c4", "#e03848", "drip", "teeth", "none", ""],
	"claws_1h": ["basilisk", "#dbe6d2", "#7cd048", "drip", "claws", "none", ""],
	"tuna_1h": ["fish", "#c4dce2", "#ffd45c", "bubble", "wave", "splash", ""],
	"sun_scepter_1h": ["aurora", "#ffc88a", "#ff8cb0", "ember", "double", "sun", "aurora"],
	"star_orb_1h": ["singular", "#fff0b0", "#201830", "void", "double", "ring", ""],
}

const CRIT: int = 1 << 13
const CODE_END: int = 1 << 14

static var _ids: Array[String] = []
static var _cache: Dictionary = {}

var id: String = ""
var type: int = PHYS
var rarity: int = 0
## Tipo de daño añadido por los afijos, o -1.
var second: int = -1
## [sombra, cuerpo, brillo]
var ink: Array = []
## Las motas: [brillo, cuerpo, sombra]
var fleck: Array = []
var accent: Color = Color.TRANSPARENT
var matter: String = "spark"
var edge: String = "plain"
var width: int = 0
var reach: float = 1.0
var motes: int = 4
var finish: String = "none"
var shot: String = ""
var muzzle: String = "tongue"
var pitch: float = 1.0
var heavy: bool = false
## Dibujo propio de un Único; "" = ninguno.
var detail: String = ""
## Número fijo del arma para matices pequeños.
var grain: int = 0


# --- Identificador ------------------------------------------------------------------

static func ids() -> Array[String]:
	if _ids.is_empty():
		for d: ItemData in ItemDatabase.get_all_items():
			if ItemScaling.is_attack_weapon(d):
				_ids.append(d.id)
		_ids.sort()
	return _ids


## Firma de esa arma en un entero; 0 = sin firma (puños, habilidades, torretas).
static func code_of(item: ItemInstance) -> int:
	if item == null or item.base_data == null:
		return 0
	var at: int = ids().find(item.base_data.id)
	if at < 0:
		return 0
	return (at + 1) | clampi(item.rarity, 0, 3) << 8 | (_added_type(item) + 1) << 10


static func with_crit(code: int, is_crit: bool) -> int:
	return code | CRIT if is_crit and code != 0 else code


static func is_valid(code: int) -> bool:
	if code == 0:
		return true
	if code < 0 or code >= CODE_END:
		return false
	var at: int = (code & 0xFF) - 1
	var extra: int = (code >> 10 & 7) - 1
	return at >= 0 and at < ids().size() and extra < GameEnums.DamageType.size() and extra != ItemDatabase.get_item_data(ids()[at]).damage_type


# Escuela distinta de la suya que más daño le suman los afijos.
static func _added_type(item: ItemInstance) -> int:
	var sums: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for a: AffixData in item.affixes:
		if a != null and a.bonuses != null:
			sums[PHYS] += a.bonuses.flat_physical_damage
			sums[WHITE] += a.bonuses.flat_white_damage
			sums[DARK] += a.bonuses.flat_dark_damage
			sums[TECH] += a.bonuses.flat_tech_damage
	var best: int = -1
	for t: int in range(sums.size()):
		if t != item.base_data.damage_type and sums[t] > 0.0 and (best < 0 or sums[t] > sums[best]):
			best = t
	return best


# --- Firma --------------------------------------------------------------------------

## La firma de un código válido. Con 0, la neutra de ese tipo de daño.
static func of(code: int, damage_type: int = PHYS) -> WeaponFlair:
	var key: int = code & ~CRIT if code != 0 else -1 - damage_type
	if not _cache.has(key):
		_cache[key] = _build(code & ~CRIT) if code != 0 else _neutral(damage_type)
	return _cache[key]


static func _neutral(damage_type: int) -> WeaponFlair:
	var f := WeaponFlair.new()
	f.type = damage_type
	f.ink = WeaponFx.INKS.get(damage_type, WeaponFx.INKS[PHYS])
	f.fleck = [f.ink[2], f.ink[1], f.ink[0]]
	f.matter = BY_TYPE.get(damage_type, BY_TYPE[PHYS])[0]
	f.edge = BY_TYPE.get(damage_type, BY_TYPE[PHYS])[1]
	return f


static func _build(code: int) -> WeaponFlair:
	var d: ItemData = ItemDatabase.get_item_data(ids()[(code & 0xFF) - 1])
	var f := WeaponFlair.new()
	f.id = d.id
	f.type = d.damage_type
	f.rarity = code >> 8 & 3
	f.second = (code >> 10 & 7) - 1
	f.grain = hash(d.id) & 0xFFFF
	f.heavy = d.handedness == GameEnums.WeaponHandedness.TWO_HAND
	var row: Array = ROWS.get(d.id, [])
	if row.is_empty():
		row = _guess(d, f.grain)
	var body := Color(str(row[0]))
	var bits := Color(str(row[1]))
	f.matter = row[2]
	f.edge = row[3]
	f.width = row[4]
	f.reach = row[5]
	f.motes = int(row[6]) + f.rarity
	f.finish = row[7]
	f.shot = row[8]
	f.muzzle = row[9]
	f.pitch = row[10]
	if f.rarity == GameEnums.ItemRarity.UNIQUE:
		var own: Array = UNIQUES.get(d.id, [])
		if own.is_empty():
			f.detail = "seal" # único sin nombre propio
		else:
			f.detail = own[0]
			body = Color(str(own[1]))
			bits = Color(str(own[2]))
			f.matter = own[3]
			f.edge = own[4]
			f.finish = own[5]
			f.shot = own[6]
	f.ink = [_shade(body), body, body.lerp(Color.WHITE, 0.78)]
	# El fuego aclara hacia el amarillo, no hacia el rosa
	f.fleck = [bits.lerp(Color("#fff2b0") if f.matter == "ember" else Color.WHITE, 0.5), bits, _shade(bits)]
	if f.second >= 0:
		f.accent = WeaponFx.INKS[f.second][1] if f.second != PHYS else Color("#ff9c5c")
	return f


# Sombra más saturada que el color, no un gris.
static func _shade(c: Color) -> Color:
	return Color.from_hsv(c.h, minf(1.0, c.s * 1.35 + 0.10), c.v * 0.52)


# Arma del catálogo sin fila propia: su tipo de daño y su semilla deciden.
static func _guess(d: ItemData, seed_i: int) -> Array:
	var base: Color = WeaponFx.INKS[d.damage_type][1]
	var body := Color.from_hsv(fposmod(base.h + (float(seed_i % 9) - 4.0) * 0.007, 1.0), clampf(base.s * (0.82 + float(seed_i % 7) * 0.06), 0.0, 1.0), base.v)
	var bits: Color = body.lerp(Color.WHITE, 0.3 + float(seed_i % 4) * 0.15)
	return [body.to_html(false), bits.to_html(false), BY_TYPE[d.damage_type][0], BY_TYPE[d.damage_type][1], seed_i / 7 % 3 - 1,
		0.95 + float(seed_i / 11 % 5) * 0.025, 3 + seed_i / 13 % 5, FINISHES[seed_i / 17 % FINISHES.size()], "", MUZZLES[seed_i / 19 % MUZZLES.size()],
		0.92 + float(seed_i / 23 % 9) * 0.02]


## Todo lo que distingue a esta firma de otra.
func signature() -> Array:
	return [(ink[1] as Color).to_html(false), (fleck[1] as Color).to_html(false), matter, edge, width, reach, motes, finish, shot, muzzle, detail]


# --- Partículas y luz -----------------------------------------------------------------

## Unas pocas partículas del mundo (FxParticles) de la materia del arma. Las que no tienen
## equivalente allí ya las dibuja la estela.
func scatter(at: Vector2, count: int, force: float, dir: Vector2 = Vector2.ZERO) -> void:
	if LightField.quality() == LightField.OFF:
		count = count / 2
	if count <= 0:
		return
	match matter:
		"ember":
			FxParticles.burst("ember", at, count, FxParticles.HOT if type == PHYS else [ink[2], ink[1], fleck[1], fleck[2]], force * 0.7, dir)
		"spark", "arc":
			FxParticles.burst("spark", at, count, [Color.WHITE, fleck[0], fleck[1], ink[0]], force, dir)
		"splinter", "frost":
			FxParticles.burst("shard", at, count, fleck, force * 0.8, dir)
		"void", "soul", "cross":
			FxParticles.burst("mote", at, count, [ink[2], ink[1], ink[0]], force * 0.5, dir)
