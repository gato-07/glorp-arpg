class_name BiomeFloors
extends RefCounted
## Pintores de suelo de Ciénaga Voltaica y Osario Mecánico. `m` son los bits de FloorPainter.

# --- Ciénaga Voltaica ---
const M_MUD_A: Color = Color("#2c3b2c")
const M_MUD_B: Color = Color("#314331")
const M_MOSS: Color = Color("#44602f")
const M_MOSS_L: Color = Color("#6a8a36")
const M_PEAT: Color = Color("#222c26")
const M_PEB: Color = Color("#5c6a58")
const M_BANK: Color = Color("#3d3226")
const M_BANK_D: Color = Color("#241d1a")
const M_WAT_A: Color = Color("#0e2c36")
const M_WAT_B: Color = Color("#113540")
const M_WAT_L: Color = Color("#1d5560")
const M_WAT_D: Color = Color("#0a2029")
const M_VOLT: Color = Color("#c8f046")
const M_VOLT_D: Color = Color("#6f8f2a")
const M_WOOD_A: Color = Color("#6a5236")
const M_WOOD_B: Color = Color("#5c4630")
const M_WOOD_L: Color = Color("#8c7048")
const M_WOOD_D: Color = Color("#33271f")
const M_COPPER: Color = Color("#b8743a")
const M_COPPER_L: Color = Color("#e6a862")
const M_PATINA: Color = Color("#3f8a78")
const M_WALL_A: Color = Color("#101a1a")
const M_WALL_B: Color = Color("#13201e")
const M_WALL_C: Color = Color("#1c2f28")
const M_ROOT: Color = Color("#4a3b2c")
const M_ROOT_L: Color = Color("#6d5940")
const M_ROOT_D: Color = Color("#231c18")

# --- Osario Mecánico ---
const B_FL_A: Color = Color("#5d5548")
const B_FL_B: Color = Color("#675e4f")
const B_FL_HI: Color = Color("#857a66")
const B_FL_SEAM: Color = Color("#373129")
const B_FL_DUST: Color = Color("#a3967c")
const B_PT_A: Color = Color("#7a5a28")
const B_PT_B: Color = Color("#6b4d22")
const B_PT_HI: Color = Color("#b98f3e")
const B_PT_D: Color = Color("#3a2a18")
const B_PT_BOLT: Color = Color("#f0cf78")
const B_BONE: Color = Color("#d8caa4")
const B_BONE_L: Color = Color("#f4ecd0")
const B_BONE_M: Color = Color("#a8987a")
const B_BONE_D: Color = Color("#5e5242")
const B_GLOW: Color = Color("#ffb347")
const B_GLOW_L: Color = Color("#fff0b8")
const B_WALL_A: Color = Color("#17130f")
const B_WALL_B: Color = Color("#1c1712")
const B_WALL_C: Color = Color("#2c241b")
const B_PIT_A: Color = Color("#0b0a0d")
const B_PIT_B: Color = Color("#121016")
const B_PIT_GEAR: Color = Color("#2a2119")
const B_PIT_GEAR_L: Color = Color("#4a3820")


static func marsh_pixel(tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, m: int) -> Color:
	var n: int = h & 31
	var col: Color = M_WALL_A
	match tile:
		ZoneData.TileType.GAP:
			# Agua: bandas de reflejo onduladas y chispas sueltas
			var wave: int = (ly * 2 + int(2.0 * sin(float(lx + (th & 7)) * 0.8)) + (th & 3)) % 11
			col = M_WAT_A if ((tx + ty) & 1) == 0 else M_WAT_B
			if wave == 0 and ((lx + th) & 7) < 5:
				col = M_WAT_L
			elif wave == 5:
				col = M_WAT_D
			if (th & 7) == 1 and ly == 9 and lx >= 5 and lx <= 8:
				col = M_VOLT_D if lx != 6 else M_VOLT
			if (m & FloorPainter.GAP_N) == 0:
				# Orilla: el corte de tierra de la isla de arriba
				if ly <= 3:
					col = M_BANK if (lx + ly + th) % 5 != 0 else M_BANK_D
				elif ly == 4:
					col = M_BANK_D
				elif ly == 6 and (lx + th) % 6 < 4:
					col = M_WAT_L
			if (m & FloorPainter.GAP_S) == 0 and ly >= 14:
				col = M_WAT_D if ly == 14 else M_BANK_D
			if (m & FloorPainter.GAP_W) == 0 and lx == 0 or (m & FloorPainter.GAP_E) == 0 and lx == 15:
				col = M_BANK_D
		ZoneData.TileType.FLOOR:
			var clump: int = (lx >> 2) + (ly >> 2) * 3 + th
			col = M_MUD_A if ((tx + ty) & 1) == 0 else M_MUD_B
			if clump % 7 == 0 and n < 22:
				col = M_MOSS
			elif n == 0:
				col = M_PEAT
			elif n == 1:
				col = M_MOSS
			elif n == 2 and (th & 3) == 0:
				col = M_PEB
			if (th & 3) == 1 and lx >= 5 and lx <= 9 and ly >= 6 and ly <= 9:
				# Mata de hierba
				if ((lx + ly) & 1) == 0:
					col = M_MOSS_L if ly < 8 else M_MOSS
			if (m & FloorPainter.GAP_S) != 0 and ly >= 13:
				col = M_MOSS_L if ly == 13 and n < 20 else (M_MOSS if ly < 15 else M_BANK)
			if (m & FloorPainter.GAP_N) != 0 and ly == 0 or (m & FloorPainter.GAP_W) != 0 and lx == 0 or (m & FloorPainter.GAP_E) != 0 and lx == 15:
				col = M_MOSS if n < 20 else M_BANK
		ZoneData.TileType.PATH:
			# Pasarela de tablones
			var row: int = ly >> 2
			var joint: int = (row * 5 + (th & 3) * 3 + (tx & 1) * 7) & 15
			col = M_WOOD_A if ((row + th) & 1) == 0 else M_WOOD_B
			if (ly & 3) == 3:
				col = M_WOOD_D
			elif (ly & 3) == 0:
				col = M_WOOD_L
			elif lx == joint:
				col = M_WOOD_D
			elif lx == ((joint + 2) & 15) and (ly & 3) == 1:
				col = M_COPPER_L
			elif n == 0:
				col = M_WOOD_D
			elif n == 1:
				col = M_MOSS
			var side: bool = (m & FloorPainter.GAP_W) != 0 and lx <= 1 or (m & FloorPainter.GAP_E) != 0 and lx >= 14
			if side:
				col = M_ROOT_L if (lx == 0 or lx == 14) else M_WOOD_D
				if (ly & 7) == 2:
					col = M_COPPER
			if (m & FloorPainter.GAP_S) != 0 and ly >= 14 or (m & FloorPainter.GAP_N) != 0 and ly <= 0:
				col = M_WOOD_D if ly == 15 else M_ROOT_L
			if (m & FloorPainter.PB_BITS) != 0:
				var edge: bool = (m & FloorPainter.PB_N) != 0 and ly == 0 or (m & FloorPainter.PB_S) != 0 and ly == 15 or (m & FloorPainter.PB_W) != 0 and lx == 0 or (m & FloorPainter.PB_E) != 0 and lx == 15
				if edge:
					col = M_MOSS if n < 18 else M_PEAT
		ZoneData.TileType.ACCENT:
			# Placa de cobre cargada
			var d: int = maxi(absi(lx * 2 - 15), absi(ly * 2 - 15))
			col = M_PATINA.darkened(0.45)
			if d >= 15:
				col = M_WOOD_D
			elif d >= 13:
				col = M_COPPER_L if (lx + ly) < 15 else M_COPPER
			elif d == 11:
				col = M_COPPER.darkened(0.4)
			elif d <= 3:
				col = M_VOLT if d > 1 else Color("#f6ffd0")
			elif absi(lx - ly) <= 0 or lx + ly == 15:
				col = M_VOLT_D
			var arm_v: bool = lx == 7 or lx == 8
			var arm_h: bool = ly == 7 or ly == 8
			if (m & FloorPainter.ACC_N) != 0 and arm_v and ly < 7 or (m & FloorPainter.ACC_S) != 0 and arm_v and ly > 8:
				col = M_VOLT
			if (m & FloorPainter.ACC_W) != 0 and arm_h and lx < 7 or (m & FloorPainter.ACC_E) != 0 and arm_h and lx > 8:
				col = M_VOLT
		_:
			if (m & FloorPainter.S_WALK) != 0:
				# Maraña de raíces de mangle
				if ly <= 5:
					col = M_WALL_C if n < 20 else M_MOSS
					if ly == 0:
						col = M_WALL_B
					elif ly >= 4 and (lx + th + tx * 3) % 5 < 3:
						col = M_MOSS_L if ly == 4 else M_MOSS
				else:
					var root: int = (lx + int(1.6 * sin(float(ly + tx * 5) * 0.55)) + (tx & 1) * 3 + 16) % 6
					col = M_ROOT_D
					if root == 1:
						col = M_ROOT_L
					elif root == 2 or root == 3:
						col = M_ROOT
					if ly >= 14:
						col = col.darkened(0.45)
					if (tx % 4) == 1 and lx >= 7 and lx <= 8 and ly >= 8 and ly <= 9:
						col = M_VOLT
			else:
				col = M_WALL_A if ((tx + ty) & 1) == 0 else M_WALL_B
				if n < 2:
					col = M_WALL_C
				elif (lx + ly * 3 + th) % 23 == 0:
					col = M_ROOT_D
	return _ao(col, tile, lx, ly, m)


static func clockwork_pixel(tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, m: int) -> Color:
	var n: int = h & 31
	var col: Color = B_WALL_A
	match tile:
		ZoneData.TileType.GAP:
			# Foso: siluetas de dientes de engranaje en la oscuridad
			col = B_PIT_A if ((tx + ty) & 1) == 0 else B_PIT_B
			var gx: float = float(posmod(tx, 4) * 16 + lx) - 31.5
			var gy: float = float(posmod(ty, 2) * 16 + ly) - 15.5
			var rr: float = sqrt(gx * gx * 0.25 + gy * gy)
			if rr > 8.0 and rr < 11.0:
				col = B_PIT_GEAR
			elif rr >= 11.0 and rr < 13.0 and int(floorf((atan2(gy, gx * 0.5) + PI) * 3.0)) % 2 == 0:
				col = B_PIT_GEAR
			elif rr >= 7.0 and rr <= 8.0 and gy < 0.0:
				col = B_PIT_GEAR_L
			if (m & FloorPainter.GAP_N) == 0:
				if ly <= 5:
					col = B_BONE_D if ((lx + (ly >> 1) * 3) & 7) != 0 else B_FL_SEAM
					if ly == 0:
						col = B_PT_HI
				elif ly == 6:
					col = B_PT_D
			if (m & FloorPainter.GAP_W) == 0 and lx == 0 or (m & FloorPainter.GAP_E) == 0 and lx == 15 or (m & FloorPainter.GAP_S) == 0 and ly == 15:
				col = B_PT_D
		ZoneData.TileType.FLOOR:
			# Losas de hueso pulido en espiga
			var flip: bool = ((tx + ty) & 1) == 0
			var a: int = lx if flip else ly
			var b: int = ly if flip else lx
			col = B_FL_A if ((b >> 3) + th & 1) == 0 else B_FL_B
			if (b & 7) == 0 or a == 0:
				col = B_FL_SEAM
			elif (b & 7) == 1 or a == 1:
				col = B_FL_HI if n < 20 else B_FL_B
			elif n == 0:
				col = B_FL_DUST
			elif n == 1:
				col = B_FL_SEAM
			if (th & 7) == 2 and ly >= 6 and ly <= 8 and lx >= 4 and lx <= 11:
				# Hueso suelto incrustado
				if lx <= 5 or lx >= 10 or ly == 7:
					col = B_BONE if ly < 8 else B_BONE_M
		ZoneData.TileType.PATH:
			# Rejilla de latón remachada
			col = B_PT_A if ((tx + ty) & 1) == 0 else B_PT_B
			if lx == 0 or ly == 0:
				col = B_PT_D
			elif lx == 1 or ly == 1:
				col = B_PT_HI
			elif (lx & 3) == 0 and ly >= 4 and ly <= 12:
				col = B_PT_D
			elif (lx == 3 or lx == 13) and (ly == 3 or ly == 13):
				col = B_PT_BOLT
			elif n == 0:
				col = B_PT_D
			var edge: bool = (m & FloorPainter.PB_N) != 0 and ly <= 1 or (m & FloorPainter.PB_S) != 0 and ly >= 14 or (m & FloorPainter.PB_W) != 0 and lx <= 1 or (m & FloorPainter.PB_E) != 0 and lx >= 14
			if edge:
				col = B_BONE_M if ((lx + ly) & 3) != 0 else B_BONE
			var rim: bool = (m & FloorPainter.GAP_N) != 0 and ly == 0 or (m & FloorPainter.GAP_S) != 0 and ly >= 14 or (m & FloorPainter.GAP_W) != 0 and lx <= 1 or (m & FloorPainter.GAP_E) != 0 and lx >= 14
			if rim:
				col = B_PT_HI if ((lx + ly) & 7) != 0 else B_PT_BOLT
		ZoneData.TileType.ACCENT:
			# Engranaje encastrado que brilla por el eje
			var dx: float = float(lx) - 7.5
			var dy: float = float(ly) - 7.5
			var r: float = sqrt(dx * dx + dy * dy)
			col = B_PT_D
			if lx == 0 or ly == 0 or lx == 15 or ly == 15:
				col = B_FL_SEAM
			elif r < 1.8:
				col = B_GLOW_L
			elif r < 2.9:
				col = B_GLOW
			elif r < 5.2:
				col = B_BONE if dy < 1.0 else B_BONE_M
			elif r < 7.2 and int(floorf((atan2(dy, dx) + PI) * 8.0 / TAU + 0.25)) % 2 == 0:
				col = B_BONE_M
			var arm_v: bool = (lx == 7 or lx == 8) and r > 2.5
			var arm_h: bool = (ly == 7 or ly == 8) and r > 2.5
			if (m & FloorPainter.ACC_N) != 0 and arm_v and ly < 7 or (m & FloorPainter.ACC_S) != 0 and arm_v and ly > 8:
				col = B_GLOW
			if (m & FloorPainter.ACC_W) != 0 and arm_h and lx < 7 or (m & FloorPainter.ACC_E) != 0 and arm_h and lx > 8:
				col = B_GLOW
		_:
			if (m & FloorPainter.S_WALK) != 0:
				if ly <= 3:
					col = B_PT_HI if ly == 3 else (B_WALL_C if ly > 0 else B_WALL_B)
					if ly == 2 and lx % 5 == 2:
						col = B_PT_BOLT
				elif ly == 4:
					col = B_PT_D
				else:
					# Costillas apiladas entre pilastras de latón
					var rib: int = (ly - 5 + absi(lx - 8) / 3) % 4
					col = B_WALL_A
					if rib == 0:
						col = B_BONE if lx < 11 else B_BONE_M
					elif rib == 1:
						col = B_BONE_M if lx < 11 else B_BONE_D
					if (tx % 3) == 0 and (lx <= 2 or lx >= 13):
						col = B_PT_A if lx != 0 and lx != 13 else B_PT_HI
					elif (tx % 4) == 2 and ly >= 7 and ly <= 11 and lx >= 5 and lx <= 10:
						# Calavera en su nicho
						col = B_BONE_L if ly <= 9 else B_BONE
						if ly == 9 and (lx == 6 or lx == 9):
							col = B_GLOW
						elif ly == 11 and (lx & 1) == 0 or (ly == 7 or ly == 11) and (lx == 5 or lx == 10):
							col = B_WALL_A
					if ly >= 14:
						col = col.darkened(0.5)
			else:
				col = B_WALL_A if ((tx + ty) & 1) == 0 else B_WALL_B
				if n < 2:
					col = B_WALL_C
				elif (th & 7) == 0 and ly == 8 and lx >= 5 and lx <= 10:
					col = B_BONE_D.darkened(0.35)
	return _ao(col, tile, lx, ly, m)


static func _ao(col: Color, tile: int, lx: int, ly: int, m: int) -> Color:
	if tile == ZoneData.TileType.GAP:
		return col
	return PixelArtFactory._apply_wall_ao(
		col, tile, lx, ly,
		(m & FloorPainter.N_WALL) != 0, (m & FloorPainter.W_WALL) != 0, (m & FloorPainter.E_WALL) != 0, 0.58
	)


## Fosos de las demás zonas: lava en la forja, grieta de hielo en el glaciar, vacío en la catedral.
static func gap_pixel(ztype: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, m: int) -> Color:
	var n: int = h & 31
	var deep: Color
	var deep_b: Color
	var glow: Color
	var bank: Color
	var lip: Color
	match ztype:
		GameEnums.ZoneType.ASHEN_FOUNDRY:
			deep = Color("#a8320f")
			deep_b = Color("#c94a14")
			glow = Color("#ffb347")
			bank = Color("#2c2320")
			lip = Color("#6b4a34")
		GameEnums.ZoneType.CRYSTAL_GLACIER:
			deep = Color("#0b1f3d")
			deep_b = Color("#0f2a50")
			glow = Color("#3f8fc4")
			bank = Color("#5c8fb0")
			lip = Color("#bfe9fb")
		_:
			deep = Color("#0a0712")
			deep_b = Color("#0f0a1a")
			glow = Color("#4b2a78")
			bank = Color("#2a2138")
			lip = Color("#6a5488")
	var wave: int = posmod(ly * 2 + int(2.4 * sin(float(lx + (th & 7)) * 0.7)) + (th & 3) * 2, 13)
	var col: Color = deep if ((tx + ty) & 1) == 0 else deep.lerp(deep_b, 0.35)
	if wave <= 1:
		col = deep_b
		if wave == 0 and ((lx + th) & 7) < 4:
			col = glow
	elif wave == 7 and n < 12:
		col = deep.darkened(0.35)
	if (th & 7) == 3 and absi(lx - 8) + absi(ly - 9) <= 1:
		col = glow.lightened(0.3)
	if (m & FloorPainter.GAP_N) == 0:
		if ly == 0:
			col = lip
		elif ly <= 5:
			col = bank.darkened(float(ly) * 0.06) if (lx + (ly >> 1) * 5) % 8 != 0 else bank.darkened(0.45)
		elif ly == 6:
			col = deep.darkened(0.5)
	if (m & FloorPainter.GAP_W) == 0 and lx == 0 or (m & FloorPainter.GAP_E) == 0 and lx == 15:
		col = bank.darkened(0.3)
	if (m & FloorPainter.GAP_S) == 0 and ly == 15:
		col = lip.darkened(0.35)
	return col
