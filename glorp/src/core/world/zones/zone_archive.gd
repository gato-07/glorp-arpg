class_name ZoneArchive
extends RefCounted
## Archivo sin Fondo: una galería de estanterías alrededor de un pozo que no acaba. El despacho del
## Bibliotecario cuelga en medio; se rodea el vacío por la izquierda o por la derecha hasta dar con
## uno de sus tres puentes (el de la entrada se cayó).

const POOL: Array[String] = ["ink_tome", "ink_tome", "void_acolyte", "volt_leech"]
const DESK: Array[String] = ["ink_tome", "coil_drone", "void_acolyte", "coil_drone"]
const GATE: Array[String] = ["prop_ladder_shelf", "prop_paper_lantern", "prop_book_tower"]
const CAVE_FRAME: Array[String] = ["prop_ladder_shelf", "prop_paper_lantern", "prop_ink_well"]
const W: int = 164
const H: int = 130
const DESK_AT := Vector2i(82, 66)
const PIT := Rect2i(48, 36, 69, 61)


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "endless_archive", "name": "Archivo sin Fondo", "subtitle": "Se ruega silencio · %s" % ZoneRegistry.level_text("endless_archive"),
		"type": GameEnums.ZoneType.ENDLESS_ARCHIVE, "boss": "boss_librarian", "salt": 0x83C7,
	}, seed_value, W, H)
	var side: int = -1 if b.rng.randf() < 0.5 else 1
	var arrival := Vector2i(82 + b.rng.randi_range(-8, 8), 19)
	var entry_gate := Vector2i(arrival.x, 9)

	b.rect(Rect2i(4, 5, W - 8, H - 9), ZoneBuilder.FLOOR)
	# Muros que separan las salas, con puertas anchas
	for y: int in [34, 97]:
		for x: int in [4, 126]:
			b.rect(Rect2i(x, y, 34, 3), ZoneBuilder.WALL)
			var door: int = x + 17 + b.rng.randi_range(-6, 6)
			b.rect(Rect2i(door - 4, y, 9, 3), ZoneBuilder.PATH)
	for x: int in [46, 116]:
		b.rect(Rect2i(x, 5, 3, 8), ZoneBuilder.WALL)
		b.rect(Rect2i(x, 118, 3, 8), ZoneBuilder.WALL)

	# Salas y cómo se guardan los libros en cada una
	var halls: Array[Rect2i] = [
		Rect2i(6, 8, 31, 25), Rect2i(127, 8, 31, 25), Rect2i(6, 39, 31, 27), Rect2i(127, 39, 31, 27),
		Rect2i(6, 68, 31, 27), Rect2i(127, 68, 31, 27), Rect2i(6, 101, 31, 24), Rect2i(127, 101, 31, 24), Rect2i(52, 109, 60, 15),
	]
	var modes: Array[String] = ["rows", "blocks", "rows", "reading", "stagger", "blocks", "stagger", "rows"]
	for i: int in range(modes.size() - 1, 0, -1):
		var j: int = b.rng.randi_range(0, i)
		var tmp: String = modes[i]
		modes[i] = modes[j]
		modes[j] = tmp
	modes.append("rows")
	# La boca, al fondo de una de las salas de abajo
	var cave_hall: int = 6 if side > 0 else 7
	modes[cave_hall] = "mouth"
	var stop_hall: int = 2 if side < 0 else 3
	modes[stop_hall] = "reading"
	for i: int in range(halls.size()):
		_shelves(b, halls[i], modes[i])
	for x: int in [54, 97]:
		b.rect(Rect2i(x + b.rng.randi_range(-1, 1), 12, 14, 2), ZoneBuilder.WALL)
		b.rect(Rect2i(x + b.rng.randi_range(-1, 1), 19, 14, 2), ZoneBuilder.WALL)

	# El pozo, el despacho y los puentes
	b.rect(PIT, ZoneBuilder.GAP)
	# Estantes sueltos que flotan en el pozo
	for _i: int in range(26):
		var t := Vector2i(b.rng.randi_range(PIT.position.x + 3, PIT.end.x - 9), b.rng.randi_range(PIT.position.y + 4, PIT.end.y - 6))
		if absi(t.y + 1 - DESK_AT.y) > 8 and absi(t.x + 2 - DESK_AT.x) > 9 and Vector2(t + Vector2i(2, 1) - DESK_AT).length() > 25.0:
			b.rect(Rect2i(t, Vector2i(b.rng.randi_range(3, 6), 2)), ZoneBuilder.WALL)
	b.octagon(DESK_AT, 18, 18, 6, ZoneBuilder.FLOOR)
	b.octagon(DESK_AT, 14, 14, 5, ZoneBuilder.PATH)
	for s: int in [-1, 1]:
		b.rect(Rect2i(DESK_AT.x + (17 if s > 0 else -36), DESK_AT.y - 4, 20, 9), ZoneBuilder.FLOOR)
		b.rect(Rect2i(DESK_AT.x + (17 if s > 0 else -36), DESK_AT.y - 2, 20, 5), ZoneBuilder.PATH)
	b.rect(Rect2i(DESK_AT.x - 4, DESK_AT.y + 17, 9, 16), ZoneBuilder.FLOOR)
	b.rect(Rect2i(DESK_AT.x - 2, DESK_AT.y + 17, 5, 16), ZoneBuilder.PATH)
	b.rect(Rect2i(DESK_AT.x - 4, PIT.position.y, 9, 4 + b.rng.randi_range(0, 2)), ZoneBuilder.FLOOR) # lo que queda del cuarto

	# Galería que rodea el pozo
	var loop: Array[Vector2i] = [Vector2i(42, 29), Vector2i(122, 29), Vector2i(122, 103), Vector2i(42, 103), Vector2i(42, 29)]
	b.corridor(loop, 2, ZoneBuilder.PATH, 2)
	b.corridor([entry_gate, Vector2i(arrival.x, 29)], 2, ZoneBuilder.PATH, 2)
	for k: int in range(loop.size() - 1):
		b.rail(loop[k], loop[k + 1], 6)
	b.ring(DESK_AT, 10.4, 11.5, ZoneBuilder.ACCENT, true)
	b.rail(DESK_AT + Vector2i(-34, 0), DESK_AT + Vector2i(34, 0), 3)
	b.rail(DESK_AT, DESK_AT + Vector2i(0, 30), 3)

	var stop: Vector2i = halls[stop_hall].get_center()
	var hc: Rect2i = halls[cave_hall]
	var cave_pos := Vector2i(b.rng.randi_range(hc.position.x + 8, hc.end.x - 9), b.rng.randi_range(hc.position.y + 9, hc.end.y - 8))
	b.spawn("default", arrival)
	b.spawn(ZoneLinks.tag_from("amber_hive"), arrival)
	b.waypoint(stop)
	b.cave_site(cave_pos, CAVE_FRAME)
	b.boss(DESK_AT + Vector2i(0, -3), Rect2i(DESK_AT.x - 18, DESK_AT.y - 18, 37, 37))
	b.portal(entry_gate, "amber_hive", "", "", GATE)

	_props(b, halls, modes, loop)
	var hall_order: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7]
	hall_order.erase(cave_hall)
	for i: int in hall_order:
		var r: Rect2i = halls[i]
		b.chest(Vector2i(r.position.x + 2 if r.position.x < 80 else r.end.x - 3, b.rng.randi_range(r.position.y + 2, r.end.y - 3)))

	var champs: int = 0
	for i: int in range(halls.size()):
		var r: Rect2i = halls[i]
		for k: int in range(3 if i < 8 else 4):
			var t := Vector2i(b.rng.randi_range(r.position.x + 3, r.end.x - 4), r.position.y + 4 + (r.size.y - 8) * k / 2 if i < 8 else r.get_center().y)
			var champion: bool = champs < 8 and k == 1
			if b.safe_wild_pack(t, DESK if modes[i] == "reading" else POOL, champion) and champion:
				champs += 1
	for t: Vector2i in [Vector2i(42, 46), Vector2i(42, 86), Vector2i(122, 46), Vector2i(122, 86), Vector2i(64, 103), Vector2i(100, 103)]:
		b.safe_wild_pack(t, DESK)

	for i: int in range(halls.size()):
		for _k: int in range(4):
			var r: Rect2i = halls[i]
			b.safe_hazard(Vector2i(b.rng.randi_range(r.position.x + 2, r.end.x - 3), b.rng.randi_range(r.position.y + 2, r.end.y - 3)), "ink")
	for t: Vector2i in [Vector2i(42, 56), Vector2i(122, 56), Vector2i(42, 78), Vector2i(122, 78), Vector2i(74, 103), Vector2i(92, 103)]:
		b.safe_hazard(t + Vector2i(b.rng.randi_range(-2, 2), b.rng.randi_range(-3, 3)), "ink")

	b.seal(arrival)
	b.scatter(0.016, 2, func(t: Vector2i) -> String:
		if (t - DESK_AT).length_squared() < 420 or absi(t.x - DESK_AT.x) < 40 and absi(t.y - DESK_AT.y) < 32:
			return ""
		var r: float = b.rng.randf()
		return "prop_book_tower" if r < 0.40 else ("prop_scroll_heap" if r < 0.68 else ("prop_ink_well" if r < 0.84 else "prop_lectern")))
	return b.z


## Estanterías de una sala: muros bajos de dos casillas con pasillos de cinco.
static func _shelves(b: ZoneBuilder, r: Rect2i, mode: String) -> void:
	match mode:
		"rows":
			var y: int = r.position.y + 5
			while y < r.end.y - 6:
				var cut: int = b.rng.randi_range(8, r.size.x - 14)
				b.rect(Rect2i(r.position.x + 5, y, cut - 5, 2), ZoneBuilder.WALL)
				b.rect(Rect2i(r.position.x + cut + 6, y, r.size.x - cut - 11, 2), ZoneBuilder.WALL)
				y += 7
		"stagger":
			var odd: bool = false
			var y: int = r.position.y + 5
			while y < r.end.y - 6:
				b.rect(Rect2i(r.position.x + (0 if odd else 7), y, r.size.x - 7, 2), ZoneBuilder.WALL)
				odd = not odd
				y += 7
		"blocks":
			for gy: int in range(2):
				for gx: int in range(2):
					var at := Vector2i(r.position.x + 5 + gx * 13, r.position.y + 5 + gy * 10)
					b.rect(Rect2i(at, Vector2i(8, 5)), ZoneBuilder.WALL)
		"reading":
			for s: Vector2i in ZoneBuilder.DIAGONALS:
				b.rect(Rect2i(r.get_center() + s * Vector2i(10, 8) - Vector2i(2, 1), Vector2i(5, 2)), ZoneBuilder.WALL)
			b.octagon(r.get_center(), 8, 6, 3, ZoneBuilder.PATH)


static func _props(b: ZoneBuilder, halls: Array[Rect2i], modes: Array[String], loop: Array[Vector2i]) -> void:
	for i: int in range(halls.size()):
		var c: Vector2i = halls[i].get_center()
		if modes[i] == "reading":
			b.corners(c, 6, 4, "prop_paper_lantern")
			b.corners(c, 3, 3, "prop_lectern")
		elif modes[i] != "mouth":
			b.corners(c, halls[i].size.x / 2 - 2, 3, "prop_paper_lantern")
		b.prop(c + Vector2i(b.rng.randi_range(-8, 8), b.rng.randi_range(-6, 6)), "decal_ink")
	# Farolillos a lo largo de la galería, por fuera
	for k: int in range(loop.size() - 1):
		var a := Vector2(loop[k])
		var z := Vector2(loop[k + 1])
		var out: Vector2 = -(z - a).normalized().orthogonal()
		for i: int in range(1, 8):
			b.prop(Vector2i((a.lerp(z, float(i) / 8.0) - out * 4.0).round()), "prop_paper_lantern" if i % 2 == 0 else "prop_book_tower")
	b.corners(DESK_AT, 13, 8, "prop_paper_lantern")
	b.corners(DESK_AT, 8, 13, "prop_book_tower")
	b.prop_ring(DESK_AT, 16.0, 6, "prop_ink_well", 0.4)
	b.prop(DESK_AT + Vector2i(0, -16), "prop_ladder_shelf", 2)
	for s: int in [-1, 1]:
		b.prop(DESK_AT + Vector2i(s * 32, -3), "prop_paper_lantern")
		b.prop(DESK_AT + Vector2i(s * 32, 3), "prop_paper_lantern")
