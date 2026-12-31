extends RefCounted
## Pruebas de arte de Moraga, sus muebles de cocina y los iconos de ingredientes y platos.


func run(_tree: SceneTree, check: Callable) -> void:
	_test_moraga_anims(check)
	_test_moraga_portrait(check)
	_test_moraga_lounge(check)
	_test_kitchen_props(check)
	_test_meal_icons(check)
	_test_unknown_ids(check)


func _test_moraga_anims(check: Callable) -> void:
	check.call(MoragaArt.has_sprite("npc_moraga"), "MoragaArt registra npc_moraga")
	var base_size: Vector2i = Vector2i.ZERO
	var base_foot_y: int = -1
	var base_foot_row: PackedByteArray = PackedByteArray()

	for anim: String in MoragaArt.ANIMS:
		var expected_n: int = int(MoragaArt.ANIMS[anim])
		var frames: Array[Image] = MoragaArt.build_animation("npc_moraga", anim)
		check.call(frames.size() == expected_n, "npc_moraga/%s tiene %d fotogramas" % [anim, expected_n])

		var unique: Dictionary = {}
		var all_same_size: bool = true
		var feet_steady: bool = true
		var no_clip: bool = true

		for i: int in range(frames.size()):
			var img: Image = frames[i]
			unique[hash(img.get_data())] = true
			if base_size == Vector2i.ZERO:
				base_size = img.get_size()
			all_same_size = all_same_size and img.get_size() == base_size
			no_clip = no_clip and _not_clipped(img)

			var b: Rect2i = _opaque_bounds(img)
			var foot_y: int = b.end.y - 1
			if base_foot_y < 0:
				base_foot_y = foot_y
			# Los pies se apoyan en la misma fila inferior en todas las animaciones.
			var row_sig: PackedByteArray = _row_slice(img, foot_y - 1)
			if base_foot_row.is_empty():
				base_foot_row = row_sig
			if foot_y != base_foot_y or row_sig != base_foot_row:
				feet_steady = false

		check.call(all_same_size, "npc_moraga/%s conserva tamaño de lienzo" % anim)
		check.call(feet_steady, "npc_moraga/%s mantiene pies apoyados y sin salto" % anim)
		check.call(no_clip, "npc_moraga/%s no recorta contra el borde" % anim)
		check.call(unique.size() >= mini(expected_n, 6), "npc_moraga/%s anima (%d fotogramas distintos)" % [anim, unique.size()])

	# Pies apoyados cerca del borde inferior y centrados horizontalmente.
	var idle0: Image = MoragaArt.build_animation("npc_moraga", "idle")[0]
	var foot_rect: Rect2i = _row_bounds(idle0, base_foot_y - 1)
	var foot_cx: float = float(foot_rect.position.x + foot_rect.end.x - 1) * 0.5
	check.call(base_foot_y >= base_size.y - 3 and base_foot_y <= base_size.y - 2, "Pies de Moraga apoyados en el borde inferior (y=%d/%d)" % [base_foot_y, base_size.y])
	check.call(absf(foot_cx - float(base_size.x) * 0.5) <= 2.0, "Pies de Moraga centrados (cx=%.1f)" % foot_cx)

	# Mancha gris romana rayada presente en lo alto de la cabeza y frente blanca sobre ojos.
	var patch_px: int = _count_patch_pixels(idle0, Rect2i(18, 8, 13, 6))
	var stripe_px: int = _count_color(idle0, Rect2i(18, 8, 13, 6), MoragaArt.PATCH_STRIPE)
	var white_px: int = _count_white_fur(idle0, Rect2i(18, 12, 13, 4))
	check.call(patch_px >= 6 and stripe_px >= 2, "Sprite de Moraga muestra mancha gris rayada en la cabeza (%d gris, %d raya)" % [patch_px, stripe_px])
	check.call(white_px >= 6, "Sprite de Moraga mantiene frente blanca sobre los ojos (%d px)" % white_px)

	# Mancha centrada en la cabeza, gris cálido y cola con el mismo atigrado en todos los fotogramas.
	check.call(_tabby_is_centred(idle0, Rect2i(17, 8, 15, 6), 24), "Mancha del sprite centrada en la cabeza")
	var warm: bool = true
	for c: Color in MoragaArt.PATCH + [MoragaArt.PATCH_STRIPE, MoragaArt.PATCH_STRIPE_SOFT]:
		warm = warm and c.r > c.g and c.g > c.b and c.s < 0.4
	check.call(warm, "El gris de la mancha es cálido")
	for anim: String in MoragaArt.ANIMS:
		var tail_ok: bool = true
		for img: Image in MoragaArt.build_animation("npc_moraga", anim):
			var tail: Rect2i = Rect2i(4, 20, 13, 20)
			tail_ok = tail_ok and _count_patch_pixels(img, tail) >= 8 and _count_color(img, tail, MoragaArt.PATCH_STRIPE) >= 4
		check.call(tail_ok, "La cola de Moraga lleva el atigrado en %s" % anim)

	# Determinismo entre llamadas.
	var idle0_b: Image = MoragaArt.build_animation("npc_moraga", "idle")[0]
	check.call(idle0.get_data() == idle0_b.get_data(), "npc_moraga es determinista")


func _test_moraga_portrait(check: Callable) -> void:
	var idle_unique: Dictionary = {}
	var talk_differs: int = 0
	var all_72: bool = true

	for f: int in range(24):
		var p_idle: Image = MoragaArt.build_portrait(f, false)
		var p_talk: Image = MoragaArt.build_portrait(f, true)
		all_72 = all_72 and p_idle.get_size() == Vector2i(72, 72) and p_talk.get_size() == Vector2i(72, 72)
		idle_unique[hash(p_idle.get_data())] = true
		if p_idle.get_data() != p_talk.get_data():
			talk_differs += 1

	check.call(all_72, "Retrato de Moraga siempre mide 72x72 en los 24 fotogramas")
	check.call(idle_unique.size() >= 10, "Retrato de Moraga anima en 24 fotogramas (%d distintos)" % idle_unique.size())
	check.call(talk_differs >= 12, "Retrato de Moraga abre la boca al hablar (%d/24 distintos)" % talk_differs)

	# Parpadeo visible entre fotograma 0 y fotograma 8.
	var p0: Image = MoragaArt.build_portrait(0, false)
	var p8: Image = MoragaArt.build_portrait(8, false)
	check.call(p0.get_data() != p8.get_data(), "Retrato de Moraga parpadea")
	check.call(NpcArt.build_portrait("cook", 1, true).get_data() == MoragaArt.build_portrait(1, true).get_data(), "NpcArt delega el retrato de cook a MoragaArt")

	# Mancha gris rayada en lo alto de la cabeza y frente blanca sobre los ojos en el retrato.
	var p_patch: int = _count_patch_pixels(p0, Rect2i(24, 19, 25, 11))
	var p_stripe: int = _count_color(p0, Rect2i(24, 19, 25, 11), MoragaArt.PATCH_STRIPE)
	var p_forehead_white: int = _count_white_fur(p0, Rect2i(24, 28, 24, 3))
	check.call(p_patch >= 35 and p_stripe >= 10, "Retrato muestra manchita gris con rayas oscuras (%d gris, %d raya)" % [p_patch, p_stripe])
	check.call(_tabby_is_centred(p0, Rect2i(22, 19, 29, 11), 36), "Mancha del retrato centrada en la cabeza")
	check.call(p_forehead_white >= 20, "Retrato mantiene la frente blanca sobre los ojos (%d px)" % p_forehead_white)


func _test_moraga_lounge(check: Callable) -> void:
	var first: Dictionary = {}
	for anim: String in MoragaLoungeArt.ANIMS:
		var info: Dictionary = MoragaLoungeArt.ANIMS[anim]
		var unique: Dictionary = {}
		var fits: bool = true
		for f: int in range(int(info["frames"])):
			var img: Image = MoragaLoungeArt.build(anim, f)
			var used: Rect2i = _opaque_bounds(img)
			fits = fits and img.get_size() == MoragaLoungeArt.SIZE and used.size.x >= 100 and used.position.y > 0 and used.position.x > 0 and used.end.x < img.get_width()
			unique[hash(img.get_data())] = true
		check.call(fits, "Moraga recostado cabe en su lienzo (%s)" % anim)
		check.call(unique.size() >= 6, "Moraga recostado se mueve (%s: %d)" % [anim, unique.size()])
		first[hash(MoragaLoungeArt.build(anim, int(info["frames"]) / 2).get_data())] = true
	check.call(first.size() == MoragaLoungeArt.ANIMS.size(), "Cada animación de Moraga es distinta")
	check.call(MoragaLoungeArt.frame("no_existe", 0) == MoragaLoungeArt.frame("calm", 0), "Una animación desconocida cae a la de reposo")


func _test_kitchen_props(check: Callable) -> void:
	var expected: Dictionary = {
		"prop_stove": {"frames": 6, "size": Vector2i(52, 48)},
		"prop_pantry": {"frames": 1, "size": Vector2i(40, 46)},
		"prop_kitchen_board": {"frames": 1, "size": Vector2i(32, 34)},
		"prop_round_table": {"frames": 1, "size": Vector2i(60, 38)},
		"prop_stool": {"frames": 1, "size": Vector2i(14, 12)},
	}
	for id: String in expected:
		check.call(MoragaArt.has_sprite(id), "MoragaArt registra %s" % id)
		var spec: Dictionary = expected[id] as Dictionary
		var frames: Array[Image] = MoragaArt.build_animation(id, "idle")
		check.call(frames.size() == int(spec["frames"]), "%s tiene %d fotogramas" % [id, int(spec["frames"])])
		var unique: Dictionary = {}
		var no_clip: bool = true
		var grounded: bool = true
		for img: Image in frames:
			unique[hash(img.get_data())] = true
			check.call(img.get_size() == (spec["size"] as Vector2i), "%s mide %s" % [id, str(spec["size"])])
			no_clip = no_clip and _not_clipped(img)
			var b: Rect2i = _opaque_bounds(img)
			var cx: float = float(b.position.x + b.end.x - 1) * 0.5
			grounded = grounded and (b.end.y - 1 >= img.get_height() - 3) and absf(cx - float(img.get_width()) * 0.5) <= 2.5
		check.call(no_clip, "%s no se recorta contra el borde" % id)
		check.call(grounded, "%s apoya centrado en el borde inferior" % id)
		if int(spec["frames"]) > 1:
			check.call(unique.size() == int(spec["frames"]), "%s anima todos sus fotogramas (%d)" % [id, unique.size()])


func _test_meal_icons(check: Callable) -> void:
	var ing_hashes: Dictionary = {}
	for entry: Dictionary in MealCatalog.INGREDIENTS:
		var id: String = str(entry["id"])
		check.call(MealArt.has_icon(id), "MealArt tiene ingrediente %s" % id)
		var img: Image = MealArt.build_icon(id)
		check.call(img.get_size() == Vector2i(MealArt.ING_SIZE, MealArt.ING_SIZE), "%s mide 24x24" % id)
		check.call(_opaque_count(img) >= 40, "%s no está vacío" % id)
		check.call(_not_clipped(img), "%s no se recorta contra el borde" % id)
		ing_hashes[hash(img.get_data())] = true
	check.call(ing_hashes.size() == MealCatalog.INGREDIENTS.size(), "Los %d ingredientes son todos distintos" % MealCatalog.INGREDIENTS.size())

	var dish_ids: Array[String] = []
	for recipe: Dictionary in MealCatalog.RECIPES:
		dish_ids.append(str(recipe["id"]))
	dish_ids.append(MealCatalog.HOUSE_DISH)

	var dish_hashes: Dictionary = {}
	for id: String in dish_ids:
		check.call(MealArt.has_icon(id), "MealArt tiene plato %s" % id)
		var img: Image = MealArt.build_icon(id)
		check.call(img.get_size() == Vector2i(MealArt.DISH_SIZE, MealArt.DISH_SIZE), "%s mide 32x32" % id)
		check.call(_opaque_count(img) >= 80, "%s no está vacío" % id)
		check.call(_not_clipped(img), "%s no se recorta contra el borde" % id)
		dish_hashes[hash(img.get_data())] = true
	check.call(dish_hashes.size() == dish_ids.size(), "Los %d platos son todos distintos" % dish_ids.size())

	# Integración con PixelArtFactory sin errores.
	var tex_ing: Texture2D = PixelArtFactory.get_item_icon("ing_egg")
	var tex_dish: Texture2D = PixelArtFactory.get_item_icon("dish_omelette")
	check.call(tex_ing != null and tex_ing.get_size() == Vector2(24, 24), "PixelArtFactory sirve ing_egg 24x24")
	check.call(tex_dish != null and tex_dish.get_size() == Vector2(32, 32), "PixelArtFactory sirve dish_omelette 32x32")


func _test_unknown_ids(check: Callable) -> void:
	for bad_id: String in ["", "ing_inventado", "dish_inventado", "algo_raro"]:
		check.call(not MealArt.has_icon(bad_id), "MealArt.has_icon('%s') es falso" % bad_id)
		var img: Image = MealArt.build_icon(bad_id)
		check.call(img != null and img.get_width() > 0 and img.get_height() > 0, "MealArt.build_icon('%s') no falla" % bad_id)

	check.call(not MoragaArt.has_sprite("prop_inexistente"), "MoragaArt.has_sprite falso para id desconocido")
	var fallback: Image = MoragaArt.build_sprite("prop_inexistente")
	check.call(fallback != null and fallback.get_width() > 0, "MoragaArt.build_sprite con id desconocido no falla")
	var fallback_anim: Array[Image] = MoragaArt.build_animation("npc_moraga", "anim_inexistente")
	check.call(fallback_anim.size() == int(MoragaArt.ANIMS["idle"]), "Animación desconocida de Moraga cae a idle sin error")


# --- Utilidades de inspección de píxeles -------------------------------------

func _opaque_bounds(img: Image) -> Rect2i:
	var min_x: int = img.get_width()
	var min_y: int = img.get_height()
	var max_x: int = -1
	var max_y: int = -1
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.5:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


func _row_bounds(img: Image, y: int) -> Rect2i:
	var min_x: int = img.get_width()
	var max_x: int = -1
	for x: int in range(img.get_width()):
		if img.get_pixel(x, y).a > 0.5:
			min_x = mini(min_x, x)
			max_x = maxi(max_x, x)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, y, max_x - min_x + 1, 1)


func _row_slice(img: Image, y: int) -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	for x: int in range(img.get_width()):
		var c: Color = img.get_pixel(x, y)
		out.append(1 if c.a > 0.5 else 0)
	return out


func _not_clipped(img: Image) -> bool:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for x: int in range(w):
		if img.get_pixel(x, 0).a > 0.5 or img.get_pixel(x, h - 1).a > 0.5:
			return false
	for y: int in range(h):
		if img.get_pixel(0, y).a > 0.5 or img.get_pixel(w - 1, y).a > 0.5:
			return false
	return true


func _opaque_count(img: Image) -> int:
	var count: int = 0
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			if img.get_pixel(x, y).a > 0.5:
				count += 1
	return count


func _count_patch_pixels(img: Image, rect: Rect2i) -> int:
	var n: int = 0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			for pc: Color in MoragaArt.PATCH:
				if c.is_equal_approx(pc):
					n += 1
					break
	return n


## La silueta de la mancha (gris y rayas) es simétrica respecto a la columna cx.
func _tabby_is_centred(img: Image, rect: Rect2i, cx: int) -> bool:
	var tabby: Array[Color] = MoragaArt.PATCH.duplicate()
	tabby.append_array([MoragaArt.PATCH_STRIPE, MoragaArt.PATCH_STRIPE_SOFT])
	var total: int = 0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var here: bool = tabby.any(func(c: Color) -> bool: return c.is_equal_approx(img.get_pixel(x, y)))
			var there: bool = tabby.any(func(c: Color) -> bool: return c.is_equal_approx(img.get_pixel(2 * cx - x, y)))
			if here != there:
				return false
			total += int(here)
	return total > 0


func _count_color(img: Image, rect: Rect2i, target: Color) -> int:
	var n: int = 0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			if img.get_pixel(x, y).is_equal_approx(target):
				n += 1
	return n


func _count_white_fur(img: Image, rect: Rect2i) -> int:
	var n: int = 0
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.5 and c.get_luminance() > 0.78:
				n += 1
	return n
