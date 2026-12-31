extends "res://tests/suites/skills_suite.gd"
## Combate con peso: cadencia, momento del impacto, cancelaciones, munición y números de habilidades.

## Espera que tenían las activas antes de repasarlas: ninguna puede volver a bajar de ahí.
const OLD_WAITS: Dictionary = {
	"cleric_aegis": 4.5, "cleric_hammer": 3.2, "cleric_judgment": 5.5, "cleric_sanctuary": 14.0, "cleric_guard": 7.0, "cleric_chains": 12.0,
	"mage_bolt": 0.9, "mage_nova": 4.8, "mage_meteor": 7.0, "mage_blizzard": 10.0, "mage_blink": 6.0, "mage_singularity": 14.0,
	"warlock_lance": 1.1, "warlock_entropy": 5.2, "warlock_agony": 2.0, "warlock_tentacle": 10.0, "warlock_debt": 6.0, "warlock_avatar": 22.0,
	"eng_tesla": 1.4, "eng_turret": 8.0, "eng_mines": 7.0, "eng_drone": 18.0, "eng_hook": 6.0, "eng_fence": 13.0,
	"ninja_clones": 9.0, "ninja_shuriken": 1.35, "ninja_smoke": 14.0, "ninja_rush": 5.0, "ninja_swap": 7.0, "ninja_thousand": 16.0,
	"orc_whirlwind": 3.8, "orc_warcry": 9.5, "orc_leap": 7.0, "orc_totem": 16.0, "orc_fissure": 6.0, "orc_undying": 24.0,
}
## Las que nacieron ya con los números de ahora: no tienen espera antigua.
const BORN_TUNED: Array[String] = [
	"cleric_bell", "cleric_choir", "mage_prism", "mage_twin", "warlock_maw",
	"eng_express", "eng_battery", "ninja_onecut", "ninja_step", "orc_boulder",
]
## Maldiciones nuevas: esperan algo más de lo que duran.
const CURSES: Array[String] = ["warlock_seam", "warlock_tithe"]
## Utilidad y defensa: la espera sube alrededor de x1,25 y el daño no es lo suyo.
const UTILITY: Array[String] = [
	"cleric_aegis", "cleric_sanctuary", "cleric_guard", "mage_blink", "warlock_avatar", "eng_hook",
	"ninja_smoke", "ninja_swap", "orc_totem", "orc_undying",
]
const MAIN: int = GameEnums.EquipSlot.MAIN_HAND
const OFF: int = GameEnums.EquipSlot.OFF_HAND
const STEP: float = 1.0 / 60.0


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, "Combate: " + msg)


func _sections() -> void:
	_test_cadence()
	_test_level_one_damage()
	_test_catalog()
	_test_skill_table()
	await _test_strike_moment()
	await _test_cancel()
	await _test_buffer_and_hold()
	await _test_push()
	await _test_two_hands_dps()
	await _test_hand_buttons()
	await _test_hand_cuts()
	await _test_ammo()
	await _test_bullet_hits()
	await _test_ghost_bullets()
	await _test_skill_damage()
	await _test_cooldown_limits()


func _arm(id: String, off_id: String = "") -> void:
	_gs.equipment.slots[MAIN] = LootGenerator.create_instance(id, GameEnums.ItemRarity.COMMON, 1) if id != "" else null
	_gs.equipment.slots[OFF] = LootGenerator.create_instance(off_id, GameEnums.ItemRarity.COMMON, 1) if off_id != "" else null
	_gs.recompute_stats(false)
	_gs.computed_stats.crit_chance = 0.0
	_gs.computed_stats.tech_proc_chance = 0.0
	_gs.computed_stats.life_leech = 0.0
	_player._refresh_equipped_weapons()


func _stats_with(id: String, level: int, extra: StatBlock = null, points: StatBlock = null) -> ComputedStats:
	var eq := Equipment.new()
	eq.slots[MAIN] = LootGenerator.create_instance(id, GameEnums.ItemRarity.COMMON, 1) if id != "" else null
	eq.slots[OFF] = null
	var bonus: StatBlock = eq.get_total_stat_bonuses()
	if extra != null:
		bonus.add_inplace(extra)
	return StatCalculator.compute(level, points, null, bonus, eq.get_weapon_summary())


func _shots() -> Array[Projectile]:
	var out: Array[Projectile] = []
	for n: Node in _world.get_effects_layer().get_children():
		if n is Projectile and not n.is_queued_for_deletion() and (n as Projectile).is_from_player():
			out.append(n as Projectile)
	return out


func _clear_shots() -> void:
	for p: Projectile in _shots():
		p.queue_free()


# --- Cadencia y daño de ficha ----------------------------------------------------

func _test_cadence() -> void:
	for row: Array in [["iron_blade_1h", 1.3, 1.6], ["greatsword_2h", 0.9, 1.1], ["war_axe_orc_2h", 0.9, 1.1], ["claws_1h", 1.8, 2.1], ["shuriken_pouch_1h", 1.8, 2.1]]:
		var rate: float = _stats_with(row[0], 1).attack_speed
		_ok(rate >= row[1] and rate <= row[2], "%s a nivel 1: %.2f golpes/s (entre %.1f y %.1f)" % [row[0], rate, row[1], row[2]])
	var last: float = 0.0
	for raw: float in [0.1, 0.9, 1.3, 1.9, 2.2, 2.6, 3.2, 4.0, 6.0, 20.0]:
		var rate: float = StatCalculator.attack_rate(raw)
		_ok(rate >= last and rate <= StatCalculator.MAX_RATE, "la curva sube y no pasa de 2,8 (%.1f -> %.2f)" % [raw, rate])
		last = rate
	_ok(StatCalculator.attack_rate(2.6) - StatCalculator.attack_rate(2.2) < 0.4, "por encima de 1,9 rinde cada vez menos")
	_ok(StatCalculator.attack_rate(2.6) > StatCalculator.attack_rate(2.2) + 0.1, "pero sigue rindiendo")
	for level: int in [1, 15, 30]:
		var points := StatBlock.new()
		points.dexterity = level * 2
		var gear := StatBlock.new()
		gear.attack_speed_bonus = 0.04 * float(level)
		for id: String in ["iron_blade_1h", "greatsword_2h", "claws_1h", "notary_rifle_2h"]:
			var rate: float = _stats_with(id, level, gear, points).attack_speed
			_ok(rate >= 0.8 and rate <= 2.8, "%s a nivel %d: %.2f golpes/s" % [id, level, rate])
	var cdr := StatBlock.new()
	cdr.cooldown_reduction_bonus = 5.0
	var hasty: ComputedStats = _stats_with("iron_blade_1h", 1, cdr)
	_ok(is_equal_approx(hasty.attack_speed, _stats_with("iron_blade_1h", 1).attack_speed), "la recarga no acelera el arma")
	_ok(is_equal_approx(hasty.cooldown_reduction, 0.40), "la recarga llega como mucho al 40%")
	_gs.start_new_run(4242)
	_arm("iron_blade_1h")
	_ok(is_equal_approx(_player.attack_interval(), 1.0 / _gs.computed_stats.attack_speed), "la ficha dice los golpes por segundo reales")


## Daño por segundo a nivel 1 con la fórmula de antes y con la de ahora.
func _test_level_one_damage() -> void:
	# [arma, daño mínimo y máximo que tenía antes de multiplicarse por 2,7]
	for id: String in ["iron_blade_1h", "greatsword_2h", "war_axe_orc_2h", "claws_1h", "scrap_shotgun_2h"]:
		var d: ItemData = ItemDatabase.get_item_data(id)
		var s: ComputedStats = _stats_with(id, 1)
		# Reparto actual por escuela. Los bonos pesan lo que dice ItemScaling: más a dos manos y en lentas.
		var extra: float = float(s.attributes.strength) * 1.8 * 0.80 + s.attributes.flat_physical_damage * 0.80 + s.white_damage * 0.45 + s.dark_damage * 0.40 + s.tech_damage * 0.40
		var old_hit: float = (d.base_min_damage + d.base_max_damage) * 0.5 / 2.7 + extra * ItemScaling.bonus_weight(d.base_attack_speed, d.handedness == GameEnums.WeaponHandedness.TWO_HAND)
		var old_rate: float = clampf(d.base_attack_speed + float(s.attributes.dexterity) * 0.012 + s.attributes.attack_speed_bonus, 0.5, 3.5) / (0.34 * (1.0 - s.cooldown_reduction))
		var before: float = old_hit * minf(old_rate, 1.0 / 0.14)
		var now: float = (s.min_damage + s.max_damage) * 0.5 * s.attack_speed
		_ok(absf(now / before - 1.0) <= 0.12, "%s a nivel 1 rinde lo de antes: %.0f/s, eran %.0f/s" % [id, now, before])


func _test_catalog() -> void:
	var kinds: Dictionary = {}
	for d: ItemData in ItemDatabase.get_all_items():
		if d.firearm != "":
			_ok(ProjectileTuning.FIREARMS.has(d.firearm), "%s: arma de fuego conocida (%s)" % [d.id, d.firearm])
			_ok(d.category == GameEnums.ItemCategory.WEAPON and d.base_max_damage > 0.0, "%s es un arma" % d.id)
			kinds[d.firearm] = int(kinds.get(d.firearm, 0)) + 1
		if d.ammo != "":
			_ok(ProjectileTuning.is_known("proj_" + d.ammo) and FirearmFx.draws("proj_" + d.ammo), "%s: munición conocida (%s)" % [d.id, d.ammo])
	for kind: String in ProjectileTuning.FIREARMS:
		_ok(kinds.has(kind), "hay algún arma de tipo %s" % kind)
		var gun: Dictionary = ProjectileTuning.FIREARMS[kind]
		_ok(ProjectileTuning.is_bullet(gun["sprite"]) and ProjectileTuning.is_known(gun["sprite"]), "%s dispara balas, no orbes" % kind)
		_ok(SoundManager._streams.has(gun["sfx"]) if "_streams" in SoundManager else true, "%s suena" % kind)
	_ok(ItemDatabase.get_item_data("tuning_fork_2h").firearm == "" and ItemDatabase.get_item_data("arcane_staff_2h").firearm == "", "diapasón y bastón no son armas de fuego")


# --- Tabla de habilidades --------------------------------------------------------

func _test_skill_table() -> void:
	var actives: Array = _db.get_active_nodes()
	_ok(actives.size() == 48 and SkillTuning.ACTIVES.size() == 48 and OLD_WAITS.size() + BORN_TUNED.size() + CURSES.size() == 48, "las 48 activas están en la tabla")
	for n: Variant in actives:
		var row: Array = SkillTuning.ACTIVES.get(n.id, [0.0, 0.0, 0.0])
		_ok(is_equal_approx(n.cooldown, row[0]) and is_equal_approx(n.mana_cost, row[1]) and is_equal_approx(n.damage_multiplier, float(row[2]) * float(SkillTuning.BALANCE.get(n.id, 1.0))), "%s usa los números de la tabla" % n.id)
		if CURSES.has(n.id):
			_ok(float(row[0]) >= 10.0, "%s: espera más de lo que dura" % n.id)
			continue
		if BORN_TUNED.has(n.id):
			_ok(float(row[0]) >= 20.0, "%s: espera larga" % n.id)
			continue
		var slower: float = float(row[0]) / float(OLD_WAITS[n.id])
		if UTILITY.has(n.id):
			_ok(slower >= 1.2 and slower <= 1.35, "%s: la espera sube x%.2f" % [n.id, slower])
		else:
			_ok(slower >= 1.4 and slower <= 1.8, "%s: la espera sube x%.2f" % [n.id, slower])
			_ok(float(row[2]) / slower >= 0.99 and float(row[2]) / slower <= 1.25, "%s: el daño sostenido queda en x%.2f" % [n.id, float(row[2]) / slower])


# --- Golpe -----------------------------------------------------------------------

func _test_strike_moment() -> void:
	for id: String in ["iron_blade_1h", "greatsword_2h", "claws_1h", "ashen_spear_2h"]:
		await _reset()
		_arm(id)
		var e: Node2D = _dummy(Vector2(24.0, 0.0))
		await _steps(2)
		_ok(_player._try_cast_primary(), "%s ataca" % id)
		_ok(_lost(e) == 0.0, "%s: el daño no sale al pulsar" % id)
		var wait: float = _player._windup
		var share: float = wait / _player._swing_duration
		_ok(is_equal_approx(share, HeroMotion.STRIKE_AT) and wait <= 0.1601, "%s: contacto al 35%% del gesto (%.3f s)" % [id, wait])
		var frames: int = 0
		while _lost(e) == 0.0 and frames < 60:
			await _steps(1)
			frames += 1
		_ok(absf(float(frames) * STEP - wait) <= 2.5 * STEP, "%s: el daño llega a los %.3f s (esperado %.3f)" % [id, float(frames) * STEP, wait])
		var once: float = _lost(e)
		_ok(once >= _gs.computed_stats.min_damage * 0.5, "%s: daño real de la ficha (%.0f)" % [id, once])
		await _secs(1.5)
		_ok(is_equal_approx(_lost(e), once), "%s: una pulsación, un golpe" % id)


func _test_cancel() -> void:
	var cuts: Dictionary = {
		"Impulso": func() -> void: _player._try_cast_dash(),
		"sentarse": func() -> void: _player.sit_down(_base, false),
		"moverse a la fuerza": func() -> void: _player.force_move(_base + Vector2(20.0, 0.0), 0.2, 0.0, Callable()),
		"teletransporte": func() -> void: _player.teleport(_base + Vector2(0.0, 10.0)),
		"cambio de zona": func() -> void: _bus.zone_changed.emit("test", "test"),
	}
	for title: String in cuts:
		await _reset()
		_arm("iron_blade_1h")
		var e: Node2D = _dummy(Vector2(24.0, 0.0))
		await _steps(2)
		_player._try_cast_primary()
		await _steps(1)
		(cuts[title] as Callable).call()
		_ok(_player._windup < 0.0 and _player._cooldowns[0] == 0.0, "%s corta el gesto y devuelve la espera" % title)
		await _secs(0.6)
		_ok(_lost(e) == 0.0, "%s antes del contacto: no hay daño" % title)
		if _player.is_seated() if _player.has_method("is_seated") else _player._seated:
			_ok(not _player._try_cast_primary(), "sentado no se ataca")
			_player.stand_up()
	# Morir a medio gesto
	await _reset()
	_arm("iron_blade_1h")
	var foe: Node2D = _dummy(Vector2(24.0, 0.0))
	await _steps(2)
	_player._try_cast_primary()
	_player.receive_damage(99999.0, PHYS)
	await _steps(20)
	_ok(_lost(foe) == 0.0, "morir antes del contacto: no hay daño")
	_player.revive(_base)
	# El Impulso también corta la recuperación, pero no regala otro golpe.
	await _reset()
	_arm("greatsword_2h")
	foe = _dummy(Vector2(24.0, 0.0))
	await _steps(2)
	_player._try_cast_primary()
	await _secs(0.2)
	var dealt: float = _lost(foe)
	_player._try_cast_dash()
	_ok(dealt > 0.0 and _player._swing_timer <= 0.0 and _player.is_dashing(), "el Impulso corta la recuperación")
	_ok(_player._cooldowns[0] > 0.0, "cortar la recuperación no adelanta el siguiente golpe")
	# Cambiar de arma a medio gesto
	await _reset()
	_arm("iron_blade_1h")
	foe = _dummy(Vector2(24.0, 0.0))
	await _steps(2)
	_player._try_cast_primary()
	_arm("greatsword_2h")
	await _secs(0.4)
	_ok(_lost(foe) == 0.0, "cambiar de arma a medio gesto no golpea")


func _test_buffer_and_hold() -> void:
	await _reset()
	_arm("iron_blade_1h")
	var e: Node2D = _dummy(Vector2(24.0, 0.0))
	await _steps(2)
	var gap: float = _player.attack_interval()
	_player._press_primary()
	await _secs(gap * 0.3)
	_player._press_primary()
	_ok(_player._cooldowns[0] > 0.3, "pulsar muy pronto no adelanta nada")
	await _secs(gap * 0.5)
	var one: float = _lost(e)
	_player._press_primary() # queda menos que la memoria del botón
	await _secs(gap * 0.5)
	_ok(_lost(e) > one, "una pulsación un poco adelantada no se pierde")
	# Manteniendo el botón, la cadencia real es la de la ficha.
	for id: String in ["iron_blade_1h", "greatsword_2h", "claws_1h"]:
		await _reset()
		_arm(id)
		await _steps(2)
		var swings: Array[int] = [0]
		for i: int in range(300):
			if _player._try_cast_primary():
				swings[0] += 1
			await _steps(1)
		var rate: float = float(swings[0]) / 5.0
		_ok(absf(rate - _gs.computed_stats.attack_speed) <= 0.25, "%s: %.2f golpes/s de verdad, la ficha dice %.2f" % [id, rate, _gs.computed_stats.attack_speed])


func _test_push() -> void:
	var pushes: Array[float] = []
	for id: String in ["claws_1h", "iron_blade_1h", "greatsword_2h"]:
		await _reset()
		_arm(id)
		var e: Node2D = _dummy(Vector2(24.0, 0.0))
		await _steps(2)
		var from: float = e.global_position.x
		_player._try_cast_primary()
		await _secs(0.8)
		pushes.append(e.global_position.x - from)
	_ok(pushes[0] > 0.0 and pushes[1] > pushes[0] and pushes[2] > pushes[1], "cuanto más pesa el arma, más empuja (%.1f, %.1f, %.1f px)" % pushes)
	await _reset()
	_arm("iron_blade_1h")
	await _steps(2)
	var x: float = _player.global_position.x
	_player._try_cast_primary()
	await _secs(0.4)
	var step: float = _player.global_position.x - x
	_ok(step > 1.0 and step < 12.0, "el tajo adelanta un paso corto (%.1f px)" % step)
	await _reset()
	_arm("ember_blunderbuss_2h")
	await _steps(2)
	x = _player.global_position.x
	_player._try_cast_primary()
	await _secs(0.5)
	step = x - _player.global_position.x
	_ok(step > 4.0 and step < 24.0, "el cañón echa atrás (%.1f px)" % step)


# --- Dos armas -------------------------------------------------------------------

## Mantiene los botones `secs` segundos sin esperar al reloj. Devuelve las manos, en orden de golpe.
func _hold(left: bool, right: bool, secs: float) -> Array[int]:
	var hands: Array[int] = []
	_player._lmb_held = left
	_player._rmb_held = right
	for i: int in range(int(secs * 60.0)):
		_player._tick_cooldowns(STEP)
		var ready: bool = _player._windup < 0.0
		_player._tick_attack(STEP)
		_player._tick_held()
		if (ready or _player._windup >= _player._swing_duration * HeroMotion.STRIKE_AT - 0.0001) and _player._windup >= 0.0:
			hands.append(_player._attack_slot)
	_player._release_attack()
	_player.cancel_attack()
	_player._off_wait = 0.0
	_player._cooldowns[0] = 0.0
	_clear_shots()
	return hands


func _avg(s: ComputedStats) -> float:
	return (s.min_damage + s.max_damage) * 0.5


func _dps_of(hands: Array[int], secs: float) -> float:
	var sum: float = 0.0
	for h: int in hands:
		sum += _avg(_gs.hand_stats(h))
	return sum / secs


func _test_two_hands_dps() -> void:
	const SECS: float = 40.0
	for row: Array in [
		["dos rápidas", "claws_1h", "claws_1h"], ["dos lentas", "cleaver_1h", "solar_mace_1h"], ["mixta", "cleaver_1h", "claws_1h"],
		["mixta al revés", "claws_1h", "cleaver_1h"], ["dos pistolas", "coil_revolver_1h", "flint_pistol_1h"], ["espada y bumerán", "iron_blade_1h", "saw_boomerang_1h"],
	]:
		await _reset()
		# Cada una sola, como referencia
		_arm(row[1])
		var solo_1: float = _avg(_gs.computed_stats) / _player.attack_interval()
		_arm(row[2])
		var solo_2: float = _avg(_gs.computed_stats) / _player.attack_interval()
		_arm(row[1], row[2])
		var sheet: float = _avg(_gs.computed_stats) / _player._interval(_gs.computed_stats)
		var first: float = _dps_of(_hold(true, false, SECS), SECS)
		var second: float = _dps_of(_hold(false, true, SECS), SECS)
		var hands: Array[int] = _hold(true, true, SECS)
		var both: float = _dps_of(hands, SECS)
		print("  dos armas · %s: ficha %.1f · juntas %.1f · izq. %.1f (sola %.1f) · der. %.1f (sola %.1f)" % [row[0], sheet, both, first, solo_1, second, solo_2])
		_ok(absf(both / sheet - 1.0) <= 0.05, "%s: las dos a la vez rinden lo de la ficha (%.1f y %.1f)" % [row[0], both, sheet])
		# Los atributos de la segunda arma también ayudan: la mano suelta rinde lo suyo, nunca menos
		var hand_1: float = _avg(_gs.hand_stats(MAIN)) / _player.attack_interval(MAIN)
		var hand_2: float = _avg(_gs.hand_stats(OFF)) / _player.attack_interval(OFF)
		_ok(first >= solo_1 * 0.98 and absf(first / hand_1 - 1.0) <= 0.05, "%s: solo el clic izquierdo no rinde menos que llevar solo esa arma (%.1f y %.1f)" % [row[0], first, solo_1])
		_ok(second >= solo_2 * 0.98 and absf(second / hand_2 - 1.0) <= 0.05, "%s: solo el clic derecho, igual (%.1f y %.1f)" % [row[0], second, solo_2])
		var swapped: int = 0
		for i: int in range(1, hands.size()):
			swapped += int(hands[i] != hands[i - 1])
		_ok(swapped == hands.size() - 1, "%s: manteniendo los dos se alternan (%d de %d)" % [row[0], swapped, hands.size() - 1])
	for row: Array in [["arma y escudo", "iron_blade_1h", "tower_shield"], ["dos manos", "greatsword_2h", ""], ["puños", "", ""]]:
		await _reset()
		_arm(row[1], row[2])
		var sheet: float = _avg(_gs.computed_stats) / _player.attack_interval()
		var got: float = _dps_of(_hold(true, false, SECS), SECS)
		print("  dos armas · %s: ficha %.1f · medido %.1f" % [row[0], sheet, got])
		_ok(absf(got / sheet - 1.0) <= 0.05, "%s: rinde lo de la ficha (%.1f y %.1f)" % [row[0], got, sheet])
		_ok(_hold(false, true, 3.0).is_empty(), "%s: el clic derecho no ataca" % row[0])


func _click(button: int, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = down
	_player._unhandled_input(ev)


func _act(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	_player._unhandled_input(ev)


func _test_hand_buttons() -> void:
	# Cada botón, su arma: tipo de daño, proyectil y gesto propios
	await _reset({"mage_bolt": 1})
	_gs.skill_tree.equipped_active_slots[0] = "mage_bolt"
	_arm("iron_blade_1h", "coil_revolver_1h")
	_clear_shots()
	var e: Node2D = _dummy(Vector2(24.0, 0.0))
	await _steps(2)
	_click(MOUSE_BUTTON_LEFT, true)
	_click(MOUSE_BUTTON_LEFT, false)
	_ok(_player._attack_slot == MAIN and not _player._attack_anim.ends_with("_off"), "clic izquierdo: golpea la mano del arma 1 (%s)" % _player._attack_anim)
	await _secs(0.3)
	_ok(_lost(e) > 0.0 and _shots().is_empty(), "el arma 1 corta y no dispara")
	await _secs(1.0)
	e.queue_free()
	_click(MOUSE_BUTTON_RIGHT, true)
	_click(MOUSE_BUTTON_RIGHT, false)
	_ok(_player._attack_slot == OFF and _player._attack_anim == "pistol_off", "clic derecho: golpea la mano del arma 2 (%s)" % _player._attack_anim)
	_ok(_player._cooldowns[2] == 0.0, "con arma 2 el clic derecho no lanza la habilidad")
	var shots: Array[Projectile] = []
	for i: int in range(30):
		await _steps(1)
		if shots.is_empty():
			shots = _shots()
	_ok(shots.size() == 1, "el arma 2 dispara la suya")
	if not shots.is_empty() and is_instance_valid(shots[0]):
		_ok(shots[0]._damage_type == GameEnums.DamageType.BIZARRE_TECH, "con su tipo de daño")
	_act("skill_slot_1")
	_ok(_player._cooldowns[2] > 0.0, "X lanza la habilidad 1 también con dos armas")
	# Sin arma 2 el botón derecho lanza la habilidad 1; los escudos no cuentan como arma
	for off_id: String in ["", "tower_shield", "void_focus"]:
		await _reset({"mage_bolt": 1})
		_gs.skill_tree.equipped_active_slots[0] = "mage_bolt"
		_arm("iron_blade_1h", off_id)
		_click(MOUSE_BUTTON_RIGHT, true)
		_click(MOUSE_BUTTON_RIGHT, false)
		_ok(_player._cooldowns[2] > 0.0 and _player._windup < 0.0, "mano 2 «%s»: el clic derecho lanza la habilidad 1" % off_id)
	# Un arma sola en la mano 2 sirve con los dos botones
	for button: int in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		await _reset()
		_arm("", "claws_1h")
		e = _dummy(Vector2(24.0, 0.0))
		await _steps(2)
		_click(button, true)
		_click(button, false)
		await _secs(0.4)
		_ok(_lost(e) > 0.0 and _player._attack_slot == OFF, "arma sola en la mano 2: ataca con el botón %d" % button)
	# Las habilidades siguen con el daño de la ficha, ataque la mano que ataque
	await _reset()
	_arm("iron_blade_1h", "claws_1h")
	var sheet: ComputedStats = _gs.computed_stats
	var skill_damage: float = sheet.physical_damage * _player.get_phys_damage_mult()
	_player._try_attack(OFF)
	_ok(_gs.computed_stats == sheet and is_equal_approx(_gs.computed_stats.physical_damage * _player.get_phys_damage_mult(), skill_damage), "atacar con el arma 2 no cambia el daño de las habilidades")
	_ok(is_equal_approx(StatCalculator.compute(1, null, null, _gs.equipment.get_total_stat_bonuses(), _gs.equipment.get_weapon_summary()).max_damage, sheet.max_damage), "la ficha sigue contando las dos armas")


func _test_hand_cuts() -> void:
	var cuts: Dictionary = {
		"Impulso": func() -> void: _player._try_cast_dash(),
		"sentarse": func() -> void: _player.sit_down(_base, false),
		"quitarse el arma 2": func() -> void: _arm("iron_blade_1h"),
		"cambiar el arma 2": func() -> void: _arm("iron_blade_1h", "cleaver_1h"),
	}
	for title: String in cuts:
		await _reset()
		_arm("iron_blade_1h", "claws_1h")
		var e: Node2D = _dummy(Vector2(24.0, 0.0))
		await _steps(2)
		_ok(_player._try_attack(OFF), "%s: empieza el arma 2" % title)
		_ok(not _player._try_attack(MAIN), "%s: los gestos no se solapan" % title)
		await _steps(1)
		(cuts[title] as Callable).call()
		await _secs(0.5)
		_ok(_lost(e) == 0.0, "%s a medio gesto: el arma 2 no golpea" % title)
		if _player._seated:
			_player.stand_up()
	# Cortar devuelve la espera de las dos manos
	await _reset()
	_arm("iron_blade_1h", "claws_1h")
	_player._try_attack(OFF)
	_player.cancel_attack()
	_ok(_player._off_wait == 0.0 and _player._cooldowns[0] == 0.0, "cortar el gesto devuelve la espera de las dos manos")
	# Perder el foco o abrir un panel suelta los dos botones
	_click(MOUSE_BUTTON_LEFT, true)
	_click(MOUSE_BUTTON_RIGHT, true)
	_player.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_ok(not _player._lmb_held and not _player._rmb_held and _player._buffer_left == 0.0, "perder el foco suelta los dos botones")
	_click(MOUSE_BUTTON_RIGHT, true)
	_player._release_attack()
	_player._respawning = true
	_click(MOUSE_BUTTON_RIGHT, true)
	_ok(not _player._rmb_held, "muerto no se puede mantener el arma 2")
	_player._respawning = false


# --- Munición --------------------------------------------------------------------

## Dispara y devuelve lo que sale en el momento del contacto.
func _fire(id: String) -> Array[Projectile]:
	_arm(id)
	_clear_shots()
	await _steps(2)
	_player._try_cast_primary()
	for i: int in range(30):
		await _steps(1)
		var out: Array[Projectile] = _shots()
		if not out.is_empty():
			return out
	return []


func _test_ammo() -> void:
	for row: Array in [
		["flint_pistol_1h", "proj_bullet", 1, 500.0], ["coil_revolver_1h", "proj_bullet", 1, 500.0], ["mourning_pistol_1h", "proj_bullet", 1, 500.0],
		["notary_rifle_2h", "proj_slug", 1, 700.0], ["scrap_shotgun_2h", "proj_pellet", 6, 450.0], ["ember_blunderbuss_2h", "proj_cannonball", 1, 300.0],
		["storm_crossbow_2h", "proj_bolt", 1, 300.0], ["kunai_set_1h", "proj_kunai", 1, 300.0], ["shuriken_pouch_1h", "proj_shuriken", 1, 300.0],
		["arcane_staff_2h", "proj_arcane", 1, 200.0],
	]:
		await _reset()
		var shots: Array[Projectile] = await _fire(row[0])
		_ok(shots.size() == row[2], "%s lanza %d proyectiles (%d)" % [row[0], row[2], shots.size()])
		if shots.is_empty():
			continue
		_ok(shots[0]._sprite_id == row[1], "%s usa %s (%s)" % [row[0], row[1], shots[0]._sprite_id])
		_ok(shots[0]._speed >= row[3] and shots[0]._speed <= ProjectileTuning.BULLET_MAX, "%s vuela a %.0f px/s" % [row[0], shots[0]._speed])
		_ok(shots[0]._damage_type == ItemDatabase.get_item_data(row[0]).damage_type, "%s conserva su tipo de daño" % row[0])
		if row[2] > 1:
			var fan: float = absf(shots[0]._dir.angle_to(shots[-1]._dir))
			_ok(fan > deg_to_rad(20.0) and fan < deg_to_rad(45.0), "los perdigones se abren %.0f grados" % rad_to_deg(fan))
	await _secs(1.5)
	_ok(_tree.root.find_children("*", "FirearmFx", true, false).is_empty() and FirearmFx._alive == 0, "fogonazos y casquillos se limpian (%d)" % FirearmFx._alive)


func _test_bullet_hits() -> void:
	# De lejos, de cerca y a quemarropa
	for id: String in ["flint_pistol_1h", "notary_rifle_2h", "scrap_shotgun_2h", "ember_blunderbuss_2h"]:
		for gap: float in [10.0, 30.0, 80.0]:
			await _reset()
			_arm(id)
			var e: Node2D = _dummy(Vector2(gap, 0.0))
			await _steps(2)
			_player._try_cast_primary()
			await _secs(0.8)
			_ok(_lost(e) > 0.0, "%s acierta a %d px" % [id, int(gap)])
	# El rifle atraviesa; la pistola no
	for row: Array in [["notary_rifle_2h", true], ["flint_pistol_1h", false]]:
		await _reset()
		_arm(row[0])
		var first: Node2D = _dummy(Vector2(50.0, 0.0))
		var second: Node2D = _dummy(Vector2(95.0, 0.0))
		await _steps(2)
		_player._try_cast_primary()
		await _secs(0.8)
		_ok(_lost(first) > 0.0 and (_lost(second) > 0.0) == row[1], "%s %s" % [row[0], "atraviesa" if row[1] else "se queda en el primero"])
	# La bola de cañón salpica la mitad
	await _reset()
	_arm("ember_blunderbuss_2h")
	var hit: Node2D = _dummy(Vector2(60.0, 0.0))
	var near: Node2D = _dummy(Vector2(66.0, 26.0))
	await _steps(2)
	_player._try_cast_primary()
	await _secs(0.8)
	_ok(_lost(near) > 0.0 and absf(_lost(near) / maxf(1.0, _lost(hit)) - 0.5) < 0.1, "la bola salpica la mitad (%.0f y %.0f)" % [_lost(hit), _lost(near)])


func _test_ghost_bullets() -> void:
	for kind: String in ProjectileTuning.FIREARMS:
		var gun: Dictionary = ProjectileTuning.FIREARMS[kind]
		await _reset()
		_clear_shots()
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		await _steps(2)
		var mine: Projectile = _player.spawn_projectile(_base + Vector2(0.0, 60.0), Vector2.RIGHT, gun["speed"], 5.0, PHYS, gun["sprite"], gun["life"], gun["pierce"], false, 0.0)
		var sent: Array = mine.net_write()
		sent.append_array(mine.net_write_extras())
		mine.queue_free()
		sent[1] = _base + Vector2(16.0, -6.0)
		sent = bytes_to_var(var_to_bytes(sent))
		NetFx._play_shot(_world, 7, sent)
		var seen: Array[Projectile] = _shots()
		_ok(seen.size() == 1 and seen[0].ghost and seen[0]._sprite_id == gun["sprite"], "%s ajeno: se ve la misma bala" % kind)
		if not seen.is_empty():
			_ok(is_equal_approx(seen[0]._speed, gun["speed"]), "%s ajeno: a la misma velocidad" % kind)
		await _secs(0.9)
		_ok(_lost(e) == 0.0 and _shots().is_empty(), "%s ajeno: no hace daño y desaparece" % kind)
	NetFx._play_shot(_world, 7, [1, _base, Vector2.RIGHT, 300.0, 0, "proj_inventado", 1.0, false, -1.0, "", false])
	_ok(_shots().is_empty(), "una bala desconocida se descarta")


# --- Habilidades -----------------------------------------------------------------

## El multiplicador de la tabla llega de verdad al daño: se compara cada activa consigo misma a x1.
func _test_skill_damage() -> void:
	for n: Variant in _db.get_active_nodes():
		if NO_PLAIN_DAMAGE.has(n.id) or n.id == "warlock_avatar":
			continue
		var got: Array[float] = []
		var mult: float = n.damage_multiplier
		for m: float in [1.0, mult]:
			await _reset({n.id: 1})
			_clear_shots() # los del lanzamiento anterior siguen volando
			_player.global_position = _base
			var foes: Array[Node2D] = [_dummy(Vector2(34.0, 0.0)), _dummy(Vector2(60.0, 0.0))]
			n.damage_multiplier = m
			_cast(n.id)
			await _secs(2.5)
			got.append(_lost(foes[0]) + _lost(foes[1]))
		n.damage_multiplier = mult
		var ratio: float = got[1] / maxf(0.01, got[0])
		_ok(got[0] > 0.0 and absf(ratio / mult - 1.0) < 0.2, "%s pega x%.2f (tabla x%.2f; %.0f y %.0f)" % [n.id, ratio, mult, got[0], got[1]])


func _test_cooldown_limits() -> void:
	for id: String in SkillTuning.ACTIVES:
		var full: float = float(SkillTuning.ACTIVES[id][0]) * 0.6
		_ok(SkillTuning.final_wait(full, 999.0, 0.1) >= full * 0.299, "%s: ningún recorte deja la espera a cero" % id)
	await _reset({"ninja_rush": 1})
	_dummy(Vector2(34.0, 0.0), 1.0)
	await _steps(2)
	_cast("ninja_rush")
	await _secs(0.3)
	_ok(_player._cooldowns[2] > 0.0 and _player._cooldowns[2] <= SkillTuning.REFRESH_WAIT, "Senda se recarga al matar en 1,5 s (%.2f)" % _player._cooldowns[2])
