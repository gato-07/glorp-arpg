extends RefCounted
## Variantes de los props: dibujos válidos y distintos, reparto igual en todos los equipos, vecinos
## que no se repiten, nada importante tapado y copas que se aclaran cuando hay alguien detrás.

const MINE: Dictionary = {
	"prop_tree": 12, "prop_mangrove": 4, "prop_crystal": 5, "prop_obelisk": 5, "prop_pillar": 5, "prop_arch": 3,
	"prop_brazier": 3, "prop_pylon": 3, "prop_forge": 2, "prop_ice_spire": 4, "prop_lamp": 3, "prop_barrel": 4,
	"prop_crates": 4, "prop_dry_bush": 4,
}

var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_drawings()
	_spread()
	await _in_world(tree)


func _drawings() -> void:
	for id: String in MINE:
		_check.call(PropVariants.count(id) == int(MINE[id]), "%s: %d variantes" % [id, MINE[id]])
	for id: String in PropVariants.ids():
		var seen: Dictionary = {}
		var frames: int = int(PropVariants.option(id, 0, "frames", 1))
		var good: bool = true
		for v: int in range(PropVariants.count(id)):
			var images: Array[Image] = PropVariants.build(PropVariants.sprite_id(id, v))
			seen[hash(images[0].get_data())] = true
			good = good and images.size() == frames and images[0].get_used_rect().has_area()
			good = good and images.all(func(i: Image) -> bool: return i.get_size() == images[0].get_size())
			if bool(PropVariants.option(id, v, "tall", false)):
				_check.call(PropVariants.option(id, v, "size", Vector2i.ZERO) == images[0].get_size(), "%s#%d: el tamaño declarado es el del dibujo" % [id, v])
			var light: Vector2 = PropVariants.option(id, v, "light", Vector2.ZERO)
			good = good and Rect2(Vector2.ZERO, images[0].get_size()).has_point(light)
			if PropVariants.build(PropVariants.sprite_id(id, v))[0].get_data() != images[0].get_data():
				good = false
		_check.call(good, "%s: dibujos completos, estables y con su luz dentro" % id)
		_check.call(seen.size() == PropVariants.count(id), "%s: ninguna variante repite dibujo" % id)
		if BiomeArt.has_sprite(id):
			_check.call(frames == int(BiomeArt.FRAMES.get(id, FarProps.FRAMES.get(id, 0))), "%s: conserva sus fotogramas" % id)
	_check.call(PixelArtFactory.get_sprite("prop_tree") == PixelArtFactory.get_animation_frames("prop_tree", "idle")[0], "prop_tree a secas sigue valiendo")
	_check.call(PixelArtFactory.get_sprite("prop_tree#3") != PixelArtFactory.get_sprite("prop_tree"), "prop_tree#3 es otro dibujo")
	_check.call(not PropVariants.has_sprite("prop_tree#99") and not PropVariants.has_sprite("prop_dummy"), "Lo que no existe no se inventa")
	var one: PropVariants.Pick = PropVariants.pick("prop_tree", Vector2i(4, 9), "overworld")
	var two: PropVariants.Pick = PropVariants.pick("prop_tree", Vector2i(4, 9), "overworld")
	_check.call(one.variant == two.variant and one.flip == two.flip and one.tone == two.tone, "Una casilla, siempre el mismo árbol")


func _spread() -> void:
	for e: Dictionary in ZoneRegistry.ZONES:
		var id: String = str(e["id"])
		var zone: ZoneData = ZoneGenerator.generate_zone(id, 777)
		var before: int = hash(zone.props)
		var t0: int = Time.get_ticks_usec()
		var picks: Array[PropVariants.Pick] = PropVariants.assign(zone)
		var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
		var again: Array[PropVariants.Pick] = PropVariants.assign(ZoneGenerator.generate_zone(id, 777))
		var same: bool = picks.size() == zone.props.size() and again.size() == picks.size()
		var spots: Dictionary = PropVariants._spots(zone)
		var hidden: int = 0
		var twins: int = 0
		var pairs: int = 0
		for i: int in range(picks.size()):
			var p: PropVariants.Pick = picks[i]
			same = same and p.variant == again[i].variant and p.flip == again[i].flip and p.tone == again[i].tone
			var tile: Vector2i = zone.props[i]["tile"]
			if PropVariants.has(p.prop_id) and bool(PropVariants.option(p.prop_id, p.variant, "tall", false)) and PropVariants.covers_spot(p.prop_id, p.variant, tile, spots):
				hidden += 1
			if p.prop_id == "prop_tree":
				for j: int in range(i):
					if picks[j].prop_id == p.prop_id and ((zone.props[j]["tile"] as Vector2i) - tile).length() < 6.0:
						pairs += 1
						twins += 1 if picks[j].variant == p.variant else 0
		_check.call(same, "%s: el mismo reparto en todos los equipos" % id)
		_check.call(hash(zone.props) == before, "%s: el trazado no se toca" % id)
		_check.call(hidden == 0, "%s: ningún prop alto tapa cofres, bocas, portales ni personajes (%d)" % [id, hidden])
		_check.call(twins * 20 <= pairs, "%s: árboles vecinos distintos (%d iguales de %d)" % [id, twins, pairs])
		_check.call(ms < 60.0, "%s: reparto en %.1f ms" % [id, ms])
	var hub: ZoneData = ZoneGenerator.generate_zone("hub", 777)
	for p: PropVariants.Pick in PropVariants.assign(hub):
		if p.prop_id == "prop_tree":
			_check.call(p.variant >= 8, "Bastión: árbol de los menores (%d)" % p.variant)
	hub.props = [{"tile": Vector2i(10, 10), "prop_id": "prop_tree", "variant": 2}]
	_check.call(PropVariants.assign(hub)[0].variant == 2, "Una entrada puede fijar su dibujo")


func _in_world(tree: SceneTree) -> void:
	var box := Node2D.new()
	box.y_sort_enabled = true
	tree.root.add_child(box)
	var renderer := ZoneRenderer.new()
	tree.root.add_child(renderer)
	var zone: ZoneData = ZoneGenerator.generate_zone("overworld", 777)
	renderer.build_zone(zone, box)
	var talls: Array = renderer.get("_talls")
	_check.call(talls.size() > 40, "Páramo: %d props altos vigilados" % talls.size())
	var lit: Array[LightSources.Source] = renderer.light_sources()
	var placed: Array[Node2D] = renderer.get("_spawned_props")
	var i: int = 0
	var aligned: bool = true
	for prop: Node2D in placed:
		var id: String = PropVariants.base_of(str(zone.props[i]["prop_id"]))
		if LightSources.PROPS.has(id) and not id.begins_with("decal_"):
			var s: LightSources.Source = lit.pop_front()
			var tall: float = float((prop as Sprite2D).texture.get_height())
			aligned = aligned and absf(s.tip.x - prop.position.x) < 20.0 and s.tip.y < prop.position.y + 2.0 and s.tip.y > prop.position.y - tall
		i += 1
	_check.call(aligned, "Cada luz nace dentro de su prop")
	for flame: Variant in renderer.get("_flames"):
		var sprite: Sprite2D = flame.sprite
		var prop: Sprite2D = sprite.get_parent()
		var top: float = prop.offset.y - prop.texture.get_height() * 0.5
		var base: float = sprite.position.y + sprite.texture.get_height() * 0.5
		if base < top + 6.0 or base > top + 20.0:
			_check.call(false, "Llama fuera de su brasero")
			break
	# Alguien detrás de una copa
	var tall: Variant = talls[0]
	renderer.set("_active_talls", [] as Array)
	var body := Node2D.new()
	body.add_to_group("remote_players")
	box.add_child(body)
	body.global_position = (tall.cover as Rect2).get_center()
	(renderer.get("_active_talls") as Array).append(tall)
	for k: int in range(12):
		renderer.call("_update_veils", 0.05)
	_check.call(absf(tall.sprite.modulate.a - ZoneRenderer.VEIL_PLAYER) < 0.01, "La copa se aclara con un jugador detrás")
	body.global_position = tall.sprite.global_position + Vector2(0.0, 6.0)
	for k: int in range(12):
		renderer.call("_update_veils", 0.05)
	_check.call(tall.sprite.modulate.a == 1.0, "Y vuelve a ser opaca si está delante")
	box.queue_free()
	renderer.queue_free()
	await tree.process_frame
