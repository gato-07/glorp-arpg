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
# Mapas anteriores a la ampliación: si el generador aún devuelve ese tamaño se escala el contenido.
const PACK_SCALE: float = 2.4
const CHEST_SCALE: float = 2.0
const OLD_MAX_AREA: int = 9000
# [vida, vida/nivel, daño, daño/nivel, xp, xp/nivel]. Copiado de Enemy.setup().
const ENEMIES: Dictionary = {
	"spore_crawler": [38.0, 14.0, 7.0, 3.0, 20, 6],
	"void_acolyte": [32.0, 12.0, 9.0, 3.5, 28, 8],
	"coil_drone": [34.0, 13.0, 8.0, 3.0, 30, 8],
	"volt_leech": [30.0, 11.0, 10.0, 3.4, 30, 8],
	"bone_sentinel": [60.0, 20.0, 12.0, 4.0, 42, 10],
}
# [vida, vida/nivel, xp, daño medio, daño/nivel]. Daño: media aproximada de sus ataques.
const BOSSES: Dictionary = {
	"boss_matriarch": [920.0, 110.0, 220, 12.0, 2.2],
	"boss_colossus": [1280.0, 145.0, 290, 15.0, 2.4],
	"boss_seraph": [1600.0, 175.0, 360, 14.0, 2.4],
	"boss_eel": [1780.0, 190.0, 390, 20.0, 2.4],
	"boss_bonewright": [1960.0, 205.0, 425, 20.0, 2.4],
	"boss_archon": [2150.0, 225.0, 480, 16.0, 2.5],
}


class Hero:
	extends RefCounted
	var level: int = 1
	var xp: int = 0
	var attrs := StatBlock.new()
	var build: Dictionary = {}
	var eq := Equipment.new()
	var stats: ComputedStats = null
	var dps: float = 0.0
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
		dps = hit * stats.attack_speed * gun_crit + skill / (1.95 * (1.0 - stats.cooldown_reduction)) * crit
		var taken: float = 0.0
		for t: int in range(4):
			taken += StatCalculator.calculate_incoming_damage(100.0, t, stats) / 400.0
		ehp = stats.max_hp / taken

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
var legacy: bool = false # tablas de antes: 4 zonas, mapas pequeños y su fórmula de nivel
var _content: Dictionary = {}
var _loot: GDScript = load("res://src/core/loot/loot_generator.gd")


func _init(game_state: Node, p_legacy: bool) -> void:
	gs = game_state
	legacy = p_legacy


func zones() -> Array[String]:
	var out: Array[String] = []
	for z: Dictionary in ZoneRegistry.ZONES:
		if int(z["tier"]) > 0 and not (legacy and z["id"] in ["volt_marsh", "bone_clockwork"]):
			out.append(str(z["id"]))
	return out


func zone_level(id: String, player_level: int) -> int:
	if not legacy:
		return ZoneRegistry.level_for(id, player_level)
	match id:
		"ashen_foundry":
			return maxi(3, player_level + 1)
		"crystal_glacier":
			return maxi(5, player_level + 2)
		"dungeon_boss":
			return maxi(7, player_level + 3)
	return maxi(1, player_level)


## {"packs": [[tipos, campeón]], "chests": n}
func content(id: String) -> Dictionary:
	if _content.has(id):
		return _content[id]
	var z: ZoneData = ZoneGenerator.generate_zone(id, 555)
	if z.id != id or z.enemy_packs.is_empty():
		z = ZoneGenerator.generate_zone("dungeon_boss", 555)
	var packs: Array = []
	for p: Dictionary in z.enemy_packs:
		packs.append([p["enemy_types"], bool(p.get("champion", false))])
	var chests: int = z.chests.size()
	if not legacy and z.width * z.height < OLD_MAX_AREA:
		var src: Array = packs.duplicate()
		packs = []
		for i: int in range(roundi(src.size() * PACK_SCALE)):
			packs.append(src[i % src.size()])
		chests = roundi(chests * CHEST_SCALE)
	_content[id] = {"packs": packs, "chests": chests}
	return _content[id]


func _mult(fn: String, args: Array) -> float:
	var path: String = "res://src/core/balance/zone_difficulty.gd"
	return float((load(path) as GDScript).callv(fn, args)) if not legacy and ResourceLoader.exists(path) else 1.0


func _world_shards(kind: String, rng: RandomNumberGenerator, had_drop: bool) -> int:
	if _loot.get_script_method_list().any(func(m: Dictionary) -> bool: return m["name"] == "roll_world_shards"):
		return int(_loot.call("roll_world_shards", kind, had_drop, rng))
	match kind:
		"chest":
			return rng.randi_range(4, 8)
		"boss":
			return rng.randi_range(6, 12) + rng.randi_range(4, 8)
		"champion":
			return 0 if had_drop else rng.randi_range(3, 6)
	return 0 if had_drop or rng.randf() >= 0.42 else rng.randi_range(1, 3)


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


## Una partida. uniques: "normal", "none" (se ignoran) o "early" (uno solo, al acabar el 40 % de la zona 1).
func play(build_id: String, rng: RandomNumberGenerator, uniques: String = "normal") -> Array[Dictionary]:
	var h: Hero = _new_hero(build_id)
	gs.call("start_new_run", int(rng.randi() & 0xFFFFFF))
	gs.set("shards", 0)
	var out: Array[Dictionary] = []
	var tier: int = 0
	var found: int = 0
	for id: String in zones():
		tier += 1
		gs.call("discover_zone", id)
		var row: Dictionary = {"zone": id, "lvl_in": h.progress(gs), "uniques": 0, "rares": 0, "gear": 0, "potions": 0, "shards": 0, "pulls": 0, "upgrades": 0, "early_jump": 0.0}
		var zl: int = zone_level(id, h.level)
		row["zone_level"] = zl
		_measure(row, "in", h, zl, tier)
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
				var e: Array = ENEMIES.get(types[k], ENEMIES["coil_drone"])
				var gained: int = int(e[4]) + zl * int(e[5])
				_loot_in(h, "champion" if champ else "normal", zl, tier, rng, row, uniques)
				h.gain(int(round(float(gained) * 2.4)) if champ else gained, gs)
			if (i + 1) * chests / packs.size() > i * chests / packs.size():
				_loot_in(h, "chest", h.level, tier, rng, row, uniques)
			if uniques == "early" and tier == 1 and i == int(packs.size() * 0.4):
				var before: float = h.power()
				_loot_in(h, "early", h.level, tier, rng, row, uniques)
				row["early_jump"] = h.power() / before
			if i == packs.size() / 2:
				_measure(row, "mid", h, zl, tier)
		_measure(row, "boss", h, zl, tier)
		var b: Array = BOSSES[ZoneRegistry.get_zone(id)["boss"]]
		row["boss_ttk"] = (float(b[0]) + float(b[1]) * maxi(2, zl)) * _mult("hp_mult", [tier, true]) / h.dps
		row["boss_hits"] = h.ehp / (float(b[3]) + float(b[4]) * maxi(2, zl)) / _mult("damage_mult", [tier])
		h.gain(int(b[2]), gs)
		_loot_in(h, "boss", maxi(zone_level(id, h.level), h.level + 1), tier, rng, row, uniques)
		if thoroughness >= 1.0:
			_spend(h, rng, row, uniques)
		row["lvl_out"] = h.progress(gs)
		found += row["uniques"]
		row["ever"] = 100.0 if found > 0 else 0.0
		out.append(row)
	return out


func _measure(row: Dictionary, key: String, h: Hero, zl: int, tier: int) -> void:
	row[key + "_dps"] = h.dps
	row[key + "_ehp"] = h.ehp
	row[key + "_ttk"] = (35.0 + 13.0 * zl) * _mult("hp_mult", [tier, false]) / h.dps
	row[key + "_blows"] = (35.0 + 13.0 * zl) * _mult("hp_mult", [tier, false]) / h.blow
	row[key + "_hits"] = h.ehp / (8.0 + 3.2 * zl) / _mult("damage_mult", [tier])


func _loot_in(h: Hero, kind: String, lvl: int, tier: int, rng: RandomNumberGenerator, row: Dictionary, uniques: String) -> void:
	var drops: Array[ItemInstance] = []
	if kind == "early":
		var args: Array = [lvl, GameEnums.ItemRarity.UNIQUE, rng, h.points]
		drops.append(_loot.callv("generate_item", args if legacy else args + [tier]))
	else:
		drops = LootGenerator.roll_enemy_drops(kind, LootGenerator.drop_level(lvl, h.level, kind), rng, h.points, tier)
	var had: bool = false
	for it: ItemInstance in drops:
		if it.base_data.id == "glorp_shard":
			had = true
			row["shards"] += it.quantity
			continue
		if it.is_consumable():
			row["potions"] += it.quantity
			continue
		_take(h, it, row, uniques if kind != "early" else "normal")
	if kind != "early":
		row["shards"] += _world_shards(kind, rng, had)


func _take(h: Hero, it: ItemInstance, row: Dictionary, uniques: String) -> void:
	row["gear"] += 1
	if it.rarity == GameEnums.ItemRarity.UNIQUE:
		row["uniques"] += 1
		if uniques != "normal":
			return
	if it.rarity == GameEnums.ItemRarity.RARE:
		row["rares"] += 1
	if h.try_item(it):
		row["upgrades"] += 1


# Todas las Esquirlas al dispensador: es la vía más rápida hacia un legendario.
func _spend(h: Hero, _rng: RandomNumberGenerator, row: Dictionary, uniques: String) -> void:
	gs.set("level", h.level)
	gs.set("shards", int(gs.get("shards")) + int(row["shards"]))
	while true:
		var inv: Inventory = Inventory.new()
		gs.set("inventory", inv)
		var res: Dictionary = gs.call("gamble_bizarre_item")
		if not bool(res["ok"]):
			break
		row["pulls"] += 1
		_take(h, res["item"], row, uniques)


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
	print("zona             nivel  zona | DPS   VidaEf | TTK normal (entrar/medio)  aguanta (entrar/medio) | golpes por bicho (entrar/medio) | TTK jefe  aguanta | únicos raros equipo pociones esquirlas tiradas mejoras | % con algún único")
	for r: Dictionary in rows:
		print("%-16s %4.1f>%4.1f %4.1f | %5.0f %5.0f | %5.2f / %4.2f s  %5.1f / %5.1f | %4.1f / %4.1f | %5.1f s  %5.1f | %5.2f %5.1f %5.1f %5.1f %5.0f %4.1f %4.1f | %3.0f %%" % [
			r["zone"], r["lvl_in"], r["lvl_out"], r["zone_level"], r["mid_dps"], r["mid_ehp"], r["in_ttk"], r["mid_ttk"], r["in_hits"], r["mid_hits"], r["in_blows"], r["mid_blows"],
			r["boss_ttk"], r["boss_hits"], r["uniques"], r["rares"], r["gear"], r["potions"], r["shards"], r["pulls"], r["upgrades"], r["ever"]])
