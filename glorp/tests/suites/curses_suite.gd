extends "res://tests/suites/skills_suite.gd"
## Maldiciones del Brujo: qué hace cada una, cuánto dura, sus topes, qué resiste un jefe, cómo se
## acumulan, que no dejan restos, y que ni la red ni un personaje guardado las rompen.

const INDIRECT: int = PlayerPassives.SRC_INDIRECT
const NEW_NODES: Array[String] = ["warlock_eye", "warlock_seam", "warlock_tithe"]


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, "Maldiciones: " + msg)


func _sections() -> void:
	_test_nodes()
	_test_remote_data()
	_test_saved_warlock()
	await _test_entropy()
	await _test_seam()
	await _test_eye()
	await _test_tithe()
	await _test_agony()
	await _test_misery()
	await _test_boss()
	await _test_cleanup()


func _near(a: float, b: float, slack: float = 0.01) -> bool:
	return absf(a - b) <= slack


func _boss() -> Node2D:
	var boss: Node2D = (load("res://src/entities/boss.tscn") as PackedScene).instantiate() as Node2D
	_player.get_parent().add_child(boss)
	boss.global_position = _base + Vector2(50.0, 0.0)
	boss.setup(3, "boss_archon")
	boss.set_physics_process(false)
	boss.hp = boss.max_hp
	return boss


# --- Datos ----------------------------------------------------------------------

func _test_nodes() -> void:
	for id: String in NEW_NODES:
		var n: SkillNodeDefinition = SkillTreeDatabase.get_node(id)
		_ok(n != null and n.tree_id == "warlock" and n.max_rank == 3, "%s está en el árbol del Brujo" % id)
		_ok(n.mastery_text != "" and SkillIconArt.has_icon(n.icon_id), "%s tiene maestría e icono" % id)
		_ok(n.description.contains("/"), "%s da sus cifras por rango" % id)
		if n.is_active:
			_ok(ArcaneInk.GLYPHS.has(id) and SkillTuning.ACTIVES.has(id), "%s tiene runa y números en la tabla" % id)
	# Los textos dicen lo mismo que el código
	var said: Dictionary = {"warlock_entropy": CurseBook.ENTROPY, "warlock_seam": CurseBook.SEAM, "warlock_eye": CurseBook.EYE, "warlock_misery": CurseBook.MISERY}
	for id: String in said:
		var p: Array = (said[id] as Array).map(func(v: float) -> String: return str(roundi(v * 100.0)))
		_ok(SkillTreeDatabase.get_node(id).description.contains("/".join(p) + "%"), "%s describe %s%%" % [id, "/".join(p)])
	_ok(SkillTreeDatabase.get_node("warlock_tithe").description.contains("0.6/0.8/1%"), "Diezmo describe su cura")
	var marks: Dictionary = {}
	for id: String in CurseBook.MARKS:
		var tex: Texture2D = ArcaneInk.stamp_texture(CurseBook.MARKS[id])
		_ok(tex.get_width() <= 9 and tex.get_height() <= 10, "la marca de %s es pequeña" % id)
		marks[hash(tex.get_image().get_data())] = true
	_ok(marks.size() == 5, "cinco marcas distintas")
	for id: String in CurseBook.TABLE:
		_ok(int(CurseBook.TABLE[id]["foes"]) <= 10 and float(CurseBook.TABLE[id]["time"]) <= 14.0, "%s tiene topes" % id)
	for sfx: String in ["curse_seam", "curse_tithe"]:
		_ok(SoundManager.has_sfx(sfx), "suena %s" % sfx)


func _test_remote_data() -> void:
	var st := StatusEffects.new(Node2D.new())
	var owner: Node2D = st._owner
	for bad: Array in [[], ["seam"], ["seam", 0.1], ["veneno", 0.1, 5.0], ["agony", 0.1, 5.0], [1, 0.1, 5.0], ["seam", NAN, 5.0], ["seam", 0.1, INF], ["seam", "x", 5.0], ["seam", 0.1, 5.0, 1.0], ["seam", 0.1, 0.0], ["seam", 0.1, -3.0], ["seam", 0.1, null]]:
		_ok(not StatusEffects.apply_remote(st, "curse", bad) and st.curses.is_empty(), "se descarta %s" % [bad])
	_ok(StatusEffects.apply_remote(st, "curse", ["seam", 99.0, 9999.0]), "una correcta entra")
	_ok(_near(st.curse_power("seam"), 0.10) and _near(st.curse_time("seam"), 14.0), "con la fuerza y el tiempo recortados (%.2f, %.0f s)" % [st.curse_power("seam"), st.curse_time("seam")])
	StatusEffects.apply_remote(st, "curse", ["entropy", -5.0, 3.0])
	_ok(st.curse_power("entropy") == 0.0 and st.hit_mult() <= 1.0, "una fuerza negativa no refuerza a nadie")
	st.clear()
	for bad: Array in [["seam"], [3, 1.0, 1.0], ["seam", INF, 1.0], ["otra", 0.1, 1.0]]:
		st.curse_from_host(bad)
	_ok(st.curses.is_empty(), "lo raro del anfitrión también se descarta")
	st.curse_from_host(["eye", 0.14, 4.0])
	_ok(st.has_curse("eye"), "el aviso del anfitrión la pone")
	st.curse_from_host(["eye", 0.0, 0.0])
	_ok(not st.has_curse("eye"), "y con cero segundos la quita")
	owner.free()


## Un Brujo de antes: mismos rangos, mismos huecos y ni un punto de menos.
func _test_saved_warlock() -> void:
	_gs.start_new_run(4242)
	var old: Dictionary = {"warlock_lance": 3, "warlock_entropy": 3, "warlock_agony": 3, "warlock_debt": 1, "warlock_pact": 3, "warlock_harvest": 2, "warlock_misery": 3, "warlock_tentacle": 1, "warlock_avatar": 2}
	for id: String in old:
		_gs.skill_tree.ranks[id] = old[id]
	for i: int in range(3):
		_gs.skill_tree.equipped_active_slots[i] = ["warlock_entropy", "warlock_agony", "warlock_avatar"][i]
	var spent: int = _gs.skill_tree.get_total_points_spent()
	var text: String = JSON.stringify(_gs.to_dict())
	_gs.start_new_run(1)
	_gs.load_dict(JSON.parse_string(text))
	var same: bool = old.keys().all(func(id: String) -> bool: return _gs.get_skill_rank(id) == old[id])
	_ok(same and _gs.skill_tree.get_total_points_spent() == spent, "un Brujo guardado conserva sus %d puntos" % spent)
	_ok(_gs.skill_tree.get_equipped_skill_id(0) == "warlock_entropy" and _gs.skill_tree.get_equipped_skill_id(2) == "warlock_avatar", "y sus teclas")
	_gs.skill_tree.unspent_skill_points = 9
	for id: String in ["warlock_seam", "warlock_eye"]:
		_ok(bool(_gs.invest_skill_point(id)["ok"]), "puede aprender %s" % id)
	_ok(_gs.skill_tree.get_equipped_slot_for("warlock_seam") >= 0, "la activa nueva se pone en una tecla libre")
	text = JSON.stringify(_gs.to_dict())
	_gs.start_new_run(1)
	_gs.load_dict(JSON.parse_string(text))
	_ok(_gs.get_skill_rank("warlock_seam") == 1 and _gs.get_skill_rank("warlock_eye") == 1 and _gs.skill_tree.get_equipped_slot_for("warlock_seam") >= 0, "lo nuevo también se guarda")
	_gs.start_new_run(4242)


# --- Una a una ------------------------------------------------------------------

func _test_entropy() -> void:
	for r: int in [1, 2, 3]:
		await _reset({"warlock_entropy": r})
		var e: Node2D = _dummy(Vector2(40.0, 0.0))
		e.attack_damage = 100.0
		_cast("warlock_entropy")
		_ok(e.status.has_curse("entropy") and _lost(e) > 0.0, "Entropía maldice y daña (rango %d)" % r)
		_ok(_near(e.attack_damage, 100.0 * (1.0 - CurseBook.ENTROPY[r - 1])), "Entropía debilita el golpe a %.0f (rango %d)" % [e.attack_damage, r])
		_cast("warlock_entropy")
		_ok(_near(e.attack_damage, 100.0 * (1.0 - CurseBook.ENTROPY[r - 1])), "repetirla no la suma (rango %d)" % r)
		await _secs(7.5)
		_ok(e.status.has_curse("entropy"), "a los 7.5s sigue")
		await _secs(0.7)
		_ok(not e.status.has_curse("entropy") and _near(e.attack_damage, 100.0), "a los 8s se va y vuelve a pegar entero")
	await _reset({"warlock_entropy": 1})
	var foes: Array[Node2D] = []
	for i: int in range(14):
		foes.append(_dummy(Vector2.from_angle(TAU * float(i) / 14.0) * (20.0 + 3.0 * float(i))))
	_cast("warlock_entropy")
	_ok(_cursed(foes, "entropy") == CurseBook.ENTROPY_FOES and foes[0].status.has_curse("entropy") and not foes[13].status.has_curse("entropy"), "cada lanzamiento alcanza a los 8 más cercanos")
	for e: Node2D in foes:
		e.status.apply_curse("entropy", 0.14, 8.0)
	_ok(_cursed(foes, "entropy") == int(CurseBook.TABLE["entropy"]["foes"]), "y nunca hay más de 10 a la vez")
	_ok(foes[0].status.apply_curse("entropy", 0.22, 8.0) and _near(foes[0].status.curse_power("entropy"), 0.22), "con el cupo lleno se puede renovar")


func _cursed(foes: Array[Node2D], id: String) -> int:
	return foes.filter(func(e: Node2D) -> bool: return e.status.has_curse(id)).size()


func _test_seam() -> void:
	for r: int in [1, 2, 3]:
		await _reset({"warlock_seam": r})
		_ok(not _cast("warlock_seam"), "Costura sin objetivo no se lanza")
		var foes: Array[Node2D] = []
		for i: int in range(6):
			foes.append(_dummy(Vector2(60.0 + 5.0 * float(i), 0.0)))
		_ok(_cast("warlock_seam") and _cursed(foes, "seam") == 4, "Costura alcanza a 4 (rango %d)" % r)
		_ok(_lost(foes[0]) == 0.0, "y no hace daño por sí sola")
		foes[0].take_damage(100.0, PHYS)
		foes[1].take_damage(100.0, PHYS, false, INDIRECT)
		var want: float = 100.0 * (1.0 + CurseBook.SEAM[r - 1])
		_ok(_near(_lost(foes[0]), want, 0.1) and _near(_lost(foes[1]), want, 0.1), "el descosido recibe %.0f de cada 100 (rango %d)" % [_lost(foes[0]), r])
		_ok(_near(foes[0].status.curse_time("seam"), 8.0, 0.05), "dura 8s sin más maldiciones")
	# Quien no es Brujo también lo aprovecha: así entran los golpes de un aliado
	await _reset()
	var e: Node2D = _dummy(Vector2(50.0, 0.0))
	e.status.apply_curse("seam", 0.10, 8.0)
	e.take_damage(100.0, PHYS)
	_ok(_near(_lost(e), 110.0, 0.1), "un aliado sin un punto en el Brujo pega 110 (%.0f)" % _lost(e))
	await _reset({"warlock_seam": 3})
	e = _dummy(Vector2(60.0, 0.0))
	e.status.apply_curse("entropy", 0.14, 8.0)
	e.status.apply_curse("tithe", 0.006, 8.0)
	_cast("warlock_seam")
	_ok(_near(e.status.curse_time("seam"), 11.0, 0.05), "dominada dura 1.5s más por maldición (%.1f)" % e.status.curse_time("seam"))


func _test_eye() -> void:
	for r: int in [1, 2, 3]:
		await _reset({"warlock_eye": r})
		var e: Node2D = _dummy(Vector2(40.0, 0.0))
		var beside: Node2D = _dummy(Vector2(75.0, 0.0))
		e.take_damage(5.0, PHYS, false, INDIRECT)
		_ok(not e.status.has_curse("eye"), "el daño indirecto no echa mal de ojo")
		e.take_damage(5.0, PHYS)
		_ok(e.status.has_curse("eye") and _near(e.status.time_scale(), 1.0 - CurseBook.EYE[r - 1]), "Mal de Ojo frena (rango %d)" % r)
		_ok(beside.status.has_curse("eye") == (r == 3), "solo dominado mira al de al lado (rango %d)" % r)
		_ok(_near(e.status.curse_time("eye"), 4.0, 0.05), "dura 4s")
		# Cuántos golpes fallan, decididos uno a uno
		var missed: int = 0
		for i: int in range(3000):
			e.status.curses["eye"]["time"] = 4.0
			e.status._fumble_wait = 0.0
			e.status._tick_curses(0.01)
			missed += 1 if e.status.hit_mult() == 0.0 else 0
		_ok(_near(float(missed) / 3000.0, CurseBook.EYE[r - 1], 0.03), "falla un %.0f%% (rango %d)" % [float(missed) / 30.0, r])
	await _reset({"warlock_eye": 1})
	var biter: Node2D = _dummy(Vector2(16.0, 0.0))
	biter.set_physics_process(false)
	biter.attack_damage = 50.0
	biter.status.apply_curse("eye", 0.10, 4.0)
	biter.status._fumbling = true
	_player.receive_damage(biter.attack_damage, PHYS)
	_ok(_gs.current_hp == _gs.computed_stats.max_hp and _player._invuln_timer == 0.0, "un golpe fallado no quita vida ni regala invulnerabilidad")
	biter.status._fumbling = false
	_player.receive_damage(biter.attack_damage, PHYS)
	_ok(_gs.current_hp < _gs.computed_stats.max_hp, "el siguiente sí duele")
	# El que falla no se queda mudo cuando se le pasa
	biter.status._fumbling = true
	biter.status.curses.erase("eye")
	biter.status._tick_curses(0.01)
	_ok(biter.status.hit_mult() == 1.0, "sin mal de ojo no falla nadie")
	await _reset({"warlock_eye": 1})
	var many: Array[Node2D] = []
	for i: int in range(9):
		many.append(_dummy(Vector2(30.0 + 6.0 * float(i), 0.0)))
		many[i].take_damage(5.0, PHYS)
	_ok(_cursed(many, "eye") == 6, "como mucho 6 a la vez (%d)" % _cursed(many, "eye"))
	# No es frío: no regala el daño de Escarcha Quebradiza
	await _reset({"mage_brittle": 3})
	var e2: Node2D = _dummy(Vector2(40.0, 0.0))
	e2.status.apply_curse("eye", 0.18, 4.0)
	e2.take_damage(100.0, PHYS)
	_ok(_near(_lost(e2), 100.0, 0.1), "no cuenta como frío para Escarcha")
	e2.status.apply_slow(0.5, 2.0)
	_ok(_near(e2.status.time_scale(), 0.5), "ni se suma a otra ralentización")


func _test_tithe() -> void:
	for r: int in [1, 2, 3]:
		await _reset({"warlock_tithe": r})
		var e: Node2D = _dummy(Vector2(60.0, 0.0))
		_ok(_cast("warlock_tithe") and e.status.has_curse("tithe"), "Diezmo maldice (rango %d)" % r)
		_gs.current_hp = 10.0
		_gs.current_mana = 10.0
		e.take_damage(5.0, PHYS)
		var got: float = (_gs.current_hp - 10.0) / _gs.computed_stats.max_hp
		_ok(_near(got, CurseBook.TITHE[r - 1], 0.0003), "golpearlo cura un %.2f%% (rango %d)" % [got * 100.0, r])
		_ok((_gs.current_mana > 10.5) == (r == 3), "solo dominado da maná (rango %d)" % r)
		var hp: float = _gs.current_hp
		e.take_damage(5.0, PHYS)
		_ok(_gs.current_hp == hp, "no cobra dos veces en medio segundo")
		await _secs(0.55)
		hp = _gs.current_hp
		e.take_damage(5.0, PHYS, false, INDIRECT)
		_ok(_gs.current_hp == hp, "lo indirecto no cobra")
		e.take_damage(5.0, PHYS)
		_ok(_gs.current_hp > hp, "pasado ese tiempo, sí")
	await _reset()
	var foe: Node2D = _dummy(Vector2(40.0, 0.0))
	foe.status.apply_curse("tithe", 0.01, 10.0)
	_gs.current_hp = 10.0
	foe.take_damage(5.0, PHYS)
	_ok(_gs.current_hp > 10.0, "también cura a un aliado que no es Brujo")
	var from: float = _gs.current_hp
	_player.passives.heal_room = 0.0
	_player.passives.tithe_cd = 0.0
	foe.take_damage(5.0, PHYS)
	_ok(_gs.current_hp == from, "y respeta el tope de curación")
	for i: int in range(5):
		_dummy(Vector2(60.0, 10.0 * float(i))).status.apply_curse("tithe", 0.01, 10.0)
	var n: int = _tree.get_nodes_in_group("enemies").filter(func(e: Node) -> bool: return e.status.has_curse("tithe")).size()
	_ok(n == 3, "como mucho 3 diezmados (%d)" % n)


func _test_agony() -> void:
	await _reset({"warlock_agony": 1})
	var victim: Node2D = _dummy(Vector2(60.0, 0.0))
	var others: Array[Node2D] = [_dummy(Vector2(80.0, 20.0)), _dummy(Vector2(80.0, -20.0)), _dummy(Vector2(100.0, 0.0))]
	_cast("warlock_agony")
	victim.status.apply_curse("entropy", 0.18, 6.0)
	victim.status.apply_curse("seam", 0.08, 5.0)
	victim.status.apply_curse("debt", 0.0, 5.0)
	victim.take_damage(1e6, PHYS)
	await _steps(2)
	var heirs: Array = others.filter(func(e: Node2D) -> bool: return e.status.has_dot("agony"))
	_ok(heirs.size() == 2, "el Estigma contagia a 2 (%d)" % heirs.size())
	_ok(heirs.all(func(e: Node2D) -> bool: return e.status.has_curse("entropy") and e.status.has_curse("seam") and e.status.curse_time("entropy") < 6.1), "y arrastra las otras maldiciones con el tiempo que les quedaba")
	_ok(heirs.all(func(e: Node2D) -> bool: return not e.status.has_curse("debt")), "la deuda no se hereda por contagio")


func _test_misery() -> void:
	for r: int in [1, 2, 3]:
		await _reset({"warlock_misery": r})
		var e: Node2D = _dummy(Vector2(50.0, 0.0))
		for id: String in ["entropy", "eye", "tithe", "debt"]:
			e.status.apply_curse(id, 0.0, 8.0)
		e.status.apply_dot("agony", 0.0, 8.0, PHYS)
		e.take_damage(100.0, PHYS)
		_ok(_near(_lost(e), 100.0 + 500.0 * CurseBook.MISERY[r - 1], 0.2), "Miseria cuenta las cinco (rango %d: %.0f)" % [r, _lost(e)])
		var before: float = _lost(e)
		for id: String in ["poison", "burn", "bleed"]:
			e.status.apply_dot(id, 0.0, 8.0, PHYS)
		e.take_damage(100.0, PHYS)
		_ok(e.status.ills() == 6 and _near(_lost(e) - before, 100.0 + 600.0 * CurseBook.MISERY[r - 1], 0.2), "y para en seis (rango %d)" % r)
		_ok((e.status.curse_time("entropy") > 8.5) == (r == 3), "solo dominada alarga las maldiciones (rango %d)" % r)
		for i: int in range(20):
			e.take_damage(1.0, PHYS)
		_ok(e.status.curse_time("entropy") <= 12.0 and e.status.curse_time("debt") <= 8.0, "con tope de 12s, y el Pagaré vence cuando debe")
		before = _lost(e)
		e.status.apply_curse("seam", 9.0, 8.0)
		e.take_damage(100.0, PHYS)
		var most: float = _lost(e) - before
		_ok(most <= 100.0 * (1.0 + CurseBook.MAX_OPEN) + 0.2, "con todo encima, tope de +30%% (rango %d: %.0f)" % [r, most])


func _test_boss() -> void:
	await _reset({"warlock_seam": 3, "warlock_eye": 3, "warlock_entropy": 3})
	var boss: Node2D = _boss()
	var raw: float = boss._brain.hit(1.0)
	boss.status.apply_curse("entropy", 0.22, 8.0)
	_ok(_near(boss._brain.hit(1.0) / raw, 0.89, 0.001), "al jefe Entropía le quita la mitad: pega al %.0f%%" % (boss._brain.hit(1.0) / raw * 100.0))
	boss.take_damage(100.0, PHYS, false, INDIRECT)
	var plain: float = _lost(boss)
	boss.status.apply_curse("seam", 0.10, 8.0)
	boss.take_damage(100.0, PHYS, false, INDIRECT)
	_ok(_near((_lost(boss) - plain) / plain, 1.05, 0.001), "Costura le abre un 5%%")
	boss.status.apply_curse("eye", 0.18, 4.0)
	_ok(_near(boss.status.time_scale(), 0.91), "Mal de Ojo lo frena un 9%%")
	for i: int in range(10):
		boss.status.apply_curse("eye", 0.18, 4.0)
		boss.status.apply_slow(0.5, 4.0)
	_ok(_near(boss.status.time_scale(), 0.80), "por mucho que se insista no se encadena control (x%.2f)" % boss.status.time_scale())
	boss.status.apply_curse("tithe", 0.01, 8.0)
	_gs.current_hp = 10.0
	boss.take_damage(5.0, PHYS)
	_ok(_near((_gs.current_hp - 10.0) / _gs.computed_stats.max_hp, 0.005, 0.0003), "y su Diezmo cura la mitad")
	boss.queue_free()
	await _steps(2)


# --- Limpieza -------------------------------------------------------------------

func _test_cleanup() -> void:
	await _reset({"warlock_debt": 1, "warlock_agony": 1})
	var e: Node2D = _dummy(Vector2(60.0, 0.0))
	for id: String in ["entropy", "seam", "eye", "tithe"]:
		_ok(e.status.apply_curse(id, 0.01, 2.0), "%s entra" % id)
	_cast("warlock_debt")
	_cast("warlock_agony")
	_ok(e.status.curses.size() == 5 and e.status.has_dot("agony") and e.status.any_active(), "las seis caben a la vez")
	e.queue_redraw()
	await _secs(2.6)
	_ok(e.status.curses.keys() == ["debt"], "cada una caduca por su cuenta (%s)" % [e.status.curses.keys()])
	await _secs(4.2)
	_ok(e.status.curses.is_empty(), "y el Pagaré, a los 6s")
	e.status.apply_curse("seam", 0.1, 8.0)
	e.setup("spore_crawler", 1, false)
	_ok(not e.status.any_active(), "un enemigo reutilizado empieza limpio")
	# Reinicio de habilidades
	for id: String in ["warlock_seam", "warlock_eye", "warlock_tithe"]:
		_gs.skill_tree.ranks[id] = 2
	_gs.skill_tree.equipped_active_slots[1] = "warlock_seam"
	_gs.shards = 100000
	e.status.apply_curse("seam", 0.1, 8.0)
	e.status.apply_dot("agony", 1.0, 8.0, PHYS)
	_player.passives.fight_timer = 0.0
	_ok(not bool(_gs.can_respec_skills()["ok"]), "con un maldito despierto cerca no se puede reiniciar")
	e.process_mode = Node.PROCESS_MODE_DISABLED # dormido, lejos de la pelea
	var res: Dictionary = _gs.respec_skills()
	e.process_mode = Node.PROCESS_MODE_INHERIT
	_ok(bool(res["ok"]), "se puede reiniciar (%s)" % res["reason"])
	_ok(int(res["refunded"]) == 8 and _gs.get_skill_rank("warlock_eye") == 0 and _gs.skill_tree.get_equipped_slot_for("warlock_seam") == -1, "devuelve también los puntos nuevos (%d)" % int(res["refunded"]))
	_ok(not e.status.any_active(), "y quita lo que ya estaba maldito")
	e.take_damage(5.0, PHYS)
	_ok(not e.status.has_curse("eye"), "sin puntos no hay mal de ojo")
	# Cambio de zona
	_gs.skill_tree.ranks["warlock_seam"] = 3
	_cast("warlock_seam")
	_world.load_zone("overworld", "from_hub")
	await _steps(3)
	_ok(_tree.get_nodes_in_group("enemies").all(func(n: Node) -> bool: return n.status.curses.is_empty()) and _entity_count() == 0, "al cambiar de zona no queda nada")
