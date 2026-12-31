extends RefCounted

# Marcos de panel: tamaños límite, copia por llamada, caché, tiempo, márgenes y costuras.

const A := preload("res://src/render/panel_frame_art.gd")
const ORNAMENTS: Dictionary[String, Vector2i] = {
	"crest": Vector2i(64, 16), "corner": Vector2i(18, 18), "tesla": Vector2i(12, 18),
	"divider": Vector2i(80, 7), "rivet": Vector2i(5, 5),
}
const FIRST_USE_MS: float = 5.0

var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_test_time()
	_test_copies()
	_test_margins()
	_test_limits()
	_test_seams()
	_test_colors()
	_test_ornaments()
	_test_cache_cap()
	await _test_draw(tree)


func _makers() -> Dictionary[String, Callable]:
	var out: Dictionary[String, Callable] = {}
	for state: int in range(4):
		for primary: bool in [false, true]:
			for variant: int in range(4):
				for compact: bool in [false, true]:
					out["btn%d%d%s%s" % [state, variant, primary, compact]] = A.button_box.bind(state, variant, primary, compact)
		for selected: bool in [false, true]:
			out["tab%d%s" % [state, selected]] = A.tab_box.bind(state, selected)
	out["panel"] = A.panel_box.bind(Color("#42f5e6"))
	out["sub"] = A.sub_box.bind(Color("#42f5e6"))
	out["slot"] = A.slot_box.bind(Color("#b46bff"), false)
	out["slot_lit"] = A.slot_box.bind(Color("#b46bff"), true)
	out["field"] = A.field_box.bind(false)
	out["field_on"] = A.field_box.bind(true)
	out["tip"] = A.tooltip_box.bind(Color("#b46bff"))
	return out


func _image(sb: StyleBox) -> Image:
	return (sb as StyleBoxTexture).texture.get_image()


# Primer uso con la caché vacía; se queda lo mejor de tres para que un tirón del PC no cuente.
func _test_time() -> void:
	var makers: Dictionary[String, Callable] = _makers()
	for id: String in ["crest", "corner", "goo_a", "goo_b", "goo_c", "tesla", "divider", "rivet"]:
		makers["orn_" + id] = A.ornament.bind(id)
	var worst: float = 0.0
	var who: String = ""
	for name: String in makers:
		var best: float = INF
		for i: int in range(3):
			A._boxes.clear()
			A._ornaments.clear()
			var t0: int = Time.get_ticks_usec()
			makers[name].call()
			best = minf(best, float(Time.get_ticks_usec() - t0) / 1000.0)
		if best > worst:
			worst = best
			who = name
	print("  panel_frame: peor primer uso %.2f ms (%s)" % [worst, who])
	_check.call(worst < FIRST_USE_MS, "Panel frames: cada textura nace en menos de 5 ms (%s: %.2f)" % [who, worst])


func _test_copies() -> void:
	var makers: Dictionary[String, Callable] = _makers()
	var ok_type: bool = true
	var ok_copy: bool = true
	var ok_tex: bool = true
	for name: String in makers:
		var a: StyleBoxTexture = makers[name].call() as StyleBoxTexture
		var b: StyleBoxTexture = makers[name].call() as StyleBoxTexture
		ok_type = ok_type and a != null and b != null
		if a == null or b == null:
			continue
		ok_tex = ok_tex and a.texture == b.texture
		var before: float = b.content_margin_left
		a.content_margin_left = 99.0
		var c: StyleBoxTexture = makers[name].call() as StyleBoxTexture
		ok_copy = ok_copy and a != b and b.content_margin_left == before and c.content_margin_left == before
	_check.call(ok_type, "Panel frames: todo es StyleBoxTexture")
	_check.call(ok_copy, "Panel frames: cada llamada da su propia caja")
	_check.call(ok_tex, "Panel frames: la textura se comparte")
	_check.call(A.ornament("crest") == A.ornament("crest"), "Panel frames: los adornos se guardan")
	_check.call(_image(A.button_box(-3, -1)).get_data() == _image(A.button_box(0, 3)).get_data(), "Panel frames: estado y variante fuera de rango no fallan")


func _test_margins() -> void:
	var compact: StyleBox = A.button_box(0, 0, false, true)
	var full: StyleBox = A.button_box(0, 0, false, false)
	_check.call(compact.content_margin_left == 5.0 and compact.content_margin_right == 5.0 and compact.content_margin_top == 1.0 and compact.content_margin_bottom == 1.0, "Panel frames: margen compacto 5/1")
	_check.call(full.content_margin_left == 7.0 and full.content_margin_right == 7.0 and full.content_margin_top == 3.0 and full.content_margin_bottom == 3.0, "Panel frames: margen normal 7/3")
	var p: StyleBoxTexture = A.panel_box() as StyleBoxTexture
	var out: float = 0.0
	for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		out = maxf(out, p.get_expand_margin(side))
	_check.call(out > 0.0 and out <= 6.0, "Panel frames: el marco grande asoma como mucho 6 px")
	var im: Image = p.texture.get_image()
	_check.call(im.get_pixel(im.get_width() / 2, im.get_height() / 2).a >= 0.96, "Panel frames: fondo del panel casi opaco")


# Las esquinas caben en el tamaño más pequeño admitido.
func _test_limits() -> void:
	var ok: bool = true
	for state: int in range(4):
		for variant: int in range(4):
			for primary: bool in [false, true]:
				ok = ok and _fits(A.button_box(state, variant, primary, true), Vector2(14.0, 13.0))
				ok = ok and _fits(A.button_box(state, variant, primary, false), Vector2(20.0, 20.0))
		for selected: bool in [false, true]:
			ok = ok and _fits(A.tab_box(state, selected), Vector2(14.0, 14.0))
	ok = ok and _fits(A.slot_box(), Vector2(12.0, 12.0)) and _fits(A.field_box(), Vector2(12.0, 12.0))
	ok = ok and _fits(A.sub_box(), Vector2(12.0, 12.0)) and _fits(A.panel_box(), Vector2(16.0, 16.0))
	_check.call(ok, "Panel frames: las esquinas caben en los tamaños mínimos")
	var small: bool = true
	var makers: Dictionary[String, Callable] = _makers()
	for name: String in makers:
		var s: Vector2 = (makers[name].call() as StyleBoxTexture).texture.get_size()
		small = small and s.x <= 80.0 and s.y <= 80.0
	_check.call(small, "Panel frames: texturas pequeñas")


func _fits(sb: StyleBox, s: Vector2) -> bool:
	var t: StyleBoxTexture = sb as StyleBoxTexture
	var w: float = s.x + t.expand_margin_left + t.expand_margin_right
	var h: float = s.y + t.expand_margin_top + t.expand_margin_bottom
	return t.texture_margin_left + t.texture_margin_right <= w and t.texture_margin_top + t.texture_margin_bottom <= h


# Lo que se estira es liso a lo largo; lo que se repite empieza y acaba igual.
func _test_seams() -> void:
	var makers: Dictionary[String, Callable] = _makers()
	var bad: String = ""
	for name: String in makers:
		var sb: StyleBoxTexture = makers[name].call() as StyleBoxTexture
		var im: Image = sb.texture.get_image()
		var x0: int = int(sb.texture_margin_left)
		var x1: int = im.get_width() - int(sb.texture_margin_right) - 1
		var y0: int = int(sb.texture_margin_top)
		var y1: int = im.get_height() - int(sb.texture_margin_bottom) - 1
		var tile_h: bool = sb.axis_stretch_horizontal == StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		var tile_v: bool = sb.axis_stretch_vertical == StyleBoxTexture.AXIS_STRETCH_MODE_TILE
		var center := Rect2i(x0, y0, x1 - x0 + 1, y1 - y0 + 1)
		for y: int in range(im.get_height()):
			var xs: Array = [x1] if tile_h else range(x0 + 1, x1 + 1)
			for x: int in xs:
				if not (tile_h and center.has_point(Vector2i(x, y))) and im.get_pixel(x, y) != im.get_pixel(x0, y):
					bad = name + " h"
		for x: int in range(im.get_width()):
			var ys: Array = [y1] if tile_v else range(y0 + 1, y1 + 1)
			for y: int in ys:
				if not (tile_v and center.has_point(Vector2i(x, y))) and im.get_pixel(x, y) != im.get_pixel(x, y0):
					bad = name + " v"
		if name.begins_with("btn"):
			for y: int in range(y0, y1 + 1):
				for x: int in range(x0, x1 + 1):
					if im.get_pixel(x, y) != im.get_pixel(x0, y0):
						bad = name + " centro"
	_check.call(bad == "", "Panel frames: tramos centrales sin costura y centro limpio (%s)" % bad)


func _test_colors() -> void:
	var mid := func(sb: StyleBox) -> Color:
		var im: Image = _image(sb)
		return im.get_pixel(im.get_width() / 2, im.get_height() / 2)
	var dark: bool = true
	var distinct: bool = true
	for compact: bool in [false, true]:
		for primary: bool in [false, true]:
			var seen: Array[PackedByteArray] = []
			for state: int in range(4):
				var sb: StyleBox = A.button_box(state, 0, primary, compact)
				dark = dark and (mid.call(sb) as Color).get_luminance() < 0.2
				var data: PackedByteArray = _image(sb).get_data()
				distinct = distinct and not seen.has(data)
				seen.append(data)
			var looks: Array[PackedByteArray] = []
			for variant: int in range(4):
				var data: PackedByteArray = _image(A.button_box(0, variant, primary, compact)).get_data()
				distinct = distinct and not looks.has(data)
				looks.append(data)
	_check.call(dark, "Panel frames: el centro de los botones es oscuro")
	_check.call(distinct, "Panel frames: estados y variantes se distinguen")
	var rarity := Color("#4d9bff")
	var slot: Image = _image(A.slot_box(rarity))
	_check.call(slot.get_pixel(6, 0).is_equal_approx(Color(rarity, 1.0)), "Panel frames: la casilla enseña el color de rareza tal cual")
	var a: Image = _image(A.panel_box(Color.RED))
	var b: Image = _image(A.panel_box(Color.BLUE))
	_check.call(a.get_pixel(12, 4) != b.get_pixel(12, 4) and a.get_pixel(12, 1) == b.get_pixel(12, 1), "Panel frames: el acento tiñe el filete y no el hierro")


func _test_ornaments() -> void:
	var ok: bool = true
	for id: String in ORNAMENTS:
		ok = ok and Vector2i(A.ornament(id).get_size()) == ORNAMENTS[id]
	_check.call(ok, "Panel frames: medidas de los adornos")
	var goo: bool = true
	for id: String in ["goo_a", "goo_b", "goo_c"]:
		var im: Image = A.ornament(id).get_image()
		goo = goo and im.get_width() >= 20 and im.get_width() <= 44 and im.get_pixel(im.get_width() / 2, 0).a > 0.0
	_check.call(goo, "Panel frames: los pegotes cuelgan del borde de arriba")
	var corner: Image = A.ornament("corner").get_image()
	_check.call(corner.get_used_rect().position.x >= 2 and corner.get_used_rect().position.y >= 2, "Panel frames: el esquinero asoma 5 px como mucho")


func _test_cache_cap() -> void:
	for i: int in range(A.CACHE_MAX + 40):
		A.slot_box(Color8(i % 256, i / 256, 7))
	_check.call(A._boxes.size() <= A.CACHE_MAX, "Panel frames: la caché tiene tope")
	A._boxes.clear()


func _test_draw(tree: SceneTree) -> void:
	var holder := Control.new()
	tree.root.add_child(holder)
	for s: Vector2 in [Vector2(1, 1), Vector2(14, 13), Vector2(574, 292)]:
		for sb: StyleBox in [A.panel_box(), A.button_box(1, 2, true, true), A.button_box(), A.tab_box(0, true), A.slot_box(), A.tooltip_box()]:
			var p := Panel.new()
			p.size = s
			p.add_theme_stylebox_override("panel", sb)
			holder.add_child(p)
	await tree.process_frame
	await tree.process_frame
	_check.call(holder.get_child_count() == 18, "Panel frames: se dibujan a cualquier tamaño")
	holder.free()
