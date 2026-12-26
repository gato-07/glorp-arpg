class_name ItemCatalogExtra
extends RefCounted
## Segunda parte del catálogo, en tablas. Los bonos son claves de StatBlock.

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
	["ashen_spear_2h", "Lanza del Vigía", "Fresno viejo y punta nueva. Mantiene los problemas a distancia.", TWO, 16.0, 26.0, 0.98, 0.0, PHYS, THRUST, "",
		{"strength": 2, "dexterity": 2, "flat_physical_damage": 5.0, "crit_chance_bonus": 0.03}],
	["harpoon_2h", "Arpón Abisal", "Pescaba leviatanes. Alguno aún tira de la cuerda.", TWO, 18.0, 28.0, 0.86, 0.0, DARK, THRUST, "warlock",
		{"dark_magic": 4, "strength": 2, "flat_dark_damage": 6.0, "life_leech_bonus": 0.03}],
	["umbrella_1h", "Paraguas de Duelo", "Elegancia, lluvia y puñaladas.", ONE, 8.0, 13.0, 1.36, 6.0, PHYS, THRUST, "",
		{"dexterity": 3, "res_physical": 0.04, "crit_chance_bonus": 0.03}],
	["bone_whip_1h", "Látigo de Vértebras", "Cada hueso recuerda a su dueño y se lo reprocha.", ONE, 8.0, 15.0, 1.28, 0.0, DARK, SWING, "warlock",
		{"dark_magic": 3, "dexterity": 1, "flat_dark_damage": 4.0, "life_leech_bonus": 0.02}],
	["cleaver_1h", "Tajadera de Carnicero", "No es un arma. Tampoco es ya una herramienta.", ONE, 10.0, 17.0, 1.05, 0.0, PHYS, SWING, "orc",
		{"strength": 3, "flat_physical_damage": 4.0, "life_leech_bonus": 0.02}],
	["chain_saw_2h", "Motosierra Litúrgica", "Bendecida por un ingeniero sin licencia.", TWO, 15.0, 25.0, 1.16, 0.0, TECH, SWING, "engineer",
		{"bizarre_tech": 4, "strength": 2, "flat_tech_damage": 5.0, "attack_speed_bonus": 0.06}],
	["claws_1h", "Garras de Medianoche", "Cuatro respuestas para cada pregunta.", ONE, 6.0, 10.0, 1.62, 0.0, PHYS, SWING, "ninja",
		{"dexterity": 4, "crit_chance_bonus": 0.05, "attack_speed_bonus": 0.05}],
	["tuna_1h", "Atún Contundente", "Sigue fresco. Nadie pregunta cómo.", ONE, 9.0, 16.0, 1.12, 0.0, PHYS, SWING, "",
		{"vitality": 3, "strength": 1, "flat_hp": 24.0}, 0.45],
	["storm_crossbow_2h", "Ballesta de Tormenta", "Sus virotes salen cargados y llegan enfadados.", TWO, 15.0, 25.0, 1.02, 0.0, TECH, PROJ, "engineer",
		{"bizarre_tech": 4, "dexterity": 2, "flat_tech_damage": 6.0, "tech_proc_bonus": 0.07}],
	["kunai_set_1h", "Kunais Gemelos", "Uno para el blanco y otro para quien mira.", ONE, 7.0, 11.0, 1.55, 0.0, PHYS, PROJ, "ninja",
		{"dexterity": 3, "dark_magic": 1, "flat_physical_damage": 3.0, "crit_chance_bonus": 0.04}],
	["grimoire_1h", "Grimorio Susurrante", "Se lee solo, y siempre por la página equivocada.", ONE, 8.0, 14.0, 1.18, 0.0, DARK, PROJ, "warlock",
		{"dark_magic": 3, "intelligence": 3, "flat_mana": 16.0, "flat_dark_damage": 4.0}],
	["sun_scepter_1h", "Cetro del Alba", "Amanece cada vez que lo levantas.", ONE, 9.0, 14.0, 1.20, 0.0, WHITE, PROJ, "cleric",
		{"white_magic": 3, "vitality": 1, "flat_white_damage": 5.0, "res_dark": 0.05}],
	["tuning_fork_2h", "Diapasón Resonante", "Afina el aire hasta que se rompe.", TWO, 17.0, 27.0, 0.86, 0.0, WHITE, BURST, "mage",
		{"intelligence": 4, "white_magic": 3, "flat_white_damage": 6.0, "cooldown_reduction_bonus": 0.04}],
	["star_orb_1h", "Orbe de Nova", "Una estrella pequeña con muy mal carácter.", ONE, 7.0, 12.0, 1.14, 0.0, WHITE, BEAM, "mage",
		{"intelligence": 3, "white_magic": 2, "flat_white_damage": 5.0, "flat_mana": 14.0}],
	["frost_sickle_1h", "Hoz de Escarcha", "Corta, vuelve y deja la mano helada.", ONE, 9.0, 15.0, 1.18, 0.0, WHITE, BOOM, "mage",
		{"white_magic": 3, "dexterity": 2, "flat_white_damage": 4.0, "res_white": 0.04}],
	["judgment_hammer_2h", "Mazo del Juicio", "La sentencia siempre es la misma.", TWO, 20.0, 31.0, 0.80, 0.0, WHITE, NOVA, "cleric",
		{"white_magic": 4, "strength": 3, "flat_white_damage": 6.0, "flat_armor": 8.0}],
	["anchor_2h", "Ancla del Naufragio", "Hundió un barco. Lo volvería a hacer.", TWO, 24.0, 38.0, 0.68, 0.0, PHYS, NOVA, "orc",
		{"strength": 5, "vitality": 2, "flat_physical_damage": 7.0, "move_speed_bonus": -4.0}],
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
	["potion_rejuv", "Vial Gemelo", "Mitad sangre, mitad estrella. No agitar.", "", 85.0, 60.0, 10, 1.2, 12, {}],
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
		{"damage": 42.0, "per_level": 9.0, "radius": 46.0, "damage_type": PHYS, "status": "burn", "color": Color("#FF8A2E"), "sfx": "explosion"}],
	["bomb_frost", "Prisma de Escarcha", "Encierra un enero entero.", "bomb", 0.0, 0.0, 20, 0.8, 9,
		{"damage": 26.0, "per_level": 6.0, "radius": 54.0, "damage_type": WHITE, "status": "freeze", "color": Color("#A3E2FB"), "sfx": "frost"}],
	["bomb_tesla", "Pila Inestable", "El polo negativo está de mal humor.", "bomb", 0.0, 0.0, 20, 0.8, 9,
		{"damage": 34.0, "per_level": 8.0, "radius": 60.0, "damage_type": TECH, "status": "slow", "color": Color("#42F5E6"), "sfx": "tesla_zap"}],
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
]

# El arte del proyectil depende de la palabra clave en icon_id (ver Player._pick_weapon_projectile_sprite).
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
