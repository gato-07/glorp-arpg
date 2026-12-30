extends RefCounted


func run(tree: SceneTree, check: Callable) -> void:
	var gs: Node = tree.root.get_node("GameState")
	_lobby(check)
	_merchant(gs, check)
	_trainer(tree, gs, check)
	await _death_fx(tree, gs, check)
	gs.call("start_new_run", 777)


func _lobby(check: Callable) -> void:
	var hub: ZoneData = ZoneGenerator.generate_zone("hub", 100)
	# Los props sólidos cubren su tile: se tapian para comprobar que no encierran a nadie
	for p: Dictionary in hub.props:
		if p.has("solid"):
			var half: int = int(ceil(((p["solid"] as Vector2).x - 16.0) / 32.0))
			for dx: int in range(-half, half + 1):
				hub.set_tile((p["tile"] as Vector2i).x + dx, (p["tile"] as Vector2i).y, ZoneData.TileType.WALL)
	var start: Vector2i = hub.spawns["default"] as Vector2i
	var targets: Dictionary = {
		"mercader": hub.merchant_tile, "maestra": hub.trainer_tile, "fuente": hub.fountain_tile,
		"dispensador": hub.dispenser_tile, "waypoint": hub.waypoint_tile,
		"portal": hub.portals[0]["tile"], "from_overworld": hub.spawns["from_overworld"],
	}
	for key: String in targets:
		check.call(ZoneGenerator.is_reachable(hub, start, targets[key] as Vector2i), "Lobby: se llega a %s" % key)
	for id: String in NpcArt.SPRITES:
		check.call(PixelArtFactory.get_sprite(id).get_width() > 8, "Sprite %s" % id)
	check.call(PixelArtFactory.get_animation_frames("npc_merchant", "idle").size() == int(NpcArt.NPC_ANIMS["idle"]), "Mercader animado")
	check.call(PixelArtFactory.get_animation_frames("npc_trainer", "idle").size() == int(NpcArt.NPC_ANIMS["idle"]), "Maestra animada")


func _signature(gs: Node) -> String:
	var out: String = ""
	for o: RefCounted in gs.get("merchant").call("get_offers"):
		out += "%s:%d|" % [o.get("item").display_name, int(o.get("price"))]
	return out


func _merchant(gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 4242)
	var first: String = _signature(gs)
	var shop: RefCounted = gs.get("merchant")
	var offers: Array = shop.call("get_offers")
	var expected_offers: int = MerchantStock.GEAR_COUNT + MerchantStock.CONSUMABLE_COUNT
	check.call(offers.size() == expected_offers, "El mercader ofrece %d objetos" % expected_offers)
	check.call(not bool(shop.call("refresh_if_needed")), "No renueva sin motivo (cambiar de zona no sirve)")
	gs.call("start_new_run", 4242)
	check.call(_signature(gs) == first, "Mismo seed, mismas ofertas")
	shop = gs.get("merchant")
	offers = shop.call("get_offers")

	gs.set("shards", 0)
	check.call(not bool(shop.call("buy", 2)["ok"]) and not bool(offers[2].sold), "Sin Esquirlas no hay compra")

	gs.set("shards", 1000)
	var price: int = offers[2].price
	check.call(bool(shop.call("buy", 2)["ok"]) and int(gs.get("shards")) == 1000 - price, "Compra cobra el precio exacto")
	check.call(gs.get("inventory").slots.has(offers[2].item), "El objeto llega al inventario")
	check.call(not bool(shop.call("buy", 2)["ok"]) and int(gs.get("shards")) == 1000 - price, "No se vende dos veces")

	var potions: int = _count(gs, "potion_hp")
	check.call(bool(shop.call("buy", 0)["ok"]) and bool(shop.call("buy", 0)["ok"]), "Pociones ilimitadas")
	check.call(_count(gs, "potion_hp") == potions + 2 and offers[0].item.quantity == 1, "Pociones entregadas sin alterar la oferta")

	while gs.get("inventory").find_free_slot() != -1:
		gs.get("inventory").add_item(LootGenerator.create_instance("copper_ring"))
	var before: int = int(gs.get("shards"))
	check.call(not bool(shop.call("buy", 3)["ok"]) and int(gs.get("shards")) == before and not bool(offers[3].sold), "Inventario lleno: no cobra ni marca vendido")
	check.call(bool(shop.call("buy", 0)["ok"]), "Con inventario lleno una poción aún se apila")
	check.call(not bool(shop.call("buy", 99)["ok"]), "Índice inválido rechazado")

	first = _signature(gs)
	shop.call("notify_boss_defeated")
	check.call(bool(shop.call("refresh_if_needed")) and _signature(gs) != first, "Renueva al caer un jefe")
	first = _signature(gs)
	gs.call("gain_xp", 100000 if int(gs.get("level")) > 30 else int(gs.get("xp_to_next")))
	check.call(bool(shop.call("refresh_if_needed")) and _signature(gs) != first, "Renueva al subir de nivel")

	var max_uniques: int = 0
	for s: int in range(60):
		gs.call("start_new_run", s)
		gs.call("discover_zone", "dungeon_boss")
		var uniques: int = 0
		for o: RefCounted in gs.get("merchant").call("get_offers"):
			if o.get("item").rarity >= GameEnums.ItemRarity.RARE:
				uniques += 1
		max_uniques = maxi(max_uniques, uniques)
	check.call(max_uniques == 1, "Como mucho un raro por tanda, y ningún único (max %d)" % max_uniques)
	_income()


func _count(gs: Node, id: String) -> int:
	var total: int = 0
	for it: ItemInstance in gs.get("inventory").slots:
		if it != null and it.base_data.id == id:
			total += it.quantity
	return total


## Ingreso esperado de Esquirlas por zona, para calibrar MerchantStock.RARITY_PRICE.
func _income() -> void:
	for zid: String in ["overworld", "ashen_foundry", "crystal_glacier", "volt_marsh", "bone_clockwork", "dungeon_boss"]:
		var z: ZoneData = ZoneGenerator.generate_zone(zid, 555)
		var normal: int = 0
		var champ: int = 0
		for pack: Dictionary in z.enemy_packs:
			normal += (pack["enemy_types"] as Array).size()
			if bool(pack.get("champion", false)):
				normal -= 1
				champ += 1
		print("   Esquirlas ~%s: %d (%d enemigos, %d campeones, %d cofres)" % [
			zid, roundi(normal * 0.22 * 1.5 + champ * 2.0 + z.chests.size() * 3.0 + 27.0), normal, champ, z.chests.size()])


func _trainer(tree: SceneTree, gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 7)
	gs.set("unspent_attr_points", 7)
	var panel: Control = (load("res://src/ui/trainer_panel.gd") as GDScript).new() as Control
	tree.root.add_child(panel)
	panel.call("open_panel")
	var base: int = gs.get("computed_stats").attributes.vitality
	var hp: float = gs.get("computed_stats").max_hp
	panel.call("train", "vitality", 5)
	check.call(gs.get("computed_stats").attributes.vitality == base + 5 and int(gs.get("unspent_attr_points")) == 2, "+5 Vitalidad gasta 5 puntos")
	check.call(is_equal_approx(gs.get("computed_stats").max_hp, hp + 70.0), "Vitalidad da +14 vida por punto, como dice el texto")
	panel.call("train", "strength", 5)
	check.call(int(gs.get("unspent_attr_points")) == 0, "Nunca gasta más puntos de los que hay")
	panel.queue_free()


func _death_fx(tree: SceneTree, gs: Node, check: Callable) -> void:
	gs.call("start_new_run", 777)
	var world: Node = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(world)
	await tree.process_frame
	var kinds: Array[int] = []
	for n: Node in tree.get_nodes_in_group("interactables"):
		kinds.append(int(n.get("kind")))
	check.call(kinds.has(WorldInteractable.Kind.MERCHANT) and kinds.has(WorldInteractable.Kind.TRAINER), "El lobby coloca ambos NPCs")

	var asked: Dictionary = {}
	var bus: Node = tree.root.get_node("EventBus")
	var on_dialog: Callable = func(id: String) -> void: asked[id] = true
	bus.connect("dialog_requested", on_dialog)
	for n: Node in tree.get_nodes_in_group("interactables"):
		if n.call("is_npc"):
			n.call("activate", null)
	bus.disconnect("dialog_requested", on_dialog)
	check.call(asked.has("merchant") and asked.has("trainer"), "Hablar con cada NPC abre su diálogo")
	(world.get("_hud").get("dialog_box") as Control).call("close_panel")

	var fx: Node = world.get_node("DeathFx")
	for i: int in range(60):
		world.call("spawn_death_fx", ["spore_crawler", "void_acolyte", "coil_drone"][i % 3], Vector2(300, 200), Color.WHITE, Vector2.RIGHT, i % 5 == 0)
	check.call(int(fx.get("_particles").size()) <= 900, "Tope de partículas respetado")
	check.call(Engine.time_scale < 1.0, "Campeón provoca hit-stop")
	# Reloj real: el delta del frame de carga puede agotar un temporizador al instante
	var until: int = Time.get_ticks_msec() + 200
	while Time.get_ticks_msec() < until:
		await tree.process_frame
	check.call(is_equal_approx(Engine.time_scale, 1.0), "Hit-stop restaura time_scale")

	world.call("spawn_boss_death_fx", Vector2(300, 200), "boss_archon", Color.WHITE)
	check.call(Engine.time_scale < 1.0, "Jefe provoca cámara lenta")
	world.call("load_zone", "overworld", "from_hub")
	check.call(is_equal_approx(Engine.time_scale, 1.0), "Cambiar de zona restaura time_scale")
	check.call(int(fx.call("active_count")) == 0, "Cambiar de zona limpia los efectos")

	world.call("spawn_boss_death_fx", Vector2(300, 200), "boss_archon", Color.WHITE)
	tree.paused = true
	await tree.process_frame
	await tree.process_frame
	check.call(is_equal_approx(Engine.time_scale, 1.0), "Pausar restaura time_scale")
	tree.paused = false
	world.call("spawn_boss_death_fx", Vector2(300, 200), "boss_archon", Color.WHITE)
	tree.root.remove_child(world)
	check.call(is_equal_approx(Engine.time_scale, 1.0), "Salir del mundo restaura time_scale")
	world.queue_free()
	await tree.process_frame
