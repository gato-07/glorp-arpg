class_name ItemDatabase
extends RefCounted

static var _items: Dictionary = {}
static var _initialized: bool = false
static var _unique_templates: Array[Dictionary] = []


static func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_register_default_items()


static func _make_weapon(
	id: String,
	display_name: String,
	description: String,
	icon_id: String,
	handedness: int,
	equip_slot: int,
	min_dmg: float,
	max_dmg: float,
	atk_speed: float,
	armor: float,
	dmg_type: int,
	bonuses: StatBlock,
	attack_style: int = GameEnums.WeaponAttackStyle.SWING,
	affinity_tree: String = ""
) -> ItemData:
	var d: ItemData = ItemData.new()
	d.id = id
	d.display_name = display_name
	d.description = description
	d.icon_id = icon_id
	d.category = GameEnums.ItemCategory.WEAPON
	d.equip_slot = equip_slot
	d.handedness = handedness
	d.attack_style = attack_style
	d.affinity_tree = affinity_tree
	d.max_stack = 1
	d.base_min_damage = min_dmg
	d.base_max_damage = max_dmg
	d.base_attack_speed = atk_speed
	d.base_armor = armor
	d.damage_type = dmg_type
	d.base_bonuses = bonuses if bonuses != null else StatBlock.new()
	return d


static func _make_gear(
	id: String,
	display_name: String,
	description: String,
	icon_id: String,
	category: int,
	equip_slot: int,
	armor: float,
	bonuses: StatBlock,
	affinity_tree: String = ""
) -> ItemData:
	var d: ItemData = ItemData.new()
	d.id = id
	d.display_name = display_name
	d.description = description
	d.icon_id = icon_id
	d.category = category
	d.equip_slot = equip_slot
	d.handedness = GameEnums.WeaponHandedness.NONE
	d.affinity_tree = affinity_tree
	d.max_stack = 1
	d.base_armor = armor
	d.base_bonuses = bonuses if bonuses != null else StatBlock.new()
	return d


static func _register(item: ItemData) -> void:
	var band: Array = ZONE_BANDS.get(item.id, [1, 6])
	item.min_tier = band[0]
	item.max_tier = band[1]
	ItemScaling.normalize(item)
	_items[item.id] = item


static func _register_default_items() -> void:
	# --- Armas: SWING ---
	var b_iron: StatBlock = StatBlock.new()
	b_iron.strength = 1
	_register(_make_weapon(
		"iron_blade_1h",
		"Hoja de Hierro",
		"Espada normal. En 2711, eso ya es una rareza.",
		"iron_blade_1h",
		GameEnums.WeaponHandedness.ONE_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		22.0, 35.0, 1.15, 0.0,
		GameEnums.DamageType.PHYSICAL,
		b_iron,
		GameEnums.WeaponAttackStyle.SWING,
		""
	))

	var b_great: StatBlock = StatBlock.new()
	b_great.strength = 3
	b_great.flat_hp = 15.0
	_register(_make_weapon(
		"greatsword_2h",
		"Espadón de Vanguardia",
		"Parte corazas, mesas y conversaciones.",
		"greatsword_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		49.0, 78.0, 0.85, 0.0,
		GameEnums.DamageType.PHYSICAL,
		b_great,
		GameEnums.WeaponAttackStyle.SWING,
		"orc"
	))

	var b_solar: StatBlock = StatBlock.new()
	b_solar.white_magic = 2
	b_solar.flat_white_damage = 3.0
	_register(_make_weapon(
		"solar_mace_1h",
		"Maza de Aether",
		"Brilla tibia. Se cree que era una lámpara de noche.",
		"solar_mace_1h",
		GameEnums.WeaponHandedness.ONE_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		24.0, 40.0, 1.08, 0.0,
		GameEnums.DamageType.WHITE_MAGIC,
		b_solar,
		GameEnums.WeaponAttackStyle.SWING,
		"cleric"
	))

	var b_katana: StatBlock = StatBlock.new()
	b_katana.dexterity = 2
	b_katana.dark_magic = 2
	b_katana.crit_chance_bonus = 0.04
	b_katana.flat_dark_damage = 4.0
	_register(_make_weapon(
		"katana_shadow_1h",
		"Katana del Crepúsculo",
		"No hace ruido. Se lo pidieron por favor.",
		"katana_shadow_1h",
		GameEnums.WeaponHandedness.ONE_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		24.0, 40.0, 1.38, 0.0,
		GameEnums.DamageType.DARK_MAGIC,
		b_katana,
		GameEnums.WeaponAttackStyle.SWING,
		"ninja"
	))

	var b_war_axe: StatBlock = StatBlock.new()
	b_war_axe.strength = 4
	b_war_axe.vitality = 1
	b_war_axe.flat_physical_damage = 6.0
	b_war_axe.life_leech_bonus = 0.03
	_register(_make_weapon(
		"war_axe_orc_2h",
		"Gran Hacha de Sangre",
		"Aúlla al partir escudos. Nadie le ha dicho que pare.",
		"war_axe_orc_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		57.0, 92.0, 0.80, 0.0,
		GameEnums.DamageType.PHYSICAL,
		b_war_axe,
		GameEnums.WeaponAttackStyle.SWING,
		"orc"
	))

	# --- Armas: THRUST ---
	var b_void_dag: StatBlock = StatBlock.new()
	b_void_dag.dark_magic = 2
	b_void_dag.crit_chance_bonus = 0.025
	b_void_dag.flat_dark_damage = 3.0
	_register(_make_weapon(
		"void_dagger_1h",
		"Daga del Vacío",
		"Susurra al cortar. Casi todo son quejas.",
		"void_dagger_1h",
		GameEnums.WeaponHandedness.ONE_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		19.0, 30.0, 1.45, 0.0,
		GameEnums.DamageType.DARK_MAGIC,
		b_void_dag,
		GameEnums.WeaponAttackStyle.THRUST,
		"ninja"
	))

	var b_halberd: StatBlock = StatBlock.new()
	b_halberd.bizarre_tech = 4
	b_halberd.flat_tech_damage = 6.0
	b_halberd.tech_proc_bonus = 0.06
	_register(_make_weapon(
		"coil_halberd_2h",
		"Alabarda de Bobina",
		"Palo largo con enchufe. El enchufe eres tú.",
		"coil_halberd_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		46.0, 76.0, 0.90, 0.0,
		GameEnums.DamageType.BIZARRE_TECH,
		b_halberd,
		GameEnums.WeaponAttackStyle.THRUST,
		"engineer"
	))

	var b_rapier: StatBlock = StatBlock.new()
	b_rapier.white_magic = 2
	b_rapier.intelligence = 2
	b_rapier.flat_white_damage = 4.0
	b_rapier.crit_chance_bonus = 0.03
	_register(_make_weapon(
		"astral_rapier_1h",
		"Estoque de Aether",
		"Aguja de cristal. Cose poco y agujerea mucho.",
		"astral_rapier_1h",
		GameEnums.WeaponHandedness.ONE_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		22.0, 38.0, 1.34, 0.0,
		GameEnums.DamageType.WHITE_MAGIC,
		b_rapier,
		GameEnums.WeaponAttackStyle.THRUST,
		"mage"
	))

	# --- Armas: PROJECTILE ---
	var b_shuriken: StatBlock = StatBlock.new()
	b_shuriken.dexterity = 3
	b_shuriken.flat_physical_damage = 3.0
	b_shuriken.attack_speed_bonus = 0.08
	b_shuriken.crit_chance_bonus = 0.04
	_register(_make_weapon(
		"shuriken_pouch_1h",
		"Sello de Shurikens",
		"Estrellas plegables. Desplegarlas ya es otra historia.",
		"shuriken_pouch_1h",
		GameEnums.WeaponHandedness.ONE_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		19.0, 32.0, 1.55, 0.0,
		GameEnums.DamageType.PHYSICAL,
		b_shuriken,
		GameEnums.WeaponAttackStyle.PROJECTILE,
		"ninja"
	))

	var b_arcane_staff: StatBlock = StatBlock.new()
	b_arcane_staff.intelligence = 4
	b_arcane_staff.white_magic = 4
	b_arcane_staff.flat_white_damage = 7.0
	b_arcane_staff.flat_mana = 24.0
	_register(_make_weapon(
		"arcane_staff_2h",
		"Báculo del Astrolabio",
		"Los aros giran y sale luz. No hay manual.",
		"arcane_staff_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		40.0, 65.0, 0.96, 0.0,
		GameEnums.DamageType.WHITE_MAGIC,
		b_arcane_staff,
		GameEnums.WeaponAttackStyle.PROJECTILE,
		"mage"
	))

	var b_void_wand: StatBlock = StatBlock.new()
	b_void_wand.dark_magic = 3
	b_void_wand.intelligence = 2
	b_void_wand.flat_dark_damage = 5.0
	b_void_wand.cooldown_reduction_bonus = 0.04
	_register(_make_weapon(
		"void_wand_1h",
		"Varita de Entropía",
		"Dardos morados que quitan las ganas de todo.",
		"void_wand_1h",
		GameEnums.WeaponHandedness.ONE_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		22.0, 38.0, 1.25, 0.0,
		GameEnums.DamageType.DARK_MAGIC,
		b_void_wand,
		GameEnums.WeaponAttackStyle.PROJECTILE,
		"warlock"
	))

	var b_tesla: StatBlock = StatBlock.new()
	b_tesla.bizarre_tech = 2
	b_tesla.tech_proc_bonus = 0.05
	b_tesla.flat_tech_damage = 3.0
	_register(_make_weapon(
		"tesla_baton_1h",
		"Porra Tesla",
		"Zumba con electricidad de segunda mano.",
		"tesla_baton_1h",
		GameEnums.WeaponHandedness.ONE_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		22.0, 38.0, 1.22, 0.0,
		GameEnums.DamageType.BIZARRE_TECH,
		b_tesla,
		GameEnums.WeaponAttackStyle.PROJECTILE,
		"engineer"
	))

	# --- Armas: BURST_SHOT ---
	var b_shotgun: StatBlock = StatBlock.new()
	b_shotgun.bizarre_tech = 4
	b_shotgun.flat_tech_damage = 7.0
	b_shotgun.tech_proc_bonus = 0.08
	b_shotgun.crit_chance_bonus = 0.03
	_register(_make_weapon(
		"scrap_shotgun_2h",
		"Trabuco de Bobina Rota",
		"Escupe metralla con corriente. Apunta hacia allá.",
		"scrap_shotgun_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		51.0, 84.0, 0.78, 0.0,
		GameEnums.DamageType.BIZARRE_TECH,
		b_shotgun,
		GameEnums.WeaponAttackStyle.BURST_SHOT,
		"engineer"
	))

	var b_blunder: StatBlock = StatBlock.new()
	b_blunder.strength = 3
	b_blunder.vitality = 2
	b_blunder.flat_physical_damage = 7.0
	_register(_make_weapon(
		"ember_blunderbuss_2h",
		"Cañón de Escoria",
		"Dispara bolas al rojo. La petanca, pero de lejos.",
		"ember_blunderbuss_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		59.0, 94.0, 0.72, 0.0,
		GameEnums.DamageType.PHYSICAL,
		b_blunder,
		GameEnums.WeaponAttackStyle.BURST_SHOT,
		"orc"
	))

	# --- Armas: BEAM ---
	var b_prism_beam: StatBlock = StatBlock.new()
	b_prism_beam.white_magic = 4
	b_prism_beam.intelligence = 3
	b_prism_beam.flat_white_damage = 6.0
	b_prism_beam.cooldown_reduction_bonus = 0.06
	_register(_make_weapon(
		"prism_emitter_2h",
		"Emisor Prismático",
		"Un rayo blanco que no se apaga. Se perdió el botón.",
		"prism_emitter_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		35.0, 54.0, 1.15, 0.0,
		GameEnums.DamageType.WHITE_MAGIC,
		b_prism_beam,
		GameEnums.WeaponAttackStyle.BEAM,
		"mage"
	))

	var b_void_siphon: StatBlock = StatBlock.new()
	b_void_siphon.dark_magic = 4
	b_void_siphon.intelligence = 3
	b_void_siphon.flat_dark_damage = 6.0
	b_void_siphon.life_leech_bonus = 0.04
	_register(_make_weapon(
		"void_siphon_2h",
		"Sifón Abisal",
		"Bebe energía ajena con una pajita de sombra.",
		"void_siphon_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		35.0, 57.0, 1.12, 0.0,
		GameEnums.DamageType.DARK_MAGIC,
		b_void_siphon,
		GameEnums.WeaponAttackStyle.BEAM,
		"warlock"
	))

	# --- Armas: BOOMERANG ---
	var b_saw_boom: StatBlock = StatBlock.new()
	b_saw_boom.bizarre_tech = 3
	b_saw_boom.dexterity = 2
	b_saw_boom.flat_tech_damage = 4.0
	b_saw_boom.tech_proc_bonus = 0.06
	_register(_make_weapon(
		"saw_boomerang_1h",
		"Búmeran de Sierra Tesla",
		"Corta y vuelve. Recogerlo es cosa de valientes.",
		"saw_boomerang_1h",
		GameEnums.WeaponHandedness.ONE_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		24.0, 40.0, 1.18, 0.0,
		GameEnums.DamageType.BIZARRE_TECH,
		b_saw_boom,
		GameEnums.WeaponAttackStyle.BOOMERANG,
		"engineer"
	))

	var b_chakram: StatBlock = StatBlock.new()
	b_chakram.dexterity = 3
	b_chakram.dark_magic = 2
	b_chakram.flat_dark_damage = 4.0
	b_chakram.crit_chance_bonus = 0.035
	_register(_make_weapon(
		"crescent_glaive_1h",
		"Chakram del Eclipse",
		"Siempre regresa. Nunca dice dónde ha estado.",
		"crescent_glaive_1h",
		GameEnums.WeaponHandedness.ONE_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		24.0, 40.0, 1.22, 0.0,
		GameEnums.DamageType.DARK_MAGIC,
		b_chakram,
		GameEnums.WeaponAttackStyle.BOOMERANG,
		"ninja"
	))

	# --- Armas: NOVA_SLAM ---
	var b_eclipse_ham: StatBlock = StatBlock.new()
	b_eclipse_ham.dark_magic = 4
	b_eclipse_ham.flat_dark_damage = 6.0
	b_eclipse_ham.life_leech_bonus = 0.02
	_register(_make_weapon(
		"eclipse_hammer_2h",
		"Martillo del Eclipse",
		"Obsidiana con sed. No la dejes junto a las plantas.",
		"eclipse_hammer_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		54.0, 86.0, 0.78, 0.0,
		GameEnums.DamageType.DARK_MAGIC,
		b_eclipse_ham,
		GameEnums.WeaponAttackStyle.NOVA_SLAM,
		"warlock"
	))

	var b_crag_maul: StatBlock = StatBlock.new()
	b_crag_maul.strength = 4
	b_crag_maul.vitality = 2
	b_crag_maul.flat_hp = 24.0
	b_crag_maul.flat_physical_damage = 6.0
	_register(_make_weapon(
		"crag_maul_2h",
		"Maza Sísmica de Guerra",
		"Hace cráteres. Para clavos existe otro martillo.",
		"crag_maul_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		62.0, 97.0, 0.72, 0.0,
		GameEnums.DamageType.PHYSICAL,
		b_crag_maul,
		GameEnums.WeaponAttackStyle.NOVA_SLAM,
		"orc"
	))

	var b_dawn_censer: StatBlock = StatBlock.new()
	b_dawn_censer.white_magic = 4
	b_dawn_censer.vitality = 2
	b_dawn_censer.flat_white_damage = 6.0
	b_dawn_censer.flat_hp = 22.0
	b_dawn_censer.res_dark = 0.06
	_register(_make_weapon(
		"dawn_censer_2h",
		"Incensario del Alba",
		"Cada golpe suelta una ola de luz y deja todo limpio.",
		"dawn_censer_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		49.0, 78.0, 0.84, 0.0,
		GameEnums.DamageType.WHITE_MAGIC,
		b_dawn_censer,
		GameEnums.WeaponAttackStyle.NOVA_SLAM,
		"cleric"
	))

	var b_scythe: StatBlock = StatBlock.new()
	b_scythe.dark_magic = 4
	b_scythe.strength = 2
	b_scythe.flat_dark_damage = 7.0
	b_scythe.life_leech_bonus = 0.04
	b_scythe.crit_chance_bonus = 0.04
	_register(_make_weapon(
		"grim_scythe_2h",
		"Guadaña de Cosecha",
		"Era para el trigo. El trigo de ahora se defiende.",
		"grim_scythe_2h",
		GameEnums.WeaponHandedness.TWO_HAND,
		GameEnums.EquipSlot.MAIN_HAND,
		54.0, 86.0, 0.82, 0.0,
		GameEnums.DamageType.DARK_MAGIC,
		b_scythe,
		GameEnums.WeaponAttackStyle.NOVA_SLAM,
		"warlock"
	))

	# --- Mano secundaria (solo off-hand) ---
	var b_buckler: StatBlock = StatBlock.new()
	b_buckler.vitality = 1
	b_buckler.white_magic = 1
	b_buckler.res_dark = 0.05
	_register(_make_weapon(
		"aether_buckler",
		"Broquel de Aether",
		"Tiene runas. Una dice «este lado hacia arriba».",
		"aether_buckler",
		GameEnums.WeaponHandedness.OFFHAND_ONLY,
		GameEnums.EquipSlot.OFF_HAND,
		0.0, 0.0, 1.0, 14.0,
		GameEnums.DamageType.WHITE_MAGIC,
		b_buckler,
		GameEnums.WeaponAttackStyle.SWING,
		"cleric"
	))

	var b_focus: StatBlock = StatBlock.new()
	b_focus.dark_magic = 3
	b_focus.intelligence = 2
	b_focus.flat_mana = 18.0
	b_focus.flat_dark_damage = 4.0
	_register(_make_weapon(
		"void_focus",
		"Orbe del Vacío",
		"Flota y concentra oscuridad. Pisapapeles no era.",
		"void_focus",
		GameEnums.WeaponHandedness.OFFHAND_ONLY,
		GameEnums.EquipSlot.OFF_HAND,
		0.0, 0.0, 1.0, 4.0,
		GameEnums.DamageType.DARK_MAGIC,
		b_focus,
		GameEnums.WeaponAttackStyle.SWING,
		"warlock"
	))

	var b_cap_shield: StatBlock = StatBlock.new()
	b_cap_shield.bizarre_tech = 2
	b_cap_shield.res_tech = 0.06
	b_cap_shield.cooldown_reduction_bonus = 0.04
	_register(_make_weapon(
		"capacitor_shield",
		"Escudo Condensador",
		"Guarda los golpes en frascos. Por si hacen falta.",
		"capacitor_shield",
		GameEnums.WeaponHandedness.OFFHAND_ONLY,
		GameEnums.EquipSlot.OFF_HAND,
		0.0, 0.0, 1.0, 18.0,
		GameEnums.DamageType.BIZARRE_TECH,
		b_cap_shield,
		GameEnums.WeaponAttackStyle.SWING,
		"engineer"
	))

	# --- Armaduras ---
	var b_vest: StatBlock = StatBlock.new()
	b_vest.vitality = 1
	b_vest.flat_hp = 12.0
	_register(_make_gear(
		"vanguard_vest",
		"Jubón de Vanguardia",
		"Cuero para la lluvia de Petrichor. Encoge con la risa.",
		"vanguard_vest",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.CHEST,
		18.0,
		b_vest
	))

	var b_helm: StatBlock = StatBlock.new()
	b_helm.vitality = 1
	b_helm.res_physical = 0.04
	_register(_make_gear(
		"petrichor_helm",
		"Yelmo de Petrichor",
		"Sellado contra esporas, lluvia ácida y opiniones.",
		"petrichor_helm",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.HEAD,
		11.0,
		b_helm
	))

	var b_spore: StatBlock = StatBlock.new()
	b_spore.vitality = 2
	b_spore.strength = 1
	b_spore.res_dark = 0.06
	_register(_make_gear(
		"spore_plate",
		"Coraza de Espora",
		"Placas con hongos dentro. Pagan su parte del alquiler.",
		"spore_plate",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.CHEST,
		26.0,
		b_spore,
		"orc"
	))

	var b_grips: StatBlock = StatBlock.new()
	b_grips.dexterity = 1
	b_grips.white_magic = 1
	b_grips.attack_speed_bonus = 0.06
	_register(_make_gear(
		"aether_grips",
		"Guantes de Aether",
		"Tejido con corriente. Las manos van delante de ti.",
		"aether_grips",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.HANDS,
		7.0,
		b_grips,
		"cleric"
	))

	var b_kboots: StatBlock = StatBlock.new()
	b_kboots.dexterity = 1
	b_kboots.move_speed_bonus = 10.0
	_register(_make_gear(
		"kinetic_boots",
		"Botas Cinéticas",
		"Muelles ocultos. Boing nada oculto.",
		"kinetic_boots",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.FEET,
		8.0,
		b_kboots
	))

	var b_chelm: StatBlock = StatBlock.new()
	b_chelm.bizarre_tech = 2
	b_chelm.res_tech = 0.05
	_register(_make_gear(
		"coil_helm",
		"Casco de Bobina",
		"Sus antenas captan descargas y una emisora sin locutor.",
		"coil_helm",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.HEAD,
		12.0,
		b_chelm,
		"engineer"
	))

	var b_vgaunt: StatBlock = StatBlock.new()
	b_vgaunt.dark_magic = 2
	b_vgaunt.crit_chance_bonus = 0.025
	_register(_make_gear(
		"void_gauntlets",
		"Guanteletes del Vacío",
		"Garras con niebla propia. No combinan con dar la mano.",
		"void_gauntlets",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.HANDS,
		9.0,
		b_vgaunt,
		"warlock"
	))

	var b_sboots: StatBlock = StatBlock.new()
	b_sboots.dexterity = 2
	b_sboots.move_speed_bonus = 12.0
	b_sboots.res_physical = 0.03
	_register(_make_gear(
		"strider_boots",
		"Grebas del Errante",
		"Para pantanos. Dentro ya viene un poco de pantano.",
		"strider_boots",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.FEET,
		9.0,
		b_sboots
	))

	# --- Armaduras Bizarras (RoR2) ---
	var b_hoof: StatBlock = StatBlock.new()
	b_hoof.move_speed_bonus = 26.0
	b_hoof.dexterity = 2
	_register(_make_gear(
		"paul_hoof_boots",
		"Pezuña de Cabra de Paul",
		"Nadie sabe por qué correr así funciona, pero funciona.",
		"paul_hoof_boots",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.FEET,
		7.0,
		b_hoof
	))

	var b_lens: StatBlock = StatBlock.new()
	b_lens.crit_chance_bonus = 0.10
	b_lens.bizarre_tech = 2
	_register(_make_gear(
		"crit_lens_helm",
		"Lentes del Fabricante",
		"Las fracturas del enemigo brillan en rojo neón.",
		"crit_lens_helm",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.HEAD,
		9.0,
		b_lens,
		"engineer"
	))

	var b_tentacle: StatBlock = StatBlock.new()
	b_tentacle.life_leech_bonus = 0.05
	b_tentacle.dark_magic = 3
	_register(_make_gear(
		"tentacle_carapace",
		"Coraza de Tentáculos",
		"Zarcillos tibios se alimentan de cada herida infligida.",
		"tentacle_carapace",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.CHEST,
		14.0,
		b_tentacle,
		"warlock"
	))

	var b_crowbar: StatBlock = StatBlock.new()
	b_crowbar.flat_physical_damage = 10.0
	b_crowbar.strength = 2
	_register(_make_gear(
		"crowbar_gauntlets",
		"Guanteletes Palanca",
		"El primer impacto siempre duele como abrir una caja.",
		"crowbar_gauntlets",
		GameEnums.ItemCategory.ARMOR,
		GameEnums.EquipSlot.HANDS,
		10.0,
		b_crowbar,
		"orc"
	))

	# --- Accesorios ---
	var b_bone: StatBlock = StatBlock.new()
	b_bone.vitality = 1
	b_bone.dark_magic = 1
	b_bone.flat_hp = 14.0
	_register(_make_gear(
		"bone_amulet",
		"Amuleto de Hueso",
		"Palpita flojito. Mejor no preguntar de quién era.",
		"bone_amulet",
		GameEnums.ItemCategory.ACCESSORY,
		GameEnums.EquipSlot.AMULET,
		0.0,
		b_bone,
		"warlock"
	))

	var b_prism: StatBlock = StatBlock.new()
	b_prism.white_magic = 1
	b_prism.bizarre_tech = 1
	b_prism.res_white = 0.04
	b_prism.res_dark = 0.04
	_register(_make_gear(
		"prism_amulet",
		"Amuleto Prismático",
		"Refracta conjuros, estática y alguna indirecta.",
		"prism_amulet",
		GameEnums.ItemCategory.ACCESSORY,
		GameEnums.EquipSlot.AMULET,
		0.0,
		b_prism,
		"mage"
	))

	var b_copper: StatBlock = StatBlock.new()
	b_copper.strength = 1
	b_copper.flat_physical_damage = 2.0
	_register(_make_gear(
		"copper_ring",
		"Anillo de Cobre",
		"Cobre sencillo. Conduce bien, pero no tiene permiso.",
		"copper_ring",
		GameEnums.ItemCategory.ACCESSORY,
		GameEnums.EquipSlot.RING_1,
		0.0,
		b_copper
	))

	var b_obsidian: StatBlock = StatBlock.new()
	b_obsidian.dark_magic = 1
	b_obsidian.crit_chance_bonus = 0.025
	_register(_make_gear(
		"obsidian_ring",
		"Anillo de Obsidiana",
		"Frío al tacto. Te susurra dónde duele.",
		"obsidian_ring",
		GameEnums.ItemCategory.ACCESSORY,
		GameEnums.EquipSlot.RING_1,
		0.0,
		b_obsidian,
		"ninja"
	))

	var b_ukulele: StatBlock = StatBlock.new()
	b_ukulele.bizarre_tech = 2
	b_ukulele.tech_proc_bonus = 0.08
	b_ukulele.flat_tech_damage = 3.0
	_register(_make_gear(
		"ukulele_relic",
		"Ukelele de Tormenta",
		"...y su música fue eléctrica.",
		"ukulele_relic",
		GameEnums.ItemCategory.ACCESSORY,
		GameEnums.EquipSlot.RELIC,
		0.0,
		b_ukulele,
		"engineer"
	))

	var b_syringe: StatBlock = StatBlock.new()
	b_syringe.vitality = 1
	b_syringe.attack_speed_bonus = 0.10
	b_syringe.bizarre_tech = 1
	_register(_make_gear(
		"syringe_relic",
		"Jeringa Biomecánica",
		"Acelera el pulso a un ritmo peligrosamente eficiente.",
		"syringe_relic",
		GameEnums.ItemCategory.ACCESSORY,
		GameEnums.EquipSlot.RELIC,
		0.0,
		b_syringe
	))

	# --- Accesorios Bizarros (RoR2) ---
	var b_fungus: StatBlock = StatBlock.new()
	b_fungus.flat_hp = 45.0
	b_fungus.white_magic = 2
	b_fungus.vitality = 2
	_register(_make_gear(
		"bustling_fungus_amulet",
		"Hongo Bullicioso",
		"Exhala esporas curativas cuando te quedas quieto.",
		"bustling_fungus_amulet",
		GameEnums.ItemCategory.ACCESSORY,
		GameEnums.EquipSlot.AMULET,
		0.0,
		b_fungus,
		"cleric"
	))

	var b_hook: StatBlock = StatBlock.new()
	b_hook.tech_proc_bonus = 0.10
	b_hook.bizarre_tech = 2
	_register(_make_gear(
		"hook_ring",
		"Anillo Gancho Sensible",
		"Siente tus errores y dispara chispas extra por compasión.",
		"hook_ring",
		GameEnums.ItemCategory.ACCESSORY,
		GameEnums.EquipSlot.RING_1,
		0.0,
		b_hook,
		"engineer"
	))

	var b_wisp: StatBlock = StatBlock.new()
	b_wisp.flat_dark_damage = 10.0
	b_wisp.flat_white_damage = 8.0
	b_wisp.cooldown_reduction_bonus = 0.06
	_register(_make_gear(
		"wisp_jar_relic",
		"Fuego Fatuo en Tarro",
		"Una chispa enojada que susurra hechizos cruzados.",
		"wisp_jar_relic",
		GameEnums.ItemCategory.ACCESSORY,
		GameEnums.EquipSlot.RELIC,
		0.0,
		b_wisp,
		"warlock"
	))

	var b_glass: StatBlock = StatBlock.new()
	b_glass.flat_physical_damage = 14.0
	b_glass.flat_tech_damage = 14.0
	b_glass.crit_chance_bonus = 0.08
	b_glass.flat_hp = -20.0
	_register(_make_gear(
		"shaped_glass_amulet",
		"Amuleto de Cristal Frágil",
		"Multiplica tu letalidad... a costa de tu fragilidad.",
		"shaped_glass_amulet",
		GameEnums.ItemCategory.ACCESSORY,
		GameEnums.EquipSlot.AMULET,
		0.0,
		b_glass,
		"mage"
	))

	# --- Consumibles ---
	var p_hp: ItemData = ItemData.new()
	p_hp.id = "potion_hp"
	p_hp.display_name = "Vial Carmesí"
	p_hp.description = "Glorp rojo. Cierra heridas y abre preguntas."
	p_hp.icon_id = "potion_hp"
	p_hp.category = GameEnums.ItemCategory.CONSUMABLE
	p_hp.max_stack = 20
	p_hp.heal_hp = 65.0
	p_hp.drop_weight = 9.0
	_register(p_hp)

	var p_mana: ItemData = ItemData.new()
	p_mana.id = "potion_mana"
	p_mana.display_name = "Vial de Aether"
	p_mana.description = "Glorp azul. Repone el maná y deja la lengua a juego."
	p_mana.icon_id = "potion_mana"
	p_mana.category = GameEnums.ItemCategory.CONSUMABLE
	p_mana.max_stack = 20
	p_mana.restore_mana = 35.0
	p_mana.drop_weight = 5.0
	_register(p_mana)

	# --- Materiales ---
	var shard: ItemData = ItemData.new()
	shard.id = "glorp_shard"
	shard.display_name = "Esquirla de Glorp"
	shard.description = "Glorp seco. Todos lo aceptan y nadie sabe por qué."
	shard.icon_id = "shard"
	shard.category = GameEnums.ItemCategory.MATERIAL
	shard.max_stack = 99
	_register(shard)

	(_items["scrap_shotgun_2h"] as ItemData).firearm = "shotgun"
	(_items["ember_blunderbuss_2h"] as ItemData).firearm = "cannon"
	for extra: ItemData in ItemCatalogExtra.build():
		_register(extra)


static func get_item_data(id: String) -> ItemData:
	_ensure_initialized()
	var val: Variant = _items.get(id, null)
	if val == null:
		return null
	return val as ItemData


static func get_all_items() -> Array[ItemData]:
	_ensure_initialized()
	var list: Array[ItemData] = []
	for key: Variant in _items.keys():
		list.append(_items[key] as ItemData)
	return list


## zone_tier: solo lo que cae en ese tramo del viaje; 0 = todo.
static func get_equippable_pool(zone_tier: int = 0) -> Array[ItemData]:
	_ensure_initialized()
	zone_tier = mini(zone_tier, LAST_BAND)
	var list: Array[ItemData] = []
	for key: Variant in _items.keys():
		var item: ItemData = _items[key] as ItemData
		if (
			not item.quest
			and (zone_tier <= 0 or (item.min_tier <= zone_tier and item.max_tier >= zone_tier))
			and not bool(item.get_meta("bizarre_exclusive", false))
			and (
				item.category == GameEnums.ItemCategory.WEAPON
				or item.category == GameEnums.ItemCategory.ARMOR
				or item.category == GameEnums.ItemCategory.ACCESSORY
			)
		):
			list.append(item)
	return list


## Consumibles que pueden aparecer como botín o en la tienda, con su drop_weight.
static func get_consumable_pool() -> Array[ItemData]:
	_ensure_initialized()
	var list: Array[ItemData] = []
	for key: Variant in _items.keys():
		var item: ItemData = _items[key] as ItemData
		if item.category == GameEnums.ItemCategory.CONSUMABLE and not item.quest and not bool(item.get_meta("bizarre_exclusive", false)):
			list.append(item)
	return list


## Tier de zona a partir del cual cae cada único; los que no están aquí salen desde el primero.
## Nunca antes que su objeto base (ZONE_BANDS).
const UNIQUE_MIN_TIER: Dictionary = {
	"greatsword_2h": 2, "scrap_shotgun_2h": 2, "arcane_staff_2h": 2, "dawn_censer_2h": 2, "saw_boomerang_1h": 2,
	"storm_crossbow_2h": 2, "teddy_relic": 2, "ukulele_relic": 2, "star_orb_1h": 2, "jet_boots": 2, "bear_pelt": 2,
	"grim_scythe_2h": 3, "hourglass_relic": 3, "void_dagger_1h": 3, "paladin_plate": 3, "war_axe_orc_2h": 3,
	"shuriken_pouch_1h": 4, "prism_amulet": 4, "claws_1h": 4,
}

## Tramo de zonas (tier mínimo y máximo) en el que cae cada base; las que no están caen en todas.
## Lo sencillo se queda en las primeras y lo aparatoso no asoma hasta que toca. Cada tier conserva
## todas las ranuras y armas de las seis afinidades (lo comprueba scaling_suite).
## De LAST_BAND en adelante cae siempre lo mismo.
const LAST_BAND: int = 6
const ZONE_BANDS: Dictionary = {
	# De principiante
	"iron_blade_1h": [1, 2], "copper_ring": [1, 2], "leather_belt": [1, 3], "traveler_cloak": [1, 3],
	"vanguard_vest": [1, 3], "petrichor_helm": [1, 3], "kinetic_boots": [1, 3], "bone_amulet": [1, 4],
	"solar_mace_1h": [1, 4], "tesla_baton_1h": [1, 4], "void_dagger_1h": [1, 4], "flint_pistol_1h": [1, 4],
	"ashen_spear_2h": [1, 4], "aether_buckler": [1, 4], "hide_vest": [1, 4], "bucket_helm": [1, 4],
	"granny_mittens": [1, 5],
	# De media ruta en adelante
	"greatsword_2h": [2, 6], "war_axe_orc_2h": [2, 6], "katana_shadow_1h": [2, 6], "arcane_staff_2h": [2, 6],
	"scrap_shotgun_2h": [2, 6], "storm_crossbow_2h": [2, 6], "saw_boomerang_1h": [2, 6], "crescent_glaive_1h": [2, 6],
	"frost_sickle_1h": [2, 6], "star_orb_1h": [2, 6], "coil_revolver_1h": [2, 6], "dawn_censer_2h": [2, 6],
	"spore_plate": [2, 6], "jet_boots": [2, 6], "bear_pelt": [2, 6], "star_mantle": [2, 6], "ukulele_relic": [2, 6],
	"teddy_relic": [2, 6], "syringe_relic": [2, 6], "hook_ring": [2, 6],
	# De final
	"grim_scythe_2h": [3, 6], "crag_maul_2h": [3, 6], "coil_halberd_2h": [3, 6], "harpoon_2h": [3, 6],
	"chain_saw_2h": [3, 6], "ember_blunderbuss_2h": [3, 6], "prism_emitter_2h": [3, 6], "void_siphon_2h": [3, 6],
	"tuning_fork_2h": [3, 6], "notary_rifle_2h": [3, 6], "mourning_pistol_1h": [3, 6], "paladin_plate": [3, 6],
	"tentacle_carapace": [3, 6], "crit_lens_helm": [3, 6], "paul_hoof_boots": [3, 6], "hourglass_relic": [3, 6],
	"wisp_jar_relic": [3, 6], "eclipse_hammer_2h": [4, 6], "judgment_hammer_2h": [4, 6], "anchor_2h": [4, 6],
	"shaped_glass_amulet": [4, 6],
}


## Plantilla del único que sale de ese objeto base; {} si no tiene.
static func unique_template_for(base_id: String) -> Dictionary:
	for t: Dictionary in get_unique_templates():
		if str(t["base_id"]) == base_id:
			return t
	return {}


static func get_unique_templates() -> Array[Dictionary]:
	if _unique_templates.is_empty():
		_unique_templates = _build_unique_templates()
		_unique_templates.append_array(ItemCatalogExtra.unique_templates())
		for t: Dictionary in _unique_templates:
			t["min_tier"] = int(UNIQUE_MIN_TIER.get(t["base_id"], 1))
	return _unique_templates


static func _build_unique_templates() -> Array[Dictionary]:
	var templates: Array[Dictionary] = []

	var b1: StatBlock = StatBlock.new()
	b1.strength = 5
	b1.dark_magic = 4
	b1.flat_physical_damage = 14.0
	b1.flat_dark_damage = 8.0
	b1.life_leech_bonus = 0.06
	b1.crit_chance_bonus = 0.08
	b1.flat_hp = 40.0
	templates.append({
		"base_id": "greatsword_2h",
		"affinity_tree": "orc",
		"display_name": "Espina de Petrichor",
		"unique_effect_text": "Drena savia oscura con cada tajo devastador.",
		"bonuses": b1,
	})

	var b2: StatBlock = StatBlock.new()
	b2.bizarre_tech = 6
	b2.intelligence = 3
	b2.flat_tech_damage = 12.0
	b2.tech_proc_bonus = 0.20
	b2.cooldown_reduction_bonus = 0.12
	b2.attack_speed_bonus = 0.12
	templates.append({
		"base_id": "ukulele_relic",
		"affinity_tree": "engineer",
		"display_name": "Lente de la Bobina Rota",
		"unique_effect_text": "Refracta energía en arcos Tesla de alta frecuencia.",
		"bonuses": b2,
	})

	var b3: StatBlock = StatBlock.new()
	b3.white_magic = 5
	b3.dark_magic = 5
	b3.flat_hp = 50.0
	b3.flat_mana = 35.0
	b3.flat_armor = 18.0
	b3.res_white = 0.12
	b3.res_dark = 0.12
	templates.append({
		"base_id": "petrichor_helm",
		"affinity_tree": "cleric",
		"display_name": "Corona del Alba Sombría",
		"unique_effect_text": "Armoniza Luz Blanca y Vacío Oscuro en un solo halo.",
		"bonuses": b3,
	})

	var b4: StatBlock = StatBlock.new()
	b4.intelligence = 4
	b4.white_magic = 4
	b4.dark_magic = 4
	b4.bizarre_tech = 4
	b4.res_physical = 0.10
	b4.res_white = 0.10
	b4.res_dark = 0.10
	b4.res_tech = 0.10
	templates.append({
		"base_id": "prism_amulet",
		"affinity_tree": "mage",
		"display_name": "Corazón del Arconte",
		"unique_effect_text": "Amplifica simultáneamente las tres escuelas arcanas.",
		"bonuses": b4,
	})

	var b5: StatBlock = StatBlock.new()
	b5.dexterity = 6
	b5.dark_magic = 5
	b5.flat_dark_damage = 10.0
	b5.attack_speed_bonus = 0.25
	b5.crit_chance_bonus = 0.14
	b5.cooldown_reduction_bonus = 0.10
	b5.move_speed_bonus = 16.0
	templates.append({
		"base_id": "void_dagger_1h",
		"affinity_tree": "ninja",
		"display_name": "Aguja Crono-Viscosa",
		"unique_effect_text": "Corta entre instantes; ráfagas letales.",
		"bonuses": b5,
	})

	var b6: StatBlock = StatBlock.new()
	b6.bizarre_tech = 6
	b6.dexterity = 3
	b6.flat_tech_damage = 16.0
	b6.tech_proc_bonus = 0.18
	b6.crit_chance_bonus = 0.10
	b6.attack_speed_bonus = 0.14
	templates.append({
		"base_id": "scrap_shotgun_2h",
		"affinity_tree": "engineer",
		"display_name": "Escopeta del Artífice Loco",
		"unique_effect_text": "Escupe descargas caóticas que sobrecargan bobinas cercanas.",
		"bonuses": b6,
	})

	var b7: StatBlock = StatBlock.new()
	b7.strength = 7
	b7.vitality = 4
	b7.flat_physical_damage = 18.0
	b7.life_leech_bonus = 0.08
	b7.flat_hp = 55.0
	b7.crit_chance_bonus = 0.07
	templates.append({
		"base_id": "war_axe_orc_2h",
		"affinity_tree": "orc",
		"display_name": "Hacha del Caudillo Carmesí",
		"unique_effect_text": "Cada herida aviva una furia imparable y sangrienta.",
		"bonuses": b7,
	})

	var b8: StatBlock = StatBlock.new()
	b8.dexterity = 7
	b8.dark_magic = 4
	b8.flat_physical_damage = 10.0
	b8.flat_dark_damage = 9.0
	b8.attack_speed_bonus = 0.24
	b8.crit_chance_bonus = 0.15
	b8.move_speed_bonus = 14.0
	templates.append({
		"base_id": "shuriken_pouch_1h",
		"affinity_tree": "ninja",
		"display_name": "Shuriken del Vacío Eterno",
		"unique_effect_text": "Las estrellas retornan del eco abisal para volver a cortar.",
		"bonuses": b8,
	})

	var b9: StatBlock = StatBlock.new()
	b9.intelligence = 7
	b9.white_magic = 6
	b9.flat_white_damage = 16.0
	b9.flat_mana = 45.0
	b9.cooldown_reduction_bonus = 0.14
	b9.res_white = 0.12
	templates.append({
		"base_id": "arcane_staff_2h",
		"affinity_tree": "mage",
		"display_name": "Báculo del Horizonte Helado",
		"unique_effect_text": "Proyecta estrellas cristalinas que congelan el aire.",
		"bonuses": b9,
	})

	var b10: StatBlock = StatBlock.new()
	b10.dark_magic = 7
	b10.strength = 3
	b10.flat_dark_damage = 16.0
	b10.life_leech_bonus = 0.09
	b10.crit_chance_bonus = 0.10
	b10.res_dark = 0.12
	templates.append({
		"base_id": "grim_scythe_2h",
		"affinity_tree": "warlock",
		"display_name": "Guadaña de las Cien Almas",
		"unique_effect_text": "Un coro espectral devora la esencia vital en cada impacto.",
		"bonuses": b10,
	})

	var b11: StatBlock = StatBlock.new()
	b11.white_magic = 7
	b11.vitality = 5
	b11.flat_white_damage = 14.0
	b11.flat_hp = 60.0
	b11.flat_armor = 16.0
	b11.res_dark = 0.16
	templates.append({
		"base_id": "dawn_censer_2h",
		"affinity_tree": "cleric",
		"display_name": "Incensario de la Catedral Rota",
		"unique_effect_text": "Consagra el suelo con ondas de luz solar inextinguible.",
		"bonuses": b11,
	})

	var b12: StatBlock = StatBlock.new()
	b12.bizarre_tech = 6
	b12.dexterity = 5
	b12.flat_tech_damage = 14.0
	b12.tech_proc_bonus = 0.18
	b12.attack_speed_bonus = 0.20
	b12.move_speed_bonus = 12.0
	templates.append({
		"base_id": "saw_boomerang_1h",
		"affinity_tree": "engineer",
		"display_name": "Búmeran de Plasma Nervioso",
		"unique_effect_text": "Vibra de ansiedad electromagnética antes de rebanar.",
		"bonuses": b12,
	})

	return templates
