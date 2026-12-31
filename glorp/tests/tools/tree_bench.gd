extends RefCounted
## Banco de los seis árboles: un jugador real, con sus habilidades reales, pega durante 20 s a un
## objetivo que cuenta como jefe y a un grupo de 5. Mide la vida que pierden.
## Ejecutar (sin --fixed-fps va a tiempo real):
##   godot --headless --fixed-fps 60 --path . --script res://tests/tools/run_tree_bench.gd -- [5 10 15] [seeds=2] [real] [skills] [weapon] [mix] [mana] [secs=45]

## Con `secs=45` se mide también lo que rinde con la barra ya vacía.
var seconds: float = 20.0
const SOLO_SHARE: float = 0.6
const LEVELS: Array[int] = [5, 10, 15, 20, 24]
## Vida de los blancos por nivel: lo que un personaje medio quita en unos 20 s (y una cuarta parte
## para cada uno del grupo). Hace falta que baje para que Primer Filo o Siega cuenten lo justo.
const TARGET_HP: Dictionary = {5: 20000.0, 10: 48000.0, 15: 110000.0, 20: 250000.0, 24: 470000.0}
const GROUP_HP: float = 0.25
## Daño por segundo en bruto de un arma de nivel 1, igual para todas: aquí se comparan árboles, no
## botín. Arma y equipo crecen como en ItemScaling; las cantidades salen de balance_sim.hero_at().
const WEAPON_DPS: float = 38.0
const GEAR_GROWTH: float = 1.12
const GEAR_ATTR: float = 6.0
const GEAR_FLAT: float = 14.0
## Segundos entre dos habilidades: nadie pulsa seis teclas en el mismo fotograma.
const PACE: float = 0.35
const STAND: float = 34.0
const GROUP_AT: Array[Vector2] = [Vector2.ZERO, Vector2(16.0, 12.0), Vector2(16.0, -12.0), Vector2(-6.0, 20.0), Vector2(-6.0, -20.0)]

## Atributos por nivel (2 de ataque y 1 de Vitalidad), arma, daño plano de su escuela y orden de
## los puntos (nivel + 1 en total). `cast` es la prioridad de lanzamiento.
const BUILDS: Dictionary = {
	"cleric": {"attrs": ["white_magic", "white_magic"], "weapon": "solar_mace_1h", "flat": "flat_white_damage",
		"points": ["cleric_aegis", "cleric_hammer", "cleric_hammer", "cleric_judgment", "cleric_hammer", "cleric_judgment",
			"cleric_judgment", "cleric_vow", "cleric_sanctuary", "cleric_choir", "cleric_consecration",
			"cleric_consecration", "cleric_chains", "cleric_chains", "cleric_sanctuary", "cleric_chains",
			"cleric_vow", "cleric_vow", "cleric_choir", "cleric_choir", "cleric_sanctuary", "cleric_aegis", "cleric_aegis", "cleric_chalice", "cleric_chalice"],
		"cast": ["cleric_choir", "cleric_chains", "cleric_judgment", "cleric_hammer", "cleric_sanctuary", "cleric_aegis"]},
	"mage": {"attrs": ["intelligence", "intelligence"], "weapon": "arcane_staff_2h", "flat": "flat_white_damage",
		"points": ["mage_bolt", "mage_bolt", "mage_bolt", "mage_nova", "mage_mind", "mage_blizzard",
			"mage_meteor", "mage_meteor", "mage_meteor", "mage_echo", "mage_twin",
			"mage_brittle", "mage_brittle", "mage_brittle", "mage_singularity", "mage_blizzard",
			"mage_singularity", "mage_singularity", "mage_mind", "mage_mind", "mage_echo", "mage_twin", "mage_twin", "mage_nova", "mage_nova"],
		"cast": ["mage_twin", "mage_singularity", "mage_meteor", "mage_blizzard", "mage_nova", "mage_bolt"]},
	"warlock": {"attrs": ["dark_magic", "dark_magic"], "weapon": "void_wand_1h", "flat": "flat_dark_damage",
		"points": ["warlock_lance", "warlock_lance", "warlock_lance", "warlock_entropy", "warlock_seam", "warlock_agony",
			"warlock_agony", "warlock_agony", "warlock_eye", "warlock_pact", "warlock_harvest",
			"warlock_misery", "warlock_misery", "warlock_misery", "warlock_tentacle", "warlock_avatar",
			"warlock_tentacle", "warlock_tentacle", "warlock_avatar", "warlock_avatar", "warlock_seam", "warlock_seam", "warlock_entropy", "warlock_entropy", "warlock_eye"],
		"cast": ["warlock_avatar", "warlock_seam", "warlock_tentacle", "warlock_agony", "warlock_entropy", "warlock_lance"]},
	"engineer": {"attrs": ["bizarre_tech", "bizarre_tech"], "weapon": "tesla_baton_1h", "flat": "flat_tech_damage",
		"points": ["eng_tesla", "eng_tesla", "eng_tesla", "eng_turret", "eng_mines", "eng_coil",
			"eng_turret", "eng_turret", "eng_drone", "eng_swarm", "eng_battery",
			"eng_hive", "eng_hive", "eng_hive", "eng_fence", "eng_drone",
			"eng_fence", "eng_fence", "eng_coil", "eng_coil", "eng_drone", "eng_swarm", "eng_battery", "eng_mines", "eng_mines"],
		"cast": ["eng_battery", "eng_turret", "eng_drone", "eng_fence", "eng_mines", "eng_tesla"]},
	"ninja": {"attrs": ["dexterity", "strength"], "weapon": "katana_shadow_1h", "flat": "flat_physical_damage",
		"points": ["ninja_clones", "ninja_shuriken", "ninja_shuriken", "ninja_shuriken", "ninja_agility", "ninja_venom",
			"ninja_venom", "ninja_venom", "ninja_ambush", "ninja_ambush", "ninja_step",
			"ninja_smoke", "ninja_rush", "ninja_rush", "ninja_rush", "ninja_thousand",
			"ninja_thousand", "ninja_thousand", "ninja_agility", "ninja_agility", "ninja_clones", "ninja_first_cut", "ninja_first_cut", "ninja_first_cut", "ninja_step"],
		"cast": ["ninja_step", "ninja_clones", "ninja_thousand", "ninja_smoke", "ninja_rush", "ninja_shuriken"]},
	"orc": {"attrs": ["strength", "strength"], "weapon": "war_axe_orc_2h", "flat": "flat_physical_damage",
		"points": ["orc_whirlwind", "orc_whirlwind", "orc_whirlwind", "orc_warcry", "orc_fissure", "orc_leap",
			"orc_fissure", "orc_fissure", "orc_thick_skin", "orc_bleed", "orc_bleed",
			"orc_bleed", "orc_totem", "orc_totem", "orc_totem", "orc_leap",
			"orc_boulder", "orc_boulder", "orc_boulder", "orc_leap", "orc_warcry", "orc_thick_skin", "orc_thick_skin", "orc_bloodfury", "orc_bloodfury"],
		"cast": ["orc_boulder", "orc_totem", "orc_warcry", "orc_leap", "orc_fissure", "orc_whirlwind"]},
}
## Las dos culminantes de cada árbol, la de siempre y la nueva, para compararlas en la misma ranura.
const CAPSTONES: Dictionary = {
	"cleric": ["cleric_chains", "cleric_bell"], "mage": ["mage_singularity", "mage_prism"], "warlock": ["warlock_avatar", "warlock_maw"],
	"engineer": ["eng_fence", "eng_express"], "ninja": ["ninja_thousand", "ninja_onecut"], "orc": ["orc_undying", "orc_boulder"],
}
const BUFFS: Dictionary = {"cleric": "cleric_choir", "mage": "mage_twin", "engineer": "eng_battery", "ninja": "ninja_step"}
## Mezclas que encadenan multiplicadores: [árbol del equipo, puntos, lanzamientos]. Nivel 15.
const MIXES: Dictionary = {
	"Orco + Miseria + cicuta": ["orc", {"orc_whirlwind": 3, "orc_warcry": 1, "orc_thick_skin": 1, "orc_bleed": 3, "ninja_clones": 1, "ninja_agility": 1, "ninja_venom": 3, "orc_fissure": 3}, ["orc_warcry", "orc_fissure", "orc_whirlwind", "ninja_clones"]],
	"Ninja + Tótem + Grito": ["ninja", {"ninja_clones": 1, "ninja_shuriken": 3, "ninja_agility": 1, "ninja_venom": 3, "orc_whirlwind": 1, "orc_warcry": 1, "orc_leap": 3, "orc_totem": 3}, ["orc_totem", "orc_warcry", "orc_leap", "orc_whirlwind", "ninja_shuriken", "ninja_clones"]],
	"Brujo + Escarcha": ["warlock", {"warlock_lance": 3, "warlock_entropy": 1, "warlock_agony": 3, "mage_bolt": 1, "mage_mind": 1, "mage_echo": 1, "mage_nova": 1, "mage_brittle": 3, "mage_blizzard": 2}, ["mage_blizzard", "warlock_agony", "warlock_entropy", "warlock_lance", "mage_bolt"]],
	"Ingeniero + Tótem": ["engineer", {"eng_tesla": 3, "eng_turret": 3, "eng_mines": 1, "eng_coil": 1, "orc_whirlwind": 1, "orc_warcry": 1, "orc_leap": 3, "orc_totem": 3}, ["orc_totem", "eng_turret", "eng_mines", "orc_leap", "eng_tesla"]],
	"Mago + maldiciones": ["mage", {"mage_bolt": 3, "mage_nova": 1, "mage_blizzard": 1, "mage_meteor": 3, "warlock_lance": 3, "warlock_eye": 2, "warlock_seam": 3}, ["warlock_seam", "mage_meteor", "mage_blizzard", "mage_nova", "mage_bolt", "warlock_lance"]],
	"Ninja + maldiciones": ["ninja", {"ninja_clones": 1, "ninja_shuriken": 3, "ninja_agility": 1, "ninja_venom": 3, "warlock_lance": 3, "warlock_eye": 2, "warlock_seam": 3}, ["warlock_seam", "ninja_clones", "ninja_shuriken", "warlock_lance"]],
}

var real_gear: bool = false
## Modo `boss`: el objetivo único es un BossEntity de verdad (quieto y sin atacar) y no un Enemy
## apuntado al grupo de jefes, que tiene funciones que a un jefe le faltan.
var real_boss: bool = false
var _tree: SceneTree
var _world: Node
var _player: Node2D
var _base: Vector2
var _foes: Array[Node2D] = []
var _hp: Array[float] = []
var _dealt: float = 0.0
var _foe_hp: float = 1000.0
var _cast: Array = []
## Modo `team`: las maldiciones de un Brujo de ese nivel, relanzadas a su ritmo sobre los blancos.
var _hexes: Dictionary = {}
var _step: int = 0
var _soften: float = 0.0
## Modo `tank`: vida y escudo recuperados, en partes de la Vida máxima.
var _tank: bool = false
var _mended: float = 0.0
var _warded: float = 0.0
## Maná pagado en este paso y si alguna habilidad lista se quedó sin lanzar por falta de él.
var _spent: float = 0.0
var _starved: bool = false
var _rest: float = 0.0


func setup(tree: SceneTree) -> void:
	_tree = tree
	GameState.start_new_run(4242)
	_world = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(_world)
	for i: int in range(5):
		await tree.physics_frame
	_player = tree.get_first_node_in_group("player") as Node2D
	_base = _open_spot()
	if not OS.get_cmdline_user_args().has("draw"):
		# Ni el HUD ni el dibujo cambian el daño, y son casi todo lo que cuesta medir
		(_world as Node2D).visible = false
		var hud: CanvasLayer = _world.get("_hud")
		hud.visible = false
		hud.process_mode = Node.PROCESS_MODE_DISABLED


func _open_spot() -> Vector2:
	var best: Vector2 = _player.global_position
	var best_score: float = -1.0
	var zone: ZoneData = _world.get_current_zone()
	for gx: int in range(-14, 15):
		for gy: int in range(-14, 15):
			var p: Vector2 = _player.global_position + Vector2(gx, gy) * 24.0
			var t: Vector2i = zone.world_to_tile(p)
			if not zone.is_walkable(t.x, t.y):
				continue
			var score: float = INF
			for k: int in range(12):
				score = minf(score, p.distance_to(_player.last_walkable_between(p, p + Vector2.from_angle(TAU * float(k) / 12.0) * 150.0)))
			if score > best_score:
				best_score = score
				best = p
	return best


## Personaje de nivel L con los puntos dados.
func _dress(tree_id: String, level: int, ranks: Dictionary) -> void:
	var b: Dictionary = BUILDS[tree_id]
	for g: String in ["enemies", "skill_mines", "umbral_tentacles", "hornet_drones", "war_totems", "turrets", "tesla_fences", "void_avatars", "shadow_clones", FieldBattery.GROUP, SpellTwin.GROUP, DawnChoir.GROUP, EndlessStep.GROUP]:
		for n: Node in _tree.get_nodes_in_group(g):
			n.queue_free()
	EventBus.zone_changed.emit("bench", "bench") # retira las entidades de habilidad que queden
	await _tree.physics_frame
	await _tree.physics_frame
	GameState.start_new_run(4242)
	GameState.level = level
	var per: int = 1 + level
	GameState.allocated_attrs.add_attr(b["attrs"][0], per)
	GameState.allocated_attrs.add_attr(b["attrs"][1], per)
	GameState.allocated_attrs.add_attr("vitality", per)
	GameState.skill_tree.ranks = ranks.duplicate()
	for slot: Variant in GameState.equipment.slots.keys():
		GameState.equipment.slots[slot] = null
	if real_gear:
		_wear_real(b, level)
	else:
		_wear_even(b, level)
	EventBus.equipment_changed.emit()
	GameState.recompute_stats(false)
	GameState.full_heal()
	_player.passives = PlayerPassives.new(_player)
	for i: int in range(_player._cooldowns.size()):
		_player._cooldowns[i] = 0.0
	for key: String in ["_warcry_timer", "_whirlwind_timer", "_stealth_timer", "_dash_timer"]:
		_player.set(key, 0.0)
	_player._cancel_force_move()
	_player.cancel_attack()
	_rest = 0.0


## Equipo idéntico salvo la escuela: sirve para comparar versiones aunque cambie el botín.
func _wear_even(b: Dictionary, level: int) -> void:
	var gear := StatBlock.new()
	var growth: float = pow(GEAR_GROWTH, level - 1)
	gear.add_attr(b["attrs"][0], roundi(GEAR_ATTR * 0.5 * growth))
	gear.add_attr(b["attrs"][1], roundi(GEAR_ATTR * 0.5 * growth))
	gear.set(b["flat"], GEAR_FLAT * growth)
	gear.flat_hp = 60.0 * growth
	gear.flat_mana = 25.0 * growth
	gear.crit_chance_bonus = 0.01 * level
	var weapon: ItemInstance = LootGenerator.create_instance(b["weapon"])
	var data: ItemData = weapon.base_data.duplicate() as ItemData
	data.base_bonuses = StatBlock.new()
	var avg: float = WEAPON_DPS * growth / data.base_attack_speed
	data.base_min_damage = avg * 0.78
	data.base_max_damage = avg * 1.22
	weapon.base_data = data
	var affix := AffixData.new()
	affix.bonuses = gear
	weapon.affixes = [affix]
	GameState.equipment.slots[GameEnums.EquipSlot.MAIN_HAND] = weapon


## Lo mejor del catálogo para ese árbol en cada ranura, con la escala real de ItemScaling. Son piezas
## comunes dos niveles por encima, que es lo que vale una rara de su nivel, sin azar en los afijos.
func _wear_real(b: Dictionary, level: int) -> void:
	var worn: Dictionary = GameState.equipment.slots
	worn[GameEnums.EquipSlot.MAIN_HAND] = LootGenerator.create_instance(b["weapon"], GameEnums.ItemRarity.COMMON, level)
	var two: bool = worn[GameEnums.EquipSlot.MAIN_HAND].base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND
	for slot: Variant in worn.keys():
		if slot == GameEnums.EquipSlot.MAIN_HAND or (slot == GameEnums.EquipSlot.OFF_HAND and two):
			continue
		var best: float = 0.0
		for d: ItemData in ItemDatabase.get_equippable_pool():
			if d.base_max_damage > 0.0:
				continue
			var it: ItemInstance = LootGenerator.create_instance(d.id, GameEnums.ItemRarity.COMMON, level + 2)
			if not GameState.equipment.can_equip_in_slot(it, slot):
				continue
			var bonus: StatBlock = it.get_total_bonuses()
			var score: float = float(bonus.get_attr(b["attrs"][0]) + bonus.get_attr(b["attrs"][1])) + float(bonus.get(b["flat"])) * 0.45 + float(bonus.vitality) * 0.4 + bonus.crit_chance_bonus * 20.0
			if score > best:
				best = score
				worn[slot] = it


func _spawn(i: int, solo: bool) -> Node2D:
	if solo and real_boss:
		var b := (load("res://src/entities/boss.tscn") as PackedScene).instantiate() as BossEntity
		_player.get_parent().add_child(b)
		b.global_position = _base
		b.setup(3, "boss_archon")
		b._activate()
		b._phase2 = true
		b.max_hp = _foe_hp
		b.hp = _foe_hp
		return b
	var e: Node2D = _world.spawn_enemy("spore_crawler", _base + GROUP_AT[i], 1, false) as Node2D
	e.max_hp = _foe_hp
	e.hp = _foe_hp
	e._aggro_range = 0.0
	e.attack_damage = 0.0
	if solo:
		e.add_to_group("boss")
		e.status.is_boss = true
	return e


## Daño por segundo medio de los `seconds` segundos.
func fight(tree_id: String, level: int, ranks: Dictionary, casts: Array, solo: bool, rng_seed: int = 7) -> float:
	await _dress(tree_id, level, ranks)
	seed(rng_seed)
	_equip(casts, ranks)
	_foe_hp = float(TARGET_HP[level]) * (1.0 if solo else GROUP_HP)
	_foes = []
	_hp = []
	_dealt = 0.0
	for i: int in range(1 if solo else 5):
		_foes.append(_spawn(i, solo))
		_hp.append(_foe_hp)
	_soften = 0.0
	_mended = 0.0
	_warded = 0.0
	for step: int in range(int(seconds * 60.0)):
		_step = step
		_act()
		if not _hexes.is_empty():
			_hex()
		var shield: float = GameState.current_shield
		var life: float = GameState.current_hp
		await _tree.physics_frame
		if _tank:
			_mended += (GameState.current_hp - life) / GameState.computed_stats.max_hp
			_warded += maxf(0.0, GameState.current_shield - shield) / GameState.computed_stats.max_hp
			GameState.current_shield = minf(GameState.current_shield, GameState.computed_stats.max_hp * 0.2)
		Engine.time_scale = 1.0 # las micro-pausas de los golpes no cuentan
		_tally(solo)
	return _dealt / seconds


func _tally(solo: bool) -> void:
	for i: int in range(_foes.size()):
		var alive: bool = SkillContext.is_alive(_foes[i])
		var now: float = float(_foes[i].hp) if alive else 0.0
		_dealt += maxf(0.0, _hp[i] - now)
		_hp[i] = now
		if alive:
			_foes[i].global_position = _base + GROUP_AT[i]
			_foes[i].set("_knockback", Vector2.ZERO)
			if _foes[i] is BossEntity:
				_foes[i].set("_wake_timer", 0.0)
				_foes[i].set("_attack_timer", 99.0)
		else:
			_foes[i] = _spawn(i, solo)
			_hp[i] = _foe_hp


## El bot se queda en su sitio, apunta al centro y lanza todo lo que esté listo por orden.
func _act() -> void:
	GameState.current_hp = GameState.computed_stats.max_hp * (0.6 if _tank else 1.0)
	_player._invuln_timer = 1.0
	_player.aim_override = _base
	if _player._forced_time > 0.0 or _player._dash_timer > 0.0:
		return
	_player.global_position = _base + Vector2(-STAND, 0.0)
	_rest = maxf(0.0, _rest - 1.0 / 60.0)
	if _player._windup < 0.0 and _rest <= 0.0:
		for i: int in range(_cast.size()):
			if _player._cooldowns[2 + i] > 0.0 or not _worth(_cast[i]):
				continue
			var node: SkillNodeDefinition = SkillTreeDatabase.get_node(_cast[i])
			if GameState.current_mana >= _player._effective_mana_cost(node.mana_cost) or _player.passives.clearcast:
				var before: float = GameState.current_mana
				_player._try_cast_active_slot(i)
				_spent += maxf(0.0, before - GameState.current_mana)
				if before - GameState.current_mana > 0.0 or _player._cooldowns[2 + i] > 0.0:
					_rest = PACE
				if _player._forced_time > 0.0:
					return
				if _rest > 0.0:
					break
			else:
				_starved = true
		if (GameState.get_tag_rank("shadow_ambush") > 0 or _tree.get_node_count_in_group(EndlessStep.GROUP) > 0) and _player._cooldowns[1] <= 0.0:
			_player._try_cast_dash()
			return
	_player._try_cast_primary()


func _worth(id: String) -> bool:
	return id != "warlock_agony" or GameState.is_mastered(id) or not _foes[0].status.has_dot("agony")


## Las maldiciones que un compañero Brujo tendría puestas, sin su daño.
func _hex() -> void:
	for id: String in _hexes:
		var h: Array = _hexes[id]
		if _step % int(float(h[2]) * 60.0) == 0:
			var foes: Array[Node2D] = SkillContext.enemies_in(_tree, _base, 60.0)
			CurseBook.spread(id, h[0], h[1], foes, _base, h[3])
	for foe: Node2D in _foes:
		if SkillContext.is_alive(foe):
			_soften += (1.0 - foe.status.hit_mult()) / float(_foes.size()) / (seconds * 60.0)


static func hexes_at(level: int) -> Dictionary:
	var r: Dictionary = ranks_at("warlock", level)
	var out: Dictionary = {}
	var haste: float = 1.0 # sin recorte de espera: el Brujo del banco no lo lleva
	if r.has("warlock_seam"):
		out["seam"] = [CurseBook.SEAM[int(r["warlock_seam"]) - 1], CurseBook.SEAM_TIME, SkillTuning.ACTIVES["warlock_seam"][0] * haste, CurseBook.SEAM_FOES]
	if r.has("warlock_entropy"):
		out["entropy"] = [CurseBook.ENTROPY[int(r["warlock_entropy"]) - 1], CurseBook.ENTROPY_TIME, SkillTuning.ACTIVES["warlock_entropy"][0] * haste, CurseBook.ENTROPY_FOES]
	if r.has("warlock_eye"):
		out["eye"] = [CurseBook.EYE[int(r["warlock_eye"]) - 1], CurseBook.EYE_TIME, 1.5, 1]
	return out


## Lo que gana un compañero de cada árbol cuando un Brujo maldice a los mismos enemigos, y lo que
## pierden los golpes de esos enemigos.
func team_table(level: int, only: Array = [], seeds: int = 2) -> void:
	print("\nNivel %d: compañero de un Brujo   1 obj.  grupo   |  golpes enemigos: 1 obj.  grupo" % level)
	for id: String in (BUILDS.keys().filter(func(t: String) -> bool: return t != "warlock") if only.is_empty() else only):
		var gain: Array[float] = []
		var soft: Array[float] = []
		for solo: bool in [true, false]:
			var plain: float = 0.0
			var hexed: float = 0.0
			var weak: float = 0.0
			for s: int in range(seeds):
				_hexes = {}
				plain += await fight(id, level, ranks_at(id, level), BUILDS[id]["cast"], solo, 7 + s)
				_hexes = hexes_at(level)
				hexed += await fight(id, level, ranks_at(id, level), BUILDS[id]["cast"], solo, 7 + s)
				weak += _soften / float(seeds)
			_hexes = {}
			gain.append((hexed / plain - 1.0) * 100.0)
			soft.append(-weak * 100.0)
		print("TEAM %-10s %+5.1f%% %+5.1f%%  |  %+5.1f%% %+5.1f%%" % [id, gain[0], gain[1], soft[0], soft[1]])


## Aguante de cada árbol con su equipo de ataque: vida efectiva frente a golpes repartidos entre las
## cuatro escuelas, y lo que recupera pegando.
func tank_table(level: int, only: Array = []) -> void:
	print("\nNivel %d    vida  efectiva   cura %%/s (1 obj., grupo)   escudo %%/s (1 obj., grupo)" % level)
	_tank = true
	for id: String in (BUILDS.keys() if only.is_empty() else only):
		var out: Array[float] = []
		var ehp: float = 0.0
		for solo: bool in [true, false]:
			await fight(id, level, ranks_at(id, level), BUILDS[id]["cast"], solo)
			out.append(_mended / seconds * 100.0)
			out.append(_warded / seconds * 100.0)
			var c: ComputedStats = GameState.computed_stats
			var took: float = (4.0 - c.res_physical - c.res_white - c.res_dark - c.res_tech) / 4.0 * _player.passives.incoming_mult()
			ehp = c.max_hp / took
		print("TANK %-10s %5.0f %6.0f   %+5.2f %+5.2f   %+5.2f %+5.2f" % [id, GameState.computed_stats.max_hp, ehp, out[0], out[2], out[1], out[3]])
	_tank = false


## Qué parte del daño pone cada habilidad: el mismo combate sin ella.
func parts_table(level: int, only: Array, seeds: int = 1) -> void:
	for id: String in only:
		var full: Dictionary = ranks_at(id, level)
		var whole: Array[float] = await _both(id, level, full, seeds)
		print("\n%s nivel %d: %.0f / %.0f" % [id, level, whole[0], whole[1]])
		var asked: Array = Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return full.has(a))
		for skill: String in (full.keys() + ["arma sola"] if asked.is_empty() else asked):
			var ranks: Dictionary = full.duplicate()
			ranks.erase(skill)
			if skill == "arma sola":
				ranks = {}
			var left: Array[float] = await _both(id, level, ranks, seeds)
			print("PART %-20s %+5.1f%% %+5.1f%%" % [skill, (left[0] / whole[0] - 1.0) * 100.0, (left[1] / whole[1] - 1.0) * 100.0])


func _both(id: String, level: int, ranks: Dictionary, seeds: int) -> Array[float]:
	var out: Array[float] = [0.0, 0.0]
	for s: int in range(seeds):
		out[0] += await fight(id, level, ranks, BUILDS[id]["cast"], true, 7 + s) / float(seeds)
		out[1] += await fight(id, level, ranks, BUILDS[id]["cast"], false, 7 + s) / float(seeds)
	return out


## Lanza todo lo que esté listo durante `time` segundos y cuenta el maná. Devuelve
## {demand: maná/s que pide la rotación, dry: segundos hasta no poder pagar una habilidad lista,
## held: parte de la rotación que se paga ya en seco, regen, pool, basic: segundos entre básicas}.
func mana_run(tree_id: String, level: int, ranks: Dictionary, casts: Array, time: float = 45.0) -> Dictionary:
	var out: Dictionary = {"dry": time, "demand": 0.0, "held": 0.0}
	var late: Array[float] = [0.0, 0.0]
	for free: bool in [true, false]:
		await _dress(tree_id, level, ranks)
		seed(7)
		_equip(casts, ranks)
		_foe_hp = 1.0e9
		_foes = [_spawn(0, true)]
		_hp = [_foe_hp]
		var spent: float = 0.0
		var dry: float = time
		for step: int in range(int(time * 60.0)):
			if free:
				GameState.current_mana = GameState.computed_stats.max_mana
			_spent = 0.0
			_starved = false
			_act()
			spent += _spent
			if step >= int(time * 20.0):
				late[0 if free else 1] += _spent
			if _starved and dry == time:
				dry = float(step) / 60.0
			await _tree.physics_frame
			Engine.time_scale = 1.0
			_tally(true)
		if free:
			out["demand"] = spent / time
		else:
			out["dry"] = dry
	out["held"] = late[1] / maxf(1.0, late[0])
	out["regen"] = GameState.computed_stats.mana_regen
	out["pool"] = GameState.computed_stats.max_mana
	return out


## Doce habilidades a la vez: las del árbol y, si faltan, las primeras de los demás.
static func wide_casts(tree_id: String) -> Array:
	var out: Array = (BUILDS[tree_id]["cast"] as Array).duplicate()
	for id: String in [tree_id] + BUILDS.keys():
		for node: SkillNodeDefinition in SkillTreeDatabase.get_tree(id).nodes:
			if node.is_active and not out.has(node.id) and out.size() < 12 and (id == tree_id or node.tier <= 1):
				out.append(node.id)
	return out


func mana_table(level: int, only: Array = []) -> void:
	print("\nNivel %d     barra  regen/s  pide/s  seco a los   sostenido en seco" % level)
	for id: String in (BUILDS.keys() if only.is_empty() else only):
		for wide: bool in [false, true]: # con la barra extra encendida, doce habilidades
			SkillKeys._extra = wide # sin set_extra_enabled(): no toca los ajustes guardados
			var ranks: Dictionary = ranks_at(id, level)
			var casts: Array = wide_casts(id) if wide else BUILDS[id]["cast"]
			if wide:
				for c: String in casts:
					ranks[c] = int(ranks.get(c, 1))
			var r: Dictionary = await mana_run(id, level, ranks, casts)
			SkillKeys._extra = false
			print("MANA %-10s %2d %5.0f %7.1f %7.1f  %7.1f s  %6.0f%%" % [id, _cast.size(), r["pool"], r["regen"], r["demand"], r["dry"], float(r["held"]) * 100.0])


func _equip(casts: Array, ranks: Dictionary) -> void:
	_cast = casts.filter(func(id: String) -> bool: return int(ranks.get(id, 0)) > 0).slice(0, SkillTreeState.ACTIVE_SLOT_COUNT)
	for i: int in range(SkillTreeState.ACTIVE_SLOT_COUNT):
		GameState.skill_tree.equipped_active_slots[i] = _cast[i] if i < _cast.size() else ""


static func ranks_at(tree_id: String, level: int) -> Dictionary:
	var out: Dictionary = {}
	for id: String in (BUILDS[tree_id]["points"] as Array).slice(0, level + 1):
		out[id] = int(out.get(id, 0)) + 1
	return out


## {árbol: [objetivo único, grupo]}. Con `weapon_only`, solo arma y pasivas.
func table(level: int, seeds: int = 1, weapon_only: bool = false, only: Array = []) -> Dictionary:
	var out: Dictionary = {}
	for id: String in (BUILDS.keys() if only.is_empty() else only):
		var row: Array[float] = [0.0, 0.0]
		var casts: Array = [] if weapon_only else BUILDS[id]["cast"]
		for s: int in range(seeds):
			row[0] += await fight(id, level, ranks_at(id, level), casts, true, 7 + s) / float(seeds)
			row[1] += await fight(id, level, ranks_at(id, level), casts, false, 7 + s) / float(seeds)
		out[id] = row
	return out


## Rendimiento frente a la media de los seis: 60 % objetivo único y 40 % grupo.
static func weighted(row: Array, mean: Array) -> float:
	return SOLO_SHARE * float(row[0]) / float(mean[0]) + (1.0 - SOLO_SHARE) * float(row[1]) / float(mean[1])


## Cada habilidad activa a nivel 10, sola con el arma, frente a no lanzarla.
func skills_table(only: Array = []) -> void:
	print("habilidad                 rango  1 obj.  grupo   (DPS añadido sobre el arma, %)")
	for id: String in (BUILDS.keys() if only.is_empty() else only):
		var plain: Array[float] = [await fight(id, 10, {}, [], true), await fight(id, 10, {}, [], false)]
		for node: SkillNodeDefinition in SkillTreeDatabase.get_tree(id).nodes:
			if not node.is_active:
				continue
			for r: int in [1, 3]:
				var one: float = await fight(id, 10, {node.id: r}, [node.id], true)
				var many: float = await fight(id, 10, {node.id: r}, [node.id], false)
				print("%-24s %d   %+5.0f%%  %+5.0f%%" % [node.id, r, (one / plain[0] - 1.0) * 100.0, (many / plain[1] - 1.0) * 100.0])


## A nivel 15: el árbol sin culminante, con cada una a rango 2 y a rango 3, y sin su bufo.
func capstone_table(only: Array = [], seeds: int = 2, at_ranks: Array = [2, 3]) -> void:
	print("árbol      rango  sin   vieja  nueva  nueva/vieja (1 obj., grupo, 60/40)   lo que suma el bufo")
	for id: String in (CAPSTONES.keys() if only.is_empty() else only):
		var pair: Array = CAPSTONES[id]
		var casts: Array = (BUILDS[id]["cast"] as Array).filter(func(s: String) -> bool: return not pair.has(s))
		for r: int in at_ranks:
			var rows: Array = []
			for pick: String in ["", pair[0], pair[1], "buff"]:
				var ranks: Dictionary = ranks_at(id, 15)
				ranks.erase(pair[0])
				if pick != "" and pick != "buff":
					ranks[pick] = r
				if pick == "buff":
					ranks.erase(BUFFS.get(id, ""))
				var row: Array = [0.0, 0.0]
				for s: int in range(seeds):
					row[0] += await fight(id, 15, ranks, [pick] + casts, true, 7 + s) / float(seeds)
					row[1] += await fight(id, 15, ranks, [pick] + casts, false, 7 + s) / float(seeds)
				rows.append(row)
			print("%-10s %d   %6.0f %6.0f %6.0f   %+4.0f%% %+4.0f%% %+4.0f%%   %+4.0f%%" % [id, r, rows[0][0], rows[1][0], rows[2][0], (rows[2][0] / rows[1][0] - 1.0) * 100.0, (rows[2][1] / rows[1][1] - 1.0) * 100.0, (weighted(rows[2], rows[1]) - 1.0) * 100.0, (weighted(rows[0], rows[3]) - 1.0) * 100.0])


func mix_table(mean: Array) -> void:
	for title: String in MIXES:
		var m: Array = MIXES[title]
		var one: float = await fight(m[0], 15, m[1], m[2], true)
		var many: float = await fight(m[0], 15, m[1], m[2], false)
		print("%-26s %7.0f %7.0f  %+5.0f%%" % [title, one, many, (weighted([one, many], mean) - 1.0) * 100.0])


static func print_table(level: int, rows: Dictionary) -> Array:
	var mean: Array = [0.0, 0.0]
	for id: String in rows:
		for k: int in range(2):
			mean[k] += float(rows[id][k]) / float(rows.size())
	print("\nNivel %d      1 obj.   grupo   1 obj.  grupo   60/40" % level)
	for id: String in rows:
		var r: Array = rows[id]
		print("%-10s %7.0f %7.0f  %+5.0f%%  %+5.0f%%  %+6.1f%%" % [id, r[0], r[1], (r[0] / mean[0] - 1.0) * 100.0, (r[1] / mean[1] - 1.0) * 100.0, (weighted(r, mean) - 1.0) * 100.0])
	return mean
