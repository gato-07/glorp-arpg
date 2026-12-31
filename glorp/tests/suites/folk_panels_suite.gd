extends RefCounted
## Paneles de los vecinos: jerarquía de botones, textos enteros, dibujo en reposo y cuadro de diálogo.

const LEVEL := UiTheme.ButtonLevel

var _tree: SceneTree = null
var _check: Callable
var _hud: HUD = null


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	var probe: NetProbe = NetProbe.boot(tree, 111, "Ana")
	await tree.process_frame
	_hud = probe.world().get("_hud") as HUD
	GameState.level = 12
	GameState.shards = 1450
	_test_kit()
	_test_dialog_frame()
	await _test_panels()
	await _test_dialog()
	_hud.call("_close_all_panels")


func _test_kit() -> void:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(120.0, 22.0)
	btn.text = "Comprar"
	FolkPanelKit.skin(btn, LEVEL.IMPORTANT)
	var before: StyleBox = btn.get_theme_stylebox("normal")
	btn.text = "Comprar por 24"
	FolkPanelKit.skin(btn, LEVEL.IMPORTANT)
	_check.call(btn.get_theme_stylebox("normal") == before, "El marco no cambia al cambiar el texto")
	FolkPanelKit.skin(btn, LEVEL.NORMAL)
	_check.call(btn.get_theme_stylebox("normal") != before, "Cambiar de nivel sí cambia el marco")
	btn.free()
	var a: StyleBox = FolkPanelKit.row_box(Color.RED, Color.BLACK, true, 5, 3)
	_check.call(a == FolkPanelKit.row_box(Color.RED, Color.BLACK, true, 5, 3), "Las filas iguales comparten fondo")
	_check.call(a != FolkPanelKit.row_box(Color.RED, Color.BLACK, false, 5, 3), "La fila elegida se distingue")
	for i: int in range(400):
		FolkPanelKit.row_box(Color8(i % 256, int(i / 256.0), 9), Color.BLACK)
	_check.call(FolkPanelKit._rows.size() <= 193, "La memoria de filas tiene tope")


func _test_dialog_frame() -> void:
	var size := Vector2i(DialogBox.BOX)
	var seen: Dictionary = {}
	for id: String in ["merchant", "trainer", "cook", "juan"]:
		var bg: Color = DialogBox.BOX_BG.get(id, Color.BLACK)
		var tex: Texture2D = DialogFrameArt.box(size, id, NpcSpeechStrip.accent(id), bg, DialogBox.PORTRAIT, DialogBox.RULE)
		_check.call(tex == DialogFrameArt.box(size, id, NpcSpeechStrip.accent(id), bg, DialogBox.PORTRAIT, DialogBox.RULE), "Marco de diálogo guardado: " + id)
		seen[tex.get_image().get_data().hex_encode().hash()] = true
	_check.call(seen.size() == 4, "Cada personaje tiene su marco de diálogo")


func _test_panels() -> void:
	var panels: Dictionary = {
		"tienda": _hud.shop_panel, "maestra": _hud.trainer_panel, "encargos": _hud.quest_panel,
		"diario": _hud.quest_journal_panel, "códice": _hud.codex_panel, "cocina": _hud.meal_panel,
		"tragaperras": _hud.slot_machine_panel, "sala": _hud.room_panel,
	}
	for title: String in panels:
		var p: Control = panels[title]
		_hud.call("_open_panel", p)
		for i: int in range(3):
			await _tree.process_frame
		_check.call(p.visible, "Abre: " + title)
		var strong: int = 0
		for b: Button in _buttons(p):
			var fx: PanelButtonFx = PanelButtonFx.of(b)
			var level: int = fx.level if fx != null else LEVEL.QUIET
			strong += int(level == LEVEL.IMPORTANT)
			if level == LEVEL.IMPORTANT:
				_check.call(b.size.y >= 20.0, "%s: «%s» tiene alto para su marco" % [title, b.text])
			if b.text.length() <= 2:
				_check.call(level != LEVEL.IMPORTANT, "%s: «%s» no compite con la acción principal" % [title, b.text])
			var w: float = b.get_theme_font("font").get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
			_check.call(w <= b.size.x, "%s: «%s» cabe en su botón" % [title, b.text])
			_check.call(fx == null or fx.is_resting(), "%s: «%s» quieto en reposo" % [title, b.text])
		_check.call(strong <= 2, "%s: como mucho dos botones importantes (%d)" % [title, strong])
		_check.call(Rect2(0, 0, 640, 360).encloses(p.get_global_rect()), "%s: dentro de la pantalla %s" % [title, p.get_global_rect()])


func _buttons(root: Node) -> Array[Button]:
	var out: Array[Button] = []
	for n: Node in root.find_children("*", "Button", true, false):
		if (n as Button).is_visible_in_tree():
			out.append(n)
	return out


func _test_dialog() -> void:
	_hud.call("_close_all_panels")
	var box: DialogBox = _hud.dialog_box
	box.open("trainer")
	await _tree.process_frame
	_check.call(box.visible, "Abre el diálogo")
	for i: int in range(40):
		if box._choosing():
			break
		box.advance()
	_check.call(box._choosing(), "El diálogo llega a las opciones")
	for b: Button in box._buttons:
		if b.visible:
			_check.call(Rect2(8, 8, DialogBox.BOX.x - 16.0, DialogBox.BOX.y - 16.0).encloses(b.get_rect()), "Opción dentro del marco: " + b.text)
	var font: Font = box._text_label.get_theme_font("font")
	var px: int = box._text_label.get_theme_font_size("font_size")
	var tall: Array[String] = []
	var pages: int = 0
	for id: String in ["merchant", "trainer", "cook", "juan"]:
		for moment: Variant in NpcDialogue.LINES[id].values():
			for line: Variant in (moment as Array if moment is Array else []):
				for page: String in DialogBox.paginate(str(line)):
					pages += 1
					if font.get_multiline_string_size(page, HORIZONTAL_ALIGNMENT_LEFT, DialogBox.TEXT_W, px).y > 46.0:
						tall.append(page)
	_check.call(pages > 20 and tall.is_empty(), "Todas las páginas caben en el cuadro (%d): %s" % [pages, tall])
	var player: Node2D = _tree.get_first_node_in_group("player") as Node2D
	for id: String in ["merchant", "trainer", "cook", "juan"]:
		for side: Vector2 in [Vector2(0, 26), Vector2(26, 6), Vector2(-26, 6)]:
			box.close_panel()
			box.open(id)
			if box._npc == null:
				_check.call(false, "No está en el bastión: " + id)
				break
			player.global_position = box._npc.global_position + side
			(player.get_viewport().get_camera_2d()).reset_smoothing()
			(player.get_viewport().get_camera_2d()).force_update_scroll()
			await _tree.process_frame
			box._place()
			var head: Vector2 = box._npc_screen()
			var hero: Vector2 = box.get_viewport().get_canvas_transform() * player.global_position
			var r := Rect2(box.position, DialogBox.BOX)
			_check.call(Rect2(0, 0, 640, 360).encloses(r), "Diálogo en pantalla: %s %s" % [id, r])
			_check.call(not r.has_point(head), "El diálogo no tapa a quien habla: %s %s %s" % [id, head, r])
			_check.call(not r.has_point(hero - Vector2(0, 14)), "El diálogo no tapa al héroe: %s %s %s" % [id, hero, r])
	_check.call(DialogBox.TEXT_X >= float(DialogBox.PORTRAIT.end.x) + 8.0, "El texto no pisa el retrato")
	_check.call(DialogBox.TEXT_X + DialogBox.TEXT_W <= DialogBox.BOX.x - 8.0, "El texto no pisa el borde")
	box.close_panel()
