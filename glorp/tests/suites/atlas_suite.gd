extends RefCounted
## Mapa recordado: trazado fijo por mundo, contenido nuevo en cada expedición y lo explorado a salvo.

const ZONES: Array[String] = ["overworld", "ashen_foundry", "ashfrost_pass", "crystal_glacier", "volt_marsh", "drowned_rails", "bone_clockwork", "dungeon_boss",
	"glass_dunes", "amber_hive", "endless_archive", "overworld_cave", "amber_hive_cave2"]

var _check: Callable


func run(_tree: SceneTree, check: Callable) -> void:
	_check = check
	for id: String in ZONES:
		_test_restock(id)
	_test_recall()
	_test_save()
	_test_garbage()
	_test_worlds()
	_test_minimap()


func _test_restock(id: String) -> void:
	var base: ZoneData = ZoneGenerator.generate_zone(id, 77)
	var took: int = Time.get_ticks_usec()
	var moved: int = 0
	var fine: bool = true
	var same: bool = true
	for roll: int in range(1, 6):
		var z: ZoneData = ZoneGenerator.generate_zone(id, 77, roll)
		same = same and z.tiles == base.tiles and z.boss_spawn == base.boss_spawn and z.guardian_tile == base.guardian_tile and z.cave_tile == base.cave_tile and z.spawns == base.spawns
		var reach: PackedByteArray = ZoneGenerator.flood(z, z.spawns["default"] as Vector2i)
		var props: Dictionary = PoiPlacer.solid_props(z)
		fine = fine and z.chests.size() == base.chests.size() and z.enemy_packs.size() == base.enemy_packs.size()
		for c: Vector2i in z.chests:
			if not base.chests.has(c):
				moved += 1
				fine = fine and reach[c.y * z.width + c.x] != 0 and not props.has(c)
		var packs: Dictionary = {}
		for p: Dictionary in z.enemy_packs:
			packs[p["tile"]] = true
			fine = fine and int(p["count"]) == (p["enemy_types"] as Array).size()
		for p: Dictionary in base.enemy_packs:
			fine = fine and packs.has(p["tile"])
		var twin: ZoneData = ZoneGenerator.generate_zone(id, 77, roll)
		same = same and twin.chests == z.chests and twin.pois == z.pois and twin.enemy_packs == z.enemy_packs
	_check.call(same, "%s: el trazado no cambia y la misma expedición es idéntica para todos" % id)
	_check.call(fine, "%s: cofres alcanzables y los grupos en sitios válidos" % id)
	_check.call(base.chests.is_empty() or moved >= base.chests.size(), "%s: los cofres cambian de sitio (%d de %d, %d ms por zona)" % [id, moved, base.chests.size() * 5, (Time.get_ticks_usec() - took) / 10000])


func _walked(id: String, world: int, at: Vector2i) -> ZoneData:
	var z: ZoneData = ZoneGenerator.generate_zone(id, world, 1)
	z.reveal_around(at, 9)
	return z


func _test_recall() -> void:
	var atlas := MapAtlas.new()
	var a: ZoneData = ZoneGenerator.generate_zone("overworld", 5, 1)
	atlas.open(a, 5, 5)
	a.reveal_around(Vector2i(40, 40), 9)
	atlas.settle()
	var b: ZoneData = ZoneGenerator.generate_zone("overworld", 5, 2)
	atlas.open(b, 5, 5)
	_check.call(b.explored == a.explored and b.explored.count(1) > 200, "La siguiente expedición recuerda lo explorado")
	_check.call(not b.is_seen(40, 40) and b.is_explored(40, 40), "Recordar no es volver a ver")
	b.reveal_around(Vector2i(90, 60), 9)
	atlas.settle()
	var c: ZoneData = ZoneGenerator.generate_zone("overworld", 5, 3)
	atlas.open(c, 5, 5)
	_check.call(c.is_explored(40, 40) and c.is_explored(90, 60), "Y se va sumando")
	var other: ZoneData = ZoneGenerator.generate_zone("overworld", 6, 3)
	atlas.open(other, 6, 5)
	_check.call(other.explored.count(1) == 0, "El mapa de otro mundo empieza en blanco")


func _test_save() -> void:
	var atlas := MapAtlas.new()
	var id_seed: int = 0x7FFFFFFE
	var zones: Array[ZoneData] = []
	for id: String in ZONES:
		var z: ZoneData = ZoneGenerator.generate_zone(id, 9, 1)
		atlas.open(z, id_seed, id_seed)
		for i: int in range(60):
			z.reveal_around(Vector2i(5 + (i * 37) % z.width, 5 + (i * 23) % z.height), 9)
		zones.append(z)
	var text: String = JSON.stringify(atlas.to_list())
	var back := MapAtlas.new()
	back.load_list(JSON.parse_string(text))
	var ok: bool = true
	for z: ZoneData in zones:
		var again: ZoneData = ZoneGenerator.generate_zone(z.id, 9, 4)
		back.open(again, id_seed, id_seed)
		ok = ok and again.explored == z.explored
	_check.call(ok, "Guardar y cargar conserva todos los mapas")
	_check.call(text.length() < 45000, "Y ocupa poco (%d bytes para %d zonas)" % [text.length(), ZONES.size()])
	var game: Dictionary = GameState.to_dict()
	_check.call(game.get("atlas") is Array, "Va en la partida")


func _test_garbage() -> void:
	var good: Dictionary = {"seed": "3", "zone": "overworld", "w": 156, "h": 118, "sig": 1, "at": 1, "map": Marshalls.raw_to_base64(MapAtlas._pack(ZoneGenerator.generate_zone("overworld", 3).explored))}
	var atlas := MapAtlas.new()
	atlas.load_list([good])
	_check.call(atlas.to_list().size() == 1, "Una página sana se lee")
	var z: ZoneData = ZoneGenerator.generate_zone("overworld", 3)
	atlas.open(z, 3, 3)
	_check.call(z.explored.count(1) == 0, "Con otro trazado, lo recordado se descarta")
	var bad: Array = [null, 7, {}, "x"]
	for change: Array in [["map", "%%%"], ["map", "AAAA"], ["w", 99999], ["h", 0], ["zone", "nada"], ["seed", "abc"], ["sig", "x"], ["map", 4]]:
		var d: Dictionary = good.duplicate()
		d[change[0]] = change[1]
		bad.append(d)
	atlas.load_list(bad)
	_check.call(atlas.to_list().is_empty(), "Lo ilegible se ignora")
	atlas.load_list("nada")
	_check.call(atlas.to_list().is_empty(), "Y una partida antigua empieza en blanco")


func _test_worlds() -> void:
	var atlas := MapAtlas.new()
	for world: int in [1, 2, 3, 4]:
		atlas.open(_walked("overworld", world, Vector2i(30, 30)), world, 1)
	var seeds: Array = atlas.to_list().map(func(p: Dictionary) -> String: return p["seed"])
	_check.call(seeds == ["1", "3", "4"], "Se recuerdan el mundo propio y las dos últimas salas (%s)" % [seeds])


func _test_minimap() -> void:
	var map := MinimapOverlay.new()
	var z: ZoneData = ZoneGenerator.generate_zone("overworld", 8, 1)
	var old: ZoneData = _walked("overworld", 8, Vector2i(40, 40))
	z.recall(old.explored)
	map.zone_ref = z
	map._refresh_map(Vector2i(80, 60))
	var img: Image = map.get("_map_img")
	var before: float = img.get_pixel(40, 40).a
	z.reveal_around(Vector2i(40, 40), 9)
	map._refresh_map(Vector2i(40, 40))
	_check.call(before > 0.0 and img.get_pixel(40, 40).a > before * 1.5, "Lo recordado se ve apagado y se enciende al volver")
	map.free()
