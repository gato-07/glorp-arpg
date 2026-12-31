extends RefCounted

# Pruebas de UpdatePanel y su integración en TitleScreen con doble inyectado de Updater.


class _FakeUpdater:
	extends Node

	signal changed()

	var state: int = Updater.State.IDLE
	var version_current: String = "0.2.0"
	var latest_data: Dictionary = {}
	var update_available: bool = false
	var dl_progress: float = 0.0
	var err_msg: String = ""
	var installable: bool = true
	var auto_on: bool = true
	var updated_ver: String = ""
	var calls: Array[String] = []

	func current_version() -> String:
		return version_current

	func latest() -> Dictionary:
		return latest_data

	func has_update() -> bool:
		return update_available

	func progress() -> float:
		return dl_progress

	func error_text() -> String:
		return err_msg

	func can_install() -> bool:
		return installable

	func check(manual: bool = true) -> void:
		calls.append("check:%s" % str(manual))

	func download() -> void:
		calls.append("download")

	func cancel() -> void:
		calls.append("cancel")

	func install() -> void:
		calls.append("install")

	func open_page() -> void:
		calls.append("open_page")

	func auto_check() -> bool:
		return auto_on

	func set_auto_check(on: bool) -> void:
		auto_on = on
		calls.append("set_auto_check:%s" % str(on))

	func just_updated() -> String:
		return updated_ver

	func notify() -> void:
		changed.emit()


var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	await _test_panel_states(tree)
	await _test_title_integration(tree)


func _visible_texts(node: Node, out: Array[String]) -> Array[String]:
	if node is Control and not (node as Control).is_visible_in_tree():
		return out
	if node is Label:
		var t: String = (node as Label).text
		if t != "":
			out.append(t)
	elif node is RichTextLabel:
		var rt: String = (node as RichTextLabel).text
		if rt != "":
			out.append(rt)
	for c: Node in node.get_children():
		_visible_texts(c, out)
	return out


func _action_buttons(panel: UpdatePanel) -> Array[Button]:
	var row: HBoxContainer = panel.get("_actions_row") as HBoxContainer
	var res: Array[Button] = []
	if row == null or not row.is_visible_in_tree():
		return res
	for c: Node in row.get_children():
		if c is Button and (c as Button).is_visible_in_tree():
			res.append(c as Button)
	return res


func _button_labels(buttons: Array[Button]) -> Array[String]:
	var res: Array[String] = []
	for b: Button in buttons:
		res.append(b.text)
	return res


func _find_button(buttons: Array[Button], label: String) -> Button:
	for b: Button in buttons:
		if b.text == label:
			return b
	return null


func _check_bounds(panel: UpdatePanel, tag: String) -> void:
	var screen := Rect2(0.0, 0.0, 640.0, 360.0)
	var prect: Rect2 = panel.get_global_rect()
	_check.call(screen.encloses(prect), "%s: panel dentro de 640x360 (%s)" % [tag, str(prect)])
	_check.call(prect.size.x <= 380.0 and prect.size.y <= 250.0, "%s: panel dentro de 380x250 (%s)" % [tag, str(prect.size)])
	var expanded: Rect2 = prect.grow(1.0)
	for child: Node in panel.find_children("*", "Control", true, false):
		var c: Control = child as Control
		if not c.is_visible_in_tree() or c.size.x <= 0.0 or c.size.y <= 0.0:
			continue
		if c.get_parent() == panel and c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue # adornos de esquinas
		var crect: Rect2 = c.get_global_rect()
		if not expanded.encloses(crect):
			_check.call(false, "%s: hijo %s se sale del panel (%s vs %s)" % [tag, c.name, str(crect), str(prect)])
			return
	_check.call(true, "%s: todos los controles dentro del panel" % tag)


func _press_action(tree: SceneTree, action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	tree.root.push_input(ev)


func _test_panel_states(tree: SceneTree) -> void:
	var fake := _FakeUpdater.new()
	tree.root.add_child(fake)

	var panel := UpdatePanel.new()
	panel.updater_ref = fake
	tree.root.add_child(panel)
	await tree.process_frame

	var close_count: Array[int] = [0]
	panel.closed.connect(func() -> void: close_count[0] += 1)

	# Mientras está oculto, la señal changed no refresca
	fake.state = Updater.State.CHECKING
	fake.notify()
	_check.call(int(panel.get("_last_state")) == Updater.State.IDLE, "Oculto: changed no refresca mientras no está visible")

	# IDLE
	fake.state = Updater.State.IDLE
	panel.open_panel()
	await tree.process_frame
	var texts: Array[String] = _visible_texts(panel, [])
	var btns: Array[Button] = _action_buttons(panel)
	_check.call(texts.has("Versión 0.2.0"), "IDLE: muestra versión actual")
	_check.call(_button_labels(btns) == ["Buscar actualizaciones"], "IDLE: botón Buscar actualizaciones")
	_check.call(tree.root.gui_get_focus_owner() == btns[0], "IDLE: foco inicial en botón principal")
	_check_bounds(panel, "IDLE")
	fake.calls.clear()
	btns[0].pressed.emit()
	_check.call(fake.calls == ["check:true"], "IDLE: Buscar actualizaciones llama a check(true)")

	# UP_TO_DATE (vía señal changed estando visible)
	fake.state = Updater.State.UP_TO_DATE
	fake.notify()
	await tree.process_frame
	texts = _visible_texts(panel, [])
	btns = _action_buttons(panel)
	_check.call(texts.has("Tienes la última versión (0.2.0)"), "UP_TO_DATE: muestra texto de última versión")
	_check.call(_button_labels(btns) == ["Buscar actualizaciones"], "UP_TO_DATE: botón Buscar actualizaciones")
	_check_bounds(panel, "UP_TO_DATE")

	# CHECKING
	fake.state = Updater.State.CHECKING
	fake.notify()
	await tree.process_frame
	texts = _visible_texts(panel, [])
	btns = _action_buttons(panel)
	_check.call(texts.has("Buscando actualizaciones…"), "CHECKING: muestra texto buscando")
	_check.call(btns.is_empty(), "CHECKING: sin botones de acción")
	_check_bounds(panel, "CHECKING")

	# AVAILABLE con can_install() == true y BBCode/Markdown
	fake.state = Updater.State.AVAILABLE
	fake.update_available = true
	fake.installable = true
	fake.latest_data = {
		"version": "0.3.0",
		"notes": "## Novedades\n- **Nuevo jefe** en `Forja`\n- Literal [b]negrita[/b] y [img]res://icon.svg[/img]",
		"size": int(24.5 * 1048576.0),
		"date": "2026-12-27",
		"page": "https://example.invalid/v0.3.0",
	}
	fake.notify()
	await tree.process_frame
	texts = _visible_texts(panel, [])
	btns = _action_buttons(panel)
	var rtl: RichTextLabel = panel.get("_notes_rtl") as RichTextLabel
	_check.call(texts.has("Versión 0.3.0 disponible"), "AVAILABLE: titular de versión disponible")
	_check.call(texts.has("Tienes la 0.2.0 · 24.5 MB · 2026-12-27"), "AVAILABLE: subtítulo versión/tamaño/fecha (%s)" % str(texts))
	_check.call(not rtl.bbcode_enabled, "AVAILABLE: RichTextLabel con BBCode desactivado")
	_check.call(rtl.text.contains("Novedades") and rtl.text.contains("• Nuevo jefe en Forja"), "AVAILABLE: limpia Markdown básico")
	_check.call(not rtl.text.contains("**") and not rtl.text.contains("##") and not rtl.text.contains("`"), "AVAILABLE: quita **, # y `")
	_check.call(rtl.text.contains("[b]negrita[/b]") and rtl.text.contains("[img]res://icon.svg[/img]"), "AVAILABLE: [b] e [img] salen literales")
	_check.call(_button_labels(btns) == ["Actualizar", "Ahora no"], "AVAILABLE (auto): botones Actualizar y Ahora no")
	_check.call(tree.root.gui_get_focus_owner() == btns[0], "AVAILABLE: foco en Actualizar")
	_check_bounds(panel, "AVAILABLE auto")
	fake.calls.clear()
	btns[0].pressed.emit()
	_check.call(fake.calls == ["download"], "AVAILABLE: Actualizar llama a download()")
	var before_close: int = close_count[0]
	_find_button(btns, "Ahora no").pressed.emit()
	_check.call(not panel.visible and close_count[0] == before_close + 1, "AVAILABLE: Ahora no cierra el panel")

	# AVAILABLE con can_install() == false
	fake.installable = false
	panel.open_panel()
	await tree.process_frame
	texts = _visible_texts(panel, [])
	btns = _action_buttons(panel)
	var has_manual_hint: bool = false
	for t: String in texts:
		if t.to_lower().contains("mano"):
			has_manual_hint = true
	var hint_lbl: Label = panel.get("_hint_lbl") as Label
	_check.call(has_manual_hint and hint_lbl.size.y >= 8.0, "AVAILABLE (manual): explica que hay que instalar a mano con altura visible (%s)" % str(hint_lbl.size))
	_check.call(_button_labels(btns) == ["Abrir página de descarga", "Ahora no"], "AVAILABLE (manual): botones Abrir página y Ahora no")
	fake.calls.clear()
	btns[0].pressed.emit()
	_check.call(fake.calls == ["open_page"], "AVAILABLE (manual): llama a open_page()")
	_check_bounds(panel, "AVAILABLE manual")

	# Estrés: notas de >4000 caracteres y versión muy larga
	fake.latest_data = {
		"version": "0.99.1234567890-beta-edicion-larguisima-sin-espacios-20261227",
		"notes": ("- **Punto largo** con [b]etiqueta[/b] y texto repetido de prueba sin fin.\n").repeat(65) + "X".repeat(200),
		"size": 128 * 1048576,
		"date": "2026-12-27",
		"page": "https://example.invalid/long",
	}
	fake.notify()
	await tree.process_frame
	await tree.process_frame
	_check.call(rtl.text.length() >= 4000, "Estrés: notas de >=4000 caracteres (%d)" % rtl.text.length())
	_check_bounds(panel, "AVAILABLE estrés 4000 chars + versión larga")

	# DOWNLOADING
	fake.state = Updater.State.DOWNLOADING
	fake.dl_progress = 0.42
	fake.latest_data["size"] = 50 * 1048576
	fake.notify()
	await tree.process_frame
	texts = _visible_texts(panel, [])
	btns = _action_buttons(panel)
	var pbar: ProgressBar = panel.get("_progress_bar") as ProgressBar
	var plbl: Label = panel.get("_progress_lbl") as Label
	_check.call(is_equal_approx(pbar.value, 42.0), "DOWNLOADING: barra al 42%")
	_check.call(plbl.text.contains("42 %") and plbl.text.contains("MB"), "DOWNLOADING: muestra %% y MB (%s)" % plbl.text)
	_check.call(_button_labels(btns) == ["Cancelar"], "DOWNLOADING: botón Cancelar")
	_check_bounds(panel, "DOWNLOADING")
	fake.calls.clear()
	panel.close_panel()
	_check.call(not panel.visible and fake.calls.is_empty(), "DOWNLOADING: cerrar panel NO cancela la descarga")
	panel.open_panel()
	await tree.process_frame
	btns = _action_buttons(panel)
	btns[0].pressed.emit()
	_check.call(fake.calls == ["cancel"], "DOWNLOADING: Cancelar llama a cancel()")

	# READY
	fake.state = Updater.State.READY
	fake.notify()
	await tree.process_frame
	texts = _visible_texts(panel, [])
	btns = _action_buttons(panel)
	_check.call(texts.has("Lista para instalar. El juego se cerrará y se abrirá actualizado."), "READY: muestra mensaje de reinicio")
	_check.call(_button_labels(btns) == ["Instalar y reiniciar", "Más tarde"], "READY: botones Instalar y reiniciar / Más tarde")
	_check.call(tree.root.gui_get_focus_owner() == btns[0], "READY: foco en Instalar y reiniciar")
	fake.calls.clear()
	btns[0].pressed.emit()
	_check.call(fake.calls == ["install"], "READY: Instalar y reiniciar llama a install()")
	_check_bounds(panel, "READY")

	# Casilla auto_check
	var cb: CheckBox = panel.get("_auto_check_box") as CheckBox
	_check.call(cb.is_visible_in_tree() and cb.text == "Buscar al iniciar el juego" and cb.button_pressed, "Casilla: visible y marcada")
	fake.calls.clear()
	cb.button_pressed = false
	_check.call(fake.calls == ["set_auto_check:false"] and not fake.auto_on, "Casilla: llama a set_auto_check(false)")

	# INSTALLING: sin botones, sin casilla y no se cierra
	fake.state = Updater.State.INSTALLING
	fake.notify()
	await tree.process_frame
	texts = _visible_texts(panel, [])
	btns = _action_buttons(panel)
	_check.call(texts.has("Instalando…"), "INSTALLING: muestra Instalando…")
	_check.call(btns.is_empty(), "INSTALLING: sin botones de acción")
	_check.call(not cb.is_visible_in_tree(), "INSTALLING: sin casilla inferior")
	_check.call(not (panel.get("_close_btn") as Button).visible, "INSTALLING: sin botón de cierre")
	before_close = close_count[0]
	panel.close_panel()
	_check.call(panel.visible and close_count[0] == before_close, "INSTALLING: close_panel() no cierra ni emite closed")
	_check_bounds(panel, "INSTALLING")

	# FAILED con has_update() == true
	fake.state = Updater.State.FAILED
	fake.update_available = true
	fake.err_msg = "Se cortó la descarga por tiempo de espera."
	fake.notify()
	await tree.process_frame
	texts = _visible_texts(panel, [])
	btns = _action_buttons(panel)
	var msg_lbl: Label = panel.get("_message_lbl") as Label
	var err_col: Color = msg_lbl.get_theme_color("font_color")
	_check.call(texts.has(fake.err_msg) and msg_lbl.size.y >= 8.0 and err_col.r > err_col.g + 0.2, "FAILED (con update): muestra error visible en color de error")
	_check.call(_button_labels(btns) == ["Reintentar", "Abrir página de descarga"], "FAILED (con update): botones Reintentar y Abrir página")
	fake.calls.clear()
	_find_button(btns, "Reintentar").pressed.emit()
	_find_button(btns, "Abrir página de descarga").pressed.emit()
	_check.call(fake.calls == ["download", "open_page"], "FAILED (con update): Reintentar->download, Abrir->open_page")
	_check_bounds(panel, "FAILED con update")

	# FAILED con has_update() == false
	fake.update_available = false
	fake.err_msg = "No hay conexión con GitHub."
	fake.notify()
	await tree.process_frame
	btns = _action_buttons(panel)
	_check.call(_button_labels(btns) == ["Reintentar"], "FAILED (sin update): solo Reintentar")
	fake.calls.clear()
	btns[0].pressed.emit()
	_check.call(fake.calls == ["check:true"], "FAILED (sin update): Reintentar llama a check(true)")
	_check_bounds(panel, "FAILED sin update")

	panel.free()
	fake.free()
	await tree.process_frame


func _test_title_integration(tree: SceneTree) -> void:
	var fake := _FakeUpdater.new()
	fake.updated_ver = "0.2.0"
	TitleScreen.intro_seen = true # sin presentación
	tree.root.add_child(fake)

	var title: TitleScreen = (load("res://src/ui/title_screen.tscn") as PackedScene).instantiate() as TitleScreen
	title.updater_ref = fake
	tree.root.add_child(title)
	await tree.process_frame
	await tree.process_frame

	# No llama a check() al arrancar
	var called_check: bool = false
	for c: String in fake.calls:
		if c.begins_with("check:"):
			called_check = true
	_check.call(not called_check, "Título: no llama a check() al arrancar")

	# Aviso de recién actualizado
	var banner: Control = title.get("_updated_banner") as Control
	_check.call(banner != null and is_instance_valid(banner), "Título: crea aviso de versión recién actualizada")
	if banner != null and is_instance_valid(banner):
		var btexts: Array[String] = _visible_texts(banner, [])
		_check.call(btexts.has("¡GLORP actualizado a la versión 0.2.0!"), "Título: texto del aviso post-actualización")
		_check.call(Rect2(0.0, 0.0, 640.0, 360.0).encloses(banner.get_global_rect()), "Título: aviso dentro de 640x360")

	# Botón discreto de versión en _menu
	var badge: BaseButton = title.get("_version_badge") as BaseButton
	var logo: Control = title.get("_logo") as Control
	var menu_list: VBoxContainer = null
	for c: Node in title._menu.get_children():
		if c is VBoxContainer:
			menu_list = c as VBoxContainer
	_check.call(badge != null and badge.get_parent() == title._menu, "Título: botón de versión vive dentro de _menu")
	_check.call(str(badge.get("text")) == "v0.2.0" and not bool(badge.get("highlight")), "Título: muestra v0.2.0 discreto sin aviso")
	_check.call(Rect2(0.0, 0.0, 640.0, 360.0).encloses(badge.get_global_rect()), "Título: badge dentro de 640x360")
	_check.call(not badge.get_global_rect().intersects(menu_list.get_global_rect()), "Título: badge no tapa el menú")
	_check.call(not badge.get_global_rect().intersects(logo.get_global_rect()), "Título: badge no tapa el logo")

	# Foco con teclado: el menú conserva su orden y el último llega al badge
	var first_item: Control = menu_list.get_child(0) as Control
	var last_item: Control = menu_list.get_child(menu_list.get_child_count() - 1) as Control
	_check.call(tree.root.gui_get_focus_owner() == first_item, "Título: el foco sigue empezando en el primer botón del menú")
	_check.call(last_item.get_node_or_null(last_item.focus_neighbor_bottom) == badge, "Título: el badge es alcanzable por teclado desde el menú")
	_check.call(badge.get_node_or_null(badge.focus_neighbor_top) == last_item, "Título: desde el badge se vuelve al menú")

	# Estados con actualización disponible
	fake.update_available = true
	fake.state = Updater.State.AVAILABLE
	fake.latest_data = {"version": "0.3.0", "notes": "- Mejora", "size": 10 * 1048576, "date": "2026-12-27"}
	fake.notify()
	await tree.process_frame
	_check.call(str(badge.get("text")) == "¡Versión 0.3.0 disponible!" and bool(badge.get("highlight")), "Título: aviso visible en AVAILABLE")
	_check.call(Rect2(0.0, 0.0, 640.0, 360.0).encloses(badge.get_global_rect()), "Título: aviso dentro de 640x360")
	_check.call(not badge.get_global_rect().intersects(menu_list.get_global_rect()), "Título: aviso no tapa el menú")
	_check.call(not badge.get_global_rect().intersects(logo.get_global_rect()), "Título: aviso no tapa el logo")

	fake.state = Updater.State.DOWNLOADING
	fake.dl_progress = 0.42
	fake.notify()
	_check.call(str(badge.get("text")) == "Descargando… 42 %", "Título: badge muestra Descargando… 42 %")

	fake.state = Updater.State.READY
	fake.notify()
	_check.call(str(badge.get("text")) == "Actualización lista", "Título: badge muestra Actualización lista")

	# Abrir modal desde badge y probar Esc en estado normal y en INSTALLING
	var up: UpdatePanel = title.get("_update_panel") as UpdatePanel
	badge.pressed.emit()
	await tree.process_frame
	_check.call(up.visible and (title.get("_modal_backdrop") as Control).visible, "Título: pulsar el badge abre UpdatePanel como modal")
	_press_action(tree, "pause")
	await tree.process_frame
	_check.call(not up.visible and not (title.get("_modal_backdrop") as Control).visible, "Título: Esc cierra UpdatePanel en estado normal")

	badge.pressed.emit()
	await tree.process_frame
	fake.state = Updater.State.INSTALLING
	fake.notify()
	await tree.process_frame
	_press_action(tree, "pause")
	await tree.process_frame
	_check.call(up.visible and (title.get("_modal_backdrop") as Control).visible, "Título: Esc NO cierra UpdatePanel en INSTALLING")

	title.free()
	fake.free()
	await tree.process_frame
