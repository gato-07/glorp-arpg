extends RefCounted
## Escala del equipo: crecimiento, paridad entre armas, rarezas, franjas por zona, premios de Juan y
## piezas guardadas con la escala anterior.

const LEVELS: Array[int] = [1, 5, 10, 15]
const TREES: Array[String] = ["cleric", "mage", "warlock", "engineer", "ninja", "orc"]
const RARE: int = GameEnums.ItemRarity.RARE
const MAGIC: int = GameEnums.ItemRarity.MAGIC
const UNIQUE: int = GameEnums.ItemRarity.UNIQUE

var _check: Callable
var _gs: Node


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_gs = tree.root.get_node("GameState")
	_gs.call("start_new_run", 4242)
	_growth()
	_weapons()
	_budgets()
	_rarities()
	_bands()
	_drops()
	_juan()
	_market()
	_old_saves()
	_trade()
	_tooltip()
	_gs.call("start_new_run", 777)


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, "Escala: " + msg)


func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


## Valor de una pieza entera en puntos: bonos, armadura y daño del arma.
func _value(it: ItemInstance) -> float:
	var d: ItemData = it.base_data
	var v: float = ItemScaling.worth_at(it.get_total_bonuses(), it.item_level) + it.armor() * ItemScaling.ARMOR_WORTH
	if ItemScaling.is_attack_weapon(d):
		v += ItemScaling.growth(it.item_level) * ItemScaling.ONE_HAND_BLOW * (ItemScaling.TWO_HAND_RATIO if d.handedness == GameEnums.WeaponHandedness.TWO_HAND else 1.0)
	return v


func _growth() -> void:
	_ok(is_equal_approx(ItemScaling.growth(1), 1.0) and is_equal_approx(ItemScaling.growth(2), 1.12), "nivel 1 es la referencia y cada nivel suma un 12%")
	var ok: bool = true
	for l: int in range(1, 60):
		var step: float = ItemScaling.growth(l + 1) / ItemScaling.growth(l)
		ok = ok and step > 1.0 and step <= 1.1201
	_ok(ok, "crece siempre y sin saltos")
	var blade: ItemInstance = LootGenerator.create_instance("iron_blade_1h")
	_ok(blade.damage_range() == Vector2(22.0, 35.0) and is_equal_approx(blade.base_data.base_attack_speed, 1.15), "la hoja inicial pega como siempre a nivel 1")
	var eq := Equipment.new()
	for l: int in LEVELS:
		eq.slots[GameEnums.EquipSlot.MAIN_HAND] = LootGenerator.create_instance("iron_blade_1h", 0, l)
		_ok(is_equal_approx(float(eq.get_weapon_summary()["max_damage"]), roundf(35.0 * ItemScaling.growth(l))), "el equipo entrega el daño ya escalado a nivel %d" % l)
	for id: String in ["claws_1h", "teddy_relic", "bear_pelt", "greatsword_2h"]: # con bloque propio: los demás únicos sortean sus afijos
		var a: Dictionary = LootGenerator.create_instance(id, UNIQUE, 1).get_total_bonuses().to_dict()
		var b: Dictionary = LootGenerator.create_instance(id, UNIQUE, 40).get_total_bonuses().to_dict()
		for key: String in ItemScaling.PCT:
			if a.has(key) and b.has(key) and float(a[key]) >= 0.02:
				_ok(float(b[key]) <= float(a[key]) * 1.75, "%s: %s apenas crece" % [id, key])


func _weapons() -> void:
	for l: int in LEVELS:
		var sums: Array[float] = [0.0, 0.0]
		var n: Array[int] = [0, 0]
		var lo: Array[float] = [INF, INF]
		var hi: Array[float] = [0.0, 0.0]
		for d: ItemData in ItemDatabase.get_all_items():
			if not ItemScaling.is_attack_weapon(d):
				continue
			var two: int = int(d.handedness == GameEnums.WeaponHandedness.TWO_HAND)
			var dps: float = ItemScaling.weapon_dps(d, l)
			sums[two] += dps
			n[two] += 1
			lo[two] = minf(lo[two], dps)
			hi[two] = maxf(hi[two], dps)
		for two: int in range(2):
			var mean: float = sums[two] / n[two]
			_ok(lo[two] >= mean * 0.88 and hi[two] <= mean * 1.12, "nivel %d, %d manos: %d armas entre %.0f y %.0f DPS (media %.0f)" % [l, two + 1, n[two], lo[two], hi[two], mean])
			print("  [DPS] nivel %d, %d mano(s): %.0f - %.0f, media %.0f" % [l, two + 1, lo[two], hi[two], mean])
		var ratio: float = (sums[1] / n[1]) / (sums[0] / n[0])
		_ok(ratio >= 1.35 and ratio <= 1.5, "nivel %d: dos manos rinde x%.2f" % [l, ratio])


func _budgets() -> void:
	var off: Array[String] = []
	for d: ItemData in ItemDatabase.get_all_items():
		if ItemScaling.STARTERS.has(d.id) or not ItemInstance.new().is_equippable() and d.max_stack > 1 or d.quest or d.category in [GameEnums.ItemCategory.MATERIAL, GameEnums.ItemCategory.CONSUMABLE]:
			continue
		var it: ItemInstance = LootGenerator.create_instance(d.id, 0, 10)
		var r: float = _value(it) / (ItemScaling.budget(d) * ItemScaling.growth(10))
		if r < 0.82 or r > 1.18:
			off.append("%s x%.2f" % [d.id, r])
	_ok(off.is_empty(), "ningún objeto se sale del presupuesto de su ranura (%s)" % ", ".join(off))
	for d: ItemData in ItemDatabase.get_all_items():
		var b: StatBlock = ItemScaling.base_bonuses(d, 15) if d.max_stack == 1 and not d.quest else StatBlock.new()
		if b.life_leech_bonus > 0.025 or b.attack_speed_bonus > 0.10 or b.move_speed_bonus > 15.0:
			_ok(false, "%s pasa los topes de robo de vida o velocidad" % d.id)


func _rarities() -> void:
	var rng: RandomNumberGenerator = _rng(8)
	for l: int in [3, 6, 10, 14]:
		var rare: float = 0.0
		var magic: float = 0.0
		var unique: float = 0.0
		var uniques: int = 0
		var plus: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		var plain: float = 0.0
		var pool: Array[ItemData] = ItemDatabase.get_equippable_pool()
		var worst: float = 0.0
		for d: ItemData in pool:
			for k: int in range(6):
				plus[k] += _value(LootGenerator.create_instance(d.id, 0, l + k)) / pool.size()
			plain = 0.0
			for i: int in range(6):
				var it: ItemInstance = LootGenerator.create_instance(d.id, 0, l)
				it.rarity = RARE
				LootGenerator._apply_affixes(it, rng)
				rare += _value(it) / 6.0 / pool.size()
				plain += _value(it) / 6.0
				it.rarity = MAGIC
				LootGenerator._apply_affixes(it, rng)
				magic += _value(it) / 6.0 / pool.size()
			worst = maxf(worst, plain / _value(LootGenerator.create_instance(d.id, 0, l + 5)))
			if not ItemDatabase.unique_template_for(d.id).is_empty():
				unique += _value(LootGenerator.create_instance(d.id, UNIQUE, l)) / _value(LootGenerator.create_instance(d.id, 0, l + 5))
				uniques += 1
		_ok(rare <= plus[2] * 1.06 and rare >= plus[1] * 1.03, "nivel %d: un raro (%.1f) vale como un común de +2 (%.1f)" % [l, rare, plus[2]])
		_ok(rare > magic * 1.04 and unique / uniques * plus[5] > rare * 1.2, "nivel %d: común < mágico < raro < único (%.1f, %.1f, %.1f, x%.2f)" % [l, plus[0], magic, rare, unique / uniques])
		_ok(plus[2] + magic - plus[0] > rare, "nivel %d: un mágico de dos niveles más supera a un raro" % l)
		_ok(magic > plus[0] * 1.05 and magic < rare, "nivel %d: el mágico queda en medio" % l)
		_ok(unique / uniques >= 0.93 and unique / uniques <= 1.05, "nivel %d: un único vale como un común de +5 (x%.2f)" % [l, unique / uniques])
		_ok(worst < 1.03, "nivel %d: un raro queda superado por un común en cinco niveles (x%.2f)" % [l, worst])


func _bands() -> void:
	for tier: int in range(1, 7):
		var slots: Dictionary = {}
		var weapons: Dictionary = {}
		var per_tree: Dictionary = {}
		var styles: Dictionary = {}
		var pool: Array[ItemData] = ItemDatabase.get_equippable_pool(tier)
		for d: ItemData in pool:
			slots[d.equip_slot] = int(slots.get(d.equip_slot, 0)) + 1
			per_tree[d.affinity_tree] = int(per_tree.get(d.affinity_tree, 0)) + 1
			if ItemScaling.is_attack_weapon(d):
				weapons[d.affinity_tree] = int(weapons.get(d.affinity_tree, 0)) + 1
				styles[d.attack_style] = true
		for t: String in TREES:
			_ok(int(weapons.get(t, 0)) >= 1 and int(per_tree.get(t, 0)) >= 6, "tier %d: hay equipo de %s (%d armas, %d en total)" % [tier, t, int(weapons.get(t, 0)), int(per_tree.get(t, 0))])
		_ok(slots.size() == 11 and slots.values().min() >= 3 and styles.size() >= 3, "tier %d: %d bases en las 11 ranuras" % [tier, pool.size()])
		var rng: RandomNumberGenerator = _rng(tier)
		var strays: int = 0
		for i: int in range(400):
			var d: ItemData = LootGenerator.generate_item(5, i % 3, rng, {}, tier).base_data
			strays += int(d.min_tier > tier or d.max_tier < tier)
		_ok(strays == 0, "tier %d: solo cae lo de su franja" % tier)
	_ok(ItemDatabase.get_item_data("iron_blade_1h").max_tier < 4 and ItemDatabase.get_item_data("greatsword_2h").min_tier > 1, "ni espadones al principio ni hojas peladas al final")
	for t: Dictionary in ItemDatabase.get_unique_templates():
		_ok(int(t["min_tier"]) >= ItemDatabase.get_item_data(t["base_id"]).min_tier, "%s no se adelanta a su base" % t["display_name"])


func _drops() -> void:
	var rng: RandomNumberGenerator = _rng(3)
	var seen: Dictionary = {}
	for i: int in range(60):
		seen[LootGenerator.drop_level(7, 40, "normal", rng)] = true
	_ok(seen.size() == 2 and seen.has(6) and seen.has(7), "lo normal cae al nivel de la zona o uno menos, sea quien sea el jugador")
	_ok(LootGenerator.drop_level(7, 1, "champion") == 7 and LootGenerator.drop_level(7, 30, "chest") == 7, "campeones y cofres, al de la zona")
	_ok(LootGenerator.drop_level(7, 1, "boss") == 8 and LootGenerator.drop_level(7, 30, "guardian") == 8, "jefe y guardián, uno más")
	_ok(LootGenerator.drop_level(1, 9, "normal") == 1, "nunca por debajo de 1")
	var ok: bool = true
	for i: int in range(200):
		var rares: int = 0
		var used: int = 0
		var shards: int = 0
		var gear: int = 0
		for it: ItemInstance in LootGenerator.roll_enemy_drops("guardian", 8, rng, {}, 4):
			rares += int(it.rarity == RARE and it.is_equippable() and it.item_level == 8)
			gear += int(it.is_equippable())
			used += int(it.is_consumable())
			shards += it.quantity if it.base_data.id == "glorp_shard" else 0
		ok = ok and rares == 1 and gear == 1 and used == 1 and shards > 0
	_ok(ok, "el guardián suelta siempre un raro, un consumible y Esquirlas")


func _juan() -> void:
	var ql: QuestLog = _gs.get("quests")
	var all: Array[Dictionary] = QuestCatalog.MAIN_QUESTS + QuestCatalog.REPEATABLE_TEMPLATES
	for q0: Dictionary in all:
		var q: Dictionary = q0.duplicate()
		q["reward_choice"] = true
		q["id"] = str(q.get("id", q.get("tpl_id")))
		var z: Dictionary = ZoneRegistry.get_zone(q["zone_id"])
		var tier: int = int(z["tier"])
		for player: int in [int(z["min_level"]), 30]:
			_gs.set("level", player)
			var zone_level: int = ZoneRegistry.level_for(q["zone_id"], player)
			var picks: Array[ItemInstance] = ql.get_reward_choices(q)
			var fair: bool = picks.size() == 3
			for it: ItemInstance in picks:
				fair = fair and it.item_level == zone_level and it.item_level < LootGenerator.drop_level(zone_level, player, "boss")
				fair = fair and it.rarity == (RARE if tier >= 3 else MAGIC) and it.affixes.size() == (3 if tier >= 3 else 2)
				fair = fair and it.base_data.min_tier <= tier and it.level_block(maxi(player, zone_level)) == ""
			_ok(fair, "%s a nivel %d: premio de la zona y peor que el del jefe" % [q["id"], player])
			_ok(QuestCatalog.reward_text(q, player).contains(str(zone_level)) and QuestCatalog.reward_text(q, player).contains("raros" if tier >= 3 else "mágicos"), "%s: el texto dice lo que se recibe" % q["id"])
	_gs.set("level", 30)
	var early: Dictionary = QuestCatalog.get_main("q_sandwich")
	_ok(ql.xp_reward_for(early) < int(_gs.get("xp_to_next")) / 50 or ql.xp_reward_for(early) <= int(float(_gs.call("_xp_threshold_for_level", 4)) * 0.11), "un encargo viejo entregado tarde da la experiencia de su zona")
	for r: Dictionary in QuestCatalog.REPEATABLE_TEMPLATES:
		var best: int = 0
		for q: Dictionary in QuestCatalog.MAIN_QUESTS:
			if q["zone_id"] == r["zone_id"]:
				best = maxi(best, int(q["shards"]))
				_ok(float(r["xp_pct"]) < float(q["xp_pct"]), "%s da menos experiencia que la cadena" % r["tpl_id"])
		_ok(int(r["shards"]) < best * 0.7, "%s no es una granja" % r["tpl_id"])
	_gs.call("start_new_run", 4242)


func _market() -> void:
	_gs.set("level", 12)
	_ok(MerchantStock.gear_level() == 4, "sin avanzar, la tienda se queda en la primera zona (%d)" % MerchantStock.gear_level())
	_gs.call("discover_zone", "volt_marsh")
	_ok(MerchantStock.gear_level() == 11, "y sigue a la zona más avanzada (%d)" % MerchantStock.gear_level())
	_gs.set("level", 5)
	_ok(MerchantStock.gear_level() == 5, "sin pasar del nivel del jugador")
	var got: Dictionary = {}
	for i: int in range(20):
		_gs.set("shards", 100)
		_gs.get("inventory").set_item(39, null)
		got[(_gs.call("gamble_bizarre_item")["item"] as ItemInstance).item_level] = true
		_gs.get("inventory").set_item(39, null)
	_ok(got.keys() == [5], "el dispensador da piezas de ese nivel (%s)" % [got.keys()])
	_gs.call("start_new_run", 4242)


## Pieza tal como la guardaba la versión anterior: sin "v" y con las cifras de entonces.
func _old_piece(id: String, rarity: int, level: int, rng: RandomNumberGenerator) -> Dictionary:
	var it: ItemInstance = LootGenerator.create_instance(id, rarity, level)
	var d: Dictionary = it.to_dict()
	d.erase("v")
	for a: Dictionary in d["affixes"]:
		var tpl: StatBlock = AffixDatabase.by_id(a["id"]).bonuses if AffixDatabase.by_id(a["id"]) != null else ItemDatabase.unique_template_for(id)["bonuses"]
		var old: Dictionary = tpl.to_dict()
		for key: String in old:
			old[key] = float(old[key]) * rng.randf_range(0.85, 1.25) * (0.60 + 0.11 * float(level - 1))
		a["bonuses"] = StatBlock.from_dict(old).to_dict()
	return JSON.parse_string(JSON.stringify(d))


func _old_saves() -> void:
	var rng: RandomNumberGenerator = _rng(12)
	var bad: Array[String] = []
	for d: ItemData in ItemDatabase.get_equippable_pool():
		for rarity: int in range(4):
			var raw: Dictionary = _old_piece(d.id, rarity, 9, rng)
			var it: ItemInstance = ItemInstance.from_dict(raw)
			var plain: float = _value(LootGenerator.create_instance(d.id, 0, 9))
			var top: float = _value(LootGenerator.create_instance(d.id, 0, 15))
			var same: bool = it.item_level == 9 and it.rarity == rarity and it.affixes.size() == (raw["affixes"] as Array).size() and it.display_name == str(raw["name"])
			if not same or _value(it) < plain * 0.99 or _value(it) > top * 1.05 or TradeItem.of(it, 1).is_empty():
				bad.append("%s/%d" % [d.id, rarity])
			var again: ItemInstance = ItemInstance.from_dict(JSON.parse_string(JSON.stringify(it.to_dict())))
			if absf(_value(again) - _value(it)) > 0.01:
				bad.append("%s/%d cambia al volver a cargar" % [d.id, rarity])
	_ok(bad.is_empty(), "las piezas viejas se reescalan enteras y una sola vez (%s)" % [bad.slice(0, 5)])

	_from_v2()

	_gs.call("start_new_run", 55)
	_gs.set("level", 9)
	var eq: Equipment = _gs.get("equipment")
	for pair: Array in [[GameEnums.EquipSlot.MAIN_HAND, "claws_1h"], [GameEnums.EquipSlot.HEAD, "horned_helm"], [GameEnums.EquipSlot.CHEST, "bubble_wrap_vest"], [GameEnums.EquipSlot.RELIC, "teddy_relic"]]:
		eq.slots[pair[0]] = LootGenerator.create_instance(pair[1], UNIQUE if pair[1] in ["claws_1h", "teddy_relic"] else RARE, 9)
	var save: Dictionary = JSON.parse_string(JSON.stringify(_gs.call("to_dict")))
	for group: String in ["equipment", "inventory"]:
		for key: String in save[group]:
			(save[group][key] as Dictionary).erase("v")
	_gs.call("load_dict", save)
	eq = _gs.get("equipment")
	var stats: ComputedStats = _gs.get("computed_stats")
	_ok(eq.get_item(GameEnums.EquipSlot.MAIN_HAND) != null and eq.get_item(GameEnums.EquipSlot.CHEST) != null and stats.max_hp > 100.0 and stats.min_damage > 20.0 and stats.armor > 0.0, "una partida vieja conserva el equipo puesto y sus cifras son positivas")
	for junk: Variant in [{"id": "horned_helm", "level": -5, "affixes": []}, {"id": "horned_helm", "rarity": 2, "affixes": [{"id": "inventado", "bonuses": {"strength": 900}}]}]:
		var it: ItemInstance = ItemInstance.from_dict(junk)
		_ok(it != null and it.item_level >= 1 and it.get_total_bonuses().strength < 20, "una pieza vieja rota no trae cifras infladas")


## La misma pieza como la guardaba la versión 2: mismos afijos y tirada, con lo que valían entonces.
func _v2_piece(it: ItemInstance, roll: float) -> Dictionary:
	var d: Dictionary = it.to_dict()
	d["v"] = 2
	var count: int = 0
	for a: Dictionary in d["affixes"]:
		count += int(a["id"] != ItemScaling.DRAWBACK_ID)
	for a: Dictionary in d["affixes"]:
		var known: AffixData = AffixDatabase.by_id(a["id"])
		if known != null and it.rarity != UNIQUE:
			a["bonuses"] = ItemScaling._affix_block(known.bonuses, it.base_data, it.item_level, count, roll, ItemScaling._levels_of(it.rarity, count, ItemScaling.V2_MAGIC, ItemScaling.V2_RARE)).to_dict()
	return JSON.parse_string(JSON.stringify(d))


func _from_v2() -> void:
	var bad: Array[String] = []
	var worse: Array[int] = [0, 0]
	for d: ItemData in ItemDatabase.get_equippable_pool():
		for rarity: int in [MAGIC, RARE, UNIQUE]:
			for l: int in [3, 9, 15]:
				var now: ItemInstance = LootGenerator.create_instance(d.id, rarity, l)
				var raw: Dictionary = _v2_piece(now, 1.0)
				var it: ItemInstance = ItemInstance.from_dict(raw)
				var before: float = 0.0
				for a: Dictionary in raw["affixes"]:
					before += ItemScaling.worth_at(StatBlock.from_dict(a["bonuses"]), l)
				var after: float = _value(it) - _value(LootGenerator.create_instance(d.id, 0, l))
				var own: bool = rarity == UNIQUE and it.affixes[0].id == "unique_affix"
				if it.affixes.size() != now.affixes.size() or it.display_name != now.display_name or it.rarity != rarity or it.item_level != l:
					bad.append("%s/%d/%d cambia" % [d.id, rarity, l])
				if own and absf(after - before) > 0.02:
					bad.append("%s: el único se toca" % d.id)
				if rarity != UNIQUE:
					worse[int(after < before - 0.01)] += 1
					if after > before * 1.01 + 0.01:
						bad.append("%s/%d/%d sube" % [d.id, rarity, l])
				if absf(_value(ItemInstance.from_dict(JSON.parse_string(JSON.stringify(it.to_dict())))) - _value(it)) > 0.01:
					bad.append("%s/%d/%d cambia al volver a cargar" % [d.id, rarity, l])
				if TradeItem.of(it, 1).is_empty() or TradeItem.clean(raw).is_empty():
					bad.append("%s/%d/%d no se comercia" % [d.id, rarity, l])
				if rarity != UNIQUE:
					for key: String in raw["affixes"][0]["bonuses"]:
						raw["affixes"][0]["bonuses"][key] = float(raw["affixes"][0]["bonuses"][key]) * 3.0 + 5.0
					if not TradeItem.clean(raw).is_empty():
						bad.append("%s/%d/%d hinchada pasa" % [d.id, rarity, l])
	_ok(bad.is_empty(), "las piezas de la versión 2 pasan a la 3 una sola vez (%s)" % [bad.slice(0, 6)])
	_ok(worse[1] > worse[0] * 3, "y mágicos y raros bajan a lo que valen ahora (%d de %d)" % [worse[1], worse[0] + worse[1]])

	# Con pega y exclusivas: la pega y el bloque propio no se mueven.
	var cursed: ItemInstance = LootGenerator.create_instance("horned_helm", RARE, 9)
	var flaw := AffixData.new()
	flaw.id = ItemScaling.DRAWBACK_ID
	flaw.display_name = str(BizarreMarket.CURSED_DRAWBACKS[0]["name"])
	flaw.bonuses = StatBlock.from_dict(BizarreMarket.CURSED_DRAWBACKS[0]["bonuses"] as Dictionary)
	cursed.affixes.append(flaw)
	var back: ItemInstance = ItemInstance.from_dict(_v2_piece(cursed, 1.0))
	_ok(back.affixes.size() == cursed.affixes.size() and back.affixes[-1].bonuses.to_dict() == flaw.bonuses.to_dict() and not TradeItem.of(back, 1).is_empty(), "una pieza de saldo de la versión 2 conserva su pega entera")
	for id: String in BizarreMarket.EXCLUSIVE_SPECS:
		var own: ItemInstance = BizarreMarket.create_exclusive_item(id, 9)
		var raw: Dictionary = own.to_dict()
		raw["v"] = 2
		var same: ItemInstance = ItemInstance.from_dict(JSON.parse_string(JSON.stringify(raw)))
		_ok(absf(_value(same) - _value(own)) < 0.02 and same.affixes.size() == own.affixes.size(), "%s: la exclusiva no cambia" % id)
	for mark: Variant in ["x", -1, 99, null, INF]:
		var junk: Dictionary = {"id": "horned_helm", "rarity": RARE, "level": 5, "v": mark, "affixes": [{"id": cursed.affixes[0].id, "bonuses": {"strength": 900, "flat_hp": 9000}}]}
		_ok(ItemInstance.from_dict(junk).get_total_bonuses().strength < 60 and TradeItem.clean(junk).is_empty(), "marca de versión %s: ni infla ni se comercia" % str(mark))


func _trade() -> void:
	var rng: RandomNumberGenerator = _rng(21)
	var refused: Array[String] = []
	var inflated: Array[String] = []
	for d: ItemData in ItemDatabase.get_equippable_pool():
		for l: int in [1, 4, 9, 16, 40]:
			for rarity: int in [MAGIC, RARE, UNIQUE]:
				var it: ItemInstance = LootGenerator.create_instance(d.id, rarity, l)
				var sent: Dictionary = TradeItem.of(it, 1)
				if sent.is_empty():
					refused.append("%s/%d/%d" % [d.id, rarity, l])
					continue
				var fake: Dictionary = sent.duplicate(true)
				for key: String in fake["affixes"][0]["bonuses"]:
					var v: float = float(fake["affixes"][0]["bonuses"][key])
					fake["affixes"][0]["bonuses"][key] = v * 2.0 + signf(v) * 2.0
				if not TradeItem.clean(fake).is_empty():
					inflated.append(d.id)
		var old: Dictionary = _old_piece(d.id, RARE, 9, rng)
		if TradeItem.clean(old).is_empty():
			refused.append(d.id + " (vieja)")
		# Quitarle la marca de versión no cuela cifras de otra escala
		for a: Dictionary in old["affixes"]:
			for key: String in a["bonuses"]:
				a["bonuses"][key] = 99999
		if not TradeItem.clean(old).is_empty():
			inflated.append(d.id + " (vieja)")
	_ok(refused.is_empty(), "todo lo que se obtiene se comercia (%s)" % [refused.slice(0, 6)])
	_ok(inflated.is_empty(), "lo hinchado se rechaza (%s)" % [inflated.slice(0, 6)])


func _tooltip() -> void:
	var axe: ItemInstance = LootGenerator.create_instance("cleaver_1h", UNIQUE, 8)
	var text: String = "\n".join(axe.get_tooltip_lines())
	_ok(text.contains("Daño base: %d-%d" % [int(axe.damage_range().x), int(axe.damage_range().y)]) and text.contains("DPS del arma: %d" % int(roundf(axe.weapon_dps()))), "el tooltip enseña el daño real de la pieza")
	_ok(text.contains("de daño por golpe de arma") and ItemScaling.hit_bonus(axe.get_total_bonuses()) > axe.get_total_bonuses().flat_physical_damage, "y lo que sus bonos suman a cada golpe")
	var eq: Equipment = _gs.get("equipment")
	var worn: Array[ItemInstance] = [eq.get_item(GameEnums.EquipSlot.MAIN_HAND)]
	eq.slots[GameEnums.EquipSlot.OFF_HAND] = null
	var big: ItemInstance = LootGenerator.create_instance("war_axe_orc_2h", UNIQUE, 8)
	var before: ComputedStats = _gs.get("computed_stats")
	_gs.call("recompute_stats")
	before = _gs.get("computed_stats")
	ItemVerdict.sync()
	var told: ItemVerdict = ItemVerdict.of(big)
	eq.slots[GameEnums.EquipSlot.MAIN_HAND] = big
	_gs.call("recompute_stats")
	var after: ComputedStats = _gs.get("computed_stats")
	var want: float = ItemVerdict.dps(after) - ItemVerdict.dps(before)
	_ok(told.rivals == worn and absf(told.delta - want) <= 1.0, "la comparación dice el DPS que se gana de verdad (%.0f)" % want)
