extends RefCounted
## Guion de los NPC, viñeta de diálogo y su entrada de teclado dentro del mundo real.

var _tree: SceneTree
var _box: DialogBox


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	var gs: Node = tree.root.get_node("GameState")
	_script(gs, check)
	_art(check)
	await _dialog(gs, check)
	gs.call("start_new_run", 777)


func _script(gs: Node, check: Callable) -> void:
	var needed: Dictionary = {
		"merchant": ["first", "return", "death", "boss_eel", "boss_bonewright", "veteran", "broke", "open", "buy", "buy_rare", "buy_potion", "poor", "full", "sold", "leave", "talk", "barks"],
		"trainer": ["first", "return", "death", "boss_eel", "boss_bonewright", "veteran", "points", "open", "train", "empty", "leave", "talk", "barks"],
		"cook": ["first", "return", "death", "boss_eel", "boss_bonewright", "veteran", "open", "order", "order_house", "locked", "full", "leave", "talk", "barks"],
	}
	check.call(NpcDialogue.COOK == "cook" and NpcDialogue.NAMES[NpcDialogue.COOK] == "Moraga", "Constante COOK y nombre de Moraga registrados")
	check.call(NpcVoice.STYLES.has(NpcDialogue.COOK), "NpcVoice tiene estilo para cook")
	check.call(float(NpcVoice.STYLES[NpcDialogue.COOK]["cps"]) < float(NpcVoice.STYLES[NpcDialogue.TRAINER]["cps"]), "Voz de Moraga es más lenta que la de Orvelia")
	check.call(NpcSpeechStrip.accent(NpcDialogue.COOK) != NpcSpeechStrip.accent(NpcDialogue.MERCHANT) and NpcSpeechStrip.accent(NpcDialogue.COOK) != NpcSpeechStrip.accent(NpcDialogue.TRAINER), "Moraga tiene color de acento propio")
	for npc: String in needed:
		var seen: Dictionary = {}
		var fits: bool = true
		for moment: String in NpcDialogue.LINES[npc]:
			check.call(not (NpcDialogue.LINES[npc][moment] as Array).is_empty(), "%s tiene líneas de %s" % [npc, moment])
			for line: String in NpcDialogue.LINES[npc][moment]:
				check.call(not line.is_empty(), "%s/%s no tiene líneas vacías" % [npc, moment])
				check.call(not seen.has(line), "%s repite línea: %s" % [npc, line.left(30)])
				seen[line] = true
				for page: String in DialogBox.paginate(line):
					fits = fits and page.length() <= DialogBox.PAGE_CHARS + 14
				check.call(" ".join(DialogBox.paginate(line)) == line, "Paginar no pierde texto: %s" % line.left(20))
			if moment == "barks":
				for line: String in NpcDialogue.LINES[npc][moment]:
					check.call(line.length() <= 45, "%s bark cabe en 45 caracteres: %s" % [npc, line])
		for moment: String in needed[npc]:
			check.call(not (NpcDialogue.LINES[npc][moment] as Array).is_empty(), "%s tiene líneas de %s" % [npc, moment])
		for boss: String in NpcDialogue.BOSS_BY_ZONE.values():
			check.call(NpcDialogue.LINES[npc].has(boss), "%s comenta la caída de %s" % [npc, boss])
		check.call(fits, "%s: toda página cabe en la viñeta" % npc)
		check.call(seen.size() >= 40, "%s tiene un guion variado (%d líneas)" % [npc, seen.size()])
		check.call(NpcDialogue.LINES[npc]["talk"].size() == 10, "%s tiene diez charlas" % npc)
	check.call(NpcDialogue.BOSS_BY_ZONE["volt_marsh"] == "boss_eel", "volt_marsh usa boss_eel")
	check.call(NpcDialogue.BOSS_BY_ZONE["bone_clockwork"] == "boss_bonewright", "bone_clockwork usa boss_bonewright")
	for def: Dictionary in TrainerPanel.ATTR_ROWS:
		check.call(NpcDialogue.LINES["trainer"].has("train_" + str(def["key"])), "Orvelia bendice %s" % def["key"])

	gs.call("start_new_run", 9001)
	gs.set("unspent_attr_points", 0)
	check.call(NpcDialogue.greeting_moment("merchant") == "first", "Primer encuentro")
	NpcDialogue.greeting("merchant")
	check.call(NpcDialogue.greeting_moment("merchant") == "return", "Segundo encuentro")
	check.call(NpcDialogue.greeting_moment("trainer") == "first", "Cada NPC recuerda por su cuenta")
	_tree.root.get_node("EventBus").emit_signal("player_died") # sin HUD nadie escucha: se avisa a mano
	NpcDialogue.notify_player_died()
	check.call(NpcDialogue.greeting_moment("merchant") == "death", "Comenta la muerte del jugador")
	NpcDialogue.greeting("merchant")
	gs.get("defeated_bosses")["overworld"] = true
	check.call(NpcDialogue.greeting_moment("merchant") == "boss_matriarch", "Comenta el jefe caído")
	NpcDialogue.greeting("merchant")
	check.call(NpcDialogue.greeting_moment("merchant") == "return", "Cada noticia se comenta una vez")
	gs.call("start_new_run", 9007)
	gs.set("unspent_attr_points", 0)
	NpcDialogue.greeting("merchant")
	NpcDialogue.greeting("trainer")
	gs.get("defeated_bosses")["volt_marsh"] = true
	check.call(NpcDialogue.greeting_moment("merchant") == "boss_eel", "Bibb comenta a la Anguila Madre")
	NpcDialogue.greeting("merchant")
	check.call(NpcDialogue.greeting_moment("merchant") == "return", "Bibb comenta a la Anguila Madre una vez")
	check.call(NpcDialogue.greeting_moment("trainer") == "boss_eel", "Orvelia comenta a la Anguila Madre")
	NpcDialogue.greeting("trainer")
	check.call(NpcDialogue.greeting_moment("trainer") == "return", "Orvelia comenta a la Anguila Madre una vez")
	gs.call("start_new_run", 9008)
	gs.set("unspent_attr_points", 0)
	NpcDialogue.greeting("merchant")
	NpcDialogue.greeting("trainer")
	gs.get("defeated_bosses")["bone_clockwork"] = true
	check.call(NpcDialogue.greeting_moment("merchant") == "boss_bonewright", "Bibb comenta al Relojero de Hueso")
	NpcDialogue.greeting("merchant")
	check.call(NpcDialogue.greeting_moment("merchant") == "return", "Bibb comenta al Relojero de Hueso una vez")
	check.call(NpcDialogue.greeting_moment("trainer") == "boss_bonewright", "Orvelia comenta al Relojero de Hueso")
	NpcDialogue.greeting("trainer")
	check.call(NpcDialogue.greeting_moment("trainer") == "return", "Orvelia comenta al Relojero de Hueso una vez")
	gs.call("start_new_run", 9002)
	check.call(NpcDialogue.greeting_moment("merchant") == "first", "Otra partida, otro primer encuentro")
	gs.call("start_new_run", 9003)
	gs.set("level", 5)
	check.call(NpcDialogue.greeting_moment("trainer") != "first", "Una partida cargada y avanzada ya se conoce")

	var talks: Dictionary = {}
	for i: int in range(NpcDialogue.LINES["merchant"]["talk"].size()):
		talks[NpcDialogue.next_talk("merchant")] = true
	check.call(talks.size() == NpcDialogue.LINES["merchant"]["talk"].size(), "Hablar recorre todas las charlas")

	gs.call("start_new_run", 9009)
	check.call(NpcDialogue.greeting_moment(NpcDialogue.COOK) == "first", "Moraga: primer encuentro")
	NpcDialogue.greeting(NpcDialogue.COOK)
	check.call(NpcDialogue.greeting_moment(NpcDialogue.COOK) == "return", "Moraga: segundo encuentro")
	NpcDialogue.notify_player_died()
	check.call(NpcDialogue.greeting_moment(NpcDialogue.COOK) == "death", "Moraga: comenta la muerte")
	NpcDialogue.greeting(NpcDialogue.COOK)
	gs.get("defeated_bosses")["volt_marsh"] = true
	check.call(NpcDialogue.greeting_moment(NpcDialogue.COOK) == "boss_eel", "Moraga: comenta a la Anguila Madre")
	NpcDialogue.greeting(NpcDialogue.COOK)
	var cook_talks: Dictionary = {}
	for i: int in range(NpcDialogue.LINES[NpcDialogue.COOK]["talk"].size()):
		cook_talks[NpcDialogue.next_talk(NpcDialogue.COOK)] = true
	check.call(cook_talks.size() == 10, "Moraga: hablar recorre las 10 charlas")


func _art(check: Callable) -> void:
	for id: String in ["npc_merchant", "npc_trainer"]:
		for anim: String in NpcArt.NPC_ANIMS:
			var frames: Array[Image] = NpcArt.build_animation(id, anim)
			var different: Dictionary = {}
			var same_size: bool = true
			for img: Image in frames:
				different[hash(img.get_data())] = true
				same_size = same_size and img.get_size() == frames[0].get_size()
			check.call(frames.size() == int(NpcArt.NPC_ANIMS[anim]) and same_size and different.size() >= 6, "%s/%s: %d fotogramas distintos" % [id, anim, different.size()])
	for npc: String in ["merchant", "trainer", "cook"]:
		check.call(NpcArt.build_portrait(npc, 1, true).get_data() != NpcArt.build_portrait(npc, 1, false).get_data(), "Retrato de %s habla" % npc)
	var moraga_idle: Array[Texture2D] = PixelArtFactory.get_animation_frames("npc_moraga", "idle")
	check.call(not moraga_idle.is_empty(), "npc_moraga tiene fotogramas de reposo")


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await _tree.process_frame
		await _tree.process_frame


func _until_choice() -> void:
	for i: int in range(12):
		if _box._choosing():
			return
		await _key(KEY_E)


func _dialog(gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 777)
	var world: Node = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	_tree.root.add_child(world)
	await _tree.process_frame
	await _tree.process_frame
	var hud: Node = world.get("_hud")
	_box = hud.get("dialog_box") as DialogBox
	var player: Node2D = world.call("get_player") as Node2D
	for npc: String in ["merchant", "trainer"]:
		var node: WorldInteractable = null
		for n: Node in _tree.get_nodes_in_group("interactables"):
			if (n as WorldInteractable).npc_id() == npc:
				node = n as WorldInteractable
		player.global_position = node.global_position + Vector2(0.0, 24.0)
		for i: int in range(3):
			await _tree.physics_frame
		await _key(KEY_E)
		check.call(_box.visible and _box.npc_id == npc and bool(hud.call("is_modal_open")), "%s: E abre su viñeta" % npc)
		check.call(_box._voice.talking and not _box._choosing(), "%s: la misma E no se salta el saludo" % npc)
		check.call(Rect2(0.0, 0.0, 640.0, 273.0).encloses(Rect2(_box.position, DialogBox.BOX)), "%s: la viñeta no tapa la consola" % npc)
		check.call(node.in_dialog and node._anim == "special", "%s hace su gesto" % npc)
		await _until_choice()
		check.call(_box._choosing() and _box._buttons[0].visible, "%s: tras el texto aparecen las opciones" % npc)

		var potions: int = gs.get("inventory").get_item(0).quantity
		var from: Vector2 = player.global_position
		await _key(KEY_2)
		check.call(_box.visible and _box._voice.talking, "%s: Hablar cuenta algo" % npc)
		await _until_choice()
		await _key(KEY_D)
		check.call(_box._selected == 2, "%s: D mueve la selección" % npc)
		check.call(player.global_position.distance_to(from) < 1.0 and gs.get("inventory").get_item(0).quantity == potions, "%s: el jugador ni se mueve ni bebe" % npc)
		await _key(KEY_1)
		var panel: Control = hud.get("shop_panel" if npc == "merchant" else "trainer_panel") as Control
		check.call(not _box.visible and panel.visible, "%s: la opción 1 abre su panel" % npc)
		check.call(panel.size.y <= 273.0, "%s: el panel cabe (%d px)" % [npc, int(panel.size.y)])
		check.call(not node.talking and not node.in_dialog, "%s vuelve a lo suyo" % npc)
		await _key(KEY_ESCAPE)
		check.call(not bool(hud.call("is_modal_open")), "%s: Esc cierra" % npc)

		await _key(KEY_E)
		await _until_choice()
		await _key(KEY_3)
		check.call(_box._leaving, "%s se despide" % npc)
		await _key(KEY_E)
		for i: int in range(3):
			if _box.visible:
				await _key(KEY_E)
		check.call(not _box.visible, "%s: la despedida cierra la viñeta" % npc)
	_tree.root.remove_child(world)
	world.queue_free()
	await _tree.process_frame

	# Diálogo de Moraga: opción "Comer" cierra y emite EventBus.meal_requested
	gs.call("start_new_run", 778)
	var bus: Node = _tree.root.get_node("EventBus")
	var meal_hits: Array[int] = [0]
	var on_meal := func() -> void: meal_hits[0] += 1
	bus.connect("meal_requested", on_meal)
	_box = DialogBox.new()
	_tree.root.add_child(_box)
	await _tree.process_frame
	_box.open(NpcDialogue.COOK)
	await _tree.process_frame
	check.call(_box.visible and _box.npc_id == NpcDialogue.COOK, "Moraga: DialogBox abre con cook")
	check.call((_box.get("_buttons")[0] as Button).text.contains("Comer"), "Moraga: la primera opción es Comer")
	await _until_choice()
	await _key(KEY_1)
	check.call(not _box.visible and meal_hits[0] == 1, "Moraga: elegir Comer cierra y emite meal_requested")
	bus.disconnect("meal_requested", on_meal)
	_box.free()
	await _tree.process_frame
