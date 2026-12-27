class_name Equipment
extends RefCounted

var slots: Dictionary = {}
## Nivel de quien lo lleva: lo fija GameState. El simulador y las pruebas pueden dejarlo sin límite.
var wearer_level: int = 9999


func _init() -> void:
	slots = {
		GameEnums.EquipSlot.HEAD: null,
		GameEnums.EquipSlot.CHEST: null,
		GameEnums.EquipSlot.HANDS: null,
		GameEnums.EquipSlot.FEET: null,
		GameEnums.EquipSlot.AMULET: null,
		GameEnums.EquipSlot.RING_1: null,
		GameEnums.EquipSlot.RING_2: null,
		GameEnums.EquipSlot.RELIC: null,
		GameEnums.EquipSlot.MAIN_HAND: null,
		GameEnums.EquipSlot.OFF_HAND: null,
		GameEnums.EquipSlot.BELT: null,
		GameEnums.EquipSlot.CLOAK: null,
	}


func get_item(slot: int) -> ItemInstance:
	var val: Variant = slots.get(slot, null)
	if val == null:
		return null
	return val as ItemInstance


func is_offhand_blocked_by_two_hand() -> bool:
	var main_item: ItemInstance = get_item(GameEnums.EquipSlot.MAIN_HAND)
	return (
		main_item != null
		and main_item.base_data != null
		and main_item.base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND
	)


func get_default_slot_for(item: ItemInstance) -> int:
	if item == null or item.base_data == null or not item.is_equippable():
		return -1

	if item.base_data.category == GameEnums.ItemCategory.WEAPON:
		match item.base_data.handedness:
			GameEnums.WeaponHandedness.TWO_HAND:
				return GameEnums.EquipSlot.MAIN_HAND
			GameEnums.WeaponHandedness.OFFHAND_ONLY:
				return GameEnums.EquipSlot.OFF_HAND
			GameEnums.WeaponHandedness.ONE_HAND:
				var main_item: ItemInstance = get_item(GameEnums.EquipSlot.MAIN_HAND)
				var off_item: ItemInstance = get_item(GameEnums.EquipSlot.OFF_HAND)
				if (
					main_item != null
					and not is_offhand_blocked_by_two_hand()
					and off_item == null
				):
					return GameEnums.EquipSlot.OFF_HAND
				return GameEnums.EquipSlot.MAIN_HAND
			_:
				return item.base_data.equip_slot

	if (
		item.base_data.equip_slot == GameEnums.EquipSlot.RING_1
		or item.base_data.equip_slot == GameEnums.EquipSlot.RING_2
	):
		if (
			get_item(GameEnums.EquipSlot.RING_1) != null
			and get_item(GameEnums.EquipSlot.RING_2) == null
		):
			return GameEnums.EquipSlot.RING_2
		return GameEnums.EquipSlot.RING_1

	return item.base_data.equip_slot


func can_equip_in_slot(item: ItemInstance, slot: int) -> bool:
	if item == null or item.base_data == null or not item.is_equippable():
		return false
	if not slots.has(slot):
		return false

	if item.base_data.category == GameEnums.ItemCategory.WEAPON:
		match item.base_data.handedness:
			GameEnums.WeaponHandedness.TWO_HAND:
				return slot == GameEnums.EquipSlot.MAIN_HAND
			GameEnums.WeaponHandedness.OFFHAND_ONLY:
				return slot == GameEnums.EquipSlot.OFF_HAND
			GameEnums.WeaponHandedness.ONE_HAND:
				return (
					slot == GameEnums.EquipSlot.MAIN_HAND
					or slot == GameEnums.EquipSlot.OFF_HAND
				)
			_:
				return false

	if (
		item.base_data.equip_slot == GameEnums.EquipSlot.RING_1
		or item.base_data.equip_slot == GameEnums.EquipSlot.RING_2
	):
		return (
			slot == GameEnums.EquipSlot.RING_1
			or slot == GameEnums.EquipSlot.RING_2
		)

	return item.base_data.equip_slot == slot


func equip_from_inventory(inv: Inventory, inv_index: int, target_slot: int = -1) -> Dictionary:
	if inv == null:
		return {"ok": false, "message": "Inventario inválido"}

	var item: ItemInstance = inv.get_item(inv_index)
	if item == null:
		return {"ok": false, "message": "Ranura vacía"}
	if not item.is_equippable():
		return {"ok": false, "message": "Este objeto no se puede equipar"}

	var too_low: String = item.level_block(wearer_level)
	if too_low != "":
		return {"ok": false, "message": too_low}

	var slot: int = target_slot if target_slot >= 0 else get_default_slot_for(item)
	if not can_equip_in_slot(item, slot):
		return {"ok": false, "message": "No se puede equipar en esta ranura"}

	var old_main: ItemInstance = get_item(GameEnums.EquipSlot.MAIN_HAND)
	var old_off: ItemInstance = get_item(GameEnums.EquipSlot.OFF_HAND)

	# Liberamos temporalmente inv_index para calcular con exactitud el espacio disponible.
	inv.set_item(inv_index, null)

	# Caso A: Equipar arma de 2 manos en MAIN_HAND
	if (
		slot == GameEnums.EquipSlot.MAIN_HAND
		and item.base_data.category == GameEnums.ItemCategory.WEAPON
		and item.base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND
	):
		if old_main != null and old_off != null:
			# Necesitamos inv_index + 1 ranura libre adicional (2 en total con inv_index vacío).
			if inv.count_free_slots() < 2:
				inv.set_item(inv_index, item)
				return {
					"ok": false,
					"message": "Espacio insuficiente para desequipar ambas manos",
				}
			inv.set_item(inv_index, old_main)
			var extra_slot: int = inv.find_free_slot()
			inv.set_item(extra_slot, old_off)
		elif old_main != null:
			inv.set_item(inv_index, old_main)
		elif old_off != null:
			inv.set_item(inv_index, old_off)

		slots[GameEnums.EquipSlot.MAIN_HAND] = item
		slots[GameEnums.EquipSlot.OFF_HAND] = null
		return {"ok": true, "message": "Equipado: %s" % item.display_name}

	# Caso B: Equipar en OFF_HAND cuando MAIN_HAND tiene arma de 2 manos
	if slot == GameEnums.EquipSlot.OFF_HAND and is_offhand_blocked_by_two_hand():
		inv.set_item(inv_index, old_main)
		slots[GameEnums.EquipSlot.MAIN_HAND] = null
		slots[GameEnums.EquipSlot.OFF_HAND] = item
		return {"ok": true, "message": "Equipado: %s" % item.display_name}

	# Caso C: Intercambio estándar 1 a 1
	var prev: ItemInstance = get_item(slot)
	inv.set_item(inv_index, prev)
	slots[slot] = item
	return {"ok": true, "message": "Equipado: %s" % item.display_name}


func unequip_to_inventory(inv: Inventory, slot: int) -> bool:
	if inv == null or not slots.has(slot):
		return false
	var item: ItemInstance = get_item(slot)
	if item == null:
		return false
	var free_idx: int = inv.find_free_slot()
	if free_idx == -1:
		return false
	inv.set_item(free_idx, item)
	slots[slot] = null
	return true


func get_total_stat_bonuses() -> StatBlock:
	var total: StatBlock = StatBlock.new()
	for slot_key: Variant in slots.keys():
		var item: ItemInstance = slots.get(slot_key, null) as ItemInstance
		if item != null:
			total.add_inplace(item.get_total_bonuses())
	return total


func _is_attack_weapon(item: ItemInstance) -> bool:
	return (
		item != null
		and item.base_data != null
		and item.base_data.category == GameEnums.ItemCategory.WEAPON
		and item.base_data.handedness != GameEnums.WeaponHandedness.OFFHAND_ONLY
		and item.base_data.base_max_damage > 0.0
	)


## Lo que aportan las armas y la armadura puestas, ya escalado por el nivel de cada pieza.
## `bonus_weight` multiplica lo que atributos y bonos suman a cada golpe (ver ItemScaling).
func get_weapon_summary() -> Dictionary:
	var total_armor: float = 0.0
	for slot_key: Variant in slots.keys():
		var equipped: ItemInstance = slots.get(slot_key, null) as ItemInstance
		if equipped != null and equipped.base_data != null:
			total_armor += equipped.armor()

	var main_item: ItemInstance = get_item(GameEnums.EquipSlot.MAIN_HAND)
	var off_item: ItemInstance = get_item(GameEnums.EquipSlot.OFF_HAND)
	var main_weapon: ItemInstance = main_item if _is_attack_weapon(main_item) else null
	var off_weapon: ItemInstance = off_item if _is_attack_weapon(off_item) else null

	if main_weapon == null and off_weapon == null:
		return {
			"min_damage": 11.0,
			"max_damage": 19.0,
			"attack_speed": 1.15,
			"bonus_weight": 1.0,
			"armor": total_armor,
			"dual_wield": false,
			"two_hand": false,
			"damage_type": GameEnums.DamageType.PHYSICAL,
			"attack_style": GameEnums.WeaponAttackStyle.SWING,
			"affinity_tree": "",
		}

	if (
		main_weapon != null
		and main_weapon.base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND
	):
		var m_two: ItemData = main_weapon.base_data
		var two_hit: Vector2 = main_weapon.damage_range()
		return {
			"min_damage": two_hit.x,
			"max_damage": two_hit.y,
			"attack_speed": m_two.base_attack_speed,
			"bonus_weight": ItemScaling.bonus_weight(m_two.base_attack_speed, true),
			"armor": total_armor,
			"dual_wield": false,
			"two_hand": true,
			"damage_type": m_two.damage_type,
			"attack_style": m_two.attack_style,
			"affinity_tree": m_two.affinity_tree,
		}

	if main_weapon != null and off_weapon != null:
		var m_data: ItemData = main_weapon.base_data
		var o_data: ItemData = off_weapon.base_data
		var hit: Vector2 = main_weapon.damage_range() + off_weapon.damage_range() * ItemScaling.DUAL_SHARE
		return {
			"min_damage": hit.x,
			"max_damage": hit.y,
			"attack_speed": (m_data.base_attack_speed + o_data.base_attack_speed) * 0.5,
			# 0,15: lo que acelera llevar dos armas (StatCalculator)
			"bonus_weight": ItemScaling.bonus_weight((m_data.base_attack_speed + o_data.base_attack_speed) * 0.5 + 0.15, true),
			"armor": total_armor,
			"dual_wield": true,
			"two_hand": false,
			"damage_type": m_data.damage_type,
			"attack_style": m_data.attack_style,
			"affinity_tree": m_data.affinity_tree,
		}

	return _one_hand_summary(main_weapon if main_weapon != null else off_weapon, total_armor)


## Lo mismo para el arma de una sola mano, como si fuera la única. Vacío si esa mano no ataca.
func get_hand_summary(slot: int) -> Dictionary:
	if not is_dual_wielding():
		return get_weapon_summary() if attack_slot(slot) == slot else {}
	if slot != GameEnums.EquipSlot.MAIN_HAND and slot != GameEnums.EquipSlot.OFF_HAND:
		return {}
	return _one_hand_summary(get_item(slot), float(get_weapon_summary()["armor"]))


## Dos armas de una mano que atacan, cada una con su botón.
func is_dual_wielding() -> bool:
	return (
		_is_attack_weapon(get_item(GameEnums.EquipSlot.MAIN_HAND))
		and _is_attack_weapon(get_item(GameEnums.EquipSlot.OFF_HAND))
		and not is_offhand_blocked_by_two_hand()
	)


## Mano que ataca al pulsar el botón de `slot`, o -1 si ese botón no ataca. El de la principal sirve
## siempre: con el arma de la otra mano si es la única, o con los puños.
func attack_slot(slot: int) -> int:
	var off_armed: bool = _is_attack_weapon(get_item(GameEnums.EquipSlot.OFF_HAND)) and not is_offhand_blocked_by_two_hand()
	if slot == GameEnums.EquipSlot.OFF_HAND:
		return slot if off_armed else -1
	if slot != GameEnums.EquipSlot.MAIN_HAND:
		return -1
	return GameEnums.EquipSlot.OFF_HAND if off_armed and not _is_attack_weapon(get_item(slot)) else slot


func _one_hand_summary(weapon: ItemInstance, total_armor: float) -> Dictionary:
	var a_data: ItemData = weapon.base_data
	var one_hit: Vector2 = weapon.damage_range()
	return {
		"min_damage": one_hit.x,
		"max_damage": one_hit.y,
		"attack_speed": a_data.base_attack_speed,
		"bonus_weight": ItemScaling.bonus_weight(a_data.base_attack_speed, false),
		"armor": total_armor,
		"dual_wield": false,
		"two_hand": false,
		"damage_type": a_data.damage_type,
		"attack_style": a_data.attack_style,
		"affinity_tree": a_data.affinity_tree,
	}
