extends RefCounted
## Acabado del suelo: clases por baldosa, detalles pintados y que nada de ello toque el mapa.


func run(_tree: SceneTree, check: Callable) -> void:
	_every_zone(check)
	_tile_map(check)
	_details(check)
	_landmarks(check)


func _every_zone(check: Callable) -> void:
	for e: Dictionary in ZoneRegistry.ZONES:
		var id: String = str(e["id"])
		var z: ZoneData = ZoneGenerator.generate_zone(id, 5)
		var before: PackedInt32Array = z.tiles.duplicate()
		var mat: ShaderMaterial = FloorSurface.material_for(z)
		var map: Texture2D = mat.get_shader_parameter("tiles") as Texture2D
		check.call(FloorSurface.LOOKS.has(z.zone_type) and FloorDetails.SETS.has(z.zone_type), "%s: tiene acabado y detalles propios" % id)
		check.call(map != null and Vector2i(map.get_size()) == Vector2i(z.width, z.height), "%s: un píxel por baldosa" % id)
		check.call(z.tiles == before, "%s: el acabado no cambia el mapa" % id)
		check.call(not z.underground or (mat.get_shader_parameter("wear") as Vector3).x == 1.0, "%s: roca desgastada en las cavernas" % id)


func _tile_map(check: Callable) -> void:
	var z := ZoneData.new()
	z.init_buffers(12, 12, ZoneData.TileType.WALL)
	for y: int in range(6, 11):
		for x: int in range(2, 10):
			z.set_tile(x, y, ZoneData.TileType.FLOOR)
	z.set_tile(4, 8, ZoneData.TileType.PATH)
	z.set_tile(5, 8, ZoneData.TileType.ACCENT)
	z.set_tile(6, 8, ZoneData.TileType.GAP)
	var img: Image = FloorSurface.tile_map(z)
	var at: Callable = func(x: int, y: int) -> Vector2i:
		var c: Color = img.get_pixel(x, y)
		return Vector2i(roundi(c.r * 255.0 / 32.0), roundi(c.g * 255.0 / 32.0))
	check.call(at.call(4, 8) == Vector2i(FloorSurface.PATH, 0) and at.call(5, 8) == Vector2i(FloorSurface.ACCENT, 0) and at.call(6, 8) == Vector2i(FloorSurface.GAP, 0), "Camino, losa y foso se distinguen")
	check.call(at.call(4, 5) == Vector2i(FloorSurface.FACE, 1), "El muro sobre el suelo enseña la cara")
	check.call(at.call(4, 4) == Vector2i(FloorSurface.ROOF, 2) and at.call(4, 0) == Vector2i(FloorSurface.ROOF, 6), "La masa sabe a cuánto queda el suelo")
	check.call(at.call(4, 11).x == FloorSurface.ROOF, "El borde del mapa no enseña la cara")


func _details(check: Callable) -> void:
	for shape: String in FloorDetails.SHAPES:
		var rows: Array = FloorDetails.SHAPES[shape]
		check.call(rows.size() <= 16 and str(rows[0]).length() <= 16 and rows.all(func(r: String) -> bool: return r.length() == str(rows[0]).length()), "Detalle '%s' cabe en una baldosa" % shape)
	for zt: int in FloorDetails.SETS:
		for part: String in ["floor", "base", "road"]:
			for e: Array in FloorDetails.SETS[zt][part]:
				check.call(FloorDetails.SHAPES.has(e[0]), "Zona %d: existe el detalle '%s'" % [zt, e[0]])
	for id: String in ["overworld", "drowned_rails", "bone_clockwork_cave"]:
		var z: ZoneData = ZoneGenerator.generate_zone(id, 9)
		var img: Image = Image.create_empty(z.width * 16, z.height * 16, false, Image.FORMAT_RGBA8)
		FloorDetails.stamp(img, z)
		var painted: int = 0
		var stray: int = 0
		for y: int in range(z.height):
			for x: int in range(z.width):
				if img.get_region(Rect2i(x * 16, y * 16, 16, 16)).is_invisible():
					continue
				painted += 1
				var t: int = z.get_tile(x, y)
				if t != ZoneData.TileType.FLOOR and t != ZoneData.TileType.PATH:
					stray += 1
		check.call(painted > 40 and stray == 0, "%s: %d detalles, ninguno fuera del suelo" % [id, painted])


func _landmarks(check: Callable) -> void:
	for s: int in range(6):
		var top: ZoneData = ZoneGenerator.generate_zone("ashfrost_pass", 100 + s * 37)
		var fridges: int = top.props.filter(func(p: Dictionary) -> bool: return str(p["prop_id"]).begins_with("prop_fridge")).size()
		check.call(fridges >= 12 and top.props.any(func(p: Dictionary) -> bool: return p["prop_id"] == "prop_fridge_container"), "Cumbre, semilla %d: %d refrigeradores y su contenedor" % [s, fridges])
		for id: String in ["ashen_foundry_cave", "ashen_foundry_cave2"]:
			var z: ZoneData = ZoneGenerator.generate_zone(id, 100 + s * 37)
			var ids: Array = z.props.map(func(p: Dictionary) -> String: return p["prop_id"])
			check.call(["prop_giant_bolt", "prop_giant_nut", "prop_giant_gear", "prop_crucible", "prop_girders", "decal_factory_plate"].all(func(i: String) -> bool: return ids.has(i)), "%s, semilla %d: se nota que era una fábrica" % [id, s])
