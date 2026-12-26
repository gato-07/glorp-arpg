class_name Inventory
extends RefCounted

const COLS: int = 8
const ROWS: int = 5
const CAPACITY: int = 40

var slots: Array = []


func _init() -> void:
	slots.clear()
	for i: int in range(CAPACITY):
		slots.append(null)


func _is_valid_index(idx: int) -> bool:
	return idx >= 0 and idx < CAPACITY


func get_item(idx: int) -> ItemInstance:
	if not _is_valid_index(idx):
		return null
	return slots[idx] as ItemInstance


func set_item(idx: int, item: ItemInstance) -> void:
	if not _is_valid_index(idx):
		return
	slots[idx] = item


func find_free_slot() -> int:
	for i: int in range(CAPACITY):
		if slots[i] == null:
			return i
	return -1


func count_free_slots() -> int:
	var count: int = 0
	for i: int in range(CAPACITY):
		if slots[i] == null:
			count += 1
	return count


func add_item(item: ItemInstance) -> bool:
	if item == null or item.base_data == null or item.quantity <= 0:
		return false

	if not item.is_stackable():
		var free_idx: int = find_free_slot()
		if free_idx == -1:
			return false
		slots[free_idx] = item
		return true

	# Verificación atómica previa: sumar espacio en pilas compatibles + ranuras vacías.
	var max_stack: int = maxi(1, item.base_data.max_stack)
	var available: int = 0
	for i: int in range(CAPACITY):
		var existing: ItemInstance = slots[i] as ItemInstance
		if existing == null:
			available += max_stack
		elif existing.can_stack_with(item):
			available += max_stack - existing.quantity
		if available >= item.quantity:
			break

	if available < item.quantity:
		return false

	var remaining: int = item.quantity
	# 1) Rellenar pilas existentes compatibles
	for i: int in range(CAPACITY):
		if remaining <= 0:
			break
		var existing: ItemInstance = slots[i] as ItemInstance
		if existing != null and existing.can_stack_with(item):
			var space: int = max_stack - existing.quantity
			var to_add: int = mini(remaining, space)
			existing.quantity += to_add
			remaining -= to_add

	# 2) Distribuir sobrante en ranuras vacías
	var reused_original: bool = false
	for i: int in range(CAPACITY):
		if remaining <= 0:
			break
		if slots[i] == null:
			var chunk: int = mini(remaining, max_stack)
			if remaining == chunk and not reused_original:
				item.quantity = chunk
				slots[i] = item
				reused_original = true
			else:
				slots[i] = item.duplicate_with_quantity(chunk)
			remaining -= chunk

	return true


func remove_at(idx: int) -> ItemInstance:
	if not _is_valid_index(idx):
		return null
	var removed: ItemInstance = slots[idx] as ItemInstance
	slots[idx] = null
	return removed


func swap_or_merge(idx_a: int, idx_b: int) -> bool:
	if not _is_valid_index(idx_a) or not _is_valid_index(idx_b):
		return false
	if idx_a == idx_b:
		return false

	var a: ItemInstance = slots[idx_a] as ItemInstance
	var b: ItemInstance = slots[idx_b] as ItemInstance
	if a == null and b == null:
		return false

	if (
		a != null
		and b != null
		and a.is_stackable()
		and b.is_stackable()
		and a.base_data.id == b.base_data.id
		and a.rarity == b.rarity
	):
		var max_stack: int = maxi(1, b.base_data.max_stack)
		var space: int = max_stack - b.quantity
		if space > 0:
			var transfer: int = mini(a.quantity, space)
			b.quantity += transfer
			a.quantity -= transfer
			if a.quantity <= 0:
				slots[idx_a] = null
			return true
		if a.quantity >= max_stack and b.quantity >= max_stack:
			return false

	slots[idx_a] = b
	slots[idx_b] = a
	return true


func consume_one_at(idx: int) -> ItemInstance:
	if not _is_valid_index(idx):
		return null
	var item: ItemInstance = slots[idx] as ItemInstance
	if item == null or not item.is_consumable():
		return null
	var consumed: ItemInstance = item.duplicate_with_quantity(1)
	item.quantity -= 1
	if item.quantity <= 0:
		slots[idx] = null
	return consumed


func get_first_consumable_slot() -> int:
	for i: int in range(CAPACITY):
		var item: ItemInstance = slots[i] as ItemInstance
		if item != null and item.is_consumable():
			return i
	return -1
