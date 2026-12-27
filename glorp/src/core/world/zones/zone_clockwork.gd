class_name ZoneClockwork
extends RefCounted
## Osario Mecánico: gran reloj óseo visto desde arriba, con cubiertas concéntricas anchas, fosos,
## radios amplios (7+ casillas) que giran según la semilla y engranajes satélite en las esquinas.

const POOL: Array[String] = ["bone_sentinel", "bone_sentinel", "void_acolyte", "coil_drone"]
const DEEP: Array[String] = ["bone_sentinel", "bone_sentinel", "coil_drone", "void_acolyte"]
const GATE: Array[String] = ["prop_ribcage", "prop_skull_lantern", "prop_spine"]
const CAVE_FRAME: Array[String] = ["prop_ribcage", "prop_skull_lantern", "prop_spine"]

const R_CORE: float = 16.5
const R_MID_IN: float = 22.5
const R_MID_OUT: float = 36.5
const R_OUT_IN: float = 42.5
const R_OUT_OUT: float = 55.5


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "bone_clockwork", "name": "Osario Mecánico", "subtitle": "Mecanismo Óseo · %s" % ZoneRegistry.level_text("bone_clockwork"),
		"type": GameEnums.ZoneType.BONE_CLOCKWORK, "boss": "boss_bonewright", "salt": 0xB0E5,
	}, seed_value, 166, 132)

	var hub: Vector2i = Vector2i(82 + b.rng.randi_range(-3, 3), 66 + b.rng.randi_range(-2, 2))
	var spin: float = b.rng.randf_range(-14.0, 14.0)
	var wp_side: float = -1.0 if b.rng.randf() < 0.5 else 1.0
	var cave_cog_idx: int = 1 if b.rng.randf() < 0.5 else 3 # NE o SE, lejos de la llegada

	_rings(b, hub, spin)

	# Vestíbulos oeste y este (anchos y despejados)
	b.rect(Rect2i(4, hub.y - 12, 26, 25), ZoneBuilder.FLOOR)
	b.rect(Rect2i(6, hub.y - 10, 22, 21), ZoneBuilder.PATH)
	b.corridor([Vector2i(24, hub.y), Vector2i(hub.x - 46, hub.y)], 4, ZoneBuilder.PATH, 1)
	_east_way(b, hub)

	# Engranajes satélite en las 4 esquinas con desplazamiento por semilla y puentes de 7 casillas
	var cogs: Array[Vector2i] = [
		Vector2i(20 + b.rng.randi_range(-2, 3), 20 + b.rng.randi_range(-2, 3)),
		Vector2i(146 + b.rng.randi_range(-3, 2), 20 + b.rng.randi_range(-2, 3)),
		Vector2i(20 + b.rng.randi_range(-2, 3), 112 + b.rng.randi_range(-3, 2)),
		Vector2i(146 + b.rng.randi_range(-3, 2), 112 + b.rng.randi_range(-3, 2)),
	]
	for g: Vector2i in cogs:
		_teeth(b, g, 11.5, 13.8, 10, ZoneBuilder.FLOOR)
		b.ring(g, 0.0, 12.0, ZoneBuilder.FLOOR)
		b.ring(g, 0.0, 8.5, ZoneBuilder.PATH)
		b.ring(g, 7.8, 8.5, ZoneBuilder.ACCENT, true)
		var to_hub: Vector2 = (Vector2(hub) - Vector2(g)).normalized()
		_spoke(b, g, to_hub, 8.0, Vector2(g).distance_to(Vector2(hub)) - R_OUT_IN - 3.0, 4)
	# Enlaces anchos (9 casillas) entre los engranajes occidentales y el vestíbulo oeste
	b.corridor([Vector2i(cogs[0].x, cogs[0].y + 8), Vector2i(cogs[0].x, hub.y - 8)], 4, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(cogs[2].x, hub.y + 8), Vector2i(cogs[2].x, cogs[2].y - 8)], 4, ZoneBuilder.PATH, 1)

	# Pequeños pilares mecánicos sueltos en el anillo exterior (lejos de las bocas de los radios)
	for deg: float in [90.0, 270.0, 152.0, 208.0]:
		var pt: Vector2i = _polar(hub, deg_to_rad(deg + spin * 0.3), 49.0)
		b.rect(Rect2i(pt.x - 1, pt.y - 1, 3, 3), ZoneBuilder.WALL)

	_core(b, hub)
	b.smooth_specks()

	var arrival: Vector2i = Vector2i(17, hub.y)
	var exit_spawn: Vector2i = Vector2i(151, hub.y)
	var waypoint_pos: Vector2i = _polar(hub, deg_to_rad(180.0 + wp_side * 42.0), 29.5)
	var cave_pos: Vector2i = cogs[cave_cog_idx]

	b.spawn("default", arrival)
	b.spawn("from_marsh", arrival)
	b.spawn("from_boss", exit_spawn)
	b.waypoint(waypoint_pos)
	b.cave_site(cave_pos, CAVE_FRAME)
	b.boss(hub + Vector2i(3, 0), Rect2i(hub.x - 17, hub.y - 17, 35, 35))
	b.portal(Vector2i(9, hub.y), "volt_marsh", "from_clockwork", "Ciénaga Voltaica", GATE)
	b.portal(Vector2i(156, hub.y), "dungeon_boss", "from_clockwork", "Catedral de la Bobina Oscura", GATE)

	_props(b, hub, cogs, waypoint_pos)

	# 7 cofres (+1): en engranajes satélite, balcones dentados y anillo medio
	for i: int in range(4):
		if i != cave_cog_idx:
			b.chest(cogs[i] + Vector2i(-4 if i % 2 == 0 else 4, -4 if i < 2 else 4))
	b.chest(_polar(hub, deg_to_rad(-90.0 + spin * 0.5), R_OUT_OUT + 1.0))
	b.chest(_polar(hub, deg_to_rad(90.0 + spin * 0.5), R_OUT_OUT + 1.0))
	b.chest(_polar(hub, deg_to_rad(42.0), 49.0))
	b.chest(_polar(hub, deg_to_rad(-42.0), 49.0))

	_packs(b, hub, cogs, spin, cave_cog_idx)

	b.seal(arrival)

	# ~20-24 válvulas de vapor proporcionales en los anillos anchos (nunca tapan un radio)
	for i: int in range(12):
		var ang: float = TAU * (float(i) + 0.35) / 12.0 + deg_to_rad(spin * 0.4)
		for dr: float in [0.0, -2.0, 2.0]:
			if b.safe_hazard(_polar(hub, ang, 29.5 + dr), "steam", 14.5):
				break
	for i: int in range(16):
		var ang: float = TAU * (float(i) + 0.45) / 16.0 + deg_to_rad(spin * 0.6)
		for dr: float in [0.0, -2.5, 2.5]:
			if b.safe_hazard(_polar(hub, ang, 49.0 + dr), "steam", 14.5):
				break
	return b.z


static func _polar(hub: Vector2i, ang: float, r: float) -> Vector2i:
	return hub + Vector2i((Vector2.from_angle(ang) * r).round())


static func _teeth(b: ZoneBuilder, c: Vector2i, r0: float, r1: float, count: int, val: int) -> void:
	var n: int = ceili(r1)
	for dy: int in range(-n, n + 1):
		for dx: int in range(-n, n + 1):
			var v: Vector2 = Vector2(dx, dy)
			var d: float = v.length()
			if d >= r0 and d <= r1 and fposmod(v.angle() / TAU * float(count) + 0.25, 1.0) < 0.5:
				b.put(c.x + dx, c.y + dy, val)


static func _spoke(b: ZoneBuilder, from: Vector2i, dir: Vector2, r0: float, r1: float, half: int = 3) -> void:
	var r: float = r0
	while r <= r1:
		b.brush(from + Vector2i((dir * r).round()), half, ZoneBuilder.PATH)
		r += 1.5
	b.brush(from + Vector2i((dir * r1).round()), half, ZoneBuilder.PATH)


static func _rings(b: ZoneBuilder, hub: Vector2i, spin: float) -> void:
	_teeth(b, hub, R_OUT_OUT - 0.5, R_OUT_OUT + 3.5, 24, ZoneBuilder.FLOOR)
	b.ring(hub, R_CORE, R_OUT_OUT, ZoneBuilder.GAP)
	b.ring(hub, R_OUT_IN, R_OUT_OUT, ZoneBuilder.FLOOR)
	b.ring(hub, R_OUT_IN + 2.5, R_OUT_OUT - 2.5, ZoneBuilder.PATH)
	b.ring(hub, R_MID_IN, R_MID_OUT, ZoneBuilder.FLOOR)
	b.ring(hub, R_MID_IN + 2.5, R_MID_OUT - 2.5, ZoneBuilder.PATH)
	b.ring(hub, 0.0, R_CORE, ZoneBuilder.FLOOR)
	# Radios anchos (9 casillas): 5 entre exterior y medio, 3 entre medio y eje (3+ rutas distintas)
	for deg: float in [180.0 + spin * 0.4, 118.0 + spin, 242.0 + spin, 55.0 + spin * 0.6, 305.0 + spin * 0.6]:
		_spoke(b, hub, Vector2.from_angle(deg_to_rad(deg)), R_MID_OUT - 2.0, R_OUT_IN + 2.0, 4)
	for deg: float in [180.0 - spin * 0.5, 90.0 + spin * 0.7, 270.0 + spin * 0.7]:
		_spoke(b, hub, Vector2.from_angle(deg_to_rad(deg)), R_CORE - 2.0, R_MID_IN + 2.0, 4)


## Paso del eje a la salida este: ancho (7 casillas) y flanqueado por muros de hierro y hueso.
static func _east_way(b: ZoneBuilder, hub: Vector2i) -> void:
	b.rect(Rect2i(hub.x + 17, hub.y - 7, 138 - (hub.x + 17), 15), ZoneBuilder.WALL)
	b.rect(Rect2i(138, hub.y - 12, 24, 25), ZoneBuilder.FLOOR)
	b.rect(Rect2i(140, hub.y - 10, 20, 21), ZoneBuilder.PATH)
	b.corridor([Vector2i(hub.x + 14, hub.y), Vector2i(142, hub.y)], 3, ZoneBuilder.PATH, 1)


static func _core(b: ZoneBuilder, hub: Vector2i) -> void:
	b.ring(hub, 0.0, R_CORE - 2.5, ZoneBuilder.PATH, true)
	b.ring(hub, 12.4, 13.4, ZoneBuilder.ACCENT, true)
	for i: int in range(12):
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / 12.0)
		b.rail(hub + Vector2i((dir * 10.0).round()), hub + Vector2i((dir * 11.0).round()))
	for i: int in range(24):
		var ang: float = TAU * float(i) / 24.0
		for r: float in [29.5, 49.0]:
			var t: Vector2i = _polar(hub, ang, r)
			if b.z.get_tile(t.x, t.y) == ZoneBuilder.PATH:
				b.tint(t.x, t.y, ZoneBuilder.ACCENT)


static func _props(b: ZoneBuilder, hub: Vector2i, cogs: Array[Vector2i], wp: Vector2i) -> void:
	b.prop(hub, "decal_cog")
	b.prop_ring(hub, 15.0, 12, "prop_skull_lantern", PI / 12.0)
	b.corners(wp, 3, 3, "prop_skull_lantern")
	for i: int in range(12):
		var ang: float = TAU * (float(i) + 0.5) / 12.0
		b.prop(_polar(hub, ang, R_MID_IN + 1.4), "prop_piston" if i % 2 == 0 else "prop_skull_lantern")
		b.prop(_polar(hub, ang + PI / 12.0, R_MID_OUT - 1.2), "prop_bone_gear" if i % 3 == 0 else "prop_spine")
	for i: int in range(24):
		var ang: float = TAU * float(i) / 24.0
		if absf(sin(ang)) < 0.22:
			continue
		b.prop(_polar(hub, ang, R_OUT_OUT + 1.8), ["prop_bone_gear", "prop_piston", "prop_ribcage", "prop_piston"][i % 4])
		b.prop(_polar(hub, ang + PI / 24.0, R_OUT_IN + 1.4), "prop_skull_lantern" if i % 2 == 0 else "prop_spine")
	for g: Vector2i in cogs:
		b.prop(g, "decal_cog")
		b.prop_ring(g, 10.2, 8, "prop_bone_gear" if g.y < hub.y else "prop_ribcage", PI / 8.0)
	for x: int in [14, 152]:
		b.corners(Vector2i(x, hub.y), 8, 10, "prop_bone_gear")
		b.corners(Vector2i(x, hub.y), 4, 10, "prop_piston")


static func _packs(b: ZoneBuilder, hub: Vector2i, cogs: Array[Vector2i], spin: float, cave_cog_idx: int) -> void:
	# 32 packs (9 de campeón): densidad creciente hacia el anillo medio y los engranajes orientales
	# 12 packs en el anillo exterior (2 de campeón)
	for deg: float in [158.0, 132.0, 104.0, 74.0, 44.0, 22.0]:
		for s: int in [-1, 1]:
			var champ: bool = deg == 104.0
			var pool: Array[String] = POOL if deg >= 100.0 else DEEP
			b.safe_wild_pack(_polar(hub, float(s) * deg_to_rad(deg + spin * 0.25), 49.0), pool, champ, 14.5)
	# 12 packs en el anillo medio (3 de campeón)
	for deg: float in [168.0, 138.0, 108.0, 76.0, 46.0, 22.0]:
		for s: int in [-1, 1]:
			var champ: bool = (deg == 76.0) or (deg == 138.0 and s < 0)
			b.safe_wild_pack(_polar(hub, float(s) * deg_to_rad(deg - spin * 0.2), 29.5), DEEP, champ, 14.5)
	# 4 packs de campeón en los engranajes satélite (uno custodia la boca de caverna)
	for i: int in range(4):
		var off: Vector2i = Vector2i(-4 if i == cave_cog_idx else 0, 4 if cogs[i].y < hub.y else -4)
		b.safe_wild_pack(cogs[i] + off, DEEP, true, 14.5)
	# 4 packs adicionales en enlaces oeste y zonas de transición
	for pt: Vector2i in [
		Vector2i(cogs[0].x, hub.y - 28),
		Vector2i(cogs[2].x, hub.y + 28),
		_polar(hub, deg_to_rad(146.0), 40.0),
		_polar(hub, deg_to_rad(-146.0), 40.0),
	]:
		b.safe_wild_pack(pt, POOL, false, 14.5)
