extends RefCounted
## Precios de la v0.8: Bibb, mercado bizarro de tres ofertas al nivel del jugador, dispensador y lugares.

const R := GameEnums.ItemRarity
const K := BizarreMarket.Kind

var _gs: Node = null
var _ok: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_gs = tree.root.get_node("GameState")
	_ok = check
	# Un fotograma entre bloque y bloque: cada uno llena la cola de avisos diferidos
	for step: Callable in [_prices, _sell_table, _bibb_stock, _bibb_fishing, _bibb_saves, _three_offers, _market_prices, _level_up, _barter, _box_odds, _market_saves, _no_resale, _dispenser.bind(tree), _places]:
		step.call()
		await tree.process_frame
	await _panel(tree)
	_gs.call("start_new_run", 777)


func _start(seed_value: int, level: int = 1, zone: String = "") -> void:
	_gs.call("start_new_run", seed_value)
	_gs.set("level", level)
	_gs.get("defeated_bosses")["overworld"] = true
	if zone != "":
		_gs.call("discover_zone", zone)


func _market() -> BizarreMarket:
	return _gs.get("bizarre_market")


func _shop() -> MerchantStock:
	return _gs.get("merchant")


## Avanza expediciones hasta que sale una oferta que cumpla; devuelve su posición.
func _find(test: Callable) -> int:
	for i: int in range(200):
		_gs.play_time += BizarreMarket.RESTOCK
		var offers: Array[BizarreMarket.Offer] = _market().get_offers()
		for k: int in range(offers.size()):
			if test.call(offers[k]):
				return k
	return -1


func _json(d: Dictionary) -> Dictionary:
	return JSON.parse_string(JSON.stringify(d)) as Dictionary


func _prices() -> void:
	var want: Dictionary = {R.COMMON: [30, 59], R.MAGIC: [75, 147], R.RARE: [240, 470], R.UNIQUE: [800, 1568]}
	for rarity: int in want:
		var got: Array = [1, 9].map(func(l: int) -> int: return MerchantStock.price_for(LootGenerator.create_instance("copper_ring", rarity, l)))
		_ok.call(got == want[rarity], "Precio de Bibb a niveles 1 y 9: %s" % [got])
	_ok.call(MerchantStock.potion_price(1) == 8 and MerchantStock.potion_price(9) == 11 and MerchantStock.potion_price(14) <= 15, "Una poción nunca es un lujo")
	var pot: ItemInstance = LootGenerator.create_instance("potion_hp")
	var twin: ItemInstance = LootGenerator.create_instance("potion_rejuv")
	_ok.call(MerchantStock.price_for(pot, 9) == 11 and MerchantStock.price_for(twin, 1) == 19 and MerchantStock.price_for(twin, 9) == 27, "Los consumibles suben con el jugador")


## Copia de la fórmula de la v0.7: lo que Bibb paga no se ha movido.
func _sell_table() -> void:
	var old: Dictionary = {R.COMMON: 12, R.MAGIC: 24, R.RARE: 55, R.UNIQUE: 120}
	var same: bool = true
	for rarity: int in old:
		for level: int in range(1, 31):
			var was: int = maxi(1, int(int(round(float(old[rarity]) * (1.0 + 0.05 * float(mini(level, 12) - 1)))) * 0.2))
			same = same and MerchantStock.sell_price(LootGenerator.create_instance("copper_ring", rarity, level)) == was
	_ok.call(same, "Bibb paga por el equipo lo mismo que antes")
	_gs.set("level", 14)
	_ok.call(MerchantStock.sell_price(LootGenerator.create_instance("potion_hp", R.COMMON, 1, 3)) == 3 and MerchantStock.sell_price(LootGenerator.create_instance("elixir_focus")) == 3, "Y por los consumibles, también")


func _bibb_stock() -> void:
	var rares: int = 0
	var worst: int = 0
	var bad: Array[String] = []
	for s: int in range(400):
		_start(3000 + s, 1 + s % 14, ["overworld", "crystal_glacier", "dungeon_boss"][s % 3])
		var want: int = maxi(1, MerchantStock.gear_level() - 1)
		var here: int = 0
		for o: MerchantStock.Offer in _shop().get_offers():
			if o.item.is_consumable():
				continue
			here += int(o.item.rarity == R.RARE)
			if o.item.rarity > R.RARE or o.item.item_level != want or (o.bargain and o.item.rarity == R.RARE):
				bad.append("%d: %s nv %d (%d)" % [s, o.item.display_name, o.item.item_level, want])
		rares += here
		worst = maxi(worst, here)
	_ok.call(bad.is_empty(), "Bibb vende un nivel por debajo, sin únicos ni rebajas en raros %s" % [bad.slice(0, 4)])
	_ok.call(worst == 1 and rares > 100 and rares < 180, "Como mucho un raro por visita, en torno al 35 %% (%d de 400)" % rares)


## Salir y entrar, o repetir jefe, no vuelve a tirar el escaparate.
func _bibb_fishing() -> void:
	_start(5100, 6, "crystal_glacier")
	var case: Callable = func() -> MerchantStock.Offer:
		return _shop().get_offers().filter(func(o: MerchantStock.Offer) -> bool: return o.showcase)[0]
	var first: MerchantStock.Offer = case.call()
	var same: bool = true
	for i: int in range(30):
		_gs.call("begin_expedition")
		_shop().notify_boss_defeated()
		_gs.get("skill_tree").ranks["mage_bolt"] = 1 + i % 3
		same = same and case.call() == first and _shop().offers.size() == MerchantStock.GEAR_COUNT + MerchantStock.CONSUMABLE_COUNT
	_ok.call(same, "El escaparate no se pesca entrando y saliendo")
	first.sold = true
	_gs.call("load_dict", _json(_gs.call("to_dict")))
	_gs.call("begin_expedition")
	_ok.call(case.call().sold and case.call().item.display_name == first.item.display_name, "Vendido, sigue vendido aunque se recargue")
	_gs.set("level", 7)
	_ok.call(not case.call().sold, "Al subir de nivel hay escaparate nuevo")
	var before: MerchantStock.Offer = case.call()
	_gs.get("defeated_bosses")["ashen_foundry"] = true
	_shop().notify_boss_defeated()
	_ok.call(case.call() != before, "Y al vencer a un jefe por primera vez")
	_gs.set("shards", 9999)
	_gs.set("level", 8)
	_ok.call(not bool(_shop().buy(2)["ok"]) and int(_gs.get("shards")) == 9999, "No se compra género de antes de subir de nivel")


func _bibb_saves() -> void:
	_start(5200, 9, "crystal_glacier")
	_shop().get_offers()
	var saved: Dictionary = _json(_gs.call("to_dict"))
	for od: Dictionary in saved["merchant"]["offers"]:
		od["price"] = 1
	var cheap: Dictionary = saved.duplicate(true)
	_gs.call("load_dict", cheap)
	_ok.call(_shop().get_offers().all(func(o: MerchantStock.Offer) -> bool: return o.price == (o.price if o.bargain else MerchantStock.price_for(o.item)) and o.price > 5), "El precio guardado no cuenta")
	saved["merchant"].erase("v")
	_gs.call("load_dict", saved)
	_ok.call(_shop().offers.is_empty() and _shop().get_offers().size() == MerchantStock.GEAR_COUNT + MerchantStock.CONSUMABLE_COUNT, "Las ofertas de otra versión se renuevan")


func _three_offers() -> void:
	_start(6000, 5)
	var pairs: Dictionary = {}
	var kinds: Dictionary = {}
	var fine: bool = true
	for i: int in range(200):
		_gs.play_time += BizarreMarket.RESTOCK
		var o: Array[BizarreMarket.Offer] = _market().get_offers()
		fine = fine and o.size() == 3 and o[0].kind == K.EXCLUSIVE and o[1].kind != K.EXCLUSIVE and o[2].kind != K.EXCLUSIVE and o[1].kind != o[2].kind
		if not fine:
			break
		pairs[[mini(o[1].kind, o[2].kind), maxi(o[1].kind, o[2].kind)]] = true
		for k: int in [1, 2]:
			kinds[o[k].kind] = int(kinds.get(o[k].kind, 0)) + 1
	_ok.call(fine, "Tres ofertas: la exclusiva y dos distintas")
	_ok.call(pairs.size() == 6 and kinds.values().all(func(n: int) -> bool: return n > 70 and n < 130), "Salen las seis parejas, sin favoritos %s" % [kinds])


func _market_prices() -> void:
	var rows: Dictionary = {}
	for level: int in [1, 5, 9, 14, 40]:
		rows[level] = [BizarreMarket.price_of(K.EXCLUSIVE, level), BizarreMarket.price_of(K.MYSTERY_BOX, level), BizarreMarket.price_of(K.REFORGE, level), BizarreMarket.price_of(K.CURSED_BARGAIN, level), BizarreMarket.price_of(K.PACT, level, "item")]
	_ok.call(rows[1] == [700, 300, 170, 96, 315] and rows[9] == [1372, 588, 333, 188, 617], "Precios del mercado bizarro %s" % [rows])
	_ok.call(rows[40][0] > 2700 and rows[40][1] > 1150, "Sin topes que lo abaraten a niveles altos")
	# La queja del jugador: 536 Esquirlas a nivel 9 en la zona de lava
	_start(6100, 9, "ashen_foundry")
	var denied: Dictionary = {}
	for i: int in range(60):
		_gs.play_time += BizarreMarket.RESTOCK
		_gs.set("shards", 536)
		var offers: Array[BizarreMarket.Offer] = _market().get_offers()
		for k: int in range(3):
			if offers[k].item != null and offers[k].item.is_equippable() and offers[k].item.item_level != 9:
				denied["nivel"] = true
			if offers[k].kind == K.EXCLUSIVE or offers[k].kind == K.MYSTERY_BOX:
				var r: Dictionary = _market().buy(k)
				denied[offers[k].kind] = bool(denied.get(offers[k].kind, true)) and not bool(r["ok"]) and bool(r["poor"]) and int(_gs.get("shards")) == 536
	_ok.call(denied == {K.EXCLUSIVE: true, K.MYSTERY_BOX: true}, "Con 536 Esquirlas a nivel 9 no se compra la exclusiva ni la caja, y las piezas van al nivel del jugador %s" % [denied])


## Lo que identifica a una oferta aparte de su nivel.
func _face(o: BizarreMarket.Offer) -> Array:
	return [o.kind, o.box_base_id, o.box_seed, o.pact_mode, o.sold, o.item.base_data.id if o.item != null else "", o.item.display_name if o.item != null else "",
		o.item.affixes.map(func(a: AffixData) -> String: return a.id) if o.item != null else []]


func _level_up() -> void:
	var same: bool = true
	var scaled: bool = true
	var grown: int = 0
	for s: int in range(60):
		_start(6200 + s, 5, "crystal_glacier")
		_gs.set("shards", 99999)
		_market().get_offers()
		var sold_item: ItemInstance = null
		if s % 2 == 0:
			_market().buy(0)
			sold_item = _market().offers[0].item
		var before: Array = _market().offers.map(_face)
		var power: Array = _market().offers.map(func(o: BizarreMarket.Offer) -> float: return ItemScaling.worth(o.item.get_total_bonuses()) if o.item != null else 0.0)
		_gs.get("skill_tree").ranks["mage_bolt"] = 3 # otra escuela no cambia lo ya tirado
		if s % 3 == 0: # recargar a medias tampoco
			_gs.call("load_dict", _json(_gs.call("to_dict")))
		_gs.set("level", 9)
		var after: Array[BizarreMarket.Offer] = _market().get_offers()
		same = same and after.map(_face) == before
		for k: int in range(3):
			var o: BizarreMarket.Offer = after[k]
			if o.sold:
				same = same and o.item.item_level == sold_item.item_level
				continue
			scaled = scaled and o.price == BizarreMarket.price_of(o.kind, 9, o.pact_mode)
			if o.item != null and o.item.is_equippable():
				scaled = scaled and o.item.item_level == 9
				grown += int(ItemScaling.worth(o.item.get_total_bonuses()) > float(power[k]))
	_ok.call(same, "Subir de nivel no cambia de objeto, afijos ni vendidos")
	_ok.call(scaled and grown > 40, "Pieza y precio se ponen al nivel nuevo (%d mejoran)" % grown)
	_gs.set("level", 10)
	var had: int = int(_gs.get("shards"))
	_ok.call(not bool(_market().buy(1)["ok"]) and int(_gs.get("shards")) == had, "No se paga un precio que aún no se ha visto")


func _barter() -> void:
	_start(6300, 9, "crystal_glacier")
	var inv: Inventory = _gs.get("inventory")
	var idx: int = _find(func(o: BizarreMarket.Offer) -> bool: return o.is_barter())
	_ok.call(idx > 0, "Sale el pacto de trueque")
	var o: BizarreMarket.Offer = _market().offers[idx]
	_ok.call(o.price == 617 and not (o.tag + o.condition_text + o.blurb).to_lower().contains("sin esquirlas") and o.condition_text.contains("617") and o.condition_text.contains("nivel 7"), "Los textos dicen lo que pide")
	var low: ItemInstance = LootGenerator.create_instance("horned_helm", R.RARE, 6)
	var good: ItemInstance = LootGenerator.create_instance("horned_helm", R.RARE, 7)
	var flawed: ItemInstance = BizarreMarket._make_cursed(low.base_data, 5, -1, 9)
	inv.set_item(20, low)
	inv.set_item(21, good)
	inv.set_item(22, flawed)
	_ok.call(BizarreMarket.rare_slots_for(o) == [21], "Solo valen raros de nivel cercano y sin pega")
	_gs.set("shards", 5000)
	for slot: int in [20, 22, -1, 5]:
		_ok.call(not bool(_market().buy(idx, slot)["ok"]) and int(_gs.get("shards")) == 5000 and inv.get_item(20) == low and inv.get_item(22) == flawed and not o.sold, "Trueque rechazado sin cobrar (ranura %d)" % slot)
	_gs.set("shards", 616)
	var poor: Dictionary = _market().buy(idx, 21)
	_ok.call(not bool(poor["ok"]) and bool(poor["poor"]) and inv.get_item(21) == good and int(_gs.get("shards")) == 616, "Sin Esquirlas suficientes se conserva el Raro")
	_gs.set("shards", 617)
	var done: Dictionary = _market().buy(idx, 21)
	_ok.call(bool(done["ok"]) and int(_gs.get("shards")) == 0 and inv.get_item(21) == done["item"] and o.sold, "El trueque cobra Raro y Esquirlas a la vez")


func _box_odds() -> void:
	_start(6400, 9, "dungeon_boss")
	var box := BizarreMarket.Offer.new()
	box.kind = K.MYSTERY_BOX
	box.box_base_id = ItemDatabase.get_equippable_pool(1)[0].id
	box.price = 0
	var got: Dictionary = {R.MAGIC: 0, R.RARE: 0, R.UNIQUE: 0}
	var level_ok: bool = true
	for i: int in range(3000):
		box.box_seed = i * 7919
		box.sold = false
		_gs.get("inventory").set_item(30, null)
		var it: ItemInstance = _market()._buy_mystery_box(box)["item"]
		got[it.rarity] += 1
		level_ok = level_ok and it.item_level == 9
		for k: int in range(Inventory.CAPACITY):
			if _gs.get("inventory").get_item(k) == it:
				_gs.get("inventory").set_item(k, null)
	_ok.call(level_ok and absf(got[R.MAGIC] / 3000.0 - 0.70) < 0.03 and absf(got[R.RARE] / 3000.0 - 0.27) < 0.03 and absf(got[R.UNIQUE] / 3000.0 - 0.03) < 0.012, "Caja: 70 / 27 / 3 %s" % [got])
	_market()._describe(box)
	_ok.call(box.condition_text.contains("70 % Mágico · 27 % Raro · 3 % Único"), "Y así lo anuncia")


## Partida de la v0.7: cinco ofertas, textos y precios guardados, sin versión.
func _old_market(sold: Array[int]) -> Dictionary:
	var list: Array = []
	for kind: int in range(5):
		var e: Dictionary = {"kind": kind, "title": "Viejo", "tag": "", "condition": "", "warning": "", "price": 10, "sold": sold.has(kind), "box_base_id": "copper_ring", "box_slot": 0, "box_seed": 5, "pact_mode": "item" if kind == K.PACT else ""}
		if kind == K.EXCLUSIVE or kind == K.PACT:
			e["item"] = BizarreMarket.create_exclusive_item("stapler_1h", 4).to_dict()
		elif kind == K.CURSED_BARGAIN:
			e["item"] = LootGenerator.create_instance("horned_helm", R.RARE, 4).to_dict()
		list.append(e)
	return {"seed": 6500, "stock_expedition": int(_gs.get("expedition")), "offers": list}


func _market_saves() -> void:
	var cases: Array = [[], [K.EXCLUSIVE], [K.REFORGE], [K.EXCLUSIVE, K.PACT], [K.MYSTERY_BOX, K.PACT, K.REFORGE, K.CURSED_BARGAIN], [0, 1, 2, 3, 4]]
	for raw: Array in cases:
		var sold: Array[int] = []
		sold.assign(raw)
		_start(6500, 9, "ashen_foundry")
		_gs.call("begin_expedition")
		var saved: Dictionary = _gs.call("to_dict")
		saved["bizarre_market"] = _old_market(sold)
		_gs.call("load_dict", _json(saved))
		var offers: Array[BizarreMarket.Offer] = _market().get_offers()
		var extras: int = sold.filter(func(k: int) -> bool: return k != K.EXCLUSIVE).size()
		var still: int = offers.filter(func(o: BizarreMarket.Offer) -> bool: return o.sold and o.kind != K.EXCLUSIVE).size()
		_ok.call(offers.size() == 3 and offers[0].sold == sold.has(K.EXCLUSIVE) and still == mini(2, extras) and offers.all(func(o: BizarreMarket.Offer) -> bool: return o.price == BizarreMarket.price_of(o.kind, 9, o.pact_mode)), "Partida con 5 ofertas y vendidos %s: quedan 3, a precio nuevo" % [sold])
	_start(6600, 9)
	_market().get_offers()
	var now: Dictionary = _json(_gs.call("to_dict"))
	for e: Dictionary in now["bizarre_market"]["offers"]:
		e["price"] = 1
	_gs.call("load_dict", now)
	_ok.call(_market().get_offers()[0].price == 1372, "El precio guardado del mercado tampoco cuenta")


func _no_resale() -> void:
	var bad: Array[String] = []
	for level: int in [1, 2, 5, 9, 14, 30]:
		for s: int in range(12):
			_start(6700 + s, level, "dungeon_boss")
			for o: MerchantStock.Offer in _shop().get_offers():
				if MerchantStock.sell_price(o.item) >= o.price:
					bad.append("Bibb %d %s" % [level, o.item.display_name])
			for o: BizarreMarket.Offer in _market().get_offers():
				if o.item != null and MerchantStock.sell_price(o.item) >= maxi(1, o.price):
					bad.append("Mercado %d %s" % [level, o.title])
		var top: int = MerchantStock.sell_price(LootGenerator.create_instance("copper_ring", R.UNIQUE, level))
		if top >= MerchantStock.dispenser_price(level) or top >= BizarreMarket.price_of(K.MYSTERY_BOX, level):
			bad.append("Dispensador o caja a nivel %d" % level)
	_ok.call(bad.is_empty(), "Nada de lo comprado se revende con ganancia, ni lo del pacto gratis %s" % [bad.slice(0, 5)])
	_start(6800, 5)
	_gs.set("shards", 500)
	_gs.get("inventory").set_item(20, LootGenerator.create_instance("copper_ring", R.RARE, 5))
	_shop().sell(20)
	_shop().buyback_item(0)
	_ok.call(int(_gs.get("shards")) == 500, "La recompra ni gana ni pierde")


func _dispenser(tree: SceneTree) -> void:
	_ok.call([1, 5, 9, 14].map(func(l: int) -> int: return MerchantStock.dispenser_price(l)) == [45, 67, 88, 115], "Precio del dispensador")
	_start(6900, 9, "ashen_foundry")
	_gs.set("shards", 87)
	_ok.call(not bool(_gs.call("gamble_bizarre_item")["ok"]) and int(_gs.get("shards")) == 87, "Con una Esquirla menos no hay tirada")
	var rares: int = 0
	var level_ok: bool = true
	for i: int in range(1500):
		_gs.set("shards", 88)
		_gs.set("inventory", Inventory.new())
		var it: ItemInstance = _gs.call("gamble_bizarre_item")["item"]
		rares += int(it.rarity == R.RARE)
		level_ok = level_ok and it.item_level == MerchantStock.gear_level()
	_ok.call(int(_gs.get("shards")) == 0 and level_ok and rares > 105 and rares < 195, "Dispensador: cobra 88 a nivel 9 y da un raro de cada diez (%d de 1500)" % rares)
	var box := WorldInteractable.new()
	box.setup(WorldInteractable.Kind.DISPENSER, MerchantStock.dispenser_label(), "dispenser")
	tree.root.add_child(box)
	var before: String = box.label_text
	_gs.set("level", 10)
	EventBus.player_level_changed.emit(10, 0, 100, 0)
	_ok.call(before.contains("88") and box.label_text.contains("94"), "La etiqueta lleva el precio vivo (%s > %s)" % [before, box.label_text])
	box.free()


func _places() -> void:
	var bad: Array[String] = []
	for level: int in [1, 5, 9, 14]:
		var well: float = _mean(PoiCatalog.WELL_CHANGE) * _part(PoiCatalog.WELL_ODDS, "well_shards")
		var vend: float = _mean(PoiCatalog.VENDING_CHANGE) * _part(PoiCatalog.VENDING_ODDS, "vend_shards")
		if well >= PoiCatalog.well_price(level):
			bad.append("pozo %d" % level)
		for used: int in range(3):
			if vend >= PoiCatalog.vending_price(used, level):
				bad.append("máquina %d/%d" % [level, used])
		if _mean(PoiCatalog.REPAIR_REWARD) >= PoiCatalog.repair_price(level):
			bad.append("torreta %d" % level)
	_ok.call(bad.is_empty(), "Ningún lugar da de media más Esquirlas de las que pide %s" % [bad])
	_ok.call(PoiCatalog.well_price(1) == 24 and PoiCatalog.vending_price(0, 1) == 12 and PoiCatalog.repair_price(1) == 16 and PoiCatalog.well_price(9) == 47, "Los lugares cuestan el doble y suben con la zona")


func _mean(r: Vector2i) -> float:
	return float(r.x + r.y) * 0.5


func _part(odds: Dictionary, key: String) -> float:
	var total: int = 0
	for k: String in odds:
		total += int(odds[k])
	return float(odds[key]) / float(total)


func _panel(tree: SceneTree) -> void:
	_start(7000, 9, "ashen_foundry")
	_gs.set("shards", 536)
	var panel := ShopPanel.new()
	tree.root.add_child(panel)
	panel.open_panel()
	panel.set_tab(ShopPanel.Tab.BIZARRE)
	await tree.process_frame
	await tree.process_frame
	var list: Control = panel._left_content.get_child(0) as Control
	_ok.call(list.get_child_count() == 3 and is_equal_approx((list.get_child(2) as Control).get_rect().end.y, ShopPanel.CONTENT_HEIGHT), "Tres tarjetas que llenan la lista sin pasarse")
	_ok.call(panel._action_btn.text.contains("1372") and panel._action_btn.text.contains("Faltan 836"), "El botón dice lo que falta (%s)" % panel._action_btn.text)
	var cut: Array[String] = []
	for e: int in range(40):
		_gs.play_time += BizarreMarket.RESTOCK
		_gs.set("level", 14 if e % 2 == 0 else 40)
		for i: int in range(3):
			panel._bizarre_idx = i
			panel.refresh()
			await tree.process_frame
			for l: Node in panel._left_content.find_children("*", "Label", true, false):
				var lbl: Label = l as Label
				if lbl.get_global_rect().end.x > (lbl.get_parent() as Control).get_global_rect().end.x - 4.0:
					cut.append(lbl.text)
				if lbl.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT and lbl.get_theme_font("font").get_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, lbl.get_theme_font_size("font_size")).x > lbl.size.x:
					cut.append(lbl.text)
			if panel.size != ShopPanel.PANEL_SIZE:
				cut.append("panel %s: %s" % [panel.size, panel._action_btn.text])
	_ok.call(cut.is_empty(), "Ningún precio se corta ni ensancha el panel %s" % [cut.slice(0, 4)])
	# Sube de nivel con la tienda abierta: el panel enseña el precio nuevo antes de cobrar
	panel._bizarre_idx = 0
	_gs.set("level", 41)
	_gs.set("shards", 99999)
	panel._on_action_pressed()
	_ok.call(int(_gs.get("shards")) == 99999 and panel._action_btn.text.contains(str(BizarreMarket.price_of(K.EXCLUSIVE, 41))), "Primero se ve el precio nuevo, luego se cobra")
	panel.close_panel()
	panel.free()
