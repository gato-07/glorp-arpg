extends RefCounted
## Decorado lejano y subterráneo (BiomeArtDeep): fotogramas, tamaños, luz en su sitio, pie apoyado y
## siluetas de verdad distintas entre variantes.

const IDS: Dictionary = {
	"prop_fulgurite": 4, "prop_glass_shard": 4, "prop_dune_column": 4, "prop_glass_lamp": 3, "prop_dune_statue": 2, "prop_buried_arch": 2,
	"prop_larva_cell": 4, "prop_wax_pillar": 4, "prop_honey_pot": 4, "prop_amber_block": 4, "prop_wax_candles": 2, "prop_comb_arch": 2,
	"prop_book_tower": 5, "prop_scroll_heap": 4, "prop_ink_well": 4, "prop_paper_lantern": 3, "prop_lectern": 3, "prop_ladder_shelf": 2,
	"prop_stalagmite": 9, "prop_cave_torch": 4, "prop_cave_roots": 4, "prop_cave_bones": 4, "prop_cave_crystal": 3, "prop_cave_shroom": 3,
	"prop_giant_bolt": 3, "prop_giant_nut": 3, "prop_giant_gear": 3, "prop_girders": 3, "prop_crucible": 2,
}


func run(_tree: SceneTree, check: Callable) -> void:
	for id: String in IDS:
		_prop(id, check)
	_caves(check)


func _prop(id: String, check: Callable) -> void:
	var n: int = PropVariants.count(id)
	check.call(n == int(IDS[id]), "%s: %d variantes" % [id, n])
	var frames: int = int(FarProps.FRAMES.get(id, BiomeArt.FRAMES.get(id, 1)))
	var ok_frames: bool = true
	var ok_size: bool = true
	var ok_foot: bool = true
	var ok_light: bool = true
	var masks: Array[Image] = []
	for v: int in range(n):
		var anim: Array[Image] = PropVariants.build(PropVariants.sprite_id(id, v))
		var img: Image = anim[0]
		ok_frames = ok_frames and anim.size() == frames and anim.all(func(i: Image) -> bool: return i.get_size() == img.get_size())
		var tall: bool = bool(PropVariants.option(id, v, "tall", false))
		ok_size = ok_size and (not tall or PropVariants.option(id, v, "size", Vector2i.ZERO) == img.get_size())
		# El dibujo toca el suelo: ni flota ni se hunde
		var gap: int = img.get_height() - img.get_used_rect().end.y
		var foot: float = float(PropVariants.option(id, v, "foot", 0.0))
		ok_foot = ok_foot and foot - float(gap) >= 0.0 and foot - float(gap) <= 4.0
		if LightSources.PROPS.has(id):
			var at: Vector2 = PropVariants.option(id, v, "light", Vector2.INF) as Vector2
			ok_light = ok_light and at != Vector2.INF and img.get_used_rect().grow(1).has_point(Vector2i(at))
		masks.append(img)
	check.call(ok_frames, "%s: %d fotogramas iguales de tamaño" % [id, frames])
	check.call(ok_size, "%s: tamaño declarado" % id)
	check.call(ok_foot, "%s: apoya en el suelo" % id)
	check.call(ok_light, "%s: la luz nace en el dibujo" % id)
	var worst: float = 1.0
	for a: int in range(n):
		for b: int in range(a + 1, n):
			worst = minf(worst, _apart(masks[a], masks[b]))
	check.call(worst > 0.12, "%s: siluetas distintas (%.2f)" % [id, worst])


## Parte de la silueta que no coincide, con los dos dibujos centrados y apoyados en la misma línea.
func _apart(a: Image, b: Image) -> float:
	var w: int = maxi(a.get_width(), b.get_width())
	var h: int = maxi(a.get_height(), b.get_height())
	var all: int = 0
	var off: int = 0
	for y: int in range(h):
		for x: int in range(w):
			var pa: bool = _solid(a, x, y, w, h)
			var pb: bool = _solid(b, x, y, w, h)
			all += 1 if pa or pb else 0
			off += 1 if pa != pb else 0
	return float(off) / float(maxi(1, all))


func _solid(img: Image, x: int, y: int, w: int, h: int) -> bool:
	var ix: int = x - (w - img.get_width()) / 2
	var iy: int = y - (h - img.get_height())
	return ix >= 0 and iy >= 0 and ix < img.get_width() and iy < img.get_height() and img.get_pixel(ix, iy).a > 0.5


## Cada caverna viste sus estalagmitas con lo suyo y no con lo de otra.
func _caves(check: Callable) -> void:
	var own: Dictionary = {"overworld_cave": 4, "ashen_foundry_cave": 5, "crystal_glacier_cave": 6, "bone_clockwork_cave": 7, "glass_dunes_cave": 8}
	for zone: String in own:
		var seen: Dictionary = {}
		for i: int in range(300):
			seen[PropVariants.pick("prop_stalagmite", Vector2i(i % 20, i / 20), zone).variant] = true
		var alien: Array = own.values().filter(func(v: int) -> bool: return v != own[zone] and seen.has(v))
		check.call(seen.has(own[zone]) and alien.is_empty(), "%s: estalagmitas de su zona" % zone)
