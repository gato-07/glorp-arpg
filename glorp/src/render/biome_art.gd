class_name BiomeArt
extends RefCounted
## Props animados de Ciénaga Voltaica y Osario Mecánico. PixelArtFactory delega aquí los ids de FRAMES.

const FRAMES: Dictionary = {
	"prop_reeds": 4, "prop_volt_bulb": 6, "prop_mangrove": 4, "prop_rod": 6, "prop_lily": 4, "prop_dynamo": 6,
	"prop_bone_gear": 6, "prop_ribcage": 6, "prop_piston": 6, "prop_skull_lantern": 4, "prop_spine": 6, "decal_cog": 8,
	"hazard_volt": 5, "hazard_steam": 5,
}
const FPS: Dictionary = {
	"prop_reeds": 3.0, "prop_volt_bulb": 5.0, "prop_mangrove": 2.5, "prop_rod": 8.0, "prop_lily": 2.0, "prop_dynamo": 8.0,
	"prop_bone_gear": 6.0, "prop_ribcage": 4.0, "prop_piston": 7.0, "prop_skull_lantern": 6.0, "prop_spine": 6.0, "decal_cog": 5.0,
}

const VOLT: Color = Color("#c8f046")
const VOLT_L: Color = Color("#f6ffd0")
const VOLT_D: Color = Color("#6f8f2a")
const GLOW: Color = Color("#ffb347")
const GLOW_L: Color = Color("#fff0b8")
const GLOW_D: Color = Color("#a4561c")


static func has_sprite(sprite_id: String) -> bool:
	return FRAMES.has(sprite_id)


static func build_animation(sprite_id: String) -> Array[Image]:
	var out: Array[Image] = []
	for i: int in range(int(FRAMES[sprite_id])):
		out.append(_draw(sprite_id, i))
	return out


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
