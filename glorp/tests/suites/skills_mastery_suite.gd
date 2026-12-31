extends "res://tests/suites/skills_suite.gd"
## Nodos de SkillTreeMastery, seis ranuras y panel de habilidades.

const MASTERY_ACTIVES: Array[String] = [
	"cleric_guard", "cleric_chains", "mage_blink", "mage_singularity", "warlock_debt", "warlock_avatar",
	"eng_hook", "eng_fence", "ninja_swap", "ninja_thousand", "orc_fissure", "orc_undying",
]


func _sections() -> void:
	await _test_mastery_cleric_mage()
	await _test_mastery_warlock_engineer()
	await _test_mastery_ninja_orc()
	await _test_mastery_passives()
	await _test_mastery_interruptions()
	await _test_six_slots()
	await _test_panel()


# --- Maestría -------------------------------------------------------------------

func _test_mastery_cleric_mage() -> void:
	for r: int in [1, 2, 3]:
		await _reset({"cleric_guard": r})
		var e: Node2D = _dummy(Vector2(50.0, 0.0))
		var hp: float = _gs.current_hp
		_ok(_cast("cleric_guard"), "Voto se lanza (rango %d)" % r)
		_player.receive_damage(40.0, PHYS)
		_ok(_gs.current_hp == hp and _lost(e) > 0.0 and e.status.is_frozen(), "Voto bloquea y contraataca (rango %d)" % r)
		_ok(is_equal_approx(_gs.current_shield, _gs.computed_stats.max_hp * [0.04, 0.05, 0.06][r - 1]), "Voto da su escudo (rango %d)" % r)
		await _secs([1.0, 1.25, 1.5][r - 1] + 0.1)
		_gs.current_shield = 0.0
		_player.receive_damage(40.0, PHYS)
		_ok(_gs.current_hp < hp, "la guardia termina (rango %d)" % r)

		await _reset({"cleric_chains": r})
		var foes: Array[Node2D] = []
		for i: int in range(7):
			foes.append(_dummy(Vector2.from_angle(TAU * float(i) / 7.0) * 60.0))
		_cast("cleric_chains")
		var bound: Array[Node2D] = foes.filter(func(f: Node2D) -> bool: return _lost(f) > 0.0)
		_ok(bound.size() == 3 + r, "Cadenas ata a %d (%d)" % [3 + r, bound.size()])
		await _steps(3)
		var before: float = _lost(bound[1])
		bound[0].take_damage(1000.0, PHYS)
		await _steps(3)
		_ok(absf(_lost(bound[1]) - before - 1000.0 * [0.12, 0.16, 0.20][r - 1]) < 0.5, "Cadenas reparte su parte (rango %d, %.1f)" % [r, _lost(bound[1]) - before])
		await _secs(0.5)
		_ok(absf(_lost(bound[1]) - before - 1000.0 * [0.12, 0.16, 0.20][r - 1]) < 0.5, "lo repartido no rebota")

		await _reset({"mage_blink": r})
		e = _dummy(Vector2(20.0, 0.0))
		_ok(_cast("mage_blink"), "Reflejo se lanza")
		_ok(_player.global_position.distance_to(_base + Vector2(60.0, 0.0)) < 5.0, "Reflejo teletransporta al cursor")
		await _secs(0.7)
		_ok(_lost(e) == 0.0, "el reflejo tarda 0.8s")
		await _secs(0.2)
		_ok(_lost(e) > 0.0 and e.status.is_frozen(), "el reflejo estalla y congela")

		await _reset({"mage_singularity": r})
		e = _dummy(Vector2(120.0, 0.0))
		_cast("mage_singularity")
		await _secs(1.5)
		_ok(e.global_position.distance_to(_base + Vector2(60.0, 0.0)) < 20.0, "la Singularidad arrastra (%.0f)" % e.global_position.distance_to(_base + Vector2(60.0, 0.0)))
		var ticks: float = _lost(e)
		await _secs(1.1)
		_ok(ticks > 0.0 and _lost(e) > ticks * 1.5, "la Singularidad implosiona")
	await _reset({"cleric_chains": 1})
	var mana: float = _gs.current_mana
	_ok(not _cast("cleric_chains") and is_equal_approx(_gs.current_mana, mana), "Cadenas sin enemigos no gasta nada")
	# Encadenados que mueren a la vez no rompen nada.
	for i: int in range(4):
		_dummy(Vector2(30.0 + 8.0 * float(i), 0.0), 60.0)
	_cast("cleric_chains")
	for n: Node in _tree.get_nodes_in_group("enemies"):
		n.take_damage(500.0, PHYS)
	await _secs(0.3)
	_ok(_entity_count() == 0, "sin encadenados vivos la cadena desaparece")


func _test_mastery_warlock_engineer() -> void:
	for r: int in [1, 2, 3]:
		await _reset({"warlock_debt": r})
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		var near: Node2D = _dummy(Vector2(75.0, 12.0))
		_ok(_cast("warlock_debt"), "Pagaré se lanza")
		await _secs(1.0)
		e.take_damage(1000.0, PHYS)
		await _secs(4.5)
		_ok(_lost(near) == 0.0, "el Pagaré espera a vencer")
		await _secs(0.7)
		_ok(_lost(near) >= 1000.0 * [0.35, 0.45, 0.55][r - 1] and _lost(near) < 1000.0 * [0.35, 0.45, 0.55][r - 1] + 150.0, "el Pagaré cobra su parte (rango %d, %.0f)" % [r, _lost(near)])

		await _reset({"warlock_avatar": r})
		e = _dummy(Vector2(100.0, 0.0))
		near = _dummy(Vector2(40.0, 0.0))
		_cast("warlock_avatar")
		await _secs(0.3)
		_ok(_lost(near) > 0.0 and _lost(e) == 0.0, "el aura del Avatar solo alcanza a los cercanos")
		e.take_damage(100.0, PHYS)
		_ok(absf(_lost(e) - 100.0 * [1.16, 1.24, 1.32][r - 1]) < 0.5, "el Avatar potencia los golpes (rango %d, %.1f)" % [r, _lost(e)])
		near.queue_free()
		await _steps(2)
		var hp: float = _gs.current_hp
		await _secs(2.0)
		_ok(absf((hp - _gs.current_hp) / _gs.computed_stats.max_hp - 0.04) < 0.005, "el Avatar cuesta 2%% de Vida por segundo")
		_dummy(Vector2(30.0, 0.0), 1.0).take_damage(10.0, PHYS)
		await _secs(5.95)
		_ok(_tree.get_nodes_in_group("void_avatars").size() == 1, "una muerte alarga el Avatar")
		await _secs(0.6)
		_ok(_tree.get_nodes_in_group("void_avatars").is_empty(), "el Avatar termina")

		await _reset({"eng_hook": r})
		e = _dummy(Vector2(120.0, 0.0))
		_cast("eng_hook")
		await _secs(0.75)
		_ok(_lost(e) > 0.0 and e.status.is_frozen() and e.global_position.distance_to(_player.global_position) < 40.0, "el Arpón trae y aturde (rango %d, %.0f px)" % [r, e.global_position.distance_to(_player.global_position)])
		await _secs(0.5)
		_ok(_entity_count() == 0, "el Arpón se recoge")

		await _reset({"eng_fence": r})
		e = _dummy(Vector2(100.0, 0.0))
		e._aggro_range = 400.0
		_cast("eng_fence")
		await _secs(3.0)
		_ok(_lost(e) > 0.0 and e.global_position.x > _base.x + 60.0, "la Valla electrocuta y no deja pasar (rango %d)" % r)
		e._aggro_range = 0.0
		var proj: Node2D = (load("res://src/entities/projectile.tscn") as PackedScene).instantiate() as Node2D
		_world.get_effects_layer().add_child(proj)
		proj.setup(_base + Vector2(95.0, -6.0), Vector2.LEFT, 156.0, 5.0, PHYS, false, "proj_tech", 3.0, false)
		await _secs(0.5)
		_ok(not is_instance_valid(proj), "la Valla detiene proyectiles enemigos")
		await _secs(5.0)
		_ok(_tree.get_nodes_in_group("tesla_fences").is_empty(), "la Valla dura 8s")

	# Arpón a un muro: arrastra al jugador y siempre acaba en suelo.
	var zone: Variant = _world.get_current_zone()
	var moved: int = 0
	var walled: int = 0
	for i: int in range(16):
		await _reset({"eng_hook": 1})
		_player.aim_override = _base + Vector2.from_angle(TAU * float(i) / 16.0) * 100.0
		for k: int in range(3):
			_gs.current_mana = 50.0
			_cast("eng_hook")
			await _secs(0.95)
		moved += 1 if _player.global_position.distance_to(_base) > 30.0 else 0
		var t: Vector2i = zone.world_to_tile(_player.global_position)
		walled += 0 if zone.is_walkable(t.x, t.y) else 1
	_ok(moved > 0 and walled == 0, "el Arpón en muros mueve al jugador sin atravesarlos (%d movidos, %d en muro)" % [moved, walled])


func _test_mastery_ninja_orc() -> void:
	for r: int in [1, 2, 3]:
		await _reset({"ninja_swap": r})
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		_ok(_cast("ninja_swap"), "Permuta se lanza")
		_ok(e.global_position.distance_to(_base) < 2.0 and _player.global_position.distance_to(_base + Vector2(60.0, 0.0)) < 6.0, "Permuta intercambia los sitios (rango %d)" % r)
		_ok(e.status.is_frozen() and _lost(e) == 0.0, "Permuta aturde")
		await _secs(0.6)
		_ok(_lost(e) > 0.0, "la bomba de la Permuta estalla")

		await _reset({"ninja_thousand": r})
		e = _dummy(Vector2(60.0, 0.0))
		var other: Node2D = _dummy(Vector2(-50.0, 20.0))
		_gs.computed_stats.crit_chance = 0.0
		_cast("ninja_thousand")
		await _secs(0.3)
		_player.receive_damage(50.0, PHYS)
		_ok(_gs.current_hp == _gs.computed_stats.max_hp, "intocable durante la Danza")
		await _secs(1.8)
		_ok(_lost(e) > 0.0 and _lost(other) > 0.0, "la Danza alterna entre enemigos")
		var per_cut: float = (8.0 + _gs.computed_stats.physical_damage * _player.get_phys_damage_mult() * 0.6 + float(_gs.computed_stats.attributes.dexterity) * 0.9) * (1.0 + 0.25 * float(r - 1)) * _db.get_node("ninja_thousand").damage_multiplier
		_ok(absf((_lost(e) + _lost(other)) / per_cut - float(4 + 2 * r)) < 0.05, "la Danza da %d tajos (%.2f)" % [4 + 2 * r, (_lost(e) + _lost(other)) / per_cut])
		_ok(_player.global_position.distance_to(_base) < 3.0, "la Danza vuelve al inicio")

		await _reset({"orc_fissure": r})
		e = _dummy(Vector2(30.0, 0.0))
		other = _dummy(Vector2(120.0, 0.0))
		var aside: Node2D = _dummy(Vector2(60.0, 60.0))
		_cast("orc_fissure")
		await _secs(0.1)
		_ok(_lost(e) > 0.0 and _lost(other) == 0.0, "la Grieta avanza")
		await _secs(0.35)
		_ok(_lost(other) > 0.0 and other.status.is_frozen() and _lost(aside) == 0.0, "la Grieta llega al final y aturde (rango %d)" % r)
		_ok(is_equal_approx(_lost(e), _lost(other)), "la Grieta golpea una vez a cada uno")

		await _reset({"orc_undying": r})
		e = _dummy(Vector2(60.0, 0.0))
		_cast("orc_undying")
		await _steps(2)
		_player.receive_damage(5000.0, PHYS)
		_ok(is_equal_approx(_gs.current_hp, 1.0), "Negarse a Morir sujeta la Vida en 1 (rango %d)" % r)
		await _secs(float(4 + r) - 0.2)
		_ok(_lost(e) == 0.0, "el rugido espera al final")
		await _secs(0.4)
		_ok(_lost(e) > 1000.0 and _gs.current_hp >= _gs.computed_stats.max_hp * 0.10, "el rugido devuelve el daño y cura (%.0f)" % _lost(e))
	for id: String in ["ninja_swap", "ninja_thousand", "warlock_debt"]:
		await _reset({id: 1})
		var mana: float = _gs.current_mana
		_ok(not _cast(id) and is_equal_approx(_gs.current_mana, mana), "%s sin objetivo no gasta nada" % id)


func _test_mastery_passives() -> void:
	for r: int in [1, 2, 3]:
		await _reset({"cleric_chalice": r})
		_player.passives.heal_room = 1.0 # el tope por segundo se prueba en healing_suite
		_player.apply_leech(100.0)
		_ok(absf(_gs.current_shield - minf([30.0, 45.0, 60.0][r - 1], _gs.computed_stats.max_hp * 0.65)) < 0.1, "Cáliz convierte lo sobrante (rango %d, %.1f)" % [r, _gs.current_shield])

		await _reset({"mage_brittle": r})
		var e: Node2D = _dummy(Vector2(50.0, 0.0))
		e.take_damage(100.0, PHYS)
		e.status.apply_slow(0.3, 5.0)
		e.take_damage(100.0, PHYS)
		_ok(absf(_lost(e) - 200.0 - [12.0, 20.0, 28.0][r - 1]) < 0.5, "Escarcha Quebradiza (rango %d)" % r)

		await _reset({"warlock_misery": r})
		e = _dummy(Vector2(50.0, 0.0))
		e.status.apply_dot("poison", 0.0, 5.0, PHYS)
		e.status.apply_dot("burn", 0.0, 5.0, PHYS)
		e.take_damage(100.0, PHYS)
		_ok(absf(_lost(e) - 100.0 - 2.0 * [1.0, 2.0, 3.0][r - 1]) < 0.5, "Miseria Compuesta suma por mal (rango %d)" % r)

		await _reset({"eng_hive": r, "eng_mines": 1, "eng_drone": 1, "eng_turret": 1, "eng_fence": 1})
		for id: String in ["eng_mines", "eng_drone", "eng_turret", "eng_fence"]:
			_gs.current_mana = 100.0
			_cast(id)
		_ok(_player.passives.active_devices() == 5, "Colmena cuenta hasta 5")
		e = _dummy(Vector2(-140.0, 0.0))
		e.take_damage(100.0, PHYS)
		_ok(absf(_lost(e) - 100.0 - 5.0 * [2.0, 3.0, 4.0][r - 1]) < 0.5, "Protocolo Colmena (rango %d, %.1f)" % [r, _lost(e)])

		await _reset({"ninja_first_cut": r})
		e = _dummy(Vector2(50.0, 0.0), 1000.0)
		e.take_damage(200.0, PHYS)
		var first: float = _lost(e)
		e.take_damage(200.0, PHYS)
		_ok(absf(first - 200.0 * [1.20, 1.35, 1.50][r - 1]) < 0.5 and absf(_lost(e) - first - 200.0) < 0.5, "Primer Filo solo con más del 90%% (rango %d)" % r)

		await _reset({"orc_grudge": r})
		e = _dummy(Vector2(50.0, 0.0))
		for i: int in range(7):
			_player._invuln_timer = 0.0
			_player.receive_damage(3.0, PHYS)
		e.take_damage(100.0, PHYS)
		_ok(absf(_lost(e) - 100.0 - 5.0 * [4.0, 6.0, 8.0][r - 1]) < 0.5, "Rencor acumula hasta 5 (rango %d)" % r)
		await _secs(5.2)
		_ok(_player.passives.grudge_stacks == 0, "Rencor caduca")


func _mouse_drag(from: Control, to: Control) -> void:
	var a: Vector2 = from.get_global_rect().get_center()
	var b: Vector2 = to.get_global_rect().get_center()
	for step: int in range(8):
		var p: Vector2 = a.lerp(b, clampf(float(step - 1) / 5.0, 0.0, 1.0))
		var ev: InputEventMouse = null
		if step == 1 or step == 7:
			var mb := InputEventMouseButton.new()
			mb.button_index = MOUSE_BUTTON_LEFT
			mb.pressed = step == 1
			ev = mb
		else:
			var mm := InputEventMouseMotion.new()
			mm.relative = (b - a) / 5.0
			ev = mm
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if step >= 1 and step < 7 else 0
		ev.position = p
		ev.global_position = p
		_tree.root.push_input(ev, true)
		await _tree.process_frame


## Cambiar de zona o morir a mitad de cada habilidad no deja entidades ni estados colgados.
func _test_mastery_interruptions() -> void:
	for id: String in MASTERY_ACTIVES:
		for r: int in [1, 2, 3]:
			await _reset({id: r})
			var mana: float = _gs.current_mana
			_dummy(Vector2(50.0, 0.0))
			_dummy(Vector2(30.0, 25.0))
			_ok(_cast(id), "%s se lanza a rango %d" % [id, r])
			_ok(is_equal_approx(_gs.current_mana, mana - _db.get_node(id).mana_cost), "%s cobra su maná a rango %d" % [id, r])
			await _secs(0.2)
			_world.load_zone("overworld" if r == 1 else "hub", "default")
			var spawn: Vector2 = _player.global_position
			await _secs(0.4)
			_ok(_entity_count() == 0, "%s se limpia al cambiar de zona (rango %d)" % [id, r])
			_ok(_player.global_position.distance_to(spawn) < 2.0, "%s no mueve al jugador tras cambiar de zona" % id)
			_ok(not _player.passives.try_guard() and _player.passives.avatar_timer <= 0.0, "%s no deja estados" % id)
			if r > 1:
				continue
			# Muerte del jugador
			_world.load_zone("hub", "default")
			await _reset({id: r})
			_dummy(Vector2(50.0, 0.0))
			_cast(id)
			await _secs(0.1)
			for n: Node in _tree.get_nodes_in_group("enemies"):
				n.take_damage(1.0, PHYS)
			_player._invuln_timer = 0.0
			_player.passives.guard = null
			_player.passives.undying = null
			if id == "cleric_guard" or id == "orc_undying":
				_bus.zone_transition_requested.emit("hub", "default")
			else:
				_player.receive_damage(99999.0, PHYS)
				await _secs(1.2)
			await _secs(0.5)
			_ok(_entity_count() == 0 and _gs.current_hp > 1.0, "%s se limpia al morir" % id)
	_world.load_zone("hub", "default")
	await _steps(3)


# --- Seis ranuras y panel -------------------------------------------------------

func _test_six_slots() -> void:
	await _reset()
	var st: Variant = _gs.skill_tree
	st.unspent_skill_points = 20
	var ids: Array[String] = ["cleric_aegis", "mage_bolt", "warlock_lance", "eng_tesla", "ninja_clones", "orc_whirlwind", "mage_nova"]
	for id: String in ids:
		_gs.invest_skill_point(id)
	for i: int in range(6):
		_ok(st.get_equipped_skill_id(i) == ids[i], "aprender llena la ranura %d" % i)
	_ok(st.get_equipped_slot_for("mage_nova") == -1, "la séptima habilidad no expulsa a ninguna")
	# Cada tecla lanza su ranura.
	_dummy(Vector2(40.0, 0.0))
	var actions: Array[String] = ["skill_slot_1", "skill_special", "skill_slot_3", "skill_slot_4", "skill_slot_5", "skill_slot_6"]
	for i: int in range(6):
		_gs.current_mana = 60.0
		_player._cooldowns[2 + i] = 0.0
		var ev := InputEventAction.new()
		ev.action = actions[i]
		ev.pressed = true
		_player._unhandled_input(ev)
		_ok(float(_player._cooldowns[2 + i]) > 0.0, "%s lanza la ranura %d" % [actions[i], i])
	# La espera viaja con la habilidad.
	_player._cooldowns[2] = 3.0
	_player._cooldowns[7] = 0.0
	_gs.equip_active_skill("cleric_aegis", 5)
	_ok(st.get_equipped_skill_id(0) == "orc_whirlwind" and st.get_equipped_skill_id(5) == "cleric_aegis", "reasignar intercambia")
	_ok(is_equal_approx(_player._cooldowns[7], 3.0) and _player._cooldowns[2] == 0.0, "la espera sigue a la habilidad")
	_gs.equip_active_skill("", 5)
	_ok(st.get_equipped_skill_id(5) == "" and _player._cooldowns[7] == 0.0, "desequipar vacía la ranura")
	await _secs(1.0)
	_gs.equip_active_skill("cleric_aegis", 5)
	_ok(absf(_player._cooldowns[7] - 2.0) < 0.05, "quitar y poner no reinicia la espera (%.2f)" % _player._cooldowns[7])
	_ok(not _gs.equip_active_skill("cleric_aegis", 6) and not _gs.equip_active_skill("mage_mind", 0), "ranuras y pasivas inválidas se rechazan")


func _test_panel() -> void:
	await _reset()
	var hud: Node = _world.get("_hud")
	_gs.skill_tree.unspent_skill_points = 300
	hud.call("toggle_skill_tree")
	var panel: Control = hud.get("skill_tree_panel")
	for t: Variant in _db.get_all_trees():
		panel.set("_selected_tree_id", t.id)
		for n: Variant in t.nodes:
			for k: int in range(3):
				_gs.invest_skill_point(n.id)
		panel.call("refresh")
		var tabs: HBoxContainer = panel.get("_tabs_row") as HBoxContainer
		_ok(tabs.get_child_count() == _db.get_all_trees().size(), "las pestañas de habilidades se reconstruyen sin duplicados")
		var tallest: float = 0.0
		for n: Variant in t.nodes:
			panel.call("_select", n.id)
			await _tree.process_frame
			await _tree.process_frame
			tallest = maxf(tallest, panel.size.y)
			var desc: Label = panel.get("_detail_desc")
			_ok(desc.get_line_count() == desc.get_visible_line_count(), "la descripción de %s se lee entera" % n.id)
		_ok(tallest <= 273.0, "el panel de %s cabe (%.0f px)" % [t.id, tallest])
		var cells: Array = (panel.get("_node_widgets") as Dictionary).values()
		var clash: int = 0
		for a: Control in cells:
			for b: Control in cells:
				clash += 1 if a != b and Rect2(a.position, a.size).grow(5.0).intersects(Rect2(b.position, b.size)) else 0
		_ok(cells.size() == TREE_SIZES[t.id] and clash == 0, "los nodos de %s no se pisan" % t.id)
	# Arrastrar del árbol a una ranura, reordenar y quitar.
	var cell := Control.new()
	var root: Control = panel
	root.add_child(cell)
	var data: Variant = panel.call("_drag_payload", "mage_mind", -1, cell)
	_ok(data == null, "una pasiva no se arrastra")
	panel.call("_drop_on_slot", Vector2.ZERO, {"skill": "mage_meteor", "from_slot": -1}, 4)
	_ok(_gs.skill_tree.get_equipped_skill_id(4) == "mage_meteor", "soltar en una ranura equipa")
	var other: String = _gs.skill_tree.get_equipped_skill_id(1)
	panel.call("_drop_on_slot", Vector2.ZERO, {"skill": "mage_meteor", "from_slot": 4}, 1)
	_ok(_gs.skill_tree.get_equipped_skill_id(1) == "mage_meteor" and _gs.skill_tree.get_equipped_skill_id(4) == other, "arrastrar entre ranuras reordena")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	panel.call("_on_slot_input", click, 1)
	_ok(_gs.skill_tree.get_equipped_skill_id(1) == "", "clic derecho quita")
	panel.call("_select", "orc_leap")
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = Vector2(5.0, 5.0)
	panel.call("_on_slot_input", up, 1)
	_ok(_gs.skill_tree.get_equipped_skill_id(1) == "orc_leap", "clic en la ranura coloca la elegida")
	panel.call("_drop_on_graph", Vector2.ZERO, {"skill": "orc_leap", "from_slot": 1})
	_ok(_gs.skill_tree.get_equipped_skill_id(1) == "", "soltar sobre el árbol quita")
	cell.queue_free()
	# Arrastre con el ratón de verdad: del nodo a la barra y entre ranuras.
	panel.set("_selected_tree_id", "mage")
	panel.call("refresh")
	await _tree.process_frame
	await _tree.process_frame
	var slots: Array = panel.get("_slot_cells")
	_gs.equip_active_skill("", 3)
	_gs.equip_active_skill("", 2)
	await _tree.process_frame
	await _tree.process_frame
	await _mouse_drag((panel.get("_node_widgets") as Dictionary)["mage_blizzard"], slots[3])
	_ok(_gs.skill_tree.get_equipped_skill_id(3) == "mage_blizzard", "arrastrar un nodo a la barra lo equipa")
	await _mouse_drag(slots[3], slots[2])
	_ok(_gs.skill_tree.get_equipped_skill_id(2) == "mage_blizzard" and _gs.skill_tree.get_equipped_skill_id(3) == "", "arrastrar una ranura la mueve")
	await _mouse_drag(slots[2], panel.get("_graph_canvas"))
	_ok(_gs.skill_tree.get_equipped_skill_id(2) == "", "arrastrar fuera de la barra la quita")
	hud.call("toggle_skill_tree")
	await _steps(2)
