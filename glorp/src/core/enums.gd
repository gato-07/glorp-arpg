class_name GameEnums
extends RefCounted

enum DamageType {
	PHYSICAL,
	WHITE_MAGIC,
	DARK_MAGIC,
	BIZARRE_TECH,
}

enum ItemCategory {
	WEAPON,
	ARMOR,
	ACCESSORY,
	CONSUMABLE,
	MATERIAL,
}

enum ItemRarity {
	COMMON,
	MAGIC,
	RARE,
	UNIQUE,
}

enum EquipSlot {
	HEAD,
	CHEST,
	HANDS,
	FEET,
	AMULET,
	RING_1,
	RING_2,
	RELIC,
	MAIN_HAND,
	OFF_HAND,
	BELT,
	CLOAK,
}

enum WeaponHandedness {
	NONE,
	ONE_HAND,
	TWO_HAND,
	OFFHAND_ONLY,
}

enum WeaponAttackStyle {
	SWING,
	THRUST,
	PROJECTILE,
	BURST_SHOT,
	BEAM,
	BOOMERANG,
	NOVA_SLAM,
}

enum ZoneType {
	HUB,
	OVERWORLD,
	ASHEN_FOUNDRY,
	CRYSTAL_GLACIER,
	DUNGEON_BOSS,
	VOLT_MARSH,
	BONE_CLOCKWORK,
	ASHFROST_PASS,
	DROWNED_RAILS,
	GLASS_DUNES,
	AMBER_HIVE,
	ENDLESS_ARCHIVE,
}


static func rarity_color(rarity: int) -> Color:
	match rarity:
		ItemRarity.COMMON:
			return Color("#E8E8E8")
		ItemRarity.MAGIC:
			return Color("#5B9BFF")
		ItemRarity.RARE:
			return Color("#FFD94A")
		ItemRarity.UNIQUE:
			return Color("#FF8C2E")
		_:
			return Color("#E8E8E8")


static func rarity_name(rarity: int) -> String:
	match rarity:
		ItemRarity.COMMON:
			return "Común"
		ItemRarity.MAGIC:
			return "Mágico"
		ItemRarity.RARE:
			return "Raro"
		ItemRarity.UNIQUE:
			return "Único"
		_:
			return "Común"


static func slot_name(slot: int) -> String:
	match slot:
		EquipSlot.HEAD:
			return "Casco"
		EquipSlot.CHEST:
			return "Pechera"
		EquipSlot.HANDS:
			return "Guantes"
		EquipSlot.FEET:
			return "Botas"
		EquipSlot.AMULET:
			return "Amuleto"
		EquipSlot.RING_1:
			return "Anillo 1"
		EquipSlot.RING_2:
			return "Anillo 2"
		EquipSlot.RELIC:
			return "Reliquia"
		EquipSlot.MAIN_HAND:
			return "Mano Princ."
		EquipSlot.OFF_HAND:
			return "Mano Sec."
		EquipSlot.BELT:
			return "Cinturón"
		EquipSlot.CLOAK:
			return "Capa"
		_:
			return "Ranura"


static func damage_type_name(dt: int) -> String:
	match dt:
		DamageType.PHYSICAL:
			return "Físico"
		DamageType.WHITE_MAGIC:
			return "Magia Blanca"
		DamageType.DARK_MAGIC:
			return "Magia Oscura"
		DamageType.BIZARRE_TECH:
			return "Tech Bizarra"
		_:
			return "Físico"


static func damage_type_color(dt: int) -> Color:
	match dt:
		DamageType.PHYSICAL:
			return Color("#E0D8C8")
		DamageType.WHITE_MAGIC:
			return Color("#FFF3A8")
		DamageType.DARK_MAGIC:
			return Color("#B46BFF")
		DamageType.BIZARRE_TECH:
			return Color("#42F5E6")
		_:
			return Color("#E0D8C8")


static func attack_style_name(style: int) -> String:
	match style:
		WeaponAttackStyle.SWING:
			return "Corte"
		WeaponAttackStyle.THRUST:
			return "Estocada"
		WeaponAttackStyle.PROJECTILE:
			return "Proyectil"
		WeaponAttackStyle.BURST_SHOT:
			return "Escopeta"
		WeaponAttackStyle.BEAM:
			return "Rayo"
		WeaponAttackStyle.BOOMERANG:
			return "Búmeran"
		WeaponAttackStyle.NOVA_SLAM:
			return "Impacto Sísmico"
		_:
			return "Corte"


static func tree_display_name(tree_id: String) -> String:
	match tree_id:
		"cleric":
			return "Clérigo"
		"mage":
			return "Mago"
		"warlock":
			return "Brujo"
		"engineer":
			return "Ingeniero"
		"ninja":
			return "Ninja"
		"orc":
			return "Orco"
		"":
			return "Universal"
		_:
			return tree_id.capitalize()
