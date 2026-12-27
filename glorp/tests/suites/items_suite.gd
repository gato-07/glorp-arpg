extends RefCounted
## Catálogo, arte de objetos, consumibles y guardado de piezas.


func run(tree: SceneTree, check: Callable) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 4242)
	_catalog(check)
	_art(check)
	_round_trip(check)
	_slots(gs, check)
	_loot(check)
	_buffs(gs, check)
	await _world(tree, gs, check)
	gs.call("start_new_run", 777)


func _catalog(check: Callable) -> void:
	var names: Dictionary = {}
	var per_slot: Dictionary = {}
	for d: ItemData in ItemDatabase.get_all_items():
		names[d.display_name] = true
		if ItemDatabase.get_equippable_pool().has(d):
			per_slot[d.equip_slot] = int(per_slot.get(d.equip_slot, 0)) + 1
	check.call(names.size() == ItemDatabase.get_all_items().size(), "Nombres de objeto sin repetir")
	for slot: int in Equipment.new().slots:
		var key: int = GameEnums.EquipSlot.RING_1 if slot == GameEnums.EquipSlot.RING_2 else slot
		check.call(int(per_slot.get(key, 0)) >= 6, "Al menos 6 bases para %s" % GameEnums.slot_name(slot))
	var bases: Dictionary = {}
	for t: Dictionary in ItemDatabase.get_unique_templates():
		check.call(ItemDatabase.get_item_data(str(t["base_id"])) != null, "Base de %s" % t["display_name"])
		check.call((t["bonuses"] as StatBlock).get_summary_lines().size() >= 3, "Bonos de %s" % t["display_name"])
		bases[t["base_id"]] = true
	check.call(bases.size() == ItemDatabase.get_unique_templates().size(), "Un único por base")
	check.call(StatBlock.from_dict({"no_existe": 1}).to_dict().is_empty(), "StatBlock ignora claves desconocidas")
	for table: Array in [ItemCatalogExtra.WEAPONS, ItemCatalogExtra.GEAR, ItemCatalogExtra.UNIQUES, ItemCatalogExtra.CONSUMABLES]:
		for r: Array in table:
			for cell: Variant in r:
				var stats: Dictionary = cell as Dictionary if cell is Dictionary else {}
				stats = stats.get("bonuses", stats)
				if stats.has("ratio") or stats.has("damage"):
					continue
				check.call(StatBlock.from_dict(stats).to_dict().size() == stats.size(), "Bonos válidos en %s" % r[0])


func _art(check: Callable) -> void:
	var seen: Dictionary = {}
	var shapes: Dictionary = {}
	for d: ItemData in ItemDatabase.get_all_items():
		check.call(ItemArt.has_icon(d.icon_id), "%s tiene icono propio" % d.id)
		var img: Image = ItemArt.build_icon(d.icon_id)
		var h: int = hash(img.get_data())
		check.call(not seen.has(h), "Icono de %s distinto de %s" % [d.id, seen.get(h, "")])
		seen[h] = d.id
		var bits: PackedByteArray = []
		for i: int in range(256):
			bits.append(int(img.get_pixel(i % 16, i / 16).a > 0.0))
		check.call(not shapes.has(hash(bits)), "Silueta de %s distinta de %s" % [d.id, shapes.get(hash(bits), "")])
		shapes[hash(bits)] = d.id
	for t: Dictionary in ItemDatabase.get_unique_templates():
		var u: ItemInstance = LootGenerator.create_instance(str(t["base_id"]), GameEnums.ItemRarity.UNIQUE)
		check.call(ItemArt.has_unique_art(u), "Arte propio de %s" % u.display_name)
		var h: int = hash(ItemArt.build_instance_icon(u).get_data())
		check.call(not seen.has(h), "%s no se parece a otro" % u.display_name)
		seen[h] = u.display_name

	var looks: Dictionary = {}
	var keys: Dictionary = {}
	for i: int in range(60):
		var it: ItemInstance = LootGenerator.create_instance("iron_blade_1h", GameEnums.ItemRarity.RARE)
		it.visual_seed = i
		keys[ItemArt.cache_key(it)] = true
		looks[hash(ItemArt.build_instance_icon(it).get_data())] = true
	check.call(looks.size() >= 12, "Una misma base rara varía (%d aspectos)" % looks.size())
	check.call(keys.size() <= ItemArt.SEED_VARIANTS * 9, "Claves de caché acotadas (%d)" % keys.size())
	var potion: ItemInstance = LootGenerator.create_instance("potion_hp")
	check.call(not ItemArt.varies(potion), "Los consumibles no varían")
	var a: ItemInstance = LootGenerator.create_instance("horned_helm", GameEnums.ItemRarity.RARE)
	var b: ItemInstance = ItemInstance.from_dict(a.to_dict())
	check.call(ItemArt.build_instance_icon(a).get_data() == ItemArt.build_instance_icon(b).get_data(), "El aspecto se conserva al guardar")
	# La más rápida de 20: la media depende de lo ocupado que esté el equipo
	var ms: float = INF
	for i: int in range(20):
		var t0: int = Time.get_ticks_usec()
		ItemArt.build_instance_icon(a)
		ms = minf(ms, float(Time.get_ticks_usec() - t0) / 1000.0)
	check.call(ms < 12.0, "Icono en %.2f ms" % ms)


func _round_trip(check: Callable) -> void:
	for d: ItemData in ItemDatabase.get_all_items():
		for rarity: int in ([0, 1, 2, 3] if d.max_stack == 1 else [0]):
			var it: ItemInstance = LootGenerator.create_instance(d.id, rarity, 7, 3)
			var parsed: Dictionary = JSON.parse_string(JSON.stringify(it.to_dict())) as Dictionary
			var back: ItemInstance = ItemInstance.from_dict(parsed)
			var ok: bool = back != null and back.base_data == d and back.rarity == rarity and back.quantity == it.quantity \
				and back.display_name == it.display_name and back.visual_seed == it.visual_seed and back.affixes.size() == it.affixes.size() \
				and back.get_tooltip_lines() == it.get_tooltip_lines()
			check.call(ok, "Ida y vuelta %s r%d" % [d.id, rarity])


func _slots(gs: Node, check: Callable) -> void:
	var inv: Inventory = gs.get("inventory")
	var eq: Equipment = gs.get("equipment")
	for pair: Array in [["bear_pelt", GameEnums.EquipSlot.CLOAK], ["leather_belt", GameEnums.EquipSlot.BELT], ["tower_shield", GameEnums.EquipSlot.OFF_HAND]]:
		var it: ItemInstance = LootGenerator.create_instance(str(pair[0]), GameEnums.ItemRarity.RARE)
		check.call(eq.get_default_slot_for(it) == int(pair[1]), "%s va a su ranura" % pair[0])
		check.call(not eq.can_equip_in_slot(it, GameEnums.EquipSlot.HEAD), "%s no va en la cabeza" % pair[0])
		inv.set_item(20, it)
		var hp: float = gs.get("computed_stats").max_hp
		check.call(bool(gs.call("equip_from_inventory", 20)["ok"]) and eq.get_item(int(pair[1])) == it, "Se equipa %s" % pair[0])
		if pair[0] == "bear_pelt":
			check.call(gs.get("computed_stats").max_hp > hp, "La capa suma vida")
		inv.set_item(20, null)


func _loot(check: Callable) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var slots: Dictionary = {}
	for i: int in range(500):
		slots[LootGenerator.generate_item(5, GameEnums.ItemRarity.MAGIC, rng).base_data.equip_slot] = true
	check.call(slots.size() == 11, "El botín cubre todas las ranuras (%d)" % slots.size())
	var got: Dictionary = {}
	for i: int in range(8000):
		for it: ItemInstance in LootGenerator.roll_enemy_drops("champion", 3, rng):
			if it.is_consumable():
				got[it.base_data.id] = int(got.get(it.base_data.id, 0)) + 1
	check.call(got.size() == ItemDatabase.get_consumable_pool().size(), "Caen todos los consumibles (%d)" % got.size())
	var total: int = 0
	for n: int in got.values():
		total += n
	check.call(int(got["potion_hp"]) + int(got["potion_mana"]) > total / 2, "Las pociones básicas siguen siendo mayoría")


func _use(gs: Node, id: String) -> bool:
	gs.get("inventory").set_item(30, LootGenerator.create_instance(id))
	var ok: bool = gs.call("use_consumable_from_inventory", 30)
	var gone: bool = gs.get("inventory").get_item(30) == null
	gs.get("inventory").set_item(30, null)
	return ok and gone


func _buffs(gs: Node, check: Callable) -> void:
	var buffs: BuffState = gs.get("buffs")
	var crit: float = gs.get("computed_stats").crit_chance
	check.call(_use(gs, "elixir_hunter"), "Se bebe el suero")
	check.call(gs.get("computed_stats").crit_chance > crit + 0.10, "El suero sube el crítico al momento")
	_use(gs, "elixir_hunter")
	check.call(buffs.get_active().size() == 1, "Repetir no acumula")
	_use(gs, "bread_loaf")
	_use(gs, "glorp_coffee")
	var active: Array[Dictionary] = buffs.get_active()
	check.call(active.size() == 2 and active[1]["name"] == "Café de Glorp" and active[1].has("icon_id"), "Solo un plato a la vez")
	gs.call("_process", 46.0)
	check.call(buffs.get_active().size() == 1 and absf(gs.get("computed_stats").crit_chance - crit) < 0.001, "Al caducar se retira")
	gs.set("current_shield", 0.0)
	check.call(_use(gs, "scroll_aegis") and float(gs.get("current_shield")) > 10.0, "La égida da escudo")
	check.call(not _use(gs, "bomb_fire"), "Sin jugador no se lanza ni se gasta")
	check.call(not _use(gs, "scroll_return"), "En el lobby no se gasta el regreso")
	for d: ItemData in ItemDatabase.get_consumable_pool():
		var it: ItemInstance = LootGenerator.create_instance(d.id)
		check.call(it.get_tooltip_lines().size() >= 3, "%s se explica" % d.id)


func _world(tree: SceneTree, gs: Node, check: Callable) -> void:
	var w: Node = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(w)
	await tree.process_frame
	w.call("load_zone", "overworld", "from_hub")
	await tree.process_frame
	var player: Node2D = w.call("get_player")
	for e: Node in tree.get_nodes_in_group("enemies"):
		e.free()
	for id: String in ["bomb_fire", "bomb_frost", "bomb_tesla"]:
		check.call(_use(gs, id), "Se lanza %s" % id)
		var bomb: ThrownBomb = null
		for n: Node in player.get_parent().get_children():
			if n is ThrownBomb and not n.is_queued_for_deletion():
				bomb = n
		var foe: Node2D = w.call("spawn_enemy", "spore_crawler", bomb.global_position + Vector2(6.0, 0.0), 5)
		if foe == null:
			for n: Node in tree.get_nodes_in_group("enemies"):
				foe = n as Node2D
		var hp: float = float(foe.get("hp"))
		foe.set_physics_process(false)
		await tree.create_timer(0.7).timeout
		check.call(not is_instance_valid(foe) or float(foe.get("hp")) < hp, "%s hace daño" % id)
		if is_instance_valid(foe):
			if id != "bomb_fire":
				check.call((foe.get("status") as StatusEffects).any_active(), "%s deja estado" % id)
			foe.free()
	for rarity: int in range(4):
		var drop := LootDrop.new()
		player.get_parent().add_child(drop)
		drop.setup_item(LootGenerator.create_instance("raven_cape", rarity), player.global_position + Vector2(400.0, 0.0))
		drop._process(0.1)
		drop._process(1.5)
		check.call(drop._bounce_done and drop._visual_root.position.length() < 6.0, "El botín r%d aterriza" % rarity)
		drop.free()
	check.call(_use(gs, "scroll_return"), "Se lee el regreso")
	check.call(tree.get_nodes_in_group("town_portal").size() == 1, "El pergamino abre el portal al instante")
	tree.get_nodes_in_group("town_portal")[0].activate(player)
	await tree.process_frame
	await tree.process_frame
	check.call(str(gs.get("current_zone_id")) == "hub", "Y por él se vuelve al Bastión")
	w.free()
	await tree.process_frame
