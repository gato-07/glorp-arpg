class_name ItemScaling
extends RefCounted
## Escala única del equipo: daño, armadura y bonos de una pieza salen de su nivel, su ranura y su
## rareza. Las cifras del catálogo solo marcan proporciones (qué reparte cada objeto); el tamaño lo
## pone aquí el presupuesto de la ranura. Se mide en puntos: 1 punto = 1 de atributo a nivel 1.
##   crecimiento g(L) = 1,12^(L-1) hasta el nivel 15; después, en línea recta con esa misma pendiente
##   pieza común      = presupuesto x g(L)
##   rareza           = presupuesto x (g(L + n) - g(L)): vale lo que un común n niveles mayor

## Versión de la escala que se guarda con cada pieza; sin ella, es de antes.
## Lo que no lleve la actual se reescala al cargar (ver upgrade).
const VERSION: int = 3

const GROWTH: float = 1.12
const KNEE: int = 15
const LATE_STEP: float = 0.1072 # la subida del 14 al 15: sin escalón, para que nada mengüe al subir
const PCT_STEP: float = 0.02
const PCT_MAX: float = 1.30

## Daño por segundo de un arma de una mano a nivel 1 (el de la Hoja de Hierro) y ventaja de las de dos.
const ONE_HAND_DPS: float = 32.8
const TWO_HAND_RATIO: float = 1.42
## Ventaja de las de dos manos en lo que suman atributos y bonos: menor, porque ya traen más bonos.
const TWO_HAND_WEIGHT: float = 1.22
## Parte del daño de la segunda arma: llevar dos rinde como una de dos manos.
const DUAL_SHARE: float = 0.35

## Presupuesto por ranura. En las armas, además de su daño.
const BUDGET: Dictionary = {
	GameEnums.EquipSlot.HEAD: 5.0, GameEnums.EquipSlot.CHEST: 6.5, GameEnums.EquipSlot.HANDS: 4.5,
	GameEnums.EquipSlot.FEET: 4.5, GameEnums.EquipSlot.BELT: 3.5, GameEnums.EquipSlot.CLOAK: 4.0,
	GameEnums.EquipSlot.AMULET: 4.5, GameEnums.EquipSlot.RING_1: 3.0, GameEnums.EquipSlot.RING_2: 3.0,
	GameEnums.EquipSlot.RELIC: 5.0, GameEnums.EquipSlot.OFF_HAND: 6.2,
}
const ONE_HAND_BONUS: float = 4.0
const TWO_HAND_BONUS: float = 7.0
## Puntos que vale el daño propio del arma, para dar tamaño a sus afijos.
const ONE_HAND_BLOW: float = 5.9
const ARMOR_WORTH: float = 0.2
## Cuánto puede apartarse un objeto del presupuesto de su ranura.
const SPREAD: float = 0.08
## Equipo con el que se empieza: conserva sus cifras, los primeros enemigos están medidos con él.
const STARTERS: Array[String] = ["iron_blade_1h", "aether_buckler", "vanguard_vest"]

## Niveles de ventaja sobre un común, según cuántos afijos salieron.
const MAGIC_LEVELS: Array[float] = [0.0, 1.0, 1.5]
const RARE_LEVELS: Array[float] = [0.0, 0.9, 1.5, 2.0, 2.2, 2.4]
## Las de la versión 2, para saber lo buena que fue cada tirada al rehacer sus piezas.
const V2_MAGIC: Array[float] = [0.0, 1.2, 1.9]
const V2_RARE: Array[float] = [0.0, 1.0, 1.9, 2.6, 2.9, 3.1]
const UNIQUE_LEVELS: float = 5.0
const EXCLUSIVE_LEVELS: float = 4.5
const ROLL_MIN: float = 0.85
## Afijo que lleva la pega de las piezas de saldo (ver BizarreMarket)
const DRAWBACK_ID: String = "bizarre_drawback"

## Crecen con g(L): puntos por unidad.
const FLAT: Dictionary = {
	"strength": 1.0, "dexterity": 1.0, "vitality": 1.0, "intelligence": 1.0,
	"white_magic": 1.0, "dark_magic": 1.0, "bizarre_tech": 1.0,
	"flat_hp": 0.07, "flat_mana": 0.05, "flat_armor": ARMOR_WORTH,
	"flat_physical_damage": 0.5, "flat_white_damage": 0.45, "flat_dark_damage": 0.45, "flat_tech_damage": 0.45,
}
const ATTRIBUTES: Array[String] = ["strength", "dexterity", "vitality", "intelligence", "white_magic", "dark_magic", "bizarre_tech"]
## Apenas crecen: [puntos por unidad, recorte sobre el catálogo, tope por bloque, redondeo].
const PCT: Dictionary = {
	"crit_chance_bonus": [30.0, 0.8, 0.08, 0.001],
	"attack_speed_bonus": [25.0, 0.55, 0.10, 0.01],
	"move_speed_bonus": [0.12, 0.6, 15.0, 1.0],
	"life_leech_bonus": [80.0, 0.5, 0.025, 0.001],
	"tech_proc_bonus": [15.0, 0.8, 0.12, 0.001],
	"cooldown_reduction_bonus": [40.0, 0.7, 0.08, 0.001],
	"res_physical": [30.0, 0.9, 0.09, 0.001], "res_white": [30.0, 0.9, 0.09, 0.001],
	"res_dark": [30.0, 0.9, 0.09, 0.001], "res_tech": [30.0, 0.9, 0.09, 0.001],
}

# Bonos base ya calculados: "id:nivel" -> StatBlock. Se comparten; quien los pida no debe tocarlos.
static var _base_cache: Dictionary = {}
# Arma de prueba con daño de sobra para medir bonos negativos sin tocar el mínimo
const _PROBE: Dictionary = {"min_damage": 1000.0, "max_damage": 1000.0, "attack_speed": 1.0}
static var _bare_hit: float = 0.0


static func growth(level: float) -> float:
	var l: float = maxf(1.0, level)
	if l <= float(KNEE):
		return pow(GROWTH, l - 1.0)
	return pow(GROWTH, float(KNEE - 1)) * (1.0 + LATE_STEP * (l - float(KNEE)))


static func pct_growth(level: int) -> float:
	return minf(PCT_MAX, 1.0 + PCT_STEP * float(maxi(1, level) - 1))


## Lo que suma una rareza de n niveles, como parte de la pieza común de ese mismo nivel.
static func extra_share(level: int, levels: float) -> float:
	return growth(float(maxi(1, level)) + levels) / growth(level) - 1.0


static func is_attack_weapon(d: ItemData) -> bool:
	return d.category == GameEnums.ItemCategory.WEAPON and d.handedness != GameEnums.WeaponHandedness.OFFHAND_ONLY and d.base_max_damage > 0.0


## Valor en puntos de un bloque del catálogo (con los porcentajes ya recortados).
static func worth(b: StatBlock) -> float:
	var total: float = 0.0
	for key: String in FLAT:
		total += float(b.get(key)) * float(FLAT[key])
	for key: String in PCT:
		total += float(b.get(key)) * float(PCT[key][0]) * float(PCT[key][1])
	return total


## Valor de un bloque ya escalado: los porcentajes pesan igual a cualquier nivel, los planos no.
static func worth_at(b: StatBlock, level: int) -> float:
	var total: float = 0.0
	for key: String in FLAT:
		total += float(b.get(key)) * float(FLAT[key])
	for key: String in PCT:
		total += float(b.get(key)) * float(PCT[key][0]) / pct_growth(level) * growth(level)
	return total


## Presupuesto total de la ranura, daño del arma incluido: de él sale el tamaño de los afijos.
static func budget(d: ItemData) -> float:
	if STARTERS.has(d.id): # más sencillos que el resto: sus afijos también
		return worth(d.raw_bonuses) + d.base_armor * ARMOR_WORTH + (ONE_HAND_BLOW if is_attack_weapon(d) else 0.0)
	if not is_attack_weapon(d):
		return float(BUDGET.get(d.equip_slot, 4.0))
	if d.handedness == GameEnums.WeaponHandedness.TWO_HAND:
		return ONE_HAND_BLOW * TWO_HAND_RATIO + TWO_HAND_BONUS
	return ONE_HAND_BLOW + ONE_HAND_BONUS


## Bloque del catálogo a cierto nivel. `keep` conserva todos los atributos (mínimo 1); sin él, lo que
## no llega a media unidad se pierde y solo queda asegurado el bono más grande.
## pct_share: lo mismo para los porcentajes, si no coincide.
static func scaled(src: StatBlock, share: float, level: int, keep: bool, pct_share: float = -1.0) -> StatBlock:
	var out := StatBlock.new()
	var g: float = growth(level) * share
	var p: float = pct_growth(level) * (share if pct_share < 0.0 else pct_share)
	var best: String = ""
	var best_units: float = 0.0
	var best_step: float = 1.0
	var empty: bool = true
	for key: String in FLAT:
		var raw: float = float(src.get(key)) * g
		if raw == 0.0:
			continue
		var v: float = roundf(raw)
		if v == 0.0 and keep:
			v = signf(raw)
		if v != 0.0:
			out.set(key, int(v) if ATTRIBUTES.has(key) else v)
			empty = false
		if absf(raw) > best_units:
			best = key
			best_units = absf(raw)
			best_step = 1.0
	for key: String in PCT:
		var row: Array = PCT[key]
		var raw: float = float(src.get(key)) * float(row[1]) * p
		if raw == 0.0:
			continue
		var v: float = clampf(snappedf(raw, float(row[3])), -float(row[2]), float(row[2]))
		if v == 0.0 and keep:
			v = signf(raw) * float(row[3])
		if v != 0.0:
			out.set(key, v)
			empty = false
		if absf(raw) / float(row[3]) > best_units:
			best = key
			best_units = absf(raw) / float(row[3])
			best_step = float(row[3])
	if empty and best != "":
		out.set(best, 1 if ATTRIBUTES.has(best) else best_step)
	return out


## Ajusta un objeto del catálogo al presupuesto de su ranura. Lo llama ItemDatabase al registrarlo.
static func normalize(d: ItemData) -> void:
	d.raw_bonuses = d.base_bonuses
	if not [GameEnums.ItemCategory.WEAPON, GameEnums.ItemCategory.ARMOR, GameEnums.ItemCategory.ACCESSORY].has(d.category):
		return
	if not STARTERS.has(d.id):
		var target: float = budget(d)
		if is_attack_weapon(d):
			var two: bool = d.handedness == GameEnums.WeaponHandedness.TWO_HAND
			target = TWO_HAND_BONUS if two else ONE_HAND_BONUS
			var dps: float = ONE_HAND_DPS * (TWO_HAND_RATIO if two else 1.0) * _style_tilt(d)
			var k: float = dps / ((d.base_min_damage + d.base_max_damage) * 0.5 * d.base_attack_speed)
			d.base_min_damage *= k
			d.base_max_damage *= k
		var have: float = worth(d.base_bonuses) + d.base_armor * ARMOR_WORTH
		if have > 0.0:
			d.stat_share = target * clampf(have / target, 1.0 - SPREAD, 1.0 + SPREAD) / have
			d.base_armor *= d.stat_share
	d.base_bonuses = base_bonuses(d, 1)


# Pequeñas diferencias entre armas de la misma clase, siempre por debajo del 10 %: rinden algo menos
# las que ya multiplican su golpe (perdigones, onda, rayo) y las rápidas, que aprovechan más los bonos.
static func _style_tilt(d: ItemData) -> float:
	var t: float = 1.02
	match d.attack_style:
		GameEnums.WeaponAttackStyle.BURST_SHOT:
			t = 0.95
		GameEnums.WeaponAttackStyle.BEAM, GameEnums.WeaponAttackStyle.NOVA_SLAM:
			t = 0.98
		GameEnums.WeaponAttackStyle.PROJECTILE:
			t = 1.0
	var usual: float = 0.88 if d.handedness == GameEnums.WeaponHandedness.TWO_HAND else 1.25
	return clampf(t - (d.base_attack_speed - usual) * 0.15, 0.92, 1.08)


static func damage_range(d: ItemData, level: int) -> Vector2:
	var g: float = growth(level)
	return Vector2(roundf(d.base_min_damage * g), roundf(d.base_max_damage * g))


static func weapon_dps(d: ItemData, level: int) -> float:
	var r: Vector2 = damage_range(d, level)
	return (r.x + r.y) * 0.5 * d.base_attack_speed


## Cuánto pesan atributos y bonos en CADA golpe de un arma de esa velocidad. Son una cifra fija por
## golpe: sin esto, las rápidas los aprovecharían más y las de dos manos menos. La Hoja de Hierro, 1.
static func bonus_weight(speed: float, two_hands_worth: bool) -> float:
	var usual: float = StatCalculator.BASE_RATE + 1.15
	return (TWO_HAND_WEIGHT if two_hands_worth else 1.0) * usual / maxf(0.5, StatCalculator.BASE_RATE + speed)


static func armor(d: ItemData, level: int) -> float:
	return roundf(d.base_armor * growth(level))


static func base_bonuses(d: ItemData, level: int) -> StatBlock:
	var key: String = "%s:%d" % [d.id, level]
	if not _base_cache.has(key):
		_base_cache[key] = scaled(d.raw_bonuses, d.stat_share, level, true)
	return _base_cache[key] as StatBlock


## Lo que suma un bloque a cada golpe de arma, con la fórmula real del personaje.
static func hit_bonus(b: StatBlock) -> float:
	if _bare_hit == 0.0:
		_bare_hit = StatCalculator.compute(1, null, null, null, _PROBE).max_damage
	return StatCalculator.compute(1, null, null, b, _PROBE).max_damage - _bare_hit


## Bonos de un afijo del catálogo en una pieza que lleva `count` afijos. roll: ROLL_MIN a 1.
static func affix_bonuses(tpl: StatBlock, d: ItemData, rarity: int, level: int, count: int, roll: float) -> StatBlock:
	return _affix_block(tpl, d, level, count, roll, _levels_of(rarity, count, MAGIC_LEVELS, RARE_LEVELS))


static func _levels_of(rarity: int, count: int, magic: Array[float], rare: Array[float]) -> float:
	if rarity == GameEnums.ItemRarity.MAGIC:
		return magic[clampi(count, 1, magic.size() - 1)]
	if rarity == GameEnums.ItemRarity.RARE:
		return rare[clampi(count, 1, rare.size() - 1)]
	return UNIQUE_LEVELS


static func _affix_block(tpl: StatBlock, d: ItemData, level: int, count: int, roll: float, levels: float) -> StatBlock:
	var size: float = budget(d) / float(maxi(1, count)) / worth(tpl) * roll
	return scaled(tpl, size * extra_share(level, levels), level, false, size * extra_share(1, levels))


## Bonos del bloque propio de un único (o de un exclusivo del Mercado bizarro).
static func special_bonuses(tpl: StatBlock, d: ItemData, level: int, levels: float) -> StatBlock:
	var size: float = budget(d) / worth(tpl)
	return scaled(tpl, size * extra_share(level, levels), level, true, size * extra_share(1, levels))


## Proporciones de un bono según su id, en esa base; null si no existe.
static func template_of(id: String, d: ItemData) -> StatBlock:
	if id == "unique_affix":
		return ItemDatabase.unique_template_for(d.id).get("bonuses") as StatBlock
	if id == "bizarre_" + d.id and ItemCatalogExtra.EXCLUSIVE_SPECS.has(d.id):
		return StatBlock.from_dict(ItemCatalogExtra.EXCLUSIVE_SPECS[d.id]["bonuses"] as Dictionary)
	var known: AffixData = AffixDatabase.by_id(id)
	return known.bonuses if known != null else null


## ¿Pudo existir ese bono con las fórmulas de antes? Con las más generosas que hubo (tirada máxima,
## +14 % por nivel y x1,5 a dos manos) y sus topes.
static func old_fits(bonuses: Dictionary, id: String, d: ItemData, level: int) -> bool:
	var tpl: StatBlock = template_of(id, d)
	if tpl == null:
		return id == DRAWBACK_ID
	var caps: Dictionary = {"move_speed_bonus": 34.0, "attack_speed_bonus": 0.40}
	for key: Variant in bonuses:
		if not key is String or not (FLAT.has(key) or PCT.has(key)):
			return false
		var full: float = absf(float(tpl.get(key)))
		var most: float = full * 1.875 * (1.0 + 0.14 * float(level + 1)) + 1.0 if FLAT.has(key) else maxf(full, float(caps.get(key, 0.28)))
		if full == 0.0 or absf(float(bonuses[key])) > most + 0.002:
			return false
	return true


## Versión de la escala de una pieza guardada: 1 sin marca, 0 si la marca no es de fiar.
static func version_of(d: Dictionary) -> int:
	if not d.has("v"):
		return 1
	var v: Variant = d["v"]
	if not (v is int or v is float) or not is_finite(float(v)):
		return 0
	return int(v) if int(v) >= 2 and int(v) <= VERSION else 0


## Pone una pieza guardada en la escala actual. Una marca desconocida se trata como la 2: los bonos
## se rehacen desde el catálogo y nunca pasan de su tope.
static func upgrade(it: ItemInstance, from: int) -> void:
	if from == 1:
		rescale_legacy(it)
	elif from != VERSION:
		_rescale_v2(it)


# De la 2 a la 3 solo cambia lo que valen los afijos de mágicos y raros. Únicos, exclusivos y pegas,
# tal cual.
static func _rescale_v2(it: ItemInstance) -> void:
	if not it.is_equippable() or not it.rarity in [GameEnums.ItemRarity.MAGIC, GameEnums.ItemRarity.RARE]:
		return
	var count: int = 0
	for a: AffixData in it.affixes:
		count += int(a.id != DRAWBACK_ID)
	for a: AffixData in it.affixes:
		var known: AffixData = AffixDatabase.by_id(a.id)
		if a.id == DRAWBACK_ID or known == null:
			continue
		var top: StatBlock = _affix_block(known.bonuses, it.base_data, it.item_level, count, 1.0, _levels_of(it.rarity, count, V2_MAGIC, V2_RARE))
		var most: float = worth_at(top, it.item_level)
		var roll: float = clampf(worth_at(a.bonuses, it.item_level) / most, ROLL_MIN, 1.0) if most > 0.0 else 1.0
		a.bonuses = affix_bonuses(known.bonuses, it.base_data, it.rarity, it.item_level, count, roll if is_finite(roll) else ROLL_MIN)
		a.summary_text = ", ".join(PackedStringArray(a.bonuses.get_summary_lines()))


## ¿Cabe ese bono en lo que daba la versión 2?
static func v2_fits(bonuses: Dictionary, id: String, d: ItemData, rarity: int, level: int, count: int) -> bool:
	var known: AffixData = AffixDatabase.by_id(id)
	if known == null: # únicos, exclusivos y pegas no cambiaron: se miden con la regla de ahora
		return true
	var top: Dictionary = _affix_block(known.bonuses, d, level, count, 1.0, _levels_of(rarity, count, V2_MAGIC, V2_RARE)).to_dict()
	return bonuses.keys().all(func(key: Variant) -> bool:
		return key is String and top.has(key) and float(bonuses[key]) <= maxf(0.0, float(top[key])) + 0.0011 and float(bonuses[key]) >= minf(0.0, float(top[key])) - 0.0011)


## Pieza guardada con la escala 1: conserva objeto, nivel, rareza, afijos y lo buena que fue
## cada tirada; las cifras se rehacen. La pega de las piezas de saldo no cambia.
static func rescale_legacy(it: ItemInstance) -> void:
	if not it.is_equippable():
		return
	var count: int = 0
	for a: AffixData in it.affixes:
		count += int(a.id != DRAWBACK_ID)
	var kept: Array[AffixData] = []
	for a: AffixData in it.affixes:
		if a.id == DRAWBACK_ID:
			kept.append(a)
			continue
		var tpl: StatBlock = template_of(a.id, it.base_data)
		if tpl == null: # un bono que ya no existe no puede traer cifras de otra escala
			continue
		if a.id == "unique_affix":
			a.bonuses = special_bonuses(tpl, it.base_data, it.item_level, UNIQUE_LEVELS)
		elif a.id == "bizarre_" + it.base_data.id:
			a.bonuses = special_bonuses(tpl, it.base_data, it.item_level, EXCLUSIVE_LEVELS)
		else:
			a.bonuses = affix_bonuses(tpl, it.base_data, it.rarity, it.item_level, count, _old_roll(a.bonuses, tpl, it.item_level))
		a.summary_text = ", ".join(PackedStringArray(a.bonuses.get_summary_lines()))
		kept.append(a)
	it.affixes = kept


# La escala anterior tiraba de 0,85 a 1,25 sobre 0,60 + 0,11 por nivel.
static func _old_roll(old: StatBlock, tpl: StatBlock, level: int) -> float:
	var sum: float = 0.0
	var n: int = 0
	for key: String in FLAT:
		var full: float = float(tpl.get(key)) * (0.60 + 0.11 * float(maxi(1, level) - 1))
		if full > 0.0:
			sum += float(old.get(key)) / full
			n += 1
	var t: float = clampf((sum / float(n) - 0.85) / 0.40, 0.0, 1.0) if n > 0 else 0.5
	return lerpf(ROLL_MIN, 1.0, t if is_finite(t) else 0.0)
