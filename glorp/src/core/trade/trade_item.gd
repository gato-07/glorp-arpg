class_name TradeItem
extends RefCounted
## Objeto que viaja en un trato. De lo que llega de fuera no se cree nada: se comprueba contra el
## catálogo y se reconstruye. El resultado es canónico (mismos campos, mismo orden), así los dos
## jugadores y el árbitro calculan el mismo resumen.

const MAX_LEVEL: int = 200
const NAME_MAX: int = 48
const EFFECT_MAX: int = 160
const MAX_AFFIXES: int = 5
const SHARD_ID: String = "glorp_shard"
const DRAWBACK_ID: String = ItemScaling.DRAWBACK_ID


## "" si se puede ofrecer; si no, el motivo.
static func why_not(item: ItemInstance) -> String:
	if item == null or item.base_data == null:
		return "Ahí no hay nada que ofrecer"
	if item.is_quest():
		return "Los objetos de encargo no se comercian"
	if item.base_data.id == SHARD_ID:
		return "Esas Esquirlas no se comercian: usa las de tu bolsa"
	return "" if not of(item, item.quantity).is_empty() else "Esta pieza no se puede comerciar"


## Forma canónica de `qty` unidades de una pieza propia; {} si no se puede comerciar.
static func of(item: ItemInstance, qty: int) -> Dictionary:
	if item == null or item.base_data == null:
		return {}
	var d: Dictionary = item.to_dict()
	d["qty"] = qty
	return clean(d)


static func build(d: Dictionary) -> ItemInstance:
	return ItemInstance.from_dict(d)


## Lista entera de una oferta, o null si algo no encaja.
static func clean_list(raw: Variant, limit: int) -> Variant:
	if not raw is Array or (raw as Array).size() > limit:
		return null
	var out: Array = []
	for r: Variant in raw as Array:
		var d: Dictionary = clean(r)
		if d.is_empty():
			return null
		out.append(d)
	return out


## Devuelve {} ante cualquier cosa que el juego no haya podido generar.
static func clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var d: Dictionary = raw
	if not d.get("id") is String:
		return {}
	var base: ItemData = ItemDatabase.get_item_data(d["id"] as String)
	if base == null or base.quest or base.id == SHARD_ID:
		return {}
	var rarity: int = _whole(d.get("rarity"), 0, GameEnums.ItemRarity.size() - 1)
	var level: int = _whole(d.get("level"), 1, MAX_LEVEL)
	var qty: int = _whole(d.get("qty"), 1, maxi(1, base.max_stack))
	if rarity < 0 or level < 0 or qty < 0 or not d.get("affixes") is Array:
		return {}
	# Pieza de la escala anterior (un trato pendiente de otra versión): se rehace antes de medirla.
	var version: int = ItemScaling.version_of(d)
	if version == 0:
		return {}
	if version != ItemScaling.VERSION:
		var old: Array = d["affixes"]
		if old.size() > MAX_AFFIXES + 1 or not old.all(_is_affix.bind(base, level, rarity, version, old)):
			return {}
		d = ItemInstance.from_dict({"id": base.id, "name": Net.clean_text(d.get("name"), NAME_MAX), "rarity": rarity, "level": level, "qty": qty,
			"unique": Net.clean_text(d.get("unique"), EFFECT_MAX), "look": maxi(0, _whole(d.get("look"), 0, 0x7FFFFFFF)), "affixes": d["affixes"]}.merged({"v": version} if version > 1 else {})).to_dict()
	var raw_affixes: Array = d["affixes"]
	var gear: bool = base.category in [GameEnums.ItemCategory.WEAPON, GameEnums.ItemCategory.ARMOR, GameEnums.ItemCategory.ACCESSORY]
	# La pega de una pieza de saldo va aparte: no ocupa sitio de bono.
	var extra: int = 1 if rarity == GameEnums.ItemRarity.RARE else 0
	if raw_affixes.size() > (_affix_limit(rarity) + extra if gear else 0):
		return {}
	var tpl: Dictionary = ItemDatabase.unique_template_for(base.id) if rarity == GameEnums.ItemRarity.UNIQUE else {}
	var count: int = raw_affixes.filter(func(r: Variant) -> bool: return not (r is Dictionary and (r as Dictionary).get("id") is String and r["id"] == DRAWBACK_ID)).size()
	var affixes: Array = []
	var used: Dictionary = {}
	for r: Variant in raw_affixes:
		var a: Dictionary = _clean_affix(r, base, rarity, level, tpl, count)
		if a.is_empty() or used.has(a["id"]):
			return {}
		used[a["id"]] = true
		affixes.append(a)
	if affixes.size() - int(used.has(DRAWBACK_ID)) > _affix_limit(rarity):
		return {}
	var shown: String = Net.clean_text(d.get("name"), NAME_MAX)
	return {
		"id": base.id, "name": shown if gear and shown != "" else base.display_name, "rarity": rarity, "level": level, "qty": qty,
		"unique": Net.clean_text(d.get("unique"), EFFECT_MAX) if rarity == GameEnums.ItemRarity.UNIQUE else "",
		"look": maxi(0, _whole(d.get("look"), 0, 0x7FFFFFFF)), "affixes": affixes,
		"v": ItemScaling.VERSION,
	}


# Bono de la escala anterior: números finitos y dentro de lo que daba el juego entonces.
static func _is_affix(raw: Variant, base: ItemData, level: int, rarity: int, version: int, all: Array) -> bool:
	if not raw is Dictionary or not (raw as Dictionary).get("id") is String or not (raw as Dictionary).get("bonuses") is Dictionary:
		return false
	if not (raw["bonuses"] as Dictionary).values().all(func(v: Variant) -> bool: return (v is int or v is float) and is_finite(float(v))):
		return false
	if version == 1:
		return ItemScaling.old_fits(raw["bonuses"], raw["id"], base, level)
	var count: int = all.filter(func(r: Variant) -> bool: return not (r is Dictionary and (r as Dictionary).get("id") is String and r["id"] == DRAWBACK_ID)).size()
	return ItemScaling.v2_fits(raw["bonuses"], raw["id"], base, rarity, level, count)


static func _affix_limit(rarity: int) -> int:
	match rarity:
		GameEnums.ItemRarity.COMMON:
			return 0
		GameEnums.ItemRarity.MAGIC:
			return 2
	return MAX_AFFIXES


# Entero dentro del rango, o -1. El JSON del guardado devuelve los enteros como decimales.
static func _whole(v: Variant, lo: int, hi: int) -> int:
	if v is int:
		return int(v) if int(v) >= lo and int(v) <= hi else -1
	if v is float and is_finite(v as float) and v >= float(lo) and v <= float(hi) and floorf(v) == v:
		return int(v)
	return -1


# Nombre, escuela y resumen salen del catálogo; de fuera solo se aceptan los números, y ninguno por
# encima de lo que podría tocar a ese nivel, con esa rareza y ese número de afijos.
static func _clean_affix(raw: Variant, base: ItemData, rarity: int, level: int, tpl: Dictionary, count: int) -> Dictionary:
	if not raw is Dictionary or not (raw as Dictionary).get("id") is String or not (raw as Dictionary).get("bonuses") is Dictionary:
		return {}
	var id: String = (raw as Dictionary)["id"]
	var known: AffixData = null
	var limit: StatBlock = null
	if id == DRAWBACK_ID:
		return _clean_drawback(raw as Dictionary) if rarity == GameEnums.ItemRarity.RARE else {}
	if id == "bizarre_" + base.id:
		if rarity != GameEnums.ItemRarity.UNIQUE or not BizarreMarket.EXCLUSIVE_SPECS.has(base.id):
			return {}
		known = BizarreMarket.create_exclusive_item(base.id, level).affixes[0]
		limit = known.bonuses
	elif id == "unique_affix":
		if tpl.is_empty():
			return {}
		known = LootGenerator._make_unique_affix(tpl, level, base)
		limit = known.bonuses
	else:
		known = AffixDatabase.by_id(id)
		if known == null or rarity == GameEnums.ItemRarity.COMMON:
			return {}
		limit = ItemScaling.affix_bonuses(known.bonuses, base, rarity, level, count, 1.0)
	var top: Dictionary = limit.to_dict()
	var given: Dictionary = (raw as Dictionary)["bonuses"]
	if given.size() > top.size():
		return {}
	var kept: Dictionary = {}
	for key: Variant in given:
		var v: Variant = given[key]
		if not key is String or not top.has(key) or not (v is int or v is float) or not is_finite(float(v)):
			return {}
		var most: float = float(top[key])
		if float(v) < minf(0.0, most) - 0.0011 or float(v) > maxf(0.0, most) + 0.0011:
			return {}
		# El JSON del guardado baila el último decimal; así el resumen no depende de eso.
		kept[key] = snappedf(v, 0.0001) if v is float else v
	var bonuses: StatBlock = StatBlock.from_dict(kept)
	return {
		"id": id, "name": known.display_name, "prefix": known.is_prefix, "school": known.school,
		"text": ", ".join(PackedStringArray(bonuses.get_summary_lines())), "bonuses": bonuses.to_dict(),
	}


# Una pega viaja entera o no viaja: rebajarla sería regalar la pieza buena.
static func _clean_drawback(raw: Dictionary) -> Dictionary:
	var given: Dictionary = raw["bonuses"]
	for d: Dictionary in BizarreMarket.CURSED_DRAWBACKS:
		var real: StatBlock = StatBlock.from_dict(d["bonuses"] as Dictionary)
		var want: Dictionary = real.to_dict()
		if given.size() == want.size() and given.keys().all(func(k: Variant) -> bool:
			return want.has(k) and (given[k] is float or given[k] is int) and is_equal_approx(float(given[k]), float(want[k]))):
			return {
				"id": DRAWBACK_ID, "name": str(d["name"]), "prefix": false, "school": GameEnums.DamageType.DARK_MAGIC,
				"text": ", ".join(PackedStringArray(real.get_summary_lines())), "bonuses": real.to_dict(),
			}
	return {}
