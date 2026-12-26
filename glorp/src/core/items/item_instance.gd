class_name ItemInstance
extends RefCounted

static var _next_uid: int = 1

var uid: int = 0
var base_data: ItemData
var display_name: String = ""
var rarity: int = GameEnums.ItemRarity.COMMON
var item_level: int = 1
var quantity: int = 1
var affixes: Array[AffixData] = []
var unique_effect_text: String = ""


func _init() -> void:
	uid = _next_uid
	_next_uid += 1


func is_stackable() -> bool:
	return base_data != null and base_data.max_stack > 1


func can_stack_with(other: ItemInstance) -> bool:
	if other == null or not is_stackable() or not other.is_stackable():
		return false
	if base_data.id != other.base_data.id:
		return false
	if rarity != other.rarity:
		return false
	return quantity < base_data.max_stack


func is_equippable() -> bool:
	if base_data == null:
		return false
	return (
		base_data.category == GameEnums.ItemCategory.WEAPON
		or base_data.category == GameEnums.ItemCategory.ARMOR
		or base_data.category == GameEnums.ItemCategory.ACCESSORY
	)


func is_consumable() -> bool:
	return base_data != null and base_data.category == GameEnums.ItemCategory.CONSUMABLE


func get_total_bonuses() -> StatBlock:
	var total := StatBlock.new()
	if base_data != null and base_data.base_bonuses != null:
		total.add_inplace(base_data.base_bonuses)
	for affix in affixes:
		if affix != null and affix.bonuses != null:
			total.add_inplace(affix.bonuses)
	return total


func duplicate_with_quantity(qty: int) -> ItemInstance:
	var copy := ItemInstance.new()
	copy.base_data = base_data
	copy.display_name = display_name
	copy.rarity = rarity
	copy.item_level = item_level
	copy.quantity = qty
	copy.unique_effect_text = unique_effect_text
	for a in affixes:
		copy.affixes.append(a)
	return copy


func get_tooltip_lines() -> Array[String]:
	var lines: Array[String] = []
	if base_data == null:
		return lines
	lines.append("%s (Niv. %d)" % [GameEnums.rarity_name(rarity), item_level])

	if base_data.category == GameEnums.ItemCategory.WEAPON:
		var hand_label := "1 Mano"
		if base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND:
			hand_label = "2 Manos"
		elif base_data.handedness == GameEnums.WeaponHandedness.OFFHAND_ONLY:
			hand_label = "Mano Secundaria"
		lines.append("Arma (%s) • %s" % [hand_label, GameEnums.damage_type_name(base_data.damage_type)])
		if base_data.base_max_damage > 0.0:
			lines.append("Ataque: %s" % GameEnums.attack_style_name(base_data.attack_style))
			lines.append("Daño base: %d-%d" % [int(round(base_data.base_min_damage)), int(round(base_data.base_max_damage))])
			lines.append("Vel. ataque: %.2f" % base_data.base_attack_speed)
	elif is_equippable():
		lines.append("Ranura: %s" % GameEnums.slot_name(base_data.equip_slot))

	if base_data.affinity_tree != "":
		lines.append("Afinidad: %s" % GameEnums.tree_display_name(base_data.affinity_tree))

	if base_data.base_armor > 0.0:
		lines.append("Armadura base: %d" % int(round(base_data.base_armor)))

	if is_consumable():
		if base_data.heal_hp > 0.0:
			lines.append("Restaura %d de Vida" % int(round(base_data.heal_hp)))
		if base_data.restore_mana > 0.0:
			lines.append("Restaura %d de Maná" % int(round(base_data.restore_mana)))

	if is_stackable():
		lines.append("Cantidad: %d/%d" % [quantity, base_data.max_stack])

	var bonus_lines: Array[String] = get_total_bonuses().get_summary_lines()
	for bl in bonus_lines:
		lines.append(bl)

	if unique_effect_text != "":
		lines.append("★ " + unique_effect_text)

	if base_data.description != "":
		lines.append(base_data.description)
	return lines
