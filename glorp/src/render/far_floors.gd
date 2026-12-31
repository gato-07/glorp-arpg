class_name FarFloors
extends RefCounted
## Suelos de Dunas de Vidrio, Colmena de Ámbar y Archivo sin Fondo. `m` son los bits de FloorPainter;
## como cada baldosa se reutiliza, el dibujo solo mira la posición dentro de ella, la paridad y `th`.

# --- Dunas de Vidrio ---
const D_SAND_A: Color = Color("#8b6864")
const D_SAND_B: Color = Color("#92706a")
const D_CREST: Color = Color("#b08a7c")
const D_TROUGH: Color = Color("#745358")
const D_SLAB_A: Color = Color("#a48478")
const D_SLAB_B: Color = Color("#9a7a70")
const D_SLAB_HI: Color = Color("#c8a690")
const D_SEAM: Color = Color("#62464e")
const D_GLASS: Color = Color("#3fb8b0")
const D_GLASS_L: Color = Color("#a8f4e8")
const D_GLASS_D: Color = Color("#1d6670")
const D_POOL_A: Color = Color("#176270")
const D_POOL_B: Color = Color("#1b7280")
const D_POOL_L: Color = Color("#58d0c8")
const D_FACE_A: Color = Color("#7c5558")
const D_FACE_B: Color = Color("#6a464e")
const D_FACE_D: Color = Color("#4c323e")
const D_ROOF: Color = Color("#4a3038")

# --- Colmena de Ámbar ---
const H_WAX_A: Color = Color("#6c4822")
const H_WAX_B: Color = Color("#744e26")
const H_WAX_D: Color = Color("#573818")
const H_WAX_L: Color = Color("#936632")
const H_COMB_A: Color = Color("#94682a")
const H_COMB_B: Color = Color("#8a5f26")
const H_COMB_L: Color = Color("#c4903e")
const H_COMB_D: Color = Color("#5c3a18")
const H_HONEY_A: Color = Color("#b4620a")
const H_HONEY_B: Color = Color("#c26e0e")
const H_HONEY_L: Color = Color("#ffc848")
const H_HONEY_D: Color = Color("#6c3206")
const H_FACE_A: Color = Color("#a8702a")
const H_FACE_B: Color = Color("#7c4e1c")
const H_FACE_D: Color = Color("#3c220e")
const H_ROOF: Color = Color("#2a180c")

# --- Archivo sin Fondo ---
const A_WOOD_A: Color = Color("#54443f")
const A_WOOD_B: Color = Color("#5c4b44")
const A_WOOD_D: Color = Color("#3a2e30")
const A_WOOD_L: Color = Color("#705c50")
const A_RUG_A: Color = Color("#8f8468")
const A_RUG_B: Color = Color("#978c70")
const A_RUG_L: Color = Color("#b8ac8a")
const A_INK: Color = Color("#20264a")
const A_INK_L: Color = Color("#4a5aa0")
const A_BRASS: Color = Color("#c09448")
const A_VOID_A: Color = Color("#090b18")
const A_VOID_B: Color = Color("#0d1022")
const A_SHELF: Color = Color("#4c3428")
const A_SHELF_L: Color = Color("#7c5a40")
const A_SHELF_D: Color = Color("#1e1418")
const A_ROOF: Color = Color("#1a161e")
const A_SPINES: Array[Color] = [Color("#8c3a44"), Color("#3c5890"), Color("#4a7258"), Color("#b0843c"), Color("#d0c09a"), Color("#6a4a7c"), Color("#2c3560")]


static func _open_n(m: int) -> bool:
	return (m & FloorPainter.GAP_N) == 0


static func _path_edge(lx: int, ly: int, m: int, w: int) -> bool:
	return (
		((m & FloorPainter.PB_N) != 0 and ly < w)
		or ((m & FloorPainter.PB_S) != 0 and ly > 15 - w)
		or ((m & FloorPainter.PB_W) != 0 and lx < w)
		or ((m & FloorPainter.PB_E) != 0 and lx > 15 - w)
	)


## Borde de la baldosa que da a un foso.
static func _lip(lx: int, ly: int, m: int, w: int) -> bool:
	return (
		((m & FloorPainter.GAP_N) != 0 and ly < w)
		or ((m & FloorPainter.GAP_S) != 0 and ly > 15 - w)
		or ((m & FloorPainter.GAP_W) != 0 and lx < w)
		or ((m & FloorPainter.GAP_E) != 0 and lx > 15 - w)
	)


## Brazo de una línea marcada que sigue en la casilla vecina.
static func _arm(lx: int, ly: int, m: int) -> bool:
	var v: bool = lx == 7 or lx == 8
	var h: bool = ly == 7 or ly == 8
	return ((m & FloorPainter.ACC_N) != 0 and v and ly < 7) or ((m & FloorPainter.ACC_S) != 0 and v and ly > 8) or ((m & FloorPainter.ACC_W) != 0 and h and lx < 7) or ((m & FloorPainter.ACC_E) != 0 and h and lx > 8)


static func _dune_sand(lx: int, ly: int, n: int, parity: int) -> Color:
	# Rizos del viento: la onda cierra en 16, así que casa entre baldosas
	var ripple: int = posmod(ly + roundi(1.7 * sin(TAU * float(lx) / 16.0)), 8)
	if ripple == 0:
		return D_CREST if n < 20 else D_SAND_B
	if ripple == 1:
		return D_TROUGH if n < 17 else D_SAND_A
	if n == 0:
		return D_CREST
	return D_SAND_A if parity == 0 else D_SAND_A.lerp(D_SAND_B, 0.7)


static func dunes_pixel(tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, m: int) -> Color:
	var n: int = h & 31
	var parity: int = (tx + ty) & 1
	var col: Color = D_ROOF
	match tile:
		ZoneData.TileType.GAP:
			# Vidrio blando: láminas lentas con el filo encendido
			var wave: int = posmod(ly * 2 + roundi(2.0 * sin(TAU * float(lx) / 16.0)) + (th & 3) * 2, 16)
			col = D_POOL_A if parity == 0 else D_POOL_B
			if wave < 2 and ((lx + th) & 7) < 5:
				col = D_POOL_L if wave == 0 else D_GLASS
			elif n == 0:
				col = D_GLASS_L
			if _open_n(m):
				if ly == 0:
					col = D_GLASS_L
				elif ly <= 3:
					col = D_FACE_B if n < 24 else D_GLASS_D
				elif ly == 4:
					col = D_GLASS_D
			if (m & FloorPainter.GAP_S) == 0 and ly == 15 or (m & FloorPainter.GAP_W) == 0 and lx == 0 or (m & FloorPainter.GAP_E) == 0 and lx == 15:
				col = D_GLASS
		ZoneData.TileType.FLOOR:
			col = _dune_sand(lx, ly, n, parity)
			# Alguna esquirla suelta
			if (th & 15) == 5 and absi(lx - 8) + absi(ly - 9) <= 1:
				col = D_GLASS_L if lx == 8 and ly == 8 else D_GLASS
			if _lip(lx, ly, m, 2):
				col = D_GLASS if n < 14 else D_GLASS_D
		ZoneData.TileType.PATH:
			# Losas de una calzada vieja, con la arena metida en las juntas
			var row: int = ly >> 3
			var bx: int = (lx + (8 if row == 1 else 0) + parity * 4) & 15
			col = D_SLAB_A if (row + parity) % 2 == 0 else D_SLAB_B
			if (ly & 7) == 0 or bx == 0:
				col = D_SEAM.lerp(D_SAND_A, 0.35)
			elif (ly & 7) == 1 and n < 22:
				col = D_SLAB_HI
			elif (th & 3) == 1 and lx + ly * 2 < 12 + (n & 7):
				col = _dune_sand(lx, ly, n, parity)
			elif n == 1:
				col = D_SEAM
			if _path_edge(lx, ly, m, 3) and n < 23:
				col = _dune_sand(lx, ly, n, parity)
			if _lip(lx, ly, m, 2):
				col = D_GLASS if n < 14 else D_GLASS_D
		ZoneData.TileType.ACCENT:
			# Arena fundida por el rayo: vena de vidrio que sigue hacia las casillas marcadas
			col = _dune_sand(lx, ly, n, parity)
			var d: int = absi(lx * 2 - 15) + absi(ly * 2 - 15)
			if d <= 4:
				col = D_GLASS_L
			elif d <= 11:
				col = D_GLASS
			elif d <= 15:
				col = D_GLASS_D
			if _arm(lx, ly, m):
				col = D_GLASS_L if (lx + ly) % 5 == 0 else D_GLASS
			elif (lx == 6 or lx == 9 or ly == 6 or ly == 9) and (_arm(mini(lx + 1, 15), ly, m) or _arm(maxi(lx - 1, 0), ly, m) or _arm(lx, mini(ly + 1, 15), m) or _arm(lx, maxi(ly - 1, 0), m)):
				col = D_GLASS_D
		_:
			if (m & FloorPainter.S_WALK) != 0:
				# Cara de la duna: cresta clara, vetas y algún hilo de vidrio
				var strata: int = posmod(ly * 2 + roundi(1.6 * sin(TAU * float(lx) / 16.0)), 7)
				if ly <= 1:
					col = D_CREST if ly == 0 or n < 20 else D_SLAB_HI
				elif ly <= 4:
					col = D_SAND_B if n < 24 else D_CREST
				elif strata == 0:
					col = D_FACE_D
				else:
					col = D_FACE_A if ly < 10 else D_FACE_B
				if tx % 4 == 2 and ly >= 5 and ly <= 13 and lx == 6 + [0, 1, 1, 2, 1, 0, 0, 1, 2][ly - 5]:
					col = D_GLASS_L if ly == 7 else D_GLASS
				if ly >= 14:
					col = D_FACE_D
			elif n < 3:
				col = D_ROOF.lightened(0.08)
	return BiomeFloors._ao(col, tile, lx, ly, m)


## Panal: 1 en la pared de la celdilla, 2 en su canto de luz, 0 dentro. Celdillas de 8x8.
static func _comb(lx: int, ly: int) -> int:
	var row: int = ly >> 3
	var y: int = ly & 7
	var x: int = (lx + row * 4) & 7
	var zig: int = int(absf(float(x) - 3.5) * 0.7)
	if y == zig or (x == 0 and y >= 2):
		return 1
	return 2 if y == zig + 1 or (x == 1 and y >= 3) else 0


static func hive_pixel(tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, m: int) -> Color:
	var n: int = h & 31
	var parity: int = (tx + ty) & 1
	var col: Color = H_ROOF
	match tile:
		ZoneData.TileType.GAP:
			var wave: int = posmod(ly + roundi(1.5 * sin(TAU * float(lx) / 16.0)) + (th & 3) * 3, 16)
			col = H_HONEY_A if parity == 0 else H_HONEY_A.lerp(H_HONEY_B, 0.6)
			if wave == 0 and ((lx + th) & 15) < 7:
				col = H_HONEY_L
			elif wave == 1 or wave == 15:
				col = H_HONEY_B
			if (th & 7) == 2 and absi(lx - 10) + absi(ly - 10) == 1: # burbuja
				col = H_HONEY_L if lx < 10 or ly < 10 else H_HONEY_D
			if _open_n(m):
				if ly == 0:
					col = H_COMB_L
				elif ly <= 4:
					# La miel chorrea por el canto
					col = H_HONEY_L if (lx + (th & 3) * 3) % 7 == 0 and ly <= 3 else H_FACE_B
				elif ly == 5:
					col = H_HONEY_D
			if (m & FloorPainter.GAP_W) == 0 and lx == 0 or (m & FloorPainter.GAP_E) == 0 and lx == 15 or (m & FloorPainter.GAP_S) == 0 and ly == 15:
				col = H_HONEY_D
		ZoneData.TileType.FLOOR:
			# Cera pisada, con el panal asomando a trozos
			col = H_WAX_A if parity == 0 else H_WAX_A.lerp(H_WAX_B, 0.7)
			if (th & 3) == 1:
				var c: int = _comb(lx, ly)
				if c == 1 and n < 26:
					col = H_WAX_D
				elif c == 2 and n < 12:
					col = H_WAX_L
			elif n == 0:
				col = H_WAX_D
			elif n == 1:
				col = H_WAX_L
			elif (lx >> 2) + (ly >> 2) * 3 + th & 7 == 0 and n < 10:
				col = H_WAX_B
			if _lip(lx, ly, m, 2):
				col = H_COMB_L if n < 12 else H_COMB_A
		ZoneData.TileType.PATH:
			# Panal entero, celdilla a celdilla; alguna aún llena
			var c: int = _comb(lx, ly)
			col = H_COMB_A if parity == 0 else H_COMB_B
			if c == 1:
				col = H_COMB_D
			elif c == 2:
				col = H_COMB_L
			elif (th & 7) == 3 and ly >= 8 and ((lx + 4) & 15) < 8:
				col = H_HONEY_L if n < 5 else H_HONEY_B
			if _path_edge(lx, ly, m, 2) and n < 20:
				col = H_WAX_B
			if _lip(lx, ly, m, 2):
				col = H_COMB_L if n < 16 else H_COMB_A
		ZoneData.TileType.ACCENT:
			# Baldosa de ámbar pulido
			var u: int = maxi(absi(lx * 2 - 15), absi(ly * 2 - 15))
			var cut: int = absi(lx * 2 - 15) + absi(ly * 2 - 15)
			col = H_COMB_D
			if u >= 15:
				col = H_WAX_D
			elif cut <= 22 and u <= 13:
				col = H_HONEY_D if cut >= 20 or u == 13 else H_HONEY_B
				if cut < 18 and lx + ly < 13:
					col = H_HONEY_L if lx + ly < 10 else H_HONEY_B.lightened(0.18)
				elif cut < 18 and lx + ly > 20:
					col = H_HONEY_A
			if _arm(lx, ly, m) and u >= 13:
				col = H_HONEY_L
		_:
			if (m & FloorPainter.S_WALK) != 0:
				# Pared de panal con el labio de cera y miel escurriendo
				if ly == 0:
					col = H_FACE_A
				elif ly <= 2:
					col = H_COMB_L if n < 25 else Color("#f0c060")
				elif ly == 3:
					col = H_FACE_A
				else:
					var c: int = _comb(lx + (tx & 1) * 8, ly + 3)
					col = H_FACE_D if c == 0 else (H_FACE_A if c == 2 else H_FACE_B)
					if c == 0 and (th & 1) == 1 and lx >= 8 and ly < 12:
						col = H_HONEY_A
				if ly >= 3 and lx == 4 + (tx % 4) * 3 and ly < 7 + (tx % 4) * 2:
					col = H_HONEY_L if ly % 4 != 0 else H_HONEY_B
				if ly == 15:
					col = H_FACE_D
			elif _comb(lx, ly) == 1 and n < 20:
				col = H_ROOF.lightened(0.07)
	return BiomeFloors._ao(col, tile, lx, ly, m)


## Un estante de lomos: `row_h` de alto, con el hueco oscuro arriba.
static func _spines(lx: int, y: int, row_h: int, salt: int) -> Color:
	# Tomos de 2 a 4 píxeles: los cortes se repiten cada baldosa
	const CUTS: Array[int] = [0, 0, 0, 1, 1, 2, 2, 2, 2, 3, 3, 3, 4, 4, 5, 5]
	var x: int = (lx + salt * 5) & 15
	var book: int = CUTS[x]
	var tall: int = row_h - 1 - (book * 7 + salt * 3) % 3
	if row_h - 1 - y >= tall:
		return A_SHELF_D
	var c: Color = A_SPINES[(book * 3 + salt * 2) % A_SPINES.size()]
	if x > 0 and CUTS[x - 1] != book:
		return c.lightened(0.16)
	if x < 15 and CUTS[x + 1] != book:
		return c.darkened(0.35)
	if y == row_h - 3:
		return c.lerp(A_BRASS, 0.45)
	return c


static func archive_pixel(tile: int, lx: int, ly: int, tx: int, ty: int, h: int, th: int, m: int) -> Color:
	var n: int = h & 31
	var parity: int = (tx + ty) & 1
	var col: Color = A_ROOF
	match tile:
		ZoneData.TileType.GAP:
			# El pozo: casi nada, con el brillo de alguna hoja que sigue cayendo
			col = A_VOID_A if parity == 0 else A_VOID_A.lerp(A_VOID_B, 0.6)
			if (th & 7) == 1 and ly >= 8 and ly <= 9 and lx >= 6 and lx <= 8:
				col = A_INK_L.darkened(0.25) if ly == 8 else A_INK
			elif n == 0:
				col = A_INK
			if _open_n(m):
				# Bajo el borde siguen las estanterías, cada vez más oscuras
				if ly == 0:
					col = A_BRASS.darkened(0.15)
				elif ly == 1:
					col = A_SHELF_L
				elif ly <= 8:
					col = _spines(lx, ly - 2, 7, th & 3).darkened(0.30 + 0.04 * float(ly))
				elif ly == 9:
					col = A_SHELF.darkened(0.45)
				else:
					col = _spines(lx, ly - 10, 6, (th & 3) + 1).darkened(0.74)
			elif (m & FloorPainter.GAP_W) == 0 and lx <= 1 or (m & FloorPainter.GAP_E) == 0 and lx >= 14:
				col = A_SHELF.darkened(0.35)
			elif (m & FloorPainter.GAP_S) == 0 and ly == 15:
				col = A_SHELF_L.darkened(0.2)
		ZoneData.TileType.FLOOR:
			# Tarima a la espiga: tablas a lo largo y a lo ancho, según la baldosa
			var along: int = ly if parity == 0 else lx
			var across: int = lx if parity == 0 else ly
			var plank: int = along >> 2
			col = A_WOOD_A if plank % 2 == 0 else A_WOOD_B
			if along & 3 == 0:
				col = A_WOOD_D
			elif along & 3 == 1 and n < 14:
				col = A_WOOD_L
			elif (across + plank * 5) & 15 == 0:
				col = A_WOOD_D
			elif n == 0:
				col = A_WOOD_D
			if (th & 15) == 6 and lx >= 4 and lx <= 11 and ly >= 5 and ly <= 11: # una hoja en el suelo
				col = A_RUG_L if not (ly % 2 == 0 and lx >= 6 and lx <= 9) else A_INK_L
			if _lip(lx, ly, m, 2):
				col = A_BRASS if _lip(lx, ly, m, 1) else A_WOOD_D
		ZoneData.TileType.PATH:
			# Alfombra de papel con renglones de tinta casi borrados
			col = A_RUG_A if parity == 0 else A_RUG_B
			if ly % 4 == 2 and ((lx * 5 + (th & 7) * 3) & 15) < 11 and lx > 1 and lx < 14:
				col = col.lerp(A_INK, 0.26)
			elif n == 0:
				col = A_RUG_L
			elif n == 1:
				col = A_RUG_A.darkened(0.18)
			if _path_edge(lx, ly, m, 1):
				col = A_WOOD_D
			elif _path_edge(lx, ly, m, 2):
				col = A_BRASS
			elif _path_edge(lx, ly, m, 4):
				col = A_INK
			if _lip(lx, ly, m, 2):
				col = A_BRASS if _lip(lx, ly, m, 1) else A_WOOD_D
		ZoneData.TileType.ACCENT:
			# Sello de latón con una gota de tinta
			var d2: int = (lx * 2 - 15) * (lx * 2 - 15) + (ly * 2 - 15) * (ly * 2 - 15)
			col = A_RUG_A if parity == 0 else A_RUG_B
			if d2 <= 18:
				col = A_INK_L
			elif d2 <= 70:
				col = A_INK
			elif d2 <= 120:
				col = A_BRASS if lx + ly < 17 else A_BRASS.darkened(0.3)
			elif d2 <= 150:
				col = A_WOOD_D
			if d2 > 120 and _arm(lx, ly, m):
				col = A_INK_L if (lx + ly) % 3 == 0 else A_INK
		_:
			if (m & FloorPainter.S_WALK) != 0:
				# Dos baldas de libros con su cornisa; cada cuatro casillas, un montante
				if ly == 0:
					col = A_SHELF_L.lightened(0.15)
				elif ly <= 2:
					col = A_SHELF_L if ly == 1 else A_SHELF
				elif ly <= 8:
					col = _spines(lx, ly - 3, 6, tx % 4)
				elif ly == 9:
					col = A_SHELF_L
				elif ly <= 14:
					col = _spines(lx, ly - 10, 5, tx % 4 + 2)
				else:
					col = A_SHELF_D
				if tx % 4 == 0 and lx <= 1 and ly < 15:
					col = A_SHELF_L if lx == 0 else A_SHELF
			elif ly % 8 == 0 and n < 24:
				col = A_ROOF.lightened(0.05)
	return BiomeFloors._ao(col, tile, lx, ly, m)


## Paletas de sus cavernas, con las claves de BiomeFloors._cave_palette.
static func cave_palette(ztype: int) -> Dictionary:
	match ztype:
		GameEnums.ZoneType.GLASS_DUNES:
			return {
				"fl_a": Color("#3a2c33"), "fl_b": Color("#44343a"), "grit": Color("#6e5454"),
				"pt_a": Color("#4c3a40"), "pt_b": Color("#564248"), "pt_hi": Color("#80646a"),
				"w_roof": Color("#140d12"), "w_top": Color("#8a6a68"), "w_a": Color("#2e2229"), "w_b": Color("#3e2e36"),
				"accent": Color("#3fd0c4"), "accent_l": Color("#d8fff6"), "trace": Color("#23787c"),
				"gap_a": Color("#0c3038"), "gap_b": Color("#155460"),
			}
		GameEnums.ZoneType.AMBER_HIVE:
			return {
				"fl_a": Color("#38250f"), "fl_b": Color("#422c12"), "grit": Color("#6c4a1e"),
				"pt_a": Color("#54391a"), "pt_b": Color("#5e411e"), "pt_hi": Color("#8c6228"),
				"w_roof": Color("#120a04"), "w_top": Color("#94682c"), "w_a": Color("#2a1a0a"), "w_b": Color("#40280f"),
				"accent": Color("#ffa01e"), "accent_l": Color("#ffe690"), "trace": Color("#a05c10"),
				"gap_a": Color("#5c2e06"), "gap_b": Color("#8c4c0c"),
			}
	return {
		"fl_a": Color("#2a2730"), "fl_b": Color("#322e38"), "grit": Color("#565060"),
		"pt_a": Color("#4a443e"), "pt_b": Color("#544d45"), "pt_hi": Color("#7c725e"),
		"w_roof": Color("#0b0a12"), "w_top": Color("#6e5a48"), "w_a": Color("#201c24"), "w_b": Color("#342b2c"),
		"accent": Color("#6a80ff"), "accent_l": Color("#dfe6ff"), "trace": Color("#3a4684"),
		"gap_a": Color("#070918"), "gap_b": Color("#141a3c"),
	}


## Lo que el suelo de caverna de cada zona pone encima del dibujo común.
static func cave_touch(ztype: int, tile: int, lx: int, ly: int, tx: int, th: int, m: int, col: Color, p: Dictionary) -> Color:
	var face: bool = tile == ZoneData.TileType.WALL and (m & FloorPainter.S_WALK) != 0
	match ztype:
		GameEnums.ZoneType.GLASS_DUNES:
			if tile == ZoneData.TileType.FLOOR and (th & 7) == 2 and absi(lx - 8) + absi(ly - 8) <= 2 and lx <= 8:
				return p["accent"] if absi(lx - 8) + absi(ly - 8) <= 1 else p["trace"]
			if face and ly >= 6 and ly <= 14 and tx % 4 == 1 and lx >= 5 and lx <= 9:
				return p["accent_l"] if lx == 6 and ly < 11 else (p["trace"] if lx == 5 or lx == 9 else p["accent"])
		GameEnums.ZoneType.AMBER_HIVE:
			if tile == ZoneData.TileType.PATH or (tile == ZoneData.TileType.FLOOR and (th & 3) == 1):
				if _comb(lx, ly) == 1:
					return col.darkened(0.30)
			if face and ly >= 5 and _comb(lx, ly + 3) == 0 and ((lx >> 3) + tx) % 3 == 0:
				return (p["trace"] as Color) if ly > 10 else (p["accent"] as Color).darkened(0.25)
		GameEnums.ZoneType.ENDLESS_ARCHIVE:
			if face and ly >= 5 and ly <= 14 and tx % 4 != 3:
				return _spines(lx, (ly - 5) % 5, 5, tx % 4 + ly / 10).darkened(0.35)
			if tile == ZoneData.TileType.FLOOR and (th & 7) == 2 and lx >= 5 and lx <= 11 and ly >= 6 and ly <= 11:
				return Color("#8c8268") if ly % 2 == 0 or lx > 9 else (p["trace"] as Color)
	return col
