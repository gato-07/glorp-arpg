extends Node

var level: int = 1:
	set(v):
		level = v
		if equipment != null:
			equipment.wearer_level = v
var xp: int = 0
var xp_to_next: int = 100
const ATTR_POINTS_PER_LEVEL: int = 3
const RESPEC_FREE_MAX_LEVEL: int = 5
const RESPEC_BASE_COST: int = 40
const RESPEC_PER_POINT_COST: int = 12
const RESPEC_COMBAT_RANGE: float = 240.0
const PRIMARY_ATTR_KEYS: Array[String] = [
	"strength", "dexterity", "vitality", "intelligence",
	"white_magic", "dark_magic", "bizarre_tech",
]

var unspent_attr_points: int = 5
var allocated_attrs: StatBlock = StatBlock.new()
var skill_tree: SkillTreeState = SkillTreeState.new()
## Veces que este personaje ha reiniciado habilidades o atributos (el primero es gratis hasta nv. 5).
var skill_respecs: int = 0
var attr_respecs: int = 0
var shards: int = 0
var current_zone_id: String = "hub"
var discovered_zones: Dictionary = {}
var inventory: Inventory = Inventory.new()
## Alijo del Bastión de este personaje (ver Stash). Nunca viaja por la red.
var stash: Stash = Stash.new()
var equipment: Equipment = Equipment.new():
	set(v):
		equipment = v
		equipment.wearer_level = level
var computed_stats: ComputedStats = ComputedStats.new()
## Con dos armas, la ficha de cada mano por separado: ranura -> ComputedStats.
var _hand_stats: Dictionary = {}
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
# Fracción de experiencia extra que aún no llega a un punto entero.
var _xp_rest: float = 0.0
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
## Número de salida desde el Bastión. Cada expedición trae jefes, cofres, lugares y género de Bibb nuevos.
var expedition: int = 0
## Mapas recordados de todas las expediciones
var atlas: MapAtlas = MapAtlas.new()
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
	skill_respecs = 0
	attr_respecs = 0
	shards = 25
	current_zone_id = "hub"
	discovered_zones = {"hub": true}
	inventory = Inventory.new()
	stash = Stash.new()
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
	atlas = MapAtlas.new()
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
	_xp_rest = 0.0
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

## Todo el progreso en tipos de JSON. No incluye vida, maná ni mejoras temporales, salvo la comida de
## Moraga, que se paga: al cargar se vuelve al lobby con la vida llena, así que nunca se guarda un estado a medio morir.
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
		"skill_respecs": skill_respecs, "attr_respecs": attr_respecs,
		"inventory": inv, "equipment": eq, "stash": stash.to_dict(),
		"zones": discovered_zones.keys(), "bosses": defeated_bosses.keys(), "chests": opened_chests.keys(),
		"codex": codex.keys(), "legend_pity": LegendaryOdds.pity,
		"merchant": merchant.to_dict(), "bizarre_market": bizarre_market.to_dict(), "quests": quests.to_dict(), "trades": trades.to_dict(), "expedition": expedition, "appearance": appearance.duplicate(),
		"origin_story": origin_story,
		"meal": MealCatalog.to_save(),
		"play_time": play_time, "deaths": deaths, "atlas": atlas.to_list(),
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
	skill_respecs = maxi(0, _int_of(d, "skill_respecs", 0))
	attr_respecs = maxi(0, _int_of(d, "attr_respecs", 0))
	shards = maxi(0, _int_of(d, "shards", 0))
	current_zone_id = "hub"
	discovered_zones = _set_of(d, "zones")
	discovered_zones["hub"] = true
	defeated_bosses = _set_of(d, "bosses")
	open_past_archon() # partidas de cuando la Catedral era el final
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
	stash = Stash.new()
	stash.load_dict(_dict_of(d, "stash"))

	quests = QuestLog.new()
	quests.load_dict(_dict_of(d, "quests"))
	trades = TradeJournal.new()
	trades.load_dict(_dict_of(d, "trades"))
	reserved = {}
	expedition = maxi(0, _int_of(d, "expedition", 0))
	atlas = MapAtlas.new()
	atlas.load_list(d.get("atlas"))
	merchant = MerchantStock.new()
	if d.get("merchant") is Dictionary:
		merchant.load_dict(d["merchant"] as Dictionary)
	else:
		merchant.reset(run_seed)
	var played: Variant = d.get("play_time")
	play_time = maxf(0.0, float(played)) if (played is float or played is int) and is_finite(float(played)) else 0.0
	bizarre_market = BizarreMarket.new() # su reloj cuenta en play_time
	if d.get("bizarre_market") is Dictionary:
		bizarre_market.load_dict(d["bizarre_market"] as Dictionary)
	else:
		bizarre_market.reset(run_seed)
	MealCatalog.restore(d.get("meal"))
	_finish_reset()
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
	st.restore_slots(slots)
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
const XP_SOFT: float = 12.0


func _xp_threshold_for_level(lvl: int) -> int:
	# Pasado XP_SOFT el escalón crece más despacio: las últimas zonas piden tres niveles cada una
	var l: float = float(maxi(1, lvl))
	return int(500.0 * pow(minf(l, XP_SOFT), 1.5) * pow(maxf(1.0, l / XP_SOFT), 0.2))


func _get_shield_cap_ratio() -> float:
	if get_tag_rank("white_nova") > 0:
		return 0.85
	return 0.65


## Daño y ritmo del arma de esa mano. Con una sola arma es la ficha de siempre.
func hand_stats(slot: int) -> ComputedStats:
	return _hand_stats.get(slot, computed_stats)


func recompute_stats(preserve_ratio: bool = true) -> void:
	var old_max_hp: float = computed_stats.max_hp if computed_stats != null else 0.0
	var old_max_mana: float = computed_stats.max_mana if computed_stats != null else 0.0
	var skill_bonuses: StatBlock = skill_tree.get_total_passive_bonuses() if skill_tree != null else StatBlock.new()

	var temporary: StatBlock = buffs.get_total()
	skill_bonuses.add_inplace(temporary)
	var gear: StatBlock = equipment.get_total_stat_bonuses()
	computed_stats = StatCalculator.compute(level, allocated_attrs, skill_bonuses, gear, equipment.get_weapon_summary())
	computed_stats.xp_gain = clampf(temporary.xp_gain_bonus, 0.0, MealCatalog.XP_CAP)
	_hand_stats.clear()
	if equipment.is_dual_wielding():
		for slot: int in [GameEnums.EquipSlot.MAIN_HAND, GameEnums.EquipSlot.OFF_HAND]:
			_hand_stats[slot] = StatCalculator.compute(level, allocated_attrs, skill_bonuses, gear, equipment.get_hand_summary(slot))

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
	if not PRIMARY_ATTR_KEYS.has(attr_key):
		return false

	unspent_attr_points -= 1
	allocated_attrs.add_attr(attr_key, 1)
	recompute_stats(true)
	if is_inside_tree():
		EventBus.player_level_changed.emit(level, xp, xp_to_next, unspent_attr_points)
	return true


# --- Reinicios (habilidades y atributos) -------------------------------------------

func respec_skills_spent() -> int:
	return skill_tree.get_total_points_spent() if skill_tree != null else 0


func respec_attributes_spent() -> int:
	if allocated_attrs == null:
		return 0
	var total: int = 0
	for key: String in PRIMARY_ATTR_KEYS:
		total += allocated_attrs.get_attr(key)
	return total


## Coste en Esquirlas de reiniciar habilidades: el primero es gratis hasta nivel 5.
func respec_cost_skills() -> int:
	var spent: int = respec_skills_spent()
	if spent <= 0:
		return 0
	if skill_respecs == 0 and level <= RESPEC_FREE_MAX_LEVEL:
		return 0
	return RESPEC_BASE_COST + RESPEC_PER_POINT_COST * spent


## Coste en Esquirlas de reiniciar atributos: el primero es gratis hasta nivel 5.
func respec_cost_attributes() -> int:
	var spent: int = respec_attributes_spent()
	if spent <= 0:
		return 0
	if attr_respecs == 0 and level <= RESPEC_FREE_MAX_LEVEL:
		return 0
	return RESPEC_BASE_COST + RESPEC_PER_POINT_COST * spent


## Motivo por el que el combate impide reiniciar habilidades ahora mismo; "" si está despejado.
func respec_combat_reason() -> String:
	if not is_inside_tree():
		return ""
	var tree: SceneTree = get_tree()
	var player: Node2D = tree.get_first_node_in_group("player") as Node2D
	if player == null or not is_instance_valid(player):
		return ""
	if (player.has_method("is_down") and bool(player.call("is_down"))) or bool(player.get("_respawning")):
		return "No puedes reiniciar mientras estás caído"
	if float(player.get("_hurt_timer")) > 0.0 or float(player.get("_whirlwind_timer")) > 0.0 or float(player.get("_forced_time")) > 0.0:
		return "No puedes reiniciar en combate"
	var ps_combat: Object = player.get("passives") as Object
	if ps_combat != null and "fight_timer" in ps_combat and float(ps_combat.get("fight_timer")) > 0.0:
		return "No puedes reiniciar en combate"
	var here: Vector2 = player.global_position
	for node: Node in tree.get_nodes_in_group("enemies"):
		var foe: Node2D = node as Node2D
		if foe == null or not is_instance_valid(foe) or foe.is_queued_for_deletion() or foe is TrainingDummy:
			continue
		if bool(foe.get("_dead")) or float(foe.get("hp")) <= 0.0:
			continue
		if foe.is_in_group("boss"):
			if bool(foe.get("_activated")) or here.distance_to(foe.global_position) <= RESPEC_COMBAT_RANGE:
				return "No puedes reiniciar en combate con el jefe"
			continue
		if foe.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		var dist: float = here.distance_to(foe.global_position)
		var aggro: float = float(foe.get("_aggro_range"))
		var status_ref: Object = foe.get("status") as Object
		var fighting: bool = (status_ref != null and bool(status_ref.call("any_active"))) or float(foe.get("_windup_timer")) > 0.0 or float(foe.get("_hurt_timer")) > 0.0
		if dist <= maxf(RESPEC_COMBAT_RANGE, aggro) or fighting:
			return "Bloqueado: hay enemigos despiertos cerca"
	var wr: Node = tree.get_first_node_in_group("world_root")
	if wr != null and wr.has_method("get_effects_layer"):
		var fx: Node = wr.call("get_effects_layer") as Node
		if fx != null:
			for n: Node in fx.get_children():
				if n is Node2D and not n.is_queued_for_deletion() and n.has_method("is_from_player") and not bool(n.call("is_from_player")):
					if (n as Node2D).global_position.distance_to(here) <= RESPEC_COMBAT_RANGE + 20.0:
						return "No puedes reiniciar en combate"
	return ""


func can_respec_skills() -> Dictionary:
	var spent: int = respec_skills_spent()
	var free: bool = skill_respecs == 0 and level <= RESPEC_FREE_MAX_LEVEL
	var cost: int = respec_cost_skills()
	if skill_tree == null or spent <= 0:
		return {"ok": false, "spent": 0, "cost": 0, "free": free, "reason": "No hay puntos de habilidad que reiniciar"}
	var combat: String = respec_combat_reason()
	if combat != "":
		return {"ok": false, "spent": spent, "cost": cost, "free": free, "reason": combat}
	if shards < cost:
		return {"ok": false, "spent": spent, "cost": cost, "free": free, "reason": "Faltan %d Esquirlas" % (cost - shards)}
	return {"ok": true, "spent": spent, "cost": cost, "free": free, "reason": ""}


func can_respec_attributes() -> Dictionary:
	var spent: int = respec_attributes_spent()
	var free: bool = attr_respecs == 0 and level <= RESPEC_FREE_MAX_LEVEL
	var cost: int = respec_cost_attributes()
	if allocated_attrs == null or spent <= 0:
		return {"ok": false, "spent": 0, "cost": 0, "free": free, "reason": "No hay puntos de atributo que reiniciar"}
	if shards < cost:
		return {"ok": false, "spent": spent, "cost": cost, "free": free, "reason": "Faltan %d Esquirlas" % (cost - shards)}
	return {"ok": true, "spent": spent, "cost": cost, "free": free, "reason": ""}


## Reinicio atómico del árbol de habilidades: o cobra y limpia todo, o no toca nada.
func respec_skills() -> Dictionary:
	var check: Dictionary = can_respec_skills()
	if not bool(check["ok"]):
		return {"ok": false, "refunded": 0, "cost": int(check["cost"]), "reason": str(check["reason"])}
	var cost: int = int(check["cost"])
	var old_hp: float = current_hp
	var old_mana: float = current_mana
	if cost > 0 and not spend_shards(cost):
		return {"ok": false, "refunded": 0, "cost": cost, "reason": "Faltan %d Esquirlas" % (cost - shards)}
	skill_respecs += 1
	var refunded: int = skill_tree.reset_all()
	_cleanup_after_skill_respec()
	_recompute_after_respec(old_hp, old_mana)
	if is_inside_tree():
		EventBus.skill_tree_changed.emit()
		EventBus.skill_slots_changed.emit()
		if SaveManager.has_current():
			SaveManager.save_current()
	return {"ok": true, "refunded": refunded, "cost": cost, "reason": ""}


## Reinicio atómico de los atributos gastados con Orvelia: conserva bonos innatos y equipo.
func respec_attributes() -> Dictionary:
	var check: Dictionary = can_respec_attributes()
	if not bool(check["ok"]):
		return {"ok": false, "refunded": 0, "cost": int(check["cost"]), "reason": str(check["reason"])}
	var cost: int = int(check["cost"])
	var spent: int = int(check["spent"])
	var old_hp: float = current_hp
	var old_mana: float = current_mana
	if cost > 0 and not spend_shards(cost):
		return {"ok": false, "refunded": 0, "cost": cost, "reason": "Faltan %d Esquirlas" % (cost - shards)}
	attr_respecs += 1
	for key: String in PRIMARY_ATTR_KEYS:
		allocated_attrs.add_attr(key, -allocated_attrs.get_attr(key))
	unspent_attr_points += spent
	_recompute_after_respec(old_hp, old_mana)
	if is_inside_tree():
		EventBus.player_level_changed.emit(level, xp, xp_to_next, unspent_attr_points)
		if SaveManager.has_current():
			SaveManager.save_current()
	return {"ok": true, "refunded": spent, "cost": cost, "reason": ""}


# Recalcula estadísticas ajustando vida y maná al nuevo techo sin curar gratis ni matar al héroe.
func _recompute_after_respec(old_hp: float, old_mana: float) -> void:
	recompute_stats(true)
	if old_hp > 0.0:
		current_hp = clampf(maxf(minf(current_hp, old_hp), minf(old_hp, 1.0)), 0.0, computed_stats.max_hp)
	else:
		current_hp = 0.0
	current_mana = clampf(minf(current_mana, old_mana), 0.0, computed_stats.max_mana)
	if is_inside_tree():
		EventBus.player_vitals_changed.emit(
			current_hp,
			computed_stats.max_hp,
			current_mana,
			computed_stats.max_mana,
			current_shield
		)


# Limpia invocaciones, esperas, auras, pasivas y maestrías locales (sin tocar fantasmas ajenos).
# Evita referenciar clases de src/entities/ para no cerrar un ciclo de carga con el autoload GameState.
func _cleanup_after_skill_respec() -> void:
	current_shield = 0.0
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	var player: Node2D = tree.get_first_node_in_group("player") as Node2D
	var wr: Node = tree.get_first_node_in_group("world_root")
	var containers: Array[Node] = []
	if player != null and player.get_parent() != null:
		containers.append(player.get_parent())
	if wr != null and wr.has_method("get_effects_layer"):
		var fx: Variant = wr.call("get_effects_layer")
		if fx is Node and not containers.has(fx):
			containers.append(fx as Node)
	for container: Node in containers:
		for child: Node in container.get_children():
			if child.is_queued_for_deletion():
				continue
			var scr: Script = child.get_script() as Script
			if scr == null:
				continue
			var spath: String = scr.resource_path
			var is_skill_obj: bool = (
				(spath.begins_with("res://src/entities/skills/") and "ghost_of" in child)
				or spath == "res://src/entities/turret.gd"
				or spath == "res://src/entities/shadow_clone.gd"
			)
			if is_skill_obj and int(child.get("ghost_of")) == 0:
				child.queue_free()
	for g: String in ["turrets", "shadow_clones", "hornet_drones", "skill_mines", "tesla_fences", "umbral_tentacles", "void_avatars", "war_totems", FieldBattery.GROUP, SpellTwin.GROUP, DawnChoir.GROUP, EndlessStep.GROUP]:
		for n: Node in tree.get_nodes_in_group(g):
			if not n.is_queued_for_deletion() and int(n.get("ghost_of")) == 0:
				n.queue_free()
	buffs.drop(DawnBell.BUFF_ID)
	if not Net.is_online(): # en sala pueden ser de otro Brujo: caducan solas
		for foe: Node in tree.get_nodes_in_group("enemies"):
			(foe.get("status") as StatusEffects).drop_curses()
	if player == null or not is_instance_valid(player):
		return
	var slot_ids: Array = player.get("_slot_skill_ids") as Array
	if slot_ids != null:
		for i: int in range(slot_ids.size()):
			slot_ids[i] = ""
	var parked: Dictionary = player.get("_parked_cooldowns") as Dictionary
	if parked != null:
		parked.clear()
	var cds: Array = player.get("_cooldowns") as Array
	if cds != null:
		for i: int in range(2, cds.size()):
			cds[i] = 0.0
	player.set("_warcry_timer", 0.0)
	player.set("_whirlwind_timer", 0.0)
	player.set("_whirlwind_hits_left", 0)
	player.set("_stealth_timer", 0.0)
	var ps: Object = player.get("passives") as Object
	if ps != null:
		ps.set("clearcast", false)
		ps.set("frenzy_stacks", 0)
		ps.set("frenzy_timer", 0.0)
		ps.set("last_stand_cd", 0.0)
		ps.set("retribution_cd", 0.0)
		ps.set("plating_cd", 0.0)
		ps.set("ambush_timer", 0.0)
		ps.set("ambush_bonus", 0.0)
		ps.set("totem_timer", 0.0)
		ps.set("totem_bonus", 0.0)
		ps.set("avatar_timer", 0.0)
		ps.set("avatar_bonus", 0.0)
		ps.set("grudge_stacks", 0)
		ps.set("grudge_timer", 0.0)
		ps.set("grudge_cd", 0.0)
		ps.set("guard", null)
		ps.set("undying", null)
		ps.set("coil_cd", 0.0)
		ps.set("smoke_timer", 0.0)
		ps.set("swift_timer", 0.0)
		var recasts: Dictionary = ps.get("recasts") as Dictionary
		if recasts != null:
			recasts.clear()
		ps.set("_device_hit", 0)
		ps.set("_splash_frame", -1)
		ps.set("_ambush_frame", -1)
		var arcane: Object = ps.get("arcane") as Object
		if arcane != null:
			arcane.call("clear")
			arcane.set("_chalice_cd", 0.0)
	var net_node: Node = get_node_or_null("/root/Net")
	for child: Node in player.get_children():
		var scr: Script = child.get_script() as Script
		if scr != null and scr.resource_path == "res://src/entities/skills/arcane_orbs.gd":
			child.set("_count", 0)
			child.set("_mastered", false)
			child.set("_flare", 0.0)
			var hits: Dictionary = child.get("_hit_until") as Dictionary
			if hits != null:
				hits.clear()
			(child as CanvasItem).visible = false
			if bool(child.get("_tracked")):
				child.set("_tracked", false)
				if net_node != null and net_node.get("ghosts") != null:
					(net_node.get("ghosts") as Object).call("untrack", child)
			(child as CanvasItem).queue_redraw()
	player.queue_redraw()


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


## Experiencia de un enemigo de ese nivel, con lo que ayuda a quien va por debajo y lo que recorta a quien va sobrado.
func gain_foe_xp(amount: int, foe_level: int) -> bool:
	return gain_xp(roundi(float(amount) * ZoneDifficulty.catch_up(foe_level, level)))


## Toda la experiencia pasa por aquí (enemigos, jefes y encargos), y aquí se aplica una sola vez la
## ganancia de la comida. En una sala cada equipo suma la suya: solo viaja la muerte del enemigo.
func gain_xp(amount: int) -> bool:
	if amount <= 0:
		return false
	amount += _extra_xp(amount)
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


# Lo que sobra al redondear se guarda para la siguiente: de uno en uno también se cobra entero.
func _extra_xp(amount: int) -> int:
	if computed_stats == null or computed_stats.xp_gain <= 0.0:
		return 0
	var extra: float = float(amount) * computed_stats.xp_gain + _xp_rest
	var whole: int = floori(extra + 0.0001)
	_xp_rest = maxf(0.0, extra - float(whole))
	return whole


func _on_enemy_killed_by_player(world_pos: Vector2) -> void:
	var rank: int = get_tag_rank("kill_harvest")
	if rank <= 0 or computed_stats == null:
		return
	# La Vida comparte tope con el resto de la curación: Player.apply_leech
	var player: Player = get_tree().get_first_node_in_group("player") as Player if is_inside_tree() else null
	var hp_gain: float = player.apply_leech(3.0 * float(rank)) if player != null else 0.0
	var mana_gain: float = player.passives.gain_mana(4.0 * float(rank)) if player != null else 0.0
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


## Ranura donde se pondría sola una pieza del suelo, o -1. Nunca quita nada, ni estrena la segunda
## mano con otra arma, ni vuelve a poner lo que el jugador tiró.
func auto_equip_slot(item: ItemInstance) -> int:
	if item == null or not item.is_equippable() or item.is_quest() or item.has_meta(&"thrown") or item.level_block(level) != "":
		return -1
	var slot: int = equipment.get_default_slot_for(item)
	if not equipment.slots.has(slot) or equipment.get_item(slot) != null:
		return -1
	if item.base_data.category == GameEnums.ItemCategory.WEAPON:
		var off_only: bool = item.base_data.handedness == GameEnums.WeaponHandedness.OFFHAND_ONLY
		var off: ItemInstance = equipment.get_item(GameEnums.EquipSlot.OFF_HAND)
		if off_only and equipment.is_offhand_blocked_by_two_hand():
			return -1
		if not off_only and (slot != GameEnums.EquipSlot.MAIN_HAND or off != null and (item.base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND or ItemScaling.is_attack_weapon(off.base_data))):
			return -1
	return slot


## Se pone la pieza recogida si su ranura está libre; no pasa por la bolsa.
func auto_equip(item: ItemInstance) -> bool:
	var slot: int = auto_equip_slot(item)
	if slot < 0:
		return false
	equipment.slots[slot] = item
	recompute_stats(true)
	if is_inside_tree():
		SoundManager.play_sfx("equip")
		EventBus.equipment_changed.emit()
		EventBus.toast_message.emit("Te pones: %s" % item.display_name, GameEnums.rarity_color(item.rarity))
	return true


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

	ConsumableEffects.apply(consumed) # la Vida y el maná llegan poco a poco: BuffState.drink()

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
	var raw: float = raw_amount * ZoneDifficulty.damage_mult(ZoneRegistry.step_of(current_zone_id))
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


## Quien ya venció al Arconte tiene las Dunas en el mapa de viaje.
func open_past_archon() -> void:
	if defeated_bosses.has("dungeon_boss"):
		discovered_zones[ZoneRegistry.neighbor("dungeon_boss", 1)] = true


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


## Una tirada del dispensador. Sin coste explícito, el de MerchantStock.dispenser_price(). El simulador
## pasa su propio azar para poder repetir la medida.
func gamble_bizarre_item(cost: int = -1, rng: RandomNumberGenerator = null) -> Dictionary:
	if cost < 0:
		cost = MerchantStock.dispenser_price()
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

	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var tier: int = progress_tier()
	var rarity: int = GameEnums.ItemRarity.MAGIC
	if LegendaryOdds.roll("dispenser", tier, rng):
		rarity = GameEnums.ItemRarity.UNIQUE
	elif rng.randf() < MerchantStock.DISPENSER_RARE:
		rarity = GameEnums.ItemRarity.RARE

	var tree_pts: Dictionary = skill_tree.get_all_tree_points() if skill_tree != null else {}
	var item: ItemInstance = LootGenerator.generate_item(MerchantStock.gear_level(), rarity, rng, tree_pts, tier)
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
