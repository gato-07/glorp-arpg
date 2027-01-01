extends RefCounted
## Lo que sobrevive a cerrar el juego: la comida de Moraga y el reloj del Mercado bizarro.

var _gs: Node
var _ok: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_gs = tree.root.get_node("GameState")
	_ok = check
	_meal_kept()
	_meal_bad()
	_market_clock()
	_market_saves()
	await _market_panel(tree)
	_gs.call("start_new_run", 1)


func _json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d, "\t", false, true)) as Dictionary


func _reload(d: Dictionary) -> void:
	_gs.call("start_new_run", 77)
	_gs.call("load_dict", d)


func _start(level: int) -> void:
	_gs.call("start_new_run", 4242)
	_gs.level = level
	_gs.shards = 100000
	_gs.defeated_bosses["overworld"] = true
	_gs.recompute_stats()


func _meal_kept() -> void:
	for r: Dictionary in MealCatalog.RECIPES + [{"id": MealCatalog.HOUSE_DISH, "uses": ["ing_meat", "ing_herb"]}]:
		_start(20)
		_ok.call(MealCatalog.serve(MealCatalog.cook(r["uses"], 20)) == "", "Se sirve %s" % r["id"])
		var before: Dictionary = _gs.buffs.get_active()[0]
		var hp: float = _gs.computed_stats.max_hp
		_gs.buffs.tick(321.5)
		var saved: Dictionary = _json(_gs.to_dict())
		_reload(saved)
		var now: Array = _gs.buffs.get_active()
		_ok.call(now.size() == 1 and now[0]["name"] == before["name"] and now[0]["icon_id"] == before["icon_id"] and now[0]["duration"] == MealCatalog.DURATION
			and absf(float(now[0]["remaining"]) - (MealCatalog.DURATION - 321.5)) < 0.01, "%s vuelve con el tiempo que le quedaba" % r["id"])
		_ok.call(now.size() == 1 and now[0]["bonuses"].get_summary_lines() == before["bonuses"].get_summary_lines() and is_equal_approx(_gs.computed_stats.max_hp, hp)
			and is_equal_approx(_gs.current_hp, hp), "%s da lo mismo, con la vida llena" % r["id"])
		_ok.call(JSON.stringify(_json(_gs.to_dict())["meal"]) == JSON.stringify(saved["meal"]), "%s aguanta varias cargas" % r["id"])
	# Subir de nivel después de comer no cambia el plato
	_start(8)
	MealCatalog.serve(MealCatalog.cook(["ing_sunflower", "ing_teriyaki"], 8))
	var lines: Array = _gs.buffs.get_active()[0]["bonuses"].get_summary_lines()
	_gs.level = 15
	_reload(_json(_gs.to_dict()))
	_ok.call(_gs.buffs.get_active()[0]["bonuses"].get_summary_lines() == lines and is_equal_approx(_gs.computed_stats.xp_gain, 0.22), "El plato sigue siendo el del nivel al que se comió")
	# Los elixires no se guardan; la comida acabada, tampoco
	var potion := StatBlock.new()
	potion.strength = 5
	_gs.buffs.add("fury", potion, 45.0, "Furia")
	_reload(_json(_gs.to_dict()))
	_ok.call(_gs.buffs.get_active().size() == 1, "El elixir no se conserva")
	_gs.buffs.tick(MealCatalog.DURATION)
	_reload(_json(_gs.to_dict()))
	_ok.call(_gs.buffs.get_active().is_empty() and _gs.computed_stats.xp_gain == 0.0, "La comida terminada no vuelve")
	_gs.call("start_new_run", 5)
	_ok.call((_gs.to_dict()["meal"] as Dictionary).is_empty(), "Un personaje nuevo empieza en ayunas")


func _meal_bad() -> void:
	_start(5)
	var base: Dictionary = _json(_gs.to_dict())
	var good: Dictionary = {"ids": ["ing_meat"], "level": 5, "left": 100.0}
	for bad: Variant in [null, 3, "x", [], {}, {"ids": "ing_meat", "level": 5, "left": 9}, {"ids": [], "level": 5, "left": 9}, {"ids": [7, null], "level": 5, "left": 9},
			{"ids": ["no_existe"], "level": 5, "left": 9}, {"ids": ["ing_meat", "ing_meat"], "level": 5, "left": 9}, good.merged({"left": -1}, true), good.merged({"left": 0}, true),
			good.merged({"left": "9"}, true), good.merged({"left": NAN}, true), good.merged({"level": null}, true)]:
		base["meal"] = bad
		_reload(base)
		_ok.call(_gs.buffs.get_active().is_empty() and _gs.level == 5, "Comida ilegible, se descarta: %s" % [bad])
	base["meal"] = good.merged({"left": 1e12, "level": 900, "bonuses": {"strength": 999}}, true)
	_reload(base)
	var fair: Array = MealCatalog.cook(["ing_meat"], 5)["bonuses"].get_summary_lines()
	_ok.call(_gs.buffs.remaining_of(MealCatalog.BUFF_ID) == MealCatalog.DURATION and _gs.buffs.get_active()[0]["bonuses"].get_summary_lines() == fair, "Ni tiempo ni nivel ni bonos inflados")
	base.erase("meal")
	_reload(base)
	_ok.call(_gs.buffs.get_active().is_empty(), "Una partida anterior carga sin comida")


func _sig() -> String:
	var out: PackedStringArray = []
	for o: BizarreMarket.Offer in _gs.bizarre_market.offers:
		out.append("%d %s %d %s" % [o.kind, o.title, o.box_seed, o.sold])
	return "|".join(out)


func _market_clock() -> void:
	_start(6)
	var m: BizarreMarket = _gs.bizarre_market
	m.get_offers()
	_ok.call(m.seconds_left() == 1800.0 and BizarreMarket.clock(1800.0) == "30:00" and BizarreMarket.clock(61.2) == "1:02" and BizarreMarket.clock(-4.0) == "0:00", "Cada tanda dura 30 minutos")
	_ok.call(bool(m.buy(0)["ok"]) and m.offers[0].sold, "Se compra la exclusiva")
	var first: String = _sig()
	for i: int in range(5):
		_gs.begin_expedition()
	_gs.play_time += 1799.0
	_ok.call(not m.refresh_if_needed() and _sig() == first, "Ni las expediciones ni 29:59 cambian las ofertas")
	var again: Dictionary = m.buy(0)
	_ok.call(not bool(again["ok"]) and str(again["message"]).contains("0:01"), "Lo comprado sigue agotado y dice cuánto falta (%s)" % again["message"])
	_gs.play_time += 1.0
	_ok.call(not bool(m.buy(0)["ok"]) and _sig() != first and m.offers.all(func(o: BizarreMarket.Offer) -> bool: return not o.sold), "A los 30 min entra otra tanda, sin cobrar por sorpresa")
	_ok.call(m.seconds_left() == 1800.0 and bool(m.buy(0)["ok"]), "Y vuelve a vender con el reloj a cero")
	_gs.play_time += 90000.0
	m.get_offers()
	_ok.call(m.seconds_left() == 1800.0 and m._round == 2, "Tras mucho tiempo sin mirar solo cambia una vez")


func _market_saves() -> void:
	_start(6)
	var m: BizarreMarket = _gs.bizarre_market
	m.get_offers()
	m.buy(0)
	_gs.play_time += 700.0
	var sig: String = _sig()
	var saved: Dictionary = _json(_gs.to_dict())
	_reload(saved)
	_ok.call(_gs.bizarre_market.seconds_left() == 1100.0 and not _gs.bizarre_market.refresh_if_needed() and _sig() == sig, "Recargar conserva ofertas, compras y reloj")
	_gs.play_time += 1100.0
	_gs.bizarre_market.get_offers()
	var next: String = _sig()
	_reload(saved)
	_gs.play_time += 1100.0
	_gs.bizarre_market.get_offers()
	_ok.call(_sig() == next, "Recargar no cambia lo que vendrá")
	for bad: Variant in [null, "x", NAN, INF, -5, 1e15]:
		saved["bizarre_market"]["renew_at"] = bad
		_reload(saved)
		_ok.call(_gs.bizarre_market.get_offers().size() == 3 and _gs.bizarre_market.seconds_left() > 0.0 and _gs.bizarre_market.seconds_left() <= 1800.0, "Reloj ilegible (%s): nunca se queda cerrado" % [bad])
	# De la 0.13: mismas ofertas, reloj a estrenar
	saved = _json(_gs.to_dict())
	_start(6)
	_gs.begin_expedition()
	_gs.bizarre_market._round = _gs.expedition - 1
	_gs.bizarre_market._renew_at = 0.0
	_gs.bizarre_market.get_offers()
	_gs.bizarre_market.buy(0)
	sig = _sig()
	saved = _json(_gs.to_dict())
	var old: Dictionary = saved["bizarre_market"]
	old["v"] = 2
	old["stock_expedition"] = _gs.expedition
	old.erase("round")
	old.erase("renew_at")
	_reload(saved)
	_ok.call(not _gs.bizarre_market.refresh_if_needed() and _sig() == sig and _gs.bizarre_market.seconds_left() == 1800.0, "Una partida de la 0.13 conserva sus ofertas y empieza a contar")
	old["stock_expedition"] = int(_gs.expedition) - 1
	_reload(saved)
	_ok.call(_gs.bizarre_market.get_offers().size() == 3 and not _gs.bizarre_market.offers[0].sold, "Si eran de otra expedición, tanda nueva")


func _market_panel(tree: SceneTree) -> void:
	_start(6)
	var panel := ShopPanel.new()
	tree.root.add_child(panel)
	panel.open_panel()
	panel.set_tab(ShopPanel.Tab.BIZARRE)
	await tree.process_frame
	var tab: Button = panel._tab_btns[ShopPanel.Tab.BIZARRE]
	_ok.call(tab.text.contains("30:00"), "La pestaña enseña el reloj (%s)" % tab.text)
	_gs.play_time += 60.0
	await tree.process_frame
	_ok.call(tab.text.contains("29:00"), "Y corre con la tienda abierta (%s)" % tab.text)
	var sig: String = _sig()
	_gs.play_time += 1740.0
	await tree.process_frame
	await tree.process_frame
	_ok.call(_sig() != sig and tab.text.contains("30:00") and panel._status_label.text.contains("cambiar"), "Al acabarse, cambia a la vista")
	_ok.call(tab.get_theme_font("font").get_string_size(tab.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tab.get_theme_font_size("font_size")).x <= tab.size.x, "El reloj cabe en la pestaña")
	panel.close_panel()
	panel.queue_free()
	await tree.process_frame
