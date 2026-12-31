extends RefCounted
## Simulador de partidas completas: recorre las zonas limpiando todo, equipa lo que mejora y
## compara el poder del jugador con los enemigos. Usa las tablas reales de botín, experiencia,
## nivel de zona y dispensador, así que mide lo que hay en el código en cada momento.
## Ejecutar: godot --headless --path . --script res://tests/tools/run_balance_sim.gd -- [partidas]

const BUILDS: Dictionary = {
	"fuerza": {"attrs": {"strength": 2, "vitality": 1}, "tree": "orc"},
	"ninja": {"attrs": {"dexterity": 1, "strength": 1, "vitality": 1}, "tree": "ninja"},
	"oscuro": {"attrs": {"dark_magic": 2, "vitality": 1}, "tree": "warlock"},
}
# Copiado de Enemy.setup(): lo que sube un campeón.
const CHAMPION_XP: float = 2.4
## Parte de la bolsa que acaba en el dispensador al volver al Bastión; lo demás se queda para pociones,
## tienda y reinicios.
const PULL_SHARE: float = 0.5
# Experiencia de los encargos de Juan de una zona, en partes de nivel (QuestCatalog, xp_pct).
const QUEST_XP: float = 0.22
# [vida, vida/nivel, daño, daño/nivel, xp, xp/nivel]. Copiado de Enemy.setup().
const ENEMIES: Dictionary = {
	"spore_crawler": [38.0, 14.0, 7.0, 3.0, 20, 6],
	"void_acolyte": [32.0, 12.0, 9.0, 3.5, 28, 8],
	"coil_drone": [34.0, 13.0, 8.0, 3.0, 30, 8],
	"volt_leech": [30.0, 11.0, 10.0, 3.4, 30, 8],
	"bone_sentinel": [60.0, 20.0, 12.0, 4.0, 42, 10],
	"glass_scarab": [48.0, 16.0, 11.0, 3.8, 36, 9],
	"amber_wasp": [27.0, 10.5, 8.0, 3.0, 30, 8],
	"ink_tome": [38.0, 13.0, 9.0, 3.2, 34, 9],
}
# [vida, vida/nivel, xp]. Copiado de BossEntity.
# Peso de un golpe de jefe del montón: entre el flojo (1) y el fuerte (2,75).
const BOSS_BLOW: float = 1.6
const BOSSES: Dictionary = {
	"boss_matriarch": [920.0, 110.0, 220],
	"boss_colossus": [1280.0, 145.0, 290],
	"boss_seraph": [1600.0, 175.0, 360],
	"boss_eel": [1780.0, 190.0, 390],
	"boss_bonewright": [1960.0, 205.0, 425],
	"boss_archon": [2150.0, 225.0, 480],
	"boss_scorpion": [2500.0, 262.0, 540],
	"boss_queen": [2520.0, 265.0, 600],
	"boss_librarian": [2600.0, 272.0, 670],
}


## Maná: segundos que dura la barra lanzando sin parar y parte de las habilidades que se sostiene luego
## (medias de `run_tree_bench.gd -- real mana`).
const BAR_TIME: float = 13.0
const HELD: float = 0.37


class Hero:
	extends RefCounted
	var level: int = 1
	var xp: int = 0
	var attrs := StatBlock.new()
	var build: Dictionary = {}
	var eq := Equipment.new()
	var stats: ComputedStats = null
	var dps: float = 0.0
	var lean_dps: float = 0.0 # con la barra de maná ya vacía
	var blow: float = 0.0 # daño de un golpe de arma, sin críticos
	var ehp: float = 0.0
	var points: Dictionary = {}

	func power() -> float:
		return sqrt(dps * ehp)

	func refresh() -> void:
		stats = StatCalculator.compute(level, attrs, null, eq.get_total_stat_bonuses(), eq.get_weapon_summary())
		var gun: Dictionary = {}
		var main: ItemInstance = eq.slots[GameEnums.EquipSlot.MAIN_HAND]
		if main != null:
			gun = ProjectileTuning.FIREARMS.get(main.base_data.firearm, {})
		var hit: float = (stats.min_damage + stats.max_damage) * 0.5
		# De una perdigonada aciertan unos tres cuartos.
		var pellets: float = float(gun.get("count", 1))
		hit *= float(gun.get("damage", 1.0)) * (pellets * 0.75 if pellets > 1.0 else 1.0)
		var crit: float = 1.0 + stats.crit_chance * (stats.crit_multiplier - 1.0)
		var gun_crit: float = 1.0 + minf(1.0, stats.crit_chance + float(gun.get("crit", 0.0))) * (stats.crit_multiplier - 1.0)
		# Una habilidad típica: escuela dominante + parte física, con la espera de SkillTuning.
		var skill: float = (maxf(stats.white_damage, maxf(stats.dark_damage, stats.tech_damage)) * 1.2 + stats.physical_damage * 0.6) * 1.85
		blow = hit
		var arm: float = hit * stats.attack_speed * gun_crit
		var casts: float = skill / (1.95 * (1.0 - stats.cooldown_reduction)) * crit
		dps = arm + casts
		lean_dps = arm + casts * HELD
		var taken: float = 0.0
		for t: int in range(4):
			taken += StatCalculator.calculate_incoming_damage(100.0, t, stats) / 400.0
		ehp = stats.max_hp / taken

	## Segundos en quitar `life`: primero con la barra llena y luego a lo que da la regeneración.
	func time_to_kill(life: float) -> float:
		return life / dps if life <= dps * BAR_TIME else BAR_TIME + (life - dps * BAR_TIME) / lean_dps

	## Nivel con decimales: lo que falta para el siguiente también es avance.
	func progress(gs: Node) -> float:
		return float(level) + float(xp) / float(gs.call("_xp_threshold_for_level", level))

	func gain(amount: int, gs: Node) -> void:
		xp += amount
		while xp >= int(gs.call("_xp_threshold_for_level", level)):
			xp -= int(gs.call("_xp_threshold_for_level", level))
			level += 1
			for k: String in build["attrs"]:
				attrs.add_attr(k, int(build["attrs"][k]))
			points[build["tree"]] = int(points.get(build["tree"], 0)) + 1
			refresh()

	func try_item(it: ItemInstance) -> bool:
		if it == null or not it.is_equippable() or it.level_block(level) != "":
			return false
		var best: float = power() * 1.0001
		var best_slot: int = -1
		var saved: Dictionary = eq.slots.duplicate()
		for slot: int in saved:
			if not eq.can_equip_in_slot(it, slot):
				continue
			_put(it, slot)
			refresh()
			if power() > best:
				best = power()
				best_slot = slot
			eq.slots = saved.duplicate()
		if best_slot >= 0:
			_put(it, best_slot)
		refresh()
		return best_slot >= 0

	func _put(it: ItemInstance, slot: int) -> void:
		if slot == GameEnums.EquipSlot.MAIN_HAND and it.base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND:
			eq.slots[GameEnums.EquipSlot.OFF_HAND] = null
		if slot == GameEnums.EquipSlot.OFF_HAND and eq.is_offhand_blocked_by_two_hand():
			eq.slots[GameEnums.EquipSlot.MAIN_HAND] = null
		eq.slots[slot] = it


var gs: Node
## 1 = limpia todo y gasta todo; 0.5 = va directo al jefe y no usa el dispensador
var thoroughness: float = 1.0
var _content: Dictionary = {}
## Esquirlas ganadas y sin gastar de la partida en curso
var _purse: int = 0



func _init(game_state: Node) -> void:
	gs = game_state


## Principales y de paso, en el orden del viaje.
func zones() -> Array[String]:
	var out: Array[String] = []
	for z: Dictionary in ZoneRegistry.route():
		if int(z["tier"]) > 0:
			out.append(str(z["id"]))
	return out


## {"packs": [[tipos, campeón]], "chests": n}
func content(id: String) -> Dictionary:
	if not _content.has(id):
		var z: ZoneData = ZoneGenerator.generate_zone(id, 555)
		var packs: Array = []
		for p: Dictionary in z.enemy_packs:
			packs.append([p["enemy_types"], bool(p.get("champion", false))])
		var prizes: Array[String] = []
		for p: Dictionary in z.pois:
			if str(p["kind"]) in ["cursed_chest", "camp", "totem"]:
				prizes.append(str(p["kind"]))
		_content[id] = {"packs": packs, "chests": z.chests.size(), "pois": prizes}
	return _content[id]


## Personaje equipado con lo que encontraría hasta ese nivel (sin únicos).
func hero_at(build_id: String, level: int, rng: RandomNumberGenerator) -> Hero:
	var h: Hero = _new_hero(build_id)
	while h.level < level:
		h.gain(int(gs.call("_xp_threshold_for_level", h.level)), gs)
		for i: int in range(8):
			h.try_item(LootGenerator.generate_item(h.level, GameEnums.ItemRarity.RARE if i < 2 else GameEnums.ItemRarity.MAGIC, rng, h.points))
	return h


func _new_hero(build_id: String) -> Hero:
	var h := Hero.new()
	h.build = BUILDS[build_id]
	h.attrs.strength = 3
	h.attrs.vitality = 2
	h.points[h.build["tree"]] = 2
	h.eq.slots[GameEnums.EquipSlot.MAIN_HAND] = LootGenerator.create_instance("iron_blade_1h")
	h.eq.slots[GameEnums.EquipSlot.OFF_HAND] = LootGenerator.create_instance("aether_buckler")
	h.eq.slots[GameEnums.EquipSlot.CHEST] = LootGenerator.create_instance("vanguard_vest")
	h.refresh()
	return h


## Una partida: cada zona, sus cavernas a mitad de camino y su jefe o guardián.
## uniques: "normal", "none" (se ignoran) o "early" (uno solo, al acabar el 40 % de la zona 1).
func play(build_id: String, rng: RandomNumberGenerator, uniques: String = "normal") -> Array[Dictionary]:
	var h: Hero = _new_hero(build_id)
	gs.call("start_new_run", int(rng.randi() & 0xFFFFFF))
	gs.set("shards", 0)
	_purse = 0
	var out: Array[Dictionary] = []
	for id: String in zones():
		gs.call("discover_zone", id)
		_zone(id, h, rng, uniques, out)
	var found: int = 0
	for row: Dictionary in out:
		found += row["uniques"]
		row["ever"] = 100.0 if found > 0 else 0.0
	return out


func _zone(id: String, h: Hero, rng: RandomNumberGenerator, uniques: String, out: Array[Dictionary]) -> void:
	var tier: int = ZoneRegistry.tier_of(id)
	var step: int = ZoneRegistry.step_of(id)
	var row: Dictionary = {"zone": id, "lvl_in": h.progress(gs), "uniques": 0, "rares": 0, "r_normal": 0, "r_chest": 0, "r_champion": 0, "r_boss": 0, "r_poi": 0, "r_shop": 0, "sold": 0, "quest": 0, "price": 0, "purse": 0, "gear": 0, "potions": 0, "shards": 0, "pulls": 0, "upgrades": 0, "early_jump": 0.0, "boss_ttk": 0.0, "boss_hits": 0.0}
	out.append(row)
	var zl: int = ZoneRegistry.level_for(id, h.level)
	row["zone_level"] = zl
	_measure(row, "in", h, zl, step)
	var c: Dictionary = content(id)
	var packs: Array = c["packs"]
	var chests: int = int(c["chests"])
	if thoroughness < 1.0:
		packs = packs.slice(0, int(packs.size() * thoroughness))
		chests = int(chests * thoroughness)
	for i: int in range(packs.size()):
		var types: Array = packs[i][0]
		for k: int in range(types.size()):
			var champ: bool = bool(packs[i][1]) and k == 0
			_loot_in(h, "champion" if champ else "normal", zl, tier, rng, row, uniques)
			h.gain(_xp(types[k], zl, h.level, CHAMPION_XP if champ else 1.0), gs)
		if (i + 1) * chests / packs.size() > i * chests / packs.size():
			_loot_in(h, "chest", zl, tier, rng, row, uniques)
		if uniques == "early" and id == "overworld" and i == int(packs.size() * 0.4):
			var before: float = h.power()
			_loot_in(h, "early", zl, tier, rng, row, uniques)
			row["early_jump"] = h.power() / before
		if i == packs.size() / 2:
			_measure(row, "mid", h, zl, step)
	if thoroughness >= 1.0 and not ZoneRegistry.is_cave(id):
		for cave: String in ZoneRegistry.caves_of(id):
			_zone(cave, h, rng, uniques, out)
	if thoroughness >= 1.0:
		for kind: String in c["pois"]:
			_poi(kind, h, zl, tier, rng, row, uniques)
		row["shards"] += 12 + 3 * tier # zona despejada (PoiDirector)
	var boss: String = str(ZoneRegistry.get_zone(id)["boss"])
	if boss != "":
		var b: Array = BOSSES[boss]
		row["boss_ttk"] = h.time_to_kill((float(b[0]) + float(b[1]) * maxi(2, zl)) * ZoneDifficulty.hp_mult(step, true) * ZoneDifficulty.late_hp(zl))
		row["boss_hits"] = h.ehp / ZoneDifficulty.boss_hit(BOSS_BLOW, zl)
		h.gain(int(float(b[2]) * ZoneDifficulty.catch_up(zl, h.level)), gs)
		_loot_in(h, "boss", zl, tier, rng, row, uniques)
		h.gain(int(QUEST_XP * float(gs.call("_xp_threshold_for_level", zl))), gs)
	else:
		var type: String = str(ZoneRegistry.guardian_of(id)["type"])
		row["boss_ttk"] = h.time_to_kill((Enemy.GUARDIAN_HP[0] + Enemy.GUARDIAN_HP[1] * zl) * ZoneDifficulty.hp_mult(step, false) * ZoneDifficulty.late_hp(zl))
		row["boss_hits"] = h.ehp / ((Enemy.GUARDIAN_DAMAGE[0] + Enemy.GUARDIAN_DAMAGE[1] * zl) * ZoneDifficulty.damage_mult(step))
		h.gain(_xp(type, zl, h.level, CHAMPION_XP * Enemy.GUARDIAN_XP), gs)
		_loot_in(h, "guardian", zl, tier, rng, row, uniques)
	for q: Dictionary in QuestCatalog.MAIN_QUESTS:
		if q["zone_id"] == id:
			row["quest"] += int(q["shards"])
	_purse += int(row["shards"]) + int(row["sold"]) + int(row["quest"])
	if thoroughness >= 1.0 and not ZoneRegistry.is_cave(id):
		_spend(h, row, uniques, rng)
	row["purse"] = _purse
	row["lvl_out"] = h.progress(gs)


func _xp(type: String, zl: int, player_level: int, mult: float) -> int:
	var e: Array = ENEMIES[type]
	return roundi(float(int(e[4]) + zl * int(e[5])) * mult * ZoneDifficulty.catch_up(zl, player_level))


func _measure(row: Dictionary, key: String, h: Hero, zl: int, step: int) -> void:
	row[key + "_dps"] = h.dps
	row[key + "_ehp"] = h.ehp
	row[key + "_ttk"] = (35.0 + 13.0 * zl) * ZoneDifficulty.hp_mult(step, false) * ZoneDifficulty.late_hp(zl) / h.dps
	row[key + "_blows"] = (35.0 + 13.0 * zl) * ZoneDifficulty.hp_mult(step, false) * ZoneDifficulty.late_hp(zl) / h.blow
	row[key + "_hits"] = h.ehp / (8.0 + 3.2 * zl) / ZoneDifficulty.damage_mult(step)


func _loot_in(h: Hero, kind: String, lvl: int, tier: int, rng: RandomNumberGenerator, row: Dictionary, uniques: String) -> void:
	var drops: Array[ItemInstance] = []
	if kind == "early":
		drops.append(LootGenerator.generate_item(lvl, GameEnums.ItemRarity.UNIQUE, rng, h.points, tier))
	else:
		drops = LootGenerator.roll_enemy_drops(kind, LootGenerator.drop_level(lvl, h.level, kind, rng), rng, h.points, tier)
	var had: bool = false
	for it: ItemInstance in drops:
		if it.base_data.id == "glorp_shard":
			had = true
			row["shards"] += it.quantity
			continue
		if it.is_consumable():
			row["potions"] += it.quantity
			continue
		_take(h, it, row, uniques if kind != "early" else "normal", {"guardian": "boss", "early": "chest"}.get(kind, kind))
	if kind != "early":
		row["shards"] += LootGenerator.roll_world_shards(kind, had, rng)


# Premio de un lugar de interés con pelea (PoiDirector._reward y _roll_item).
func _poi(kind: String, h: Hero, zl: int, tier: int, rng: RandomNumberGenerator, row: Dictionary, uniques: String) -> void:
	var rarity: int = GameEnums.ItemRarity.RARE if rng.randf() < float(LootGenerator.POI_RARE[kind]) else GameEnums.ItemRarity.MAGIC
	if LegendaryOdds.roll("chest", tier, rng):
		rarity = GameEnums.ItemRarity.UNIQUE
	_take(h, LootGenerator.generate_item(LootGenerator.drop_level(zl, h.level, "champion"), rarity, rng, h.points, tier), row, uniques, "poi")
	row["shards"] += rng.randi_range(6, 11)


## Lo que no se equipa y lo que se quita se vende a Bibb.
func _take(h: Hero, it: ItemInstance, row: Dictionary, uniques: String, source: String) -> void:
	row["gear"] += 1
	if it.rarity == GameEnums.ItemRarity.UNIQUE:
		row["uniques"] += 1
		if uniques != "normal":
			row["sold"] += MerchantStock.sell_price(it)
			return
	if it.rarity == GameEnums.ItemRarity.RARE:
		row["rares"] += 1
		row["r_" + source] += 1
	var worn: Array = h.eq.slots.values()
	if h.try_item(it):
		row["upgrades"] += 1
		for old: ItemInstance in worn:
			if old != null and not h.eq.slots.values().has(old):
				row["sold"] += MerchantStock.sell_price(old)
	else:
		row["sold"] += MerchantStock.sell_price(it)


## Precio de una tirada del dispensador a ese nivel.
func pull_price(level: int) -> int:
	return MerchantStock.dispenser_price(level)


func _spend(h: Hero, row: Dictionary, uniques: String, rng: RandomNumberGenerator) -> void:
	gs.set("level", h.level)
	row["price"] = pull_price(h.level)
	var budget: int = int(_purse * PULL_SHARE)
	while budget >= int(row["price"]):
		gs.set("inventory", Inventory.new())
		gs.set("shards", int(row["price"]))
		var res: Dictionary = gs.call("gamble_bizarre_item", row["price"], rng)
		if not bool(res["ok"]):
			break
		budget -= int(row["price"])
		_purse -= int(row["price"])
		row["pulls"] += 1
		var before: int = int(row["sold"])
		_take(h, res["item"], row, uniques, "shop")
		_purse += int(row["sold"]) - before


## Media por zona de n partidas (repartidas entre builds).
func average(n: int, uniques: String = "normal", seed_value: int = 1) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	var acc: Array[Dictionary] = []
	var ids: Array = BUILDS.keys()
	for i: int in range(n):
		rng.seed = hash([seed_value, i])
		var rows: Array[Dictionary] = play(str(ids[i % ids.size()]), rng, uniques)
		for z: int in range(rows.size()):
			if acc.size() <= z:
				acc.append({"zone": rows[z]["zone"]})
			acc[z]["max_jump"] = maxf(float(acc[z].get("max_jump", 0.0)), float(rows[z]["early_jump"]))
			for k: String in rows[z]:
				if k != "zone":
					acc[z][k] = float(acc[z].get(k, 0.0)) + float(rows[z][k]) / float(n)
	return acc


static func print_table(title: String, rows: Array[Dictionary]) -> void:
	print("\n## ", title)
	print("zona                 nivel  zona | DPS   VidaEf | TTK normal (entrar/medio)  aguanta (entrar/medio) | golpes por bicho (entrar/medio) | TTK jefe  aguanta | únicos raros equipo pociones esquirlas tiradas mejoras | % con algún único")
	for r: Dictionary in rows:
		print("%-20s %4.1f>%4.1f %4.1f | %5.0f %5.0f | %5.2f / %4.2f s  %5.1f / %5.1f | %4.1f / %4.1f | %5.1f s  %5.1f | %5.2f %5.1f %5.1f %5.1f %5.0f %4.1f %4.1f | %3.0f %%" % [
			r["zone"], r["lvl_in"], r["lvl_out"], r["zone_level"], r["mid_dps"], r["mid_ehp"], r["in_ttk"], r["mid_ttk"], r["in_hits"], r["mid_hits"], r["in_blows"], r["mid_blows"],
			r["boss_ttk"], r["boss_hits"], r["uniques"], r["rares"], r["gear"], r["potions"], r["shards"], r["pulls"], r["upgrades"], r["ever"]])


## Raros por fuente e ingresos: de dónde sale la mejora y cuánto dinero hay en cada momento.
static func print_income(title: String, rows: Array[Dictionary]) -> void:
	print("\n## ", title, ": raros por fuente e ingresos")
	print("zona                 | normal cofre campeón jefe/guard lugares dispens. | élite sin tienda (raros) | Esquirlas: botín venta encargos = total | tirada cuesta  bolsa al salir")
	for r: Dictionary in rows:
		var elite: float = float(r["r_champion"]) + float(r["r_boss"]) + float(r["r_poi"]) # el premio de un lugar es el botín de su campeón
		var found: float = elite + float(r["r_normal"]) + float(r["r_chest"])
		print("%-20s | %5.2f %5.2f %5.2f %5.2f %5.2f %5.2f | %3.0f %% (%.1f) | %4.0f %4.0f %4.0f = %4.0f | %3.0f %5.0f" % [r["zone"], r["r_normal"], r["r_chest"], r["r_champion"], r["r_boss"], r["r_poi"], r["r_shop"],
			100.0 * elite / maxf(0.01, found), found, r["shards"], r["sold"], r["quest"], float(r["shards"]) + float(r["sold"]) + float(r["quest"]), r["price"], r["purse"]])
