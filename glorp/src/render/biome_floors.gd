class_name BiomeFloors
extends RefCounted
## Pintores de suelo de Ciénaga Voltaica, Osario Mecánico, Cumbre de los Refrigeradores, Vías Anegadas
## y las variantes subterráneas (cavernas) de los 6 biomas principales. `m` son los bits de FloorPainter.

# --- Ciénaga Voltaica ---
const M_MUD_A: Color = Color("#2c3b2c")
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
			col = M_MUD_A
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


## Fosos de las demás zonas: laguna en el páramo, lava en la forja, grieta de hielo en el glaciar, vacío en la catedral.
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
		GameEnums.ZoneType.OVERWORLD:
			deep = Color("#0c2b33")
			deep_b = Color("#113b42")
			glow = Color("#3f8f86")
			bank = Color("#2c4438")
			lip = Color("#5d8a5e")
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


# --- Cumbre de los Refrigeradores (ashfrost_pass) -------------------------------
const AF_ASH_A: Color = Color("#2b303a")
const AF_ASH_B: Color = Color("#2f3540")
const AF_ASH_D: Color = Color("#20242d")
const AF_FROST_M: Color = Color("#4a5c6e")
const AF_FROST_L: Color = Color("#7e9bb0")
const AF_FROST_HI: Color = Color("#c8e2f0")
const AF_BASALT_A: Color = Color("#464d5c")
const AF_BASALT_B: Color = Color("#4c5464")
const AF_BASALT_HI: Color = Color("#7c8ea1")
const AF_BASALT_SEAM: Color = Color("#1d212a")
const AF_IRON: Color = Color("#373c48")
const AF_IRON_L: Color = Color("#97a6b6")
const AF_EMBER_D: Color = Color("#8c391c")
const AF_EMBER: Color = Color("#e06e2e")
const AF_EMBER_L: Color = Color("#ffcf70")
const AF_ICE_GLOW: Color = Color("#74d2f0")
const AF_WALL_A: Color = Color("#10131b")
const AF_WALL_B: Color = Color("#131721")
const AF_WALL_C: Color = Color("#1d2432")
const AF_WALL_FACE_A: Color = Color("#232936")
const AF_WALL_FACE_B: Color = Color("#2d3545")
const AF_GAP_A: Color = Color("#0a0e17")
const AF_GAP_B: Color = Color("#0d1320")


static func ashfrost_pixel(tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, m: int) -> Color:
	var n: int = h & 31
	var col: Color = AF_WALL_A
	match tile:
		ZoneData.TileType.GAP:
			# Grieta helada de basalto con reflejo azul y brasas apagándose en el fondo
			var wave: int = posmod(ly * 2 + int(2.0 * sin(float(lx + (th & 7)) * 0.75)) + (th & 3), 12)
			col = AF_GAP_A if ((tx + ty) & 1) == 0 else AF_GAP_B
			if wave == 0 and ((lx + th) & 7) < 4:
				col = Color("#264a66")
			elif (th & 7) == 2 and ly == 10 and lx >= 6 and lx <= 9:
				col = AF_EMBER_D if lx != 7 else AF_EMBER
			if (m & FloorPainter.GAP_N) == 0:
				if ly == 0:
					col = AF_FROST_L
				elif ly <= 5:
					col = AF_WALL_FACE_A if (lx + (ly >> 1) * 3) % 6 != 0 else AF_BASALT_SEAM
				elif ly == 6:
					col = AF_GAP_A
			if (m & FloorPainter.GAP_W) == 0 and lx == 0 or (m & FloorPainter.GAP_E) == 0 and lx == 15:
				col = AF_BASALT_SEAM
			if (m & FloorPainter.GAP_S) == 0 and ly == 15:
				col = AF_FROST_M
		ZoneData.TileType.FLOOR:
			# Ceniza compacta y parches suaves de escarcha con alguna brasa helada suelta
			var drift: int = (lx >> 2) + (ly >> 2) * 3 + th
			col = AF_ASH_A if ((tx + ty) & 1) == 0 else AF_ASH_B
			if drift % 9 == 0 and n < 12:
				col = AF_FROST_M
			elif drift % 13 == 0 and n < 5:
				col = AF_FROST_L
			elif n == 0:
				col = AF_ASH_D
			elif n == 1 and (th & 1) == 0:
				col = AF_FROST_M
			elif n == 2 and (th & 7) == 0:
				col = AF_BASALT_HI
			# Grieta fina con brasa atrapada en hielo (1 de cada 12 casillas)
			if (th % 12) == 3 and ly >= 7 and ly <= 9 and lx >= 5 and lx <= 10:
				if (lx == 7 and ly == 8) or (lx == 8 and ly == 8):
					col = AF_EMBER
				elif ly == 8 and lx >= 6 and lx <= 9:
					col = AF_EMBER_D
				elif (lx == 5 or lx == 10) and ly == 7:
					col = AF_FROST_L
			if (m & FloorPainter.GAP_S) != 0 and ly >= 14:
				col = AF_FROST_L if ly == 14 and n < 22 else AF_FROST_M
			if (m & FloorPainter.GAP_N) != 0 and ly == 0 or (m & FloorPainter.GAP_W) != 0 and lx == 0 or (m & FloorPainter.GAP_E) != 0 and lx == 15:
				col = AF_FROST_M if n < 20 else AF_ASH_D
		ZoneData.TileType.PATH:
			# Calzada de losas partidas de basalto y escarcha con remaches de forja
			var row: int = ly >> 3
			var shift: int = 8 if (row ^ (tx & 1)) == 1 else 0
			var bx: int = (lx + shift) & 15
			col = AF_BASALT_A if (((tx + ty + row) & 1) == 0) else AF_BASALT_B
			if (ly & 7) == 0 or bx == 0:
				col = AF_BASALT_SEAM
			elif (ly & 7) == 1 or bx == 1:
				col = AF_BASALT_HI if n < 24 else AF_FROST_L
			elif (bx == 4 or bx == 12) and (ly & 7) == 4 and (th & 3) == 0:
				col = AF_IRON_L
			elif n == 0:
				col = AF_BASALT_SEAM
			elif n == 1:
				col = AF_FROST_M
			# Bordes escarchados al tocar ceniza o grieta
			var edge: bool = (
				((m & FloorPainter.PB_N) != 0 and ly <= 1)
				or ((m & FloorPainter.PB_S) != 0 and ly >= 14)
				or ((m & FloorPainter.PB_W) != 0 and lx <= 1)
				or ((m & FloorPainter.PB_E) != 0 and lx >= 14)
			)
			if edge:
				col = AF_FROST_L if ((lx + ly + th) & 3) == 0 else AF_FROST_M
			var rim: bool = (
				((m & FloorPainter.GAP_N) != 0 and ly == 0)
				or ((m & FloorPainter.GAP_S) != 0 and ly >= 14)
				or ((m & FloorPainter.GAP_W) != 0 and lx <= 1)
				or ((m & FloorPainter.GAP_E) != 0 and lx >= 14)
			)
			if rim:
				col = AF_IRON if ((lx + ly) & 3) != 0 else AF_IRON_L
		ZoneData.TileType.ACCENT:
			# Placa de basalto con brasa congelada bajo cristal azul
			var d: int = maxi(absi(lx * 2 - 15), absi(ly * 2 - 15))
			col = AF_IRON
			if d >= 15:
				col = AF_BASALT_SEAM
			elif d >= 13:
				col = AF_FROST_L if (lx + ly) < 15 else AF_FROST_M
			elif d == 11:
				col = AF_BASALT_SEAM
			elif d <= 2:
				col = AF_EMBER_L
			elif d <= 4:
				col = AF_EMBER
			elif d <= 6:
				col = AF_ICE_GLOW
			elif absi(lx - ly) == 0 or lx + ly == 15:
				col = AF_FROST_L
			var arm_v: bool = lx == 7 or lx == 8
			var arm_h: bool = ly == 7 or ly == 8
			if ((m & FloorPainter.ACC_N) != 0 and arm_v and ly < 6) or ((m & FloorPainter.ACC_S) != 0 and arm_v and ly > 9):
				col = AF_ICE_GLOW if ((ly + lx) & 1) == 0 else AF_EMBER
			if ((m & FloorPainter.ACC_W) != 0 and arm_h and lx < 6) or ((m & FloorPainter.ACC_E) != 0 and arm_h and lx > 9):
				col = AF_ICE_GLOW if ((ly + lx) & 1) == 0 else AF_EMBER
		_:
			if (m & FloorPainter.S_WALK) != 0:
				# Columnas de basalto partido con cornisa clara de escarcha y ceniza
				if ly <= 4:
					if ly == 0:
						col = AF_WALL_C
					elif ly == 1 or (ly == 2 and (lx + th) % 4 != 0):
						col = AF_FROST_HI if (lx + tx) % 5 == 0 else AF_FROST_L
					else:
						col = AF_FROST_M if (lx + ly + th) % 3 != 0 else AF_ASH_B
				elif ly == 5:
					col = AF_BASALT_SEAM
				else:
					# Facetas verticales de basalto columnar
					var col_idx: int = (lx + (tx & 1) * 2) % 5
					if col_idx == 0:
						col = AF_BASALT_SEAM
					elif col_idx == 1:
						col = AF_FROST_M if ly < 9 else AF_WALL_FACE_B
					elif col_idx == 2 or col_idx == 3:
						col = AF_WALL_FACE_B if col_idx == 2 else AF_WALL_FACE_A
					else:
						col = AF_WALL_B
					# Vena de brasa congelada cada 4 columnas
					if (tx % 4) == 1 and lx >= 7 and lx <= 8 and ly >= 8 and ly <= 12:
						col = AF_EMBER if ly != 10 else AF_EMBER_L
					elif (tx % 4) == 3 and lx == 6 and ly >= 7 and ly <= 11:
						col = AF_FROST_L
					if ly >= 14:
						col = col.darkened(0.45)
			else:
				col = AF_WALL_A if ((tx + ty) & 1) == 0 else AF_WALL_B
				if n < 2:
					col = AF_WALL_C
				elif n == 3 and (th & 3) == 0:
					col = AF_FROST_M.darkened(0.45)
	return _ao(col, tile, lx, ly, m)


# --- Vías Anegadas (drowned_rails) -------------------------------------------
const R_WAT_A: Color = Color("#11262b")
const R_WAT_B: Color = Color("#152f35")
const R_WAT_L: Color = Color("#244b52")
const R_WAT_D: Color = Color("#0b1a1f")
const R_OIL: Color = Color("#3a594d")
const R_BANK: Color = Color("#463b2f")
const R_BANK_D: Color = Color("#26201b")
const R_BAL_A: Color = Color("#373530")
const R_BAL_B: Color = Color("#3b3933")
const R_GRAV: Color = Color("#56524a")
const R_RUST: Color = Color("#74462c")
const R_RUST_L: Color = Color("#9c623d")
const R_MOSS: Color = Color("#375038")
const R_TIE_A: Color = Color("#544130")
const R_TIE_B: Color = Color("#473628")
const R_TIE_D: Color = Color("#291f18")
const R_RAIL_HI: Color = Color("#a8b2ba")
const R_RAIL_M: Color = Color("#6c767e")
const R_RAIL_D: Color = Color("#2d3238")
const R_BONE: Color = Color("#c8bc9e")
const R_SIG: Color = Color("#6fc2a8")
const R_SIG_L: Color = Color("#d8fff0")
const R_AMBER: Color = Color("#e8b85a")
const R_WALL_A: Color = Color("#121517")
const R_WALL_B: Color = Color("#15191c")
const R_WALL_C: Color = Color("#23282b")
const R_BRICK_A: Color = Color("#33312d")
const R_BRICK_B: Color = Color("#3e3a34")
const R_BRICK_HI: Color = Color("#656c6e")


static func rails_pixel(tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, m: int) -> Color:
	var n: int = h & 31
	var col: Color = R_WALL_A
	match tile:
		ZoneData.TileType.GAP:
			# Agua turbia con reflejos aceitosos y traviesas sumergidas
			var wave: int = posmod(ly * 2 + int(2.0 * sin(float(lx + (th & 7)) * 0.7)) + (th & 3), 11)
			col = R_WAT_A if ((tx + ty) & 1) == 0 else R_WAT_B
			if wave == 0 and ((lx + th) & 7) < 5:
				col = R_WAT_L
			elif wave == 5:
				col = R_WAT_D
			elif (th & 7) == 4 and ly >= 7 and ly <= 9 and lx >= 3 and lx <= 12:
				# Traviesa sumergida bajo el agua
				col = Color("#1b2d2f") if ly != 8 else Color("#24393b")
			elif (th & 7) == 1 and ly == 10 and lx >= 6 and lx <= 9:
				col = R_OIL
			if (m & FloorPainter.GAP_N) == 0:
				if ly <= 3:
					col = R_BANK if (lx + ly + th) % 5 != 0 else R_BANK_D
				elif ly == 4:
					col = R_BANK_D
				elif ly == 6 and (lx + th) % 5 < 3:
					col = R_WAT_L
			if (m & FloorPainter.GAP_S) == 0 and ly >= 14:
				col = R_WAT_D if ly == 14 else R_BANK_D
			if (m & FloorPainter.GAP_W) == 0 and lx == 0 or (m & FloorPainter.GAP_E) == 0 and lx == 15:
				col = R_BANK_D
		ZoneData.TileType.FLOOR:
			# Balasto de grava húmeda, barro ferroviario, óxido y restos de hueso
			var patch: int = (lx >> 2) + (ly >> 2) * 3 + th
			col = R_BAL_A if ((tx + ty) & 1) == 0 else R_BAL_B
			if n == 0 or n == 1:
				col = R_GRAV
			elif n == 2:
				col = R_BANK_D
			elif patch % 7 == 0 and n < 14:
				col = R_MOSS
			elif patch % 11 == 0 and n < 10:
				col = R_RUST
			# Hueso o trozo de hierro semienterrado (poco frecuente)
			if (th & 15) == 2 and ly == 8 and lx >= 6 and lx <= 10:
				col = R_BONE if (lx == 6 or lx == 10 or lx == 8) else R_BAL_B
			elif (th & 15) == 5 and ly >= 6 and ly <= 8 and lx >= 7 and lx <= 9:
				col = R_RUST_L if ly == 6 else R_RUST
			if (m & FloorPainter.GAP_S) != 0 and ly >= 13:
				col = R_BANK if ly >= 14 else (R_MOSS if n < 18 else R_BAL_B)
			if (m & FloorPainter.GAP_N) != 0 and ly == 0 or (m & FloorPainter.GAP_W) != 0 and lx == 0 or (m & FloorPainter.GAP_E) != 0 and lx == 15:
				col = R_BANK if n < 20 else R_MOSS
		ZoneData.TileType.PATH:
			# Vía férrea: orienta traviesas y raíles según los bordes del camino; en andenes usa placas remachadas
			var horz: bool = ((m & (FloorPainter.PB_N | FloorPainter.PB_S | FloorPainter.GAP_N | FloorPainter.GAP_S)) != 0)
			var vert: bool = ((m & (FloorPainter.PB_W | FloorPainter.PB_E | FloorPainter.GAP_W | FloorPainter.GAP_E)) != 0)
			if horz and not vert:
				col = R_BAL_A if n > 4 else R_GRAV
				# Traviesas verticales cada 4 px
				if (lx & 3) == 1 or (lx & 3) == 2:
					if ly >= 1 and ly <= 14:
						col = R_TIE_A if (lx & 3) == 1 else R_TIE_B
						if ly == 1 or ly == 14:
							col = R_TIE_D
				# Dos raíles horizontales en ly = 3..4 y 11..12
				if ly == 3 or ly == 11:
					col = R_RUST_L if ((tx + lx + th) % 9 == 0) else R_RAIL_HI
				elif ly == 4 or ly == 12:
					col = R_RUST if ((tx + lx + th) % 7 == 0) else R_RAIL_M
				elif ly == 5 or ly == 13:
					col = R_RAIL_D
			elif vert and not horz:
				col = R_BAL_A if n > 4 else R_GRAV
				if (ly & 3) == 1 or (ly & 3) == 2:
					if lx >= 1 and lx <= 14:
						col = R_TIE_A if (ly & 3) == 1 else R_TIE_B
						if lx == 1 or lx == 14:
							col = R_TIE_D
				if lx == 3 or lx == 11:
					col = R_RUST_L if ((ty + ly + th) % 9 == 0) else R_RAIL_HI
				elif lx == 4 or lx == 12:
					col = R_RUST if ((ty + ly + th) % 7 == 0) else R_RAIL_M
				elif lx == 5 or lx == 13:
					col = R_RAIL_D
			else:
				# Andén o cruce de agujas: tablones oscuros con plancha metálica remachada
				var row: int = ly >> 2
				col = R_TIE_A if ((row + th) & 1) == 0 else R_TIE_B
				if (ly & 3) == 3:
					col = R_TIE_D
				elif (ly & 3) == 0:
					col = R_RAIL_M if ((lx + tx) % 5 == 0) else R_TIE_A.lightened(0.12)
				elif lx == 3 or lx == 12:
					col = R_RAIL_HI if (ly & 3) == 1 else R_RAIL_M
				elif n == 0:
					col = R_RUST
			# Baranda/borde sobre agua
			if (m & FloorPainter.GAP_W) != 0 and lx <= 1 or (m & FloorPainter.GAP_E) != 0 and lx >= 14:
				col = R_RAIL_M if (ly & 3) != 0 else R_RUST_L
			if (m & FloorPainter.GAP_N) != 0 and ly <= 1 or (m & FloorPainter.GAP_S) != 0 and ly >= 14:
				col = R_RAIL_M if (lx & 3) != 0 else R_RUST_L
		ZoneData.TileType.ACCENT:
			# Placa giratoria ferroviaria con pátina verdosa y luz ámbar/aguamarina
			var dx: float = float(lx) - 7.5
			var dy: float = float(ly) - 7.5
			var r: float = sqrt(dx * dx + dy * dy)
			col = Color("#243a38")
			if lx == 0 or ly == 0 or lx == 15 or ly == 15:
				col = R_RAIL_D
			elif r < 2.1:
				col = R_SIG_L if r < 1.2 else R_SIG
			elif r < 5.2 and (absi(lx - 7) <= 1 or absi(ly - 7) <= 1):
				col = R_RAIL_HI if (lx + ly) < 15 else R_RAIL_M
			elif r >= 5.6 and r <= 7.0:
				col = R_RUST_L if (lx + ly) < 15 else R_RUST
			elif n == 0:
				col = R_AMBER
			var arm_v: bool = lx == 7 or lx == 8
			var arm_h: bool = ly == 7 or ly == 8
			if ((m & FloorPainter.ACC_N) != 0 and arm_v and ly < 6) or ((m & FloorPainter.ACC_S) != 0 and arm_v and ly > 9):
				col = R_SIG
			if ((m & FloorPainter.ACC_W) != 0 and arm_h and lx < 6) or ((m & FloorPainter.ACC_E) != 0 and arm_h and lx > 9):
				col = R_SIG
		_:
			if (m & FloorPainter.S_WALK) != 0:
				# Muro de viaducto ferroviario: ladrillo húmedo, vigas oxidadas y musgo
				if ly <= 3:
					col = R_BRICK_HI if ly == 1 else (R_WALL_C if ly == 0 else R_BRICK_B)
					if ly == 3 and (lx + th + tx * 3) % 5 < 2:
						col = R_MOSS
				elif ly == 4:
					col = R_WALL_A
				else:
					var brow: int = (ly - 5) / 3
					var bx: int = (lx + (brow & 1) * 4) & 7
					col = R_BRICK_A if ((brow + (lx >> 3)) & 1) == 0 else R_BRICK_B
					if (ly - 5) % 3 == 0 or bx == 0:
						col = R_WALL_B
					# Viga vertical de hierro oxidado cada 4 casillas
					if (tx % 4) == 0 and lx >= 6 and lx <= 9:
						col = R_RUST_L if lx == 6 else (R_RUST if lx < 9 else R_BANK_D)
						if (ly & 3) == 2 and lx == 7:
							col = R_RAIL_HI
					elif (tx % 4) == 2 and ly >= 11 and (lx + th) % 4 < 2:
						col = R_MOSS
					if ly >= 14:
						col = col.darkened(0.45)
			else:
				col = R_WALL_A if ((tx + ty) & 1) == 0 else R_WALL_B
				if n < 2:
					col = R_WALL_C
				elif n == 3 and (th & 3) == 0:
					col = R_RUST.darkened(0.55)
	return _ao(col, tile, lx, ly, m)


# --- Cavernas (zone.underground == true, 6 biomas madre) ---------------------

static func _cave_palette(ztype: int) -> Dictionary:
	match ztype:
		GameEnums.ZoneType.GLASS_DUNES, GameEnums.ZoneType.AMBER_HIVE, GameEnums.ZoneType.ENDLESS_ARCHIVE:
			return FarFloors.cave_palette(ztype)
		GameEnums.ZoneType.OVERWORLD:
			return {
				"fl_a": Color("#252d26"), "fl_b": Color("#2c352d"), "grit": Color("#465345"),
				"pt_a": Color("#384034"), "pt_b": Color("#424b3d"), "pt_hi": Color("#5d6a56"),
				"w_roof": Color("#0c110e"), "w_top": Color("#536350"), "w_a": Color("#212922"), "w_b": Color("#2b362b"),
				"accent": Color("#5be08c"), "accent_l": Color("#b8ffd0"), "trace": Color("#3f6944"),
				"gap_a": Color("#081110"), "gap_b": Color("#0f1e1b"),
			}
		GameEnums.ZoneType.ASHEN_FOUNDRY:
			return {
				"fl_a": Color("#292323"), "fl_b": Color("#312928"), "grit": Color("#4d413e"),
				"pt_a": Color("#3b3230"), "pt_b": Color("#453a37"), "pt_hi": Color("#66564f"),
				"w_roof": Color("#0e0a0b"), "w_top": Color("#63514b"), "w_a": Color("#241d1d"), "w_b": Color("#302624"),
				"accent": Color("#f07834"), "accent_l": Color("#ffd88a"), "trace": Color("#7a321b"),
				"gap_a": Color("#170a08"), "gap_b": Color("#38150c"),
			}
		GameEnums.ZoneType.CRYSTAL_GLACIER:
			return {
				"fl_a": Color("#222c38"), "fl_b": Color("#283442"), "grit": Color("#455b70"),
				"pt_a": Color("#324254"), "pt_b": Color("#3b4d61"), "pt_hi": Color("#6887a3"),
				"w_roof": Color("#09101a"), "w_top": Color("#6486a3"), "w_a": Color("#1d2836"), "w_b": Color("#28384a"),
				"accent": Color("#6cd4ff"), "accent_l": Color("#e0faff"), "trace": Color("#4580a8"),
				"gap_a": Color("#07101f"), "gap_b": Color("#0d2038"),
			}
		GameEnums.ZoneType.VOLT_MARSH:
			return {
				"fl_a": Color("#222d27"), "fl_b": Color("#28352e"), "grit": Color("#445749"),
				"pt_a": Color("#3b3428"), "pt_b": Color("#463d2f"), "pt_hi": Color("#6b5c44"),
				"w_roof": Color("#0a120f"), "w_top": Color("#536950"), "w_a": Color("#1d2923"), "w_b": Color("#26362c"),
				"accent": Color("#c8f046"), "accent_l": Color("#f4ffd0"), "trace": Color("#8c5c32"),
				"gap_a": Color("#091a20"), "gap_b": Color("#112d36"),
			}
		GameEnums.ZoneType.BONE_CLOCKWORK:
			return {
				"fl_a": Color("#302b24"), "fl_b": Color("#383229"), "grit": Color("#5c5242"),
				"pt_a": Color("#473a29"), "pt_b": Color("#52432f"), "pt_hi": Color("#7d6746"),
				"w_roof": Color("#100d0a"), "w_top": Color("#756854"), "w_a": Color("#29231c"), "w_b": Color("#383026"),
				"accent": Color("#ffb347"), "accent_l": Color("#fff0b8"), "trace": Color("#c9ba94"),
				"gap_a": Color("#09080b"), "gap_b": Color("#141118"),
			}
		_:
			# DUNGEON_BOSS (Cripta de la Bobina) y respaldo
			return {
				"fl_a": Color("#221d2e"), "fl_b": Color("#292338"), "grit": Color("#473d5e"),
				"pt_a": Color("#332a45"), "pt_b": Color("#3d3352"), "pt_hi": Color("#665685"),
				"w_roof": Color("#09070f"), "w_top": Color("#5d4d7a"), "w_a": Color("#1d1729"), "w_b": Color("#29213a"),
				"accent": Color("#b46bff"), "accent_l": Color("#72fff2"), "trace": Color("#5c3a85"),
				"gap_a": Color("#06040b"), "gap_b": Color("#110a1e"),
			}


## Masa de roca y canto de una caverna, para FloorSurface.
static func cave_wall_tones(ztype: int) -> Array[Color]:
	var p: Dictionary = _cave_palette(ztype)
	return [p["w_roof"] as Color, (p["w_top"] as Color).darkened(0.15)]


static func cave_pixel(ztype: int, tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, m: int) -> Color:
	var p: Dictionary = _cave_palette(ztype)
	var n: int = h & 31
	var fl_a: Color = p["fl_a"] as Color
	var fl_b: Color = p["fl_b"] as Color
	var grit: Color = p["grit"] as Color
	var accent: Color = p["accent"] as Color
	var accent_l: Color = p["accent_l"] as Color
	var trace: Color = p["trace"] as Color
	var w_roof: Color = p["w_roof"] as Color
	var w_top: Color = p["w_top"] as Color
	var w_a: Color = p["w_a"] as Color
	var w_b: Color = p["w_b"] as Color
	var col: Color = w_roof

	match tile:
		ZoneData.TileType.GAP:
			var gap_a: Color = p["gap_a"] as Color
			var gap_b: Color = p["gap_b"] as Color
			var wave: int = posmod(ly * 2 + int(2.0 * sin(float(lx + (th & 7)) * 0.7)) + (th & 3), 12)
			col = gap_a if ((tx + ty) & 1) == 0 else gap_a.lerp(gap_b, 0.28)
			if wave == 0 and ((lx + th) & 7) < 4:
				col = gap_b.lightened(0.14)
			if (th & 7) == 3 and lx == 8 and ly == 9:
				col = accent.darkened(0.35)
			if (m & FloorPainter.GAP_N) == 0:
				if ly == 0:
					col = w_top
				elif ly <= 5:
					col = w_a if (lx + (ly >> 1) * 3) % 6 != 0 else w_roof
				elif ly == 6:
					col = gap_a
			if (m & FloorPainter.GAP_W) == 0 and lx == 0 or (m & FloorPainter.GAP_E) == 0 and lx == 15:
				col = w_roof
			if (m & FloorPainter.GAP_S) == 0 and ly == 15:
				col = w_a
		ZoneData.TileType.FLOOR:
			# Tierra y roca apisonada de caverna, con pequeños rastros de la zona madre
			var patch: int = (lx >> 2) + (ly >> 2) * 3 + th
			col = fl_a if ((tx + ty) & 1) == 0 else fl_a.lerp(fl_b, 0.45)
			if n == 0:
				col = w_roof.lerp(fl_a, 0.55)
			elif n == 1:
				col = grit
			elif patch % 8 == 0 and n < 12:
				col = fl_a.darkened(0.16)
			# Rastro característico del bioma madre (discreto para no competir con enemigos)
			if (th & 7) == 2:
				if ztype == GameEnums.ZoneType.BONE_CLOCKWORK and ly == 8 and lx >= 5 and lx <= 10:
					col = trace if (lx <= 6 or lx >= 9 or lx == 8) else fl_b
				elif ztype == GameEnums.ZoneType.CRYSTAL_GLACIER and absi(lx - 8) + absi(ly - 8) <= 1:
					col = accent if (lx == 8 and ly == 8) else trace
				elif ztype == GameEnums.ZoneType.OVERWORLD and ((lx == 6 and ly == 7) or (lx == 9 and ly == 9)):
					col = accent if lx == 6 else trace
				elif ztype == GameEnums.ZoneType.ASHEN_FOUNDRY and ly == 8 and lx >= 7 and lx <= 9:
					col = accent if lx == 8 else trace
				elif ztype == GameEnums.ZoneType.VOLT_MARSH and ly == 9 and lx >= 6 and lx <= 8:
					col = accent if lx == 7 else trace
				elif ztype == GameEnums.ZoneType.DUNGEON_BOSS and ((lx == 7 and ly == 7) or (lx == 8 and ly == 8)):
					col = accent.darkened(0.2)
		ZoneData.TileType.PATH:
			# Senda de piedra desgastada y escalones toscos de caverna
			var pt_a: Color = p["pt_a"] as Color
			var pt_b: Color = p["pt_b"] as Color
			var pt_hi: Color = p["pt_hi"] as Color
			var step_y: int = (ly + (tx & 1) * 4) & 7
			col = pt_a if ((tx + ty) & 1) == 0 else pt_b
			if step_y == 0 or (lx == 0 and (ly & 7) < 5):
				col = fl_a.darkened(0.28)
			elif step_y == 1 and n < 24:
				col = pt_hi
			elif n == 0:
				col = grit
			elif n == 1:
				col = fl_a
			var edge: bool = (
				((m & FloorPainter.PB_N) != 0 and ly == 0)
				or ((m & FloorPainter.PB_S) != 0 and ly == 15)
				or ((m & FloorPainter.PB_W) != 0 and lx == 0)
				or ((m & FloorPainter.PB_E) != 0 and lx == 15)
			)
			if edge and n < 22:
				col = fl_b
		ZoneData.TileType.ACCENT:
			# Vena mineral / marca subterránea del bioma
			var d: int = maxi(absi(lx * 2 - 15), absi(ly * 2 - 15))
			col = fl_b
			if d >= 14:
				col = w_a
			elif d >= 12:
				col = grit
			elif d <= 2:
				col = accent_l
			elif d <= 4:
				col = accent
			elif absi(lx - ly) == 0 or lx + ly == 15:
				col = trace
			var arm_v: bool = lx == 7 or lx == 8
			var arm_h: bool = ly == 7 or ly == 8
			if ((m & FloorPainter.ACC_N) != 0 and arm_v and ly < 6) or ((m & FloorPainter.ACC_S) != 0 and arm_v and ly > 9):
				col = accent
			if ((m & FloorPainter.ACC_W) != 0 and arm_h and lx < 6) or ((m & FloorPainter.ACC_E) != 0 and arm_h and lx > 9):
				col = accent
		_:
			if (m & FloorPainter.S_WALK) != 0:
				# Cara de roca natural escarpada con cresta clara arriba para distinguir muro y suelo al instante
				var ridge: int = (lx + (tx * 3)) % 5
				if ly <= 4:
					if ly == 0:
						col = w_a
					elif ly == 1 or (ly == 2 and ridge < 3):
						col = w_top
					else:
						col = w_b if ridge != 0 else w_a
				elif ly == 5:
					col = w_roof
				else:
					# Estratos irregulares de roca subterránea
					var rock_col: int = (lx + int(1.5 * sin(float(ly + tx * 3) * 0.6)) + 16) % 6
					if rock_col == 0:
						col = w_roof
					elif rock_col == 1:
						col = grit if ly < 11 else w_b
					elif rock_col <= 3:
						col = w_b
					else:
						col = w_a
					# Incrustación del bioma en la roca cada 4 casillas
					if (tx % 4) == 2 and ly >= 8 and ly <= 11 and lx >= 6 and lx <= 9:
						if ztype == GameEnums.ZoneType.BONE_CLOCKWORK:
							col = trace if not (ly == 10 and (lx == 7 or lx == 8)) else w_roof
						elif ly == 9 and (lx == 7 or lx == 8):
							col = accent
						else:
							col = trace
					elif (tx % 3) == 0 and ly >= 6 and ly <= 8 and lx == 11:
						col = trace
					if ly >= 14:
						col = col.darkened(0.48)
			else:
				col = w_roof if ((tx + ty) & 1) == 0 else w_roof.lightened(0.014)
				if n == 0:
					col = w_a.darkened(0.25)
	return _ao(col, tile, lx, ly, m)
