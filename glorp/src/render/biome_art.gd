class_name BiomeArt
extends RefCounted
## Props animados de Ciénaga Voltaica, Osario Mecánico, Cumbre de los Refrigeradores, Vías Anegadas,
## cavernas y bocas/escaleras subterráneas. PixelArtFactory delega aquí los ids de FRAMES.

const FRAMES: Dictionary = {
	"prop_reeds": 4, "prop_volt_bulb": 6, "prop_mangrove": 4, "prop_rod": 6, "prop_lily": 4, "prop_dynamo": 6,
	"prop_bone_gear": 6, "prop_ribcage": 6, "prop_piston": 6, "prop_skull_lantern": 4, "prop_spine": 6, "decal_cog": 8,
	"hazard_volt": 5, "hazard_steam": 5,
	# Cumbre de los Refrigeradores (ashfrost_pass)
	"prop_frost_brazier": 6, "prop_ice_ember": 6, "prop_frozen_chimney": 6, "prop_frost_girder": 4,
	"prop_ash_cairn": 4, "prop_basalt_shard": 4, "decal_ash_drift": 1,
	"prop_fridge": 6, "prop_fridge_sunk": 6, "prop_fridge_heap": 6, "prop_fridge_container": 6,
	# Gran Fábrica Fundida (ashen_foundry_cave)
	"prop_giant_bolt": 6, "prop_giant_nut": 6, "prop_giant_gear": 6, "prop_crucible": 6, "prop_girders": 1, "decal_factory_plate": 1,
	"lore_dump": 6, # ficha del Vertedero
	# Vías Anegadas (drowned_rails)
	"prop_rail_cart": 4, "prop_dead_signal": 6, "prop_twisted_rail": 4, "prop_rail_buffer": 1,
	"prop_sunken_gear": 6, "prop_bone_pile": 4, "decal_rail_ties": 1,
	# Cavernas (props + bocas + escaleras)
	"prop_stalagmite": 1, "prop_cave_shroom": 6, "prop_cave_crystal": 6,
	"prop_cave_roots": 4, "prop_cave_bones": 1, "prop_cave_torch": 6,
	"cave_mouth_overworld": 4, "cave_mouth_ashen_foundry": 4, "cave_mouth_crystal_glacier": 4,
	"cave_mouth_volt_marsh": 4, "cave_mouth_bone_clockwork": 4, "cave_mouth_dungeon_boss": 4,
	"cave_mouth_glass_dunes": 4, "cave_mouth_amber_hive": 4, "cave_mouth_endless_archive": 4,
	"cave_exit": 4, "cave_down": 4,
}
const FPS: Dictionary = {
	"prop_reeds": 3.0, "prop_volt_bulb": 5.0, "prop_mangrove": 2.5, "prop_rod": 8.0, "prop_lily": 2.0, "prop_dynamo": 8.0,
	"prop_bone_gear": 6.0, "prop_ribcage": 4.0, "prop_piston": 7.0, "prop_skull_lantern": 6.0, "prop_spine": 6.0, "decal_cog": 5.0,
	"prop_frost_brazier": 6.0, "prop_ice_ember": 5.0, "prop_frozen_chimney": 4.5, "prop_frost_girder": 3.0,
	"prop_ash_cairn": 3.5, "prop_basalt_shard": 3.0,
	"prop_fridge": 3.0, "prop_fridge_sunk": 2.5, "prop_fridge_heap": 3.0, "prop_fridge_container": 3.0,
	"prop_giant_bolt": 4.0, "prop_giant_nut": 4.0, "prop_giant_gear": 4.0, "prop_crucible": 5.0,
	"prop_rail_cart": 3.0, "prop_dead_signal": 5.5, "prop_twisted_rail": 2.5,
	"prop_sunken_gear": 4.0, "prop_bone_pile": 2.5,
	"prop_cave_shroom": 3.5, "prop_cave_crystal": 4.0, "prop_cave_roots": 2.5, "prop_cave_torch": 7.5,
	"cave_mouth_overworld": 3.0, "cave_mouth_ashen_foundry": 4.0, "cave_mouth_crystal_glacier": 3.5,
	"cave_mouth_volt_marsh": 5.0, "cave_mouth_bone_clockwork": 3.5, "cave_mouth_dungeon_boss": 4.0,
	"cave_mouth_glass_dunes": 4.0, "cave_mouth_amber_hive": 3.0, "cave_mouth_endless_archive": 3.0,
	"cave_exit": 3.5, "cave_down": 4.0,
}

const VOLT: Color = Color("#c8f046")
const VOLT_L: Color = Color("#f6ffd0")
const VOLT_D: Color = Color("#6f8f2a")
const GLOW: Color = Color("#ffb347")
const GLOW_L: Color = Color("#fff0b8")
const GLOW_D: Color = Color("#a4561c")
const FROST: Color = Color("#86b6d4")
const FROST_L: Color = Color("#dff6ff")
const EMBER: Color = Color("#ff7d38")
const EMBER_L: Color = Color("#ffe699")
const RAIL_SIG: Color = Color("#6fc2a8")
const RAIL_SIG_L: Color = Color("#e0fff4")


static func has_sprite(sprite_id: String) -> bool:
	return FRAMES.has(sprite_id) or FarProps.FRAMES.has(sprite_id) or CasinoRoomArt.has_sprite(sprite_id)


static func fps_of(sprite_id: String, other: float) -> float:
	return float(FPS.get(sprite_id, FarProps.FPS.get(sprite_id, CasinoRoomArt.FPS.get(sprite_id, other))))


static func build_animation(sprite_id: String) -> Array[Image]:
	var out: Array[Image] = []
	if CasinoRoomArt.has_sprite(sprite_id):
		for i: int in range(int(CasinoRoomArt.FRAMES[sprite_id])):
			out.append(CasinoRoomArt.draw(sprite_id, i))
		return out
	var far: bool = FarProps.FRAMES.has(sprite_id)
	for i: int in range(int(FarProps.FRAMES[sprite_id] if far else FRAMES[sprite_id])):
		out.append(FarProps.draw(sprite_id, i) if far else _draw(sprite_id, i))
	return out


## Cuántos dibujos distintos tiene el prop (1 = solo el base). Los módulos biome_art_*.gd los dibujan.
static func variant_count(sprite_id: String) -> int:
	return maxi(1, _variant_module_count(sprite_id))


## Fotogramas de la variante `v` (0 = base). Mismo número de fotogramas que el base.
static func build_variant(sprite_id: String, v: int) -> Array[Image]:
	var n: int = variant_count(sprite_id)
	if n <= 1 or v <= 0:
		return build_animation(sprite_id)
	var out: Array[Image] = []
	var count: int = int(FarProps.FRAMES[sprite_id] if FarProps.FRAMES.has(sprite_id) else FRAMES[sprite_id])
	for i: int in range(count):
		out.append(_variant_draw(sprite_id, mini(v, n - 1), i))
	return out


static func _variant_module_count(id: String) -> int:
	return 0


static func _variant_draw(id: String, v: int, f: int) -> Image:
	return _draw(id, f)


static func _draw(id: String, f: int) -> Image:
	match id:
		"prop_reeds": return _reeds(f)
		"prop_volt_bulb": return _bulb(f)
		"prop_mangrove": return _mangrove(f)
		"prop_rod": return _rod(f)
		"prop_lily": return _lily(f)
		"prop_dynamo": return _dynamo(f)
		"prop_bone_gear": return _bone_gear(f)
		"prop_ribcage": return _ribcage(f)
		"prop_piston": return _piston(f)
		"prop_skull_lantern": return _skull_lantern(f)
		"prop_spine": return _spine(f)
		"hazard_volt": return _hazard_volt(f)
		"hazard_steam": return _hazard_steam(f)
		"prop_frost_brazier": return _frost_brazier(f)
		"prop_ice_ember": return _ice_ember(f)
		"prop_frozen_chimney": return _frozen_chimney(f)
		"prop_frost_girder": return _frost_girder(f)
		"prop_ash_cairn": return _ash_cairn(f)
		"prop_basalt_shard": return _basalt_shard(f)
		"decal_ash_drift": return _decal_ash_drift()
		"prop_rail_cart": return _rail_cart(f)
		"prop_dead_signal": return _dead_signal(f)
		"prop_twisted_rail": return _twisted_rail(f)
		"prop_rail_buffer": return _rail_buffer()
		"prop_sunken_gear": return _sunken_gear(f)
		"prop_bone_pile": return _bone_pile(f)
		"decal_rail_ties": return _decal_rail_ties()
		"prop_stalagmite": return _stalagmite()
		"prop_cave_shroom": return _cave_shroom(f)
		"prop_cave_crystal": return _cave_crystal(f)
		"prop_cave_roots": return _cave_roots(f)
		"prop_cave_bones": return _cave_bones()
		"prop_cave_torch": return _cave_torch(f)
		"cave_mouth_overworld": return _cave_mouth("overworld", f)
		"cave_mouth_ashen_foundry": return _cave_mouth("ashen_foundry", f)
		"cave_mouth_crystal_glacier": return _cave_mouth("crystal_glacier", f)
		"cave_mouth_volt_marsh": return _cave_mouth("volt_marsh", f)
		"cave_mouth_bone_clockwork": return _cave_mouth("bone_clockwork", f)
		"cave_mouth_dungeon_boss": return _cave_mouth("dungeon_boss", f)
		"cave_mouth_glass_dunes": return _cave_mouth("glass_dunes", f)
		"cave_mouth_amber_hive": return _cave_mouth("amber_hive", f)
		"cave_mouth_endless_archive": return _cave_mouth("endless_archive", f)
		"cave_exit": return _cave_exit(f)
		"cave_down": return _cave_down(f)
		"prop_fridge", "prop_fridge_sunk", "prop_fridge_heap", "prop_fridge_container", "prop_giant_bolt", "prop_giant_nut", "prop_giant_gear", "prop_crucible", "prop_girders", "decal_factory_plate", "lore_dump":
			return RelicProps.draw(id, f)
	return _cog_decal(f)


static func _arc(img: Image, a: Vector2, b: Vector2, seed_val: int, c: Color) -> void:
	var prev: Vector2 = a
	for i: int in range(1, 5):
		var t: float = float(i) / 4.0
		var p: Vector2 = a.lerp(b, t)
		if i < 4:
			p += Vector2(float((seed_val * 7 + i * 5) % 5 - 2), float((seed_val * 3 + i * 7) % 3 - 1))
		PixelBrush.line(img, prev, p, c)
		prev = p


# --- Ciénaga Voltaica ---------------------------------------------------------

static func _reeds(f: int) -> Image:
	var img: Image = PixelBrush.canvas(18, 24)
	var stem: Array[Color] = PixelBrush.ramp(Color("#4f7038"))
	var sway: float = [0.0, 1.0, 0.0, -1.0][f]
	var x0: Array[int] = [4, 7, 10, 13]
	var tall: Array[int] = [13, 18, 20, 12]
	for i: int in range(4):
		var base: Vector2 = Vector2(x0[i], 21)
		var top: Vector2 = Vector2(x0[i] + (i - 1.5) * 0.9 + sway * (0.6 + 0.3 * i), 22 - tall[i])
		PixelBrush.line(img, base, top, stem[1 if i % 2 == 0 else 2])
		# Espiga de cobre con la punta cargada
		PixelBrush.rect(img, roundi(top.x) - 1, roundi(top.y), 2, 5, Color("#8a5a30"))
		PixelBrush.rect(img, roundi(top.x) - 1, roundi(top.y), 1, 5, Color("#c98a4c"))
		PixelBrush.px(img, roundi(top.x), roundi(top.y) - 1, VOLT_L if (f + i) % 4 == 0 else VOLT)
	PixelBrush.line(img, Vector2(6, 21), Vector2(2, 14), stem[0])
	PixelBrush.line(img, Vector2(12, 21), Vector2(16, 15), stem[0])
	PixelBrush.blob(img, 9.0, 21.5, 7.0, 1.8, PixelBrush.ramp(Color("#3a4a30")))
	PixelBrush.outline(img)
	return img


static func _bulb(f: int) -> Image:
	var img: Image = PixelBrush.canvas(22, 22)
	var pulse: float = 0.5 - 0.5 * cos(TAU * float(f) / 6.0)
	for s: int in [-1, 1]:
		PixelBrush.blob(img, 11.0 + s * 6.0, 18.0, 4.2, 2.0, PixelBrush.ramp(Color("#3f6a3c")))
		PixelBrush.line(img, Vector2(11, 18), Vector2(11 + s * 8, 15), Color("#2d4c30"))
	PixelBrush.rect(img, 9, 14, 4, 5, Color("#4a3b2c"))
	PixelBrush.blob(img, 11.0, 10.0, 6.0 + pulse * 0.8, 6.2 + pulse * 0.6, PixelBrush.ramp(Color("#7a9a2e").lerp(VOLT, pulse * 0.7)), pulse * 0.2)
	# Costillas del bulbo y núcleo
	for s: int in [-1, 1]:
		PixelBrush.line(img, Vector2(11 + s * 3, 5), Vector2(11 + s * 4, 10), VOLT_D)
		PixelBrush.line(img, Vector2(11 + s * 4, 10), Vector2(11 + s * 2, 15), VOLT_D)
	PixelBrush.disc(img, 11.0, 10.0, 1.6 + pulse, 2.6 + pulse, VOLT_L)
	PixelBrush.outline(img)
	if f == 3 or f == 4:
		_arc(img, Vector2(5, 6), Vector2(1, 1), f, VOLT)
		_arc(img, Vector2(17, 6), Vector2(20, 2), f + 2, VOLT)
	return img


static func _mangrove(f: int) -> Image:
	var img: Image = PixelBrush.canvas(46, 48)
	var bark: Array[Color] = PixelBrush.ramp(Color("#5a4632"))
	var leaf: Array[Color] = PixelBrush.ramp(Color("#2f5a42"))
	var leaf2: Array[Color] = PixelBrush.ramp(Color("#4a7a3c"))
	# Raíces zancudas
	for r: Vector2 in [Vector2(9, 45), Vector2(15, 46), Vector2(31, 46), Vector2(37, 44), Vector2(23, 46)]:
		PixelBrush.line(img, Vector2(23, 32), Vector2((r.x + 23.0) * 0.5 + signf(r.x - 23.0) * 3.0, 37), bark[0 if r.x > 23.0 else 1], 2)
		PixelBrush.line(img, Vector2((r.x + 23.0) * 0.5 + signf(r.x - 23.0) * 3.0, 37), r, bark[0 if r.x > 23.0 else 1], 2)
	PixelBrush.line(img, Vector2(23, 34), Vector2(22, 20), bark[1], 5)
	PixelBrush.line(img, Vector2(21, 33), Vector2(20, 20), bark[2], 1)
	PixelBrush.line(img, Vector2(22, 24), Vector2(12, 15), bark[1], 3)
	PixelBrush.line(img, Vector2(23, 23), Vector2(34, 14), bark[0], 3)
	PixelBrush.blob(img, 23.0, 9.0, 13.0, 7.5, leaf)
	PixelBrush.blob(img, 11.0, 14.0, 8.5, 5.5, leaf)
	PixelBrush.blob(img, 35.0, 13.5, 8.5, 5.5, leaf)
	PixelBrush.blob(img, 20.0, 6.5, 7.0, 4.0, leaf2)
	PixelBrush.blob(img, 9.0, 12.0, 4.5, 2.8, leaf2)
	# Musgo colgante
	var sw: int = [0, 1, 0, -1][f]
	for i: int in range(6):
		var x: int = 5 + i * 7
		var len_px: int = 5 + (i * 3) % 6
		PixelBrush.line(img, Vector2(x, 17), Vector2(x + sw, 17 + len_px), leaf2[1 if i % 2 == 0 else 0])
		if (i + f) % 3 == 0:
			PixelBrush.px(img, x + sw, 18 + len_px, VOLT)
	for p: Vector2i in [Vector2i(19, 27), Vector2i(25, 30), Vector2i(20, 32)]:
		PixelBrush.rect(img, p.x, p.y, 3, 1, VOLT if (p.y + f) % 4 != 0 else VOLT_L)
	PixelBrush.outline(img)
	return img


static func _rod(f: int) -> Image:
	var img: Image = PixelBrush.canvas(20, 40)
	var iron: Array[Color] = PixelBrush.ramp(Color("#53606c"))
	var brass: Array[Color] = PixelBrush.ramp(Color("#c2923a"))
	PixelBrush.rect(img, 5, 34, 10, 4, iron[0])
	PixelBrush.rect(img, 5, 34, 10, 1, iron[2])
	PixelBrush.rect(img, 7, 30, 6, 4, Color("#6a5236"))
	PixelBrush.rect(img, 9, 8, 2, 23, iron[1])
	PixelBrush.rect(img, 9, 8, 1, 23, iron[2])
	# Bobina cuyo pulso baja hacia el suelo
	for i: int in range(5):
		var y: int = 14 + i * 3
		var lit: bool = i == f or i == f - 1
		PixelBrush.rect(img, 7, y, 6, 2, VOLT if lit else brass[1])
		PixelBrush.rect(img, 7, y, 6, 1, VOLT_L if lit else brass[2])
	PixelBrush.line(img, Vector2(10, 9), Vector2(5, 5), iron[1])
	PixelBrush.line(img, Vector2(10, 9), Vector2(14, 5), iron[1])
	PixelBrush.blob(img, 10.0, 5.0, 2.6, 2.6, brass, 0.2)
	PixelBrush.outline(img)
	if f < 3:
		_arc(img, Vector2(5, 4), Vector2(9, 1), f, VOLT_L)
		_arc(img, Vector2(14, 4), Vector2(18, 9), f + 1, VOLT)
	elif f == 4:
		_arc(img, Vector2(4, 5), Vector2(1, 11), f, VOLT)
	return img


static func _lily(f: int) -> Image:
	var img: Image = PixelBrush.canvas(24, 14)
	var pad: Array[Color] = PixelBrush.ramp(Color("#3d6b45"))
	var bob: int = 1 if f == 2 else 0
	PixelBrush.disc(img, 9.0, 9.0 + bob, 8.0, 3.6, Color("#1d5560"))
	PixelBrush.blob(img, 9.0, 8.0 + bob, 7.0, 3.0, pad, 0.15)
	PixelBrush.line(img, Vector2(9, 8 + bob), Vector2(15, 6 + bob), pad[0])
	PixelBrush.blob(img, 18.5, 10.0 + bob, 3.6, 1.8, pad)
	PixelBrush.blob(img, 7.0, 6.0 + bob, 2.4, 2.4, PixelBrush.ramp(Color("#a8c84a")), 0.3)
	PixelBrush.px(img, 7, 4 + bob, VOLT_L if f % 2 == 0 else VOLT)
	return img


static func _dynamo(f: int) -> Image:
	# Dinamo hundida: rotor que gira dentro de una carcasa de cobre patinado
	var img: Image = PixelBrush.canvas(44, 38)
	var shell: Array[Color] = PixelBrush.ramp(Color("#4a7a70"))
	var copper: Array[Color] = PixelBrush.ramp(Color("#b8743a"))
	PixelBrush.rect(img, 6, 28, 32, 7, Color("#33271f"))
	PixelBrush.rect(img, 6, 28, 32, 1, Color("#8c7048"))
	PixelBrush.blob(img, 22.0, 19.0, 17.0, 14.0, shell)
	PixelBrush.disc(img, 22.0, 19.0, 11.5, 10.0, Color("#10201f"))
	for i: int in range(6):
		var ang: float = TAU * (float(i) + float(f) / 6.0) / 6.0
		var tip: Vector2 = Vector2(22, 19) + Vector2(cos(ang) * 10.0, sin(ang) * 8.6)
		PixelBrush.line(img, Vector2(22, 19), tip, copper[2 if sin(ang) < 0.0 else 1], 2)
	PixelBrush.blob(img, 22.0, 19.0, 4.0, 3.6, copper, 0.2)
	PixelBrush.disc(img, 22.0, 19.0, 1.8, 1.6, VOLT_L if f % 2 == 0 else VOLT)
	for i: int in range(8):
		var a2: float = TAU * float(i) / 8.0
		PixelBrush.rect(img, roundi(22.0 + cos(a2) * 14.2), roundi(19.0 + sin(a2) * 11.8), 2, 2, copper[3])
	PixelBrush.rect(img, 3, 24, 5, 9, copper[1])
	PixelBrush.rect(img, 36, 24, 5, 9, copper[0])
	PixelBrush.rect(img, 3, 24, 5, 1, copper[3])
	PixelBrush.rect(img, 36, 24, 5, 1, copper[2])
	PixelBrush.blob(img, 10.0, 34.0, 8.0, 2.4, PixelBrush.ramp(Color("#44602f")))
	PixelBrush.blob(img, 33.0, 34.5, 8.0, 2.2, PixelBrush.ramp(Color("#44602f")))
	PixelBrush.outline(img)
	if f % 3 != 2:
		_arc(img, Vector2(5, 23), Vector2(13, 8), f, VOLT)
		_arc(img, Vector2(38, 23), Vector2(31, 8), f + 3, VOLT)
	return img


# --- Osario Mecánico ----------------------------------------------------------

static func _gear_shape(img: Image, c: Vector2, r: float, teeth: int, turn: float, squash: float, body: Array[Color], rim: Array[Color], hub: Color) -> void:
	var n: int = ceili(r) + 3
	for y: int in range(-n, n + 1):
		for x: int in range(-n, n + 1):
			var v: Vector2 = Vector2(float(x), float(y) / squash)
			var d: float = v.length()
			var ang: float = v.angle() + PI + turn
			var tooth: bool = fposmod(ang * float(teeth) / TAU, 1.0) < 0.52
			var lit: float = (-float(x) - float(y) * 1.4) / maxf(1.0, r)
			var k: int = 3 if lit > 1.25 else (2 if lit > 0.3 else (1 if lit > -0.9 else 0))
			var col: Color = Color.TRANSPARENT
			if d <= r * 0.16:
				col = hub
			elif d <= r * 0.30:
				col = rim[k]
			elif d <= r * 0.68:
				# Radios de hueso
				if fposmod(ang * 5.0 / TAU, 1.0) < 0.36:
					col = body[k]
			elif d <= r * 0.86:
				col = rim[k]
			elif d <= r and tooth:
				col = rim[maxi(0, k - 1)]
			if col.a > 0.0:
				PixelBrush.px(img, roundi(c.x) + x, roundi(c.y) + y, col)


static func _bone_gear(f: int) -> Image:
	var img: Image = PixelBrush.canvas(38, 36)
	var bone: Array[Color] = PixelBrush.ramp(Color("#d0c096"))
	var brass: Array[Color] = PixelBrush.ramp(Color("#a87a30"))
	_gear_shape(img, Vector2(19, 17), 16.0, 12, TAU / 12.0 * float(f) / 6.0, 1.0, bone, brass, GLOW if f % 3 != 0 else GLOW_L)
	# Medio enterrada: el suelo la corta
	img.fill_rect(Rect2i(0, 28, 38, 8), Color.TRANSPARENT)
	PixelBrush.blob(img, 19.0, 29.5, 16.0, 3.6, PixelBrush.ramp(Color("#6b604e")))
	PixelBrush.line(img, Vector2(8, 28), Vector2(13, 30), bone[2], 2)
	PixelBrush.line(img, Vector2(25, 30), Vector2(31, 28), bone[1], 2)
	PixelBrush.outline(img)
	return img


static func _ribcage(f: int) -> Image:
	var img: Image = PixelBrush.canvas(48, 40)
	var bone: Array[Color] = PixelBrush.ramp(Color("#d0c096"))
	var pulse: float = 0.5 - 0.5 * cos(TAU * float(f) / 6.0)
	# Corazón de latón que late entre las costillas
	PixelBrush.blob(img, 24.0, 25.0, 5.5 + pulse, 6.0 + pulse, PixelBrush.ramp(Color("#a87a30")), 0.1)
	PixelBrush.disc(img, 24.0, 25.0, 2.0 + pulse * 1.5, 2.4 + pulse * 1.5, GLOW.lerp(GLOW_L, pulse))
	for i: int in range(4):
		var y: float = 9.0 + i * 6.5
		var reach: float = 15.0 + sin(float(i) * 0.9) * 5.0
		for s: int in [-1, 1]:
			var c1: Color = bone[2] if s < 0 else bone[1]
			var elbow: Vector2 = Vector2(24.0 + s * reach, y + 5.0)
			PixelBrush.line(img, Vector2(24 + s * 2, y - 2.0), elbow, c1, 2)
			PixelBrush.line(img, elbow, Vector2(24.0 + s * (reach - 5.0), y + 11.0 - i), bone[1] if s < 0 else bone[0], 2)
	# Espinazo con anillos de latón
	for i: int in range(7):
		PixelBrush.rect(img, 22, 4 + i * 4, 4, 3, bone[2])
		PixelBrush.rect(img, 22, 6 + i * 4, 4, 1, bone[0])
	PixelBrush.rect(img, 21, 3, 6, 2, Color("#e0b352"))
	PixelBrush.rect(img, 21, 17, 6, 1, Color("#e0b352"))
	PixelBrush.outline(img)
	return img


static func _piston(f: int) -> Image:
	var img: Image = PixelBrush.canvas(20, 38)
	var brass: Array[Color] = PixelBrush.ramp(Color("#a87a30"))
	var bone: Array[Color] = PixelBrush.ramp(Color("#d0c096"))
	var lift: int = [0, 3, 7, 9, 6, 2][f]
	var top: int = 14 - lift
	# Vástago de hueso con cabeza de fémur
	PixelBrush.rect(img, 8, top + 3, 4, 20, bone[1])
	PixelBrush.rect(img, 8, top + 3, 1, 20, bone[3])
	PixelBrush.blob(img, 7.0, top + 2.0, 3.4, 3.0, bone)
	PixelBrush.blob(img, 13.0, top + 2.0, 3.4, 3.0, bone)
	# Camisa de latón
	PixelBrush.rect(img, 4, 21, 12, 14, brass[1])
	PixelBrush.rect(img, 4, 21, 2, 14, brass[2])
	PixelBrush.rect(img, 13, 21, 3, 14, brass[0])
	for y: int in [21, 27, 33]:
		PixelBrush.rect(img, 3, y, 14, 2, brass[2])
		PixelBrush.rect(img, 3, y + 1, 14, 1, brass[0])
	PixelBrush.rect(img, 8, 24, 4, 2, GLOW_L if lift > 5 else GLOW_D)
	PixelBrush.outline(img)
	if f == 4 or f == 5:
		var puff: Color = Color(0.92, 0.88, 0.78, 0.55)
		PixelBrush.disc(img, 2.5, 24.0 - f, 1.8, 1.4, puff)
		PixelBrush.disc(img, 17.5, 23.0 - f, 1.8, 1.4, puff)
	return img


static func _skull_lantern(f: int) -> Image:
	var img: Image = PixelBrush.canvas(18, 34)
	var brass: Array[Color] = PixelBrush.ramp(Color("#a87a30"))
	var bone: Array[Color] = PixelBrush.ramp(Color("#d8caa4"))
	var hot: Color = [GLOW, GLOW_L, GLOW, Color("#ff9a3c")][f]
	PixelBrush.rect(img, 5, 29, 8, 3, brass[0])
	PixelBrush.rect(img, 5, 29, 8, 1, brass[2])
	PixelBrush.rect(img, 8, 15, 2, 15, brass[1])
	PixelBrush.rect(img, 7, 21, 4, 2, brass[2])
	PixelBrush.blob(img, 9.0, 8.5, 6.2, 5.8, bone)
	PixelBrush.rect(img, 6, 12, 6, 4, bone[1])
	for x: int in [6, 8, 10]:
		PixelBrush.rect(img, x, 14, 1, 2, bone[0])
	for x: int in [5, 10]:
		PixelBrush.rect(img, x, 8, 3, 3, Color("#2a1a10"))
		PixelBrush.rect(img, x + 1, 8, 2, 2, hot)
	PixelBrush.px(img, 9, 12, Color("#2a1a10"))
	# Llama que asoma por la coronilla
	PixelBrush.rect(img, 7, 3, 4, 1, brass[2])
	PixelBrush.outline(img)
	var tip: int = [0, -1, 1, 0][f]
	PixelBrush.rect(img, 8, 1, 2, 2, hot)
	PixelBrush.px(img, 8 + tip, 0, GLOW)
	return img


static func _spine(f: int) -> Image:
	var img: Image = PixelBrush.canvas(20, 42)
	var bone: Array[Color] = PixelBrush.ramp(Color("#d0c096"))
	var brass: Array[Color] = PixelBrush.ramp(Color("#a87a30"))
	PixelBrush.rect(img, 3, 36, 14, 4, brass[0])
	PixelBrush.rect(img, 4, 35, 12, 2, brass[2])
	for i: int in range(6):
		var y: int = 5 + i * 5
		var bend: int = roundi(sin(float(i) * 0.8) * 1.4)
		var lit: bool = (5 - i) == f
		PixelBrush.rect(img, 7 + bend, y, 6, 4, bone[1])
		PixelBrush.rect(img, 7 + bend, y, 6, 1, bone[3])
		PixelBrush.rect(img, 11 + bend, y + 1, 2, 3, bone[0])
		PixelBrush.rect(img, 4 + bend, y + 1, 3, 2, bone[2])
		PixelBrush.rect(img, 13 + bend, y + 1, 3, 2, bone[0])
		PixelBrush.rect(img, 8 + bend, y + 4, 4, 1, GLOW_L if lit else brass[1])
	PixelBrush.blob(img, 9.5, 3.5, 3.0, 2.4, brass, 0.2)
	PixelBrush.outline(img)
	return img


static func _cog_decal(f: int) -> Image:
	var img: Image = PixelBrush.canvas(80, 64)
	_gear_shape(
		img, Vector2(40, 32), 36.0, 16, TAU / 16.0 * float(f) / 8.0, 0.78,
		[Color("#6e6350"), Color("#8f8166"), Color("#a3957a"), Color("#b8aa8c")],
		[Color("#3f2d18"), Color("#5e4420"), Color("#7a5a28"), Color("#94702f")],
		GLOW
	)
	return img


# --- Peligros: fotograma 0 reposo, 1-2 aviso, 3-4 descarga ---------------------

static func _hazard_volt(f: int) -> Image:
	var img: Image = PixelBrush.canvas(40, 32)
	PixelBrush.disc(img, 20.0, 18.0, 16.0, 10.0, Color("#241d1a"))
	PixelBrush.disc(img, 20.0, 18.0, 15.0, 9.0, [Color("#123845"), Color("#2c5a3c"), Color("#4a7a30"), Color("#7f9f34"), Color("#a8cc3c")][f])
	PixelBrush.disc(img, 17.0, 16.0, 7.0, 3.0, [Color("#2a6f7a"), Color("#5f8a34"), VOLT_D, VOLT, VOLT][f])
	if f == 0:
		PixelBrush.rect(img, 24, 20, 4, 1, VOLT)
		PixelBrush.rect(img, 12, 21, 3, 1, VOLT_D)
		return img
	if f <= 2:
		for i: int in range(20):
			if (i + f) % 2 == 0:
				var a: Vector2 = Vector2.from_angle(TAU * float(i) / 20.0)
				PixelBrush.rect(img, roundi(20.0 + a.x * 15.0) - 1, roundi(18.0 + a.y * 9.0), 3, 2, VOLT_L if f == 2 else VOLT)
		_arc(img, Vector2(13, 18), Vector2(27, 19), f, VOLT_L)
		return img
	for i: int in range(5):
		var a: Vector2 = Vector2.from_angle(TAU * (float(i) + 0.5 * float(f - 3)) / 5.0)
		_arc(img, Vector2(20, 18), Vector2(20.0 + a.x * 15.0, 18.0 + a.y * 9.0 - 3.0), i + f, VOLT_L if i % 2 == 0 else VOLT)
	_arc(img, Vector2(20, 18), Vector2(16 + (f - 3) * 7, 2), f, VOLT_L)
	PixelBrush.disc(img, 20.0, 18.0, 3.0, 2.0, VOLT_L)
	return img


static func _hazard_steam(f: int) -> Image:
	var img: Image = PixelBrush.canvas(40, 40)
	var rim: Color = Color("#b98f3e") if f == 0 else (GLOW if f == 1 or f == 3 else GLOW_L)
	PixelBrush.disc(img, 20.0, 26.0, 13.0, 8.5, Color("#3a2a18"))
	PixelBrush.disc(img, 20.0, 25.5, 12.0, 7.5, rim)
	PixelBrush.disc(img, 20.0, 25.5, 10.0, 6.0, Color("#1a130d") if f < 3 else Color("#7a3f16"))
	for x: int in [14, 17, 20, 23, 26]:
		PixelBrush.rect(img, x, 21, 1, 9, Color("#7a5a28"))
	if f == 1 or f == 2:
		PixelBrush.disc(img, 18.0 + f, 20.0 - f * 2.0, 2.0, 1.5, Color(0.95, 0.90, 0.80, 0.55))
	elif f >= 3:
		for i: int in range(7):
			var y: float = 25.0 - float(i) * 3.4
			PixelBrush.disc(img, 20.0 + sin(float(i) * 1.7 + f * 2.0) * 3.0, y, 4.0 + float(i) * 0.9, 3.2, Color(0.97, 0.93, 0.85, 0.80 - 0.08 * float(i)))
	return img


# --- Cumbre de los Refrigeradores (ashfrost_pass) --------------------------------

static func _frost_brazier(f: int) -> Image:
	var img: Image = PixelBrush.canvas(22, 30)
	var iron: Array[Color] = PixelBrush.ramp(Color("#495260"))
	var ice: Array[Color] = PixelBrush.ramp(FROST)
	var pulse: float = 0.5 - 0.5 * cos(TAU * float(f) / 6.0)
	# Trípode de hierro con escarcha en la base
	PixelBrush.blob(img, 11.0, 26.5, 7.5, 2.2, PixelBrush.ramp(Color("#697d90")))
	PixelBrush.line(img, Vector2(6, 26), Vector2(9, 17), iron[1], 2)
	PixelBrush.line(img, Vector2(16, 26), Vector2(13, 17), iron[0], 2)
	PixelBrush.rect(img, 10, 17, 2, 9, iron[1])
	# Cuenco de hierro remachado
	PixelBrush.blob(img, 11.0, 15.0, 7.2, 4.0, iron)
	PixelBrush.rect(img, 4, 12, 14, 2, iron[2])
	PixelBrush.rect(img, 4, 13, 14, 1, iron[0])
	# Carámbanos colgando del borde del cuenco
	for ic: Vector3i in [Vector3i(5, 14, 5), Vector3i(8, 15, 3), Vector3i(14, 15, 4), Vector3i(16, 14, 6)]:
		PixelBrush.rect(img, ic.x, ic.y, 1, ic.z, ice[2] if ic.x < 11 else ice[1])
		PixelBrush.px(img, ic.x, ic.y, FROST_L)
	# Brasa viva atrapada bajo una costra de hielo
	PixelBrush.blob(img, 11.0, 10.5, 4.6 + pulse * 0.5, 3.2 + pulse * 0.4, PixelBrush.ramp(EMBER), pulse * 0.25)
	PixelBrush.disc(img, 11.0, 10.5, 2.2 + pulse * 0.6, 1.8, EMBER_L)
	# Casquete translúcido de escarcha sobre la llama
	PixelBrush.line(img, Vector2(6, 11), Vector2(9, 7), ice[2])
	PixelBrush.line(img, Vector2(15, 11), Vector2(13, 8), ice[1])
	PixelBrush.outline(img)
	# Chispas frías y cálidas alternas
	var sy: int = 4 + (f % 3)
	PixelBrush.px(img, 9 + (f % 4), sy, EMBER_L if f % 2 == 0 else FROST_L)
	PixelBrush.px(img, 13 - (f % 3), sy - 2, EMBER if f % 3 != 0 else FROST)
	return img


static func _ice_ember(f: int) -> Image:
	var img: Image = PixelBrush.canvas(24, 28)
	var rock: Array[Color] = PixelBrush.ramp(Color("#3b414f"))
	var ice: Array[Color] = PixelBrush.ramp(Color("#6ea6c9"))
	var pulse: float = 0.5 - 0.5 * cos(TAU * float(f) / 6.0)
	# Base de basalto partido
	PixelBrush.blob(img, 12.0, 22.5, 9.5, 4.0, rock)
	PixelBrush.rect(img, 5, 18, 5, 5, rock[1])
	PixelBrush.rect(img, 14, 17, 6, 6, rock[0])
	# Bloque piramidal de hielo cristalino
	for y: int in range(4, 21):
		var hw: int = clampi(1 + (y - 4) / 2, 1, 8)
		if y > 16:
			hw = 8 - (y - 16)
		for x: int in range(12 - hw, 12 + hw):
			var c: Color = ice[2] if x < 10 else (ice[1] if x < 14 else ice[0])
			if x == 12 - hw:
				c = FROST_L
			PixelBrush.px(img, x, y, c)
	# Núcleo de brasa viva atrapado dentro del hielo
	PixelBrush.disc(img, 12.0, 14.0, 3.6 + pulse * 0.6, 4.2 + pulse * 0.5, Color("#b8431c"))
	PixelBrush.disc(img, 11.8, 13.6, 2.4 + pulse * 0.5, 2.8 + pulse * 0.4, EMBER)
	PixelBrush.disc(img, 11.5, 13.0, 1.3 + pulse * 0.3, 1.6, EMBER_L)
	# Faceta especular sobre la brasa
	PixelBrush.line(img, Vector2(9, 7), Vector2(8, 15), FROST_L)
	PixelBrush.px(img, 15, 10, ice[3])
	PixelBrush.outline(img)
	if f == 2 or f == 5:
		PixelBrush.px(img, 12, 2, FROST_L)
	return img


static func _frozen_chimney(f: int) -> Image:
	var img: Image = PixelBrush.canvas(32, 46)
	var iron: Array[Color] = PixelBrush.ramp(Color("#464d5b"))
	var rust: Array[Color] = PixelBrush.ramp(Color("#6b4a3e"))
	var ice: Array[Color] = PixelBrush.ramp(FROST)
	# Base de piedra y nieve sucia
	PixelBrush.blob(img, 16.0, 41.0, 13.0, 3.8, PixelBrush.ramp(Color("#6d8094")))
	PixelBrush.rect(img, 7, 34, 18, 8, iron[0])
	PixelBrush.rect(img, 7, 34, 4, 8, iron[2])
	PixelBrush.rect(img, 8, 34, 16, 2, iron[3])
	# Tubo industrial agrietado
	PixelBrush.rect(img, 10, 14, 12, 21, iron[1])
	PixelBrush.rect(img, 10, 14, 3, 21, iron[2])
	PixelBrush.rect(img, 19, 14, 3, 21, iron[0])
	# Aros remachados
	for ry: int in [17, 25, 32]:
		PixelBrush.rect(img, 9, ry, 14, 2, rust[1])
		PixelBrush.rect(img, 9, ry, 14, 1, rust[2])
		PixelBrush.px(img, 11, ry, iron[3])
		PixelBrush.px(img, 20, ry, iron[3])
	# Brasa débil por una grieta del tubo
	PixelBrush.line(img, Vector2(15, 27), Vector2(17, 31), EMBER if f % 2 == 0 else Color("#b8451e"))
	# Boca partida arriba + collarín de carámbanos
	PixelBrush.rect(img, 8, 12, 16, 3, iron[2])
	PixelBrush.rect(img, 11, 12, 10, 2, Color("#12151f"))
	PixelBrush.rect(img, 15, 11, 5, 3, Color.TRANSPARENT)
	for ic: Vector3i in [Vector3i(9, 15, 6), Vector3i(11, 15, 4), Vector3i(21, 15, 5), Vector3i(23, 14, 7)]:
		PixelBrush.rect(img, ic.x, ic.y, 1, ic.z, ice[2] if ic.x < 16 else ice[1])
		PixelBrush.px(img, ic.x, ic.y, FROST_L)
	PixelBrush.outline(img)
	# Vapor helado y ceniza subiendo de la boca
	for i: int in range(3):
		var t: float = fposmod(float(f) / 6.0 + float(i) * 0.33, 1.0)
		var px_x: float = 15.0 + sin(t * TAU + float(i)) * 3.5 + t * 2.0
		var px_y: float = 11.0 - t * 9.5
		var a: float = (1.0 - t) * 0.72
		PixelBrush.disc(img, px_x, px_y, 2.6 - t * 1.0, 2.0 - t * 0.6, Color(0.76, 0.88, 0.96, a))
	return img


static func _frost_girder(f: int) -> Image:
	var img: Image = PixelBrush.canvas(30, 34)
	var steel: Array[Color] = PixelBrush.ramp(Color("#4c5566"))
	var ice: Array[Color] = PixelBrush.ramp(FROST)
	# Montículo de ceniza y escarcha donde está clavada
	PixelBrush.blob(img, 13.0, 29.0, 10.5, 3.6, PixelBrush.ramp(Color("#556272")))
	PixelBrush.blob(img, 10.0, 28.0, 6.0, 2.2, ice)
	# Viga en I clavada en diagonal
	PixelBrush.line(img, Vector2(9, 28), Vector2(23, 5), steel[0], 6)
	PixelBrush.line(img, Vector2(8, 27), Vector2(22, 4), steel[1], 4)
	PixelBrush.line(img, Vector2(7, 26), Vector2(21, 3), steel[2], 1)
	# Remaches a lo largo del alma
	for i: int in range(5):
		var p: Vector2 = Vector2(10, 25).lerp(Vector2(21, 7), float(i) / 4.0)
		PixelBrush.px(img, roundi(p.x), roundi(p.y), steel[3])
	# Escarcha acumulada en el canto superior y carámbanos
	PixelBrush.line(img, Vector2(14, 15), Vector2(22, 4), ice[2], 2)
	for ic: Vector3i in [Vector3i(18, 12, 5), Vector3i(21, 9, 6), Vector3i(24, 7, 4)]:
		PixelBrush.rect(img, ic.x, ic.y, 1, ic.z, ice[2] if ic.x < 22 else ice[1])
		PixelBrush.px(img, ic.x, ic.y, FROST_L)
	PixelBrush.outline(img)
	# Destello de escarcha que se mueve por la arista
	var glint: Vector2 = [Vector2(21, 4), Vector2(17, 10), Vector2(21, 14), Vector2(13, 18)][f]
	PixelBrush.px(img, int(glint.x), int(glint.y), FROST_L)
	return img


static func _ash_cairn(f: int) -> Image:
	var img: Image = PixelBrush.canvas(22, 26)
	var rock: Array[Color] = PixelBrush.ramp(Color("#474f5e"))
	var snow: Array[Color] = PixelBrush.ramp(Color("#89a4b8"))
	var glow_c: Color = [Color("#b84b20"), EMBER, EMBER_L, EMBER][f]
	PixelBrush.blob(img, 11.0, 21.0, 8.2, 3.6, rock)
	PixelBrush.blob(img, 11.0, 15.5, 6.2, 3.2, rock)
	PixelBrush.blob(img, 11.0, 10.2, 4.4, 2.8, rock)
	PixelBrush.blob(img, 11.0, 6.2, 2.8, 2.0, rock)
	# Gorros de ceniza helada en las caras superiores
	PixelBrush.rect(img, 8, 4, 5, 2, snow[2])
	PixelBrush.rect(img, 6, 13, 4, 1, snow[2])
	PixelBrush.rect(img, 13, 18, 4, 1, snow[1])
	# Fisura tibia entre las piedras
	PixelBrush.rect(img, 10, 15, 2, 2, glow_c)
	PixelBrush.px(img, 11, 20, glow_c)
	PixelBrush.outline(img)
	return img


static func _basalt_shard(f: int) -> Image:
	var img: Image = PixelBrush.canvas(20, 26)
	var rock: Array[Color] = PixelBrush.ramp(Color("#363d4c"))
	var ice: Array[Color] = PixelBrush.ramp(FROST)
	# Tres columnas hexagonales partidas
	PixelBrush.rect(img, 4, 13, 4, 11, rock[1])
	PixelBrush.rect(img, 4, 13, 1, 11, rock[2])
	PixelBrush.rect(img, 8, 5, 5, 19, rock[1])
	PixelBrush.rect(img, 8, 5, 2, 19, rock[2])
	PixelBrush.rect(img, 12, 5, 1, 19, rock[0])
	PixelBrush.rect(img, 13, 10, 4, 14, rock[0])
	PixelBrush.rect(img, 13, 10, 1, 14, rock[1])
	# Corte diagonal superior cubierto de escarcha
	PixelBrush.line(img, Vector2(8, 5), Vector2(12, 3), ice[2], 2)
	PixelBrush.line(img, Vector2(4, 13), Vector2(7, 11), ice[2], 1)
	PixelBrush.line(img, Vector2(13, 10), Vector2(16, 9), ice[1], 1)
	PixelBrush.outline(img)
	var gx: int = [9, 11, 5, 14][f]
	var gy: int = [4, 3, 12, 9][f]
	PixelBrush.px(img, gx, gy, FROST_L)
	return img


static func _decal_ash_drift() -> Image:
	var img: Image = PixelBrush.canvas(44, 28)
	PixelBrush.disc(img, 22.0, 15.0, 19.0, 10.0, Color(0.18, 0.21, 0.26, 0.65))
	PixelBrush.disc(img, 19.0, 13.0, 14.0, 7.0, Color(0.42, 0.52, 0.62, 0.72))
	PixelBrush.disc(img, 16.0, 11.5, 9.0, 4.2, Color(0.68, 0.80, 0.88, 0.78))
	PixelBrush.disc(img, 29.0, 17.0, 8.0, 4.5, Color(0.32, 0.38, 0.46, 0.72))
	# Carbones y una chispa fría semienterrada
	for pt: Vector2i in [Vector2i(13, 14), Vector2i(24, 12), Vector2i(31, 16), Vector2i(18, 19)]:
		PixelBrush.rect(img, pt.x, pt.y, 2, 2, Color("#1a1d26"))
	PixelBrush.px(img, 24, 12, EMBER)
	PixelBrush.px(img, 14, 14, FROST_L)
	return img


# --- Vías Anegadas (drowned_rails) --------------------------------------------

static func _rail_cart(f: int) -> Image:
	var img: Image = PixelBrush.canvas(42, 32)
	var hull: Array[Color] = PixelBrush.ramp(Color("#6b4c39"))
	var steel: Array[Color] = PixelBrush.ramp(Color("#5b656e"))
	var bone: Array[Color] = PixelBrush.ramp(Color("#d4c59e"))
	# Charco fangoso bajo el vagón volcado
	PixelBrush.disc(img, 21.0, 27.0, 18.0, 3.6, Color("#153036"))
	PixelBrush.disc(img, 19.0, 26.5, 13.0, 2.2, Color("#244c52"))
	# Caja del vagón tumbada de costado
	PixelBrush.rect(img, 6, 12, 26, 14, hull[1])
	PixelBrush.rect(img, 6, 12, 26, 3, hull[2])
	PixelBrush.rect(img, 6, 22, 26, 4, hull[0])
	# Costillas metálicas de refuerzo
	for rx: int in [8, 16, 24, 30]:
		PixelBrush.rect(img, rx, 12, 2, 14, steel[1])
		PixelBrush.px(img, rx, 13, steel[3])
	# Boca abierta a la derecha con huesos y engranajes derramados
	PixelBrush.rect(img, 30, 14, 5, 10, Color("#14171c"))
	PixelBrush.line(img, Vector2(31, 21), Vector2(37, 25), bone[2], 2)
	PixelBrush.blob(img, 35.0, 23.0, 2.6, 2.4, bone)
	PixelBrush.disc(img, 34.0, 18.0, 2.6, 2.6, Color("#8f6234"))
	PixelBrush.px(img, 34, 18, Color("#14171c"))
	# Ruedas mirando hacia arriba en el lateral volcado
	for wx: float in [13.0, 25.0]:
		PixelBrush.blob(img, wx, 9.5, 4.6, 4.2, steel)
		PixelBrush.disc(img, wx, 9.5, 2.4, 2.2, Color("#181e24"))
		PixelBrush.px(img, int(wx), 9, hull[2])
	# Musgo en el casco
	PixelBrush.blob(img, 10.0, 14.0, 4.2, 2.0, PixelBrush.ramp(Color("#3b5e3c")))
	PixelBrush.outline(img)
	# Gota cayendo al charco
	var dy: int = 23 + f
	if dy <= 28:
		PixelBrush.px(img, 20, dy, Color("#78c4b8"))
	if f == 3:
		PixelBrush.rect(img, 18, 28, 5, 1, Color("#4e8a88"))
	return img


static func _dead_signal(f: int) -> Image:
	var img: Image = PixelBrush.canvas(20, 42)
	var steel: Array[Color] = PixelBrush.ramp(Color("#545e66"))
	var rust: Array[Color] = PixelBrush.ramp(Color("#7c4e32"))
	# Base de hormigón agrietado
	PixelBrush.rect(img, 5, 36, 10, 4, steel[0])
	PixelBrush.rect(img, 5, 36, 10, 1, steel[2])
	# Mástil ligeramente torcido
	PixelBrush.line(img, Vector2(10, 36), Vector2(9, 7), steel[1], 3)
	PixelBrush.line(img, Vector2(9, 36), Vector2(8, 7), steel[2], 1)
	# Escalera de mantenimiento
	for y: int in range(14, 35, 4):
		PixelBrush.rect(img, 11, y, 3, 1, rust[1])
	# Brazo mecánico caído en diagonal
	PixelBrush.line(img, Vector2(10, 13), Vector2(18, 17), rust[1], 3)
	PixelBrush.line(img, Vector2(10, 12), Vector2(18, 16), rust[2], 1)
	PixelBrush.rect(img, 14, 14, 2, 3, Color("#d4c8a6"))
	# Cabeza del semáforo con visera y lente que parpadea agonizante
	PixelBrush.rect(img, 5, 4, 8, 11, steel[0])
	PixelBrush.rect(img, 5, 4, 2, 11, steel[2])
	PixelBrush.rect(img, 4, 4, 10, 2, steel[2])
	var lit: bool = f in [0, 1, 2]
	PixelBrush.disc(img, 9.0, 8.0, 2.0, 2.0, RAIL_SIG_L if f == 1 else (RAIL_SIG if lit else Color("#1b2a28")))
	PixelBrush.disc(img, 9.0, 12.5, 1.8, 1.8, Color("#e8b85a") if f in [3, 4] else Color("#362618"))
	PixelBrush.outline(img)
	if f == 1:
		PixelBrush.px(img, 4, 8, RAIL_SIG_L)
		PixelBrush.px(img, 14, 8, RAIL_SIG)
	return img


static func _twisted_rail(f: int) -> Image:
	var img: Image = PixelBrush.canvas(28, 26)
	var wood: Array[Color] = PixelBrush.ramp(Color("#54402e"))
	var steel: Array[Color] = PixelBrush.ramp(Color("#6b767e"))
	var rust: Array[Color] = PixelBrush.ramp(Color("#854f2f"))
	# Traviesas rotas en la base
	PixelBrush.rect(img, 3, 19, 22, 4, wood[1])
	PixelBrush.rect(img, 3, 19, 22, 1, wood[2])
	PixelBrush.rect(img, 6, 22, 16, 2, wood[0])
	# Dos raíles levantados y retorcidos hacia arriba
	PixelBrush.line(img, Vector2(6, 20), Vector2(10, 10), steel[1], 3)
	PixelBrush.line(img, Vector2(10, 10), Vector2(6, 3), rust[1], 2)
	PixelBrush.line(img, Vector2(5, 19), Vector2(9, 10), steel[3], 1)
	PixelBrush.line(img, Vector2(20, 20), Vector2(17, 11), steel[0], 3)
	PixelBrush.line(img, Vector2(17, 11), Vector2(23, 5), rust[2], 2)
	PixelBrush.line(img, Vector2(19, 19), Vector2(16, 11), steel[2], 1)
	# Algas húmedas colgando del raíl izquierdo
	var sw: int = [-1, 0, 1, 0][f]
	PixelBrush.line(img, Vector2(9, 10), Vector2(10 + sw, 17), Color("#3b6344"), 2)
	PixelBrush.line(img, Vector2(18, 11), Vector2(17 + sw, 16), Color("#4a784c"), 1)
	PixelBrush.outline(img)
	return img


static func _rail_buffer() -> Image:
	var img: Image = PixelBrush.canvas(34, 24)
	var wood: Array[Color] = PixelBrush.ramp(Color("#5c4530"))
	var steel: Array[Color] = PixelBrush.ramp(Color("#636e78"))
	var bone: Array[Color] = PixelBrush.ramp(Color("#d4c59e"))
	# Soportes en A de acero
	PixelBrush.line(img, Vector2(5, 21), Vector2(10, 8), steel[1], 3)
	PixelBrush.line(img, Vector2(28, 21), Vector2(23, 8), steel[0], 3)
	PixelBrush.line(img, Vector2(11, 21), Vector2(10, 8), steel[0], 2)
	PixelBrush.line(img, Vector2(22, 21), Vector2(23, 8), steel[1], 2)
	# Travesaño de madera gruesa con franjas de aviso gastadas
	PixelBrush.rect(img, 4, 8, 26, 7, wood[1])
	PixelBrush.rect(img, 4, 8, 26, 2, wood[2])
	PixelBrush.rect(img, 4, 13, 26, 2, wood[0])
	for sx: int in [7, 15, 23]:
		PixelBrush.rect(img, sx, 9, 3, 4, Color("#c99d44"))
	# Cráneo y hueso encajados al pie
	PixelBrush.blob(img, 17.0, 19.5, 3.5, 3.0, bone)
	PixelBrush.px(img, 16, 19, PixelBrush.INK)
	PixelBrush.px(img, 18, 19, PixelBrush.INK)
	PixelBrush.outline(img)
	return img


static func _sunken_gear(f: int) -> Image:
	var img: Image = PixelBrush.canvas(32, 26)
	var steel: Array[Color] = PixelBrush.ramp(Color("#5b6d70"))
	var rust: Array[Color] = PixelBrush.ramp(Color("#875332"))
	# Ondas de agua turbia alrededor
	var r_wave: float = 12.5 + float(f % 3) * 1.1
	PixelBrush.disc(img, 16.0, 17.5, r_wave, 6.2, Color("#1d444b"))
	PixelBrush.disc(img, 16.0, 17.5, r_wave - 1.5, 5.0, Color("#11282e"))
	# Rueda dentada inclinada emergiendo a medias
	_gear_shape(img, Vector2(16, 13), 11.5, 10, TAU / 10.0 * float(f) / 6.0, 0.82, steel, rust, RAIL_SIG if f % 3 == 0 else Color("#2f4a48"))
	# El agua oculta la mitad inferior
	img.fill_rect(Rect2i(0, 18, 32, 8), Color.TRANSPARENT)
	PixelBrush.disc(img, 16.0, 18.0, 13.5, 2.8, Color("#24525a"))
	PixelBrush.line(img, Vector2(6, 18), Vector2(26, 18), Color("#4f8a8c"))
	PixelBrush.outline(img)
	return img


static func _bone_pile(f: int) -> Image:
	var img: Image = PixelBrush.canvas(24, 18)
	var bone: Array[Color] = PixelBrush.ramp(Color("#cfc09a"))
	var rust: Array[Color] = PixelBrush.ramp(Color("#825030"))
	PixelBrush.disc(img, 12.0, 14.0, 10.0, 3.2, Color("#263532"))
	PixelBrush.line(img, Vector2(4, 14), Vector2(19, 10), bone[1], 2)
	PixelBrush.line(img, Vector2(6, 10), Vector2(20, 14), bone[2], 2)
	# Engranaje oxidado entre los huesos
	PixelBrush.blob(img, 16.5, 12.5, 3.8, 3.0, rust)
	PixelBrush.px(img, 16, 12, PixelBrush.INK)
	# Cráneo encima
	PixelBrush.blob(img, 10.0, 9.5, 4.2, 3.8, bone)
	PixelBrush.px(img, 8, 9, PixelBrush.INK)
	PixelBrush.px(img, 11, 9, PixelBrush.INK)
	PixelBrush.outline(img)
	if f == 2:
		PixelBrush.px(img, 8, 15, RAIL_SIG)
	return img


static func _decal_rail_ties() -> Image:
	var img: Image = PixelBrush.canvas(48, 24)
	var wood_a := Color("#4c3a2a")
	var wood_d := Color("#271d16")
	var rail := Color("#6a747c")
	var rust := Color("#7d4b2d")
	for i: int in range(5):
		var x: int = 4 + i * 9
		var tilt: int = (i % 3) - 1
		PixelBrush.rect(img, x, 4 + tilt, 4, 16, wood_a)
		PixelBrush.rect(img, x + 3, 4 + tilt, 1, 16, wood_d)
	PixelBrush.line(img, Vector2(2, 7), Vector2(45, 8), rail, 2)
	PixelBrush.line(img, Vector2(3, 16), Vector2(44, 15), rust, 2)
	PixelBrush.line(img, Vector2(14, 16), Vector2(32, 15), rail, 1)
	return img


# --- Cavernas: props subterráneos ---------------------------------------------

static func _stalagmite() -> Image:
	var img: Image = PixelBrush.canvas(20, 28)
	var rock: Array[Color] = PixelBrush.ramp(Color("#4c4952"))
	PixelBrush.blob(img, 10.0, 23.0, 7.5, 3.2, rock)
	# Cono principal estriado y un brote lateral
	for y: int in range(4, 24):
		var hw: int = maxi(1, (y - 3) / 3)
		for x: int in range(10 - hw, 10 + hw):
			var c: Color = rock[2] if x == 10 - hw else (rock[1] if x < 10 + hw - 1 else rock[0])
			PixelBrush.px(img, x, y, c)
	for y: int in range(13, 24):
		var hw2: int = maxi(1, (y - 12) / 3)
		for x: int in range(14 - hw2, 14 + hw2):
			PixelBrush.px(img, x, y, rock[1] if x < 14 else rock[0])
	PixelBrush.px(img, 9, 6, rock[3])
	PixelBrush.outline(img)
	return img


static func _cave_shroom(f: int) -> Image:
	var img: Image = PixelBrush.canvas(22, 24)
	var stem: Array[Color] = PixelBrush.ramp(Color("#c4bfa8"))
	var pulse: float = 0.5 - 0.5 * cos(TAU * float(f) / 6.0)
	var cap_col: Color = Color("#32a87a").lerp(Color("#6cf5c2"), pulse * 0.65)
	var cap: Array[Color] = PixelBrush.ramp(cap_col)
	# Tres setas de distinta altura
	PixelBrush.rect(img, 5, 14, 2, 8, stem[1])
	PixelBrush.blob(img, 6.0, 13.0, 4.0, 2.6, cap, pulse * 0.2)
	PixelBrush.rect(img, 10, 9, 3, 13, stem[1])
	PixelBrush.rect(img, 10, 9, 1, 13, stem[2])
	PixelBrush.blob(img, 11.5, 8.0, 5.8, 3.8, cap, pulse * 0.25)
	PixelBrush.rect(img, 16, 15, 2, 7, stem[0])
	PixelBrush.blob(img, 17.0, 14.5, 3.4, 2.2, cap, pulse * 0.2)
	# Motas luminosas
	PixelBrush.px(img, 9, 7, Color("#e4fff5"))
	PixelBrush.px(img, 13, 6, Color("#e4fff5"))
	PixelBrush.px(img, 6, 12, Color("#e4fff5"))
	PixelBrush.outline(img)
	PixelBrush.px(img, 11 + (f % 3) - 1, 3 - (f % 2), Color("#84ffd4"))
	return img


static func _cave_crystal(f: int) -> Image:
	var img: Image = PixelBrush.canvas(22, 28)
	var rock: Array[Color] = PixelBrush.ramp(Color("#3a404f"))
	var cry: Array[Color] = PixelBrush.ramp(Color("#4ca8e0"))
	PixelBrush.blob(img, 11.0, 23.0, 8.0, 3.0, rock)
	# Aguja central y dos laterales
	for y: int in range(3, 23):
		var hw: int = 1 if y < 7 else (2 if y < 14 else 3)
		for x: int in range(11 - hw, 11 + hw):
			PixelBrush.px(img, x, y, cry[3] if x == 11 - hw else (cry[2] if x < 11 else cry[0]))
	PixelBrush.line(img, Vector2(6, 22), Vector2(4, 10), cry[2], 3)
	PixelBrush.line(img, Vector2(5, 21), Vector2(4, 10), cry[3], 1)
	PixelBrush.line(img, Vector2(16, 22), Vector2(18, 12), cry[1], 3)
	PixelBrush.line(img, Vector2(16, 21), Vector2(17, 12), cry[2], 1)
	PixelBrush.outline(img)
	var spark: Vector2 = [Vector2(10, 4), Vector2(4, 9), Vector2(18, 11), Vector2(11, 8), Vector2(9, 13), Vector2(12, 5)][f]
	PixelBrush.px(img, int(spark.x), int(spark.y), Color.WHITE)
	return img


static func _cave_roots(f: int) -> Image:
	var img: Image = PixelBrush.canvas(26, 30)
	var bark: Array[Color] = PixelBrush.ramp(Color("#544332"))
	var sw: int = [-1, 0, 1, 0][f]
	PixelBrush.line(img, Vector2(13, 3), Vector2(11, 16), bark[1], 4)
	PixelBrush.line(img, Vector2(11, 16), Vector2(5, 27), bark[2], 3)
	PixelBrush.line(img, Vector2(13, 15), Vector2(13, 27), bark[1], 3)
	PixelBrush.line(img, Vector2(14, 14), Vector2(21, 26), bark[0], 3)
	PixelBrush.line(img, Vector2(12, 4), Vector2(10, 15), bark[2], 1)
	# Zarcillo húmedo que oscila
	PixelBrush.line(img, Vector2(16, 8), Vector2(19 + sw, 17), bark[0], 1)
	PixelBrush.px(img, 19 + sw, 18, Color("#6be09a"))
	PixelBrush.outline(img)
	return img


static func _cave_bones() -> Image:
	var img: Image = PixelBrush.canvas(24, 20)
	var bone: Array[Color] = PixelBrush.ramp(Color("#cfc09a"))
	var rock: Array[Color] = PixelBrush.ramp(Color("#474248"))
	PixelBrush.blob(img, 12.0, 15.0, 9.0, 3.2, rock)
	PixelBrush.line(img, Vector2(5, 14), Vector2(18, 12), bone[1], 2)
	PixelBrush.line(img, Vector2(8, 16), Vector2(19, 15), bone[2], 2)
	PixelBrush.blob(img, 10.0, 11.0, 4.0, 3.6, bone)
	PixelBrush.px(img, 8, 11, PixelBrush.INK)
	PixelBrush.px(img, 11, 11, PixelBrush.INK)
	PixelBrush.outline(img)
	return img


static func _cave_torch(f: int) -> Image:
	var img: Image = PixelBrush.canvas(16, 32)
	var iron: Array[Color] = PixelBrush.ramp(Color("#4c4a56"))
	var wood: Array[Color] = PixelBrush.ramp(Color("#6b4a30"))
	PixelBrush.rect(img, 4, 27, 8, 3, iron[0])
	PixelBrush.rect(img, 4, 27, 8, 1, iron[2])
	PixelBrush.rect(img, 7, 13, 2, 15, wood[1])
	PixelBrush.rect(img, 7, 13, 1, 15, wood[2])
	PixelBrush.rect(img, 5, 11, 6, 3, iron[1])
	PixelBrush.rect(img, 5, 11, 6, 1, iron[2])
	var sway: int = [0, 1, 0, -1, 1, 0][f]
	var tall: int = [6, 7, 8, 7, 6, 7][f]
	PixelBrush.blob(img, 8.0, 9.0, 3.2, 3.0, PixelBrush.ramp(EMBER))
	PixelBrush.line(img, Vector2(8, 9), Vector2(8 + sway, 10 - tall), EMBER, 2)
	PixelBrush.disc(img, 8.0, 9.0, 1.6, 2.0, EMBER_L)
	PixelBrush.outline(img)
	PixelBrush.px(img, 8 + sway, 8 - tall, EMBER_L)
	return img


# --- Bocas de caverna (una por bioma principal, ~2x2 casillas = 36x34) --------

static func _cave_mouth(biome: String, f: int) -> Image:
	var img: Image = PixelBrush.canvas(36, 34)
	var stone_col: Color = Color("#575c54")
	var trim_col: Color = Color("#4a7a4a")
	var glow_col: Color = Color("#6cd97b")
	match biome:
		"overworld":
			stone_col = Color("#545e56")
			trim_col = Color("#4a7d48")
			glow_col = Color("#6cd97b")
		"ashen_foundry":
			stone_col = Color("#4b3e3d")
			trim_col = Color("#7d4932")
			glow_col = Color("#ff7a38")
		"crystal_glacier":
			stone_col = Color("#5a7490")
			trim_col = Color("#8cd4f0")
			glow_col = Color("#a8f2ff")
		"volt_marsh":
			stone_col = Color("#485746")
			trim_col = Color("#966334")
			glow_col = Color("#c8f046")
		"bone_clockwork":
			stone_col = Color("#6d6250")
			trim_col = Color("#b4873a")
			glow_col = Color("#ffb347")
		"dungeon_boss":
			stone_col = Color("#4a3f66")
			trim_col = Color("#7a62ad")
			glow_col = Color("#b46bff")
		"glass_dunes":
			stone_col = Color("#96736a")
		"amber_hive":
			stone_col = Color("#8c5e28")
		"endless_archive":
			stone_col = Color("#5c4a4c")
	var stone: Array[Color] = PixelBrush.ramp(stone_col)
	var trim: Array[Color] = PixelBrush.ramp(trim_col)

	# Montículo rocoso que forma la boca de caverna
	PixelBrush.blob(img, 18.0, 20.0, 16.0, 12.0, stone)
	PixelBrush.blob(img, 11.0, 14.0, 8.0, 7.0, stone)
	PixelBrush.blob(img, 25.0, 14.0, 8.0, 7.0, stone)
	PixelBrush.blob(img, 18.0, 10.0, 10.0, 6.0, stone)
	# Boca negra profunda con arco marcado
	PixelBrush.disc(img, 18.0, 22.0, 10.0, 9.0, Color("#0a0810"))
	PixelBrush.rect(img, 8, 21, 20, 10, Color("#0a0810"))
	# Escalones que descienden hacia la oscuridad (lectura instantánea de "bajar")
	for step_i: int in range(4):
		var sy: int = 29 - step_i * 2
		var sw: int = 16 - step_i * 2
		var shade: Color = stone[1].darkened(0.20 + float(step_i) * 0.17)
		PixelBrush.rect(img, 18 - sw / 2, sy, sw, 2, shade)
		PixelBrush.rect(img, 18 - sw / 2, sy, sw, 1, shade.lightened(0.22))

	# Detalles propios de cada bioma en el arco (ciclo suave 0-1 vs 2-3 para que la mitad del ciclo cambie)
	var pulse: bool = f >= 2
	match biome:
		"overworld":
			# Musgo arriba, raíces colgando y dos setas luminosas a los lados
			PixelBrush.blob(img, 18.0, 7.0, 10.0, 3.0, trim)
			PixelBrush.line(img, Vector2(13, 12), Vector2(13, 17), Color("#5a4632"))
			PixelBrush.line(img, Vector2(22, 12), Vector2(23, 16), Color("#5a4632"))
			PixelBrush.rect(img, 4, 26, 2, 4, Color("#dcd2b4"))
			PixelBrush.blob(img, 5.0, 25.0, 3.2, 2.0, PixelBrush.ramp(glow_col if pulse else Color("#42b870")))
			PixelBrush.rect(img, 30, 25, 2, 5, Color("#dcd2b4"))
			PixelBrush.blob(img, 31.0, 24.0, 3.2, 2.0, PixelBrush.ramp(glow_col if not pulse else Color("#42b870")))
		"ashen_foundry":
			# Vigas de mina remachadas y brasas en el umbral
			PixelBrush.rect(img, 6, 12, 3, 19, trim[1])
			PixelBrush.rect(img, 27, 12, 3, 19, trim[0])
			PixelBrush.rect(img, 5, 10, 26, 3, trim[2])
			for rx: int in [7, 14, 21, 28]:
				PixelBrush.px(img, rx, 11, Color("#e8c882"))
			PixelBrush.disc(img, 7.5, 29.0, 2.2, 1.5, glow_col if pulse else Color("#ffd27a"))
			PixelBrush.disc(img, 28.5, 29.0, 2.2, 1.5, glow_col if not pulse else Color("#ffd27a"))
		"crystal_glacier":
			# Agujas de cristal azul enmarcando la sima
			PixelBrush.line(img, Vector2(6, 28), Vector2(3, 14), trim[2], 3)
			PixelBrush.line(img, Vector2(30, 28), Vector2(33, 13), trim[1], 3)
			PixelBrush.line(img, Vector2(18, 12), Vector2(18, 5), trim[2], 3)
			PixelBrush.px(img, 18, 5, Color.WHITE if pulse else glow_col)
			PixelBrush.px(img, 3, 14, Color.WHITE if not pulse else glow_col)
		"volt_marsh":
			# Tubería de cobre arqueada y chispas verdosas
			PixelBrush.line(img, Vector2(6, 28), Vector2(9, 13), trim[1], 3)
			PixelBrush.line(img, Vector2(9, 13), Vector2(27, 13), trim[2], 3)
			PixelBrush.line(img, Vector2(27, 13), Vector2(30, 28), trim[0], 3)
			if f < 3:
				_arc(img, Vector2(11, 14), Vector2(17, 17), f, glow_col)
			PixelBrush.px(img, 25, 15, Color("#f6ffd0") if pulse else glow_col)
		"bone_clockwork":
			# Costillas formando el arco y medio engranaje de latón encima
			var bone: Array[Color] = PixelBrush.ramp(Color("#d8caa4"))
			for i: int in range(3):
				PixelBrush.line(img, Vector2(6 + i * 2, 26 - i * 4), Vector2(13 + i * 2, 12 - i), bone[2], 2)
				PixelBrush.line(img, Vector2(30 - i * 2, 26 - i * 4), Vector2(23 - i * 2, 12 - i), bone[1], 2)
			PixelBrush.blob(img, 18.0, 9.0, 6.0, 4.0, trim)
			PixelBrush.disc(img, 18.0, 9.5, 2.0, 1.6, glow_col if pulse else Color("#fff0b8"))
		"dungeon_boss":
			# Arco ojival y runas cian/violetas
			PixelBrush.line(img, Vector2(7, 29), Vector2(18, 5), trim[2], 2)
			PixelBrush.line(img, Vector2(29, 29), Vector2(18, 5), trim[1], 2)
			PixelBrush.rect(img, 17, 7, 2, 4, Color("#42f5e6") if pulse else glow_col)
			PixelBrush.px(img, 10, 18, glow_col)
			PixelBrush.px(img, 25, 18, glow_col)
		_:
			FarProps.mouth(img, biome, f)

	PixelBrush.outline(img)
	return img


static func _cave_exit(f: int) -> Image:
	# Escalera ascendiendo hacia un haz claro desde la superficie
	var img: Image = PixelBrush.canvas(32, 34)
	var stone: Array[Color] = PixelBrush.ramp(Color("#666270"))
	var wood: Array[Color] = PixelBrush.ramp(Color("#7a5a3a"))
	var pulse: float = 0.5 - 0.5 * cos(TAU * float(f) / 4.0)
	# Haz de luz exterior cayendo desde arriba
	for y: int in range(2, 26):
		var hw: int = 5 + y / 4
		var a: float = clampf((1.0 - float(y) / 30.0) * (0.42 + 0.14 * pulse), 0.08, 0.55)
		PixelBrush.rect(img, 16 - hw, y, hw * 2, 1, Color(0.92, 0.96, 0.78, a))
	# Arco de salida en piedra
	PixelBrush.rect(img, 6, 8, 4, 23, stone[1])
	PixelBrush.rect(img, 6, 8, 1, 23, stone[2])
	PixelBrush.rect(img, 22, 8, 4, 23, stone[0])
	PixelBrush.rect(img, 5, 6, 22, 3, stone[2])
	# Escalera de peldaños claros subiendo hacia la luz
	for i: int in range(6):
		var sy: int = 28 - i * 3
		PixelBrush.rect(img, 10, sy, 12, 2, stone[2] if i >= 4 else stone[1])
		PixelBrush.rect(img, 10, sy, 12, 1, Color("#e8eed6") if i >= 4 else stone[2])
	# Pasamanos de madera
	PixelBrush.line(img, Vector2(9, 29), Vector2(10, 10), wood[2], 2)
	PixelBrush.line(img, Vector2(22, 29), Vector2(21, 10), wood[0], 2)
	PixelBrush.outline(img)
	# Motas de polvo brillando en la luz
	PixelBrush.px(img, 14 + (f % 4), 10 + f * 2, Color("#fffbe0"))
	PixelBrush.px(img, 18 - (f % 3), 15 - f, Color("#fffbe0"))
	return img


static func _cave_down(f: int) -> Image:
	# Pozo y escalones bajando a la segunda planta con farol guía en el brocal
	var img: Image = PixelBrush.canvas(32, 32)
	var stone: Array[Color] = PixelBrush.ramp(Color("#5a5562"))
	var glow_c: Color = [Color("#d96828"), EMBER, EMBER_L, EMBER][f]
	# Brocal de piedra octogonal
	PixelBrush.blob(img, 16.0, 19.0, 13.0, 9.5, stone)
	PixelBrush.disc(img, 16.0, 18.0, 9.5, 6.5, Color("#09070f"))
	# Escalones descendiendo hacia la oscuridad
	for i: int in range(4):
		var sy: int = 14 + i * 3
		var sw: int = 14 - i * 2
		var c: Color = stone[2].darkened(float(i) * 0.22)
		PixelBrush.rect(img, 16 - sw / 2, sy, sw, 2, c)
		PixelBrush.rect(img, 16 - sw / 2, sy, sw, 1, c.lightened(0.2))
	# Poste con farol cálido a la izquierda del brocal para ver la bajada de lejos
	PixelBrush.rect(img, 5, 7, 2, 15, Color("#4a4854"))
	PixelBrush.rect(img, 6, 7, 5, 2, Color("#6e6a7a"))
	PixelBrush.rect(img, 9, 9, 3, 4, Color("#2a2220"))
	PixelBrush.rect(img, 10, 10, 2, 2, glow_c)
	PixelBrush.outline(img)
	PixelBrush.px(img, 10, 9, EMBER_L if f % 2 == 0 else EMBER)
	return img
