class_name MerchantStock
extends RefCounted
## Inventario del mercader. Se paga con Esquirlas y se renueva al subir de nivel, al caer un jefe
## o al empezar una expedición. Tapa huecos: casi todo común y mágico, un nivel por debajo de lo que
## suelta la zona y nunca un único. También gestiona ventas (individuales, parciales y en lote) y
## la cola de recompra de la expedición actual.

## Versión de precios y género que se guarda con las ofertas: las de otra versión se renuevan.
const VERSION: int = 2
const GEAR_COUNT: int = 12
const CONSUMABLE_COUNT: int = 6
const BUYBACK_LIMIT: int = 8
const POTION_IDS: Array[String] = ["potion_hp", "potion_mana"]
const BARGAIN_DISCOUNT: float = 0.65
const COMMON_SHARE: float = 0.40
## Probabilidad de que el escaparate traiga un raro: el único que puede haber en la tienda.
const SHOWCASE_RARE: float = 0.35

## Precio de compra a nivel 1; sube con Economy.price y el nivel de la pieza.
const RARITY_PRICE: Dictionary = {
	GameEnums.ItemRarity.COMMON: 30,
	GameEnums.ItemRarity.MAGIC: 75,
	GameEnums.ItemRarity.RARE: 240,
	GameEnums.ItemRarity.UNIQUE: 800,
}
## Consumibles: cuestan 1,6 veces su cifra del catálogo y suben un 5 % por nivel del jugador (con el
## 12 % general una poción acabaría siendo un lujo).
const POTION_BASE: int = 5
const CONSUMABLE_RATIO: float = 1.6
const CONSUMABLE_STEP: float = 0.05

## Lo que Bibb PAGA sale de esta tabla, aparte de la de compra: no sube con los precios.
const SELL_BASE: Dictionary = {
	GameEnums.ItemRarity.COMMON: 12,
	GameEnums.ItemRarity.MAGIC: 24,
	GameEnums.ItemRarity.RARE: 55,
	GameEnums.ItemRarity.UNIQUE: 120,
}
const SELL_RATIO: float = 0.2
const SELL_STEP: float = 0.05
const SELL_LEVEL_CAP: int = 12

## Dispensador del Bastión, a nivel 1; ver dispenser_price().
const DISPENSER_BASE: int = 45
const DISPENSER_RARE: float = 0.10


class Offer:
	extends RefCounted

	var item: ItemInstance = null
	var price: int = 0
	var original_price: int = 0
	var unlimited: bool = false
	var sold: bool = false
	var bargain: bool = false
	var showcase: bool = false


class BuybackEntry:
	extends RefCounted

	var item: ItemInstance = null
	var price: int = 0


var offers: Array[Offer] = []
var buyback: Array[BuybackEntry] = []

var _seed: int = 0
var _bosses: int = 0
var _stock_level: int = -1
var _stock_bosses: int = -1
var _stock_expedition: int = -1
var _buyback_expedition: int = 0
## Nivel y jefes distintos vencidos cuando se montó el escaparate.
var _showcase_key: String = ""


func reset(seed_value: int) -> void:
	_seed = seed_value
	_bosses = 0
	_stock_level = -1
	_stock_bosses = -1
	_stock_expedition = -1
	_showcase_key = ""
	_buyback_expedition = GameState.expedition if GameState != null else 0
	offers.clear()
	buyback.clear()


func to_dict() -> Dictionary:
	var list: Array = []
	for o: Offer in offers:
		if o.item != null:
			var entry: Dictionary = {
				"item": o.item.to_dict(),
				"unlimited": o.unlimited,
				"sold": o.sold,
			}
			if o.bargain:
				entry["bargain"] = true
			if o.showcase:
				entry["showcase"] = true
			list.append(entry)
	var bb: Array = []
	for b: BuybackEntry in buyback:
		if b.item != null:
			bb.append({"item": b.item.to_dict(), "price": b.price})
	return {
		"v": VERSION,
		"seed": _seed,
		"bosses": _bosses,
		"stock_level": _stock_level,
		"stock_bosses": _stock_bosses,
		"stock_expedition": _stock_expedition,
		"buyback_expedition": _buyback_expedition,
		"showcase_key": _showcase_key,
		"offers": list,
		"buyback": bb,
	}


## Recargar no renueva la tienda ni borra recompras, pero los precios se calculan siempre aquí: nunca se
## compra al que venga en la partida. Las ofertas de otra versión se renuevan.
func load_dict(d: Dictionary) -> void:
	reset(_int_of(d, "seed", 0))
	_bosses = maxi(0, _int_of(d, "bosses", 0))
	_stock_level = _int_of(d, "stock_level", -1)
	_stock_bosses = _int_of(d, "stock_bosses", -1)
	var cur_exp: int = GameState.expedition if GameState != null else 0
	_stock_expedition = _int_of(d, "stock_expedition", -1)
	_showcase_key = str(d.get("showcase_key", ""))
	var raw_offers: Variant = d.get("offers", [])
	if raw_offers is Array and _int_of(d, "v", 1) == VERSION:
		for raw: Variant in (raw_offers as Array):
			if not (raw is Dictionary):
				continue
			var od: Dictionary = raw as Dictionary
			var item_raw: Variant = od.get("item")
			if not (item_raw is Dictionary):
				continue
			var offer := Offer.new()
			offer.item = ItemInstance.from_dict(item_raw as Dictionary)
			if offer.item == null:
				continue
			offer.unlimited = bool(od.get("unlimited", false))
			offer.sold = bool(od.get("sold", false))
			offer.bargain = bool(od.get("bargain", false))
			offer.showcase = bool(od.get("showcase", false))
			_set_price(offer, _stock_level)
			offers.append(offer)
	_buyback_expedition = _int_of(d, "buyback_expedition", cur_exp)
	var raw_bb: Variant = d.get("buyback", [])
	if raw_bb is Array:
		for raw: Variant in (raw_bb as Array):
			if buyback.size() >= BUYBACK_LIMIT:
				break
			if not (raw is Dictionary):
				continue
			var bd: Dictionary = raw as Dictionary
			var item_raw: Variant = bd.get("item")
			if not (item_raw is Dictionary):
				continue
			var it: ItemInstance = ItemInstance.from_dict(item_raw as Dictionary)
			if it == null:
				continue
			var entry := BuybackEntry.new()
			entry.item = it
			entry.price = maxi(1, _int_of(bd, "price", maxi(1, sell_price(it))))
			buyback.append(entry)


func notify_boss_defeated() -> void:
	_bosses += 1


func _sync_buyback_expedition() -> void:
	if _buyback_expedition != GameState.expedition:
		buyback.clear()
		_buyback_expedition = GameState.expedition


## Renueva las ofertas si cambió el nivel, cayó un jefe o empezó otra expedición.
func refresh_if_needed() -> bool:
	_sync_buyback_expedition()
	if (
		_stock_level == GameState.level
		and _stock_bosses == _bosses
		and _stock_expedition == GameState.expedition
		and not offers.is_empty()
	):
		return false
	var kept: Offer = null
	var key: String = "%d:%d" % [GameState.level, GameState.defeated_bosses.size()]
	if key == _showcase_key:
		for o: Offer in offers:
			if o.showcase:
				kept = o
	_showcase_key = key
	_stock_level = GameState.level
	_stock_bosses = _bosses
	_stock_expedition = GameState.expedition
	_roll_offers(kept)
	if GameState.is_inside_tree():
		EventBus.merchant_stock_changed.emit()
	return true


func get_offers() -> Array[Offer]:
	refresh_if_needed()
	return offers


func get_buyback() -> Array[BuybackEntry]:
	_sync_buyback_expedition()
	return buyback


## Nivel de lo que suelta la zona más avanzada que ha pisado el jugador, sin pasar del suyo. Lo usa el
## dispensador; Bibb vende un nivel menos. Subir de nivel sin avanzar no mejora el género.
static func gear_level() -> int:
	var best: int = ZoneRegistry.level_for("overworld", GameState.level)
	for id: String in GameState.discovered_zones:
		best = maxi(best, ZoneRegistry.level_for(id, GameState.level))
	return clampi(best, 1, maxi(1, GameState.level))


## Nivel del género de Bibb: siempre por detrás de lo que cae.
static func stock_gear_level() -> int:
	return maxi(1, gear_level() - 1)


## Precio de compra. El equipo sube con su propio nivel; los consumibles, con el del jugador.
static func price_for(item: ItemInstance, player_level: int = -1) -> int:
	if item == null or item.base_data == null:
		return 0
	if item.is_consumable():
		return _consumable_price(_consumable_base(item), player_level)
	return Economy.price(float(RARITY_PRICE.get(item.rarity, RARITY_PRICE[GameEnums.ItemRarity.COMMON])), item.item_level)


static func potion_price(player_level: int = -1) -> int:
	return _consumable_price(POTION_BASE, player_level)


static func _consumable_base(item: ItemInstance) -> int:
	return item.base_data.shop_price if item.base_data.shop_price > 0 else POTION_BASE


static func _consumable_price(base: int, player_level: int) -> int:
	var lvl: int = maxi(1, player_level if player_level > 0 else GameState.level)
	return maxi(2, roundi(float(base) * CONSUMABLE_RATIO * (1.0 + CONSUMABLE_STEP * float(lvl - 1))))


## Lo que cuesta una tirada del dispensador del Bastión.
static func dispenser_price(player_level: int = -1) -> int:
	return Economy.price(float(DISPENSER_BASE), player_level if player_level > 0 else GameState.level)


static func dispenser_label() -> String:
	return "Dispensador Bizarro (%d Esq.)" % dispenser_price()


## Lo que paga Bibb por una unidad del objeto. 0 = no lo quiere: encargos, Esquirlas y los consumibles
## del mercado bizarro (los regala en el pacto de sangre: pagarlos sería una mina).
static func sell_unit_price(item: ItemInstance) -> int:
	if item == null or item.base_data == null or item.is_quest() or item.base_data.id == "glorp_shard":
		return 0
	if item.is_consumable():
		if BizarreMarket.EXCLUSIVE_CONSUMABLE_IDS.has(item.base_data.id):
			return 0
		return maxi(1, int(_consumable_base(item) * SELL_RATIO))
	var base: float = float(SELL_BASE.get(item.rarity, SELL_BASE[GameEnums.ItemRarity.COMMON]))
	var capped_lvl: int = clampi(item.item_level, 1, SELL_LEVEL_CAP)
	return maxi(1, int(roundi(base * (1.0 + SELL_STEP * float(capped_lvl - 1))) * SELL_RATIO))


## Lo que paga Bibb por la pila entera. 0 = no lo quiere (encargos y Esquirlas).
static func sell_price(item: ItemInstance) -> int:
	var unit: int = sell_unit_price(item)
	if unit <= 0:
		return 0
	return unit * item.quantity if item.is_consumable() else unit


## Compra atómica: o se entrega el objeto y se cobra, o no cambia nada.
func buy(index: int) -> Dictionary:
	if refresh_if_needed():
		return {"ok": false, "message": "Bibb acaba de cambiar el género: mira otra vez"}
	if index < 0 or index >= offers.size():
		return {"ok": false, "message": "Esa oferta ya no existe"}
	var offer: Offer = offers[index]
	if offer.sold or offer.item == null:
		return {"ok": false, "message": "Agotado"}
	if GameState.shards < offer.price:
		return {"ok": false, "message": "Te faltan %d Esquirlas" % (offer.price - GameState.shards)}

	# add_item puede modificar la cantidad de la instancia: las ofertas ilimitadas entregan una copia.
	var given: ItemInstance = offer.item.duplicate_with_quantity(offer.item.quantity) if offer.unlimited else offer.item
	if not GameState.add_item_to_inventory(given):
		return {"ok": false, "message": "Inventario lleno"}
	GameState.spend_shards(offer.price)
	if not offer.unlimited:
		offer.sold = true
	if GameState.is_inside_tree():
		EventBus.merchant_stock_changed.emit()
	return {"ok": true, "item": given, "price": offer.price, "message": "Compraste %s" % given.display_name}


## Venta atómica de una ranura del inventario (entera o parte de una pila).
func sell(inv_index: int, quantity: int = -1) -> Dictionary:
	var item: ItemInstance = GameState.inventory.get_item(inv_index)
	if item == null or item.base_data == null:
		return {"ok": false, "unwanted": false, "message": "Ranura vacía"}
	if int(GameState.reserved.get(item.uid, 0)) > 0:
		return {"ok": false, "unwanted": true, "message": "Ese objeto está en un trato activo"}
	var unit: int = sell_unit_price(item)
	if unit <= 0:
		return {"ok": false, "unwanted": true, "message": "Bibb no quiere ese objeto"}

	var qty: int = 1
	if item.is_stackable():
		qty = item.quantity if quantity <= 0 else clampi(quantity, 1, item.quantity)
	var total: int = unit * qty

	var sold_item: ItemInstance
	if qty >= item.quantity:
		sold_item = GameState.inventory.remove_at(inv_index)
	else:
		item.quantity -= qty
		sold_item = item.duplicate_with_quantity(qty)

	_push_buyback(sold_item, total)
	GameState.add_shards(total)
	if GameState.is_inside_tree():
		EventBus.inventory_changed.emit()
		EventBus.merchant_stock_changed.emit()
	var suffix: String = " ×%d" % qty if qty > 1 else ""
	return {
		"ok": true,
		"unwanted": false,
		"item": sold_item,
		"quantity": qty,
		"price": total,
		"message": "Vendiste %s%s (+%d ◆)" % [sold_item.display_name, suffix, total],
	}


## Solo equipo común o mágico fuera del cinturón (0..3), nunca consumibles, raros, únicos ni encargos.
static func is_bulk_sellable(slot_index: int, item: ItemInstance) -> bool:
	if slot_index < 4 or item == null or item.base_data == null:
		return false
	if item.is_quest() or item.is_consumable() or not item.is_equippable():
		return false
	if GameState != null and int(GameState.reserved.get(item.uid, 0)) > 0:
		return false
	if item.rarity != GameEnums.ItemRarity.COMMON and item.rarity != GameEnums.ItemRarity.MAGIC:
		return false
	return sell_price(item) > 0


func bulk_sell_preview() -> Dictionary:
	var slots: Array[int] = []
	var total: int = 0
	for i: int in range(4, Inventory.CAPACITY):
		var it: ItemInstance = GameState.inventory.get_item(i)
		if is_bulk_sellable(i, it):
			slots.append(i)
			total += sell_price(it)
	return {"slots": slots, "count": slots.size(), "total": total}


func sell_bulk_common_magic() -> Dictionary:
	var preview: Dictionary = bulk_sell_preview()
	var slots: Array[int] = preview["slots"] as Array[int]
	if slots.is_empty():
		return {"ok": false, "count": 0, "total": 0, "message": "No hay comunes ni mágicos que vender"}
	var total: int = 0
	var count: int = 0
	for idx: int in slots:
		var it: ItemInstance = GameState.inventory.get_item(idx)
		if not is_bulk_sellable(idx, it):
			continue
		var price: int = sell_price(it)
		var removed: ItemInstance = GameState.inventory.remove_at(idx)
		if removed == null:
			continue
		_push_buyback(removed, price)
		total += price
		count += 1
	if count <= 0:
		return {"ok": false, "count": 0, "total": 0, "message": "No hay comunes ni mágicos que vender"}
	GameState.add_shards(total)
	if GameState.is_inside_tree():
		EventBus.inventory_changed.emit()
		EventBus.merchant_stock_changed.emit()
	return {
		"ok": true,
		"count": count,
		"total": total,
		"message": "Vendiste %d objetos (+%d ◆)" % [count, total],
	}


## Recuperación atómica de una venta reciente al mismo precio.
func buyback_item(index: int) -> Dictionary:
	_sync_buyback_expedition()
	if index < 0 or index >= buyback.size():
		return {"ok": false, "poor": false, "message": "Ese objeto ya no está en recompra"}
	var entry: BuybackEntry = buyback[index]
	if entry.item == null:
		return {"ok": false, "poor": false, "message": "Ese objeto ya no está en recompra"}
	if GameState.shards < entry.price:
		return {"ok": false, "poor": true, "message": "Te faltan %d Esquirlas" % (entry.price - GameState.shards)}
	var copy: ItemInstance = entry.item.duplicate_with_quantity(entry.item.quantity)
	if not GameState.add_item_to_inventory(copy):
		return {"ok": false, "poor": false, "message": "Inventario lleno"}
	GameState.spend_shards(entry.price)
	buyback.remove_at(index)
	if GameState.is_inside_tree():
		EventBus.merchant_stock_changed.emit()
	return {"ok": true, "poor": false, "item": copy, "price": entry.price, "message": "Recuperaste %s" % copy.display_name}


func _push_buyback(item: ItemInstance, price: int) -> void:
	_sync_buyback_expedition()
	var entry := BuybackEntry.new()
	entry.item = item
	entry.price = maxi(1, price)
	buyback.push_front(entry)
	while buyback.size() > BUYBACK_LIMIT:
		buyback.pop_back()


## showcase: el escaparate de antes. Solo cambia al subir de nivel o al vencer a un jefe por primera vez;
## con salir y volver a entrar no se pesca otro raro.
func _roll_offers(showcase: Offer = null) -> void:
	offers.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, _stock_level, _stock_bosses, _stock_expedition, "merchant_v3"])

	# 0..1: pociones básicas ilimitadas (mantener en cabeza por compatibilidad y acceso rápido).
	for potion_id: String in POTION_IDS:
		_add_offer(LootGenerator.create_instance(potion_id, GameEnums.ItemRarity.COMMON, 1, 1), true)

	var gear_lvl: int = stock_gear_level()
	var tree_points: Dictionary = GameState.skill_tree.get_all_tree_points() if GameState.skill_tree != null else {}
	var invested_trees: Array[String] = _invested_trees(tree_points)
	var preferred_school: int = LootGenerator._dominant_school(tree_points)
	var pool: Array[ItemData] = ItemDatabase.get_equippable_pool(GameState.progress_tier())

	var main_weapons: Array[ItemData] = []
	var offhands: Array[ItemData] = []
	var armors: Array[ItemData] = []
	var accessories: Array[ItemData] = []
	for d: ItemData in pool:
		if d.category == GameEnums.ItemCategory.WEAPON:
			if d.handedness == GameEnums.WeaponHandedness.OFFHAND_ONLY:
				offhands.append(d)
			elif d.base_max_damage > 0.0:
				main_weapons.append(d)
		elif d.category == GameEnums.ItemCategory.ARMOR:
			armors.append(d)
		elif d.category == GameEnums.ItemCategory.ACCESSORY:
			accessories.append(d)

	var seen: Dictionary = {}
	var used_styles: Dictionary = {}
	var used_armor_slots: Dictionary = {}
	var used_acc_slots: Dictionary = {}
	var gear_offers: Array[Offer] = []
	var affinity_hits: int = 0

	# 1) 4 armas principales: al menos 3 estilos distintos; todas empuñables ya.
	for i: int in range(4):
		var style_pool: Array[ItemData] = main_weapons.filter(
			func(d: ItemData) -> bool: return not seen.has(d.id) and not used_styles.has(d.attack_style))
		if style_pool.is_empty():
			style_pool = main_weapons.filter(func(d: ItemData) -> bool: return not seen.has(d.id))
		if style_pool.is_empty():
			style_pool = main_weapons
		var picked: ItemData = LootGenerator._pick_weighted_item(style_pool, rng, tree_points)
		if picked == null:
			continue
		seen[picked.id] = true
		used_styles[picked.attack_style] = true
		var rarity: int = _roll_rarity(rng, i)
		var inst: ItemInstance = _make_gear_instance(picked, rarity, gear_lvl, rng, preferred_school)
		if invested_trees.has(picked.affinity_tree):
			affinity_hits += 1
		gear_offers.append(_add_offer(inst, false))

	# 2) 1 mano secundaria (empuñable ya).
	var off_pool: Array[ItemData] = offhands.filter(func(d: ItemData) -> bool: return not seen.has(d.id))
	if off_pool.is_empty():
		off_pool = offhands
	var off_pick: ItemData = LootGenerator._pick_weighted_item(off_pool, rng, tree_points)
	if off_pick != null:
		seen[off_pick.id] = true
		var inst: ItemInstance = _make_gear_instance(off_pick, _roll_rarity(rng, 4), gear_lvl, rng, preferred_school)
		if invested_trees.has(off_pick.affinity_tree):
			affinity_hits += 1
		gear_offers.append(_add_offer(inst, false))

	# 3) 3 armaduras (variando ranuras).
	for i: int in range(3):
		var a_pool: Array[ItemData] = armors.filter(
			func(d: ItemData) -> bool: return not seen.has(d.id) and not used_armor_slots.has(d.equip_slot))
		if a_pool.is_empty():
			a_pool = armors.filter(func(d: ItemData) -> bool: return not seen.has(d.id))
		var a_pick: ItemData = LootGenerator._pick_weighted_item(a_pool, rng, tree_points)
		if a_pick == null:
			continue
		seen[a_pick.id] = true
		used_armor_slots[a_pick.equip_slot] = true
		var inst: ItemInstance = _make_gear_instance(a_pick, _roll_rarity(rng, 5 + i), gear_lvl, rng, preferred_school)
		if invested_trees.has(a_pick.affinity_tree):
			affinity_hits += 1
		gear_offers.append(_add_offer(inst, false))

	# 4) 2 accesorios (variando ranuras).
	for i: int in range(2):
		var ac_pool: Array[ItemData] = accessories.filter(
			func(d: ItemData) -> bool: return not seen.has(d.id) and not used_acc_slots.has(d.equip_slot))
		if ac_pool.is_empty():
			ac_pool = accessories.filter(func(d: ItemData) -> bool: return not seen.has(d.id))
		var ac_pick: ItemData = LootGenerator._pick_weighted_item(ac_pool, rng, tree_points)
		if ac_pick == null:
			continue
		seen[ac_pick.id] = true
		used_acc_slots[ac_pick.equip_slot] = true
		var inst: ItemInstance = _make_gear_instance(ac_pick, _roll_rarity(rng, 8 + i), gear_lvl, rng, preferred_school)
		if invested_trees.has(ac_pick.affinity_tree):
			affinity_hits += 1
		gear_offers.append(_add_offer(inst, false))

	# 5) 2 comodines: el primero garantiza afinidad si el jugador tiene puntos; el segundo es el escaparate.
	for i: int in range(2):
		var is_showcase: bool = i == 1
		if is_showcase and showcase != null:
			offers.append(showcase)
			break
		var rarity: int = _roll_rarity(rng, GEAR_COUNT - 1 if is_showcase else 10)
		var w_pool: Array[ItemData] = pool.filter(func(d: ItemData) -> bool: return not seen.has(d.id))
		if not invested_trees.is_empty() and affinity_hits == 0:
			var aff_pool: Array[ItemData] = w_pool.filter(func(d: ItemData) -> bool: return invested_trees.has(d.affinity_tree))
			if aff_pool.is_empty():
				aff_pool = pool.filter(func(d: ItemData) -> bool: return invested_trees.has(d.affinity_tree))
			if not aff_pool.is_empty():
				w_pool = aff_pool
		var w_pick: ItemData = LootGenerator._pick_weighted_item(w_pool, rng, tree_points)
		if w_pick == null:
			continue
		seen[w_pick.id] = true
		if invested_trees.has(w_pick.affinity_tree):
			affinity_hits += 1
		var offer: Offer = _add_offer(_make_gear_instance(w_pick, rarity, gear_lvl, rng, preferred_school), false)
		offer.showcase = is_showcase
		gear_offers.append(offer)

	# 6) Una ganga rebajada por visita, nunca el escaparate ni un raro.
	var bargain_candidates: Array[Offer] = gear_offers.filter(
		func(o: Offer) -> bool: return not o.showcase and o.item.rarity <= GameEnums.ItemRarity.MAGIC)
	if not bargain_candidates.is_empty():
		var chosen_bargain: Offer = bargain_candidates[rng.randi_range(0, bargain_candidates.size() - 1)]
		chosen_bargain.bargain = true
		_set_price(chosen_bargain, _stock_level)

	# 7) 4 consumibles y bombas extra (2 bombas distintas + 2 consumibles variados = 6 en total).
	var all_cons: Array[ItemData] = ItemDatabase.get_consumable_pool()
	var bombs: Array[ItemData] = all_cons.filter(func(d: ItemData) -> bool: return d.use_effect == "bomb")
	var others: Array[ItemData] = all_cons.filter(
		func(d: ItemData) -> bool: return d.use_effect != "bomb" and not POTION_IDS.has(d.id))
	var picked_cons: Dictionary = {}
	for _b: int in range(2):
		var avail: Array[ItemData] = bombs.filter(func(d: ItemData) -> bool: return not picked_cons.has(d.id))
		if avail.is_empty():
			break
		var pick: ItemData = avail[rng.randi_range(0, avail.size() - 1)]
		picked_cons[pick.id] = true
		_add_offer(LootGenerator.create_instance(pick.id, GameEnums.ItemRarity.COMMON, 1, 1), true)
	for _c: int in range(2):
		var avail: Array[ItemData] = others.filter(func(d: ItemData) -> bool: return not picked_cons.has(d.id))
		if avail.is_empty():
			break
		var pick: ItemData = avail[rng.randi_range(0, avail.size() - 1)]
		picked_cons[pick.id] = true
		_add_offer(LootGenerator.create_instance(pick.id, GameEnums.ItemRarity.COMMON, 1, 1), true)


func _make_gear_instance(data: ItemData, rarity: int, item_level: int, rng: RandomNumberGenerator, preferred_school: int) -> ItemInstance:
	var inst := ItemInstance.new()
	inst.base_data = data
	inst.display_name = data.display_name
	inst.rarity = rarity
	inst.item_level = maxi(1, item_level)
	inst.quantity = 1
	inst.visual_seed = int(rng.randi() & 0x7FFFFFFF)
	LootGenerator._apply_affixes(inst, rng, preferred_school)
	return inst


func _invested_trees(tree_points: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: Variant in tree_points:
		if int(tree_points[key]) > 0:
			out.append(str(key))
	return out


func _roll_rarity(rng: RandomNumberGenerator, slot: int) -> int:
	# El primer equipo siempre es asequible; solo el escaparate puede traer un raro.
	if slot == 0:
		return GameEnums.ItemRarity.COMMON
	if slot == GEAR_COUNT - 1:
		return GameEnums.ItemRarity.RARE if rng.randf() < SHOWCASE_RARE else GameEnums.ItemRarity.MAGIC
	return GameEnums.ItemRarity.COMMON if rng.randf() < COMMON_SHARE else GameEnums.ItemRarity.MAGIC


func _add_offer(item: ItemInstance, unlimited: bool) -> Offer:
	if item == null:
		return null
	var offer := Offer.new()
	offer.item = item
	offer.unlimited = unlimited
	_set_price(offer, _stock_level)
	offers.append(offer)
	return offer


## La ganga nunca baja de lo que Bibb pagaría por la pieza.
static func _set_price(offer: Offer, player_level: int) -> void:
	offer.original_price = price_for(offer.item, player_level)
	offer.price = offer.original_price
	if offer.bargain:
		offer.price = maxi(sell_price(offer.item) + 2, roundi(float(offer.price) * BARGAIN_DISCOUNT))


static func _int_of(d: Dictionary, key: String, fallback: int) -> int:
	var v: Variant = d.get(key)
	return int(v) if v is float or v is int else fallback
