class_name MerchantStock
extends RefCounted
## Inventario del mercader. Se paga con Esquirlas y solo se renueva al subir de nivel o al
## derrotar un jefe. Mismo run_seed + nivel + jefes => mismas ofertas.

const GEAR_COUNT: int = 5
const POTION_IDS: Array[String] = ["potion_hp", "potion_mana"]
const POTION_PRICE: int = 5

# Una zona limpia rinde unas 70-90 Esquirlas (tests/tools/balance_sim.gd): a nivel 1 un raro cuesta
# dos tercios de una zona y un único casi zona y media.
const RARITY_PRICE: Dictionary = {
	GameEnums.ItemRarity.COMMON: 12,
	GameEnums.ItemRarity.MAGIC: 24,
	GameEnums.ItemRarity.RARE: 55,
	GameEnums.ItemRarity.UNIQUE: 120,
}


class Offer:
	extends RefCounted

	var item: ItemInstance = null
	var price: int = 0
	var unlimited: bool = false
	var sold: bool = false


var offers: Array[Offer] = []

var _seed: int = 0
var _bosses: int = 0
var _stock_level: int = -1
var _stock_bosses: int = -1


func reset(seed_value: int) -> void:
	_seed = seed_value
	_bosses = 0
	_stock_level = -1
	_stock_bosses = -1
	offers.clear()


func to_dict() -> Dictionary:
	var list: Array = []
	for o: Offer in offers:
		if o.item != null:
			list.append({"item": o.item.to_dict(), "price": o.price, "unlimited": o.unlimited, "sold": o.sold})
	return {"seed": _seed, "bosses": _bosses, "stock_level": _stock_level, "stock_bosses": _stock_bosses, "offers": list}


## Las ofertas se guardan tal cual: así recargar no renueva la tienda ni repone lo vendido.
func load_dict(d: Dictionary) -> void:
	reset(int(d.get("seed", 0)))
	_bosses = int(d.get("bosses", 0))
	_stock_level = int(d.get("stock_level", -1))
	_stock_bosses = int(d.get("stock_bosses", -1))
	for raw: Variant in (d.get("offers", []) as Array):
		var od: Dictionary = raw as Dictionary
		var offer := Offer.new()
		offer.item = ItemInstance.from_dict(od.get("item", {}) as Dictionary)
		if offer.item == null:
			continue
		offer.price = int(od.get("price", 0))
		offer.unlimited = bool(od.get("unlimited", false))
		offer.sold = bool(od.get("sold", false))
		offers.append(offer)


func notify_boss_defeated() -> void:
	_bosses += 1


## Renueva las ofertas solo si cambió el nivel o cayó un jefe. Devuelve true si hubo renovación.
func refresh_if_needed() -> bool:
	if _stock_level == GameState.level and _stock_bosses == _bosses and not offers.is_empty():
		return false
	_stock_level = GameState.level
	_stock_bosses = _bosses
	_roll_offers()
	if GameState.is_inside_tree():
		EventBus.merchant_stock_changed.emit()
	return true


func get_offers() -> Array[Offer]:
	refresh_if_needed()
	return offers


static func price_for(item: ItemInstance) -> int:
	if item == null or item.base_data == null:
		return 0
	if item.is_consumable():
		return item.base_data.shop_price if item.base_data.shop_price > 0 else POTION_PRICE
	var base: float = float(RARITY_PRICE.get(item.rarity, 12))
	return int(round(base * (1.0 + 0.05 * float(maxi(0, item.item_level - 1)))))


## Compra atómica: o se entrega el objeto y se cobra, o no cambia nada.
func buy(index: int) -> Dictionary:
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
	EventBus.merchant_stock_changed.emit()
	return {"ok": true, "message": "Compraste %s" % given.display_name}


func _roll_offers() -> void:
	offers.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_seed, _stock_level, _stock_bosses, "merchant"])

	for potion_id: String in POTION_IDS:
		_add_offer(LootGenerator.create_instance(potion_id, GameEnums.ItemRarity.COMMON, 1, 1), true)

	var tree_points: Dictionary = GameState.skill_tree.get_all_tree_points() if GameState.skill_tree != null else {}
	var has_unique: bool = false
	var seen: Dictionary = {}
	for i: int in range(GEAR_COUNT):
		var rarity: int = _roll_rarity(rng, i)
		if rarity == GameEnums.ItemRarity.UNIQUE:
			if has_unique:
				rarity = GameEnums.ItemRarity.RARE
			has_unique = true
		var item: ItemInstance = null
		for _try: int in range(6):
			item = LootGenerator.generate_item(GameState.level, rarity, rng, tree_points, GameState.progress_tier())
			if item != null and item.base_data != null and not seen.has(item.base_data.id):
				break
		if item == null or item.base_data == null:
			continue
		seen[item.base_data.id] = true
		_add_offer(item, false)

	# Una rareza consumible distinta en cada renovación.
	var curios: Array[ItemData] = ItemDatabase.get_consumable_pool().filter(
		func(d: ItemData) -> bool: return not POTION_IDS.has(d.id))
	if not curios.is_empty():
		var pick: ItemData = curios[rng.randi_range(0, curios.size() - 1)]
		_add_offer(LootGenerator.create_instance(pick.id, GameEnums.ItemRarity.COMMON, 1, 1), true)


func _roll_rarity(rng: RandomNumberGenerator, slot: int) -> int:
	# El primer equipo siempre es asequible; el último siempre es tentador.
	if slot == 0:
		return GameEnums.ItemRarity.COMMON
	if slot == GEAR_COUNT - 1:
		return GameEnums.ItemRarity.UNIQUE if rng.randf() < LegendaryOdds.at_tier(LegendaryOdds.MERCHANT, GameState.progress_tier()) else GameEnums.ItemRarity.RARE
	var roll: float = rng.randf()
	if roll < 0.25:
		return GameEnums.ItemRarity.COMMON
	if roll < 0.75:
		return GameEnums.ItemRarity.MAGIC
	return GameEnums.ItemRarity.RARE


func _add_offer(item: ItemInstance, unlimited: bool) -> void:
	if item == null:
		return
	var offer := Offer.new()
	offer.item = item
	offer.price = price_for(item)
	offer.unlimited = unlimited
	offers.append(offer)
