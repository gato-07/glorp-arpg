extends RefCounted
## Pruebas del mercader: venta, venta múltiple, recompra, variedad en 200 semillas,
## Mercado bizarro (3 ofertas, exclusivos fuera de 5000 tiradas), anti-ganancia infinita,
## guardado tolerante e interfaz de tres pestañas dentro del marco.


func run(tree: SceneTree, check: Callable) -> void:
	var gs: Node = tree.root.get_node("GameState")
	_test_sell_and_buyback(gs, check)
	_test_bulk_sell_exclusions(gs, check)
	_test_full_inventory_atomicity(gs, check)
	_test_stock_variety_200_seeds(gs, check)
	_test_no_exclusives_in_5000_loot_rolls(check)
	_test_bizarre_market_offers(gs, check)
	_test_exclusive_consumables(gs, check)
	_test_no_infinite_profit(gs, check)
	_test_save_reload_and_legacy(gs, check)
	await _test_ui_three_tabs(tree, gs, check)
	gs.call("start_new_run", 777)


func _test_sell_and_buyback(gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 101)
	var shop: MerchantStock = gs.get("merchant")
	var inv: Inventory = gs.get("inventory")

	# Esquirlas y objetos de encargo: Bibb no los quiere (precio 0)
	var shard_slot: int = 3
	check.call(inv.get_item(shard_slot) != null and MerchantStock.sell_price(inv.get_item(shard_slot)) == 0, "Esquirlas tienen precio de venta 0")
	var shards_before: int = int(gs.get("shards"))
	var res_shard: Dictionary = shop.sell(shard_slot)
	check.call(not bool(res_shard["ok"]) and int(gs.get("shards")) == shards_before and inv.get_item(shard_slot) != null, "Vender Esquirlas se rechaza intacto")

	var quest_item := ItemInstance.new()
	var qd := ItemData.new()
	qd.id = "tmp_quest_test"
	qd.display_name = "Recibo Perdido"
	qd.category = GameEnums.ItemCategory.MATERIAL
	qd.quest = true
	quest_item.base_data = qd
	quest_item.display_name = qd.display_name
	inv.set_item(10, quest_item)
	check.call(MerchantStock.sell_price(quest_item) == 0 and not bool(shop.sell(10)["ok"]) and inv.get_item(10) == quest_item, "Objeto de encargo no se puede vender")
	inv.set_item(10, null)

	# Venta parcial de una pila de pociones
	var pots: ItemInstance = LootGenerator.create_instance("potion_hp", GameEnums.ItemRarity.COMMON, 1, 5)
	inv.set_item(12, pots)
	var unit: int = MerchantStock.sell_unit_price(pots)
	var before: int = int(gs.get("shards"))
	var part_res: Dictionary = shop.sell(12, 2)
	check.call(bool(part_res["ok"]) and int(part_res["quantity"]) == 2 and int(part_res["price"]) == unit * 2, "Venta parcial de pila cobra lo justo")
	check.call(inv.get_item(12) != null and inv.get_item(12).quantity == 3, "Quedan 3 unidades tras vender 2 de 5")
	check.call(int(gs.get("shards")) == before + unit * 2, "Saldo suma exactamente la venta parcial")

	# Recompra de la venta parcial al mismo precio
	var bb: Array[MerchantStock.BuybackEntry] = shop.get_buyback()
	check.call(bb.size() == 1 and bb[0].price == unit * 2 and bb[0].item.quantity == 2, "Recompra registra la venta parcial")
	var bb_res: Dictionary = shop.buyback_item(0)
	check.call(bool(bb_res["ok"]) and int(gs.get("shards")) == before and shop.get_buyback().is_empty(), "Recompra devuelve las 2 pociones al mismo precio")
	check.call(inv.get_item(12).quantity == 5 or _count_id(inv, "potion_hp") >= 8, "No se pierde ni duplica ninguna unidad al recomprar")

	# Límite de 8 recompras: vender 10 objetos conserva los últimos 8
	for i: int in range(10):
		var it: ItemInstance = LootGenerator.create_instance("copper_ring", GameEnums.ItemRarity.COMMON, 1, 1)
		it.display_name = "Anillo #%d" % i
		inv.set_item(20, it)
		shop.sell(20)
	var bb8: Array[MerchantStock.BuybackEntry] = shop.get_buyback()
	check.call(bb8.size() == MerchantStock.BUYBACK_LIMIT, "Recompra guarda exactamente las últimas 8 ventas (%d)" % bb8.size())
	check.call(bb8[0].item.display_name == "Anillo #9" and bb8[7].item.display_name == "Anillo #2", "Orden de recompra del más reciente al más antiguo")

	# Salir de expedición borra la recompra y renueva ofertas
	var old_sig: String = _stock_sig(shop)
	gs.call("begin_expedition")
	check.call(shop.get_buyback().is_empty(), "Salir de expedición limpia la cola de recompra")
	check.call(shop.refresh_if_needed() and _stock_sig(shop) != old_sig, "Salir de expedición renueva el género del mercader")


func _test_bulk_sell_exclusions(gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 102)
	var shop: MerchantStock = gs.get("merchant")
	var inv: Inventory = gs.get("inventory")
	var eq: Equipment = gs.get("equipment")
	for i: int in range(Inventory.CAPACITY):
		inv.set_item(i, null)

	# Cinturón (0..3): poner comunes/mágicos equipables + poción -> NO deben tocarse
	var belt_common: ItemInstance = LootGenerator.create_instance("iron_blade_1h", GameEnums.ItemRarity.COMMON, 1, 1)
	var belt_magic: ItemInstance = LootGenerator.create_instance("copper_ring", GameEnums.ItemRarity.MAGIC, 1, 1)
	var belt_pot: ItemInstance = LootGenerator.create_instance("potion_hp", GameEnums.ItemRarity.COMMON, 1, 3)
	inv.set_item(0, belt_common)
	inv.set_item(1, belt_magic)
	inv.set_item(2, belt_pot)

	# Mochila (4..39): mezcla de vendibles y protegidos
	var sell_c: ItemInstance = LootGenerator.create_instance("leather_belt", GameEnums.ItemRarity.COMMON, 2, 1)
	var sell_m: ItemInstance = LootGenerator.create_instance("wizard_hat", GameEnums.ItemRarity.MAGIC, 3, 1)
	var keep_rare: ItemInstance = LootGenerator.create_instance("horned_helm", GameEnums.ItemRarity.RARE, 3, 1)
	var keep_unique: ItemInstance = LootGenerator.create_instance("claws_1h", GameEnums.ItemRarity.UNIQUE, 3, 1)
	var keep_cons: ItemInstance = LootGenerator.create_instance("bomb_fire", GameEnums.ItemRarity.COMMON, 1, 4)
	var keep_shard: ItemInstance = LootGenerator.create_instance("glorp_shard", GameEnums.ItemRarity.COMMON, 1, 10)
	var keep_quest := ItemInstance.new()
	var qd := ItemData.new()
	qd.id = "tmp_quest_bulk"
	qd.display_name = "Llave de Encargo"
	qd.category = GameEnums.ItemCategory.ACCESSORY
	qd.quest = true
	keep_quest.base_data = qd
	keep_quest.display_name = qd.display_name
	keep_quest.rarity = GameEnums.ItemRarity.COMMON

	inv.set_item(4, sell_c)
	inv.set_item(5, sell_m)
	inv.set_item(6, keep_rare)
	inv.set_item(7, keep_unique)
	inv.set_item(8, keep_cons)
	inv.set_item(9, keep_shard)
	inv.set_item(10, keep_quest)

	var worn_main: ItemInstance = eq.get_item(GameEnums.EquipSlot.MAIN_HAND)
	var worn_chest: ItemInstance = eq.get_item(GameEnums.EquipSlot.CHEST)

	var expected_total: int = MerchantStock.sell_price(sell_c) + MerchantStock.sell_price(sell_m)
	var preview: Dictionary = shop.bulk_sell_preview()
	check.call(int(preview["count"]) == 2 and int(preview["total"]) == expected_total, "Vista previa de venta múltiple exacta (2 obj, %d ◆)" % expected_total)

	var shards_before: int = int(gs.get("shards"))
	var res: Dictionary = shop.sell_bulk_common_magic()
	check.call(bool(res["ok"]) and int(res["count"]) == 2 and int(res["total"]) == expected_total, "Venta múltiple cobra exactamente lo anunciado")
	check.call(int(gs.get("shards")) == shards_before + expected_total, "Saldo tras venta múltiple exacto")
	check.call(inv.get_item(4) == null and inv.get_item(5) == null, "Comunes y mágicos de la mochila vendidos")
	check.call(inv.get_item(0) == belt_common and inv.get_item(1) == belt_magic and inv.get_item(2) == belt_pot, "Cinturón (0..3) intacto")
	check.call(inv.get_item(6) == keep_rare and inv.get_item(7) == keep_unique, "Raros y únicos intactos")
	check.call(inv.get_item(8) == keep_cons and inv.get_item(9) == keep_shard and inv.get_item(10) == keep_quest, "Consumibles, Esquirlas y encargos intactos")
	check.call(eq.get_item(GameEnums.EquipSlot.MAIN_HAND) == worn_main and eq.get_item(GameEnums.EquipSlot.CHEST) == worn_chest, "Lo equipado intacto")


func _test_full_inventory_atomicity(gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 103)
	gs.set("shards", 5000)
	gs.get("defeated_bosses")["overworld"] = true
	var shop: MerchantStock = gs.get("merchant")
	var bm: BizarreMarket = gs.get("bizarre_market")
	var inv: Inventory = gs.get("inventory")

	# Vender algo para tener una recompra pendiente
	inv.set_item(15, LootGenerator.create_instance("ruby_ring", GameEnums.ItemRarity.RARE, 2, 1))
	shop.sell(15)
	check.call(shop.get_buyback().size() == 1, "Hay 1 objeto en recompra")

	# Llenar las 40 ranuras con objetos no apilables
	for i: int in range(Inventory.CAPACITY):
		inv.set_item(i, LootGenerator.create_instance("copper_ring", GameEnums.ItemRarity.COMMON, 1, 1))
	check.call(inv.find_free_slot() == -1, "Inventario lleno para prueba de atomicidad")

	var before_shards: int = int(gs.get("shards"))
	var bb_fail: Dictionary = shop.buyback_item(0)
	check.call(not bool(bb_fail["ok"]) and int(gs.get("shards")) == before_shards and shop.get_buyback().size() == 1, "Recompra con inventario lleno: atómica, no cobra ni borra")

	var offers: Array[MerchantStock.Offer] = shop.get_offers()
	var gear_idx: int = 2
	var buy_fail: Dictionary = shop.buy(gear_idx)
	check.call(not bool(buy_fail["ok"]) and int(gs.get("shards")) == before_shards and not offers[gear_idx].sold, "Compra normal con inventario lleno: atómica")

	var boffers: Array[BizarreMarket.Offer] = bm.get_offers()
	for i: int in range(boffers.size()):
		var o: BizarreMarket.Offer = boffers[i]
		if o.kind == BizarreMarket.Kind.EXCLUSIVE or o.kind == BizarreMarket.Kind.MYSTERY_BOX or o.kind == BizarreMarket.Kind.CURSED_BARGAIN:
			var r: Dictionary = bm.buy(i)
			check.call(not bool(r["ok"]) and int(gs.get("shards")) == before_shards and not o.sold, "Mercado bizarro (%d) con inventario lleno: atómico" % o.kind)
		elif o.kind == BizarreMarket.Kind.PACT and o.pact_mode == "hp":
			var hp_before: float = gs.get("computed_stats").max_hp
			var r: Dictionary = bm.buy(i)
			check.call(not bool(r["ok"]) and is_equal_approx(gs.get("computed_stats").max_hp, hp_before) and not o.sold, "Pacto de sangre con inventario lleno: no quita vida")


func _test_stock_variety_200_seeds(gs: Node, check: Callable) -> void:
	var all_ok: bool = true
	var fail_reason: String = ""
	var trees: Array[String] = ["cleric", "mage", "warlock", "engineer", "ninja", "orc"]
	for s: int in range(200):
		gs.call("start_new_run", 1000 + s)
		gs.set("level", 1 + (s % 12))
		var tree_id: String = trees[s % trees.size()]
		var st: SkillTreeState = gs.get("skill_tree")
		st.unspent_skill_points = 5
		var tdef: SkillTreeDefinition = SkillTreeDatabase.get_tree(tree_id)
		if tdef != null and not tdef.nodes.is_empty():
			st.ranks[tdef.nodes[0].id] = 3
		var offers: Array[MerchantStock.Offer] = gs.get("merchant").get_offers()
		var gear: int = 0
		var cons_ids: Dictionary = {}
		var bombs: int = 0
		var weapon_styles: Dictionary = {}
		var armors: int = 0
		var accessories: int = 0
		var offhands: int = 0
		var bargains: int = 0
		var wieldable_weapons: int = 0
		var affinity_matches: int = 0
		for o: MerchantStock.Offer in offers:
			var it: ItemInstance = o.item
			if it.is_consumable():
				cons_ids[it.base_data.id] = true
				if it.base_data.use_effect == "bomb":
					bombs += 1
			else:
				gear += 1
				if o.bargain:
					bargains += 1
				if it.base_data.affinity_tree == tree_id:
					affinity_matches += 1
				if it.base_data.category == GameEnums.ItemCategory.WEAPON:
					if it.base_data.handedness == GameEnums.WeaponHandedness.OFFHAND_ONLY:
						offhands += 1
					else:
						weapon_styles[it.base_data.attack_style] = true
						if it.level_block(int(gs.get("level"))) == "":
							wieldable_weapons += 1
				elif it.base_data.category == GameEnums.ItemCategory.ARMOR:
					armors += 1
				elif it.base_data.category == GameEnums.ItemCategory.ACCESSORY:
					accessories += 1
		if gear < 10 or gear > 14:
			all_ok = false; fail_reason = "seed %d: gear=%d" % [s, gear]; break
		if weapon_styles.size() < 3:
			all_ok = false; fail_reason = "seed %d: styles=%d" % [s, weapon_styles.size()]; break
		if armors < 3 or accessories < 2 or offhands < 1:
			all_ok = false; fail_reason = "seed %d: arm=%d acc=%d off=%d" % [s, armors, accessories, offhands]; break
		if cons_ids.size() < 4 or cons_ids.size() > 6 or bombs < 1:
			all_ok = false; fail_reason = "seed %d: cons=%d bombs=%d" % [s, cons_ids.size(), bombs]; break
		if bargains != 1:
			all_ok = false; fail_reason = "seed %d: bargains=%d" % [s, bargains]; break
		if wieldable_weapons < 1:
			all_ok = false; fail_reason = "seed %d: sin arma empuñable" % s; break
		if affinity_matches < 1:
			all_ok = false; fail_reason = "seed %d: sin afinidad con %s" % [s, tree_id]; break
	check.call(all_ok, "Variedad garantizada en 200 semillas" + ("" if all_ok else " (%s)" % fail_reason))


func _test_no_exclusives_in_5000_loot_rolls(check: Callable) -> void:
	var excl_set: Dictionary = {}
	for id: String in ItemCatalogExtra.BIZARRE_EXCLUSIVES:
		excl_set[id] = true
	check.call(excl_set.size() >= 8 and excl_set.size() <= 10, "Entre 8 y 10 exclusivos del Mercado bizarro (%d)" % excl_set.size())
	for d: ItemData in ItemDatabase.get_equippable_pool():
		check.call(not excl_set.has(d.id), "Exclusivo %s fuera de get_equippable_pool" % d.id)
	for d: ItemData in ItemDatabase.get_consumable_pool():
		check.call(not excl_set.has(d.id), "Exclusivo %s fuera de get_consumable_pool" % d.id)

	var rng := RandomNumberGenerator.new()
	rng.seed = 20265000
	var leaked: String = ""
	var tiers: Array[String] = ["normal", "champion", "chest", "boss"]
	for i: int in range(5000):
		var it: ItemInstance = LootGenerator.generate_item(1 + (i % 15), -1 if i % 5 != 0 else GameEnums.ItemRarity.UNIQUE, rng, {}, 1 + (i % 6))
		if it != null and it.base_data != null and excl_set.has(it.base_data.id):
			leaked = it.base_data.id
			break
		for drop: ItemInstance in LootGenerator.roll_enemy_drops(tiers[i % tiers.size()], 1 + (i % 15), rng, {}, 1 + (i % 6)):
			if drop != null and drop.base_data != null and excl_set.has(drop.base_data.id):
				leaked = drop.base_data.id
				break
		if leaked != "":
			break
	check.call(leaked == "", "Ningún exclusivo aparece en 5000 tiradas de botín" + ("" if leaked == "" else " (salió %s)" % leaked))


func _test_bizarre_market_offers(gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 303)
	var bm: BizarreMarket = gs.get("bizarre_market")
	check.call(not BizarreMarket.is_unlocked(), "Mercado bizarro bloqueado antes del primer jefe")
	var locked_res: Dictionary = bm.buy(0)
	check.call(not bool(locked_res["ok"]) and bool(locked_res["locked"]), "No deja comprar mientras está cerrado")

	gs.get("defeated_bosses")["overworld"] = true
	check.call(BizarreMarket.is_unlocked(), "Mercado bizarro se desbloquea tras el primer jefe")

	var tested_hp_pact: bool = false
	var tested_item_pact: bool = false
	var tested_excl: bool = false
	var tested_box: bool = false
	var tested_reforge: bool = false
	var tested_cursed: bool = false

	for exp_i: int in range(60):
		gs.play_time += BizarreMarket.RESTOCK
		gs.set("shards", 5000)
		var inv: Inventory = gs.get("inventory")
		for k: int in range(4, Inventory.CAPACITY):
			inv.set_item(k, null)
		var offers: Array[BizarreMarket.Offer] = bm.get_offers()
		if exp_i == 0:
			check.call(offers.size() == 3, "Mercado bizarro tiene 3 ofertas (%d)" % offers.size())
			check.call(not bm.refresh_if_needed(), "Mercado bizarro no renueva antes de tiempo")
			gs.call("begin_expedition")
			check.call(not bm.refresh_if_needed(), "Salir de expedición no renueva el Mercado bizarro")
		for idx: int in range(offers.size()):
			var o: BizarreMarket.Offer = offers[idx]
			match o.kind:
				BizarreMarket.Kind.EXCLUSIVE:
					if not tested_excl:
						var prev_sh: int = int(gs.get("shards"))
						var r: Dictionary = bm.buy(idx)
						check.call(bool(r["ok"]) and int(gs.get("shards")) == prev_sh - o.price and o.sold, "Exclusivo se compra y cobra exacto")
						check.call(ItemCatalogExtra.BIZARRE_EXCLUSIVES.has((r["item"] as ItemInstance).base_data.id), "Exclusivo entrega un objeto exclusivo real")
						check.call(o.price == 700, "El exclusivo cuesta 700 a nivel 1 (%d)" % o.price)
						tested_excl = true
				BizarreMarket.Kind.MYSTERY_BOX:
					if not tested_box:
						var prev_sh: int = int(gs.get("shards"))
						var r: Dictionary = bm.buy(idx)
						var got: ItemInstance = r.get("item") as ItemInstance
						check.call(bool(r["ok"]) and got != null and got.base_data.id == o.box_base_id, "Caja sorpresa entrega la base anunciada")
						check.call(got.rarity >= GameEnums.ItemRarity.MAGIC and int(gs.get("shards")) == prev_sh - o.price and o.sold, "Caja sorpresa revela rareza >= Mágico y cobra")
						tested_box = true
				BizarreMarket.Kind.PACT:
					if o.pact_mode == "hp" and not tested_hp_pact:
						var prev_sh: int = int(gs.get("shards"))
						var prev_hp: float = gs.get("computed_stats").max_hp
						var r: Dictionary = bm.buy(idx)
						check.call(bool(r["ok"]) and int(gs.get("shards")) == prev_sh and gs.get("computed_stats").max_hp < prev_hp - 5.0 and o.sold, "Pacto de sangre no cobra Esquirlas y baja vida máxima temporal")
						gs.call("_process", BizarreMarket.PACT_DURATION + 2.0)
						check.call(absf(gs.get("computed_stats").max_hp - prev_hp) < 1.0, "Al caducar el pacto la vida máxima se recupera")
						tested_hp_pact = true
					elif o.pact_mode == "item" and not tested_item_pact:
						var sac: ItemInstance = LootGenerator.create_instance("wizard_hat", GameEnums.ItemRarity.RARE, 3, 1)
						inv.set_item(25, sac)
						var prev_sh: int = int(gs.get("shards"))
						var r: Dictionary = bm.buy(idx, 25)
						check.call(bool(r["ok"]) and int(gs.get("shards")) == prev_sh - o.price and o.price == 315 and inv.get_item(25) != sac and inv.get_item(25) == r["item"], "Pacto de trueque cobra y sustituye el Raro por el exclusivo")
						tested_item_pact = true
				BizarreMarket.Kind.REFORGE:
					if not tested_reforge:
						var target: ItemInstance = LootGenerator.create_instance("horned_helm", GameEnums.ItemRarity.RARE, 5, 1)
						inv.set_item(26, target)
						var before_sig: String = BizarreMarket._affix_signature(target)
						var prev_sh: int = int(gs.get("shards"))
						var r: Dictionary = bm.buy(idx, 26)
						check.call(bool(r["ok"]) and int(gs.get("shards")) == prev_sh - o.price and o.sold, "Reforja cobra y se agota")
						check.call(target.rarity == GameEnums.ItemRarity.RARE and target.affixes.size() >= 3 and BizarreMarket._affix_signature(target) != before_sig, "Reforja cambia los afijos del Raro")
						tested_reforge = true
				BizarreMarket.Kind.CURSED_BARGAIN:
					if not tested_cursed:
						var has_neg: bool = false
						for l: String in o.item.get_total_bonuses().get_summary_lines():
							if l.begins_with("-"):
								has_neg = true
						check.call(has_neg and o.warning_text != "", "El saldo tiene pega real y advertencia visible")
						check.call(o.price > MerchantStock.sell_price(o.item), "El saldo cuesta más que su precio de venta")
						var r: Dictionary = bm.buy(idx)
						check.call(bool(r["ok"]) and o.sold, "El saldo se compra correctamente")
						tested_cursed = true
		if tested_excl and tested_box and tested_hp_pact and tested_item_pact and tested_reforge and tested_cursed:
			break

	check.call(tested_excl and tested_box and tested_hp_pact and tested_item_pact and tested_reforge and tested_cursed, "Se probaron los 6 tipos/variantes de ofertas bizarras")

	# Equilibrio: ningún exclusivo equipable supera al mejor único normal de su nivel en suma de stats
	var best_unique_score: float = 0.0
	for t: Dictionary in ItemDatabase.get_unique_templates():
		var u: ItemInstance = LootGenerator.create_instance(str(t["base_id"]), GameEnums.ItemRarity.UNIQUE, 8)
		best_unique_score = maxf(best_unique_score, _power_score(u.get_total_bonuses()))
	for id: String in BizarreMarket.EXCLUSIVE_GEAR_IDS:
		var ex: ItemInstance = BizarreMarket.create_exclusive_item(id, 8)
		check.call(_power_score(ex.get_total_bonuses()) <= best_unique_score, "Exclusivo %s no supera al mejor único (%.1f <= %.1f)" % [id, _power_score(ex.get_total_bonuses()), best_unique_score])


func _test_exclusive_consumables(gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 304)
	var inv: Inventory = gs.get("inventory")
	gs.set("current_shield", 0.0)
	var armor_before: float = gs.get("computed_stats").armor
	inv.set_item(30, BizarreMarket.create_exclusive_item("bizarre_warranty_scroll", 1, 1))
	check.call(bool(gs.call("use_consumable_from_inventory", 30)), "Póliza de Garantía se usa")
	check.call(float(gs.get("current_shield")) > 20.0 and gs.get("computed_stats").armor > armor_before + 30.0, "Póliza da escudo y blindaje")

	var speed_before: float = gs.get("computed_stats").move_speed
	inv.set_item(31, BizarreMarket.create_exclusive_item("bizarre_glorp_cola", 1, 1))
	check.call(bool(gs.call("use_consumable_from_inventory", 31)) and gs.get("computed_stats").move_speed > speed_before + 15.0, "Refresco de Glorp 2711 acelera")


func _test_no_infinite_profit(gs: Node, check: Callable) -> void:
	# 1) Ninguna oferta de la tienda normal ni ganga ni mercado bizarro se revende con ganancia
	for lvl: int in [1, 10, 25]:
		gs.call("start_new_run", 500 + lvl)
		gs.set("level", lvl)
		gs.get("defeated_bosses")["overworld"] = true
		gs.call("discover_zone", "dungeon_boss")
		for o: MerchantStock.Offer in gs.get("merchant").get_offers():
			var sp: int = MerchantStock.sell_price(o.item)
			check.call(sp < o.price, "Tienda N%d %s: vender (%d) < comprar (%d)" % [lvl, o.item.display_name, sp, o.price])
		for bo: BizarreMarket.Offer in gs.get("bizarre_market").get_offers():
			if bo.price > 0 and bo.item != null:
				var sp: int = MerchantStock.sell_price(bo.item)
				check.call(sp < bo.price, "Bizarro N%d %s: vender (%d) < comprar (%d)" % [lvl, bo.title, sp, bo.price])

	# 2) Dispensador: 600 tiradas a niveles 1, 15 y 40 siempre pierden Esquirlas
	for lvl: int in [1, 15, 40]:
		gs.call("start_new_run", 600 + lvl)
		gs.set("level", lvl)
		gs.call("discover_zone", "dungeon_boss")
		var spent: int = 0
		var returned: int = 0
		for _i: int in range(600):
			var cost: int = MerchantStock.dispenser_price(lvl)
			gs.set("shards", cost)
			gs.get("inventory").set_item(39, null)
			var r: Dictionary = gs.call("gamble_bizarre_item")
			if bool(r["ok"]):
				spent += cost
				returned += MerchantStock.sell_price(r["item"] as ItemInstance)
				gs.get("inventory").set_item(39, null)
		check.call(spent > 0 and returned < spent, "Dispensador N%d nunca da ganancia (%d recuperadas de %d gastadas)" % [lvl, returned, spent])


func _test_save_reload_and_legacy(gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 707)
	gs.set("shards", 2000)
	gs.get("defeated_bosses")["overworld"] = true
	var shop: MerchantStock = gs.get("merchant")
	var bm: BizarreMarket = gs.get("bizarre_market")
	shop.get_offers()
	bm.get_offers()
	gs.get("inventory").set_item(22, LootGenerator.create_instance("ruby_ring", GameEnums.ItemRarity.RARE, 4, 1))
	shop.sell(22)
	bm.buy(0)

	var stock_before: String = _stock_sig(shop)
	var bm_before: String = JSON.stringify(bm.to_dict())
	var bb_before: int = shop.get_buyback().size()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(gs.call("to_dict"))) as Dictionary

	gs.call("start_new_run", 999)
	gs.call("load_dict", saved)
	var shop2: MerchantStock = gs.get("merchant")
	var bm2: BizarreMarket = gs.get("bizarre_market")
	check.call(not shop2.refresh_if_needed() and _stock_sig(shop2) == stock_before, "Recargar no renueva la tienda")
	check.call(not bm2.refresh_if_needed() and JSON.stringify(bm2.to_dict()) == bm_before, "Recargar no renueva el Mercado bizarro")
	check.call(shop2.get_buyback().size() == bb_before and shop2.get_buyback()[0].item.base_data.id == "ruby_ring", "Recompra sobrevive al guardado y recarga")

	# Partida antigua sin buyback, stock_expedition ni bizarre_market
	var legacy: Dictionary = saved.duplicate(true)
	legacy.erase("bizarre_market")
	var old_m: Dictionary = legacy["merchant"] as Dictionary
	old_m.erase("buyback")
	old_m.erase("stock_expedition")
	old_m.erase("buyback_expedition")
	old_m.erase("v")
	gs.call("load_dict", legacy)
	check.call(gs.get("merchant").get_buyback().is_empty() and gs.get("merchant").refresh_if_needed(), "Partida de precios viejos: las ofertas de Bibb se renuevan")
	check.call(gs.get("bizarre_market").get_offers().size() == 3, "Partida antigua inicializa Mercado bizarro limpio")

	# Datos corruptos tolerados sin fallar
	var corrupt: Dictionary = {"run_seed": 12, "merchant": {"offers": ["roto", {}], "buyback": "mal"}, "bizarre_market": {"offers": [42, {"kind": 99}]}}
	gs.call("load_dict", corrupt)
	check.call(gs.get("merchant").get_offers().size() >= 16 and gs.get("bizarre_market").get_offers().size() == 3, "Guardado corrupto se recupera sin errores")


func _test_ui_three_tabs(tree: SceneTree, gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 808)
	gs.set("shards", 900)
	gs.set("level", 2)
	var inv: Inventory = gs.get("inventory")
	# Arma con más nivel que el jugador para comprobar marca roja level_block
	var hi_weapon: ItemInstance = LootGenerator.create_instance("war_axe_orc_2h", GameEnums.ItemRarity.RARE, 8, 1)
	inv.set_item(5, hi_weapon)
	inv.set_item(6, LootGenerator.create_instance("copper_ring", GameEnums.ItemRarity.COMMON, 1, 1))

	var panel := ShopPanel.new()
	tree.root.add_child(panel)
	panel.open_panel()
	await tree.process_frame
	await tree.process_frame

	var screen := Rect2(0.0, 0.0, 640.0, 360.0)
	check.call(panel.size.y <= 273.0 and screen.encloses(panel.get_global_rect()), "ShopPanel cabe en 640x360 y <= 273 px (%s)" % str(panel.size))
	check.call(_all_inside(panel), "Pestaña Comprar: nada se sale del panel")

	# Pestaña Vender: confirmación de Raro (segundo clic) + aviso rojo de level_block
	panel.set_tab(ShopPanel.Tab.SELL)
	panel._sell_slot = 5
	panel.refresh()
	await tree.process_frame
	await tree.process_frame
	check.call(_all_inside(panel), "Pestaña Vender (Mochila): nada se sale del panel")
	check.call(panel._warning_label.visible and panel._warning_label.text.contains("nivel 8"), "Vender muestra aviso rojo de level_block")

	# Primer clic sobre Raro pide confirmación; segundo clic vende
	panel._on_action_pressed()
	await tree.process_frame
	check.call(inv.get_item(5) == hi_weapon and panel._confirm_sell_slot == 5, "Raro pide confirmación al primer clic")
	panel._on_action_pressed()
	await tree.process_frame
	check.call(inv.get_item(5) == null and gs.get("merchant").get_buyback().size() == 1, "Segundo clic confirma y vende el Raro")

	# Sub-vista Recompra
	panel._sell_sub_buyback = true
	panel.refresh()
	await tree.process_frame
	await tree.process_frame
	check.call(_all_inside(panel), "Pestaña Vender (Recompra): nada se sale del panel")

	# Mercado bizarro bloqueado -> cartel cerrado
	panel.set_tab(ShopPanel.Tab.BIZARRE)
	await tree.process_frame
	await tree.process_frame
	check.call(_all_inside(panel), "Mercado bizarro (bloqueado): nada se sale del panel")
	check.call(panel._action_btn.disabled, "Botón deshabilitado cuando Mercado bizarro está cerrado")

	# Mercado bizarro desbloqueado
	gs.get("defeated_bosses")["overworld"] = true
	panel.refresh()
	await tree.process_frame
	await tree.process_frame
	check.call(_all_inside(panel), "Mercado bizarro (abierto): nada se sale del panel")
	check.call(not panel._action_btn.disabled, "Mercado bizarro abierto permite interactuar")

	panel.close_panel()
	panel.free()
	await tree.process_frame


func _all_inside(panel: Control) -> bool:
	var outer: Rect2 = panel.get_global_rect().grow(1.5)
	return _check_children_inside(panel, outer)


func _check_children_inside(node: Node, outer: Rect2) -> bool:
	for child: Node in node.get_children():
		if child is Control and (child as Control).is_visible_in_tree():
			var ctrl: Control = child as Control
			# Los hijos dentro de un ScrollContainer pueden extenderse más allá en altura porque el ScrollContainer los recorta.
			if not (node is ScrollContainer) and ctrl.size.x > 0.0 and ctrl.size.y > 0.0:
				if not outer.encloses(ctrl.get_global_rect()):
					printerr("Fuera de panel: %s (%s vs %s)" % [ctrl.name, str(ctrl.get_global_rect()), str(outer)])
					return false
			if not (ctrl is ScrollContainer) and not _check_children_inside(ctrl, outer):
				return false
	return true


func _stock_sig(shop: MerchantStock) -> String:
	var out: String = ""
	for o: MerchantStock.Offer in shop.get_offers():
		out += "%s:%d:%s|" % [o.item.display_name, o.price, str(o.bargain)]
	return out


func _count_id(inv: Inventory, id: String) -> int:
	var total: int = 0
	for it: ItemInstance in inv.slots:
		if it != null and it.base_data.id == id:
			total += it.quantity
	return total


func _power_score(sb: StatBlock) -> float:
	return float(sb.strength + sb.dexterity + sb.vitality + sb.intelligence + sb.white_magic + sb.dark_magic + sb.bizarre_tech) * 2.5 \
		+ sb.flat_hp * 0.25 + sb.flat_mana * 0.25 + sb.flat_armor * 0.5 \
		+ (sb.flat_physical_damage + sb.flat_white_damage + sb.flat_dark_damage + sb.flat_tech_damage) * 1.5 \
		+ (sb.crit_chance_bonus + sb.attack_speed_bonus + sb.life_leech_bonus + sb.tech_proc_bonus + sb.cooldown_reduction_bonus) * 120.0 \
		+ sb.move_speed_bonus * 0.5 + (sb.res_physical + sb.res_white + sb.res_dark + sb.res_tech) * 50.0
