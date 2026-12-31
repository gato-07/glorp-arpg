extends RefCounted

# Portada: presentación, transiciones interrumpibles, botones con marco, paneles y sonidos.

const SCREEN := Rect2(0.0, 0.0, 640.0, 360.0)
const SFX: Array[String] = ["ui_start", "ui_hover", "ui_press", "ui_back", "ui_open", "ui_play", "ui_goo", "ui_gate"]

var _check: Callable
var _tree: SceneTree


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_tree = tree
	var seen: bool = TitleScreen.intro_seen
	var moves: bool = CameraDirector.is_enabled()
	var extra: bool = SkillKeys._extra
	_test_sounds()
	await _test_intro()
	await _test_intro_devices()
	await _test_interruptions()
	await _test_focus_and_buttons()
	await _test_modals()
	CameraDirector._enabled = 0 # sin guardar el ajuste
	await _test_still()
	CameraDirector._enabled = 1 if moves else 0
	SkillKeys._extra = extra
	TitleScreen.intro_seen = seen


func _open_title(intro: bool) -> TitleScreen:
	TitleScreen.intro_seen = not intro
	var title: TitleScreen = (load("res://src/ui/title_screen.tscn") as PackedScene).instantiate() as TitleScreen
	_tree.root.add_child(title)
	await _tree.process_frame
	await _tree.process_frame
	return title


func _close(title: TitleScreen) -> void:
	title.free()
	await _tree.process_frame


func _wait(seconds: float) -> void:
	await _tree.create_timer(seconds).timeout


func _send(ev: InputEvent, pressed: bool) -> void:
	ev.set("pressed", pressed)
	_tree.root.push_input(ev)


func _key(code: Key) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	return ev


func _mouse(button: MouseButton, at: Vector2) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.position = at
	ev.global_position = at
	return ev


func _pad(button: JoyButton) -> InputEventJoypadButton:
	var ev := InputEventJoypadButton.new()
	ev.button_index = button
	return ev


func _screens(title: TitleScreen) -> Array[bool]:
	return [title._menu.visible, title.select_screen.visible, title.create_screen.visible]


# Pantalla asentada: solo ella, opaca, sin piezas a medio camino ni telón.
func _settled(title: TitleScreen, screen: Control, tag: String) -> void:
	var alone: bool = true
	for s: Control in [title._menu, title.select_screen, title.create_screen]:
		alone = alone and s.visible == (s == screen)
	_check.call(alone, "%s: solo queda la pantalla pedida (%s)" % [tag, str(_screens(title))])
	_check.call(title._wipe.cover == 0.0 and not title._wipe.visible, "%s: el telón se ha ido" % tag)
	_check.call(is_equal_approx(screen.modulate.a, 1.0) and is_equal_approx(title._enter, 1.0), "%s: opaca y en su sitio" % tag)
	var loose: int = 0
	for n: Node in screen.find_children("*", "Control", true, false):
		var c: Control = n as Control
		if c.offset_transform_enabled and not (c is TitleButton and c.has_focus()):
			loose += 1
	_check.call(loose == 0, "%s: ninguna pieza desplazada (%d)" % [tag, loose])
	_check.call(screen.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_INHERITED and screen.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_INHERITED, "%s: recibe ratón y teclado" % tag)


func _test_sounds() -> void:
	var sizes: Dictionary = {}
	for id: String in SFX:
		var s: AudioStreamWAV = SoundManager.get_stream(id)
		var peak: int = 0
		for i: int in range(s.data.size() / 2):
			peak = maxi(peak, absi(s.data.decode_s16(i * 2)))
		_check.call(SoundManager.has_sfx(id) and s.data.size() > 1000 and peak > 1500 and peak < 30000, "Sonido %s: existe y no recorta (pico %d)" % [id, peak])
		sizes[s.data.size()] = true
	_check.call(sizes.size() == SFX.size(), "Sonidos: todos distintos")
	_check.call(SoundManager.get_stream("ui_hover").get_length() < 0.08, "Sonidos: el roce es brevísimo")


func _test_intro() -> void:
	var muted: bool = SoundManager.muted
	var title: TitleScreen = await _open_title(true)
	_check.call(title._intro != null and not title._menu.visible, "Presentación: sale al arrancar, sin menú")
	_check.call(title._intro._label.text == "Pulsa un botón para continuar" and title._intro._label.is_visible_in_tree(), "Presentación: enseña el texto")
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(300.0, 200.0)
	motion.relative = Vector2(5.0, 2.0)
	_tree.root.push_input(motion)
	_send(_key(KEY_A), false)
	_send(_mouse(MOUSE_BUTTON_LEFT, Vector2(320.0, 250.0)), false)
	_send(_mouse(MOUSE_BUTTON_WHEEL_DOWN, Vector2(320.0, 250.0)), true)
	var echo: InputEventKey = _key(KEY_A)
	echo.echo = true
	_send(echo, true)
	_check.call(title._intro != null and not title._intro_leaving, "Presentación: ni mover, ni soltar, ni la rueda, ni repetir avanzan")
	_send(_key(KEY_M), true)
	_send(_key(KEY_M), false)
	_check.call(SoundManager.muted != muted and not title._intro_leaving, "Presentación: M silencia y no avanza")
	SoundManager.set_muted(muted)

	# Intro avanza, pero no pulsa además el primer botón del menú
	var hits: Array[int] = [0]
	for b: TitleButton in title._menu_buttons:
		b.pressed.connect(func() -> void: hits[0] += 1)
	_send(_key(KEY_ENTER), true)
	_send(_key(KEY_ENTER), false)
	await _tree.process_frame
	_check.call(title._intro_leaving and title._menu.visible and TitleScreen.intro_seen, "Presentación: Intro lleva al menú")
	await _wait(0.75)
	_check.call(hits[0] == 0 and title._current == title._menu and not title._modal_backdrop.visible, "Presentación: la pulsación no activa el menú")
	_check.call(title._intro == null and title._logo.modulate.a == 1.0, "Presentación: se retira sin restos")
	_check.call(_tree.root.gui_get_focus_owner() == title._menu_buttons[0], "Presentación: el foco queda en el primer botón")
	_settled(title, title._menu, "Presentación -> menú")
	await _close(title)

	title = await _open_title(false)
	_check.call(title._intro == null and title._menu.visible, "Vuelta del mundo: directo al menú")
	await _close(title)


func _test_intro_devices() -> void:
	var title: TitleScreen = await _open_title(true)
	_send(_pad(JOY_BUTTON_A), true)
	_send(_pad(JOY_BUTTON_A), false)
	_check.call(title._intro_leaving, "Presentación: vale el mando")
	await _close(title)
	title = await _open_title(true)
	# El clic cae justo donde estará «Salir»
	var at: Vector2 = title._menu_buttons[-1].get_global_rect().get_center()
	var hits: Array[int] = [0]
	for b: TitleButton in title._menu_buttons:
		b.pressed.connect(func() -> void: hits[0] += 1)
	_send(_mouse(MOUSE_BUTTON_LEFT, at), true)
	await _tree.process_frame
	_send(_mouse(MOUSE_BUTTON_LEFT, at), false)
	await _wait(0.1)
	_check.call(title._intro_leaving and hits[0] == 0, "Presentación: vale el clic y no pulsa lo que hay debajo")
	# Irse a otra pantalla antes de que acabe
	title.show_select()
	_check.call(title._intro == null, "Presentación: interrumpirla la retira")
	await _wait(0.8)
	_settled(title, title.select_screen, "Presentación interrumpida")
	await _close(title)


func _test_interruptions() -> void:
	var title: TitleScreen = await _open_title(false)
	await _wait(0.6)
	var t0: int = Time.get_ticks_msec()
	title.show_select()
	await title._swap.finished
	_check.call(Time.get_ticks_msec() - t0 < 720, "Transición corta (%d ms)" % (Time.get_ticks_msec() - t0))
	_check.call(TitleScreen.COVER_TIME + TitleScreen.REVEAL_TIME <= 0.6, "Transición de 0,6 s como mucho")
	_settled(title, title.select_screen, "Menú -> selección")

	# Arrepentirse a medio tapar: la que se veía vuelve sin saltos
	title.show_menu()
	await _wait(0.08)
	var half: float = title._wipe.cover
	_check.call(half > 0.0 and half < 1.0 and title.select_screen.visible and title.select_screen.mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED, "A medio tapar: la que se va sigue a la vista y no oye clics (%.2f)" % half)
	title.show_select()
	_check.call(title._wipe.cover <= half + 0.01, "A medio tapar: el telón sigue desde donde estaba")
	await _wait(0.7)
	_settled(title, title.select_screen, "Ida y vuelta")

	# Interrumpir en cada punto, encadenando destinos
	for pause: float in [0.0, 0.05, 0.15, 0.27, 0.40]:
		title.show_create()
		await _wait(pause)
		title.show_menu()
		await _wait(pause)
		title.show_select()
		await _wait(pause)
		title.show_create()
		await _wait(0.75)
		_settled(title, title.create_screen, "Cadena cada %.2f s" % pause)

	# Botón de volver del mando: primero la historia, luego la pantalla
	title.create_screen._open_story()
	await _tree.process_frame
	await _tree.process_frame
	_send(_pad(JOY_BUTTON_B), true)
	_send(_pad(JOY_BUTTON_B), false)
	_check.call(title._current == title.create_screen and not (title.create_screen.get_node("OriginStoryPanel") as Control).visible, "Mando: volver cierra antes la historia")

	_send(_pad(JOY_BUTTON_B), true)
	_send(_pad(JOY_BUTTON_B), false)
	_check.call(title._current == title.select_screen, "Mando: con la historia cerrada, volver cambia de pantalla")
	await _wait(0.7)

	# A pulsa el botón con foco
	title.show_menu()
	await _wait(0.7)
	for x: TitleButton in title._menu_buttons:
		if x.text == "Jugar":
			x.grab_focus()
	_send(_pad(JOY_BUTTON_A), true)
	_send(_pad(JOY_BUTTON_A), false)
	_check.call(title._current == title.select_screen, "Mando: A pulsa el botón con foco")
	await _wait(0.7)

	# Esc funciona a mitad de una transición
	title.show_select()
	await _wait(0.1)
	_send(_key(KEY_ESCAPE), true)
	_send(_key(KEY_ESCAPE), false)
	_check.call(title._current == title._menu, "Esc a media transición no se pierde")
	await _wait(0.75)
	_settled(title, title._menu, "Esc a media transición")
	_check.call(title.get_child_count() < 20, "Sin nodos acumulados (%d)" % title.get_child_count())
	await _close(title)
	_check.call(not _pad(JOY_BUTTON_A).is_action("ui_accept") and not _pad(JOY_BUTTON_B).is_action("ui_cancel"), "Mando: al salir de la portada, A y B quedan como estaban")


func _test_focus_and_buttons() -> void:
	var title: TitleScreen = await _open_title(false)
	await _wait(0.6)
	var b: Array[TitleButton] = title._menu_buttons
	for i: int in range(b.size()):
		var r: Rect2 = b[i].get_global_rect()
		_check.call(SCREEN.encloses(r) and r.position.x > 340.0, "Menú: «%s» en el lateral (%s)" % [b[i].text, str(r)])
		_check.call(r.size.y == b[i].custom_minimum_size.y and absf(float(title._rail.joints[i]) - r.get_center().y) <= 1.0, "Menú: «%s» encaja en su collarín (%s)" % [b[i].text, str(r.size)])
		_check.call(i == 0 or not r.intersects(b[i - 1].get_global_rect()), "Menú: «%s» no pisa al anterior" % b[i].text)
	_check.call(not title._logo.get_global_rect().intersects((b[0].get_parent() as Control).get_global_rect()), "Menú: el logotipo no toca los botones")

	# Doble Intro en «Jugar»: una sola activación por pulsación y un solo destino
	var play: TitleButton = b[0]
	for x: TitleButton in b:
		if x.text == "Jugar":
			play = x
	var hits: Array[int] = [0]
	play.pressed.connect(func() -> void: hits[0] += 1)
	play.grab_focus()
	_send(_key(KEY_ENTER), true)
	_send(_key(KEY_ENTER), false)
	_check.call(hits[0] == 1 and title._current == title.select_screen, "Jugar: una pulsación, una activación")
	var at: Vector2 = play.get_global_rect().get_center()
	_send(_mouse(MOUSE_BUTTON_LEFT, at), true)
	_send(_mouse(MOUSE_BUTTON_LEFT, at), false)
	_check.call(hits[0] == 1, "Jugar: el botón que se va no repite")
	await _wait(0.7)
	title.show_menu()
	await _wait(0.7)
	_check.call((_tree.root.gui_get_focus_owner() as Button).text == "Jugar", "Menú: al volver, el foco sigue donde estaba")

	# El foco que mueve el programa no suena; el del jugador, sí y sin ráfaga
	TitleButton._nav_ms = -100000
	TitleButton._tick_ms = -100000
	_check.call(not TitleButton.tick(), "Roce: callado si nadie ha tocado nada")
	TitleButton.note_input(_key(KEY_ENTER))
	_check.call(not TitleButton.user_is_navigating(), "Roce: pulsar Intro no es navegar")
	var down: InputEventKey = _key(KEY_DOWN)
	down.pressed = true
	TitleButton.note_input(down)
	_check.call(TitleButton.tick() and not TitleButton.tick(), "Roce: suena una vez por paso")

	# Estados distinguibles
	var probe := TitleButton.new("Prueba", false, Vector2(120.0, 26.0))
	_tree.root.add_child(probe)
	var looks: Dictionary = {}
	for s: String in ["normal", "hover", "pressed", "disabled"]:
		var tex: Texture2D = (probe.get_theme_stylebox(s) as StyleBoxTexture).texture
		looks[tex.get_image().get_data()] = true
		_check.call(tex.get_size() == Vector2(120.0, 26.0), "Marco %s a su tamaño" % s)
	_check.call(looks.size() == 4, "Marco: los cuatro estados son distintos (%d)" % looks.size())
	for i: int in range(12):
		probe._burst()
	_check.call(probe._bits.size() <= TitleButton.MAX_BITS, "Marco: las salpicaduras tienen tope")
	probe.free()
	await _close(title)


func _test_modals() -> void:
	var title: TitleScreen = await _open_title(false)
	await _wait(0.6)
	SkillKeys._extra = true
	for panel: Control in [title._settings_panel, title._controls_panel, title._update_panel]:
		title._menu_buttons[1].grab_focus()
		title._open_modal(panel)
		await _wait(0.5)
		_check.call(panel.visible and panel.modulate.a == 1.0 and not title._hatch.is_playing(), "Panel %s: entregado" % panel.get_class())
		_check.call(SCREEN.encloses(panel.get_global_rect()), "Panel: cabe en pantalla (%s)" % str(panel.get_global_rect()))
		_check.call(title._menu.focus_behavior_recursive == Control.FOCUS_BEHAVIOR_DISABLED, "Panel: el menú de debajo no recibe el teclado")
		_send(_key(KEY_ESCAPE), true)
		_send(_key(KEY_ESCAPE), false)
		_check.call(not panel.visible and not title._modal_backdrop.visible and title._current == title._menu, "Panel: Esc lo cierra al momento")
		_check.call(title._menu_buttons[1].has_focus(), "Panel: el foco vuelve a su botón")
		await _wait(0.35)
		_check.call(title._hatch._shut == 0.0 and title._menu.modulate.a == 1.0, "Panel: la compuerta no deja restos")
	# Abrir y cerrar sin esperar
	for i: int in range(6):
		title._open_modal(title._settings_panel)
		title._close_modals()
	title._open_modal(title._controls_panel)
	await _wait(0.5)
	_check.call(title._controls_panel.visible and title._controls_panel.modulate.a == 1.0 and not title._settings_panel.visible, "Panel: abrir y cerrar deprisa no mezcla")
	var texts: Array[String] = []
	for l: Node in title._controls_grid.get_children():
		texts.append((l as Label).text)
	_check.call(texts.has(SkillKeys.summary(0, 3)) and texts.has(SkillKeys.summary(9, 3)), "Controles: teclas de habilidad reales")
	await _close(title)


# «Movimiento de cámara: No»: todo cambia en el sitio.
func _test_still() -> void:
	var title: TitleScreen = await _open_title(true)
	_check.call(title.backdrop._pan == Vector2.ZERO, "Sin movimiento: el fondo no viaja")
	_send(_key(KEY_SPACE), true)
	await _wait(0.1)
	var moved: bool = false
	for b: TitleButton in title._menu_buttons:
		moved = moved or b.slide != Vector2.ZERO
	_check.call(not moved, "Sin movimiento: los botones aparecen en su sitio")
	await _wait(0.7)
	_settled(title, title._menu, "Sin movimiento, menú")
	title.show_create()
	await _wait(0.1)
	_check.call(title._wipe._goo.visible and title.backdrop.focus == Vector2.ZERO, "Sin movimiento: el glorp cuaja, sin compuertas ni cámara")
	await _wait(0.7)
	_settled(title, title.create_screen, "Sin movimiento, creación")
	await _close(title)
