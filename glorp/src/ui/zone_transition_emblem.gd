class_name ZoneTransitionEmblem
extends Control
## Detalle central animado y partículas en rejilla de píxeles (celda de 2 px) sobre el shader de transición.

const CELL: float = 2.0
const GRID_W: float = 320.0
const GRID_H: float = 180.0
const CENTER: Vector2 = Vector2(160.0, 90.0)

var motif: int = 0
var kind: int = 0
var phase: int = 0
var progress: float = 0.0
var anim_time: float = 0.0
var origin_uv: Vector2 = Vector2(0.5, 0.5)
var accent: Color = Color("#F0CA74")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _cell(p: Vector2, s: Vector2, col: Color) -> void:
	draw_rect(Rect2(p.floor() * CELL, s * CELL), col)


func _px_circle(c: Vector2, r: int, col: Color, filled: bool = true) -> void:
	var r2: int = r * r
	var inner2: int = (r - 1) * (r - 1)
	for y: int in range(-r, r + 1):
		for x: int in range(-r, r + 1):
			var d2: int = x * x + y * y
			if d2 <= r2 and (filled or d2 >= inner2):
				_cell(c + Vector2(float(x), float(y)), Vector2.ONE, col)


func _px_line(a: Vector2, b: Vector2, col: Color, thickness: float = 1.0) -> void:
	var n: int = maxi(1, int(ceilf(a.distance_to(b))))
	var sz := Vector2(thickness, thickness)
	for i: int in range(n + 1):
		var p: Vector2 = a.lerp(b, float(i) / float(n))
		_cell(p - sz * 0.5, sz, col)


func _draw() -> void:
	if progress <= 0.01:
		return

	# Partículas de portal (espiral desde el jugador) o waypoint (columna de luz)
	if phase != 1 and motif != 7 and progress < 0.98:
		if kind == 0:
			_draw_portal_sparks()
		elif kind == 1:
			_draw_waypoint_motes()

	# Emblema animado cuando la pantalla está tapada o casi tapada
	if progress >= 0.78:
		var scale_step: float = 1.0 if progress >= 0.94 else 0.72
		match motif:
			0:
				_draw_hub_emblem(scale_step)
			1:
				_draw_overworld_emblem(scale_step)
			2:
				_draw_foundry_emblem(scale_step)
			3:
				_draw_glacier_emblem(scale_step)
			4:
				_draw_marsh_emblem(scale_step)
			5:
				_draw_bone_emblem(scale_step)
			6:
				_draw_dungeon_emblem(scale_step)
			7:
				_draw_death_emblem(scale_step)
			8:
				_draw_ashfrost_emblem(scale_step)
			9:
				_draw_rails_emblem(scale_step)
			11:
				_draw_dunes_emblem(scale_step)
			12:
				_draw_hive_emblem(scale_step)
			13:
				_draw_archive_emblem(scale_step)
			_:
				_draw_cave_emblem(scale_step)


func _draw_portal_sparks() -> void:
	var orig := Vector2(origin_uv.x * GRID_W, origin_uv.y * GRID_H)
	var base_r: float = (progress if phase == 0 else (1.0 - progress)) * 140.0 + 8.0
	var cyan := Color("#42F5E6")
	for i: int in range(18):
		var fi: float = float(i)
		var ang: float = fi * (TAU / 18.0) + anim_time * 5.2 + (0.0 if i % 2 == 0 else 0.35)
		var rad: float = base_r + sin(anim_time * 7.0 + fi) * 7.0
		var pos: Vector2 = orig + Vector2(cos(ang), sin(ang)) * rad
		var col: Color = cyan if i % 2 == 0 else accent
		_cell(pos, Vector2(2.0, 2.0) if i % 3 == 0 else Vector2.ONE, col)
		var tail: Vector2 = orig + Vector2(cos(ang - 0.16), sin(ang - 0.16)) * maxf(2.0, rad - 4.0)
		_cell(tail, Vector2.ONE, col.darkened(0.25))


func _draw_waypoint_motes() -> void:
	var cx: float = origin_uv.x * GRID_W
	var span: float = 6.0 + progress * 44.0
	var gold := Color("#FFF7D6")
	for i: int in range(22):
		var fi: float = float(i)
		var lane: float = fposmod(fi * 0.37, 1.0) * 2.0 - 1.0
		var px: float = cx + lane * span
		var py: float = fposmod(180.0 - (anim_time * (95.0 + float(i % 4) * 28.0) + fi * 17.0), GRID_H)
		var col: Color = gold if i % 3 == 0 else accent
		var h: float = 4.0 if i % 2 == 0 else 2.0
		_cell(Vector2(px, py), Vector2(1.0, h), col)


# 0: Engranaje central de latón y ojo Tesla girando
func _draw_hub_emblem(sc: float) -> void:
	var dark := Color("#0E0C16")
	var brass_dk := Color("#6B5022")
	var brass_hi := Color("#F0CA74")
	var cyan := Color("#42F5E6")
	var r: int = int(roundf(16.0 * sc))
	_px_circle(CENTER, r + 4, dark, true)
	# Dientes de engranaje
	var spin: float = anim_time * 1.6
	for i: int in range(12):
		var a: float = spin + float(i) * TAU / 12.0
		var p: Vector2 = CENTER + Vector2(cos(a), sin(a)) * float(r + 2)
		_cell(p - Vector2(1.5, 1.5), Vector2(3.0, 3.0), brass_hi)
	_px_circle(CENTER, r, brass_dk, true)
	_px_circle(CENTER, r, brass_hi, false)
	_px_circle(CENTER, maxi(3, r - 5), dark, true)
	# Radios interiores
	for i: int in range(4):
		var a: float = -spin * 1.4 + float(i) * TAU / 4.0
		_px_line(CENTER, CENTER + Vector2(cos(a), sin(a)) * float(r - 2), brass_hi, 1.0)
	# Núcleo Tesla palpitante
	var pulse: int = 4 if sin(anim_time * 8.0) > 0.0 else 3
	_px_circle(CENTER, pulse, cyan, true)
	_cell(CENTER - Vector2(1.0, 1.0), Vector2(2.0, 2.0), Color("#E8FFFD"))


# 1: Seta bioluminiscente y esporas flotantes
func _draw_overworld_emblem(sc: float) -> void:
	var dark := Color("#081112")
	var stem := Color("#B8D9B0")
	var cap_dk := Color("#1E593F")
	var cap_hi := Color("#6CD97B")
	var cyan := Color("#42F5E6")
	var s: float = sc
	_px_circle(CENTER, int(roundf(19.0 * s)), dark, true)
	# Tallo
	_cell(CENTER + Vector2(-3.0, 2.0) * s, Vector2(6.0, 11.0) * s, stem)
	_cell(CENTER + Vector2(1.0, 2.0) * s, Vector2(2.0, 11.0) * s, cap_dk)
	# Sombrero pixelado escalonado
	for row: int in range(-9, 3):
		var hw: float = clampf(13.0 - float(absi(row + 2)) * 1.4, 3.0, 13.0) * s
		_cell(Vector2(CENTER.x - hw, CENTER.y + float(row) * s), Vector2(hw * 2.0, 1.0), cap_hi if row < -4 else cap_dk)
	# Motas luminosas sobre el sombrero
	var blink: bool = sin(anim_time * 7.0) > -0.2
	for off: Vector2 in [Vector2(-6.0, -5.0), Vector2(2.0, -7.0), Vector2(6.0, -3.0), Vector2(-1.0, -2.0)]:
		_cell(CENTER + off * s, Vector2(2.0, 2.0), cyan if blink else cap_hi)
	# Esporas que ascienden
	for i: int in range(8):
		var t: float = fposmod(anim_time * 0.9 + float(i) * 0.13, 1.0)
		var sx: float = CENTER.x + sin(anim_time * 3.0 + float(i) * 1.7) * 18.0
		var sy: float = CENTER.y + 12.0 - t * 34.0
		_cell(Vector2(sx, sy), Vector2.ONE, cyan if i % 2 == 0 else cap_hi)


# 2: Crisol incandescente y chispas que suben
func _draw_foundry_emblem(sc: float) -> void:
	var dark := Color("#110B0E")
	var slag := Color("#3D1E22")
	var lava := Color("#FF7A38")
	var hot := Color("#FFF0A0")
	var r: int = int(roundf(16.0 * sc))
	_px_circle(CENTER, r + 4, dark, true)
	# Runa de forja en diamante
	for y: int in range(-r, r + 1):
		var hw: int = r - absi(y)
		_cell(Vector2(CENTER.x - float(hw), CENTER.y + float(y)), Vector2(float(hw * 2 + 1), 1.0), slag)
		if absi(y) == r or hw <= 2:
			_cell(Vector2(CENTER.x - float(hw), CENTER.y + float(y)), Vector2(float(hw * 2 + 1), 1.0), lava)
		else:
			_cell(Vector2(CENTER.x - float(hw), CENTER.y + float(y)), Vector2(2.0, 1.0), lava)
			_cell(Vector2(CENTER.x + float(hw - 1), CENTER.y + float(y)), Vector2(2.0, 1.0), lava)
	# Grieta central de magma que late
	var beat: int = 1 if sin(anim_time * 9.0) > 0.0 else 0
	_cell(CENTER + Vector2(-2.0, -7.0), Vector2(4.0, 14.0), lava)
	_cell(CENTER + Vector2(-1.0, -5.0 - float(beat)), Vector2(2.0, 10.0 + float(beat * 2)), hot)
	# Chispas ascendentes
	for i: int in range(10):
		var t: float = fposmod(anim_time * 1.4 + float(i) * 0.11, 1.0)
		var ex: float = CENTER.x + sin(float(i) * 2.4 + t * 5.0) * 16.0
		var ey: float = CENTER.y + 14.0 - t * 36.0
		_cell(Vector2(ex, ey), Vector2(1.0, 2.0), hot if i % 2 == 0 else lava)


# 3: Estrella de escarcha giratoria con destellos
func _draw_glacier_emblem(sc: float) -> void:
	var dark := Color("#081326")
	var ice := Color("#6CD4FF")
	var white := Color("#F0FDFF")
	var r: float = 17.0 * sc
	_px_circle(CENTER, int(roundf(r)) + 2, dark, true)
	var spin: float = anim_time * 0.75
	for i: int in range(6):
		var a: float = spin + float(i) * TAU / 6.0
		var dir := Vector2(cos(a), sin(a))
		var tip: Vector2 = CENTER + dir * r
		_px_line(CENTER, tip, ice, 2.0)
		_px_line(CENTER, tip, white, 1.0)
		var branch_base: Vector2 = CENTER + dir * (r * 0.58)
		for side: float in [-0.65, 0.65]:
			var bdir := Vector2(cos(a + side), sin(a + side))
			_px_line(branch_base, branch_base + bdir * (r * 0.34), ice, 1.0)
	_px_circle(CENTER, 4, white, true)
	_px_circle(CENTER, 2, ice, true)


# 4: Bobina voltaica con rayos parpadeantes
func _draw_marsh_emblem(sc: float) -> void:
	var dark := Color("#07110E")
	var volt := Color("#C8F046")
	var spark := Color("#ECFFF4")
	var r: int = int(roundf(16.0 * sc))
	_px_circle(CENTER, r + 4, dark, true)
	_px_circle(CENTER, r, volt, false)
	# Rayo quebrado central
	var jitter: float = 2.0 if int(anim_time * 16.0) % 2 == 0 else -2.0
	var pts: Array[Vector2] = [
		CENTER + Vector2(3.0, -13.0),
		CENTER + Vector2(-4.0 + jitter * 0.5, -2.0),
		CENTER + Vector2(3.0 + jitter * 0.5, -1.0),
		CENTER + Vector2(-4.0, 13.0),
	]
	for i: int in range(pts.size() - 1):
		_px_line(pts[i], pts[i + 1], volt, 3.0)
		_px_line(pts[i], pts[i + 1], spark, 1.0)
	# Chispas saltando en el aro
	var step_idx: int = int(anim_time * 14.0)
	for i: int in range(4):
		var a: float = float((step_idx + i * 3) % 12) * TAU / 12.0
		var p: Vector2 = CENTER + Vector2(cos(a), sin(a)) * float(r + 2)
		_cell(p - Vector2.ONE, Vector2(2.0, 2.0), spark if i % 2 == 0 else volt)


# 5: Reloj de hueso con agujas que marcan el tic-tac
func _draw_bone_emblem(sc: float) -> void:
	var dark := Color("#0C0A0F")
	var brass := Color("#8B6E3C")
	var ivory := Color("#E8D9B0")
	var r: int = int(roundf(17.0 * sc))
	_px_circle(CENTER, r + 3, dark, true)
	_px_circle(CENTER, r, brass, false)
	_px_circle(CENTER, r - 2, ivory, false)
	for i: int in range(12):
		var a: float = float(i) * TAU / 12.0
		var p: Vector2 = CENTER + Vector2(cos(a), sin(a)) * float(r - 4)
		_cell(p, Vector2.ONE, ivory)
	# Aguja minutera dando saltos discretos (tic-tac)
	var tick_step: float = floorf(anim_time * 8.0) * (TAU / 12.0) - PI * 0.5
	var hour_ang: float = tick_step * 0.25 - PI * 0.5
	_px_line(CENTER, CENTER + Vector2(cos(hour_ang), sin(hour_ang)) * float(r - 8), brass, 2.0)
	_px_line(CENTER, CENTER + Vector2(cos(tick_step), sin(tick_step)) * float(r - 5), ivory, 1.0)
	_px_circle(CENTER, 2, ivory, true)


# 6: Rosetón de vidriera oscura con ojo de la bobina
func _draw_dungeon_emblem(sc: float) -> void:
	var lead := Color("#07050C")
	var purple := Color("#5D268A")
	var violet := Color("#B46BFF")
	var cyan := Color("#42F5E6")
	var r: int = int(roundf(18.0 * sc))
	_px_circle(CENTER, r + 2, lead, true)
	_px_circle(CENTER, r, violet, false)
	_px_circle(CENTER, r - 4, purple, true)
	for i: int in range(8):
		var a: float = anim_time * 0.5 + float(i) * TAU / 8.0
		_px_line(CENTER, CENTER + Vector2(cos(a), sin(a)) * float(r), lead, 1.0)
	# Ojo vertical arcano que parpadea
	_px_circle(CENTER, 6, lead, true)
	_px_circle(CENTER, 5, violet, false)
	var slit_w: float = 2.0 if sin(anim_time * 6.0) > -0.3 else 4.0
	_cell(CENTER - Vector2(slit_w * 0.5, 4.0), Vector2(slit_w, 8.0), cyan)


# 7: Calavera pixelada agrietada en ceniza y carmesí (solo para muerte)
func _draw_death_emblem(sc: float) -> void:
	var void_col := Color("#040306")
	var ash := Color("#B4A8B8")
	var ash_dk := Color("#6E6375")
	var crimson := Color("#C93444")
	var r: int = int(roundf(18.0 * sc))
	_px_circle(CENTER, r + 3, void_col, true)
	_px_circle(CENTER, r, crimson, false)
	# Cráneo en rejilla de píxeles
	_px_circle(CENTER + Vector2(0.0, -3.0), 10, ash, true)
	_cell(CENTER + Vector2(-6.0, 5.0), Vector2(12.0, 6.0), ash)
	# Sombra lateral
	_cell(CENTER + Vector2(6.0, -8.0), Vector2(3.0, 12.0), ash_dk)
	# Dientes
	for dx: int in [-4, -1, 2, 5]:
		_cell(CENTER + Vector2(float(dx), 7.0), Vector2(1.0, 4.0), void_col)
	# Cuencas oculares con destello carmesí
	_cell(CENTER + Vector2(-6.0, -4.0), Vector2(4.0, 4.0), void_col)
	_cell(CENTER + Vector2(2.0, -4.0), Vector2(4.0, 4.0), void_col)
	if sin(anim_time * 7.0) > -0.4:
		_cell(CENTER + Vector2(-5.0, -3.0), Vector2(2.0, 2.0), crimson)
		_cell(CENTER + Vector2(3.0, -3.0), Vector2(2.0, 2.0), crimson)
	# Fosa nasal y grieta en la frente
	_cell(CENTER + Vector2(-1.0, 1.0), Vector2(2.0, 3.0), void_col)
	_px_line(CENTER + Vector2(2.0, -12.0), CENTER + Vector2(-1.0, -6.0), crimson, 1.0)


# 8: Cumbre de los Refrigeradores - Nevera entreabierta encerrada en cristal de escarcha y basalto
func _draw_ashfrost_emblem(sc: float) -> void:
	var dark := Color("#0C0F17")
	var basalt := Color("#394050")
	var frost := Color("#88B8D4")
	var ice := Color("#DFF6FF")
	var ember := Color("#FF7D38")
	var r: int = int(roundf(16.0 * sc))
	_px_circle(CENTER, r + 4, dark, true)
	# Cristal partido de basalto con borde escarchado
	for y: int in range(-r, r + 1):
		var hw: int = r - absi(y)
		_cell(Vector2(CENTER.x - float(hw), CENTER.y + float(y)), Vector2(float(hw * 2 + 1), 1.0), basalt)
		if hw <= 2 or absi(y) == r:
			_cell(Vector2(CENTER.x - float(hw), CENTER.y + float(y)), Vector2(float(hw * 2 + 1), 1.0), ice)
		else:
			_cell(Vector2(CENTER.x - float(hw), CENTER.y + float(y)), Vector2(2.0, 1.0), ice)
			_cell(Vector2(CENTER.x + float(hw - 1), CENTER.y + float(y)), Vector2(2.0, 1.0), frost)
	# Puntas de escarcha cruzadas
	for i: int in range(4):
		var a: float = float(i) * TAU / 4.0 + PI * 0.25
		_px_line(CENTER + Vector2(cos(a), sin(a)) * 6.0, CENTER + Vector2(cos(a), sin(a)) * float(r + 2), ice, 1.0)
	# La nevera, con la junta de la puerta alumbrando
	var beat: bool = sin(anim_time * 8.0) > 0.0
	_cell(CENTER + Vector2(-6.0, -10.0), Vector2(12.0, 20.0), dark)
	_cell(CENTER + Vector2(-5.0, -9.0), Vector2(10.0, 18.0), Color("#A9ADA2"))
	_cell(CENTER + Vector2(-5.0, -3.0), Vector2(10.0, 1.0), basalt)
	_cell(CENTER + Vector2(3.0, -8.0), Vector2(1.0, 16.0), Color.WHITE if beat else frost)
	_cell(CENTER + Vector2(1.0, -1.0), Vector2(1.0, 4.0), basalt)
	# Copos de ceniza y chispas
	for i: int in range(8):
		var t: float = fposmod(anim_time * 1.1 + float(i) * 0.13, 1.0)
		var sx: float = CENTER.x + 16.0 - t * 32.0
		var sy: float = CENTER.y - 14.0 + t * 28.0 + sin(float(i) * 2.1) * 6.0
		_cell(Vector2(sx, sy), Vector2.ONE, ember if i % 3 == 0 else ice)


# 9: Vías Anegadas - Rueda ferroviaria con raíles cruzados y semáforo parpadeante
func _draw_rails_emblem(sc: float) -> void:
	var dark := Color("#081418")
	var steel := Color("#7E8A94")
	var rust := Color("#8B5434")
	var sig := Color("#6FC2A8")
	var amber := Color("#E8B85A")
	var r: int = int(roundf(16.0 * sc))
	_px_circle(CENTER, r + 4, dark, true)
	# Raíles en aspa
	_px_line(CENTER + Vector2(-14.0, -10.0) * sc, CENTER + Vector2(14.0, 10.0) * sc, rust, 3.0)
	_px_line(CENTER + Vector2(-14.0, -10.0) * sc, CENTER + Vector2(14.0, 10.0) * sc, steel, 1.0)
	_px_line(CENTER + Vector2(-14.0, 10.0) * sc, CENTER + Vector2(14.0, -10.0) * sc, rust, 3.0)
	_px_line(CENTER + Vector2(-14.0, 10.0) * sc, CENTER + Vector2(14.0, -10.0) * sc, steel, 1.0)
	# Aro de rueda ferroviaria girando despacio
	_px_circle(CENTER, r - 3, steel, false)
	var spin: float = anim_time * 0.9
	for i: int in range(6):
		var a: float = spin + float(i) * TAU / 6.0
		_px_line(CENTER, CENTER + Vector2(cos(a), sin(a)) * float(r - 4), rust, 1.0)
	# Lente de semáforo parpadeante en el centro
	var blink: bool = int(anim_time * 6.0) % 3 != 0
	_px_circle(CENTER, 4, dark, true)
	_px_circle(CENTER, 3, sig if blink else amber, true)
	_cell(CENTER - Vector2.ONE, Vector2.ONE, Color("#E8FFF8"))


# 11: Dunas de Vidrio - Un rayo clavado en la arena que se vuelve vidrio
func _draw_dunes_emblem(sc: float) -> void:
	var dark := Color("#2C1824")
	var sand := Color("#D9AB90")
	var glass := Color("#4FD8C8")
	var white := Color("#E0FFF8")
	var r: int = int(roundf(17.0 * sc))
	_px_circle(CENTER, r + 3, dark, true)
	_px_circle(CENTER, r + 2, sand, false)
	for y: int in range(6, r + 1):
		var half: float = sqrt(float(r * r - y * y))
		_cell(CENTER + Vector2(-half, float(y)), Vector2(half * 2.0, 1.0), sand if y < 9 else sand.darkened(0.25))
	var pts: Array[Vector2] = [Vector2(2, -14), Vector2(-4, -6), Vector2(3, -3), Vector2(-2, 5), Vector2(1, 11)]
	for i: int in range(4):
		_px_line(CENTER + pts[i] * sc, CENTER + pts[i + 1] * sc, glass, 3.0)
		_px_line(CENTER + pts[i] * sc, CENTER + pts[i + 1] * sc, white, 1.0)
	_px_line(CENTER + pts[2] * sc, CENTER + Vector2(9.0, 1.0) * sc, glass, 1.0)
	_px_line(CENTER + pts[1] * sc, CENTER + Vector2(-10.0, -3.0) * sc, glass, 1.0)
	for i: int in range(7):
		var t: float = fposmod(anim_time * 0.8 + float(i) / 7.0, 1.0)
		_cell(CENTER + Vector2(float(i * 5 - 15), 6.0 - t * 18.0) * sc, Vector2.ONE, white if i % 2 == 0 else glass)


# 12: Colmena de Ámbar - Celdilla que se llena y una abeja que da vueltas sin preguntar
func _draw_hive_emblem(sc: float) -> void:
	var dark := Color("#241004")
	var wax := Color("#D9A441")
	var honey := Color("#F0930C")
	var gold := Color("#FFD66A")
	var r: float = roundf(17.0 * sc)
	var level: float = sin(anim_time * 1.6) * 0.35
	for pass_i: int in range(3):
		var rr: float = r + 3.0 - float(pass_i) * 2.0
		var col: Color = [dark, wax, dark][pass_i]
		for x: int in range(-int(rr), int(rr) + 1):
			var tall: float = roundf(rr * 1.12 - absf(float(x)) * 0.56)
			_cell(CENTER + Vector2(float(x), -tall), Vector2(1.0, tall * 2.0 + 1.0), col)
			if pass_i == 2:
				var top: float = maxf(-tall, roundf(rr * level + sin(float(x) * 0.5 + anim_time * 3.0)))
				_cell(CENTER + Vector2(float(x), top), Vector2(1.0, tall - top + 1.0), honey)
				_cell(CENTER + Vector2(float(x), top), Vector2(1.0, 1.0), gold)
	var a: float = anim_time * 2.6
	var bee: Vector2 = CENTER + Vector2(cos(a) * 9.0, sin(a * 2.0) * 5.0) * sc
	_cell(bee - Vector2(3.0, 1.0), Vector2(6.0, 4.0), gold)
	_cell(bee - Vector2(2.0, 1.0), Vector2(1.0, 4.0), dark)
	_cell(bee + Vector2(1.0, -1.0), Vector2(1.0, 4.0), dark)
	_cell(bee + Vector2(-2.0, -4.0 if int(anim_time * 18.0) % 2 == 0 else -2.0), Vector2(3.0, 2.0), Color("#FFF4D0"))


# 13: Archivo sin Fondo - Libro abierto que pasa página y nunca llega a la última
func _draw_archive_emblem(sc: float) -> void:
	var dark := Color("#10122A")
	var paper := Color("#E6D8B4")
	var shade := Color("#A89478")
	var ink := Color("#3C4A8C")
	var cover := Color("#8C3040")
	var w: float = roundf(17.0 * sc)
	var h: float = roundf(12.0 * sc)
	_px_circle(CENTER, int(w) + 5, dark, true)
	_px_circle(CENTER, int(w) + 4, Color("#FFCF80"), false)
	_cell(CENTER + Vector2(-w, -h + 2.0), Vector2(w * 2.0 + 1.0, h * 2.0), cover)
	for s: int in [-1, 1]:
		for x: int in range(1, int(w) - 1):
			var lift: float = roundf(sin(float(x) / w * PI) * 2.0)
			_cell(CENTER + Vector2(float(s * x), -h - lift + 2.0), Vector2(1.0, h * 2.0 - 2.0), paper if s < 0 or x > 2 else shade)
			if x > 2 and x < int(w) - 4:
				for row: int in range(4):
					if (x * 3 + row * 5) % 7 != 0:
						_cell(CENTER + Vector2(float(s * x), -h - lift + 5.0 + float(row) * 4.0 * sc), Vector2.ONE, ink)
	# Hoja en el aire
	var t: float = fposmod(anim_time * 0.9, 1.0)
	var tip := Vector2(cos(t * PI) * w * 0.9, -h - sin(t * PI) * 9.0 * sc)
	for i: int in range(int(h * 2.0) - 3):
		_px_line(CENTER + Vector2(0.0, -h + 2.0 + float(i)), CENTER + tip + Vector2(0.0, 2.0 + float(i)), Color("#FFF8E2") if i > 0 else shade, 1.0)
	_cell(CENTER + Vector2(0.0, -h + 1.0), Vector2(1.0, h * 2.0 - 1.0), shade)


# 10: Bajar a la caverna - Arco de roca y peldaños hacia la oscuridad con motas del bioma madre
func _draw_cave_emblem(sc: float) -> void:
	var dark := Color("#07060C")
	var rock_dk := Color("#2B2736")
	var rock_hi := Color("#6D667D")
	var r: int = int(roundf(17.0 * sc))
	_px_circle(CENTER, r + 3, dark, true)
	_px_circle(CENTER, r, rock_dk, true)
	_px_circle(CENTER, r, rock_hi, false)
	# Boca negra en arco
	_px_circle(CENTER + Vector2(0.0, 2.0), r - 5, dark, true)
	# Escalones descendiendo hacia el fondo
	for i: int in range(5):
		var w_step: float = float(14 - i * 2) * sc
		var sy: float = CENTER.y + (float(i) * 2.6 - 2.0) * sc
		var col: Color = rock_hi.darkened(float(i) * 0.16)
		_cell(Vector2(CENTER.x - w_step * 0.5, sy), Vector2(w_step, 2.0), col)
	# Destellos de mineral / esporas del color de acento de la zona madre
	for i: int in range(6):
		var a: float = float(i) * TAU / 6.0 + anim_time * 0.7
		var p: Vector2 = CENTER + Vector2(cos(a), sin(a)) * float(r - 2)
		var lit: bool = (int(anim_time * 5.0) + i) % 2 == 0
		_cell(p, Vector2(2.0, 2.0) if lit else Vector2.ONE, accent if lit else accent.darkened(0.35))
