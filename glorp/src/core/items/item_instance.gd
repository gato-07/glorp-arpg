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
## Semilla de las variaciones de aspecto de esta pieza concreta (ver ItemArt)
var visual_seed: int = 0


func _init() -> void:
	uid = _next_uid
	_next_uid += 1
	visual_seed = randi() & 0x7FFFFFFF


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


## Nivel que hace falta para empuñarlo. Solo lo piden las armas (también las de mano secundaria).
func required_level() -> int:
	return item_level if base_data != null and base_data.category == GameEnums.ItemCategory.WEAPON else 1


## Motivo por el que alguien de ese nivel no puede equiparlo; "" si puede.
func level_block(player_level: int) -> String:
	return "Necesitas nivel %d para usar esta arma" % required_level() if player_level < required_level() else ""


func is_quest() -> bool:
	return base_data != null and base_data.quest


func is_consumable() -> bool:
	return base_data != null and base_data.category == GameEnums.ItemCategory.CONSUMABLE


## Daño mínimo y máximo de esta pieza a su nivel.
func damage_range() -> Vector2:
	return ItemScaling.damage_range(base_data, item_level) if base_data != null else Vector2.ZERO


## Daño por segundo del arma sola, sin atributos ni bonos.
func weapon_dps() -> float:
	return ItemScaling.weapon_dps(base_data, item_level) if base_data != null and base_data.base_max_damage > 0.0 else 0.0


## Armadura propia de la pieza a su nivel (sin la que den los bonos).
func armor() -> float:
	return ItemScaling.armor(base_data, item_level) if base_data != null else 0.0


func get_total_bonuses() -> StatBlock:
	var total := StatBlock.new()
	if base_data != null and base_data.base_bonuses != null:
		total.add_inplace(ItemScaling.base_bonuses(base_data, item_level))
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
	copy.visual_seed = visual_seed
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
			var hit: Vector2 = damage_range()
			lines.append("Daño base: %d-%d" % [int(hit.x), int(hit.y)])
			lines.append("Vel. ataque: %.2f" % base_data.base_attack_speed)
			lines.append("DPS del arma: %d" % int(roundf(weapon_dps())))
	elif is_equippable():
		lines.append("Ranura: %s" % GameEnums.slot_name(base_data.equip_slot))

	if base_data.affinity_tree != "":
		lines.append("Afinidad: %s" % GameEnums.tree_display_name(base_data.affinity_tree))

	if base_data.base_armor > 0.0:
		lines.append("Armadura base: %d" % int(armor()))

	if is_consumable():
		if base_data.heal_hp > 0.0:
			lines.append("Restaura %d de Vida" % int(round(base_data.heal_hp)))
		if base_data.restore_mana > 0.0:
			lines.append("Restaura %d de Maná" % int(round(base_data.restore_mana)))
		lines.append_array(base_data.get_use_lines())

	if is_stackable():
		lines.append("Cantidad: %d/%d" % [quantity, base_data.max_stack])

	var bonuses: StatBlock = get_total_bonuses()
	for bl in bonuses.get_summary_lines():
		lines.append(bl)
	# Un «+13 Daño Físico» suma bastante más de 13 al golpe de arma: aquí se dice cuánto.
	var on_hit: float = ItemScaling.hit_bonus(bonuses) if is_equippable() else 0.0
	if roundf(on_hit) != 0.0:
		lines.append("Total: %+d de daño por golpe de arma" % int(roundf(on_hit)))

	if unique_effect_text != "":
		lines.append("★ " + unique_effect_text)

	if base_data.description != "":
		lines.append(base_data.description)
	return lines


func to_dict() -> Dictionary:
	var affix_list: Array = []
	for a: AffixData in affixes:
		affix_list.append({
			"id": a.id, "name": a.display_name, "prefix": a.is_prefix, "school": a.school,
			"text": a.summary_text, "bonuses": a.bonuses.to_dict(),
		})
	return {
		"id": base_data.id if base_data != null else "", "name": display_name, "rarity": rarity,
		"level": item_level, "qty": quantity, "unique": unique_effect_text, "look": visual_seed, "affixes": affix_list,
		"v": ItemScaling.VERSION,
	}


## Devuelve null si el objeto base ya no existe en el catálogo.
static func from_dict(d: Dictionary) -> ItemInstance:
	var base: ItemData = ItemDatabase.get_item_data(str(d.get("id", "")))
	if base == null:
		return null
	var it := ItemInstance.new()
	it.base_data = base
	it.display_name = str(d.get("name", base.display_name))
	it.rarity = int(d.get("rarity", 0))
	it.item_level = maxi(1, int(d.get("level", 1)))
	it.quantity = clampi(int(d.get("qty", 1)), 1, maxi(1, base.max_stack))
	it.unique_effect_text = str(d.get("unique", ""))
	it.visual_seed = int(d.get("look", 0))
	for raw: Variant in (d.get("affixes", []) as Array):
		var ad: Dictionary = raw as Dictionary
		var a := AffixData.new()
		a.id = str(ad.get("id", ""))
		a.display_name = str(ad.get("name", ""))
		a.is_prefix = bool(ad.get("prefix", true))
		a.school = int(ad.get("school", 0))
		a.summary_text = str(ad.get("text", ""))
		a.bonuses = StatBlock.from_dict(ad.get("bonuses", {}) as Dictionary)
		it.affixes.append(a)
	if not d.has("v"):
		ItemScaling.rescale_legacy(it)
	return it
