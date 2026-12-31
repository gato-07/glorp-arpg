extends RefCounted
## Pruebas de Juan y sus encargos: catálogo, cadena completa, repetibles, boss_drop, inventario lleno,
## entrega atómica, guardado tolerante, lobby alcanzable, diálogo, paneles, HUD y arte/voz.

var _tree: SceneTree
var _check: Callable
var _gs: Node


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_gs = tree.root.get_node("GameState")
	_test_catalog_and_items()
	_test_boss_drop_and_losing_item()
	_test_full_chain_and_repeatables()
	_test_atomic_turn_in_full_inventory()
	_test_save_load_tolerance()
	_test_lobby_reachability_and_script()
	_test_juan_art_and_voice()
	await _test_ground_drop_full_inventory()
	await _test_ui_dialog_panels_and_hud()
	_gs.call("start_new_run", 777)


func _test_catalog_and_items() -> void:
	var main: Array[Dictionary] = QuestCatalog.MAIN_QUESTS
	_check.call(main.size() >= 9, "Cadena principal tiene al menos 9 encargos (%d)" % main.size())
	_check.call(str(main[0]["title"]) == "Tráeme un sándwich de jamón y queso", "Primer encargo literal: sándwich de jamón y queso")
	_check.call(str(main[0]["boss_type"]) == "boss_matriarch", "El sándwich lo suelta la Matriarca Fúngica")

	var bosses_seen: Dictionary = {}
	var total_sp: int = 0
	var prev_shards: int = 0
	for q: Dictionary in main:
		bosses_seen[str(q["boss_type"])] = true
		var shards: int = int(q["shards"])
		_check.call(shards >= 30 and shards <= 140 and shards >= prev_shards, "Esquirlas en rango y crecientes: %s (%d)" % [q["id"], shards])
		prev_shards = shards
		var xp_pct: float = float(q["xp_pct"])
		_check.call(xp_pct >= 0.10 and xp_pct <= 0.15, "XP en 10-15%%: %s (%.2f)" % [q["id"], xp_pct])
		total_sp += int(q["skill_point"])

		var item_id: String = str(q["item_id"])
		var data: ItemData = ItemDatabase.get_item_data(item_id)
		_check.call(data != null, "Objeto de encargo existe: %s" % item_id)
		if data != null:
			_check.call(data.quest, "%s tiene quest = true" % item_id)
			_check.call(data.category == GameEnums.ItemCategory.MATERIAL, "%s es MATERIAL" % item_id)
			_check.call(data.max_stack == 1, "%s tiene pila de 1" % item_id)
			_check.call(data.description.length() >= 15, "%s tiene descripción" % item_id)
			_check.call(ItemArt.has_icon(data.icon_id), "%s tiene receta de icono propia" % item_id)
			var tex: Texture2D = PixelArtFactory.get_item_icon(data.icon_id)
			_check.call(tex != null and tex.get_image().get_used_rect().size.x >= 6, "%s dibuja icono visible" % item_id)
			var inst: ItemInstance = LootGenerator.create_instance(item_id)
			_check.call(inst != null and inst.is_quest() and MerchantStock.sell_price(inst) == 0, "%s no se puede vender" % item_id)

	_check.call(bosses_seen.size() == 9, "Encargos repartidos entre los 9 jefes (%d)" % bosses_seen.size())
	_check.call(total_sp <= QuestCatalog.MAX_SKILL_POINTS_IN_CHAIN, "Máximo 2 puntos de habilidad en la cadena (%d)" % total_sp)

	# Ningún objeto de encargo aparece en el botín normal ni en la tienda.
	for d: ItemData in ItemDatabase.get_equippable_pool() + ItemDatabase.get_consumable_pool():
		_check.call(not d.quest, "Objeto de encargo fuera de pools de botín: %s" % d.id)
	_gs.call("start_new_run", 4040)
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var leaked_loot: bool = false
	for tier_name: String in ["normal", "champion", "chest", "boss"]:
		for _k: int in range(25):
			for it: ItemInstance in LootGenerator.roll_enemy_drops(tier_name, 5, rng, {}, 3):
				if it.is_quest():
					leaked_loot = true
	_check.call(not leaked_loot, "Ningún objeto de encargo sale en el botín normal")
	var leaked_shop: bool = false
	for offer: MerchantStock.Offer in _gs.merchant.get_offers():
		if offer.item != null and offer.item.is_quest():
			leaked_shop = true
	_check.call(not leaked_shop, "Ningún objeto de encargo sale en la tienda")


func _test_boss_drop_and_losing_item() -> void:
	_gs.call("start_new_run", 4100)
	var ql: QuestLog = _gs.quests
	_check.call(ql.boss_drop("boss_matriarch") == "", "boss_drop sin encargo activo devuelve vacío")
	_check.call(ql.juan_marker() == "!", "Juan muestra '!' con encargo disponible")

	var acc: Dictionary = ql.accept("q_sandwich")
	_check.call(bool(acc["ok"]) and ql.active_id == "q_sandwich", "Aceptar primer encargo")
	_check.call(ql.juan_marker() == "", "Sin objeto aún, Juan no muestra marca")
	_check.call(ql.boss_drop("boss_colossus") == "", "boss_drop con jefe equivocado devuelve vacío")
	_check.call(ql.boss_drop("boss_matriarch") == "quest_sandwich", "boss_drop devuelve el sándwich para la Matriarca")

	# Al llevarlo en inventario ya no cae, y Juan muestra '?'.
	var item: ItemInstance = LootGenerator.create_instance("quest_sandwich")
	_check.call(_gs.add_item_to_inventory(item), "Añade objeto de encargo al inventario")
	_check.call(ql.boss_drop("boss_matriarch") == "", "Si ya lleva el objeto, boss_drop devuelve vacío")
	_check.call(ql.juan_marker() == "?", "Con el objeto en inventario, Juan muestra '?'")

	# Si lo pierde, vuelve a caer.
	var slot: int = ql.find_item_slot("quest_sandwich")
	_gs.inventory.remove_at(slot)
	_check.call(ql.boss_drop("boss_matriarch") == "quest_sandwich", "Si pierde el objeto, boss_drop vuelve a soltarlo")
	_check.call(ql.juan_marker() == "", "Al perderlo desaparece '?'")

	# Se puede cambiar por otro encargo disponible.
	var sw: Dictionary = ql.accept("q_umbrella")
	_check.call(bool(sw["ok"]) and bool(sw["switched"]) and ql.active_id == "q_umbrella", "Cambiar de encargo activo")
	_check.call(ql.boss_drop("boss_matriarch") == "quest_umbrella", "boss_drop actualiza al nuevo encargo")


func _test_full_chain_and_repeatables() -> void:
	_gs.call("start_new_run", 4200)
	var ql: QuestLog = _gs.quests

	# Al inicio solo tier 1 está desbloqueado.
	var start_avail: Array[Dictionary] = ql.available_quests()
	var only_t1: bool = not start_avail.is_empty()
	for q: Dictionary in start_avail:
		if int(q["req_tier"]) > 1:
			only_t1 = false
	_check.call(only_t1, "Al empezar solo se ofrecen encargos de zonas alcanzadas (%d)" % start_avail.size())

	# Desbloqueamos todas las zonas para recorrer la cadena principal entera.
	for z: Dictionary in ZoneRegistry.ZONES:
		_gs.discover_zone(str(z["id"]))

	var sp_before: int = _gs.skill_tree.unspent_skill_points
	var gained_sp_from_quests: int = 0
	for q: Dictionary in QuestCatalog.MAIN_QUESTS:
		var qid: String = str(q["id"])
		var acc: Dictionary = ql.accept(qid)
		_check.call(bool(acc["ok"]), "Cadena: acepta %s" % qid)
		var drop_id: String = ql.boss_drop(str(q["boss_type"]))
		_check.call(drop_id == str(q["item_id"]), "Cadena: boss_drop correcto para %s" % qid)
		# Vaciamos huecos del inventario para no llenar al recibir raros.
		for s: int in range(4, Inventory.CAPACITY):
			_gs.inventory.set_item(s, null)
		_gs.add_item_to_inventory(LootGenerator.create_instance(drop_id))

		var shards_before: int = _gs.shards
		var level_before: int = _gs.level
		var xp_before: int = _gs.xp
		var choices: Array[ItemInstance] = ql.get_reward_choices()
		if bool(q["reward_choice"]):
			_check.call(choices.size() == 3, "Cadena: %s ofrece 3 objetos" % qid)
			for ci: ItemInstance in choices:
				_check.call(ci.rarity == QuestCatalog.reward_rarity(q) and ci.item_level == ZoneRegistry.level_for(str(q["zone_id"]), _gs.level), "Cadena: premio de %s con la rareza y el nivel de su zona" % qid)

		var res: Dictionary = ql.turn_in(1 if choices.size() >= 2 else 0)
		_check.call(bool(res["ok"]), "Cadena: entrega %s" % qid)
		_check.call(_gs.shards == shards_before + int(q["shards"]), "Cadena: suma Esquirlas en %s" % qid)
		_check.call(_gs.level > level_before or _gs.xp > xp_before, "Cadena: suma XP en %s" % qid)
		_check.call(not ql.has_item(drop_id), "Cadena: consume el objeto en %s" % qid)
		gained_sp_from_quests += int(res["skill_point"])

	_check.call(ql.is_main_chain_complete(), "Cadena principal completada (10/10)")
	_check.call(gained_sp_from_quests == 2, "La cadena entrega exactamente 2 puntos de habilidad extra (%d)" % gained_sp_from_quests)
	_check.call(_gs.skill_tree.unspent_skill_points >= sp_before + 2, "Los puntos de habilidad llegan a SkillTreeState")

	# Repetibles: solo de jefes ya vencidos.
	_gs.defeated_bosses.clear()
	_check.call(ql.available_quests().is_empty(), "Sin jefes vencidos no se ofrecen repetibles")
	_gs.defeated_bosses["overworld"] = true
	_gs.defeated_bosses["volt_marsh"] = true
	var reps: Array[Dictionary] = ql.available_quests()
	_check.call(reps.size() == 2, "Repetibles elegidos solo entre jefes vencidos (%d)" % reps.size())
	var only_defeated: bool = true
	for r: Dictionary in reps:
		if not _gs.defeated_bosses.has(str(r["zone_id"])):
			only_defeated = false
	_check.call(only_defeated, "Todos los repetibles pertenecen a jefes ya vencidos")

	# Cumplir varios repetibles sin fin, nunca dan puntos de habilidad.
	for step: int in range(3):
		var cur_reps: Array[Dictionary] = ql.available_quests()
		_check.call(not cur_reps.is_empty(), "Repetible #%d disponible" % step)
		var rq: Dictionary = cur_reps[0]
		_check.call(bool(ql.accept(str(rq["id"]))["ok"]), "Repetible #%d aceptado" % step)
		var rid: String = ql.boss_drop(str(rq["boss_type"]))
		_check.call(rid == str(rq["item_id"]), "Repetible #%d suelta su objeto" % step)
		for s: int in range(4, Inventory.CAPACITY):
			_gs.inventory.set_item(s, null)
		_gs.add_item_to_inventory(LootGenerator.create_instance(rid))
		var rres: Dictionary = ql.turn_in(0)
		_check.call(bool(rres["ok"]) and int(rres["skill_point"]) == 0, "Repetible #%d cumplido sin punto de habilidad extra" % step)
	_check.call(ql.repeat_count == 3 and ql.total_completed_count() == QuestCatalog.MAIN_QUESTS.size() + 3, "Cuenta repetibles cumplidos (%d)" % ql.repeat_count)


func _test_atomic_turn_in_full_inventory() -> void:
	_gs.call("start_new_run", 4300)
	var ql: QuestLog = _gs.quests
	ql.accept("q_sandwich") # tiene reward_choice = true
	# Llenamos las 40 ranuras: 39 objetos + el sándwich en la última.
	for i: int in range(Inventory.CAPACITY - 1):
		_gs.inventory.set_item(i, LootGenerator.create_instance("iron_blade_1h"))
	_gs.inventory.set_item(Inventory.CAPACITY - 1, LootGenerator.create_instance("quest_sandwich"))
	_check.call(_gs.inventory.find_free_slot() == -1, "Inventario completamente lleno (40/40)")

	var shards_before: int = _gs.shards
	var xp_before: int = _gs.xp
	var bad: Dictionary = ql.turn_in(9)
	_check.call(not bool(bad["ok"]) and ql.active_id == "q_sandwich" and ql.has_item("quest_sandwich"), "Atómica: un premio inexistente no cambia nada")
	_check.call(_gs.shards == shards_before and _gs.xp == xp_before and ql.main_completed_count() == 0, "Atómica: ni regala Esquirlas ni XP")

	# El premio entra en el hueco del sándwich: con la mochila llena también se entrega.
	var ok_res: Dictionary = ql.turn_in(0)
	_check.call(bool(ok_res["ok"]) and ql.main_completed_count() == 1 and not ql.has_item("quest_sandwich"), "Entrega con el inventario lleno")
	_check.call(_gs.inventory.get_item(Inventory.CAPACITY - 1) == ok_res["item"] and _gs.inventory.get_item(0) != null, "El premio ocupa el hueco y no pisa nada")
	var reward_item: ItemInstance = ok_res["item"] as ItemInstance
	_check.call(reward_item != null and reward_item.rarity == GameEnums.ItemRarity.MAGIC and reward_item.affixes.size() == 2, "Entrega el objeto mágico elegido")


func _test_save_load_tolerance() -> void:
	_gs.call("start_new_run", 4400)
	_gs.quests.accept("q_sandwich")
	_gs.add_item_to_inventory(LootGenerator.create_instance("quest_sandwich"))
	_gs.quests.turn_in(0)
	_gs.quests.accept("q_umbrella")

	var saved: Dictionary = _gs.to_dict()
	_gs.call("start_new_run", 9999)
	_check.call(_gs.quests.active_id == "" and _gs.quests.main_completed_count() == 0, "Nueva partida reinicia QuestLog")

	_gs.load_dict(saved)
	_check.call(_gs.quests.active_id == "q_umbrella", "Recarga a mitad conserva el encargo activo")
	_check.call(_gs.quests.completed.has("q_sandwich") and _gs.quests.main_completed_count() == 1, "Recarga conserva los cumplidos")
	_check.call(_gs.quests.history.size() == 1, "Recarga conserva el historial")

	# Partida antigua (sin clave quests)
	var old_save: Dictionary = saved.duplicate(true)
	old_save.erase("quests")
	_gs.load_dict(old_save)
	_check.call(_gs.quests.active_id == "" and _gs.quests.main_completed_count() == 0, "Partida antigua sin 'quests' carga limpia")

	# Datos corruptos e ids desconocidos
	var corrupt := QuestLog.new()
	corrupt.load_dict({
		"active": "encargo_inventado",
		"completed": ["q_sandwich", "no_existe", 42, null],
		"repeat_count": -99,
		"repeat_offer": "roto",
		"history": [123, {"title": "", "item_id": "nope"}, {"title": "OK", "item_id": "quest_sandwich"}],
	})
	_check.call(corrupt.active_id == "", "Corrupto: id activo desconocido se ignora")
	_check.call(corrupt.completed.size() == 1 and corrupt.completed.has("q_sandwich"), "Corrupto: filtra completados desconocidos")
	_check.call(corrupt.repeat_count == 0, "Corrupto: repeat_count negativo se sanea a 0")
	_check.call(corrupt.history.size() == 1, "Corrupto: filtra entradas de historial inválidas")

	# Activo ya completado se limpia al cargar
	corrupt.load_dict({"active": "q_sandwich", "completed": ["q_sandwich"]})
	_check.call(corrupt.active_id == "", "Corrupto: activo que ya está cumplido se limpia")

	# Repetible guardado y recargado
	_gs.call("start_new_run", 4401)
	for q: Dictionary in QuestCatalog.MAIN_QUESTS:
		_gs.quests.completed[str(q["id"])] = true
	_gs.defeated_bosses["overworld"] = true
	var rep_list: Array[Dictionary] = _gs.quests.available_quests()
	_gs.quests.accept(str(rep_list[0]["id"]))
	var rep_saved: Dictionary = _gs.to_dict()
	_gs.call("start_new_run", 1111)
	_gs.load_dict(rep_saved)
	_check.call(_gs.quests.has_active() and bool(_gs.quests.get_active_quest().get("repeatable", false)), "Recarga conserva encargo repetible activo")


func _test_lobby_reachability_and_script() -> void:
	var hub: ZoneData = ZoneGenerator.generate_zone("hub", 5)
	var spawn: Vector2i = hub.spawns["default"] as Vector2i
	_check.call(hub.juan_tile.x >= 0 and hub.is_walkable(hub.juan_tile.x, hub.juan_tile.y), "Lobby: juan_tile es pisable")
	for t: Vector2i in [
		hub.juan_tile, hub.merchant_tile, hub.trainer_tile, hub.cook_tile, hub.table_tile,
		hub.codex_tile, hub.room_tile, hub.waypoint_tile, hub.fountain_tile, hub.dispenser_tile,
	]:
		_check.call(ZoneGenerator.is_reachable(hub, spawn, t), "Lobby: todo destino sigue alcanzable (%s)" % str(t))
	for p: Dictionary in hub.portals:
		var pt: Vector2i = p["tile"] as Vector2i
		_check.call(ZoneGenerator.is_reachable(hub, spawn, pt), "Lobby: portal sigue alcanzable (%s)" % str(pt))

	# Guion de Juan
	_check.call(NpcDialogue.NAMES.get(NpcDialogue.JUAN, "") == "Juan", "NpcDialogue registra a Juan")
	_check.call(NpcVoice.STYLES.has(NpcDialogue.JUAN), "NpcVoice tiene estilo para Juan")
	var needed: Array[String] = ["first", "return", "death", "veteran", "ready", "open", "accept", "swap", "turn_in", "busy", "full", "leave", "talk", "barks"]
	for boss: String in NpcDialogue.BOSS_BY_ZONE.values():
		needed.append(boss)
	var seen: Dictionary = {}
	var fits: bool = true
	for moment: String in needed:
		var pool: Array = (NpcDialogue.LINES[NpcDialogue.JUAN] as Dictionary).get(moment, [])
		_check.call(not pool.is_empty(), "Juan tiene líneas para %s" % moment)
		for line: String in pool:
			_check.call(not seen.has(line), "Juan no repite línea: %s" % line.left(28))
			seen[line] = true
			for page: String in DialogBox.paginate(line):
				fits = fits and page.length() <= DialogBox.PAGE_CHARS + 14
			_check.call(" ".join(DialogBox.paginate(line)) == line, "Paginación de Juan intacta: %s" % line.left(20))
			if moment == "barks":
				_check.call(line.length() <= 45, "Bark de Juan cabe en 45 caracteres: %s" % line)
	_check.call(fits, "Todas las líneas de Juan caben en DialogBox")
	_check.call((NpcDialogue.LINES[NpcDialogue.JUAN]["talk"] as Array).size() == 10, "Juan tiene 10 charlas")
	_check.call(seen.size() >= 40, "Juan tiene guion variado (%d líneas)" % seen.size())
	_check.call(not CodexData.get_entry("juan").is_empty(), "Juan tiene ficha en el códice")


func _test_juan_art_and_voice() -> void:
	for anim: String in JuanArt.ANIMS:
		var frames: Array[Image] = JuanArt.build_animation("npc_juan", anim)
		var diff: Dictionary = {}
		var same_sz: bool = true
		for img: Image in frames:
			diff[hash(img.get_data())] = true
			same_sz = same_sz and img.get_size() == Vector2i(JuanArt.W, JuanArt.H)
		_check.call(frames.size() == int(JuanArt.ANIMS[anim]) and same_sz and diff.size() >= 6, "npc_juan/%s anima (%d distintos)" % [anim, diff.size()])
	_check.call(NpcArt.build_portrait("juan", 1, true).get_data() != NpcArt.build_portrait("juan", 1, false).get_data(), "Retrato de Juan abre la boca al hablar")
	_check.call(JuanArt.build_portrait(0, false).get_data() != JuanArt.build_portrait(8, false).get_data(), "Retrato de Juan parpadea")
	_check.call(PixelArtFactory.get_sprite("prop_folding_chair") != null, "Silla plegable de Juan existe")
	_check.call(SoundManager.has_sfx("voice_juan") and SoundManager.has_sfx("voice_juan2"), "Voz propia de Juan registrada en SoundManager")


func _test_ground_drop_full_inventory() -> void:
	_gs.call("start_new_run", 4500)
	_gs.quests.accept("q_sandwich")
	for i: int in range(Inventory.CAPACITY):
		_gs.inventory.set_item(i, LootGenerator.create_instance("iron_blade_1h"))
	_check.call(_gs.inventory.find_free_slot() == -1, "Suelo: inventario lleno")

	var drop: LootDrop = (load("res://src/entities/loot_drop.tscn") as PackedScene).instantiate() as LootDrop
	_tree.root.add_child(drop)
	var item_id: String = _gs.quests.boss_drop("boss_matriarch")
	drop.setup_item(LootGenerator.create_instance(item_id), Vector2(100.0, 100.0))
	await _tree.process_frame

	_check.call(not drop.try_pickup(), "Suelo: con inventario lleno no se recoge")
	_check.call(is_instance_valid(drop) and not drop.is_queued_for_deletion(), "Suelo: el objeto de encargo permanece en el suelo")

	_gs.inventory.remove_at(0)
	_check.call(drop.try_pickup(), "Suelo: tras hacer sitio se recoge del suelo")
	_check.call(_gs.quests.has_item("quest_sandwich"), "Suelo: el objeto recogido llega al inventario")
	await _tree.process_frame


func _press_key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _tree.process_frame
		await _tree.process_frame


func _test_ui_dialog_panels_and_hud() -> void:
	_gs.call("start_new_run", 4600)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	await _tree.process_frame
	await _tree.process_frame

	var juan_node: WorldInteractable = null
	for n: Node in _tree.get_nodes_in_group("interactables"):
		var wi: WorldInteractable = n as WorldInteractable
		if wi != null and wi.kind == WorldInteractable.Kind.JUAN:
			juan_node = wi
			break
	_check.call(juan_node != null, "Mundo: Juan aparece en el Bastión")
	if juan_node == null:
		world.queue_free()
		await _tree.process_frame
		return

	var hud: HUD = world.get("_hud") as HUD
	var player: Node2D = world.get_player()
	player.global_position = juan_node.global_position + Vector2(0.0, 22.0)
	for _i: int in range(3):
		await _tree.physics_frame

	await _press_key(KEY_E)
	var box: DialogBox = hud.dialog_box
	_check.call(box.visible and box.npc_id == NpcDialogue.JUAN, "Juan: E abre la viñeta de diálogo")
	_check.call(_gs.codex.has("juan"), "Hablar con Juan descubre su ficha del códice")
	for _k: int in range(12):
		if box._choosing():
			break
		await _press_key(KEY_E)
	var b0: Button = box._buttons[0]
	var b1: Button = box._buttons[1]
	var b2: Button = box._buttons[2]
	_check.call(b0.text.contains("Encargo") and b1.text.contains("Hablar") and b2.text.contains("Adiós"), "Juan: opciones Encargo / Hablar / Adiós")

	# Elegir Encargo abre QuestPanel
	await _press_key(KEY_1)
	var qp: QuestPanel = hud.quest_panel
	_check.call(not box.visible and qp.visible, "Juan: Encargo abre QuestPanel")
	var screen := Rect2(0.0, 0.0, 640.0, 360.0)
	_check.call(screen.encloses(Rect2(qp.position, qp.size)) and qp.position.y + qp.size.y <= HUD.PANEL_BOTTOM + 1.0, "QuestPanel cabe en pantalla sobre la consola")
	_check.call(not hud.quest_tracker.visible, "HUD tracker oculto con QuestPanel abierto")

	# Aceptar desde el panel
	qp._on_action_pressed()
	await _tree.process_frame
	_check.call(_gs.quests.active_id == "q_sandwich", "QuestPanel acepta el primer encargo")

	# Cerrar panel -> el tracker discreto aparece en el HUD
	await _press_key(KEY_ESCAPE)
	await _tree.process_frame
	_check.call(not qp.visible and hud.quest_tracker.visible, "Tracker de encargo visible sin paneles abiertos")
	_check.call(screen.encloses(Rect2(hud.quest_tracker.position, hud.quest_tracker.size)), "Tracker dentro de pantalla")

	# Tecla L abre y cierra el diario de encargos
	await _press_key(KEY_L)
	var jrn: QuestJournalPanel = hud.quest_journal_panel
	_check.call(jrn.visible and not hud.quest_tracker.visible, "Tecla L abre el diario y oculta el tracker")
	_check.call(screen.encloses(Rect2(jrn.position, jrn.size)) and jrn.position.y + jrn.size.y <= HUD.PANEL_BOTTOM + 1.0, "Diario cabe en pantalla sobre la consola")
	await _press_key(KEY_L)
	_check.call(not jrn.visible and hud.quest_tracker.visible, "Tecla L cierra el diario")

	# Al conseguir el objeto, el tracker actualiza a ¡Listo!
	_gs.add_item_to_inventory(LootGenerator.create_instance("quest_sandwich"))
	await _tree.process_frame
	_check.call((hud.quest_tracker.get("_state") as Label).text.contains("Listo"), "Tracker muestra estado Listo al obtener el objeto")

	world.queue_free()
	await _tree.process_frame
