extends RefCounted

# Personajes: ida y vuelta completa, archivos dañados y mundo respetado al recargar.
const DIR: String = "user://test_characters"

var _check: Callable
var _gs: Node
var _sm: Node


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_gs = tree.root.get_node("GameState")
	_sm = tree.root.get_node("SaveManager")
	var old_dir: String = _sm.save_dir
	_sm.save_dir = DIR
	_wipe()
	_rules()
	_round_trip()
	_new_characters()
	_damaged_files()
	_tolerance()
	await _world(tree)
	await _autosave(tree)
	await _screens(tree)
	_wipe()
	_sm.release_current()
	_sm.save_dir = old_dir
	_gs.appearance = HeroArt.default_appearance()
	_gs.start_new_run(777)


func _wipe() -> void:
	if DirAccess.dir_exists_absolute(DIR):
		for f: String in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR.path_join(f))


# Todo lo guardable, en texto y con las claves ordenadas, para comparar partidas enteras
func _print() -> String:
	return JSON.stringify(_rounded(_gs.to_dict()), "", true)


# El último bit de un float puede variar al pasar por JSON
func _rounded(v: Variant) -> Variant:
	if v is float:
		return snappedf(v, 1e-9)
	if v is Array:
		return (v as Array).map(_rounded)
	if v is Dictionary:
		var out: Dictionary = {}
		for k: Variant in v:
			out[k] = _rounded(v[k])
		return out
	return v


func _rules() -> void:
	_sm.release_current()
	_check.call(not _sm.save_current(), "Guardado: sin personaje activo no se escribe")
	_check.call(_sm.list_characters().is_empty(), "Guardado: lista vacía sin carpeta")
	for bad: String in ["", " ", "a", "   b  ", "../evil", "nombre larguisimo de verdad", "<b>", "-x"]:
		_check.call(_sm.name_problem(bad) != "", "Nombre rechazado: '%s'" % bad)
	for good: String in ["Glorp", "Ñandú", "Ana María", "O'Brian", "X-23", "  Bibb  "]:
		_check.call(_sm.name_problem(good) == "", "Nombre aceptado: '%s'" % good)
	_check.call(_sm.create_character("a", {}) == "", "No se crea con nombre inválido")
	_check.call(_sm.create_character("Ana", {}, "no_existe") == "", "No se crea con arma ajena a la lista")
	_check.call(_sm.clean_story("á".repeat(605)).length() == SaveManager.STORY_MAX, "Historia: recorte al máximo")
	_check.call(_sm.clean_story("A\r\nB\rC\u0001") == "A\nB\nC", "Historia: saltos normalizados y controles fuera")
	_check.call(_sm.clean_story(42) == "", "Historia: tipo inválido queda vacío")
	for id: String in ["", "../x", "a/b", "a.b", "C:x"]:
		_check.call(not _sm.load_character(id) and not _sm.delete_character(id), "Id inseguro rechazado: '%s'" % id)


func _round_trip() -> void:
	var look: Dictionary = HeroArt.default_appearance()
	look[HeroArt.get_option_ids()[0]] = 2
	var story: String = "Ñandú dijo: \"¡sí!\"\r\nPrimera línea.\nSegunda línea."
	var id: String = _sm.create_character("Ñandú Real", look, "iron_blade_1h", story)
	_check.call(id != "" and _sm.current_id == id, "Se crea y queda activo")
	_gs.gain_xp(5000)
	_gs.spend_attribute_point("strength")
	_gs.spend_attribute_point("dark_magic")
	_gs.skill_tree.unspent_skill_points = 30
	var actives: int = 0
	for n: SkillNodeDefinition in SkillTreeDatabase.get_active_nodes():
		if actives < 6 and bool(_gs.skill_tree.can_invest(n.id)["ok"]):
			_gs.invest_skill_point(n.id)
			actives += 1
	_gs.equip_active_skill(_gs.skill_tree.get_equipped_skill_id(0), 5)
	_gs.add_shards(500)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in range(20):
		_gs.add_item_to_inventory(LootGenerator.generate_item(1 + i, i % 4, rng, {}))
	_gs.equipment.wearer_level = 9999 # aquí se prueba el guardado, no el nivel requerido
	# Equipa todo lo que quepa y acaba con un arma de dos manos
	for i: int in range(40):
		var it: ItemInstance = _gs.inventory.get_item(i)
		if it != null and it.is_equippable():
			_gs.equip_from_inventory(i)
	var great: ItemInstance = LootGenerator.create_instance("war_axe_orc_2h", GameEnums.ItemRarity.RARE, 9, 1)
	var free_at: int = _gs.inventory.find_free_slot()
	_gs.inventory.set_item(free_at, great)
	_gs.equip_from_inventory(free_at)
	_check.call(_gs.equipment.is_offhand_blocked_by_two_hand(), "Prueba con arma a dos manos equipada")
	_gs.merchant.get_offers()
	_gs.merchant.buy(0)
	for i: int in range(2, 8):
		if bool(_gs.merchant.buy(i)["ok"]):
			break
	_gs.discover_zone("ashen_foundry")
	_gs.defeated_bosses["overworld"] = true
	_gs.opened_chests["overworld:3,4"] = true
	_gs.current_zone_id = "ashen_foundry"
	_gs.play_time = 3725.5
	_bus_died()
	_gs.full_heal()
	_check.call(_gs.deaths == 1, "Cuenta las muertes")

	var before: String = _print()
	var stats: String = str(_gs.computed_stats.max_hp) + "/" + str(_gs.computed_stats.max_mana)
	_gs.current_hp = 1.0
	_check.call(_sm.save_current(), "Guarda")
	_sm.release_current()
	_gs.start_new_run(99)
	_check.call(_print() != before, "La partida nueva es distinta")
	_check.call(_sm.load_character(id), "Carga")
	_check.call(_gs.current_zone_id == "hub", "Cargar empieza en el lobby")
	_check.call(is_equal_approx(_gs.current_hp, _gs.computed_stats.max_hp), "Cargar deja la vida llena")
	_check.call(stats == str(_gs.computed_stats.max_hp) + "/" + str(_gs.computed_stats.max_mana), "Mismas estadísticas al cargar")
	_check.call(typeof(_gs.level) == TYPE_INT and _gs.character_name == "Ñandú Real", "Nombre y tipos")
	_check.call(_gs.origin_story == "Ñandú dijo: \"¡sí!\"\nPrimera línea.\nSegunda línea.", "Historia: ida y vuelta con acentos, comillas y líneas")
	_gs.current_zone_id = "ashen_foundry"
	var after: String = _print()
	if after != before:
		for i: int in range(mini(after.length(), before.length())):
			if after[i] != before[i]:
				printerr("antes: %s\ndespués: %s" % [before.substr(maxi(0, i - 80), 160), after.substr(maxi(0, i - 80), 160)])
				break
	_check.call(after == before, "Ida y vuelta idéntica de todo el progreso")
	_check.call(not _gs.merchant.refresh_if_needed(), "Recargar no renueva la tienda")

	var info: Dictionary = _sm.list_characters()[0]
	_check.call(info["name"] == "Ñandú Real" and info["level"] == _gs.level and info["bosses"] == 1 and info["zone"] == "ashen_foundry" and info["origin_story"] == _gs.origin_story, "Resumen de la tarjeta incluye historia")
	_gs.start_new_run(100)
	_check.call(_gs.origin_story == "", "Partida nueva limpia la historia")
	var old_doc: Dictionary = _sm._read(_sm._path(id))
	var old_game: Dictionary = old_doc["game"]
	old_game.erase("origin_story")
	old_doc["game"] = old_game
	var old_file: FileAccess = FileAccess.open(_sm._path(id), FileAccess.WRITE)
	old_file.store_string(JSON.stringify(old_doc))
	old_file.close()
	_check.call(_sm.load_character(id) and _gs.origin_story == "", "Historia: carga una partida antigua sin el campo")
	_gs.load_dict({"origin_story": 42})
	_check.call(_gs.origin_story == "", "Historia: un tipo inválido al cargar queda vacío")
	_check.call(_sm.format_time(3725.0) == "1 h 02 min" and _sm.format_time(125.0) == "2 min", "Formato del tiempo")


func _new_characters() -> void:
	for w: String in _sm.START_WEAPONS:
		var id: String = _sm.create_character("Con", {}, w)
		_check.call(id != "" and _gs.equipment.get_item(GameEnums.EquipSlot.MAIN_HAND).base_data.id == w, "Arma inicial %s" % w)
		_check.call(not (_gs.equipment.is_offhand_blocked_by_two_hand() and _gs.equipment.get_item(GameEnums.EquipSlot.OFF_HAND) != null), "%s: sin escudo si es a dos manos" % w)
	_check.call(_sm.list_characters().size() == 1 + _sm.START_WEAPONS.size(), "Nombres repetidos no se pisan")
	var id2: String = _sm.current_id
	_sm.save_current()
	_check.call(_sm.delete_character(id2) and _sm.current_id == "" and not _sm.load_character(id2), "Borrar elimina archivo y copia")


func _damaged_files() -> void:
	_wipe()
	var a: String = _sm.create_character("Aaa", {})
	_gs.add_shards(100)
	_sm.save_current()
	var b: String = _sm.create_character("Bbb", {})
	_sm.release_current()
	var fa: FileAccess = FileAccess.open(DIR.path_join(a + ".json"), FileAccess.WRITE)
	fa.store_string("{\"version\": 1, \"ga")
	fa.close()
	var fc: FileAccess = FileAccess.open(DIR.path_join("pj_roto_1.json"), FileAccess.WRITE)
	fc.store_string("basura")
	fc.close()
	var names: Dictionary = {}
	for c: Dictionary in _sm.list_characters():
		names[c["id"]] = c["corrupt"]
	_check.call(names.size() == 3 and names[a] == false and names[b] == false and names["pj_roto_1"] == true, "Un archivo dañado no esconde a los demás")
	_check.call(not _sm.load_character("pj_roto_1"), "El dañado no se carga")
	_check.call(FileAccess.get_file_as_string(DIR.path_join("pj_roto_1.json")) == "basura", "El dañado no se toca")
	_check.call(_sm.load_character(a) and _gs.shards == 25, "Se recupera de la copia .bak")
	_check.call(_sm.save_current(), "Se puede volver a guardar tras recuperar")
	var kept: bool = false
	for f: String in DirAccess.get_files_at(DIR):
		kept = kept or f.begins_with(a + ".json.danado")
	_check.call(kept and not _sm._read(DIR.path_join(a + ".json.bak")).is_empty(), "La copia buena no se pisa con la dañada")
	DirAccess.remove_absolute(DIR.path_join(a + ".json"))
	_check.call(_sm.load_character(a), "Sobrevive a un corte entre renombrados")


func _tolerance() -> void:
	_gs.load_dict({
		"level": 4.0, "skill_points": 1.0, "ranks": {"habilidad_retirada": 2.0},
		"skill_slots": ["habilidad_retirada", "", "", "", "", "", "sobra", 7.0],
		"inventory": {"0": {"id": "objeto_retirado"}, "77": {"id": "potion_hp", "qty": 2.0}, "3": "x"},
		"equipment": {"99": {"id": "iron_blade_1h"}},
		"appearance": {"skin": 9999.0, "otra": 1.0},
	})
	_check.call(_gs.skill_tree.unspent_skill_points == 3 and _gs.skill_tree.get_equipped_skill_id(0) == "", "Habilidad retirada: devuelve los puntos")
	_check.call(_gs.inventory.count_free_slots() == Inventory.CAPACITY - 2, "Objetos sin sitio válido van al inventario")
	_check.call(int(_gs.appearance["skin"]) == HeroArt.option_count("skin") - 1 and not _gs.appearance.has("otra"), "Apariencia saneada")
	_gs.load_dict({})
	_check.call(_gs.level == 1 and _gs.computed_stats.max_hp > 0.0, "Un registro vacío carga valores por defecto")


func _open_world(tree: SceneTree) -> Node:
	var w: Node = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(w)
	await tree.process_frame
	return w


func _chests(tree: SceneTree) -> Dictionary:
	var out: Dictionary = {}
	for n: Node in tree.get_nodes_in_group("interactables"):
		if n.has_meta("chest_key") and not n.is_queued_for_deletion():
			out[n.get_meta("chest_key")] = n
	return out


func _world(tree: SceneTree) -> void:
	_wipe()
	var id: String = _sm.create_character("Mundo", {})
	var w: Node = await _open_world(tree)
	w.load_zone("overworld", "default")
	await tree.process_frame
	var layout: Array = w.current_zone.chests.duplicate()
	var opened: String = ""
	var chests: Dictionary = _chests(tree)
	for key: String in chests:
		opened = key
		chests[key].activate(w.get_player())
		break
	var bosses: Array = tree.get_nodes_in_group("boss")
	_check.call(opened != "" and bosses.size() == 1, "Hay cofre y jefe en la zona")
	(bosses[0] as Node).call("take_damage", 1.0e8, 0, true)
	await tree.create_timer(1.2, true, false, true).timeout
	_check.call(_gs.defeated_bosses.has("overworld") and _gs.opened_chests.has(opened), "Cofre y jefe quedan registrados")
	_sm.save_current()
	w.free()
	_sm.release_current()
	_gs.start_new_run(1)
	await tree.process_frame

	_check.call(_sm.load_character(id), "Recarga el mundo")
	w = await _open_world(tree)
	_check.call(w.current_zone.id == "hub", "El mundo cargado abre en el lobby")
	w.load_zone("overworld", "default")
	await tree.process_frame
	_check.call(w.current_zone.chests == layout, "Misma semilla, mismos cofres")
	var again: Dictionary = _chests(tree)
	_check.call(again.has(opened) and bool(again[opened].opened), "El cofre abierto sigue abierto")
	var closed: int = 0
	for key: String in again:
		closed += 0 if bool(again[key].opened) else 1
	_check.call(closed == again.size() - 1, "Los demás cofres siguen cerrados")
	# La memoria de la expedición no se guarda en disco: el jefe vuelve, y consta que ya cayó una vez
	_check.call(tree.get_nodes_in_group("boss").size() == 1 and _gs.defeated_bosses.has("overworld"), "El jefe vuelve al cargar y queda como vencido alguna vez")
	w.free()
	await tree.process_frame


func _autosave(tree: SceneTree) -> void:
	_wipe()
	var id: String = _sm.create_character("Auto", {})
	_check.call(_sm._dirty_in < 0.0 or not _sm._read(_sm._path(id)).is_empty(), "Crear guarda al momento")
	_gs.gain_xp(400)
	_sm._process(0.5)
	_check.call(int(_sm._read(_sm._path(id))["game"]["level"]) == 1, "Los cambios se agrupan")
	_sm._process(2.0)
	_check.call(int(_sm._read(_sm._path(id))["game"]["level"]) == _gs.level, "Subir de nivel guarda solo")
	_gs.spend_attribute_point("vitality")
	_sm._process(2.0)
	_check.call(int(_sm._read(_sm._path(id))["game"]["attrs"].get("vitality", 0)) == 1, "Gastar un punto guarda solo")
	var w: Node = await _open_world(tree)
	await tree.process_frame
	w.load_zone("overworld", "default")
	_sm._process(0.01)
	_check.call(_sm._read(_sm._path(id))["game"]["zone"] == "overworld", "Cambiar de zona guarda solo")
	var t: float = _gs.play_time
	_gs.shards = 4321
	_sm._process(61.0)
	_sm._process(0.1)
	_check.call(_gs.play_time >= t + 61.0 and int(_sm._read(_sm._path(id))["game"]["shards"]) == 4321, "Autoguardado periódico y tiempo jugado")
	_gs.shards = 1234
	_sm.notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	_check.call(int(_sm._read(_sm._path(id))["game"]["shards"]) == 1234, "Cerrar la ventana guarda")
	# Caer en combate no deja un guardado con 0 PV
	var pl: Node = w.get_player()
	pl.set("_invuln_timer", 0.0)
	pl.receive_damage(1.0e7, 0)
	_sm.save_current()
	_gs.load_dict(_gs.to_dict())
	_check.call(_gs.current_hp > 0.0, "Un guardado hecho durante la caída carga con vida")
	_gs.current_hp = 0.0
	for i: int in range(200):
		if not bool(pl.get("_respawning")):
			break
		await tree.physics_frame
	_check.call(_gs.deaths == 1 and _gs.current_hp > 0.0, "Morir: resurge y se guarda sano (%d, %.1f)" % [_gs.deaths, _gs.current_hp])
	w.free()
	await tree.process_frame


func _screens(tree: SceneTree) -> void:
	_wipe()
	_sm.release_current()
	var create := CharacterCreateScreen.new()
	tree.root.add_child(create)
	create.open()
	await tree.process_frame
	_check.call(create._rows.size() == HeroArt.get_option_ids().size(), "Creación: una fila por opción de HeroArt")
	_check.call(create._weapon_btns.size() >= 4, "Creación: al menos cuatro armas")
	for r: Control in create._rows:
		r._step(-1)
		_check.call(int(create.appearance[r.id]) == r.value and r.value >= 0 and r.value < HeroArt.option_count(r.id), "Creación: opción %s" % r.id)
	var made: Array[String] = []
	create.created.connect(func(id: String) -> void: made.append(id))
	create._name_edit.text = "!"
	create._submit()
	_check.call(made.is_empty() and create._name_error.text != "", "Creación: nombre inválido avisa y no crea")
	create._name_edit.text = "Prueba Uno"
	create._set_weapon("void_dagger_1h")
	create._submit()
	_check.call(made.size() == 1 and _gs.appearance == create.appearance, "Creación: crea con el aspecto elegido")
	create.free()
	_sm.release_current()

	var select := CharacterSelectScreen.new()
	tree.root.add_child(select)
	select.open()
	_check.call(select.cards.size() == 1 and select.selected_id == made[0] and not select._play_btn.disabled, "Selección: tarjeta lista para jugar")
	select._ask_delete()
	_check.call(select._confirm_yes.disabled and select.handle_back() and _sm.list_characters().size() == 1, "Selección: borrar pide confirmación y Esc la cancela")
	select._ask_delete()
	select._delete_selected()
	_check.call(_sm.list_characters().is_empty() and select._play_btn.disabled, "Selección: borra tras confirmar")
	select.free()

	_sm.create_character("Última", {})
	TitleScreen.intro_seen = true # sin presentación
	var title: Control = (load("res://src/ui/title_screen.tscn") as PackedScene).instantiate() as Control
	tree.root.add_child(title)
	_check.call(_sm.current_id == "", "Título: suelta el personaje activo")
	var texts: Array[String] = []
	for b: Node in title._menu.find_children("*", "Button", true, false):
		texts.append((b as Button).text)
	_check.call(texts == ["Continuar", "Jugar", "Ajustes", "Controles", "Salir"], "Título: Continuar aparece si hay personajes")
	title.show_select()
	title.show_create()
	title.show_select()
	title.show_menu()
	for i: int in range(600):
		if title._swap == null or not title._swap.is_running():
			break
		await tree.process_frame
	_check.call(title._menu.visible and not title.select_screen.visible and not title.create_screen.visible, "Título: navegar deprisa no mezcla pantallas")
	title.free()
	await tree.process_frame


func _bus_died() -> void:
	(Engine.get_main_loop() as SceneTree).root.get_node("EventBus").emit_signal("player_died")
