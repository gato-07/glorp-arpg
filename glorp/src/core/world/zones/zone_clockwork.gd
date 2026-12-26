class_name ZoneClockwork
extends RefCounted
## Osario Mecánico: un reloj visto desde arriba. Anillo dentado, foso, anillo medio, foso y eje con el
## jefe. Simétrico; los radios no están alineados, así que siempre hay que girar para avanzar.

const POOL: Array[String] = ["bone_sentinel", "bone_sentinel", "void_acolyte", "coil_drone"]
const DEEP: Array[String] = ["bone_sentinel", "bone_sentinel", "coil_drone", "void_acolyte"]
const GATE: Array[String] = ["prop_ribcage", "prop_skull_lantern", "prop_spine"]
const HUB: Vector2i = Vector2i(68, 56)
const R_CORE: float = 16.5
const R_MID_IN: float = 23.0
const R_MID_OUT: float = 31.5
const R_OUT_IN: float = 37.0
const R_OUT_OUT: float = 45.5


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "bone_clockwork", "name": "Osario Mecánico", "subtitle": "Mecanismo Óseo · %s" % ZoneBuilder.level_range("bone_clockwork"),
		"type": GameEnums.ZoneType.BONE_CLOCKWORK, "boss": "boss_bonewright", "salt": 0xB0E5,
	}, seed_value, 140, 112)
	_rings(b)

	# Vestíbulos oeste y este; el del este solo se alcanza cruzando el eje
	b.rect(Rect2i(4, 46, 20, 21), ZoneBuilder.FLOOR)
	b.rect(Rect2i(6, 48, 18, 17), ZoneBuilder.PATH)
	b.corridor([Vector2i(20, 56), Vector2i(29, 56)], 3, ZoneBuilder.PATH, 1)
	_east_way(b)

	# Engranajes satélite en las esquinas, dos de ellos con doble acceso
	var cogs: Array[Vector2i] = [Vector2i(17, 18), Vector2i(119, 18), Vector2i(17, 94), Vector2i(119, 94)]
	for g: Vector2i in cogs:
		_teeth(b, g, 10.0, 12.2, 10, ZoneBuilder.FLOOR)
		b.ring(g, 0.0, 10.4, ZoneBuilder.FLOOR)
		b.ring(g, 0.0, 7.5, ZoneBuilder.PATH)
		b.ring(g, 6.8, 7.5, ZoneBuilder.ACCENT, true)
		var to_hub: Vector2 = (Vector2(HUB) - Vector2(g)).normalized()
		_spoke(b, g, to_hub, 8.0, Vector2(g).distance_to(Vector2(HUB)) - R_OUT_IN - 3.0)
	b.corridor([Vector2i(17, 26), Vector2i(17, 48)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(17, 64), Vector2i(17, 86)], 1, ZoneBuilder.PATH, 1)

	_core(b)

	b.spawn("default", Vector2i(16, 56))
	b.spawn("from_marsh", Vector2i(16, 56))
	b.spawn("from_boss", Vector2i(127, 56))
	b.waypoint(Vector2i(20, 51))
	b.boss(HUB + Vector2i(3, 0), Rect2i(HUB.x - 17, HUB.y - 17, 35, 35))
	b.portal(Vector2i(9, 56), "volt_marsh", "from_clockwork", "Ciénaga Voltaica", GATE)
	b.portal(Vector2i(132, 56), "dungeon_boss", "from_clockwork", "Catedral de la Bobina Oscura", GATE)

	_props(b, cogs)
	_packs(b, cogs)

	b.chest(cogs[0] + Vector2i(-3, -3))
	b.chest(cogs[1] + Vector2i(3, -3))
	b.chest(cogs[2] + Vector2i(-3, 3))
	b.chest(cogs[3] + Vector2i(3, 3))
	b.chest(_polar(PI * -0.5, R_OUT_OUT + 1.5))
	b.chest(_polar(PI * 0.5, R_OUT_OUT + 1.5))

	b.seal(Vector2i(16, 56))
	# Válvulas de vapor simétricas en los dos anillos
	for i: int in range(8):
		var ang: float = TAU * (float(i) + 0.5) / 8.0
		b.hazard(_polar(ang, 28.5), "steam")
		b.hazard(_polar(ang + PI / 8.0, 42.5), "steam")
	return b.z


static func _polar(ang: float, r: float) -> Vector2i:
	return HUB + Vector2i((Vector2.from_angle(ang) * r).round())


static func _teeth(b: ZoneBuilder, c: Vector2i, r0: float, r1: float, count: int, val: int) -> void:
	var n: int = ceili(r1)
	for dy: int in range(-n, n + 1):
		for dx: int in range(-n, n + 1):
			var v: Vector2 = Vector2(dx, dy)
			var d: float = v.length()
			if d >= r0 and d <= r1 and fposmod(v.angle() / TAU * float(count) + 0.25, 1.0) < 0.5:
				b.put(c.x + dx, c.y + dy, val)


static func _spoke(b: ZoneBuilder, from: Vector2i, dir: Vector2, r0: float, r1: float) -> void:
	var r: float = r0
	while r <= r1:
		b.brush(from + Vector2i((dir * r).round()), 1, ZoneBuilder.PATH)
		r += 0.5


static func _rings(b: ZoneBuilder) -> void:
	_teeth(b, HUB, R_OUT_OUT - 0.5, R_OUT_OUT + 3.4, 24, ZoneBuilder.FLOOR)
	b.ring(HUB, R_CORE, R_OUT_OUT, ZoneBuilder.GAP)
	b.ring(HUB, R_OUT_IN, R_OUT_OUT, ZoneBuilder.FLOOR)
	b.ring(HUB, R_OUT_IN + 2.0, R_OUT_OUT - 2.0, ZoneBuilder.PATH)
	b.ring(HUB, R_MID_IN, R_MID_OUT, ZoneBuilder.FLOOR)
	b.ring(HUB, R_MID_IN + 2.0, R_MID_OUT - 2.0, ZoneBuilder.PATH)
	b.ring(HUB, 0.0, R_CORE, ZoneBuilder.FLOOR)
	# Radios exterior-medio: cinco, sin contar el este. Radios medio-eje: tres, desfasados
	for deg: float in [90.0, 270.0, 150.0, 210.0]:
		_spoke(b, HUB, Vector2.from_angle(deg_to_rad(deg)), R_MID_OUT - 1.0, R_OUT_IN + 1.0)
	for deg: float in [180.0, 60.0, 300.0]:
		_spoke(b, HUB, Vector2.from_angle(deg_to_rad(deg)), R_CORE - 1.0, R_MID_IN + 1.0)


## Paso del eje a la salida: corta los dos anillos con un muro a cada lado.
static func _east_way(b: ZoneBuilder) -> void:
	b.rect(Rect2i(HUB.x + 17, HUB.y - 6, 34, 13), ZoneBuilder.WALL)
	b.rect(Rect2i(116, 46, 20, 21), ZoneBuilder.FLOOR)
	b.rect(Rect2i(116, 48, 18, 17), ZoneBuilder.PATH)
	b.corridor([Vector2i(HUB.x + 14, 56), Vector2i(118, 56)], 2, ZoneBuilder.PATH, 1)


static func _core(b: ZoneBuilder) -> void:
	b.ring(HUB, 0.0, R_CORE - 2.5, ZoneBuilder.PATH, true)
	b.ring(HUB, 12.4, 13.4, ZoneBuilder.ACCENT, true)
	for i: int in range(12):
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / 12.0)
		b.rail(HUB + Vector2i((dir * 10.0).round()), HUB + Vector2i((dir * 11.0).round()))
	# Marcas horarias en los anillos
	for i: int in range(24):
		var ang: float = TAU * float(i) / 24.0
		for r: float in [27.3, 41.3]:
			var t: Vector2i = _polar(ang, r)
			if b.z.get_tile(t.x, t.y) == ZoneBuilder.PATH:
				b.tint(t.x, t.y, ZoneBuilder.ACCENT)


static func _props(b: ZoneBuilder, cogs: Array[Vector2i]) -> void:
	b.prop(HUB, "decal_cog")
	b.prop_ring(HUB, 15.0, 12, "prop_skull_lantern", PI / 12.0)
	for i: int in range(12):
		var ang: float = TAU * (float(i) + 0.5) / 12.0
		b.prop(_polar(ang, R_MID_IN + 1.2), "prop_piston" if i % 2 == 0 else "prop_skull_lantern")
		b.prop(_polar(ang + PI / 12.0, R_MID_OUT - 1.0), "prop_bone_gear" if i % 3 == 0 else "prop_spine")
	for i: int in range(24):
		var ang: float = TAU * float(i) / 24.0
		if absf(sin(ang)) < 0.2:
			continue # vestíbulos despejados
		b.prop(_polar(ang, R_OUT_OUT + 1.8), ["prop_bone_gear", "prop_piston", "prop_ribcage", "prop_piston"][i % 4])
		b.prop(_polar(ang + PI / 24.0, R_OUT_IN + 1.2), "prop_skull_lantern" if i % 2 == 0 else "prop_spine")
	for g: Vector2i in cogs:
		b.prop(g, "decal_cog")
		b.prop_ring(g, 9.0, 8, "prop_bone_gear" if g.y < 56 else "prop_ribcage", PI / 8.0)
	for x: int in [13, 127]:
		b.corners(Vector2i(x, 56), 7, 9, "prop_bone_gear")
		b.corners(Vector2i(x, 56), 3, 9, "prop_piston")


static func _packs(b: ZoneBuilder, cogs: Array[Vector2i]) -> void:
	# Anillo exterior cada 30 grados salvo la entrada y la salida; simetría norte-sur
	for i: int in range(1, 6):
		for s: int in [-1, 1]:
			b.wild_pack(_polar(float(s) * deg_to_rad(180.0 - 30.0 * float(i) + 5.0), 41.3), POOL if i <= 3 else DEEP, i == 3)
	for deg: float in [165.0, 120.0, 75.0, 35.0]:
		for s: int in [-1, 1]:
			b.wild_pack(_polar(float(s) * deg_to_rad(deg), 27.3), DEEP, deg == 75.0)
	for i: int in range(4):
		b.wild_pack(cogs[i] + Vector2i(0, 3 if cogs[i].y < 56 else -3), DEEP, true)
	for deg: float in [22.0, -22.0]:
		b.wild_pack(_polar(deg_to_rad(deg), 41.3), DEEP)
	for y: int in [36, 76]:
		b.wild_pack(Vector2i(17, y), POOL)
