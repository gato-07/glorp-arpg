class_name ItemMover
extends RefCounted
## Mueve objetos entre la rejilla y el equipo. Cada operación se valida entera antes de tocar nada,
## así que un objeto nunca se duplica ni se pierde. Una posición es Vector2i(tipo, índice).

const GRID: int = 0
const EQUIP: int = 1


static func item_at(inv: Inventory, eq: Equipment, at: Vector2i) -> ItemInstance:
	return inv.get_item(at.y) if at.x == GRID else eq.get_item(at.y)


static func _put(inv: Inventory, eq: Equipment, at: Vector2i, item: ItemInstance) -> void:
	if at.x == GRID:
		inv.set_item(at.y, item)
	else:
		eq.slots[at.y] = item


static func _valid(eq: Equipment, at: Vector2i) -> bool:
	if at.x == GRID:
		return at.y >= 0 and at.y < Inventory.CAPACITY
	return at.x == EQUIP and eq.slots.has(at.y)


static func same_stack(a: ItemInstance, b: ItemInstance) -> bool:
	return (
		a != null and b != null and a.is_stackable() and b.is_stackable()
		and a.base_data.id == b.base_data.id and a.rarity == b.rarity
	)


static func _is_two_hand(item: ItemInstance) -> bool:
	return item != null and item.base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND


## "" si se puede mover; si no, el motivo. qty < 0 o igual a la pila entera mueve todo.
static func why_not(inv: Inventory, eq: Equipment, from: Vector2i, to: Vector2i, qty: int = -1) -> String:
	if not _valid(eq, from) or not _valid(eq, to) or from == to:
		return "Nada que mover"
	var item: ItemInstance = item_at(inv, eq, from)
	if item == null or qty == 0:
		return "Nada que mover"
	var other: ItemInstance = item_at(inv, eq, to)

	if qty > 0 and qty < item.quantity:
		if to.x != GRID or (other != null and not same_stack(item, other)):
			return "La parte de una pila necesita una casilla libre"
		if other != null and other.quantity >= other.base_data.max_stack:
			return "La pila está llena"
		return ""

	if to.x == GRID:
		if from.x == GRID or other == null:
			return ""
		if not eq.can_equip_in_slot(other, from.y):
			return "%s no encaja en esa ranura" % other.display_name
		if other.level_block(eq.wearer_level) != "":
			return other.level_block(eq.wearer_level)
		return _room_for_offhand(inv, eq, other, from.y, 0)

	if not eq.can_equip_in_slot(item, to.y):
		return "No se puede equipar en esta ranura"
	if from.x == GRID and item.level_block(eq.wearer_level) != "":
		return item.level_block(eq.wearer_level)
	if from.x == GRID:
		return _room_for_offhand(inv, eq, item, to.y, 1)
	if other != null and not eq.can_equip_in_slot(other, from.y):
		return "%s no encaja en la otra ranura" % other.display_name
	return ""


# Un arma a dos manos que entra con la mano secundaria ocupada expulsa la pieza a la rejilla.
static func _room_for_offhand(inv: Inventory, eq: Equipment, incoming: ItemInstance, slot: int, freed: int) -> String:
	if slot != GameEnums.EquipSlot.MAIN_HAND or not _is_two_hand(incoming):
		return ""
	if eq.get_item(GameEnums.EquipSlot.OFF_HAND) == null:
		return ""
	var needed: int = 1 + (1 if eq.get_item(GameEnums.EquipSlot.MAIN_HAND) != null and freed > 0 else 0)
	if inv.count_free_slots() + freed < needed:
		return "Espacio insuficiente para desequipar ambas manos"
	return ""


static func move(inv: Inventory, eq: Equipment, from: Vector2i, to: Vector2i, qty: int = -1) -> Dictionary:
	var reason: String = why_not(inv, eq, from, to, qty)
	if reason != "":
		return {"ok": false, "message": reason}
	var item: ItemInstance = item_at(inv, eq, from)
	var other: ItemInstance = item_at(inv, eq, to)

	if qty > 0 and qty < item.quantity:
		if other == null:
			inv.set_item(to.y, item.duplicate_with_quantity(qty))
			item.quantity -= qty
		else:
			var part: int = mini(qty, other.base_data.max_stack - other.quantity)
			other.quantity += part
			item.quantity -= part
		return {"ok": true, "message": ""}

	if from.x == GRID and to.x == GRID:
		inv.swap_or_merge(from.y, to.y)
		return {"ok": true, "message": ""}
	if from.x == GRID:
		return eq.equip_from_inventory(inv, from.y, to.y)

	_put(inv, eq, from, other)
	_put(inv, eq, to, item)
	if to.x == GRID and from.y == GameEnums.EquipSlot.MAIN_HAND and _is_two_hand(other):
		var off: ItemInstance = eq.get_item(GameEnums.EquipSlot.OFF_HAND)
		if off != null:
			inv.set_item(inv.find_free_slot(), off)
			eq.slots[GameEnums.EquipSlot.OFF_HAND] = null
	return {"ok": true, "message": ""}


## Saca el objeto (o parte de la pila) para entregarlo fuera. Deshacer con give_back().
static func take(inv: Inventory, eq: Equipment, from: Vector2i, qty: int = -1) -> ItemInstance:
	if not _valid(eq, from) or qty == 0:
		return null
	var item: ItemInstance = item_at(inv, eq, from)
	if item == null:
		return null
	if qty > 0 and qty < item.quantity:
		item.quantity -= qty
		return item.duplicate_with_quantity(qty)
	_put(inv, eq, from, null)
	return item


static func give_back(inv: Inventory, eq: Equipment, from: Vector2i, item: ItemInstance) -> void:
	var left: ItemInstance = item_at(inv, eq, from)
	if left == null:
		_put(inv, eq, from, item)
	else:
		left.quantity += item.quantity
