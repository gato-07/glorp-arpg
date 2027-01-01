class_name BizarreMarket
extends RefCounted
## Trastienda del mercader: tres ofertas que cambian cada RESTOCK segundos de juego, se compren o no, y
## que se abren tras derrotar al primer jefe. Entrar y salir de expedición no las renueva.
## Siempre hay una pieza exclusiva y dos más distintas entre caja sorpresa, pacto, reforja y saldo.
## Todo va al nivel del JUGADOR: si sube mientras tanto, las mismas ofertas se ponen al día en
## pieza y precio, sin volver a tirar nada.

enum Kind {
	EXCLUSIVE,
	MYSTERY_BOX,
	PACT,
	REFORGE,
	CURSED_BARGAIN,
}

## Versión de precios y género que se guarda con las ofertas: las de otra versión se rehacen.
const VERSION: int = 3
## Segundos de juego (GameState.play_time) que dura cada tanda; con el juego cerrado no corren.
const RESTOCK: float = 1800.0
const OFFER_COUNT: int = 3
const EXTRA_KINDS: Array[int] = [Kind.MYSTERY_BOX, Kind.PACT, Kind.REFORGE, Kind.CURSED_BARGAIN]

## Precio a nivel 1; sube con Economy.price y el nivel del jugador.
const EXCLUSIVE_PRICE: float = 700.0
const BOX_PRICE: float = 300.0
const REFORGE_PRICE: float = 170.0
## Partes: el trueque, del precio de la exclusiva; el saldo, del de un raro de Bibb.
const BARTER_SHARE: float = 0.45
const CURSED_SHARE: float = 0.40
## El trueque pide un raro como mucho estos niveles por debajo del jugador.
const BARTER_LEVEL_GAP: int = 2
const BOX_UNIQUE: float = 0.03
const BOX_RARE: float = 0.27

const PACT_BUFF_ID: String = "bizarre_pact_hp"
const PACT_HP_RATIO: float = 0.25
const PACT_DURATION: float = 180.0

const EXCLUSIVE_SPECS: Dictionary = ItemCatalogExtra.EXCLUSIVE_SPECS

const EXCLUSIVE_GEAR_IDS: Array[String] = [
	"stapler_1h", "mop_staff_2h", "remote_offhand", "traffic_cone_helm",
	"bubble_wrap_vest", "barcode_ring", "rubber_duck_relic",
]

const EXCLUSIVE_CONSUMABLE_IDS: Array[String] = [
	"bizarre_warranty_scroll", "bizarre_glorp_cola", "bizarre_tax_bomb",
]

# Pegas reales de la pieza de saldo: siempre visibles antes de pagar y en la propia pieza.
const CURSED_DRAWBACKS: Array[Dictionary] = [
	{
		"name": "de Saldo Frágil",
		"summary": "Resta 35 Vida máxima mientras la lleves equipada.",
		"bonuses": {"flat_hp": -35.0},
	},
	{
		"name": "con Grieta Legal",
		"summary": "Resta 16 Armadura y 18 Maná mientras la lleves equipada.",
		"bonuses": {"flat_armor": -16.0, "flat_mana": -18.0},
	},
	{
		"name": "de Garantía Vencida",
		"summary": "Resta 25 Vida y 12 Armadura mientras la lleves equipada.",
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
	## Una línea para la tarjeta.
	var blurb: String = ""
	var price: int = 0
	var sold: bool = false
	var item: ItemInstance = null
	var box_base_id: String = ""
	var box_slot: int = GameEnums.EquipSlot.MAIN_HAND
	var box_seed: int = 0
	var pact_mode: String = ""
	## Pieza de saldo: con la misma semilla y escuela sale la misma pieza a cualquier nivel.
	var roll_seed: int = 0
	var roll_school: int = -1


	func is_barter() -> bool:
		return kind == Kind.PACT and pact_mode == "item"


	func needs_rare() -> bool:
		return kind == Kind.REFORGE or is_barter()


var offers: Array[Offer] = []

var _seed: int = 0
## Número de tanda: con la semilla decide qué sale. -1 = aún ninguna.
var _round: int = -1
## play_time al que toca cambiar.
var _renew_at: float = 0.0
var _stock_level: int = -1


static func is_unlocked() -> bool:
	return GameState != null and not GameState.defeated_bosses.is_empty()


func reset(seed_value: int) -> void:
	_seed = seed_value
	_round = -1
	_renew_at = 0.0
	_stock_level = -1
	offers.clear()


func to_dict() -> Dictionary:
	var list: Array = []
	for o: Offer in offers:
		var entry: Dictionary = {
			"kind": o.kind,
			"sold": o.sold,
			"box_base_id": o.box_base_id,
			"box_slot": o.box_slot,
			"box_seed": o.box_seed,
			"pact_mode": o.pact_mode,
			"roll_seed": o.roll_seed,
			"roll_school": o.roll_school,
		}
		if o.item != null:
			entry["item"] = o.item.to_dict()
		list.append(entry)
	return {
		"v": VERSION,
		"seed": _seed,
		"round": _round,
		"renew_at": _renew_at,
		"stock_level": _stock_level,
		"offers": list,
	}


## Textos y precios se calculan siempre aquí: nunca se compra al precio que venga en la partida. Lo de
## otra versión (o lo roto) se rehace a tres ofertas, y lo que ya se había comprado sigue agotado.
func load_dict(d: Dictionary) -> void:
	reset(_int_of(d, "seed", 0))
	_stock_level = _int_of(d, "stock_level", -1)
	var version: int = _int_of(d, "v", 1)
	var raw_offers: Variant = d.get("offers", [])
	if version < 3: # hasta la 2 cambiaban en cada expedición: las de la actual estrenan reloj
		_round = _int_of(d, "stock_expedition", -1)
		_renew_at = GameState.play_time + RESTOCK
		if _round != GameState.expedition:
			_round = -1
	else:
		_round = maxi(-1, _int_of(d, "round", -1))
		var at: Variant = d.get("renew_at")
		_renew_at = minf(float(at), GameState.play_time + RESTOCK) if (at is float or at is int) and is_finite(float(at)) else 0.0
	if _round < 0 or not (raw_offers is Array):
		return
	var sold: Array[int] = []
	for raw: Variant in (raw_offers as Array):
		if not (raw is Dictionary):
			continue
		var od: Dictionary = raw as Dictionary
		var o := Offer.new()
		o.kind = clampi(_int_of(od, "kind", Kind.EXCLUSIVE), Kind.EXCLUSIVE, Kind.CURSED_BARGAIN)
		o.sold = bool(od.get("sold", false))
		o.box_base_id = str(od.get("box_base_id", ""))
		o.box_slot = _int_of(od, "box_slot", GameEnums.EquipSlot.MAIN_HAND)
		o.box_seed = _int_of(od, "box_seed", 0)
		o.pact_mode = str(od.get("pact_mode", ""))
		o.roll_seed = _int_of(od, "roll_seed", 0)
		o.roll_school = _int_of(od, "roll_school", -1)
		if o.sold and not sold.has(o.kind):
			sold.append(o.kind)
		if od.get("item") is Dictionary:
			o.item = ItemInstance.from_dict(od["item"] as Dictionary)
		# Descarta ofertas rotas si necesitan un objeto o base que ya no existe.
		if (o.kind == Kind.EXCLUSIVE or o.kind == Kind.PACT or o.kind == Kind.CURSED_BARGAIN) and o.item == null:
			continue
		if o.kind == Kind.MYSTERY_BOX and ItemDatabase.get_item_data(o.box_base_id) == null:
			continue
		offers.append(o)
	var whole: bool = offers.size() == OFFER_COUNT and offers[0].kind == Kind.EXCLUSIVE and offers[1].kind != offers[2].kind
	if version < 2 or not whole:
		_stock_level = GameState.level
		_roll_offers(sold)
		return
	for o: Offer in offers:
		_describe(o)


## Segundos de juego que faltan para que cambien.
func seconds_left() -> float:
	return maxf(0.0, _renew_at - GameState.play_time)


## "29:07"
static func clock(seconds: float) -> String:
	var total: int = ceili(maxf(0.0, seconds))
	return "%d:%02d" % [total / 60, total % 60]


## Tira otras ofertas únicamente cuando se acaba su tiempo; recargar no renueva. Al subir de nivel
## pone al día las que hay. Devuelve si algo cambió.
func refresh_if_needed() -> bool:
	if not offers.is_empty() and seconds_left() > 0.0:
		if _stock_level == GameState.level:
			return false
		_stock_level = GameState.level
		for o: Offer in offers:
			_relevel(o)
	else:
		_round += 1
		_renew_at = GameState.play_time + RESTOCK
		_stock_level = GameState.level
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
		var scaled: StatBlock = ItemScaling.special_bonuses(StatBlock.from_dict(spec["bonuses"] as Dictionary), data, inst.item_level, ItemScaling.EXCLUSIVE_LEVELS)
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


static func barter_min_level() -> int:
	return maxi(1, GameState.level - BARTER_LEVEL_GAP)


## Para el trueque el raro tiene que valer algo: de nivel cercano al del jugador y sin la pega del saldo.
static func is_barter_candidate(inv_slot: int) -> bool:
	if not is_rare_candidate(inv_slot):
		return false
	var it: ItemInstance = GameState.inventory.get_item(inv_slot)
	return it.item_level >= barter_min_level() and not it.affixes.any(func(a: AffixData) -> bool: return a.id == ItemScaling.DRAWBACK_ID)


## Raros de la mochila que sirven para esa oferta (la reforja admite cualquiera).
static func rare_slots_for(offer: Offer) -> Array[int]:
	var out: Array[int] = []
	if not offer.needs_rare():
		return out
	for i: int in range(Inventory.CAPACITY):
		if is_barter_candidate(i) if offer.is_barter() else is_rare_candidate(i):
			out.append(i)
	return out


func buy(index: int, target_inv_slot: int = -1) -> Dictionary:
	if not is_unlocked():
		return {"ok": false, "locked": true, "poor": false, "message": "Derrota a tu primer jefe para abrir el Mercado bizarro"}
	if refresh_if_needed():
		return {"ok": false, "locked": false, "poor": false, "message": "Bibb acaba de cambiar las ofertas: mira otra vez"}
	if index < 0 or index >= offers.size():
		return {"ok": false, "locked": false, "poor": false, "message": "Esa oferta ya no existe"}
	var offer: Offer = offers[index]
	if offer.sold:
		return {"ok": false, "locked": false, "poor": false, "message": "Agotado: Bibb repone en %s" % clock(seconds_left())}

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
	rng.seed = hash([offer.box_seed, _round, "mystery_roll"])
	var roll: float = rng.randf()
	var rarity: int = GameEnums.ItemRarity.MAGIC
	if roll < BOX_UNIQUE:
		rarity = GameEnums.ItemRarity.UNIQUE
	elif roll < BOX_UNIQUE + BOX_RARE:
		rarity = GameEnums.ItemRarity.RARE
	# Un único con nombre no se adelanta a la zona en la que empieza a caer.
	if rarity == GameEnums.ItemRarity.UNIQUE and int(ItemDatabase.unique_template_for(base.id).get("min_tier", 1)) > GameState.progress_tier():
		rarity = GameEnums.ItemRarity.RARE

	var tree_points: Dictionary = GameState.skill_tree.get_all_tree_points() if GameState.skill_tree != null else {}
	var preferred_school: int = LootGenerator._dominant_school(tree_points)
	var inst := ItemInstance.new()
	inst.base_data = base
	inst.display_name = base.display_name
	inst.rarity = rarity
	inst.item_level = GameState.level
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
		var hp_loss: int = maxi(10, int(round(GameState.computed_stats.max_hp * PACT_HP_RATIO)))
		var penalty := StatBlock.new()
		penalty.flat_hp = -float(hp_loss)
		GameState.buffs.add(PACT_BUFF_ID, penalty, PACT_DURATION, "Pacto de Bibb", "skull_candle")
		offer.sold = true
		if GameState.is_inside_tree():
			EventBus.merchant_stock_changed.emit()
		return {
			"ok": true,
			"locked": false,
			"poor": false,
			"item": given,
			"hp_loss": hp_loss,
			"message": "Pacto firmado (-%d Vida máx. %d s): %s" % [hp_loss, int(PACT_DURATION), given.display_name],
		}

	if GameState.shards < offer.price:
		return {"ok": false, "locked": false, "poor": true, "message": "Te faltan %d Esquirlas" % (offer.price - GameState.shards)}
	if not is_barter_candidate(target_inv_slot):
		return {"ok": false, "locked": false, "poor": false, "message": "El trueque pide un Raro de nivel %d o más, sin pega" % barter_min_level()}
	var given: ItemInstance = offer.item.duplicate_with_quantity(offer.item.quantity)
	GameState.spend_shards(offer.price)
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
		"price": offer.price,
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
	rng.seed = hash([_seed, _round, target.uid, old_sig, "reforge"])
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


## sold: tipos ya comprados en esta tanda; entran los primeros y siguen agotados.
func _roll_offers(sold: Array[int] = []) -> void:
	offers.clear()
	if _stock_level < 1:
		_stock_level = GameState.level
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, _round, "bizarre_market_v2"])
	var tree_points: Dictionary = GameState.skill_tree.get_all_tree_points() if GameState.skill_tree != null else {}

	var gear_pool: Array[ItemData] = []
	for gid: String in EXCLUSIVE_GEAR_IDS:
		var d: ItemData = ItemDatabase.get_item_data(gid)
		if d != null:
			gear_pool.append(d)
	var normal_pool: Array[ItemData] = ItemDatabase.get_equippable_pool(GameState.progress_tier())

	var kinds: Array[int] = EXTRA_KINDS.duplicate()
	for i: int in range(kinds.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: int = kinds[i]
		kinds[i] = kinds[j]
		kinds[j] = swap
	var picked: Array[int] = kinds.filter(func(k: int) -> bool: return sold.has(k))
	picked.append_array(kinds.filter(func(k: int) -> bool: return not sold.has(k)))
	picked.resize(OFFER_COUNT - 1)

	var excl: ItemData = LootGenerator._pick_weighted_item(gear_pool, rng, tree_points)
	var first := Offer.new()
	first.item = create_exclusive_item(excl.id, _stock_level)
	offers.append(first)
	for kind: int in picked:
		var o := Offer.new()
		o.kind = kind
		match kind:
			Kind.MYSTERY_BOX: # ves la base, no la rareza
				var box_base: ItemData = LootGenerator._pick_weighted_item(normal_pool, rng, tree_points)
				o.box_base_id = box_base.id
				o.box_slot = box_base.equip_slot
				o.box_seed = int(rng.randi() & 0x7FFFFFFF)
			Kind.PACT:
				if rng.randf() < 0.5:
					o.pact_mode = "hp"
					var cons_id: String = EXCLUSIVE_CONSUMABLE_IDS[rng.randi_range(0, EXCLUSIVE_CONSUMABLE_IDS.size() - 1)]
					o.item = create_exclusive_item(cons_id, _stock_level, 3 if cons_id == "bizarre_tax_bomb" else 2)
				else:
					o.pact_mode = "item"
					var others: Array[ItemData] = gear_pool.filter(func(d: ItemData) -> bool: return d.id != excl.id)
					o.item = create_exclusive_item(LootGenerator._pick_weighted_item(others, rng, tree_points).id, _stock_level)
			Kind.CURSED_BARGAIN:
				o.roll_seed = int(rng.randi() & 0x7FFFFFFF)
				o.roll_school = LootGenerator._dominant_school(tree_points)
				o.item = _make_cursed(LootGenerator._pick_weighted_item(normal_pool, rng, tree_points), o.roll_seed, o.roll_school, _stock_level)
		offers.append(o)
	for o: Offer in offers:
		o.sold = sold.has(o.kind)
		_describe(o)


## Raro con una pega fija. La misma semilla da los mismos afijos, tiradas y pega a cualquier nivel.
static func _make_cursed(base: ItemData, roll_seed: int, school: int, level: int) -> ItemInstance:
	var rng := RandomNumberGenerator.new()
	rng.seed = roll_seed
	var cursed := ItemInstance.new()
	cursed.base_data = base
	cursed.rarity = GameEnums.ItemRarity.RARE
	cursed.item_level = maxi(1, level)
	cursed.quantity = 1
	cursed.visual_seed = int(rng.randi() & 0x7FFFFFFF)
	var drawback: Dictionary = CURSED_DRAWBACKS[rng.randi_range(0, CURSED_DRAWBACKS.size() - 1)]
	LootGenerator._apply_affixes(cursed, rng, school)
	var bad := AffixData.new()
	bad.id = ItemScaling.DRAWBACK_ID
	bad.display_name = str(drawback["name"])
	bad.is_prefix = false
	bad.school = GameEnums.DamageType.DARK_MAGIC
	bad.bonuses = StatBlock.from_dict(drawback["bonuses"] as Dictionary)
	bad.summary_text = ", ".join(PackedStringArray(bad.bonuses.get_summary_lines()))
	cursed.affixes.append(bad)
	cursed.display_name = "%s %s" % [cursed.display_name, str(drawback["name"])]
	return cursed


## Misma oferta al nivel nuevo del jugador. Lo vendido se queda como estaba.
func _relevel(o: Offer) -> void:
	if o.sold:
		return
	if o.kind == Kind.CURSED_BARGAIN:
		o.item = _make_cursed(o.item.base_data, o.roll_seed, o.roll_school, _stock_level)
	elif o.item != null:
		o.item = create_exclusive_item(o.item.base_data.id, _stock_level, o.item.quantity)
	_describe(o)


## Lo que cuesta cada tipo de oferta a ese nivel del jugador. El pacto de sangre se paga con vida.
static func price_of(kind: int, level: int, pact_mode: String = "") -> int:
	match kind:
		Kind.EXCLUSIVE:
			return Economy.price(EXCLUSIVE_PRICE, level)
		Kind.MYSTERY_BOX:
			return Economy.price(BOX_PRICE, level)
		Kind.PACT:
			return Economy.price(EXCLUSIVE_PRICE * BARTER_SHARE, level) if pact_mode == "item" else 0
		Kind.REFORGE:
			return Economy.price(REFORGE_PRICE, level)
		Kind.CURSED_BARGAIN:
			return Economy.price(float(MerchantStock.RARITY_PRICE[GameEnums.ItemRarity.RARE]) * CURSED_SHARE, level)
	return 0


## Precio y textos, siempre a partir del tipo y del nivel.
func _describe(o: Offer) -> void:
	o.price = price_of(o.kind, _stock_level, o.pact_mode)
	match o.kind:
		Kind.EXCLUSIVE:
			o.title = o.item.display_name
			o.tag = "Exclusivo · %s" % GameEnums.slot_name(o.item.base_data.equip_slot)
			o.blurb = "Nivel %d. No sale en cofres ni enemigos." % o.item.item_level
			o.condition_text = "Objeto exclusivo del Mercado bizarro. No aparece en cofres ni enemigos."
		Kind.MYSTERY_BOX:
			var base: ItemData = ItemDatabase.get_item_data(o.box_base_id)
			var odds: String = "%d %% Mágico · %d %% Raro · %d %% Único" % [roundi((1.0 - BOX_RARE - BOX_UNIQUE) * 100.0), roundi(BOX_RARE * 100.0), roundi(BOX_UNIQUE * 100.0)]
			o.title = "Caja sellada: %s" % base.display_name
			o.tag = "Caja sorpresa · %s" % GameEnums.slot_name(o.box_slot)
			o.blurb = odds
			o.condition_text = "Ves la base (%s, ranura %s), pero no la rareza ni sus afijos.\nProbabilidades: %s." % [base.display_name, GameEnums.slot_name(o.box_slot), odds]
		Kind.PACT:
			o.title = o.item.display_name
			if o.pact_mode == "hp":
				o.title += " ×%d" % o.item.quantity
				o.tag = "Pacto de sangre · Sin Esquirlas"
				o.blurb = "Se paga con vida máxima durante 3 min."
				o.condition_text = "Pagas sin Esquirlas: recibes %d unidades exclusivas del Mercado bizarro. Bibb no las recompra." % o.item.quantity
				o.warning_text = "Condición: pierdes un 25 % de Vida máxima durante 3 min (180 s)."
			else:
				var least: int = maxi(1, _stock_level - BARTER_LEVEL_GAP)
				o.tag = "Pacto de trueque · 1 Raro y Esquirlas"
				o.blurb = "Entregas un Raro de nivel %d o más y pagas." % least
				o.condition_text = "Entregas 1 objeto Raro de tu mochila, de nivel %d o más y sin pega, y pagas %d Esquirlas." % [least, o.price]
				o.warning_text = "Condición: el objeto Raro elegido se entrega de forma definitiva."
		Kind.REFORGE:
			o.title = "Reforja de la Trastienda"
			o.tag = "Servicio · Afijos nuevos"
			o.blurb = "Vuelve a tirar los afijos de un Raro tuyo."
			o.condition_text = "Elige un objeto Raro de tu mochila: vuelve a tirar todos sus afijos (3-5) al nivel de la pieza."
			o.warning_text = "Sustituye los afijos anteriores por otros nuevos. Un solo uso hasta que Bibb reponga."
		Kind.CURSED_BARGAIN:
			var summary: String = ""
			for a: AffixData in o.item.affixes:
				if a.id == ItemScaling.DRAWBACK_ID:
					for row: Dictionary in CURSED_DRAWBACKS:
						if str(row["name"]) == a.display_name:
							summary = str(row["summary"])
			o.title = o.item.display_name
			o.tag = "Saldo · ¡Tiene pega!"
			o.blurb = summary
			o.condition_text = "Pieza Rara a precio de saldo por un defecto de fábrica."
			o.warning_text = "Pega real: %s" % summary


static func _int_of(d: Dictionary, key: String, fallback: int) -> int:
	var v: Variant = d.get(key)
	return int(v) if v is float or v is int else fallback
