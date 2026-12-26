class_name SkillTreeDatabase
extends RefCounted

static var _trees: Dictionary = {}
static var _tree_order: Array[String] = []
static var _nodes: Dictionary = {}
static var _initialized: bool = false


static func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_register_default_trees()
	SkillTreeExpansion.register_all()
	SkillTreeMastery.register_all()
	for id: String in _nodes:
		(_nodes[id] as SkillNodeDefinition).mastery_text = SkillMasteries.text_for(id)


static func _register_default_trees() -> void:
	# 1. CLÉRIGO (Magia Blanca)
	var cleric := SkillTreeDefinition.new()
	cleric.id = "cleric"
	cleric.display_name = "Clérigo"
	cleric.subtitle = "Magia Blanca · Égida & Aether"
	cleric.description = "Devoto del Alba de Petrichor. Forja escudos de luz pura, invoca martillos sacros y purifica la corrupción."
	cleric.theme_color = Color("#FFF3A8")
	cleric.accent_color = Color("#E0B85A")
	cleric.primary_damage_type = GameEnums.DamageType.WHITE_MAGIC
	cleric.icon_id = "tree_cleric"
	register_tree(cleric)

	var c_aegis := _make_active_node(
		"cleric_aegis", "cleric", "Égida del Alba",
		"Sello de luz que repele a los cercanos y da 38/50/62 de escudo, más tu Magia Blanca.",
		"skill_cleric_aegis", 0, 1, 3, [], 0,
		GameEnums.DamageType.WHITE_MAGIC, 12.0, 4.5, 1.0, 88.0
	)
	var c_vow_b := StatBlock.new()
	c_vow_b.white_magic = 2
	c_vow_b.flat_hp = 20.0
	c_vow_b.res_dark = 0.06
	var c_vow := _make_passive_node(
		"cleric_vow", "cleric", "Voto de Luz",
		"Más Magia Blanca, Vida y resistencia en cada rango.",
		"skill_cleric_vow", 1, 0, 3, ["cleric_aegis"], 1,
		GameEnums.DamageType.WHITE_MAGIC, c_vow_b
	)
	var c_hammer := _make_active_node(
		"cleric_hammer", "cleric", "Martillo Sagrado",
		"Lanza un martillo radiante: 100/125/150% de daño. Al impactar salpica un 20/30/40% a los de al lado.",
		"skill_cleric_hammer", 1, 2, 3, ["cleric_aegis"], 1,
		GameEnums.DamageType.WHITE_MAGIC, 16.0, 3.2, 1.65, 145.0
	)
	var c_cons_b := StatBlock.new()
	c_cons_b.white_magic = 3
	c_cons_b.flat_white_damage = 12.0
	c_cons_b.res_white = 0.04
	var c_cons := _make_passive_node(
		"cleric_consecration", "cleric", "Consagración",
		"Escudo hasta el 85% de la Vida y nova en Égida: 100/130%.",
		"skill_cleric_consecration", 2, 1, 2, ["cleric_vow"], 3,
		GameEnums.DamageType.WHITE_MAGIC, c_cons_b, "white_nova"
	)
	register_node("cleric", c_aegis)
	register_node("cleric", c_vow)
	register_node("cleric", c_hammer)
	register_node("cleric", c_cons)

	# 2. MAGO (Arcano & Esencia)
	var mage := SkillTreeDefinition.new()
	mage.id = "mage"
	mage.display_name = "Mago"
	mage.subtitle = "Arcano · Esencia & Astrolabio"
	mage.description = "Erudito del astrolabio roto. Canaliza descargas de esencia pura, ondas astrales y control de maná."
	mage.theme_color = Color("#74C7FF")
	mage.accent_color = Color("#C4EAFF")
	mage.primary_damage_type = GameEnums.DamageType.WHITE_MAGIC
	mage.icon_id = "tree_mage"
	register_tree(mage)

	var m_bolt := _make_active_node(
		"mage_bolt", "mage", "Descarga Arcana",
		"Proyectil veloz de esencia estelar hacia el cursor: 100/125/150% de daño. Escala con Inteligencia.",
		"skill_mage_bolt", 0, 1, 3, [], 0,
		GameEnums.DamageType.WHITE_MAGIC, 10.0, 0.9, 1.35, 185.0
	)
	var m_mind_b := StatBlock.new()
	m_mind_b.intelligence = 2
	m_mind_b.flat_mana = 25.0
	m_mind_b.cooldown_reduction_bonus = 0.05
	var m_mind := _make_passive_node(
		"mage_mind", "mage", "Mente Cristalina",
		"Más Inteligencia y maná, y menos espera en cada rango.",
		"skill_mage_mind", 1, 0, 3, ["mage_bolt"], 1,
		GameEnums.DamageType.WHITE_MAGIC, m_mind_b
	)
	var m_nova := _make_active_node(
		"mage_nova", "mage", "Nova Astral",
		"Onda de energía astral que empuja a los enemigos: 100/125/150% de daño.",
		"skill_mage_nova", 1, 2, 3, ["mage_bolt"], 1,
		GameEnums.DamageType.WHITE_MAGIC, 22.0, 4.8, 1.9, 88.0
	)
	var m_echo_b := StatBlock.new()
	m_echo_b.intelligence = 3
	m_echo_b.flat_mana = 30.0
	m_echo_b.crit_chance_bonus = 0.06
	var m_echo := _make_passive_node(
		"mage_echo", "mage", "Eco de Maná",
		"Las habilidades cuestan un 18/36% menos de maná.",
		"skill_mage_echo", 2, 1, 2, ["mage_mind"], 3,
		GameEnums.DamageType.WHITE_MAGIC, m_echo_b, "mana_efficiency"
	)
	register_node("mage", m_bolt)
	register_node("mage", m_mind)
	register_node("mage", m_nova)
	register_node("mage", m_echo)

	# 3. BRUJO (Magia Oscura)
	var warlock := SkillTreeDefinition.new()
	warlock.id = "warlock"
	warlock.display_name = "Brujo"
	warlock.subtitle = "Magia Oscura · Vacío & Sangre"
	warlock.description = "Pactante del abismo. Desgarra al enemigo con lanzas corruptas, maldiciones y cosecha vital."
	warlock.theme_color = Color("#B46BFF")
	warlock.accent_color = Color("#FF63A5")
	warlock.primary_damage_type = GameEnums.DamageType.DARK_MAGIC
	warlock.icon_id = "tree_warlock"
	register_tree(warlock)

	var w_lance := _make_active_node(
		"warlock_lance", "warlock", "Lanza del Vacío",
		"Lanza perforante: 100/125/150% de daño. Drena al menos el 10% como Vida de cada blanco.",
		"skill_warlock_lance", 0, 1, 3, [], 0,
		GameEnums.DamageType.DARK_MAGIC, 11.0, 1.1, 1.45, 190.0
	)
	var w_pact_b := StatBlock.new()
	w_pact_b.dark_magic = 2
	w_pact_b.life_leech_bonus = 0.03
	w_pact_b.flat_dark_damage = 8.0
	var w_pact := _make_passive_node(
		"warlock_pact", "warlock", "Pacto Sanguíneo",
		"Más Magia Oscura, robo de vida y daño en cada rango.",
		"skill_warlock_pact", 1, 0, 3, ["warlock_lance"], 1,
		GameEnums.DamageType.DARK_MAGIC, w_pact_b
	)
	var w_entropy := _make_active_node(
		"warlock_entropy", "warlock", "Maldición de Entropía",
		"Onda corrupta a tu alrededor: 100/125/150% de daño y te cura el 14% de lo que hace.",
		"skill_warlock_entropy", 1, 2, 3, ["warlock_lance"], 1,
		GameEnums.DamageType.DARK_MAGIC, 20.0, 5.2, 1.85, 94.0
	)
	var w_harv_b := StatBlock.new()
	w_harv_b.dark_magic = 3
	w_harv_b.flat_dark_damage = 12.0
	var w_harvest := _make_passive_node(
		"warlock_harvest", "warlock", "Cosecha Abisal",
		"Al derrotar a un enemigo recuperas 8/16 de Vida y 6/12 de Maná.",
		"skill_warlock_harvest", 2, 1, 2, ["warlock_pact"], 3,
		GameEnums.DamageType.DARK_MAGIC, w_harv_b, "kill_harvest"
	)
	register_node("warlock", w_lance)
	register_node("warlock", w_pact)
	register_node("warlock", w_entropy)
	register_node("warlock", w_harvest)

	# 4. INGENIERO (Tecnología Bizarra)
	var engineer := SkillTreeDefinition.new()
	engineer.id = "engineer"
	engineer.display_name = "Ingeniero"
	engineer.subtitle = "Tech Bizarra · Bobinas & Torretas"
	engineer.description = "Artífice biomecánico. Desata arcos Tesla encadenados y despliega artefactos autónomos de combate."
	engineer.theme_color = Color("#42F5E6")
	engineer.accent_color = Color("#FF9F43")
	engineer.primary_damage_type = GameEnums.DamageType.BIZARRE_TECH
	engineer.icon_id = "tree_engineer"
	register_tree(engineer)

	var e_tesla := _make_active_node(
		"eng_tesla", "engineer", "Descarga Tesla",
		"Rayo al enemigo más cercano al cursor que salta a 3/4/5 más con el 85% del daño. Daño 100/125/150% por rango.",
		"skill_eng_tesla", 0, 1, 3, [], 0,
		GameEnums.DamageType.BIZARRE_TECH, 12.0, 1.4, 1.35, 140.0
	)
	var e_coil_b := StatBlock.new()
	e_coil_b.bizarre_tech = 2
	e_coil_b.tech_proc_bonus = 0.06
	e_coil_b.flat_tech_damage = 8.0
	var e_coil := _make_passive_node(
		"eng_coil", "engineer", "Bobinado Sobrecargado",
		"Cada rango mejora tu Tech y tus arcos Tesla.",
		"skill_eng_coil", 1, 0, 3, ["eng_tesla"], 1,
		GameEnums.DamageType.BIZARRE_TECH, e_coil_b
	)
	var e_turret := _make_active_node(
		"eng_turret", "engineer", "Torreta Viscosa",
		"Despliega una torreta durante 9s que dispara pernos eléctricos. Daño 100/125/150% por rango.",
		"skill_eng_turret", 1, 2, 3, ["eng_tesla"], 1,
		GameEnums.DamageType.BIZARRE_TECH, 24.0, 8.0, 0.85, 160.0
	)
	var e_swarm_b := StatBlock.new()
	e_swarm_b.bizarre_tech = 3
	e_swarm_b.tech_proc_bonus = 0.08
	e_swarm_b.cooldown_reduction_bonus = 0.04
	var e_swarm := _make_passive_node(
		"eng_swarm", "engineer", "Enjambre Biomecánico",
		"Tesla salta a 1/2 más; la Torreta encadena arcos.",
		"skill_eng_swarm", 2, 1, 2, ["eng_coil"], 3,
		GameEnums.DamageType.BIZARRE_TECH, e_swarm_b, "chain_mastery"
	)
	register_node("engineer", e_tesla)
	register_node("engineer", e_coil)
	register_node("engineer", e_turret)
	register_node("engineer", e_swarm)

	# 5. NINJA (Sombras & Acero)
	var ninja := SkillTreeDefinition.new()
	ninja.id = "ninja"
	ninja.display_name = "Ninja"
	ninja.subtitle = "Sombras · Clones & Filo"
	ninja.description = "Asesino veloz del crepúsculo. Invoca clones de sombra autónomos, arroja abanicos de shurikens y golpea desde el velo."
	ninja.theme_color = Color("#48E59B")
	ninja.accent_color = Color("#B46BFF")
	ninja.primary_damage_type = GameEnums.DamageType.DARK_MAGIC
	ninja.icon_id = "tree_ninja"
	register_tree(ninja)

	var n_clones := _make_active_node(
		"ninja_clones", "ninja", "Clones de Sombra",
		"Invoca 1/2/2 clones que persiguen y atacan por ti durante 10/11/12s (+1 clon con Emboscada Letal). Daño 100/118/136%.",
		"skill_ninja_clones", 0, 1, 3, [], 0,
		GameEnums.DamageType.DARK_MAGIC, 18.0, 9.0, 0.85, 160.0
	)
	var n_agil_b := StatBlock.new()
	n_agil_b.dexterity = 2
	n_agil_b.crit_chance_bonus = 0.04
	n_agil_b.move_speed_bonus = 8.0
	var n_agility := _make_passive_node(
		"ninja_agility", "ninja", "Paso Fantasma",
		"Cada rango te hace más diestro, letal y veloz.",
		"skill_ninja_agility", 1, 0, 3, ["ninja_clones"], 1,
		GameEnums.DamageType.PHYSICAL, n_agil_b
	)
	var n_shuriken := _make_active_node(
		"ninja_shuriken", "ninja", "Abanico de Shurikens",
		"Lanza un abanico de 5 shurikens perforantes hacia el cursor. Daño 100/125/150% por rango.",
		"skill_ninja_shuriken", 1, 2, 3, ["ninja_clones"], 1,
		GameEnums.DamageType.PHYSICAL, 10.0, 1.35, 0.72, 200.0
	)
	var n_amb_b := StatBlock.new()
	n_amb_b.dexterity = 3
	n_amb_b.dark_magic = 2
	n_amb_b.crit_chance_bonus = 0.06
	var n_ambush := _make_passive_node(
		"ninja_ambush", "ninja", "Emboscada Letal",
		"+1 clon y un tajo sombrío (100/130%) en cada Impulso.",
		"skill_ninja_ambush", 2, 1, 2, ["ninja_agility"], 3,
		GameEnums.DamageType.DARK_MAGIC, n_amb_b, "shadow_ambush"
	)
	register_node("ninja", n_clones)
	register_node("ninja", n_agility)
	register_node("ninja", n_shuriken)
	register_node("ninja", n_ambush)

	# 6. ORCO (Furia & Sangre)
	var orc := SkillTreeDefinition.new()
	orc.id = "orc"
	orc.display_name = "Orco"
	orc.subtitle = "Furia · Hierro & Sangre"
	orc.description = "Señor de la guerra brutal. Arrasa hordas con torbellinos giratorios, gritos intimidantes y furia sanguinaria."
	orc.theme_color = Color("#E85A3C")
	orc.accent_color = Color("#FFB347")
	orc.primary_damage_type = GameEnums.DamageType.PHYSICAL
	orc.icon_id = "tree_orc"
	register_tree(orc)

	var o_whirl := _make_active_node(
		"orc_whirlwind", "orc", "Torbellino de Sangre",
		"Giras sin dejar de moverte y das 4 impactos en área. Daño 100/125/150% por rango.",
		"skill_orc_whirlwind", 0, 1, 3, [], 0,
		GameEnums.DamageType.PHYSICAL, 14.0, 3.8, 1.05, 52.0
	)
	var o_skin_b := StatBlock.new()
	o_skin_b.strength = 2
	o_skin_b.vitality = 2
	o_skin_b.flat_armor = 10.0
	var o_skin := _make_passive_node(
		"orc_thick_skin", "orc", "Piel de Hierro",
		"Cada rango te hace más fuerte, vital y acorazado.",
		"skill_orc_thick_skin", 1, 0, 3, ["orc_whirlwind"], 1,
		GameEnums.DamageType.PHYSICAL, o_skin_b
	)
	var o_cry := _make_active_node(
		"orc_warcry", "orc", "Grito de Guerra",
		"Empuja y daña a los cercanos (100/125/150%) y te da 6/7/8s de Furia: +35% de daño físico y +25% de vel. de ataque.",
		"skill_orc_warcry", 1, 2, 3, ["orc_whirlwind"], 1,
		GameEnums.DamageType.PHYSICAL, 14.0, 9.5, 1.25, 86.0
	)
	var o_fury_b := StatBlock.new()
	o_fury_b.strength = 3
	o_fury_b.flat_hp = 35.0
	o_fury_b.attack_speed_bonus = 0.08
	var o_fury := _make_passive_node(
		"orc_bloodfury", "orc", "Furia Berserker",
		"Más daño físico al perder Vida (hasta +45/62%).",
		"skill_orc_bloodfury", 2, 1, 2, ["orc_thick_skin"], 3,
		GameEnums.DamageType.PHYSICAL, o_fury_b, "blood_fury"
	)
	register_node("orc", o_whirl)
	register_node("orc", o_skin)
	register_node("orc", o_cry)
	register_node("orc", o_fury)


static func _make_active_node(
	id: String,
	tree_id: String,
	display_name: String,
	description: String,
	icon_id: String,
	tier: int,
	col: int,
	max_rank: int,
	req_nodes: Array[String],
	req_pts: int,
	damage_type: int,
	mana_cost: float,
	cooldown: float,
	damage_multiplier: float,
	range_px: float
) -> SkillNodeDefinition:
	var n := SkillNodeDefinition.new()
	n.id = id
	n.tree_id = tree_id
	n.display_name = display_name
	n.description = description
	n.icon_id = icon_id
	n.is_active = true
	n.tier = tier
	n.col = col
	n.max_rank = max_rank
	n.required_nodes = req_nodes.duplicate()
	n.required_tree_points = req_pts
	n.damage_type = damage_type
	n.mana_cost = mana_cost
	n.cooldown = cooldown
	n.damage_multiplier = damage_multiplier
	n.range_px = range_px
	return n


static func _make_passive_node(
	id: String,
	tree_id: String,
	display_name: String,
	description: String,
	icon_id: String,
	tier: int,
	col: int,
	max_rank: int,
	req_nodes: Array[String],
	req_pts: int,
	damage_type: int,
	bonuses_per_rank: StatBlock,
	special_tag: String = ""
) -> SkillNodeDefinition:
	var n := SkillNodeDefinition.new()
	n.id = id
	n.tree_id = tree_id
	n.display_name = display_name
	n.description = description
	n.icon_id = icon_id
	n.is_active = false
	n.tier = tier
	n.col = col
	n.max_rank = max_rank
	n.required_nodes = req_nodes.duplicate()
	n.required_tree_points = req_pts
	n.damage_type = damage_type
	n.passive_bonuses_per_rank = bonuses_per_rank
	n.special_tag = special_tag
	return n


static func register_tree(tree: SkillTreeDefinition) -> void:
	_ensure_initialized()
	if tree == null or tree.id == "":
		return
	if not _trees.has(tree.id):
		_tree_order.append(tree.id)
	_trees[tree.id] = tree
	for node in tree.nodes:
		if node != null and node.id != "":
			_nodes[node.id] = node


static func register_node(tree_id: String, node: SkillNodeDefinition) -> void:
	_ensure_initialized()
	if node == null or node.id == "" or not _trees.has(tree_id):
		return
	node.tree_id = tree_id
	var tree: SkillTreeDefinition = _trees[tree_id] as SkillTreeDefinition
	var replaced: bool = false
	for i: int in range(tree.nodes.size()):
		if tree.nodes[i] != null and tree.nodes[i].id == node.id:
			tree.nodes[i] = node
			replaced = true
			break
	if not replaced:
		tree.nodes.append(node)
	_nodes[node.id] = node


static func get_tree(tree_id: String) -> SkillTreeDefinition:
	_ensure_initialized()
	if _trees.has(tree_id):
		return _trees[tree_id] as SkillTreeDefinition
	return null


static func get_all_trees() -> Array[SkillTreeDefinition]:
	_ensure_initialized()
	var list: Array[SkillTreeDefinition] = []
	for tid: String in _tree_order:
		if _trees.has(tid):
			list.append(_trees[tid] as SkillTreeDefinition)
	return list


static func get_node(node_id: String) -> SkillNodeDefinition:
	_ensure_initialized()
	if _nodes.has(node_id):
		return _nodes[node_id] as SkillNodeDefinition
	return null


static func get_active_nodes() -> Array[SkillNodeDefinition]:
	_ensure_initialized()
	var list: Array[SkillNodeDefinition] = []
	for tid: String in _tree_order:
		var tree: SkillTreeDefinition = _trees[tid] as SkillTreeDefinition
		for node in tree.nodes:
			if node != null and node.is_active:
				list.append(node)
	return list
