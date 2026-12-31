class_name ItemCatalogExtra
extends RefCounted
## Segunda parte del catálogo, en tablas. Los bonos son claves de StatBlock. Daño, armadura y bonos son
## proporciones: ItemScaling los ajusta al presupuesto de su ranura y al nivel de cada pieza.

const ONE: int = GameEnums.WeaponHandedness.ONE_HAND
const TWO: int = GameEnums.WeaponHandedness.TWO_HAND
const OFF: int = GameEnums.WeaponHandedness.OFFHAND_ONLY

const PHYS: int = GameEnums.DamageType.PHYSICAL
const WHITE: int = GameEnums.DamageType.WHITE_MAGIC
const DARK: int = GameEnums.DamageType.DARK_MAGIC
const TECH: int = GameEnums.DamageType.BIZARRE_TECH

const SWING: int = GameEnums.WeaponAttackStyle.SWING
const THRUST: int = GameEnums.WeaponAttackStyle.THRUST
const PROJ: int = GameEnums.WeaponAttackStyle.PROJECTILE
const BURST: int = GameEnums.WeaponAttackStyle.BURST_SHOT
const BEAM: int = GameEnums.WeaponAttackStyle.BEAM
const BOOM: int = GameEnums.WeaponAttackStyle.BOOMERANG
const NOVA: int = GameEnums.WeaponAttackStyle.NOVA_SLAM

# id, nombre, descripción, manos, daño mín, daño máx, velocidad, armadura, tipo, estilo, árbol, bonos
const WEAPONS: Array = [
	["ashen_spear_2h", "Lanza del Vigía", "Fresno viejo y punta nueva. Mantiene los problemas a distancia.", TWO, 43.0, 70.0, 0.98, 0.0, PHYS, THRUST, "",
		{"strength": 2, "dexterity": 2, "flat_physical_damage": 5.0, "crit_chance_bonus": 0.03}],
	["harpoon_2h", "Arpón Abisal", "Pescaba leviatanes. Alguno aún tira de la cuerda.", TWO, 49.0, 76.0, 0.86, 0.0, DARK, THRUST, "warlock",
		{"dark_magic": 4, "strength": 2, "flat_dark_damage": 6.0, "life_leech_bonus": 0.03}],
	["umbrella_1h", "Paraguas de Duelo", "Elegancia, lluvia y puñaladas.", ONE, 22.0, 35.0, 1.36, 6.0, PHYS, THRUST, "",
		{"dexterity": 3, "res_physical": 0.04, "crit_chance_bonus": 0.03}],
	["bone_whip_1h", "Látigo de Vértebras", "Cada hueso recuerda a su dueño y se lo reprocha.", ONE, 22.0, 40.0, 1.28, 0.0, DARK, SWING, "warlock",
		{"dark_magic": 3, "dexterity": 1, "flat_dark_damage": 4.0, "life_leech_bonus": 0.02}],
	["cleaver_1h", "Tajadera de Carnicero", "No es un arma. Tampoco es ya una herramienta.", ONE, 27.0, 46.0, 1.05, 0.0, PHYS, SWING, "orc",
		{"strength": 3, "flat_physical_damage": 4.0, "life_leech_bonus": 0.02}],
	["chain_saw_2h", "Motosierra Litúrgica", "Bendecida por un ingeniero sin licencia.", TWO, 40.0, 68.0, 1.16, 0.0, TECH, SWING, "engineer",
		{"bizarre_tech": 4, "strength": 2, "flat_tech_damage": 5.0, "attack_speed_bonus": 0.06}],
	["claws_1h", "Garras de Medianoche", "Cuatro respuestas para cada pregunta.", ONE, 16.0, 27.0, 1.62, 0.0, PHYS, SWING, "ninja",
		{"dexterity": 4, "crit_chance_bonus": 0.05, "attack_speed_bonus": 0.05}],
	["tuna_1h", "Atún Contundente", "Sigue fresco. Nadie pregunta cómo.", ONE, 24.0, 43.0, 1.12, 0.0, PHYS, SWING, "",
		{"vitality": 3, "strength": 1, "flat_hp": 24.0}, 0.45],
	["storm_crossbow_2h", "Ballesta de Tormenta", "Sus virotes salen cargados y llegan enfadados.", TWO, 40.0, 68.0, 1.02, 0.0, TECH, PROJ, "engineer",
		{"bizarre_tech": 4, "dexterity": 2, "flat_tech_damage": 6.0, "tech_proc_bonus": 0.07}],
	["kunai_set_1h", "Kunais Gemelos", "Uno para el blanco y otro para quien mira.", ONE, 19.0, 30.0, 1.55, 0.0, PHYS, PROJ, "ninja",
		{"dexterity": 3, "dark_magic": 1, "flat_physical_damage": 3.0, "crit_chance_bonus": 0.04}],
	["grimoire_1h", "Grimorio Susurrante", "Se lee solo, y siempre por la página equivocada.", ONE, 22.0, 38.0, 1.18, 0.0, DARK, PROJ, "warlock",
		{"dark_magic": 3, "intelligence": 3, "flat_mana": 16.0, "flat_dark_damage": 4.0}],
	["sun_scepter_1h", "Cetro del Alba", "Amanece cada vez que lo levantas.", ONE, 24.0, 38.0, 1.20, 0.0, WHITE, PROJ, "cleric",
		{"white_magic": 3, "vitality": 1, "flat_white_damage": 5.0, "res_dark": 0.05}],
	["tuning_fork_2h", "Diapasón Resonante", "Afina el aire hasta que se rompe.", TWO, 46.0, 73.0, 0.86, 0.0, WHITE, BURST, "mage",
		{"intelligence": 4, "white_magic": 3, "flat_white_damage": 6.0, "cooldown_reduction_bonus": 0.04}],
	["star_orb_1h", "Orbe de Nova", "Una estrella pequeña con muy mal carácter.", ONE, 19.0, 32.0, 1.14, 0.0, WHITE, BEAM, "mage",
		{"intelligence": 3, "white_magic": 2, "flat_white_damage": 5.0, "flat_mana": 14.0}],
	["frost_sickle_1h", "Hoz de Escarcha", "Corta, vuelve y deja la mano helada.", ONE, 24.0, 40.0, 1.18, 0.0, WHITE, BOOM, "mage",
		{"white_magic": 3, "dexterity": 2, "flat_white_damage": 4.0, "res_white": 0.04}],
	["judgment_hammer_2h", "Mazo del Juicio", "La sentencia siempre es la misma.", TWO, 54.0, 84.0, 0.80, 0.0, WHITE, NOVA, "cleric",
		{"white_magic": 4, "strength": 3, "flat_white_damage": 6.0, "flat_armor": 8.0}],
	["anchor_2h", "Ancla del Naufragio", "Hundió un barco. Lo volvería a hacer.", TWO, 65.0, 103.0, 0.68, 0.0, PHYS, NOVA, "orc",
		{"strength": 5, "vitality": 2, "flat_physical_damage": 7.0, "move_speed_bonus": -4.0}],
	# Armas de fuego: el tipo va en FIREARMS
	["flint_pistol_1h", "Pistola de Chispa", "Hace falta pedirle permiso dos veces. A la tercera dispara.", ONE, 25.0, 40.0, 1.16, 0.0, PHYS, PROJ, "",
		{"dexterity": 3, "flat_physical_damage": 4.0, "crit_chance_bonus": 0.04}],
	["coil_revolver_1h", "Revólver de Seis Bobinas", "Seis avisos previos. Caducan muy deprisa.", ONE, 19.0, 32.0, 1.42, 0.0, TECH, PROJ, "engineer",
		{"bizarre_tech": 3, "dexterity": 1, "flat_tech_damage": 4.0, "tech_proc_bonus": 0.04}],
	["mourning_pistol_1h", "Pistola de Luto", "Da el pésame antes, durante y después.", ONE, 24.0, 41.0, 1.10, 0.0, DARK, PROJ, "warlock",
		{"dark_magic": 3, "flat_dark_damage": 5.0, "crit_chance_bonus": 0.03, "life_leech_bonus": 0.02}],
	["notary_rifle_2h", "Rifle del Notario", "Da fe de todo lo que alcanza. Nadie recurre.", TWO, 58.0, 90.0, 0.80, 0.0, PHYS, PROJ, "ninja",
		{"dexterity": 4, "strength": 1, "flat_physical_damage": 7.0, "crit_chance_bonus": 0.07}],
	# Mano secundaria
	["tower_shield", "Pavés de Vanguardia", "Más puerta que escudo.", OFF, 0.0, 0.0, 1.0, 28.0, PHYS, SWING, "",
		{"vitality": 3, "res_physical": 0.05, "move_speed_bonus": -5.0}],
	["spiked_buckler", "Rodela de Púas", "Defenderse también es una forma de atacar.", OFF, 0.0, 0.0, 1.0, 15.0, PHYS, SWING, "orc",
		{"strength": 3, "flat_physical_damage": 6.0}],
	["pilgrim_lantern", "Farol del Errante", "Su llama no calienta, pero espanta.", OFF, 0.0, 0.0, 1.0, 6.0, WHITE, SWING, "cleric",
		{"white_magic": 3, "flat_white_damage": 5.0, "res_dark": 0.08}],
	["astral_codex", "Códice Astral", "Las constelaciones cambian de capítulo.", OFF, 0.0, 0.0, 1.0, 3.0, WHITE, SWING, "mage",
		{"intelligence": 4, "flat_mana": 26.0, "cooldown_reduction_bonus": 0.05}],
	["silent_scabbard", "Vaina del Silencio", "Guarda un filo que nadie ha visto.", OFF, 0.0, 0.0, 1.0, 5.0, DARK, SWING, "ninja",
		{"dexterity": 3, "attack_speed_bonus": 0.10, "crit_chance_bonus": 0.03}],
	# Exclusivos del Mercado bizarro (fuera del botín normal)
	["stapler_1h", "Grapadora Ceremonial", "Une expedientes, armaduras y vértebras con el mismo rigor administrativo.", ONE, 21.0, 35.0, 1.30, 0.0, TECH, PROJ, "engineer",
		{"bizarre_tech": 3, "dexterity": 2, "flat_tech_damage": 5.0, "tech_proc_bonus": 0.06}, 0.0],
	["mop_staff_2h", "Fregona del Conserje Eterno", "Absorbe glorp, sangre y maldiciones. Escurrirla requiere permiso oficial.", TWO, 52.0, 82.0, 0.84, 0.0, DARK, NOVA, "warlock",
		{"dark_magic": 4, "vitality": 2, "flat_dark_damage": 6.0, "life_leech_bonus": 0.03}, 0.0],
	["remote_offhand", "Cetro de Cuarenta Botones", "Antes mandaba sobre una caja con gente dentro. Hoy manda sobre el aire.", OFF, 0.0, 0.0, 1.0, 6.0, TECH, SWING, "mage",
		{"intelligence": 3, "bizarre_tech": 2, "cooldown_reduction_bonus": 0.05, "flat_mana": 20.0}, 0.0],
]

# id, nombre, descripción, ranura, armadura, árbol, bonos[, peso]
const GEAR: Array = [
	["wizard_hat", "Sombrero de Pico", "Cuanto más alto, más razón se tiene.", GameEnums.EquipSlot.HEAD, 6.0, "mage",
		{"intelligence": 3, "flat_mana": 20.0, "cooldown_reduction_bonus": 0.03}],
	["ninja_hood", "Capucha sin Rostro", "Debajo hay alguien. Probablemente.", GameEnums.EquipSlot.HEAD, 8.0, "ninja",
		{"dexterity": 3, "crit_chance_bonus": 0.04, "move_speed_bonus": 4.0}],
	["horned_helm", "Yelmo Astado", "Para entrar primero y preguntar nunca.", GameEnums.EquipSlot.HEAD, 16.0, "orc",
		{"strength": 3, "flat_physical_damage": 4.0, "vitality": 1}],
	["halo_circlet", "Diadema del Nimbo", "Flota a un dedo de la frente.", GameEnums.EquipSlot.HEAD, 7.0, "cleric",
		{"white_magic": 3, "flat_white_damage": 4.0, "res_dark": 0.06}],
	["plague_mask", "Máscara de Peste", "Huele a hierbas y a malas noticias.", GameEnums.EquipSlot.HEAD, 9.0, "warlock",
		{"dark_magic": 3, "vitality": 1, "res_dark": 0.05, "life_leech_bonus": 0.02}],
	["bucket_helm", "Cubo de Batalla", "Dos agujeros y mucha confianza.", GameEnums.EquipSlot.HEAD, 20.0, "",
		{"vitality": 2, "flat_hp": 18.0, "crit_chance_bonus": -0.01}, 0.6],

	["mage_robe", "Túnica del Observatorio", "Bordada con un cielo que ya no existe.", GameEnums.EquipSlot.CHEST, 10.0, "mage",
		{"intelligence": 3, "white_magic": 2, "flat_mana": 28.0}],
	["shadow_garb", "Atavío de Penumbra", "La luz lo evita por cortesía.", GameEnums.EquipSlot.CHEST, 14.0, "ninja",
		{"dexterity": 3, "attack_speed_bonus": 0.06, "move_speed_bonus": 5.0}],
	["coil_harness", "Arnés de Bobinas", "Zumba. Es normal. Creemos.", GameEnums.EquipSlot.CHEST, 20.0, "engineer",
		{"bizarre_tech": 3, "tech_proc_bonus": 0.05, "res_tech": 0.06}],
	["paladin_plate", "Coraza del Paladín", "Pulida cada mañana, abollada cada tarde.", GameEnums.EquipSlot.CHEST, 30.0, "cleric",
		{"white_magic": 2, "vitality": 2, "res_dark": 0.05, "move_speed_bonus": -3.0}],
	["hide_vest", "Pelliza de Cazador", "El dueño anterior tenía colmillos.", GameEnums.EquipSlot.CHEST, 21.0, "orc",
		{"strength": 2, "vitality": 2, "flat_hp": 18.0}],

	["ninja_wraps", "Vendas del Silencio", "Doce vueltas. Ni una más.", GameEnums.EquipSlot.HANDS, 5.0, "ninja",
		{"dexterity": 2, "attack_speed_bonus": 0.09}],
	["rune_gloves", "Guantes Rúnicos", "Las yemas brillan al pensar.", GameEnums.EquipSlot.HANDS, 6.0, "mage",
		{"intelligence": 2, "flat_white_damage": 4.0, "cooldown_reduction_bonus": 0.04}],
	["piston_fist", "Puño de Pistón", "Un apretón de manos y ya no hay manos.", GameEnums.EquipSlot.HANDS, 11.0, "engineer",
		{"bizarre_tech": 2, "flat_tech_damage": 6.0, "tech_proc_bonus": 0.04}],
	["granny_mittens", "Mitones de la Abuela", "Tejidos con amor y un poco de amenaza.", GameEnums.EquipSlot.HANDS, 8.0, "",
		{"vitality": 3, "flat_hp": 20.0, "res_white": 0.05}, 0.6],

	["phantom_sandals", "Geta Fantasma", "Se oyen pasos, pero siempre detrás.", GameEnums.EquipSlot.FEET, 5.0, "ninja",
		{"dexterity": 2, "move_speed_bonus": 14.0, "crit_chance_bonus": 0.02}],
	["iron_sabatons", "Escarpes de Hierro", "El suelo aprende a apartarse.", GameEnums.EquipSlot.FEET, 17.0, "orc",
		{"strength": 2, "vitality": 1, "res_physical": 0.04}],
	["jet_boots", "Botas a Reacción", "No incluyen frenos.", GameEnums.EquipSlot.FEET, 9.0, "engineer",
		{"bizarre_tech": 2, "move_speed_bonus": 18.0}],
	["silk_slippers", "Babuchas de Seda", "Pasear también es una escuela de magia.", GameEnums.EquipSlot.FEET, 4.0, "mage",
		{"intelligence": 3, "flat_mana": 16.0, "move_speed_bonus": 8.0}],

	["tooth_necklace", "Collar de Colmillos", "Cada uno fue una discusión ganada.", GameEnums.EquipSlot.AMULET, 0.0, "orc",
		{"strength": 2, "flat_physical_damage": 4.0, "life_leech_bonus": 0.02}],
	["sun_medallion", "Medallón Solar", "Tibio incluso bajo tierra.", GameEnums.EquipSlot.AMULET, 0.0, "cleric",
		{"white_magic": 3, "flat_hp": 16.0, "res_dark": 0.06}],
	["eye_amulet", "Ojo que no Parpadea", "Te mira a ti, no al enemigo.", GameEnums.EquipSlot.AMULET, 0.0, "warlock",
		{"dark_magic": 3, "crit_chance_bonus": 0.04}],
	["pocket_watch", "Reloj de Segunda Mano", "Le falta la primera. Va adelantado.", GameEnums.EquipSlot.AMULET, 0.0, "engineer",
		{"bizarre_tech": 1, "cooldown_reduction_bonus": 0.08, "attack_speed_bonus": 0.04}],

	["ruby_ring", "Sortija de Rubí", "Late si la aprietas.", GameEnums.EquipSlot.RING_1, 0.0, "orc",
		{"strength": 2, "flat_hp": 20.0}],
	["frost_ring", "Anillo de Copo", "Nunca se derrite. Nunca se calienta.", GameEnums.EquipSlot.RING_1, 0.0, "mage",
		{"intelligence": 2, "flat_white_damage": 4.0, "flat_mana": 10.0}],
	["serpent_ring", "Anillo Serpiente", "Se muerde la cola, y a veces el dedo.", GameEnums.EquipSlot.RING_1, 0.0, "ninja",
		{"dexterity": 2, "attack_speed_bonus": 0.05, "crit_chance_bonus": 0.02}],
	["halo_ring", "Aro del Nimbo", "Una aureola para manos pequeñas.", GameEnums.EquipSlot.RING_1, 0.0, "cleric",
		{"white_magic": 2, "flat_white_damage": 3.0, "res_dark": 0.04}],
	["nut_ring", "Tuerca Perfecta", "Sobró al montar algo importante.", GameEnums.EquipSlot.RING_1, 3.0, "engineer",
		{"bizarre_tech": 2, "flat_armor": 6.0, "res_tech": 0.04}],

	["skull_candle", "Calavera Encendida", "La mecha le crece de ideas.", GameEnums.EquipSlot.RELIC, 0.0, "warlock",
		{"dark_magic": 3, "flat_dark_damage": 7.0}],
	["fate_dice", "Dados del Destino", "Siempre sale lo que toca.", GameEnums.EquipSlot.RELIC, 0.0, "ninja",
		{"dexterity": 2, "crit_chance_bonus": 0.08}],
	["hourglass_relic", "Clepsidra de Arena", "La arena sube los días impares.", GameEnums.EquipSlot.RELIC, 0.0, "mage",
		{"intelligence": 2, "cooldown_reduction_bonus": 0.08}],
	["teddy_relic", "Osito Zurcido", "Ha sobrevivido a cosas peores que tú.", GameEnums.EquipSlot.RELIC, 0.0, "",
		{"vitality": 2, "res_physical": 0.05, "res_white": 0.05, "res_dark": 0.05, "res_tech": 0.05}],
	["war_drum", "Tambor de Marcha", "Su ritmo entra por las botas.", GameEnums.EquipSlot.RELIC, 0.0, "orc",
		{"strength": 2, "attack_speed_bonus": 0.08, "move_speed_bonus": 5.0}],
	["dawn_chalice", "Cáliz del Alba", "Nunca se vacía del todo.", GameEnums.EquipSlot.RELIC, 0.0, "cleric",
		{"white_magic": 2, "vitality": 2, "flat_hp": 25.0}],

	["leather_belt", "Cinto de Viajero", "Un agujero más por cada mal invierno.", GameEnums.EquipSlot.BELT, 6.0, "",
		{"vitality": 1, "flat_hp": 16.0}],
	["war_girdle", "Faldar de Guerra", "Tintinea antes de la carga.", GameEnums.EquipSlot.BELT, 13.0, "orc",
		{"strength": 2, "flat_physical_damage": 3.0}],
	["flask_bandolier", "Bandolera de Frascos", "Etiquetas borradas, tapones flojos.", GameEnums.EquipSlot.BELT, 5.0, "engineer",
		{"bizarre_tech": 2, "flat_hp": 10.0, "flat_mana": 14.0}],
	["silk_sash", "Fajín Carmesí", "El último nudo que muchos ven.", GameEnums.EquipSlot.BELT, 3.0, "ninja",
		{"dexterity": 2, "move_speed_bonus": 6.0, "crit_chance_bonus": 0.02}],
	["rune_cord", "Cordón de Runas", "Tres piedras que discuten en voz baja.", GameEnums.EquipSlot.BELT, 3.0, "mage",
		{"intelligence": 2, "flat_mana": 18.0}],
	["rosary_chain", "Rosario de Plata", "Las cuentas se cuentan solas.", GameEnums.EquipSlot.BELT, 4.0, "cleric",
		{"white_magic": 2, "res_dark": 0.06}],
	["skull_buckle", "Hebilla de Calavera", "Aprieta cuando mientes.", GameEnums.EquipSlot.BELT, 6.0, "warlock",
		{"dark_magic": 2, "life_leech_bonus": 0.02}],

	["traveler_cloak", "Capa de Viajero", "Ha visto más lluvia que tú.", GameEnums.EquipSlot.CLOAK, 6.0, "",
		{"vitality": 1, "move_speed_bonus": 5.0, "res_physical": 0.03}],
	["bear_pelt", "Piel de Oso", "El oso no estaba de acuerdo.", GameEnums.EquipSlot.CLOAK, 12.0, "orc",
		{"strength": 2, "flat_hp": 24.0}],
	["shadow_cape", "Capa Desgarrada", "Los jirones se mueven sin viento.", GameEnums.EquipSlot.CLOAK, 5.0, "ninja",
		{"dexterity": 2, "crit_chance_bonus": 0.03, "move_speed_bonus": 5.0}],
	["star_mantle", "Manto Estelar", "Falta una estrella. Es la tuya.", GameEnums.EquipSlot.CLOAK, 4.0, "mage",
		{"intelligence": 2, "flat_mana": 16.0, "res_white": 0.05}],
	["raven_cape", "Capa de Cuervos", "A ratos grazna.", GameEnums.EquipSlot.CLOAK, 5.0, "warlock",
		{"dark_magic": 2, "flat_dark_damage": 4.0, "res_dark": 0.04}],
	["saint_stole", "Estola del Santo", "Perdona casi todo.", GameEnums.EquipSlot.CLOAK, 5.0, "cleric",
		{"white_magic": 2, "flat_hp": 14.0, "res_dark": 0.05}],
	["cable_poncho", "Poncho de Cables", "Abriga y da calambre.", GameEnums.EquipSlot.CLOAK, 7.0, "engineer",
		{"bizarre_tech": 2, "tech_proc_bonus": 0.04, "res_tech": 0.05}],
	# Exclusivos del Mercado bizarro (fuera del botín normal)
	["traffic_cone_helm", "Yelmo Cónico de Obra", "Naranja reflectante del siglo pasado. Los enemigos respetan el perímetro.", GameEnums.EquipSlot.HEAD, 14.0, "",
		{"vitality": 3, "flat_armor": 10.0, "res_physical": 0.05}, 0.0],
	["bubble_wrap_vest", "Coraza de Burbujas Selladas", "Cada golpe estalla una cápsula de aire antiguo. Relaja incluso cayendo.", GameEnums.EquipSlot.CHEST, 18.0, "cleric",
		{"vitality": 2, "white_magic": 2, "flat_hp": 22.0, "res_white": 0.05}, 0.0],
	["barcode_ring", "Sortija de Código de Barras", "Descuento permanente en la realidad. Aún pita al cruzar puertas sagradas.", GameEnums.EquipSlot.RING_1, 0.0, "ninja",
		{"dexterity": 2, "crit_chance_bonus": 0.04, "move_speed_bonus": 6.0}, 0.0],
	["rubber_duck_relic", "Pato de Baño Oracular", "Le cuentas tu problema y encuentras la solución antes de que responda.", GameEnums.EquipSlot.RELIC, 0.0, "",
		{"intelligence": 2, "white_magic": 2, "dark_magic": 2, "cooldown_reduction_bonus": 0.04}, 0.0],
]

# base, árbol, nombre, texto, bonos
const UNIQUES: Array = [
	["solar_mace_1h", "cleric", "Mediodía Eterno", "Un sol en miniatura que quema toda sombra a su paso.",
		{"white_magic": 7, "strength": 2, "flat_white_damage": 15.0, "crit_chance_bonus": 0.08, "res_dark": 0.12, "flat_hp": 30.0}],
	["bone_whip_1h", "warlock", "Espinazo del Primer Rey", "Bebe de cada herida y la recuerda para siempre.",
		{"dark_magic": 7, "dexterity": 3, "flat_dark_damage": 13.0, "life_leech_bonus": 0.10, "attack_speed_bonus": 0.12}],
	["storm_crossbow_2h", "engineer", "Pararrayos de Nadie", "La tormenta entera cabe en un virote.",
		{"bizarre_tech": 7, "dexterity": 3, "flat_tech_damage": 17.0, "tech_proc_bonus": 0.24, "crit_chance_bonus": 0.06}],
	["cleaver_1h", "orc", "Hambre", "Come antes que tú. Come más que tú.",
		{"strength": 7, "vitality": 2, "flat_physical_damage": 16.0, "life_leech_bonus": 0.10, "attack_speed_bonus": 0.10}],
	["claws_1h", "ninja", "Zarpas del Basilisco", "Seis cortes por parpadeo, todos envenenados de prisa.",
		{"dexterity": 8, "flat_physical_damage": 10.0, "attack_speed_bonus": 0.34, "crit_chance_bonus": 0.12}],
	["tuna_1h", "", "Don Atún, Rey del Estanque", "Exige reverencia. La obtiene a golpes.",
		{"strength": 5, "vitality": 6, "flat_physical_damage": 12.0, "flat_hp": 90.0, "crit_chance_bonus": 0.07}],
	["sun_scepter_1h", "cleric", "Cetro de la Última Aurora", "Sostiene el amanecer para que no termine.",
		{"white_magic": 7, "intelligence": 3, "flat_white_damage": 14.0, "cooldown_reduction_bonus": 0.12, "flat_mana": 30.0}],
	["star_orb_1h", "mage", "Singularidad Domada", "Atrae la luz, la dobla y la devuelve enfadada.",
		{"intelligence": 8, "white_magic": 4, "flat_white_damage": 14.0, "flat_mana": 50.0, "cooldown_reduction_bonus": 0.10}],
	["tower_shield", "", "Muro del Último Turno", "Detrás de él todavía es ayer.",
		{"vitality": 7, "strength": 2, "flat_armor": 40.0, "flat_hp": 60.0, "res_physical": 0.12}],
	["wizard_hat", "mage", "Sombrero que Piensa", "Tiene mejores ideas que tú y menos paciencia.",
		{"intelligence": 7, "dark_magic": 2, "flat_mana": 45.0, "cooldown_reduction_bonus": 0.16}],
	["paladin_plate", "cleric", "Coraza del Santo Incendiado", "Arde por dentro para que tú no ardas por fuera.",
		{"white_magic": 5, "vitality": 6, "flat_armor": 34.0, "flat_hp": 60.0, "res_dark": 0.14, "flat_white_damage": 8.0}],
	["bear_pelt", "orc", "Abuelo Invierno", "El oso blanco sigue dentro y pelea contigo.",
		{"strength": 6, "vitality": 4, "flat_hp": 70.0, "flat_physical_damage": 9.0, "res_white": 0.12}],
	["skull_buckle", "warlock", "Cinturón del Rey sin Reino", "Conserva la corona, el hambre y nada más.",
		{"dark_magic": 6, "flat_dark_damage": 10.0, "life_leech_bonus": 0.07, "crit_chance_bonus": 0.06}],
	["jet_boots", "engineer", "Talares de Mercurio", "Llegas antes de decidir ir.",
		{"bizarre_tech": 4, "dexterity": 4, "move_speed_bonus": 34.0, "attack_speed_bonus": 0.10}],
	["serpent_ring", "ninja", "Uróboros Hambriento", "Todo golpe crítico empieza donde acabó el anterior.",
		{"dexterity": 6, "crit_chance_bonus": 0.16, "attack_speed_bonus": 0.12}],
	["hourglass_relic", "mage", "Arena de Mañana", "Gasta minutos que todavía no has vivido.",
		{"intelligence": 5, "cooldown_reduction_bonus": 0.22, "attack_speed_bonus": 0.10}],
	["teddy_relic", "", "Señor Abrazos", "Nada te hará daño mientras él esté mirando.",
		{"vitality": 6, "flat_hp": 55.0, "res_physical": 0.10, "res_white": 0.10, "res_dark": 0.10, "res_tech": 0.10}],
]

# id, nombre, descripción, efecto, vida, maná, pila, peso, precio, parámetros
const CONSUMABLES: Array = [
	["potion_rejuv", "Vial Gemelo", "Mitad sangre, mitad estrella. No agitar.", "", 85.0, 40.0, 10, 1.2, 12, {}],
	["elixir_fury", "Elixir de Furia", "Sabe a hierro y a malas decisiones.", "buff", 0.0, 0.0, 10, 0.6, 16,
		{"id": "fury", "duration": 45.0, "bonuses": {"strength": 5, "flat_physical_damage": 8.0, "attack_speed_bonus": 0.12}}],
	["elixir_stone", "Elixir de Piedra", "Se mastica más que se bebe.", "buff", 0.0, 0.0, 10, 0.6, 16,
		{"id": "stone", "duration": 60.0, "bonuses": {"flat_armor": 45.0, "res_physical": 0.08, "res_dark": 0.08, "res_white": 0.08, "res_tech": 0.08}}],
	["elixir_haste", "Elixir de Prisa", "Ya te lo has bebido.", "buff", 0.0, 0.0, 10, 0.6, 14,
		{"id": "haste", "duration": 45.0, "bonuses": {"move_speed_bonus": 30.0, "attack_speed_bonus": 0.15}}],
	["elixir_focus", "Elixir del Tercer Ojo", "Ver más no siempre tranquiliza.", "buff", 0.0, 0.0, 10, 0.6, 18,
		{"id": "focus", "duration": 60.0, "bonuses": {"intelligence": 6, "flat_white_damage": 7.0, "flat_dark_damage": 7.0, "flat_tech_damage": 7.0, "cooldown_reduction_bonus": 0.08}}],
	["elixir_hunter", "Suero del Cazador", "Los puntos débiles empiezan a brillar.", "buff", 0.0, 0.0, 10, 0.6, 18,
		{"id": "hunter", "duration": 45.0, "bonuses": {"dexterity": 4, "crit_chance_bonus": 0.14}}],
	["bomb_fire", "Bomba de Brea", "Mecha corta, consecuencias largas.", "bomb", 0.0, 0.0, 20, 0.9, 8,
		{"damage": 42.0, "per_level": 9.0, "radius": 46.0, "damage_type": PHYS, "status": "burn", "color": Color("#FF8A2E"), "sfx": "sk_bomb_fire"}],
	["bomb_frost", "Prisma de Escarcha", "Encierra un enero entero.", "bomb", 0.0, 0.0, 20, 0.8, 9,
		{"damage": 26.0, "per_level": 6.0, "radius": 54.0, "damage_type": WHITE, "status": "freeze", "color": Color("#A3E2FB"), "sfx": "sk_bomb_frost"}],
	["bomb_tesla", "Pila Inestable", "El polo negativo está de mal humor.", "bomb", 0.0, 0.0, 20, 0.8, 9,
		{"damage": 34.0, "per_level": 8.0, "radius": 60.0, "damage_type": TECH, "status": "slow", "color": Color("#42F5E6"), "sfx": "sk_bomb_tesla"}],
	["scroll_return", "Pergamino de Regreso", "Huele a lumbre y a taberna.", "return", 0.0, 0.0, 10, 0.9, 6, {}],
	["scroll_aegis", "Pergamino de Égida", "Léase en voz alta y con prisa.", "shield", 0.0, 0.0, 10, 0.8, 12, {"ratio": 0.45}],
	# La comida comparte id: solo se disfruta un plato a la vez.
	["bread_loaf", "Hogaza de Taberna", "Crujiente por fuera, eterna por dentro.", "buff", 40.0, 0.0, 20, 1.6, 6,
		{"id": "food", "duration": 90.0, "bonuses": {"flat_hp": 25.0}}],
	["mushroom_stew", "Guiso de Setas", "Una de ellas te guiña un ojo.", "buff", 55.0, 10.0, 10, 1.0, 10,
		{"id": "food", "duration": 120.0, "bonuses": {"vitality": 4, "res_dark": 0.06}}],
	["glorp_coffee", "Café de Glorp", "Verde, espeso y con opiniones.", "buff", 0.0, 35.0, 10, 1.0, 9,
		{"id": "food", "duration": 90.0, "bonuses": {"attack_speed_bonus": 0.08, "move_speed_bonus": 12.0, "cooldown_reduction_bonus": 0.05}}],
	["spicy_jerky", "Muslo Infernal", "Pica al masticar, al tragar y al recordarlo.", "buff", 30.0, 0.0, 10, 1.0, 10,
		{"id": "food", "duration": 90.0, "bonuses": {"strength": 3, "flat_physical_damage": 5.0}}],
	# Exclusivos del Mercado bizarro (fuera del botín normal)
	["bizarre_warranty_scroll", "Póliza de Garantía Extendida", "Cubre daños por monstruo y rayo durante 45 s: escudo del 55 % y blindaje.", "bizarre_warranty", 50.0, 40.0, 5, 0.0, 45,
		{"id": "warranty", "duration": 45.0, "ratio": 0.55, "bonuses": {"flat_armor": 55.0, "res_physical": 0.12, "res_white": 0.12, "res_dark": 0.12, "res_tech": 0.12}}],
	["bizarre_glorp_cola", "Refresco de Glorp 2711", "Lata presurizada de antes de las guerras. Sabe a limón, cobre y prisa ilegal.", "buff", 40.0, 40.0, 5, 0.0, 38,
		{"id": "glorp_cola", "duration": 60.0, "bonuses": {"attack_speed_bonus": 0.24, "move_speed_bonus": 28.0, "crit_chance_bonus": 0.10, "cooldown_reduction_bonus": 0.10}}],
	["bizarre_tax_bomb", "Sobre de Inspección Fiscal", "Al abrirse liquida intereses de demora en cinco metros a la redonda.", "bomb", 0.0, 0.0, 10, 0.0, 30,
		{"damage": 75.0, "per_level": 14.0, "radius": 68.0, "damage_type": DARK, "status": "slow", "color": Color("#B46BFF"), "sfx": "sk_bomb_tax"}],
]

## Objetos que solo salen en el Mercado bizarro (excluidos del botín normal en ItemDatabase).
const BIZARRE_EXCLUSIVES: Array[String] = [
	"stapler_1h", "mop_staff_2h", "remote_offhand", "traffic_cone_helm",
	"bubble_wrap_vest", "barcode_ring", "rubber_duck_relic",
	"bizarre_warranty_scroll", "bizarre_glorp_cola", "bizarre_tax_bomb",
]

## Bonos propios de los exclusivos del Mercado bizarro: proporciones, el tamaño lo pone ItemScaling
## (un poco por debajo de un único de su nivel).
const EXCLUSIVE_SPECS: Dictionary = {
	"stapler_1h": {
		"text": "Cierra cada impacto con doble grapa reglamentaria.",
		"bonuses": {"bizarre_tech": 4, "dexterity": 2, "flat_tech_damage": 9.0, "attack_speed_bonus": 0.14, "tech_proc_bonus": 0.12},
	},
	"mop_staff_2h": {
		"text": "Limpia la sala y cobra horas extra al abismo.",
		"bonuses": {"dark_magic": 5, "vitality": 3, "flat_dark_damage": 11.0, "life_leech_bonus": 0.06, "flat_hp": 35.0},
	},
	"remote_offhand": {
		"text": "Si un botón falla, dale dos golpes contra la palma.",
		"bonuses": {"intelligence": 5, "bizarre_tech": 3, "flat_mana": 34.0, "cooldown_reduction_bonus": 0.12, "flat_white_damage": 7.0},
	},
	"traffic_cone_helm": {
		"text": "Señaliza una zona de peligro: tú.",
		"bonuses": {"vitality": 4, "strength": 2, "flat_hp": 45.0, "flat_armor": 18.0, "res_physical": 0.08, "res_tech": 0.08},
	},
	"bubble_wrap_vest": {
		"text": "Amortigua desastres con un chasquido muy digno.",
		"bonuses": {"vitality": 4, "white_magic": 4, "flat_hp": 48.0, "flat_armor": 16.0, "res_dark": 0.09, "res_physical": 0.07},
	},
	"barcode_ring": {
		"text": "Todo golpe pasa por caja sin esperar turno.",
		"bonuses": {"dexterity": 5, "crit_chance_bonus": 0.11, "attack_speed_bonus": 0.10, "move_speed_bonus": 12.0},
	},
	"rubber_duck_relic": {
		"text": "Escucha en silencio y juzga con ojos de goma.",
		"bonuses": {"intelligence": 4, "white_magic": 3, "dark_magic": 3, "bizarre_tech": 3, "cooldown_reduction_bonus": 0.10, "res_dark": 0.08, "res_tech": 0.08},
	},
}

# Objetos de encargo de Juan: id, nombre, descripción (quest = true, MATERIAL, pila de 1)
const QUEST_ITEMS: Array = [
	["quest_sandwich", "Sándwich de Jamón y Queso", "Pan de molde, jamón cocido y queso en lonchas. La Matriarca lo guardaba intacto en un táper."],
	["quest_umbrella", "Paraguas Plegable", "Negro, liso y con la funda a juego. Sobrevivió a la lluvia ácida; no al viento."],
	["quest_bulb", "Bombilla de Luz Cálida", "Casquillo normal, cuarenta vatios. El Coloso la tenía encima de la caldera por si acaso."],
	["quest_tupper", "Táper con Tapa", "Cierran las cuatro pestañas a la primera. Un hallazgo de incalculable valor doméstico."],
	["quest_keys", "Llaves de Casa", "Tres llaves y un llavero de plástico sin publicidad. Ni un solo glifo arcano."],
	["quest_charger", "Cargador Funcional", "Carga sin tener que doblar el cable hacia la izquierda. La Anguila lo acaparaba."],
	["quest_bill", "Recibo de la Luz", "Tarifa plana, lectura estimada y fecha de vencimiento del siglo pasado. Está pagado."],
	["quest_battery", "Pila de Botón", "De tres voltios, en su blíster sin abrir. El Relojero tenía un cajón lleno."],
	["quest_remote", "Mando Universal", "Botones de goma gastados y cinta aislante atrás. Nadie sabe qué enciende."],
	["quest_mug", "Taza de Café Normal", "Cerámica blanca, asa cómoda y una marca de cucharilla. El Arconte la usaba de reliquia."],
	["quest_sunglasses", "Gafas de Sol", "Cristales oscuros y una patilla algo floja. El Escorpión no se las había probado."],
	["quest_candles", "Velas de Cumpleaños", "Media docena, de colores, sin estrenar. La Reina las tenía por decoración."],
	["quest_bookmark", "Marcapáginas", "Cartón con una borla roja. El Bibliotecario lo usaba en un libro de una sola página."],
]

# El arte del proyectil depende de la palabra clave en icon_id (ver Player._pick_weapon_projectile_sprite).
const FIREARMS: Dictionary = {
	"flint_pistol_1h": "pistol", "coil_revolver_1h": "pistol", "mourning_pistol_1h": "pistol", "notary_rifle_2h": "rifle",
}
## Lo que lanza un arma sin pólvora cuando no es un orbe de magia (ItemData.ammo).
const AMMO: Dictionary = {"storm_crossbow_2h": "bolt", "kunai_set_1h": "kunai"}

const ICON_OVERRIDE: Dictionary = {"kunai_set_1h": "kunai_shuriken", "sun_scepter_1h": "sun_scepter_holy"}


static func build() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for r: Array in WEAPONS:
		var d: ItemData = _base(r[0], r[1], r[2], GameEnums.ItemCategory.WEAPON)
		d.handedness = r[3]
		d.equip_slot = GameEnums.EquipSlot.OFF_HAND if d.handedness == OFF else GameEnums.EquipSlot.MAIN_HAND
		d.base_min_damage = r[4]
		d.base_max_damage = r[5]
		d.base_attack_speed = r[6]
		d.base_armor = r[7]
		d.damage_type = r[8]
		d.attack_style = r[9]
		d.affinity_tree = r[10]
		d.base_bonuses = StatBlock.from_dict(r[11])
		d.firearm = str(FIREARMS.get(d.id, ""))
		d.ammo = str(AMMO.get(d.id, ""))
		d.drop_weight = r[12] if r.size() > 12 else 1.0
		out.append(d)
	for r: Array in GEAR:
		var slot: int = r[3]
		var is_armor: bool = not [GameEnums.EquipSlot.AMULET, GameEnums.EquipSlot.RING_1, GameEnums.EquipSlot.RELIC].has(slot)
		var d: ItemData = _base(r[0], r[1], r[2], GameEnums.ItemCategory.ARMOR if is_armor else GameEnums.ItemCategory.ACCESSORY)
		d.equip_slot = slot
		d.base_armor = r[4]
		d.affinity_tree = r[5]
		d.base_bonuses = StatBlock.from_dict(r[6])
		d.drop_weight = r[7] if r.size() > 7 else 1.0
		out.append(d)
	for r: Array in CONSUMABLES:
		var d: ItemData = _base(r[0], r[1], r[2], GameEnums.ItemCategory.CONSUMABLE)
		d.use_effect = r[3]
		d.heal_hp = r[4]
		d.restore_mana = r[5]
		d.max_stack = r[6]
		d.drop_weight = r[7]
		d.shop_price = r[8]
		d.use_params = (r[9] as Dictionary).duplicate()
		if d.use_params.has("bonuses"):
			d.use_params["bonuses"] = StatBlock.from_dict(d.use_params["bonuses"])
		out.append(d)
	for r: Array in QUEST_ITEMS:
		var d: ItemData = _base(r[0], r[1], r[2], GameEnums.ItemCategory.MATERIAL)
		d.quest = true
		d.max_stack = 1
		d.drop_weight = 0.0
		out.append(d)
	for d: ItemData in out:
		if BIZARRE_EXCLUSIVES.has(d.id):
			d.set_meta("bizarre_exclusive", true)
			d.drop_weight = 0.0
	return out


static func unique_templates() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Array in UNIQUES:
		out.append({
			"base_id": r[0], "affinity_tree": r[1], "display_name": r[2],
			"unique_effect_text": r[3], "bonuses": StatBlock.from_dict(r[4]),
		})
	return out


static func _base(id: String, display_name: String, description: String, category: int) -> ItemData:
	var d := ItemData.new()
	d.id = id
	d.display_name = display_name
	d.description = description
	d.icon_id = str(ICON_OVERRIDE.get(id, id))
	d.category = category
	return d
