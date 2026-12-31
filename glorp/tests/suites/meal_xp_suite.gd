extends RefCounted
## Comidas con ganancia de experiencia y precio de la carta de Moraga.

const SUNFLOWER_TEXT: String = "Flor de girasol frita cubierta con salsa glorp teriyaki, la receta la proporcionó el mismo Juan..."
const BEANS_TEXT: String = "Porotos que brillan verde y que, por alguna razón, crecen sus matas en la costa como algas. Poseen gran concentración de glorp, anda tú a saber por qué."

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_dishes()
	_cap()
	_gain()
	_only_meals()
	_prices()
	_serve()
	_save()
	await _panel()
	await _character_panel()
	await _hud_flow()
	GameState.start_new_run(777)


func _cook(id: String, level: int = 20) -> Dictionary:
	return MealCatalog.cook(MealCatalog.get_recipe(id)["uses"], level)


func _xp(dish: Dictionary) -> float:
	return (dish["bonuses"] as StatBlock).xp_gain_bonus


func _dishes() -> void:
	var fry: Dictionary = _cook("dish_sunflower", 3)
	var beans: Dictionary = _cook("dish_beans", 1)
	_check.call(fry["name"] == "Girasol Empanizado Frito" and fry["text"] == SUNFLOWER_TEXT, "Girasol: nombre y texto literales")
	_check.call(beans["name"] == "Porotos de mar" and beans["text"] == BEANS_TEXT, "Porotos: nombre y texto literales")
	_check.call(is_equal_approx(_xp(fry), 0.22) and is_equal_approx(_xp(beans), 0.15), "22 %% y 15 %% en total (%f, %f)" % [_xp(fry), _xp(beans)])
	_check.call((fry["bonuses"] as StatBlock).get_summary_lines().has("+22% Ganancia de XP"), "El 22 %% se lee como tal %s" % [(fry["bonuses"] as StatBlock).get_summary_lines()])
	_check.call((beans["bonuses"] as StatBlock).get_summary_lines().has("+15% Ganancia de XP"), "El 15 % también")
	_check.call((fry["bonuses"] as StatBlock).get_summary_lines().size() >= 4 and (beans["bonuses"] as StatBlock).get_summary_lines().size() >= 3, "Los dos dan algo más que experiencia")
	for id: String in ["dish_scramble", "dish_potage"]:
		_check.call(_xp(_cook(id)) > 0.0 and _xp(_cook(id)) < 0.15, "%s da menos experiencia que los dos fuertes" % id)


## Todas las mezclas posibles, a nivel alto.
func _cap() -> void:
	var ids: Array = MealCatalog.INGREDIENTS.map(func(e: Dictionary) -> String: return e["id"])
	var over: Array = []
	var loose: float = 0.0
	var count: int = 0
	for a: int in range(ids.size()):
		for b: int in range(a, ids.size()):
			for c: int in range(b, ids.size()):
				if b == c and a != b:
					continue
				var mix: Array = [ids[a]] if a == b and b == c else ([ids[a], ids[c]] if a == b else [ids[a], ids[b], ids[c]])
				var dish: Dictionary = MealCatalog.cook(mix, 60)
				count += 1
				if dish.is_empty() or _xp(dish) > 0.22 + 0.00001:
					over.append(mix)
				elif not bool(dish["is_recipe"]):
					loose = maxf(loose, _xp(dish))
	_check.call(count == 17 + 136 + 680 and over.is_empty(), "Ninguna de las %d mezclas pasa del 22 %% %s" % [count, over.slice(0, 3)])
	_check.call(loose <= 0.10, "Mezclar por libre no compite con los platos (%.2f)" % loose)


func _gained(amount: int) -> int:
	var before: int = GameState.xp
	GameState.gain_xp(amount)
	return GameState.xp - before


func _gain() -> void:
	GameState.start_new_run(9001)
	GameState.level = 20
	GameState.xp_to_next = 1000000
	_check.call(_gained(100) == 100 and _gained(1) == 1, "Sin comida, la experiencia de siempre")
	MealCatalog.eat(_cook("dish_sunflower"))
	_check.call(is_equal_approx(GameState.computed_stats.xp_gain, 0.22), "La ficha calculada lleva el 22 %")
	_check.call(_gained(1000) == 1220, "1000 de experiencia son 1220")
	var ones: int = 0
	for i: int in range(100):
		ones += _gained(1)
	_check.call(ones == 122, "De uno en uno tampoco se pierde (%d de 122)" % ones)
	# La ayuda por nivel se aplica antes, igual que siempre
	var before: int = GameState.xp
	GameState.gain_foe_xp(100, 23)
	_check.call(absi(GameState.xp - before - roundi(100.0 * ZoneDifficulty.catch_up(23, 20) * 1.22)) <= 1, "Se suma a la ayuda por nivel sin cambiarla (%d)" % (GameState.xp - before))
	MealCatalog.eat(_cook("dish_sunflower"))
	_check.call(is_equal_approx(GameState.computed_stats.xp_gain, 0.22), "Repetir plato no lo dobla")
	MealCatalog.eat(_cook("dish_beans"))
	_check.call(is_equal_approx(GameState.computed_stats.xp_gain, 0.15), "Otro plato sustituye, no suma")
	var forged := StatBlock.new()
	forged.xp_gain_bonus = 5.0
	GameState.buffs.add("raro", forged, 60.0)
	_check.call(is_equal_approx(GameState.computed_stats.xp_gain, MealCatalog.XP_CAP), "Pase lo que pase, tope del 22 %")
	GameState.buffs.drop("raro")
	GameState.buffs.tick(MealCatalog.DURATION + 1.0)
	GameState.recompute_stats(true)
	_check.call(GameState.computed_stats.xp_gain == 0.0 and _gained(100) == 100, "Al acabar el efecto se acaba el extra")
	# Subir varios niveles de golpe con el bono
	GameState.start_new_run(9002)
	MealCatalog.eat(MealCatalog.cook(["ing_beans", "ing_herb"], 1))
	GameState.gain_xp(440)
	_check.call(GameState.level == 2 and GameState.xp == 6, "El extra también sube de nivel (nv. %d, %d)" % [GameState.level, GameState.xp])


func _only_meals() -> void:
	_check.call(StatBlock.from_dict({"xp_gain_bonus": 0.5, "strength": 3}).to_dict() == {"strength": 3}, "Un bono leído de disco o red no trae experiencia")
	GameState.start_new_run(9003)
	var gear := StatBlock.new()
	gear.xp_gain_bonus = 0.5
	var affix := AffixData.new()
	affix.bonuses = gear
	(GameState.equipment.slots[GameEnums.EquipSlot.MAIN_HAND] as ItemInstance).affixes.append(affix)
	GameState.allocated_attrs.xp_gain_bonus = 0.5
	GameState.recompute_stats(true)
	_check.call(GameState.computed_stats.xp_gain == 0.0 and _gained(100) == 100, "Ni el equipo ni los atributos dan experiencia")
	var bad: Dictionary = LootGenerator.create_instance("copper_ring", GameEnums.ItemRarity.MAGIC, 5).to_dict()
	bad["affixes"] = [{"id": "prefix_ember", "name": "x", "bonuses": {"xp_gain_bonus": 0.2}}]
	_check.call(ItemInstance.from_dict(bad).affixes[0].bonuses.xp_gain_bonus == 0.0, "Un objeto trucado llega sin ella")
	_check.call(TradeItem.clean(bad).is_empty(), "Y por intercambio se rechaza")


func _prices() -> void:
	GameState.start_new_run(9004)
	var cheap: int = 999
	for ing: Dictionary in MealCatalog.INGREDIENTS:
		_check.call(int(ing["cost"]) > 0, "%s tiene precio" % ing["id"])
		if int(ing["level"]) == 1:
			cheap = mini(cheap, MealCatalog.price_of([ing["id"]], 1))
	_check.call(cheap <= 4, "A nivel 1 se come por %d Esquirlas" % cheap)
	_check.call(MealCatalog.price_of(["ing_beans", "ing_herb"], 1) <= GameState.shards, "Con la bolsa inicial llegan los Porotos")
	var fry: int = MealCatalog.price_of(["ing_sunflower", "ing_teriyaki"], 20)
	for recipe: Dictionary in MealCatalog.RECIPES:
		var last: int = 0
		var grows: bool = true
		for level: int in range(1, 41):
			var price: int = MealCatalog.price_of(recipe["uses"], level)
			grows = grows and price >= last
			last = price
		_check.call(grows and last > MealCatalog.price_of(recipe["uses"], 1), "%s sube con el nivel" % recipe["id"])
		if recipe["id"] != "dish_sunflower":
			_check.call(MealCatalog.price_of(recipe["uses"], 20) < fry, "%s cuesta menos que el Girasol" % recipe["id"])
		for id: String in recipe["uses"]:
			_check.call(MealCatalog.price_of([id], 20) < MealCatalog.price_of(recipe["uses"], 20), "%s suelto cuesta menos que %s" % [id, recipe["id"]])
	_check.call(MealCatalog.price_of([], 5) == 0 and MealCatalog.price_of(["ing_herb", "ing_beans"], 5) == MealCatalog.price_of(["ing_beans", "ing_herb"], 5), "Mesa vacía, cero; el orden no cambia el precio")


func _meals() -> int:
	return GameState.buffs.get_active().filter(func(b: Dictionary) -> bool: return b["id"] == MealCatalog.BUFF_ID).size()


func _serve() -> void:
	GameState.start_new_run(9005)
	var dish: Dictionary = MealCatalog.cook(["ing_beans", "ing_herb"], 1)
	GameState.shards = int(dish["price"]) - 1
	_check.call(MealCatalog.serve(dish) == "Te falta 1 Esquirla" and GameState.shards == int(dish["price"]) - 1 and _meals() == 0, "Si no alcanza, ni se cobra ni se sirve")
	GameState.shards = int(dish["price"])
	_check.call(MealCatalog.serve(dish) == "" and GameState.shards == 0 and _meals() == 1, "Con lo justo se cobra todo y se sirve")
	_check.call(MealCatalog.serve({}) != "" and GameState.shards == 0, "Sin plato no se cobra")


## Con un personaje de verdad en una carpeta propia: lo cobrado queda escrito al servir.
func _save() -> void:
	var dir_before: String = SaveManager.save_dir
	SaveManager.save_dir = "user://meal_xp_test"
	var id: String = SaveManager.create_character("Comensal", {})
	GameState.shards = 100
	SaveManager.save_current()
	var dish: Dictionary = MealCatalog.cook(["ing_beans", "ing_herb"], 1)
	# Cerrar a media escena: pedido y guardado, sin servir
	SaveManager.save_current()
	SaveManager.load_character(id)
	_check.call(GameState.shards == 100 and _meals() == 0, "Cerrar a media escena no cuesta nada")
	MealCatalog.serve(dish)
	SaveManager.load_character(id)
	_check.call(GameState.shards == 100 - int(dish["price"]), "Lo cobrado queda guardado al servir (%d)" % GameState.shards)
	SaveManager.delete_character(id)
	SaveManager.release_current()
	SaveManager.save_dir = dir_before


func _panel() -> void:
	GameState.start_new_run(9006)
	GameState.level = 3
	GameState.shards = 10
	var panel := MealPanel.new()
	_tree.root.add_child(panel)
	panel.visible = true
	await _tree.process_frame
	var orders: Array[Dictionary] = []
	panel.ordered.connect(func(d: Dictionary) -> void: orders.append(d))
	panel.select_recipe("dish_sunflower")
	await _tree.process_frame
	var price: int = MealCatalog.price_of(["ing_sunflower", "ing_teriyaki"], 3)
	var price_lbl: Label = panel.get("_price_lbl") as Label
	var btn: Button = panel.get("_order_btn") as Button
	_check.call(price_lbl.text.contains(str(price)) and price_lbl.text.contains(str(price - 10)), "Se lee el precio y lo que falta (%s)" % price_lbl.text)
	_check.call(price_lbl.get_theme_color("font_color") == MealPanel.POOR_COLOR and btn.disabled and btn.text == "Te faltan %d Esquirlas" % (price - 10), "En rojo y sin poder pedir (%s)" % btn.text)
	panel.call("_on_order_pressed")
	_check.call(orders.is_empty() and panel.visible, "Pedir sin Esquirlas no cierra la carta")
	GameState.add_shards(100)
	await _tree.process_frame
	_check.call(not btn.disabled and btn.text.contains(str(price)) and price_lbl.get_theme_color("font_color") == MealPanel.PRICE_COLOR, "Al llegar Esquirlas se actualiza sola")
	for row: Dictionary in panel.get("_recipe_rows"):
		if MealCatalog.recipe_level(MealCatalog.get_recipe(row["id"])) <= 3:
			_check.call((row["sub"] as Label).text.contains(str(MealCatalog.price_of(MealCatalog.get_recipe(row["id"])["uses"], 3))), "La carta enseña el precio de %s" % row["id"])
	# Los textos largos caben enteros, en la mezcla y en la ficha
	GameState.level = 4
	for id: String in ["dish_sunflower", "dish_beans", "dish_scramble", "dish_potage"]:
		MealCatalog.eat(_cook("dish_beans", 3)) # con el aviso de sustitución, que quita sitio
		panel.select_recipe(id)
		panel.call("_on_hover_enter", MealPanel.InspectKind.RECIPE, (panel.get("_recipe_rows") as Array).find_custom(func(r: Dictionary) -> bool: return r["id"] == id))
		await _tree.process_frame
		await _tree.process_frame
		var text: Label = panel.get("_dish_text_lbl") as Label
		var scroll: ScrollContainer = panel.get("_bonus_scroll") as ScrollContainer
		_check.call(text.text == MealCatalog.get_recipe(id)["text"] and text.get_visible_line_count() == text.get_line_count(), "%s: texto entero en la mezcla" % id)
		_check.call(scroll.size.y >= 9.0 and panel.size.y <= MealPanel.PANEL_SIZE.y + 1.0, "%s: quedan bonos a la vista (%s, %s)" % [id, scroll.size, panel.size])
		var info: Label = panel.get("_info_bonuses") as Label
		var wrap: Control = info.get_parent().get_parent() as Control
		_check.call(info.position.y + info.get_minimum_size().y <= wrap.size.y + 1.0, "%s: ficha sin recortar (%.0f de %.0f)" % [id, info.position.y + info.get_minimum_size().y, wrap.size.y])
	# Doble clic
	panel.select_recipe("dish_beans")
	btn.pressed.emit()
	btn.pressed.emit()
	_check.call(orders.size() == 1 and int(orders[0]["price"]) == MealCatalog.price_of(["ing_beans", "ing_herb"], 4), "Doble clic, un solo pedido")
	panel.free()


func _character_panel() -> void:
	GameState.start_new_run(9007)
	var sheet := CharacterPanel.new()
	_tree.root.add_child(sheet)
	sheet.visible = true
	await _tree.process_frame
	var value: Label = (sheet.get("_values") as Dictionary)["xp_gain"] as Label
	_check.call(value.text == "0%" and ((sheet.get("_names") as Dictionary)["xp_gain"] as Label).text == "Ganancia de XP", "La ficha lista la Ganancia de XP")
	MealCatalog.eat(_cook("dish_sunflower", 3))
	_check.call(value.text == "+22%", "Y la enseña al comer (%s)" % value.text)
	sheet.free()


func _hud_flow() -> void:
	GameState.start_new_run(9008)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	await _tree.process_frame
	var hud: HUD = world.get_node("HUD") as HUD
	GameState.shards = 50
	var dish: Dictionary = MealCatalog.cook(["ing_beans", "ing_herb"], 1)
	hud.meal_panel.ordered.emit(dish)
	_check.call(GameState.shards == 50 and _meals() == 0, "Escena: mientras cocina no se ha cobrado")
	hud.meal_scene.skip()
	hud.meal_scene.skip()
	_check.call(GameState.shards == 50 - int(dish["price"]) and _meals() == 1, "Escena: al servir se cobra una vez (%d)" % GameState.shards)
	GameState.buffs = BuffState.new()
	hud.meal_panel.ordered.emit(dish)
	GameState.shards = 3 # se gastaron por otro lado mientras tanto
	hud.meal_scene.skip()
	_check.call(GameState.shards == 3 and _meals() == 0 and not hud.is_modal_open(), "Escena: si al servir no alcanza, ni cobro ni plato, y se recupera el control")
	world.queue_free()
	await _tree.process_frame
