extends Node

var level: int = 1:
	set(v):
		level = v
		if equipment != null:
			equipment.wearer_level = v
var xp: int = 0
var xp_to_next: int = 100
const ATTR_POINTS_PER_LEVEL: int = 3

var unspent_attr_points: int = 5
var allocated_attrs: StatBlock = StatBlock.new()
var skill_tree: SkillTreeState = SkillTreeState.new()
var shards: int = 0
var current_zone_id: String = "hub"
var discovered_zones: Dictionary = {}
var inventory: Inventory = Inventory.new()
var equipment: Equipment = Equipment.new():
	set(v):
		equipment = v
		equipment.wearer_level = level
var computed_stats: ComputedStats = ComputedStats.new()
var current_hp: float = 100.0
var current_mana: float = 50.0
var current_shield: float = 0.0
var run_seed: int = 0
var merchant: MerchantStock = MerchantStock.new()
var bizarre_market: BizarreMarket = BizarreMarket.new()
var character_name: String = ""
var origin_story: String = ""
var appearance: Dictionary = HeroArt.default_appearance()
var buffs: BuffState = BuffState.new()
var defeated_bosses: Dictionary = {}
var opened_chests: Dictionary = {}
## Fichas del códice descubiertas (ver CodexData)
var codex: Dictionary = {}
## Encargos de Juan (ver QuestLog)
var quests: QuestLog = QuestLog.new()
## Tratos con otros jugadores que un corte dejó a medias (ver TradeJournal)
var trades: TradeJournal = TradeJournal.new()
## Unidades ofrecidas ahora mismo en un trato, por uid de objeto. No se guarda.
var reserved: Dictionary = {}
## Número de salida desde el Bastión. Cada expedición estrena mapas, jefes, cofres y género de Bibb.
var expedition: int = 0
var play_time: float = 0.0
var deaths: int = 0
var created_at: int = 0
var _initialized: bool = false


func _ready() -> void:
	if not EventBus.enemy_killed_by_player.is_connected(_on_enemy_killed_by_player):
		EventBus.enemy_killed_by_player.connect(_on_enemy_killed_by_player)
	EventBus.player_died.connect(func() -> void: deaths += 1)
	if not _initialized:
		start_new_run()


func _process(delta: float) -> void:
	if buffs.tick(delta):
		recompute_stats(true)


## Sin start_weapon se entrega el equipo de prueba habitual; con ella, solo esa arma.
func start_new_run(seed_override: int = -1, start_weapon_id: String = "") -> void:
	_initialized = true
	origin_story = ""

	if seed_override >= 0:
		run_seed = seed_override
	else:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.randomize()
		run_seed = int(rng.randi() & 0x7FFFFFFF)

	level = 1
	xp = 0
	xp_to_next = _xp_threshold_for_level(level)
	unspent_attr_points = 5
	allocated_attrs = StatBlock.new()
	skill_tree = SkillTreeState.new()
	skill_tree.unspent_skill_points = 2
	shards = 25
	current_zone_id = "hub"
	discovered_zones = {"hub": true}
	inventory = Inventory.new()
	equipment = Equipment.new()

	var start_weapon: ItemInstance = LootGenerator.create_instance(start_weapon_id if start_weapon_id != "" else "iron_blade_1h", GameEnums.ItemRarity.COMMON, 1, 1)
	if start_weapon != null:
		var w_slot: int = equipment.get_default_slot_for(start_weapon)
		if w_slot >= 0:
			equipment.slots[w_slot] = start_weapon

	var start_offhand: ItemInstance = LootGenerator.create_instance("aether_buckler", GameEnums.ItemRarity.COMMON, 1, 1)
	if start_offhand != null and not equipment.is_offhand_blocked_by_two_hand():
		var o_slot: int = equipment.get_default_slot_for(start_offhand)
		if o_slot >= 0:
			equipment.slots[o_slot] = start_offhand

	var start_armor: ItemInstance = LootGenerator.create_instance("vanguard_vest", GameEnums.ItemRarity.COMMON, 1, 1)
	if start_armor != null:
		var a_slot: int = equipment.get_default_slot_for(start_armor)
		if a_slot >= 0:
			equipment.slots[a_slot] = start_armor

	# Objetos iniciales del inventario (ranuras 0..3)
	var hp_pots: ItemInstance = LootGenerator.create_instance("potion_hp", GameEnums.ItemRarity.COMMON, 1, 3)
	if hp_pots != null:
		inventory.set_item(0, hp_pots)

	var mana_pots: ItemInstance = LootGenerator.create_instance("potion_mana", GameEnums.ItemRarity.COMMON, 1, 2)
	if mana_pots != null:
		inventory.set_item(1, mana_pots)

	if start_weapon_id == "":
		inventory.set_item(2, LootGenerator.create_instance("greatsword_2h", GameEnums.ItemRarity.MAGIC, 1, 1))

	var start_shards: ItemInstance = LootGenerator.create_instance("glorp_shard", GameEnums.ItemRarity.COMMON, 1, 5)
	if start_shards != null:
		inventory.set_item(3 if start_weapon_id == "" else 2, start_shards)

	buffs = BuffState.new()
	defeated_bosses = {}
	opened_chests = {}
	codex = {}
	quests = QuestLog.new()
	trades = TradeJournal.new()
	reserved = {}
	expedition = 0
	LegendaryOdds.pity = 0.0
	merchant = MerchantStock.new()
	merchant.reset(run_seed)
	bizarre_market = BizarreMarket.new()
	bizarre_market.reset(run_seed)

	_finish_reset()
	play_time = 0.0
	deaths = 0


# Común a partida nueva y cargada: estadísticas, vida llena y aviso a toda la interfaz.
func _finish_reset() -> void:
	recompute_stats(false)
	full_heal()
	if is_inside_tree():
		EventBus.player_level_changed.emit(level, xp, xp_to_next, unspent_attr_points)
		EventBus.shards_changed.emit(shards)
		EventBus.inventory_changed.emit()
		EventBus.equipment_changed.emit()
		EventBus.skill_tree_changed.emit()
		EventBus.skill_slots_changed.emit()


# --- Guardado ---

## Todo el progreso en tipos de JSON. No incluye vida, maná ni mejoras temporales: al cargar se
## vuelve al lobby con la vida llena, así que nunca se guarda un estado a medio morir.
func to_dict() -> Dictionary:
	var inv: Dictionary = {}
	for i: int in range(Inventory.CAPACITY):
		var it: ItemInstance = inventory.get_item(i)
		if it != null:
			inv[str(i)] = it.to_dict()
	var eq: Dictionary = {}
	for slot: int in equipment.slots:
		var it: ItemInstance = equipment.get_item(slot)
		if it != null:
			eq[str(slot)] = it.to_dict()
	return {
		"level": level, "xp": xp, "shards": shards, "run_seed": run_seed, "zone": current_zone_id,
		"attr_points": unspent_attr_points, "attrs": allocated_attrs.to_dict(),
		"skill_points": skill_tree.unspent_skill_points, "ranks": skill_tree.ranks.duplicate(),
		"skill_slots": Array(skill_tree.equipped_active_slots),
		"inventory": inv, "equipment": eq,
		"zones": discovered_zones.keys(), "bosses": defeated_bosses.keys(), "chests": opened_chests.keys(),
		"codex": codex.keys(), "legend_pity": LegendaryOdds.pity,
		"merchant": merchant.to_dict(), "bizarre_market": bizarre_market.to_dict(), "quests": quests.to_dict(), "trades": trades.to_dict(), "expedition": expedition, "appearance": appearance.duplicate(),
		"origin_story": origin_story,
		"play_time": play_time, "deaths": deaths,
	}


## Tolera campos ausentes, habilidades u objetos que ya no existen y tamaños distintos.
func load_dict(d: Dictionary) -> void:
	_initialized = true
	run_seed = _int_of(d, "run_seed", 1)
	level = maxi(1, _int_of(d, "level", 1))
	xp = maxi(0, _int_of(d, "xp", 0))
	xp_to_next = _xp_threshold_for_level(level)
	unspent_attr_points = maxi(0, _int_of(d, "attr_points", 0))
	allocated_attrs = StatBlock.from_dict(_dict_of(d, "attrs"))
	shards = maxi(0, _int_of(d, "shards", 0))
	current_zone_id = "hub"
	discovered_zones = _set_of(d, "zones")
	discovered_zones["hub"] = true
	defeated_bosses = _set_of(d, "bosses")
	opened_chests = _set_of(d, "chests")
	codex = _set_of(d, "codex")
	if not d.has("codex"): # partida anterior al códice
		for zone_id: String in defeated_bosses:
			codex[str(ZoneRegistry.get_zone(zone_id).get("boss", ""))] = true
		codex.erase("")
	var saved_pity: Variant = d.get("legend_pity")
	LegendaryOdds.pity = maxf(0.0, float(saved_pity)) if saved_pity is float or saved_pity is int else 0.0
	appearance = sanitize_appearance(d.get("appearance"))
	origin_story = SaveManager.clean_story(d.get("origin_story", ""))
	skill_tree = _load_skills(d)
	buffs = BuffState.new()

	inventory = Inventory.new()
	equipment = Equipment.new()
	var homeless: Array[ItemInstance] = []
	var eq: Dictionary = _dict_of(d, "equipment")
	for key: String in eq:
		var it: ItemInstance = ItemInstance.from_dict(eq[key] as Dictionary) if eq[key] is Dictionary else null
		if it == null:
			continue
		if equipment.slots.has(int(key)):
			equipment.slots[int(key)] = it
		else:
			homeless.append(it)
	var inv: Dictionary = _dict_of(d, "inventory")
	for key: String in inv:
		var it: ItemInstance = ItemInstance.from_dict(inv[key] as Dictionary) if inv[key] is Dictionary else null
		if it == null:
			continue
		if int(key) >= 0 and int(key) < Inventory.CAPACITY:
			inventory.set_item(int(key), it)
		else:
			homeless.append(it)
	for it: ItemInstance in homeless:
		inventory.add_item(it)

	quests = QuestLog.new()
	quests.load_dict(_dict_of(d, "quests"))
	trades = TradeJournal.new()
	trades.load_dict(_dict_of(d, "trades"))
	reserved = {}
	expedition = maxi(0, _int_of(d, "expedition", 0))
	merchant = MerchantStock.new()
	if d.get("merchant") is Dictionary:
		merchant.load_dict(d["merchant"] as Dictionary)
	else:
		merchant.reset(run_seed)
	bizarre_market = BizarreMarket.new()
	if d.get("bizarre_market") is Dictionary:
		bizarre_market.load_dict(d["bizarre_market"] as Dictionary)
	else:
		bizarre_market.reset(run_seed)
	_finish_reset()
	play_time = maxf(0.0, float(d.get("play_time", 0.0)))
	deaths = maxi(0, _int_of(d, "deaths", 0))


func sanitize_appearance(raw: Variant) -> Dictionary:
	var out: Dictionary = HeroArt.default_appearance()
	if raw is Dictionary:
		for id: String in out:
			var v: Variant = (raw as Dictionary).get(id)
			if v is float or v is int:
				out[id] = clampi(int(v), 0, HeroArt.option_count(id) - 1)
	return out


# Los puntos de una habilidad retirada, o por encima del rango máximo, se devuelven.
func _load_skills(d: Dictionary) -> SkillTreeState:
	var st := SkillTreeState.new()
	st.unspent_skill_points = maxi(0, _int_of(d, "skill_points", 0))
	var saved: Dictionary = _dict_of(d, "ranks")
	for id: String in saved:
		var rank: int = maxi(0, int(saved[id]))
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(id)
		var kept: int = mini(rank, node.max_rank) if node != null else 0
		if kept > 0:
			st.ranks[id] = kept
		st.unspent_skill_points += rank - kept
	var slots: Array = d.get("skill_slots") as Array if d.get("skill_slots") is Array else []
	for i: int in range(mini(slots.size(), SkillTreeState.ACTIVE_SLOT_COUNT)):
		var id: String = str(slots[i])
		if id != "" and st.get_equipped_slot_for(id) == -1:
			st.equip_active_skill(id, i)
	return st


static func _int_of(d: Dictionary, key: String, fallback: int) -> int:
	var v: Variant = d.get(key)
	return int(v) if v is float or v is int else fallback


static func _dict_of(d: Dictionary, key: String) -> Dictionary:
	return d[key] as Dictionary if d.get(key) is Dictionary else {}


static func _set_of(d: Dictionary, key: String) -> Dictionary:
	var out: Dictionary = {}
	if d.get(key) is Array:
		for v: Variant in (d[key] as Array):
			out[str(v)] = true
	return out


# Una zona limpia sube unos 2 niveles al principio y cerca de 1 al final: para la siguiente hace falta
# repetir expedición o cumplir encargos (tests/tools/balance_sim.gd).
func _xp_threshold_for_level(lvl: int) -> int:
	return int(500.0 * pow(float(maxi(1, lvl)), 1.5))


func _get_shield_cap_ratio() -> float:
	if get_tag_rank("white_nova") > 0:
		return 0.85
	return 0.65


func recompute_stats(preserve_ratio: bool = true) -> void:
	var old_max_hp: float = computed_stats.max_hp if computed_stats != null else 0.0
	var old_max_mana: float = computed_stats.max_mana if computed_stats != null else 0.0
	var skill_bonuses: StatBlock = skill_tree.get_total_passive_bonuses() if skill_tree != null else StatBlock.new()

	skill_bonuses.add_inplace(buffs.get_total())
	computed_stats = StatCalculator.compute(
		level,
		allocated_attrs,
		skill_bonuses,
		equipment.get_total_stat_bonuses(),
		equipment.get_weapon_summary()
	)

	if preserve_ratio and old_max_hp > 0.0:
		var hp_ratio: float = clampf(current_hp / old_max_hp, 0.0, 1.0)
		current_hp = clampf(computed_stats.max_hp * hp_ratio, 0.0, computed_stats.max_hp)
	else:
		current_hp = clampf(current_hp, 0.0, computed_stats.max_hp)

	if preserve_ratio and old_max_mana > 0.0:
		var mana_ratio: float = clampf(current_mana / old_max_mana, 0.0, 1.0)
		current_mana = clampf(computed_stats.max_mana * mana_ratio, 0.0, computed_stats.max_mana)
	else:
		current_mana = clampf(current_mana, 0.0, computed_stats.max_mana)

	current_shield = clampf(current_shield, 0.0, computed_stats.max_hp * _get_shield_cap_ratio())

	if is_inside_tree():
		EventBus.player_stats_changed.emit()
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)


func spend_attribute_point(attr_key: String) -> bool:
	if unspent_attr_points <= 0:
		return false
	var valid_keys: Array[String] = [
		"strength",
		"dexterity",
		"vitality",
		"intelligence",
		"white_magic",
		"dark_magic",
		"bizarre_tech",
	]
	if not valid_keys.has(attr_key):
		return false

	unspent_attr_points -= 1
	allocated_attrs.add_attr(attr_key, 1)
	recompute_stats(true)
	if is_inside_tree():
		EventBus.player_level_changed.emit(level, xp, xp_to_next, unspent_attr_points)
	return true


func invest_skill_point(node_id: String) -> Dictionary:
	if skill_tree == null:
		return {"ok": false, "reason": "Árbol no inicializado", "auto_bound_slot": -1}
	var res: Dictionary = skill_tree.invest_point(node_id)
	if bool(res.get("ok", false)):
		recompute_stats(true)
		if is_inside_tree():
			SoundManager.play_sfx("mastery" if is_mastered(node_id) else "skill_unlock")
			EventBus.skill_tree_changed.emit()
			EventBus.skill_slots_changed.emit()
	return res


func equip_active_skill(node_id: String, slot_idx: int) -> bool:
	if skill_tree == null:
		return false
	var ok: bool = skill_tree.equip_active_skill(node_id, slot_idx)
	if ok and is_inside_tree():
		EventBus.skill_slots_changed.emit()
	return ok


func get_skill_rank(node_id: String) -> int:
	if skill_tree == null:
		return 0
	return skill_tree.get_rank(node_id)


func is_mastered(node_id: String) -> bool:
	return skill_tree != null and skill_tree.is_mastered(node_id)


func get_tag_rank(tag: String) -> int:
	if skill_tree == null:
		return 0
	return skill_tree.get_tag_rank(tag)


func get_blood_fury_damage_mult() -> float:
	var rank: int = get_tag_rank("blood_fury")
	if rank <= 0 or computed_stats == null or computed_stats.max_hp <= 0.0:
		return 1.0
	var missing_ratio: float = clampf(1.0 - current_hp / computed_stats.max_hp, 0.0, 1.0)
	return 1.0 + missing_ratio * (0.28 + 0.17 * float(rank))


func gain_xp(amount: int) -> bool:
	if amount <= 0:
		return false
	var prev_level: int = level
	xp += amount
	var leveled_up: bool = false
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		unspent_attr_points += ATTR_POINTS_PER_LEVEL
		if skill_tree != null:
			skill_tree.unspent_skill_points += 1
		xp_to_next = _xp_threshold_for_level(level)
		leveled_up = true

	if leveled_up:
		recompute_stats(false)
		full_heal()
		if is_inside_tree():
			SoundManager.play_sfx("level_up", 0.02, -5.0)
			EventBus.skill_tree_changed.emit()
			EventBus.toast_message.emit(
				"¡Nivel %d! +%d Atributos con Orvelia · +1 Habilidad [T]" % [level, ATTR_POINTS_PER_LEVEL],
				Color("#FFD94A")
			)
			var unlocked: Array[Dictionary] = MealCatalog.unlocked_between(prev_level, level)
			if not unlocked.is_empty():
				var names: PackedStringArray = []
				for ing: Dictionary in unlocked:
					names.append(str(ing["name"]))
				var summary: String = ", ".join(names) if names.size() <= 3 else "%s, %s y %d más" % [names[0], names[1], names.size() - 2]
				EventBus.toast_message.emit(
					"Moraga tiene género nuevo: %s" % summary,
					Color("#D8CAA0")
				)

	if is_inside_tree():
		EventBus.player_level_changed.emit(level, xp, xp_to_next, unspent_attr_points)
	return leveled_up


func _on_enemy_killed_by_player(world_pos: Vector2) -> void:
	var rank: int = get_tag_rank("kill_harvest")
	if rank <= 0 or computed_stats == null:
		return
	var hp_gain: float = 8.0 * float(rank)
	var mana_gain: float = 6.0 * float(rank)
	current_hp = minf(computed_stats.max_hp, current_hp + hp_gain)
	current_mana = minf(computed_stats.max_mana, current_mana + mana_gain)
	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)
		EventBus.floating_text_requested.emit(
			world_pos + Vector2(0.0, -14.0),
			"+%dV +%dM" % [int(round(hp_gain)), int(round(mana_gain))],
			Color("#C97EFF")
		)


func add_item_to_inventory(item: ItemInstance) -> bool:
	var ok: bool = inventory.add_item(item)
	if ok and is_inside_tree():
		EventBus.inventory_changed.emit()
	return ok


## Cuántas unidades de esa pieza están ofrecidas en un trato: no se tocan hasta que acabe.
func reserved_of(item: ItemInstance) -> int:
	return int(reserved.get(item.uid, 0)) if item != null else 0


func equip_from_inventory(inv_index: int, target_slot: int = -1) -> Dictionary:
	if reserved_of(inventory.get_item(inv_index)) > 0:
		return {"ok": false, "message": "Está ofrecido en el trato"}
	var result: Dictionary = equipment.equip_from_inventory(inventory, inv_index, target_slot)
	if bool(result.get("ok", false)):
		recompute_stats(true)
		if is_inside_tree():
			SoundManager.play_sfx("equip")
			EventBus.inventory_changed.emit()
			EventBus.equipment_changed.emit()
	return result


func unequip_to_inventory(slot: int) -> bool:
	var ok: bool = equipment.unequip_to_inventory(inventory, slot)
	if ok:
		recompute_stats(true)
		if is_inside_tree():
			EventBus.inventory_changed.emit()
			EventBus.equipment_changed.emit()
	return ok


func use_consumable_from_inventory(slot_idx: int) -> bool:
	var peek: ItemInstance = inventory.get_item(slot_idx)
	if peek != null and reserved_of(peek) >= peek.quantity:
		EventBus.toast_message.emit("Está ofrecido en el trato", Color("#FF8A94"))
		return false
	if peek != null and peek.is_consumable():
		var why_not: String = ConsumableEffects.can_use(peek)
		if why_not != "":
			EventBus.toast_message.emit(why_not, Color("#FF8A94"))
			return false
	var consumed: ItemInstance = inventory.consume_one_at(slot_idx)
	if consumed == null or consumed.base_data == null:
		return false

	ConsumableEffects.apply(consumed)
	if consumed.base_data.heal_hp > 0.0:
		current_hp = minf(computed_stats.max_hp, current_hp + consumed.base_data.heal_hp)
	if consumed.base_data.restore_mana > 0.0:
		current_mana = minf(computed_stats.max_mana, current_mana + consumed.base_data.restore_mana)

	if is_inside_tree():
		SoundManager.play_sfx("potion")
		EventBus.inventory_changed.emit()
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)
	return true


func use_belt_slot(belt_index: int) -> bool:
	if belt_index < 0 or belt_index > 3:
		return false
	return use_consumable_from_inventory(belt_index)


func full_heal() -> void:
	current_hp = computed_stats.max_hp
	current_mana = computed_stats.max_mana
	current_shield = 0.0
	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)


func damage_player(raw_amount: float, damage_type: int) -> float:
	var raw: float = raw_amount * ZoneDifficulty.damage_mult(ZoneRegistry.tier_of(current_zone_id))
	var mitigated: float = StatCalculator.calculate_incoming_damage(raw, damage_type, computed_stats)
	if mitigated <= 0.0:
		return 0.0

	var remaining: float = mitigated
	if current_shield > 0.0:
		var absorbed: float = minf(current_shield, remaining)
		current_shield -= absorbed
		remaining -= absorbed

	if remaining > 0.0:
		current_hp = maxf(0.0, current_hp - remaining)

	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)
	return mitigated


func spend_mana(cost: float) -> bool:
	if cost < 0.0 or current_mana < cost:
		return false
	current_mana -= cost
	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)
	return true


func add_shield(amount: float) -> void:
	if amount <= 0.0:
		return
	var cap: float = computed_stats.max_hp * _get_shield_cap_ratio()
	current_shield = clampf(current_shield + amount, 0.0, cap)
	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)


func add_shards(amount: int) -> void:
	if amount <= 0:
		return
	shards += amount
	if is_inside_tree():
		EventBus.shards_changed.emit(shards)


func spend_shards(amount: int) -> bool:
	if amount < 0 or shards < amount:
		return false
	shards -= amount
	if is_inside_tree():
		EventBus.shards_changed.emit(shards)
	return true


## Nueva salida desde el Bastión. La llama quien decide el viaje (en una sala, cada equipo la suya).
func begin_expedition() -> void:
	expedition += 1
	opened_chests = {}
	if is_inside_tree():
		EventBus.expedition_started.emit(expedition)


func discover_zone(zone_id: String) -> void:
	if zone_id == "":
		return
	discovered_zones[zone_id] = true


## Zona más avanzada que ha pisado; marca qué botín puede salir en tienda y dispensador.
func progress_tier() -> int:
	var best: int = 1
	for zone_id: String in discovered_zones:
		best = maxi(best, ZoneRegistry.tier_of(zone_id))
	return best


## Añade una ficha al códice la primera vez que se encuentra a ese personaje.
func discover_character(id: String) -> void:
	if codex.has(id) or CodexData.get_entry(id).is_empty():
		return
	codex[id] = true
	if is_inside_tree():
		EventBus.codex_entry_unlocked.emit(id)


func gamble_bizarre_item(cost: int = 20) -> Dictionary:
	if shards < cost:
		return {
			"ok": false,
			"item": null,
			"message": "Esquirlas insuficientes (necesitas %d)" % cost,
		}
	if inventory.find_free_slot() == -1:
		return {
			"ok": false,
			"item": null,
			"message": "Inventario lleno",
		}

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var tier: int = progress_tier()
	var rarity: int = GameEnums.ItemRarity.MAGIC
	if LegendaryOdds.roll("dispenser", tier, rng):
		rarity = GameEnums.ItemRarity.UNIQUE
	elif rng.randf() < 0.36:
		rarity = GameEnums.ItemRarity.RARE

	var tree_pts: Dictionary = skill_tree.get_all_tree_points() if skill_tree != null else {}
	var item: ItemInstance = LootGenerator.generate_item(level + 1, rarity, rng, tree_pts, tier)
	if item == null:
		return {
			"ok": false,
			"item": null,
			"message": "Error al generar objeto",
		}

	if not add_item_to_inventory(item):
		return {
			"ok": false,
			"item": null,
			"message": "Inventario lleno",
		}

	spend_shards(cost)
	return {
		"ok": true,
		"item": item,
		"message": "¡Obtuviste %s!" % item.display_name,
	}
