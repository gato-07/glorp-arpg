extends RefCounted
## Zonas de paso y cavernas: trazado con muchas semillas, cadena de portales, bocas y plantas, regreso
## al mismo sitio, memoria, guardián con su premio, oscuridad y menús.

const SEEDS: int = 24

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null
var _wr: WorldRoot = null


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_test_registry()
	_test_layouts()
	_test_chain()
	_probe = NetProbe.boot(tree, 9090, "Gala")
	_wr = _probe.world()
	await tree.process_frame
	await _test_guardians()
	await _test_guardian_moves()
	await _test_descent()
	await _test_portal_inside()
	await _test_death_inside()
	await _test_clear_mid()
	_test_save()
	await _test_menu()
	_wr.queue_free()
	_probe.queue_free()
	await tree.process_frame


# --- Datos ---------------------------------------------------------------------------------

func _test_registry() -> void:
	var ids: Dictionary = {}
	for z: Dictionary in ZoneRegistry.ZONES:
		ids[z["id"]] = true
		var kind: String = z["kind"]
		var has_boss: bool = str(z["boss"]) != ""
		_check.call(kind in ["hub", "main", "mid", "cave"] and has_boss == (kind == "main") and ZoneRegistry.guardian_of(z["id"]).is_empty() == (kind in ["hub", "main"]), "%s: jefe o guardián según su clase" % z["id"])
	_check.call(ids.size() == ZoneRegistry.ZONES.size() and ids.size() == 27, "27 zonas sin repetir")
	_check.call(ZoneRegistry.route().map(func(z: Dictionary) -> String: return z["id"]) == ["hub", "overworld", "ashen_foundry", "ashfrost_pass", "crystal_glacier", "volt_marsh", "drowned_rails", "bone_clockwork", "dungeon_boss", "glass_dunes", "amber_hive", "endless_archive"], "La ruta, en orden")
	for z: Dictionary in ZoneRegistry.route():
		var floors: Array[String] = ZoneRegistry.caves_of(z["id"])
		var want: int = 0 if z["kind"] != "main" else (2 if z["id"] in ["ashen_foundry", "volt_marsh", "dungeon_boss", "glass_dunes", "amber_hive", "endless_archive"] else 1)
		_check.call(floors.size() == want, "%s: %d plantas de caverna" % [z["id"], want])
		for i: int in range(floors.size()):
			_check.call(ZoneRegistry.parent_of(floors[i]) == z["id"] and ZoneRegistry.tier_of(floors[i]) == int(z["tier"]) and int(ZoneRegistry.get_zone(floors[i])["min_level"]) == int(z["min_level"]) + 1 + i, "%s hereda progreso y sube de nivel" % floors[i])
	_check.call(ZoneRegistry.level_for("ashfrost_pass", 1) == 5 and ZoneRegistry.level_for("ashfrost_pass", 7) == 7 and ZoneRegistry.level_for("ashfrost_pass", 40) == 5 + ZoneRegistry.LEVEL_ROOM, "La zona acompaña solo dentro de su ventana")
	_check.call(ZoneRegistry.level_for("endless_archive", 40) == 40 and ZoneRegistry.level_for("endless_archive_cave2", 40) == 40 and ZoneRegistry.level_for("dungeon_boss", 40) < 40 and ZoneRegistry.level_for("hub", 40) == 1, "La última y sus cavernas, sin techo")


# --- Trazado -------------------------------------------------------------------------------

func _test_layouts() -> void:
	var area: Dictionary = {}
	for z: Dictionary in ZoneRegistry.ZONES:
		var id: String = z["id"]
		if id == "hub":
			continue
		var bad: Array[String] = []
		var foes: int = 0
		var champs: int = 0
		var chests: int = 0
		var worst: int = 0
		var shapes: Dictionary = {}
		for s: int in range(SEEDS):
			var t0: int = Time.get_ticks_usec()
			var m: ZoneData = ZoneGenerator.generate_zone(id, 31 + s * 6151)
			worst = maxi(worst, Time.get_ticks_usec() - t0)
			area[id] = m.width * m.height
			shapes[hash(m.tiles)] = true
			chests += m.chests.size()
			for p: Dictionary in m.enemy_packs:
				foes += (p["enemy_types"] as Array).size()
				champs += 1 if bool(p["champion"]) else 0
			for why: String in _flaws(m):
				bad.append("semilla %d: %s" % [31 + s * 6151, why])
		var n: float = float(SEEDS)
		print("   %-22s %5d casillas · %5.1f enemigos · %4.1f campeones · %3.1f cofres · peor %d ms" % [id, area[id], foes / n, champs / n, chests / n, worst / 1000])
		_check.call(bad.is_empty(), "%s: %d semillas en regla %s" % [id, SEEDS, bad.slice(0, 4)])
		_check.call(shapes.size() == SEEDS, "%s: cada semilla, otro mapa" % id)
		_check.call(worst < 600000, "%s: se genera deprisa (%d ms con la máquina cargada)" % [id, worst / 1000])
		if z["kind"] == "cave":
			_check.call(chests >= SEEDS and chests <= SEEDS * 2, "%s: uno o dos cofres" % id)
	for z: Dictionary in ZoneRegistry.ZONES:
		if z["kind"] == "cave":
			var part: float = float(area[z["id"]]) / float(area[z["parent"]])
			_check.call(part >= 0.25 and part <= 0.35, "%s ocupa el %d%% de su zona" % [z["id"], roundi(part * 100.0)])
		elif z["kind"] == "mid":
			var pair: float = float(area[ZoneRegistry.neighbor(z["id"], -1)] + area[ZoneRegistry.neighbor(z["id"], 1)]) * 0.5
			var share: float = float(area[z["id"]]) / pair
			_check.call(share >= 0.60 and share <= 0.70, "%s ocupa el %d%% de sus vecinas" % [z["id"], roundi(share * 100.0)])
	var same: ZoneData = ZoneGenerator.generate_zone("volt_marsh_cave", 77)
	var twin: ZoneData = ZoneGenerator.generate_zone("volt_marsh_cave", 77)
	_check.call(same.tiles == twin.tiles and same.enemy_packs == twin.enemy_packs and same.props == twin.props and same.guardian_tile == twin.guardian_tile, "Misma semilla, misma caverna")


## Todo lo que está mal en un mapa.
func _flaws(m: ZoneData) -> Array[String]:
	var out: Array[String] = []
	var home: Vector2i = m.spawns["default"]
	var seen: PackedByteArray = ZoneGenerator.flood(m, home)
	var cave: bool = ZoneRegistry.is_cave(m.id)
	var spots: Dictionary = {}
	for tag: String in m.spawns:
		spots[tag] = m.spawns[tag]
	for p: Dictionary in m.portals:
		spots["portal " + str(p["target_zone"])] = p["tile"]
	for i: int in range(m.chests.size()):
		spots["cofre %d" % i] = m.chests[i]
	for i: int in range(m.enemy_packs.size()):
		spots["grupo %d" % i] = m.enemy_packs[i]["tile"]
	for i: int in range(m.pois.size()):
		spots["lugar %d" % i] = m.pois[i]["tile"]
	if ZoneRegistry.kind_of(m.id) == "main":
		spots["jefe"] = m.boss_spawn
	else:
		spots["guardián"] = m.guardian_tile
		if m.boss_spawn.x >= 0 or m.boss_type != "":
			out.append("tiene jefe")
		if Vector2(m.guardian_tile - home).length() < 18.0:
			out.append("guardián a la entrada")
	if not cave:
		spots["punto de control"] = m.waypoint_tile
	elif m.waypoint_tile.x >= 0:
		out.append("punto de control en una caverna")
	if m.underground != cave:
		out.append("mal marcada como subterránea")
	if (ZoneRegistry.below(m.id) != "") != (m.cave_tile.x >= 0):
		out.append("boca de más o de menos")
	if m.cave_tile.x >= 0:
		spots["boca"] = m.cave_tile
		var back: String = ZoneLinks.tag_from(ZoneRegistry.below(m.id))
		if not m.spawns.has(back) or Vector2((m.spawns[back] as Vector2i) - m.cave_tile).length() > 5.0:
			out.append("no se vuelve junto a la boca")
		if not cave and Vector2(m.cave_tile - home).length() < 18.0:
			out.append("boca pegada a la llegada")
	for name: String in spots:
		var t: Vector2i = spots[name]
		if not m.is_in_bounds(t.x, t.y) or seen[t.y * m.width + t.x] == 0:
			out.append("%s inalcanzable %s" % [name, t])
	for tag: String in m.spawns:
		for p: Dictionary in m.enemy_packs:
			if Vector2((m.spawns[tag] as Vector2i) - (p["tile"] as Vector2i)).length() * 16.0 < 186.0:
				out.append("grupo a la vista de %s" % tag)
	for i: int in range(m.tiles.size()):
		if seen[i] == 0 and m.is_walkable(i % m.width, i / m.width):
			out.append("suelo aislado")
			break
	return out


## De la primera zona a la última y vuelta, por portales y por bocas.
func _test_chain() -> void:
	var made: Dictionary = {}
	for z: Dictionary in ZoneRegistry.ZONES:
		made[z["id"]] = ZoneGenerator.generate_zone(z["id"], 12)
	for step: int in [1, -1]:
		var at: String = "hub" if step == 1 else "endless_archive"
		var walked: Array[String] = [at]
		while ZoneRegistry.neighbor(at, step) != "" and walked.size() < 20:
			var want: String = ZoneRegistry.neighbor(at, step)
			var gate: Array = (made[at] as ZoneData).portals.filter(func(p: Dictionary) -> bool: return p["target_zone"] == want)
			if gate.size() != 1 or not (made[want] as ZoneData).spawns.has(gate[0]["target_spawn"]) or gate[0]["label"] != (made[want] as ZoneData).display_name:
				_check.call(false, "Portal de %s a %s" % [at, want])
				break
			# Se llega junto al portal que devuelve
			var back: Array = (made[want] as ZoneData).portals.filter(func(p: Dictionary) -> bool: return p["target_zone"] == at)
			var land: Vector2i = (made[want] as ZoneData).spawns[gate[0]["target_spawn"]]
			_check.call(back.size() == 1 and Vector2(land - (back[0]["tile"] as Vector2i)).length() <= 15.0, "De %s se aparece en %s junto al portal de vuelta" % [at, want])
			at = want
			walked.append(at)
		_check.call(walked.size() == 12, "Cadena completa %s: %s" % ["de ida" if step == 1 else "de vuelta", " → ".join(walked)])
	for z: Dictionary in ZoneRegistry.ZONES:
		if z["kind"] != "cave":
			continue
		var up: String = ZoneRegistry.above(z["id"])
		var exits: Array[Dictionary] = (made[z["id"]] as ZoneData).portals
		_check.call(exits.size() == 1 and exits[0]["target_zone"] == up and (made[up] as ZoneData).spawns.has(exits[0]["target_spawn"]) and ZoneRegistry.below(up) == z["id"], "%s: se entra y se sale por %s" % [z["id"], up])


# --- En marcha ------------------------------------------------------------------------------

func _go(zone_id: String, tag: String = "default") -> void:
	EventBus.zone_transition_requested.emit(zone_id, tag)
	await NetProbe.wait_until(_tree, func() -> bool: return _wr.current_zone.id == zone_id and _wr.can_travel(), 5.0)
	await _tree.process_frame


func _foes() -> Array:
	return _tree.get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is Enemy and not n.is_queued_for_deletion() and n.get("_dead") != true)


func _guardian() -> Enemy:
	for e: Enemy in _foes():
		if e.is_guardian():
			return e
	return null


func _mouth(to: String) -> CaveMouth:
	for n: Node in _tree.get_nodes_in_group("cave_mouths"):
		if not n.is_queued_for_deletion() and (n as CaveMouth).target_zone == to:
			return n as CaveMouth
	return null


func _through(to: String) -> void:
	_mouth(to).activate(_wr.get_player())
	await NetProbe.wait_until(_tree, func() -> bool: return _wr.current_zone.id == to and _wr.can_travel(), 5.0)
	await _tree.process_frame


func _drops() -> Array:
	return _tree.get_nodes_in_group("loot_drops").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


func _test_guardians() -> void:
	await _go("overworld")
	_probe.tough()
	for z: Dictionary in ZoneRegistry.ZONES:
		if ZoneRegistry.guardian_of(z["id"]).is_empty():
			continue
		_wr.load_zone(z["id"])
		await _tree.process_frame
		var g: Enemy = _guardian()
		_check.call(g != null and _foes().filter(func(e: Enemy) -> bool: return e.is_guardian()).size() == 1 and _tree.get_nodes_in_group("boss").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(), "%s: un guardián y ningún jefe" % z["id"])
		if g == null:
			continue
		var champ: Enemy = _wr.spawn_enemy(g.enemy_type, g.global_position + Vector2(20.0, 0.0), g.enemy_level, true)
		_check.call(is_equal_approx(g.max_hp, roundf((Enemy.GUARDIAN_HP[0] + Enemy.GUARDIAN_HP[1] * float(g.enemy_level)) * ZoneDifficulty.hp_mult(ZoneRegistry.step_of(z["id"]), false))) and g.max_hp > champ.max_hp * 4.0 and g.scale.x > champ.scale.x * 1.2 and g.attack_damage > champ.attack_damage and g.get("_name_tag").text == z["guardian"]["name"], "%s: %s, %.1f veces la vida de un campeón" % [z["id"], z["guardian"]["name"], g.max_hp / champ.max_hp])
		champ.dismiss()
		_check.call(_wr.current_memory().objective().begins_with("Guardián vivo"), "%s: %s" % [z["id"], _wr.current_memory().objective()])
		_check.call((_wr.get_node("LightField") as LightField).is_dark() == (z["kind"] == "cave"), "%s: %s" % [z["id"], "a oscuras" if z["kind"] == "cave" else "con luz"])
		for d: Node in _drops():
			d.queue_free()
		var shards: int = GameState.shards
		g.take_damage(1.0e9, 0, false)
		await _tree.process_frame
		await _tree.process_frame
		var rares: Array = _drops().filter(func(n: Node) -> bool: return n.get("item") != null and (n.get("item") as ItemInstance).rarity >= GameEnums.ItemRarity.RARE)
		var piles: Array = _drops().filter(func(n: Node) -> bool: return n.get("item") == null and int(n.get("shards_amount")) >= 5)
		_check.call(rares.size() >= 1 and (piles.size() >= 1 or GameState.shards > shards), "%s: suelta algo raro y Esquirlas (%d y %d)" % [z["id"], rares.size(), piles.size()])
		_check.call(_wr.current_memory().guardian_dead and _wr.current_memory().chief_dead(), "%s: queda apuntado" % z["id"])
	await _go("hub")


## Cada ataque propio avisa y, si toca, dispara.
func _test_guardian_moves() -> void:
	await _go("overworld")
	_wr.load_zone("ashfrost_pass")
	_probe.tough()
	var g: Enemy = _guardian()
	for e: Enemy in _foes():
		if e != g:
			e.dismiss()
	for move: String in Enemy.GUARDIAN_MOVES:
		g.guardian = {"name": "Prueba", "type": g.enemy_type, "move": move}
		g.set("_move_rest", 0.0)
		g.set("_move_fuse", 0.0)
		g.set("_windup_timer", 0.0)
		g.set("_attack_timer", 99.0)
		_wr.get_player().global_position = g.global_position + Vector2(70.0, 0.0)
		_wr.call("_update_enemy_sleep")
		for p: Node in _wr.get_effects_layer().get_children():
			p.queue_free()
		var warned: bool = false
		var shots: int = 0
		var until: int = Time.get_ticks_msec() + 4000
		while Time.get_ticks_msec() < until and (not warned or shots < int(Enemy.GUARDIAN_MOVES[move]["shots"])):
			await _tree.physics_frame
			var layer: HazardLayer = g.get("_layer") as HazardLayer
			warned = warned or layer != null and layer.warnings.size() >= (3 if move == "mortar" else 1)
			shots = maxi(shots, _wr.get_effects_layer().get_children().filter(func(n: Node) -> bool: return n is Projectile and not n.is_queued_for_deletion()).size())
		_check.call(warned and shots >= int(Enemy.GUARDIAN_MOVES[move]["shots"]), "%s: avisa y lanza %d" % [move, shots])
		(g.get("_layer") as HazardLayer).clear()
	await _go("hub")


## Bajar dos plantas y volver: cada zona, como quedó, y siempre junto a la boca.
func _test_descent() -> void:
	await _go("overworld")
	await _go("ashen_foundry")
	_probe.tough()
	var top: ZoneMemory = _wr.current_memory()
	_check.call(top.objective().ends_with("Caverna sin explorar"), "La zona recuerda que tiene caverna (%s)" % top.objective())
	var victim: Enemy = _foes()[0]
	victim.take_damage(1.0e9, 0, false)
	await _tree.process_frame
	var alive: int = _foes().size()
	var tiles: int = hash(_wr.current_zone.tiles)
	var n_exp: int = GameState.expedition
	EventBus.zone_transition_requested.emit("ashen_foundry_cave2", "default")
	await _tree.create_timer(0.2).timeout
	_check.call(_wr.current_zone.id == "ashen_foundry", "Al fondo no se entra desde fuera")
	var mouth: CaveMouth = _mouth("ashen_foundry_cave")
	_check.call(mouth != null and mouth.prompt_text(null) == "[E] Entrar en la caverna", "La boca se ofrece con la E")
	await _through("ashen_foundry_cave")
	_check.call(_wr.get_player().global_position.distance_to(_mouth("ashen_foundry").global_position) < 60.0 and _mouth("ashen_foundry").prompt_text(null) == "[E] Salir al exterior", "Se entra junto a la salida")
	_check.call(GameState.expedition == n_exp and _wr.current_zone.underground and GameState.discovered_zones.has("ashen_foundry_cave"), "Es la misma expedición")
	var first: int = _foes().size()
	_guardian().take_damage(1.0e9, 0, false)
	await _tree.process_frame
	_check.call(top.cave == ZoneMemory.Cave.UNSEEN, "Queda una planta por explorar")
	await _through("ashen_foundry_cave2")
	_check.call(_mouth("ashen_foundry_cave").prompt_text(null) == "[E] Subir a la planta anterior" and _mouth("") == null, "El fondo solo tiene salida hacia arriba")
	_guardian().take_damage(1.0e9, 0, false)
	await _tree.process_frame
	await _through("ashen_foundry_cave")
	_check.call(_wr.get_player().global_position.distance_to(_mouth("ashen_foundry_cave2").global_position) < 60.0, "Se sube junto a la boca de abajo")
	_check.call(_foes().size() == first - 1 and _guardian() == null and _wr.current_memory().objective() == "Caverna despejada", "La planta sigue como quedó (%d de %d)" % [_foes().size(), first])
	await _through("ashen_foundry")
	_check.call(_wr.get_player().global_position.distance_to(_mouth("ashen_foundry_cave").global_position) < 60.0, "Se sale por la boca")
	_check.call(hash(_wr.current_zone.tiles) == tiles and _foes().size() == alive, "La zona sigue como la dejaste (%d y %d)" % [_foes().size(), alive])
	_check.call(_wr.current_memory().objective().ends_with("Caverna explorada"), "Y la caverna consta explorada (%s)" % _wr.current_memory().objective())
	await _go("hub")
	await _go("ashen_foundry")
	_check.call(_wr.current_memory().objective().ends_with("Caverna sin explorar"), "Otra expedición, otra caverna")
	await _go("hub")


func _test_portal_inside() -> void:
	await _go("volt_marsh")
	await _through("volt_marsh_cave")
	_probe.tough()
	var spot: Vector2 = _wr.get_player().global_position
	var alive: int = _foes().size()
	_check.call(_wr.portal_block() == "", "Dentro se puede abrir el portal")
	_wr.open_town_portal()
	_probe.cross_portal()
	await NetProbe.wait_until(_tree, func() -> bool: return _wr.current_zone.id == "hub" and _wr.can_travel(), 5.0)
	await _tree.process_frame
	_probe.cross_portal()
	await NetProbe.wait_until(_tree, func() -> bool: return _wr.current_zone.id == "volt_marsh_cave" and _wr.can_travel(), 5.0)
	await _tree.process_frame
	_check.call(_wr.current_zone.id == "volt_marsh_cave" and _wr.get_player().global_position.distance_to(spot) < 4.0 and absi(_foes().size() - alive) <= 1, "El portal devuelve al mismo punto de la caverna")
	await _through("volt_marsh")
	_check.call(_wr.current_zone.id == "volt_marsh", "Y de ahí se sale a la zona")
	await _go("hub")


func _test_death_inside() -> void:
	await _go("overworld")
	await _through("overworld_cave")
	_check.call(_probe.fall(), "El héroe cae en la caverna")
	_check.call(await NetProbe.wait_until(_tree, func() -> bool: return _wr.current_zone.id == "hub" and not _wr.get_player().is_down(), 12.0), "Y despierta en el Bastión")
	await _tree.process_frame


## Sin jefe también se despeja una zona y se cobra.
func _test_clear_mid() -> void:
	await _go("drowned_rails")
	_probe.tough()
	var m: ZoneMemory = _wr.current_memory()
	_check.call(m.is_wild() and not m.has_boss() and m.has_guardian() and not m.is_done(), "Zona de combate sin jefe")
	for p: Dictionary in m.pois:
		p["found"] = true
	var before: int = GameState.shards
	_guardian().take_damage(1.0e9, 0, false)
	_check.call(await NetProbe.wait_until(_tree, func() -> bool: return m.cleared, 3.0) and GameState.shards >= before + 12 + 3 * 4, "Despejarla da su premio")
	_check.call(m.objective() == "Zona despejada", "Y no queda nada pendiente")
	await _go("hub")


func _test_save() -> void:
	var d: Dictionary = GameState.to_dict()
	d["zones"] = ["hub", "overworld", "volt_marsh_cave", "una_que_no_existe", 4, null]
	d["zone"] = "volt_marsh_cave"
	GameState.load_dict(d)
	_check.call(GameState.progress_tier() == 4, "Partidas viejas o raras cargan y el progreso cuenta cavernas (%d)" % GameState.progress_tier())
	d.erase("zones")
	d.erase("zone")
	GameState.load_dict(d)
	_check.call(GameState.progress_tier() == 1, "Sin lista de zonas se empieza de cero")


func _test_menu() -> void:
	for id: String in ["hub", "overworld", "ashen_foundry", "ashen_foundry_cave"]:
		GameState.discover_zone(id)
	var modal := WaypointModal.new()
	_tree.root.add_child(modal)
	modal.open_modal()
	await _tree.process_frame
	await _tree.process_frame
	var rows: Dictionary = modal.get("_zone_buttons")
	_check.call(rows.size() == 12 and not rows.keys().any(func(id: String) -> bool: return ZoneRegistry.is_cave(id)), "Doce destinos, ninguna caverna")
	var marks: Array = modal.get("_cave_marks")["ashen_foundry"]
	_check.call(marks.size() == 2 and marks[0].visible and not marks[1].visible and not modal.get("_cave_marks")["overworld"][0].visible, "La caverna pisada sale como marca")
	_check.call(modal.get_combined_minimum_size().y <= 273.0, "El menú cabe (%.0f px)" % modal.get_combined_minimum_size().y)
	modal.queue_free()
	await _tree.process_frame
