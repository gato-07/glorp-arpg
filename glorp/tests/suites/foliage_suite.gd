extends RefCounted
## Follaje y huellas: dónde crece, que sea siempre igual, que se corte y rebrote, y sus topes.

var _tree: SceneTree = null
var _check: Callable
var _wr: WorldRoot = null


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_art()
	_everywhere()
	var probe: NetProbe = NetProbe.boot(tree, 777, "Hoja")
	_wr = probe.world()
	await tree.process_frame
	await _alive()
	await _prints()
	_wr.queue_free()
	probe.queue_free()
	await tree.process_frame


func _field() -> FoliageField:
	return Scenery.foliage


func _art() -> void:
	for shape: String in FoliageArt.SHAPES:
		var rows: Array = FoliageArt.SHAPES[shape]
		_check.call(rows.size() <= FoliageArt.CELL.y and rows.all(func(r: String) -> bool: return r.length() == str(rows[0]).length() and r.length() <= FoliageArt.CELL.x), "'%s' cabe en su casilla" % shape)
	for s: Array in FoliageArt.STAMPS:
		_check.call(s.size() == FoliageArt.PRINT and s.all(func(r: String) -> bool: return r.length() == FoliageArt.PRINT), "Huella bien medida")


func _everywhere() -> void:
	for e: Dictionary in ZoneRegistry.ZONES:
		var id: String = str(e["id"])
		var z: ZoneData = ZoneGenerator.generate_zone(id, 9)
		var tiles: PackedInt32Array = z.tiles.duplicate()
		_check.call(FoliageArt.plants_of(z).size() <= FoliageArt.COLUMNS, "%s: las plantas caben en la lámina" % id)
		for t: int in [ZoneData.TileType.FLOOR, ZoneData.TileType.PATH, ZoneData.TileType.ACCENT]:
			var at := Vector2i(z.tiles.find(t) % z.width, z.tiles.find(t) / z.width)
			if at.x >= 0:
				_check.call(FoliageArt.GROUNDS.has(FoliageArt.ground_of(z, at)), "%s: suelo %d con material" % [id, t])
		var one := FoliageField.new()
		one.build(z)
		var two := FoliageField.new()
		two.build(ZoneGenerator.generate_zone(id, 9))
		var total: int = 0
		var stray: int = 0
		var same: bool = true
		for y: int in range(z.height):
			for x: int in range(z.width):
				var got: Array = one.sprouts(x, y)
				if x % 3 == 0 and got != two.sprouts(x, y):
					same = false
				total += got.size()
				var kind: int = z.get_tile(x, y)
				if not got.is_empty() and (not kind in [ZoneData.TileType.FLOOR, ZoneData.TileType.PATH] or FoliageField._busy(z).has(Vector2i(x, y))):
					stray += 1
		_check.call(same, "%s: mismas matas con la misma semilla" % id)
		_check.call(stray == 0, "%s: nada sobre muros, agua, portales ni cofres" % id)
		_check.call(z.tiles == tiles, "%s: el mapa queda igual" % id)
		if ZoneRegistry.tier_of(id) == 0:
			_check.call(total < 160, "%s: discreto (%d)" % [id, total])
		else:
			_check.call(total > 30, "%s: algo crece (%d)" % [id, total])
		one.free()
		two.free()


func _alive() -> void:
	_wr.load_zone("overworld", "default")
	for i: int in range(20):
		await _tree.process_frame
	var f: FoliageField = _field()
	var z: ZoneData = _wr.current_zone
	_check.call(f._blocks.size() > 0 and f._blocks.size() < (z.width / FoliageField.BLOCK) * (z.height / FoliageField.BLOCK), "Solo crece lo que asoma (%d bloques)" % f._blocks.size())
	_check.call(f.z_index < 0 and f.z_index > -10, "Bajo personajes y botín, sobre el suelo")
	_check.call(f._walkers.any(func(w: FoliageField.Walker) -> bool: return w.node == _wr.get_player()), "El jugador aparta lo que pisa")
	var spot: Vector2 = Vector2.ZERO
	for key: Vector2i in f._blocks:
		var b: FoliageField.Block = f._blocks[key]
		if not b.spots.is_empty():
			spot = b.spots[b.spots.size() / 2]
			break
	var foes: int = _tree.get_nodes_in_group("enemies").size()
	Scenery.area(spot, 60.0)
	var cut: int = f.count(true)
	_check.call(cut > 0 and cut < f.count(), "Un golpe corta algunas (%d de %d)" % [cut, f.count()])
	_check.call(_tree.get_nodes_in_group("enemies").size() == foes, "Y no toca a nadie")
	for i: int in range(200):
		f._wave(spot + Vector2(i * 20.0, 0.0), 20.0, 3.0)
	_check.call(f._waves.size() <= FoliageField.MAX_WAVES, "Ondas con tope")
	await _tree.create_timer(FoliageField.WAVE_LIFE + 0.3).timeout
	_check.call(f._waves.size() < 6, "Y se apagan (%d)" % f._waves.size())
	_wr.load_zone("overworld", "default")
	for i: int in range(5):
		await _tree.process_frame
	_check.call(_field().count() > 0 and _field().count(true) == 0, "Al recargar la zona ha rebrotado")


func _prints() -> void:
	for pair: Array in [["crystal_glacier", true], ["overworld", false]]:
		_wr.load_zone(pair[0], "default")
		await _tree.process_frame
		var f: FoliageField = _field()
		var z: ZoneData = _wr.current_zone
		var i: int = z.tiles.find(ZoneData.TileType.FLOOR)
		var at: Vector2 = z.tile_to_world(Vector2i(i % z.width, i / z.width))
		var from: int = f._next_print
		f._print(at, FoliageArt.FOOT_L)
		_check.call((f._next_print != from) == bool(pair[1]), "%s: %s" % [pair[0], "quedan huellas" if pair[1] else "la hierba no las guarda"])
		for n: int in range(FoliageField.MAX_PRINTS + 10):
			f._print(at, FoliageArt.DENT)
		_check.call(f._next_print < FoliageField.MAX_PRINTS, "%s: huellas con tope" % pair[0])
