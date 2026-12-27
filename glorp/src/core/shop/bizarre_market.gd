class_name BizarreMarket
extends RefCounted
## Trastienda del mercader: ofertas exclusivas por expedición que se desbloquean tras derrotar
## al primer jefe. Incluye objetos exclusivos, caja sorpresa (tipo Diablo 2), pacto sin Esquirlas,
## reforja de raros y oferta casi gratis con pega explícita.

enum Kind {
	EXCLUSIVE,
	MYSTERY_BOX,
	PACT,
	REFORGE,
	CURSED_BARGAIN,
}

const PACT_BUFF_ID: String = "bizarre_pact_hp"
const PACT_HP_RATIO: float = 0.25
const PACT_DURATION: float = 180.0

# Bonos exclusivos escalados con LootGenerator.unique_scale(level), siempre comparables a un raro
# bueno o a un único sólido y nunca por encima del mejor único de su nivel.
const EXCLUSIVE_SPECS: Dictionary = {
	"stapler_1h": {
		"text": "Cierra cada impacto con doble grapa reglamentaria.",
		"bonuses": {"bizarre_tech": 4, "dexterity": 2, "flat_tech_damage": 9.0, "attack_speed_bonus": 0.14, "tech_proc_bonus": 0.12},
	},
	"mop_staff_2h": {
		"text": "Limpia la sala y cobra horas extra al abismo.",
		"bonuses": {"dark_magic": 5, "vitality": 3, "flat_dark_damage": 11.0, "life_leech_bonus": 0.06, "flat_hp": 35.0},
	},
	"remote_offhand": {
		"text": "Si un botón falla, dale dos golpes contra la palma.",
		"bonuses": {"intelligence": 5, "bizarre_tech": 3, "flat_mana": 34.0, "cooldown_reduction_bonus": 0.12, "flat_white_damage": 7.0},
	},
	"traffic_cone_helm": {
		"text": "Señaliza una zona de peligro: tú.",
		"bonuses": {"vitality": 4, "strength": 2, "flat_hp": 45.0, "flat_armor": 18.0, "res_physical": 0.08, "res_tech": 0.08},
	},
	"bubble_wrap_vest": {
		"text": "Amortigua desastres con un chasquido muy digno.",
		"bonuses": {"vitality": 4, "white_magic": 4, "flat_hp": 48.0, "flat_armor": 16.0, "res_dark": 0.09, "res_physical": 0.07},
	},
	"barcode_ring": {
		"text": "Todo golpe pasa por caja sin esperar turno.",
		"bonuses": {"dexterity": 5, "crit_chance_bonus": 0.11, "attack_speed_bonus": 0.10, "move_speed_bonus": 12.0},
	},
	"rubber_duck_relic": {
		"text": "Escucha en silencio y juzga con ojos de goma.",
		"bonuses": {"intelligence": 4, "white_magic": 3, "dark_magic": 3, "bizarre_tech": 3, "cooldown_reduction_bonus": 0.10, "res_dark": 0.08, "res_tech": 0.08},
	},
}

const EXCLUSIVE_GEAR_IDS: Array[String] = [
	"stapler_1h", "mop_staff_2h", "remote_offhand", "traffic_cone_helm",
	"bubble_wrap_vest", "barcode_ring", "rubber_duck_relic",
]

const EXCLUSIVE_CONSUMABLE_IDS: Array[String] = [
	"bizarre_warranty_scroll", "bizarre_glorp_cola", "bizarre_tax_bomb",
]

# Pegas reales para la oferta «casi gratis»: siempre visibles antes de pagar y en la propia pieza.
const CURSED_DRAWBACKS: Array[Dictionary] = [
	{
		"name": "de Saldo Frágil",
		"summary": "Resta -35 Vida máxima mientras la lleves equipada.",
		"bonuses": {"flat_hp": -35.0},
	},
	{
		"name": "con Grieta Legal",
		"summary": "Resta -16 Armadura y -18 Maná mientras la lleves equipada.",
		"bonuses": {"flat_armor": -16.0, "flat_mana": -18.0},
	},
	{
		"name": "de Garantía Vencida",
		"summary": "Resta -25 Vida y -12 Armadura mientras la lleves equipada.",
		"bonuses": {"flat_hp": -25.0, "flat_armor": -12.0},
	},
]


class Offer:
	extends RefCounted

	var kind: int = Kind.EXCLUSIVE
	var title: String = ""
	var tag: String = ""
	var condition_text: String = ""
	var warning_text: String = ""
	var price: int = 0
	var sold: bool = false
	var item: ItemInstance = null
	var box_base_id: String = ""
	var box_slot: int = GameEnums.EquipSlot.MAIN_HAND
	var box_seed: int = 0
	var pact_mode: String = ""
	var pact_hp_ratio: float = PACT_HP_RATIO
	var pact_duration: float = PACT_DURATION
	var cursed_summary: String = ""


var offers: Array[Offer] = []

var _seed: int = 0
var _stock_expedition: int = -1


static func is_unlocked() -> bool:
	return GameState != null and not GameState.defeated_bosses.is_empty()


func reset(seed_value: int) -> void:
	_seed = seed_value
	_stock_expedition = -1
	offers.clear()


func to_dict() -> Dictionary:
	var list: Array = []
	for o: Offer in offers:
		var entry: Dictionary = {
			"kind": o.kind,
			"title": o.title,
			"tag": o.tag,
			"condition": o.condition_text,
			"warning": o.warning_text,
			"price": o.price,
			"sold": o.sold,
			"box_base_id": o.box_base_id,
			"box_slot": o.box_slot,
			"box_seed": o.box_seed,
			"pact_mode": o.pact_mode,
			"pact_hp_ratio": o.pact_hp_ratio,
			"pact_duration": o.pact_duration,
			"cursed_summary": o.cursed_summary,
		}
		if o.item != null:
			entry["item"] = o.item.to_dict()
		list.append(entry)
	return {
		"seed": _seed,
		"stock_expedition": _stock_expedition,
		"offers": list,
	}


func load_dict(d: Dictionary) -> void:
	reset(_int_of(d, "seed", 0))
	_stock_expedition = _int_of(d, "stock_expedition", -1)
	var raw_offers: Variant = d.get("offers", [])
	if not (raw_offers is Array):
		return
	for raw: Variant in (raw_offers as Array):
		if not (raw is Dictionary):
			continue
		var od: Dictionary = raw as Dictionary
		var o := Offer.new()
		o.kind = clampi(_int_of(od, "kind", Kind.EXCLUSIVE), Kind.EXCLUSIVE, Kind.CURSED_BARGAIN)
		o.title = str(od.get("title", ""))
		o.tag = str(od.get("tag", ""))
		o.condition_text = str(od.get("condition", ""))
		o.warning_text = str(od.get("warning", ""))
		o.price = maxi(0, _int_of(od, "price", 0))
		o.sold = bool(od.get("sold", false))
		o.box_base_id = str(od.get("box_base_id", ""))
		o.box_slot = _int_of(od, "box_slot", GameEnums.EquipSlot.MAIN_HAND)
		o.box_seed = _int_of(od, "box_seed", 0)
		o.pact_mode = str(od.get("pact_mode", ""))
		o.pact_hp_ratio = clampf(_float_of(od, "pact_hp_ratio", PACT_HP_RATIO), 0.05, 0.50)
		o.pact_duration = clampf(_float_of(od, "pact_duration", PACT_DURATION), 30.0, 600.0)
		o.cursed_summary = str(od.get("cursed_summary", ""))
		if od.get("item") is Dictionary:
			o.item = ItemInstance.from_dict(od["item"] as Dictionary)
		# Descarta ofertas rotas si necesitan un objeto o base que ya no existe.
		if (o.kind == Kind.EXCLUSIVE or o.kind == Kind.PACT or o.kind == Kind.CURSED_BARGAIN) and o.item == null:
			continue
		if o.kind == Kind.MYSTERY_BOX and ItemDatabase.get_item_data(o.box_base_id) == null:
			continue
		offers.append(o)


## Cambia únicamente al iniciar una nueva expedición; recargar no renueva.
func refresh_if_needed() -> bool:
	if _stock_expedition == GameState.expedition and not offers.is_empty():
		return false
	_stock_expedition = GameState.expedition
	_roll_offers()
	if GameState.is_inside_tree():
		EventBus.merchant_stock_changed.emit()
	return true


func get_offers() -> Array[Offer]:
	refresh_if_needed()
	return offers


static func create_exclusive_item(id: String, item_level: int, quantity: int = 1) -> ItemInstance:
	var data: ItemData = ItemDatabase.get_item_data(id)
	if data == null:
		return null
	var inst := ItemInstance.new()
	inst.base_data = data
	inst.display_name = data.display_name
	inst.item_level = maxi(1, item_level)
	if data.category == GameEnums.ItemCategory.CONSUMABLE:
		inst.rarity = GameEnums.ItemRarity.RARE
		inst.quantity = clampi(quantity, 1, maxi(1, data.max_stack))
		return inst
	inst.rarity = GameEnums.ItemRarity.UNIQUE
	inst.quantity = 1
	var spec: Dictionary = EXCLUSIVE_SPECS.get(id, {}) as Dictionary
	if not spec.is_empty():
		inst.unique_effect_text = str(spec.get("text", ""))
		var raw_bonuses: StatBlock = StatBlock.from_dict(spec.get("bonuses", {}) as Dictionary)
		var mult: float = LootGenerator.unique_scale(inst.item_level)
		if data.handedness == GameEnums.WeaponHandedness.TWO_HAND:
			mult *= 1.15
		var scaled: StatBlock = AffixDatabase.scale_block(raw_bonuses, mult)
		var affix := AffixData.new()
		affix.id = "bizarre_" + id
		affix.display_name = data.display_name
		affix.is_prefix = true
		var school: int = LootGenerator._school_for_tree(data.affinity_tree)
		affix.school = school if school >= 0 else GameEnums.DamageType.BIZARRE_TECH
		affix.bonuses = scaled
		affix.summary_text = ", ".join(PackedStringArray(scaled.get_summary_lines()))
		inst.affixes.append(affix)
	return inst


static func is_rare_candidate(inv_slot: int) -> bool:
	var it: ItemInstance = GameState.inventory.get_item(inv_slot)
	if it == null or it.base_data == null:
		return false
	if int(GameState.reserved.get(it.uid, 0)) > 0:
		return false
	return it.is_equippable() and not it.is_quest() and it.rarity == GameEnums.ItemRarity.RARE


static func get_rare_inventory_slots() -> Array[int]:
	var out: Array[int] = []
	for i: int in range(Inventory.CAPACITY):
		if is_rare_candidate(i):
			out.append(i)
	return out


func buy(index: int, target_inv_slot: int = -1) -> Dictionary:
	if not is_unlocked():
		return {"ok": false, "locked": true, "poor": false, "message": "Derrota a tu primer jefe para abrir el Mercado bizarro"}
	if index < 0 or index >= offers.size():
		return {"ok": false, "locked": false, "poor": false, "message": "Esa oferta ya no existe"}
	var offer: Offer = offers[index]
	if offer.sold:
		return {"ok": false, "locked": false, "poor": false, "message": "Agotado hasta la próxima expedición"}

	match offer.kind:
		Kind.EXCLUSIVE, Kind.CURSED_BARGAIN:
			return _buy_item_offer(offer)
		Kind.MYSTERY_BOX:
			return _buy_mystery_box(offer)
		Kind.PACT:
			return _buy_pact(offer, target_inv_slot)
		Kind.REFORGE:
			return _buy_reforge(offer, target_inv_slot)
	return {"ok": false, "locked": false, "poor": false, "message": "Oferta desconocida"}


func _buy_item_offer(offer: Offer) -> Dictionary:
	if offer.item == null:
		return {"ok": false, "locked": false, "poor": false, "message": "Oferta vacía"}
	if GameState.shards < offer.price:
		return {"ok": false, "locked": false, "poor": true, "message": "Te faltan %d Esquirlas" % (offer.price - GameState.shards)}
	var given: ItemInstance = offer.item.duplicate_with_quantity(offer.item.quantity)
	if not GameState.add_item_to_inventory(given):
		return {"ok": false, "locked": false, "poor": false, "message": "Inventario lleno"}
	GameState.spend_shards(offer.price)
	offer.sold = true
	if GameState.is_inside_tree():
		EventBus.merchant_stock_changed.emit()
	return {"ok": true, "locked": false, "poor": false, "item": given, "price": offer.price, "message": "Compraste %s" % given.display_name}


func _buy_mystery_box(offer: Offer) -> Dictionary:
	if GameState.shards < offer.price:
		return {"ok": false, "locked": false, "poor": true, "message": "Te faltan %d Esquirlas" % (offer.price - GameState.shards)}
	if GameState.inventory.find_free_slot() == -1:
		return {"ok": false, "locked": false, "poor": false, "message": "Inventario lleno"}
	var base: ItemData = ItemDatabase.get_item_data(offer.box_base_id)
	if base == null:
		return {"ok": false, "locked": false, "poor": false, "message": "Caja dañada"}

	var rng := RandomNumberGenerator.new()
	rng.seed = hash([offer.box_seed, _stock_expedition, "mystery_roll"])
	var roll: float = rng.randf()
	var rarity: int = GameEnums.ItemRarity.MAGIC
	if roll < 0.12:
		rarity = GameEnums.ItemRarity.UNIQUE
	elif roll < 0.52:
		rarity = GameEnums.ItemRarity.RARE

	var tree_points: Dictionary = GameState.skill_tree.get_all_tree_points() if GameState.skill_tree != null else {}
	var preferred_school: int = LootGenerator._dominant_school(tree_points)
	var inst := ItemInstance.new()
	inst.base_data = base
	inst.display_name = base.display_name
	inst.rarity = rarity
	inst.item_level = maxi(1, GameState.level)
	inst.quantity = 1
	inst.visual_seed = int(rng.randi() & 0x7FFFFFFF)
	LootGenerator._apply_affixes(inst, rng, preferred_school)

	if not GameState.add_item_to_inventory(inst):
		return {"ok": false, "locked": false, "poor": false, "message": "Inventario lleno"}
	GameState.spend_shards(offer.price)
	offer.sold = true
	if GameState.is_inside_tree():
		EventBus.merchant_stock_changed.emit()
	return {
		"ok": true,
		"locked": false,
		"poor": false,
		"item": inst,
		"price": offer.price,
		"message": "¡Caja abierta! %s (%s)" % [inst.display_name, GameEnums.rarity_name(inst.rarity)],
	}


func _buy_pact(offer: Offer, target_inv_slot: int) -> Dictionary:
	if offer.item == null:
		return {"ok": false, "locked": false, "poor": false, "message": "Pacto vacío"}
	if offer.pact_mode == "hp":
		var given: ItemInstance = offer.item.duplicate_with_quantity(offer.item.quantity)
		if not GameState.add_item_to_inventory(given):
			return {"ok": false, "locked": false, "poor": false, "message": "Inventario lleno"}
		var hp_loss: int = maxi(10, int(round(GameState.computed_stats.max_hp * offer.pact_hp_ratio)))
		var penalty := StatBlock.new()
		penalty.flat_hp = -float(hp_loss)
		GameState.buffs.add(PACT_BUFF_ID, penalty, offer.pact_duration, "Pacto de Bibb", "skull_candle")
		offer.sold = true
		if GameState.is_inside_tree():
			EventBus.merchant_stock_changed.emit()
		return {
			"ok": true,
			"locked": false,
			"poor": false,
			"item": given,
			"hp_loss": hp_loss,
			"message": "Pacto firmado (-%d Vida máx. %d s): %s" % [hp_loss, int(offer.pact_duration), given.display_name],
		}

	if not is_rare_candidate(target_inv_slot):
		return {"ok": false, "locked": false, "poor": false, "message": "Elige un objeto Raro de tu mochila para el trueque"}
	var given: ItemInstance = offer.item.duplicate_with_quantity(offer.item.quantity)
	GameState.inventory.set_item(target_inv_slot, given)
	offer.sold = true
	if GameState.is_inside_tree():
		EventBus.inventory_changed.emit()
		EventBus.merchant_stock_changed.emit()
	return {
		"ok": true,
		"locked": false,
		"poor": false,
		"item": given,
		"message": "Trueque cerrado: recibes %s" % given.display_name,
	}


func _buy_reforge(offer: Offer, target_inv_slot: int) -> Dictionary:
	if GameState.shards < offer.price:
		return {"ok": false, "locked": false, "poor": true, "message": "Te faltan %d Esquirlas" % (offer.price - GameState.shards)}
	if not is_rare_candidate(target_inv_slot):
		return {"ok": false, "locked": false, "poor": false, "message": "Elige un objeto Raro de tu mochila para reforjar"}
	var target: ItemInstance = GameState.inventory.get_item(target_inv_slot)
	var old_sig: String = _affix_signature(target)
	var tree_points: Dictionary = GameState.skill_tree.get_all_tree_points() if GameState.skill_tree != null else {}
	var preferred_school: int = LootGenerator._dominant_school(tree_points)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, _stock_expedition, target.uid, old_sig, "reforge"])
	for _try: int in range(6):
		LootGenerator._apply_affixes(target, rng, preferred_school)
		if _affix_signature(target) != old_sig:
			break
	target.visual_seed = int(rng.randi() & 0x7FFFFFFF)
	GameState.spend_shards(offer.price)
	offer.sold = true
	if GameState.is_inside_tree():
		EventBus.inventory_changed.emit()
		EventBus.merchant_stock_changed.emit()
	return {
		"ok": true,
		"locked": false,
		"poor": false,
		"item": target,
		"price": offer.price,
		"message": "Reforjado: %s" % target.display_name,
	}


static func _affix_signature(item: ItemInstance) -> String:
	var parts: PackedStringArray = []
	for a: AffixData in item.affixes:
		parts.append("%s:%s" % [a.id, a.summary_text])
	return "|".join(parts)


func _roll_offers() -> void:
	offers.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, _stock_expedition, "bizarre_market_v1"])
	var lvl: int = maxi(1, GameState.level)
	var tree_points: Dictionary = GameState.skill_tree.get_all_tree_points() if GameState.skill_tree != null else {}
	var preferred_school: int = LootGenerator._dominant_school(tree_points)

	# 1) Exclusivo del mercado (pieza exclusiva de equipo: exige ahorrar ~1.5-2.5 zonas).
	var gear_pool: Array[ItemData] = []
	for gid: String in EXCLUSIVE_GEAR_IDS:
		var d: ItemData = ItemDatabase.get_item_data(gid)
		if d != null:
			gear_pool.append(d)
	var excl_data: ItemData = LootGenerator._pick_weighted_item(gear_pool, rng, tree_points)
	var excl_id: String = excl_data.id if excl_data != null else EXCLUSIVE_GEAR_IDS[0]
	var excl_item: ItemInstance = create_exclusive_item(excl_id, lvl, 1)
	if excl_item != null:
		var o1 := Offer.new()
		o1.kind = Kind.EXCLUSIVE
		o1.item = excl_item
		o1.title = excl_item.display_name
		o1.tag = "Exclusivo · %s" % GameEnums.slot_name(excl_item.base_data.equip_slot)
		o1.price = clampi(int(round(165.0 * (1.0 + 0.04 * float(lvl - 1)))), 160, 290)
		o1.condition_text = "Objeto exclusivo del Mercado bizarro. No aparece en cofres ni enemigos."
		offers.append(o1)

	# 2) Caja sorpresa por tipo de ranura (apuesta tipo Diablo 2: ves la base, no la rareza).
	var normal_pool: Array[ItemData] = ItemDatabase.get_equippable_pool()
	var box_base: ItemData = LootGenerator._pick_weighted_item(normal_pool, rng, tree_points)
	if box_base != null:
		var o2 := Offer.new()
		o2.kind = Kind.MYSTERY_BOX
		o2.box_base_id = box_base.id
		o2.box_slot = box_base.equip_slot
		o2.box_seed = int(rng.randi() & 0x7FFFFFFF)
		o2.title = "Caja sellada: %s" % box_base.display_name
		o2.tag = "Caja sorpresa · %s" % GameEnums.slot_name(box_base.equip_slot)
		o2.price = clampi(int(round(95.0 * (1.0 + 0.035 * float(lvl - 1)))), 95, 165)
		o2.condition_text = "Ves la base (%s, ranura %s), pero no la rareza ni sus afijos.\nProbabilidades: 48%% Mágico · 40%% Raro · 12%% Único." % [
			box_base.display_name, GameEnums.slot_name(box_base.equip_slot)]
		offers.append(o2)

	# 3) Pacto (sin Esquirlas: vida máxima temporal o trueque de 1 Raro de tu mochila).
	var pact_hp: bool = rng.randf() < 0.5
	var o3 := Offer.new()
	o3.kind = Kind.PACT
	o3.price = 0
	if pact_hp:
		o3.pact_mode = "hp"
		o3.pact_hp_ratio = PACT_HP_RATIO
		o3.pact_duration = PACT_DURATION
		var cons_id: String = EXCLUSIVE_CONSUMABLE_IDS[rng.randi_range(0, EXCLUSIVE_CONSUMABLE_IDS.size() - 1)]
		var qty: int = 3 if cons_id == "bizarre_tax_bomb" else 2
		o3.item = create_exclusive_item(cons_id, lvl, qty)
		o3.title = "%s ×%d" % [o3.item.display_name, qty]
		o3.tag = "Pacto de sangre · Sin Esquirlas"
		o3.condition_text = "Pagas sin Esquirlas: recibes %d unidades exclusivas del Mercado bizarro." % qty
		o3.warning_text = "Condición: pierdes un 25 % de Vida máxima durante 3 min (180 s)."
	else:
		o3.pact_mode = "item"
		var alt_gear: Array[ItemData] = gear_pool.filter(func(d: ItemData) -> bool: return d.id != excl_id)
		var pact_pick: ItemData = LootGenerator._pick_weighted_item(alt_gear if not alt_gear.is_empty() else gear_pool, rng, tree_points)
		o3.item = create_exclusive_item(pact_pick.id, lvl, 1)
		o3.title = o3.item.display_name
		o3.tag = "Pacto de trueque · 1 Raro"
		o3.condition_text = "Pagas sin Esquirlas: entregas 1 objeto Raro de tu mochila a elegir."
		o3.warning_text = "Condición: el objeto Raro elegido se entrega de forma definitiva."
	offers.append(o3)

	# 4) Reforja de un raro tuyo.
	var o4 := Offer.new()
	o4.kind = Kind.REFORGE
	o4.title = "Reforja de la Trastienda"
	o4.tag = "Servicio · Afijos nuevos"
	o4.price = clampi(80 + (lvl - 1) * 4, 80, 145)
	o4.condition_text = "Elige un objeto Raro de tu mochila: vuelve a tirar todos sus afijos (3-5) a su nivel actual."
	o4.warning_text = "Sustituye los afijos anteriores por otros nuevos. Un uso por expedición."
	offers.append(o4)

	# 5) Oferta «casi gratis» con una pega real y explícita (nunca rentable revenderla).
	var cursed_base: ItemData = LootGenerator._pick_weighted_item(normal_pool, rng, tree_points)
	if cursed_base != null:
		var cursed := ItemInstance.new()
		cursed.base_data = cursed_base
		cursed.display_name = cursed_base.display_name
		cursed.rarity = GameEnums.ItemRarity.RARE
		cursed.item_level = lvl
		cursed.quantity = 1
		cursed.visual_seed = int(rng.randi() & 0x7FFFFFFF)
		LootGenerator._apply_affixes(cursed, rng, preferred_school)
		var drawback: Dictionary = CURSED_DRAWBACKS[rng.randi_range(0, CURSED_DRAWBACKS.size() - 1)]
		var bad_affix := AffixData.new()
		bad_affix.id = "bizarre_drawback"
		bad_affix.display_name = str(drawback["name"])
		bad_affix.is_prefix = false
		bad_affix.school = GameEnums.DamageType.DARK_MAGIC
		bad_affix.bonuses = StatBlock.from_dict(drawback["bonuses"] as Dictionary)
		bad_affix.summary_text = ", ".join(PackedStringArray(bad_affix.bonuses.get_summary_lines()))
		cursed.affixes.append(bad_affix)
		cursed.display_name = "%s %s" % [cursed.display_name, str(drawback["name"])]

		var o5 := Offer.new()
		o5.kind = Kind.CURSED_BARGAIN
		o5.item = cursed
		o5.title = cursed.display_name
		o5.tag = "Casi gratis · ¡Tiene pega!"
		var min_safe: int = MerchantStock.sell_price(cursed) + 5
		o5.price = maxi(min_safe, int(round(float(MerchantStock.price_for(cursed)) * 0.35)))
		o5.cursed_summary = str(drawback["summary"])
		o5.condition_text = "Pieza Rara a precio de saldo por un defecto de fábrica."
		o5.warning_text = "Pega real: %s" % o5.cursed_summary
		offers.append(o5)


static func _int_of(d: Dictionary, key: String, fallback: int) -> int:
	var v: Variant = d.get(key)
	return int(v) if v is float or v is int else fallback


static func _float_of(d: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = d.get(key)
	return float(v) if v is float or v is int else fallback
