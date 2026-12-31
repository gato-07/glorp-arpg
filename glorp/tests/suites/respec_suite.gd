extends RefCounted
## Reinicios de habilidades y atributos + comercio sin tecla E.

const SAVE_DIR: String = "user://test_respec_chars"

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_test_pricing_and_free_tier()
	_test_random_builds_exact_totals()
	_test_atomic_insufficient_shards_and_double_call()
	_test_vitals_adjustment()
	await _test_world_cleanup_and_combat_lock()
	_test_save_and_load()
	await _test_ui_panels()
	await _test_trade_buttons_and_no_e()
	GameState.start_new_run(777)


func _test_pricing_and_free_tier() -> void:
	GameState.start_new_run(101)
	GameState.level = 5
	GameState.shards = 0
	GameState.skill_tree.unspent_skill_points = 4
	GameState.invest_skill_point("cleric_aegis")
	GameState.invest_skill_point("cleric_vow")
	GameState.spend_attribute_point("strength")
	GameState.spend_attribute_point("vitality")

	_check.call(GameState.respec_cost_skills() == 0, "Respec habilidades: primer reinicio gratis hasta nv. 5")
	_check.call(GameState.respec_cost_attributes() == 0, "Respec atributos: primer reinicio gratis hasta nv. 5")
	var rs: Dictionary = GameState.respec_skills()
	_check.call(bool(rs["ok"]) and int(rs["cost"]) == 0 and int(rs["refunded"]) == 2 and GameState.skill_respecs == 1, "Primer reinicio de habilidades gratis funciona con 0 Esquirlas")
	_check.call(GameState.respec_cost_attributes() == 0 and GameState.attr_respecs == 0, "El reinicio gratis de habilidades no gasta el de atributos")

	# Segundo reinicio de habilidades ya cobra aunque siga en nivel <= 5
	GameState.invest_skill_point("cleric_aegis")
	GameState.invest_skill_point("cleric_vow")
	var expected_second: int = GameState.RESPEC_BASE_COST + GameState.RESPEC_PER_POINT_COST * 2
	_check.call(GameState.respec_cost_skills() == expected_second, "Segundo reinicio de habilidades cuesta %d (%d)" % [expected_second, GameState.respec_cost_skills()])

	# Primer reinicio de atributos sigue gratis hasta nivel 5
	var ra: Dictionary = GameState.respec_attributes()
	_check.call(bool(ra["ok"]) and int(ra["cost"]) == 0 and int(ra["refunded"]) == 2 and GameState.attr_respecs == 1, "Primer reinicio de atributos gratis funciona aparte")

	# A nivel 6 ya no es gratis aunque nunca se haya reiniciado
	GameState.start_new_run(102)
	GameState.level = 6
	GameState.shards = 500
	GameState.invest_skill_point("mage_bolt")
	GameState.spend_attribute_point("intelligence")
	GameState.spend_attribute_point("intelligence")
	GameState.spend_attribute_point("dexterity")
	var exp_sk6: int = GameState.RESPEC_BASE_COST + GameState.RESPEC_PER_POINT_COST * 1
	var exp_at6: int = GameState.RESPEC_BASE_COST + GameState.RESPEC_PER_POINT_COST * 3
	_check.call(exp_sk6 == 52 and exp_at6 == 76, "Reinicios: 40 Esquirlas y 12 por punto")
	_check.call(GameState.respec_cost_skills() == exp_sk6, "A nivel 6 reiniciar habilidades cuesta %d" % exp_sk6)
	_check.call(GameState.respec_cost_attributes() == exp_at6, "A nivel 6 reiniciar atributos cuesta %d" % exp_at6)


func _test_random_builds_exact_totals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var all_trees: Array[SkillTreeDefinition] = SkillTreeDatabase.get_all_trees()
	var exact_skills: bool = true
	var exact_attrs: bool = true
	var innate_ok: bool = true
	var base: StatBlock = StatCalculator.get_base_attributes()

	for trial: int in range(20):
		GameState.start_new_run(300 + trial)
		GameState.level = rng.randi_range(1, 20)
		var quest_sp: int = rng.randi_range(0, 4)
		var start_sp: int = 2 + (GameState.level - 1) + quest_sp
		var start_ap: int = 5 + (GameState.level - 1) * GameState.ATTR_POINTS_PER_LEVEL
		GameState.skill_tree.unspent_skill_points = start_sp
		GameState.unspent_attr_points = start_ap
		GameState.shards = 5000

		# Gasta una fracción aleatoria de puntos en habilidades (incluidos puntos de encargo)
		var to_spend_sk: int = rng.randi_range(1, start_sp)
		var actually_spent_sk: int = 0
		for _step: int in range(to_spend_sk):
			var candidates: Array[String] = []
			for tree_def: SkillTreeDefinition in all_trees:
				for node: SkillNodeDefinition in tree_def.nodes:
					if bool(GameState.skill_tree.can_invest(node.id).get("ok", false)):
						candidates.append(node.id)
			if candidates.is_empty():
				break
			var pick_id: String = candidates[rng.randi() % candidates.size()]
			if bool(GameState.invest_skill_point(pick_id).get("ok", false)):
				actually_spent_sk += 1

		# Gasta una fracción aleatoria de atributos
		var to_spend_ap: int = rng.randi_range(1, start_ap)
		for _a: int in range(to_spend_ap):
			var key: String = GameState.PRIMARY_ATTR_KEYS[rng.randi() % GameState.PRIMARY_ATTR_KEYS.size()]
			GameState.spend_attribute_point(key)

		var keep_unspent_sk: int = GameState.skill_tree.unspent_skill_points
		var keep_unspent_ap: int = GameState.unspent_attr_points
		var sk_cost: int = GameState.respec_cost_skills()
		var shards_before_sk: int = GameState.shards
		var res_sk: Dictionary = GameState.respec_skills()
		if not bool(res_sk["ok"]) or int(res_sk["refunded"]) != actually_spent_sk or GameState.skill_tree.unspent_skill_points != start_sp or GameState.skill_tree.unspent_skill_points != keep_unspent_sk + actually_spent_sk or GameState.respec_skills_spent() != 0 or GameState.shards != shards_before_sk - sk_cost:
			exact_skills = false
		for i: int in range(SkillTreeState.ACTIVE_SLOT_COUNT):
			if GameState.skill_tree.get_equipped_skill_id(i) != "":
				exact_skills = false

		var at_cost: int = GameState.respec_cost_attributes()
		var shards_before_at: int = GameState.shards
		var res_at: Dictionary = GameState.respec_attributes()
		if not bool(res_at["ok"]) or int(res_at["refunded"]) != to_spend_ap or GameState.unspent_attr_points != start_ap or GameState.unspent_attr_points != keep_unspent_ap + to_spend_ap or GameState.respec_attributes_spent() != 0 or GameState.shards != shards_before_at - at_cost:
			exact_attrs = false
		# Comprueba que los bonos innatos + equipo no se pierden
		var equip_b: StatBlock = GameState.equipment.get_total_stat_bonuses()
		for key: String in GameState.PRIMARY_ATTR_KEYS:
			if GameState.computed_stats.attributes.get_attr(key) != base.get_attr(key) + equip_b.get_attr(key):
				innate_ok = false

	_check.call(exact_skills, "20 builds al azar: reiniciar habilidades devuelve el total exacto (con encargos y sobrantes)")
	_check.call(exact_attrs, "20 builds al azar: reiniciar atributos devuelve el total exacto (con sobrantes)")
	_check.call(innate_ok, "Los bonos innatos y de equipo no se tocan al reiniciar")


func _test_atomic_insufficient_shards_and_double_call() -> void:
	GameState.start_new_run(404)
	GameState.level = 8
	GameState.skill_tree.unspent_skill_points = 5
	GameState.invest_skill_point("orc_whirlwind")
	GameState.invest_skill_point("orc_thick_skin")
	GameState.spend_attribute_point("strength")
	GameState.spend_attribute_point("vitality")

	var sk_cost: int = GameState.respec_cost_skills()
	var at_cost: int = GameState.respec_cost_attributes()
	GameState.shards = mini(sk_cost, at_cost) - 1
	var snap_ranks: Dictionary = GameState.skill_tree.ranks.duplicate()
	var snap_slots: Array[String] = GameState.skill_tree.equipped_active_slots.duplicate()
	var snap_attrs: Dictionary = GameState.allocated_attrs.to_dict()
	var snap_shards: int = GameState.shards

	var r1: Dictionary = GameState.respec_skills()
	var r2: Dictionary = GameState.respec_attributes()
	_check.call(not bool(r1["ok"]) and str(r1["reason"]).contains("Esquirlas"), "Sin Esquirlas rechaza reiniciar habilidades con motivo")
	_check.call(not bool(r2["ok"]) and str(r2["reason"]).contains("Esquirlas"), "Sin Esquirlas rechaza reiniciar atributos con motivo")
	_check.call(GameState.skill_tree.ranks == snap_ranks and GameState.skill_tree.equipped_active_slots == snap_slots and GameState.allocated_attrs.to_dict() == snap_attrs and GameState.shards == snap_shards and GameState.skill_respecs == 0 and GameState.attr_respecs == 0, "Rechazo atómico: no cambia nada si faltan Esquirlas")

	# Doble llamada seguida no cobra dos veces
	GameState.shards = 200
	var first_sk: Dictionary = GameState.respec_skills()
	var after_first_sk: int = GameState.shards
	var second_sk: Dictionary = GameState.respec_skills()
	_check.call(bool(first_sk["ok"]) and not bool(second_sk["ok"]) and GameState.shards == after_first_sk and GameState.skill_respecs == 1, "Doble reinicio de habilidades no cobra dos veces")

	var first_at: Dictionary = GameState.respec_attributes()
	var after_first_at: int = GameState.shards
	var second_at: Dictionary = GameState.respec_attributes()
	_check.call(bool(first_at["ok"]) and not bool(second_at["ok"]) and GameState.shards == after_first_at and GameState.attr_respecs == 1, "Doble reinicio de atributos no cobra dos veces")


func _test_vitals_adjustment() -> void:
	GameState.start_new_run(505)
	GameState.level = 10
	GameState.unspent_attr_points = 20
	GameState.shards = 1000
	for _i: int in range(10):
		GameState.spend_attribute_point("vitality")
		GameState.spend_attribute_point("intelligence")
	var high_max_hp: float = GameState.computed_stats.max_hp
	var high_max_mana: float = GameState.computed_stats.max_mana

	# Caso 1: a media vida y medio maná -> no cura gratis ni sube el porcentaje
	GameState.current_hp = high_max_hp * 0.5
	GameState.current_mana = high_max_mana * 0.5
	var old_hp: float = GameState.current_hp
	var old_mana: float = GameState.current_mana
	_check.call(bool(GameState.respec_attributes()["ok"]), "Respec atributos a media vida")
	var low_max_hp: float = GameState.computed_stats.max_hp
	var low_max_mana: float = GameState.computed_stats.max_mana
	_check.call(low_max_hp < high_max_hp and low_max_mana < high_max_mana, "Quitar Vitalidad e Inteligencia baja los topes")
	_check.call(GameState.current_hp <= old_hp and GameState.current_hp <= low_max_hp and absf(GameState.current_hp / low_max_hp - 0.5) < 0.02, "Vida ajustada sin curar gratis (%.1f/%.1f)" % [GameState.current_hp, low_max_hp])
	_check.call(GameState.current_mana <= old_mana and GameState.current_mana <= low_max_mana and absf(GameState.current_mana / low_max_mana - 0.5) < 0.02, "Maná ajustado sin rellenar gratis (%.1f/%.1f)" % [GameState.current_mana, low_max_mana])

	# Caso 2: a 1 punto de vida -> no mata al héroe ni le regala vida
	for _i: int in range(10):
		GameState.spend_attribute_point("vitality")
	GameState.current_hp = 1.0
	GameState.current_mana = 0.0
	_check.call(bool(GameState.respec_attributes()["ok"]), "Respec atributos con 1 de vida")
	_check.call(GameState.current_hp >= 1.0 and GameState.current_hp <= 1.01, "Con 1 de vida no mata ni cura (%.2f)" % GameState.current_hp)
	_check.call(GameState.current_mana == 0.0, "Con 0 de maná sigue en 0")


func _test_world_cleanup_and_combat_lock() -> void:
	GameState.start_new_run(606)
	GameState.level = 10
	GameState.shards = 1000
	GameState.skill_tree.unspent_skill_points = 40
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	await _tree.process_frame
	await _tree.process_frame

	var player: Player = world.get_player()
	# Aprende habilidades con invocaciones, auras, pasivas y maestrías
	for id: String in ["eng_turret", "eng_coil", "eng_drone", "mage_bolt", "mage_mind", "mage_orbs", "mage_clearcast", "orc_whirlwind", "orc_warcry", "orc_frenzy", "ninja_clones"]:
		while bool(GameState.skill_tree.can_invest(id).get("ok", false)):
			GameState.invest_skill_point(id)
	GameState.equip_active_skill("eng_turret", 0)
	GameState.equip_active_skill("orc_warcry", 1)
	GameState.equip_active_skill("ninja_clones", 2)
	await _tree.physics_frame

	# Crea invocaciones activas locales y un fantasma ajeno (ghost_of = 2)
	var turret := TurretEntity.new()
	turret.position = player.global_position + Vector2(18.0, 0.0)
	player.get_parent().add_child(turret)
	turret.setup(10.0, 15.0, 0)

	var ghost_turret := TurretEntity.new()
	ghost_turret.ghost_of = 2
	ghost_turret.position = player.global_position + Vector2(-18.0, 0.0)
	player.get_parent().add_child(ghost_turret)

	var drone := HornetDrone.new()
	drone.position = player.global_position + Vector2(0.0, 16.0)
	player.get_parent().add_child(drone)

	var avatar := VoidAvatar.new()
	avatar.position = player.global_position
	player.get_parent().add_child(avatar)

	var clone := ShadowCloneEntity.new()
	clone.position = player.global_position + Vector2(12.0, 12.0)
	player.get_parent().add_child(clone)
	clone.setup(8.0, 10.0)

	player.start_warcry(6.0)
	player.enter_stealth(4.0)
	var waits: Array[float] = Player.filled(Player.OFF_WAIT_SLOT, 0.0)
	waits[2] = 5.0
	waits[3] = 4.0
	waits[4] = 3.0
	player.set("_cooldowns", waits)
	(player.get("_parked_cooldowns") as Dictionary)["eng_turret"] = 6.0
	player.passives.frenzy_stacks = 4
	player.passives.frenzy_timer = 4.0
	player.passives.clearcast = true
	player.passives.arcane.clearcast_bank = 2
	GameState.add_shield(30.0)
	await _tree.physics_frame

	# Bloqueo con enemigo despierto cerca
	var foe: Enemy = world.spawn_enemy("spore_crawler", player.global_position + Vector2(90.0, 0.0), 1, false)
	foe.process_mode = Node.PROCESS_MODE_INHERIT
	var blocked: Dictionary = GameState.respec_skills()
	_check.call(not bool(blocked["ok"]) and str(blocked["reason"]) != "", "Bloqueado con enemigo despierto cerca (%s)" % str(blocked["reason"]))
	_check.call(GameState.respec_skills_spent() > 0 and GameState.shards == 1000, "Bloqueo en combate no gasta Esquirlas ni reinicia")

	# Si el enemigo está dormido (lejos), sí permite reiniciar
	foe.process_mode = Node.PROCESS_MODE_DISABLED
	_check.call(bool(GameState.can_respec_skills()["ok"]), "Un enemigo dormido no bloquea el reinicio")

	# Un jefe despierto bloquea aunque esté lejos
	var boss := BossEntity.new()
	boss.position = player.global_position + Vector2(500.0, 0.0)
	player.get_parent().add_child(boss)
	boss.setup(3, "boss_matriarch")
	boss.set("_activated", true)
	var boss_block: Dictionary = GameState.can_respec_skills()
	_check.call(not bool(boss_block["ok"]) and str(boss_block["reason"]).contains("jefe"), "Un jefe despierto bloquea el reinicio (%s)" % str(boss_block["reason"]))
	boss.queue_free()
	foe.queue_free()
	await _tree.process_frame

	# Ahora limpia todo al reiniciar
	var ok_res: Dictionary = GameState.respec_skills()
	await _tree.process_frame
	_check.call(bool(ok_res["ok"]), "Reinicio de habilidades fuera de combate funciona")
	_check.call(not is_instance_valid(turret) and not is_instance_valid(drone) and not is_instance_valid(avatar) and not is_instance_valid(clone), "Invocaciones locales (torreta, dron, avatar, clon) eliminadas")
	_check.call(is_instance_valid(ghost_turret), "Los fantasmas de compañeros en sala no se borran")
	ghost_turret.queue_free()

	var cds: Array[float] = player.get("_cooldowns") as Array[float]
	var cds_zero: bool = true
	for i: int in range(2, cds.size()):
		cds_zero = cds_zero and is_equal_approx(cds[i], 0.0)
	_check.call(cds_zero and (player.get("_parked_cooldowns") as Dictionary).is_empty(), "Esperas activas y aparcadas a 0")
	_check.call(float(player.get("_warcry_timer")) == 0.0 and float(player.get("_stealth_timer")) == 0.0 and GameState.current_shield == 0.0, "Auras, sigilo y escudo limpios")
	_check.call(player.passives.frenzy_stacks == 0 and not player.passives.clearcast and player.passives.arcane.clearcast_bank == 0, "Pasivas y maestrías limpias")
	var orbs_clean: bool = true
	for child: Node in player.get_children():
		if child is ArcaneOrbs:
			orbs_clean = not (child as ArcaneOrbs).visible and int(child.get("_count")) == 0
	_check.call(orbs_clean, "Satélites Arcanos apagados")

	# Sin habilidades usables con 0 rangos
	player.call("_try_cast_active_slot", 0)
	_check.call(is_equal_approx((player.get("_cooldowns") as Array[float])[2], 0.0), "Las ranuras vacías no lanzan habilidades de 0 rangos")

	world.queue_free()
	await _tree.process_frame


func _test_save_and_load() -> void:
	var old_dir: String = SaveManager.save_dir
	SaveManager.save_dir = SAVE_DIR
	_wipe_saves()

	var saved_hits: Array[int] = [0]
	var on_saved := func(_id: String) -> void: saved_hits[0] += 1
	SaveManager.saved.connect(on_saved)

	var cid: String = SaveManager.create_character("Reinicia", {})
	_check.call(cid != "", "Personaje de prueba creado")
	saved_hits[0] = 0
	GameState.level = 4
	GameState.shards = 200
	GameState.skill_tree.unspent_skill_points = 5
	GameState.unspent_attr_points = 6
	GameState.invest_skill_point("cleric_aegis")
	GameState.invest_skill_point("cleric_vow")
	GameState.spend_attribute_point("strength")
	GameState.spend_attribute_point("vitality")
	GameState.spend_attribute_point("intelligence")

	_check.call(bool(GameState.respec_skills()["ok"]) and saved_hits[0] == 1, "Reiniciar habilidades guarda enseguida")
	_check.call(bool(GameState.respec_attributes()["ok"]) and saved_hits[0] == 2, "Reiniciar atributos guarda enseguida")

	var exp_sp: int = GameState.skill_tree.unspent_skill_points
	var exp_ap: int = GameState.unspent_attr_points
	var exp_shards: int = GameState.shards
	SaveManager.release_current()
	GameState.start_new_run(999)
	_check.call(SaveManager.load_character(cid), "Recarga tras reinicio")
	_check.call(GameState.skill_tree.unspent_skill_points == exp_sp and GameState.respec_skills_spent() == 0 and GameState.skill_respecs == 1, "Habilidades y contador de reinicios sobreviven al guardado")
	_check.call(GameState.unspent_attr_points == exp_ap and GameState.respec_attributes_spent() == 0 and GameState.attr_respecs == 1 and GameState.shards == exp_shards, "Atributos, Esquirlas y contador sobreviven al guardado")

	# Partida antigua sin campos de respec
	var old_dict: Dictionary = GameState.to_dict()
	old_dict.erase("skill_respecs")
	old_dict.erase("attr_respecs")
	GameState.load_dict(old_dict)
	_check.call(GameState.skill_respecs == 0 and GameState.attr_respecs == 0, "Partida antigua carga con contadores de reinicio a 0")

	SaveManager.saved.disconnect(on_saved)
	SaveManager.release_current()
	_wipe_saves()
	SaveManager.save_dir = old_dir


func _test_ui_panels() -> void:
	GameState.start_new_run(707)
	GameState.level = 7
	GameState.shards = 200
	GameState.skill_tree.unspent_skill_points = 4
	GameState.invest_skill_point("mage_bolt")
	GameState.invest_skill_point("mage_mind")
	GameState.spend_attribute_point("strength")
	GameState.spend_attribute_point("vitality")

	var hud := HUD.new()
	_tree.root.add_child(hud)
	await _tree.process_frame
	await _tree.process_frame

	var screen := Rect2(0.0, 0.0, 640.0, 360.0)
	# SkillTreePanel
	hud.call("_open_panel", hud.skill_tree_panel)
	await _tree.process_frame
	var stp: SkillTreePanel = hud.skill_tree_panel
	var sk_btn: Button = stp.get("_respec_btn") as Button
	var sk_scrim: ColorRect = stp.get("_confirm_scrim") as ColorRect
	var sk_yes: Button = stp.get("_confirm_yes_btn") as Button
	var sk_no: Button = stp.get("_confirm_no_btn") as Button
	_check.call(screen.encloses(Rect2(stp.position, stp.size)) and stp.position.y + stp.size.y <= HUD.PANEL_BOTTOM + 1.0, "SkillTreePanel cabe en 640×360 sin tapar la consola")
	_check.call(not sk_btn.disabled and sk_btn.text.contains("64 Esq."), "Botón de habilidades muestra el precio (%s)" % sk_btn.text)
	sk_btn.pressed.emit()
	await _tree.process_frame
	_check.call(sk_scrim.visible and (stp.get("_confirm_body") as Label).text.contains("2 puntos") and (stp.get("_confirm_cost") as Label).text.contains("64 Esquirlas"), "Confirmación de habilidades muestra puntos y coste")
	sk_no.pressed.emit()
	await _tree.process_frame
	_check.call(not sk_scrim.visible and GameState.respec_skills_spent() == 2, "Cancelar confirmación de habilidades no toca nada")
	sk_btn.pressed.emit()
	sk_yes.pressed.emit()
	sk_yes.pressed.emit() # doble clic
	await _tree.process_frame
	_check.call(not sk_scrim.visible and GameState.respec_skills_spent() == 0 and GameState.shards == 136 and sk_btn.disabled, "Confirmar (incluso con doble clic) cobra una vez y desactiva el botón")

	# TrainerPanel (Orvelia)
	hud.call("_open_panel", hud.trainer_panel)
	await _tree.process_frame
	var tp: TrainerPanel = hud.trainer_panel
	var at_btn: Button = tp.get("_respec_btn") as Button
	var at_scrim: ColorRect = tp.get("_confirm_scrim") as ColorRect
	var at_yes: Button = tp.get("_confirm_yes_btn") as Button
	_check.call(screen.encloses(Rect2(tp.position, tp.size)) and tp.size.y <= 273.0 and tp.position.y + tp.size.y <= HUD.PANEL_BOTTOM + 1.0, "TrainerPanel cabe en 640×360 (%s)" % str(tp.size))
	_check.call(not at_btn.disabled and at_btn.text.contains("64 Esq."), "Botón de Orvelia muestra el precio (%s)" % at_btn.text)
	at_btn.pressed.emit()
	await _tree.process_frame
	_check.call(at_scrim.visible and (tp.get("_confirm_body") as Label).text.contains("2 puntos"), "Confirmación de Orvelia muestra puntos devueltos")
	at_yes.pressed.emit()
	at_yes.pressed.emit() # doble clic
	await _tree.process_frame
	_check.call(not at_scrim.visible and GameState.respec_attributes_spent() == 0 and GameState.shards == 72 and at_btn.disabled, "Confirmar en Orvelia cobra una vez y devuelve todo")
	var speech_text: String = ((tp.get("_speech") as Control).get("_label") as Label).text
	_check.call((NpcDialogue.LINES[NpcDialogue.TRAINER]["respec"] as Array).has(speech_text), "Orvelia comenta el reinicio en su tono (%s)" % speech_text)

	# Sin Esquirlas -> botón desactivado con motivo visible
	GameState.spend_attribute_point("strength")
	GameState.shards = 5
	tp.refresh()
	await _tree.process_frame
	_check.call(at_btn.disabled and (tp.get("_respec_status_lbl") as Label).text.contains("Faltan"), "Sin Esquirlas el botón queda desactivado con motivo visible")

	hud.free()
	await _tree.process_frame


func _test_trade_buttons_and_no_e() -> void:
	_check.call(not Net.trade.has_method("use_prompt") and not ("prompt_peer" in Net.trade), "NetTrade ya no tiene aviso ni acción con E")
	var rp := RemotePlayer.new()
	_check.call(not rp.has_method("show_prompt"), "RemotePlayer ya no tiene show_prompt")
	rp.free()

	# Botón junto al nombre en PartyStrip
	var asked: Array[int] = []
	var on_req := func(pid: int) -> void: asked.append(pid)
	EventBus.trade_requested.connect(on_req)

	var strip := PartyStrip.new()
	_tree.root.add_child(strip)
	strip.set("_shown", [{"id": 7, "name": "Beto", "level": 3, "hp": 1.0, "down": false, "color": Color.WHITE}] as Array[Dictionary])
	var tr: Rect2 = strip.call("_trade_rect", 0) as Rect2
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = tr.get_center()
	strip._gui_input(click)
	_check.call(asked == [7], "PartyStrip: el botón junto al nombre pide comercio")
	strip.free()

	# Botón en RoomPanel
	var room := RoomPanel.new()
	_tree.root.add_child(room)
	await _tree.process_frame
	var cards: Array = room.get("_slot_cards") as Array
	(cards[1] as Dictionary)["peer_id"] = 9
	((cards[1] as Dictionary)["trade"] as Button).pressed.emit()
	_check.call(asked == [7, 9], "RoomPanel: el botón Comerciar de la sala pide comercio")
	room.free()

	# TradePanel.Notice: no acepta con E/Espacio/Enter; solo con su botón
	var notice := TradePanel.Notice.new()
	_tree.root.add_child(notice)
	Net.trade.asker = 42
	Net.trade.ask_left = TradeArbiter.ASK_LIFE
	await _tree.process_frame
	_check.call(notice.visible, "TradePanel.Notice visible al recibir petición")
	for k: Key in [KEY_E, KEY_SPACE, KEY_ENTER]:
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.physical_keycode = k
		ev.pressed = true
		_tree.root.push_input(ev)
	await _tree.process_frame
	_check.call(Net.trade.asker == 42 and notice.visible, "Las teclas E/Espacio/Enter no aceptan la petición de comercio")
	var accept_btn: Button = null
	for b: Node in notice.find_children("*", "Button", true, false):
		if (b as Button).text == "Aceptar":
			accept_btn = b as Button
	_check.call(accept_btn != null and accept_btn.focus_mode == Control.FOCUS_NONE, "El botón Aceptar existe y no toma foco de teclado")
	if accept_btn != null:
		accept_btn.pressed.emit()
	_check.call(Net.trade.asker == 0, "El botón Aceptar responde a la petición")
	notice.free()
	EventBus.trade_requested.disconnect(on_req)
	await _tree.process_frame


func _wipe_saves() -> void:
	if DirAccess.dir_exists_absolute(SAVE_DIR):
		for f: String in DirAccess.get_files_at(SAVE_DIR):
			DirAccess.remove_absolute(SAVE_DIR.path_join(f))
