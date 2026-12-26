class_name TitleScreen
extends Control

const WORLD_SCENE_PATH: String = "res://src/world/world_root.tscn"

var _controls_panel: PanelContainer
var _settings_panel: SettingsPanel
var _modal_backdrop: ColorRect


class _CathedralAstrolabeBackdrop:
	extends Control

	var _time: float = 0.0
	var _stars: Array[Dictionary] = []
	var _particles: Array[Dictionary] = []
	var _embers: Array[Dictionary] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var rng := RandomNumberGenerator.new()
		rng.seed = 918247

		for _i: int in range(74):
			var roll: float = rng.randf()
			var scol: Color = Color("#FFF4CE") if roll < 0.34 else (Color("#9CF8F0") if roll < 0.68 else Color("#D8B8FF"))
			_stars.append({
				"x": float(rng.randi_range(6, 634)),
				"y": float(rng.randi_range(4, 210)),
				"size": 2.0 if rng.randf() < 0.18 else 1.0,
				"phase": rng.randf() * TAU,
				"speed": rng.randf_range(1.1, 3.0),
				"color": scol,
			})

		var tri_palette: Array[Color] = [UiTheme.AETHER_GOLD, UiTheme.VOID_VIOLET, UiTheme.TESLA_CYAN]
		for i: int in range(38):
			_particles.append({
				"x": rng.randf_range(8.0, 632.0),
				"y": rng.randf_range(10.0, 348.0),
				"vy": rng.randf_range(6.0, 15.0),
				"sway": rng.randf_range(3.0, 10.0),
				"phase": rng.randf() * TAU,
				"size": 2.0 if rng.randf() < 0.30 else 1.0,
				"color": tri_palette[i % 3],
			})

		# Rising embers anchored around twin braziers
		for i: int in range(24):
			var left_side: bool = (i % 2 == 0)
			var bx: float = 132.0 if left_side else 508.0
			_embers.append({
				"bx": bx,
				"ox": rng.randf_range(-5.0, 5.0),
				"age": rng.randf_range(0.0, 1.8),
				"life": rng.randf_range(1.2, 2.2),
				"vy": rng.randf_range(14.0, 28.0),
				"phase": rng.randf() * TAU,
			})

	func _process(delta: float) -> void:
		_time += delta
		for i: int in range(_particles.size()):
			var p: Dictionary = _particles[i]
			var ny: float = float(p["y"]) - float(p["vy"]) * delta
			if ny < -4.0:
				ny = 358.0
			p["y"] = ny
			_particles[i] = p

		for i: int in range(_embers.size()):
			var e: Dictionary = _embers[i]
			var age: float = float(e["age"]) + delta
			if age >= float(e["life"]):
				age -= float(e["life"])
			e["age"] = age
			_embers[i] = e

		queue_redraw()

	func _draw() -> void:
		var w: float = size.x if size.x > 0.0 else 640.0
		var h: float = size.y if size.y > 0.0 else 360.0

		# Stepped deep obsidian-indigo Petrichor sky gradient
		var bands: Array[Color] = [
			Color("#05060C"),
			Color("#070914"),
			Color("#0A0D1D"),
			Color("#0E1226"),
			Color("#131830"),
			Color("#191A34"),
			Color("#1C192E"),
		]
		var band_h: float = ceil(h / float(bands.size()))
		for i: int in range(bands.size()):
			draw_rect(Rect2(0.0, float(i) * band_h, w, band_h + 1.0), bands[i], true)

		# Twinkling starfield
		for s_var in _stars:
			var s: Dictionary = s_var
			var twinkle: float = 0.36 + 0.64 * absf(sin(_time * float(s["speed"]) + float(s["phase"])))
			var scol: Color = s["color"] as Color
			scol.a = twinkle
			var sz: float = float(s["size"])
			draw_rect(Rect2(float(s["x"]), float(s["y"]), sz, sz), scol, true)

		# Twin alien moons
		draw_circle(Vector2(116.0, 42.0), 22.0, Color(1.0, 0.93, 0.65, 0.08))
		draw_circle(Vector2(116.0, 42.0), 13.0, Color("#EADAA0"))
		draw_circle(Vector2(121.0, 38.0), 10.5, Color("#0A0D1D"))

		draw_circle(Vector2(526.0, 42.0), 26.0, Color(0.70, 0.42, 1.0, 0.075))
		draw_circle(Vector2(526.0, 42.0), 18.0, Color("#2E1D48"))
		draw_arc(Vector2(526.0, 42.0), 18.0, -PI * 0.65, PI * 0.38, 18, Color(0.76, 0.52, 1.0, 0.52), 1.5)
		draw_line(Vector2(512.0, 48.0), Vector2(540.0, 36.0), UiTheme.VOID_VIOLET, 1.0)

		# Rotating concentric brass-and-cyan Astrolabe rings behind title
		var astro_c := Vector2(w * 0.5, 122.0)
		var pulse: float = 0.5 + 0.5 * sin(_time * 2.1)
		_draw_astrolabe(astro_c, pulse)

		# Distant jagged mountain / ruin ridge
		var ridge := PackedVector2Array([
			Vector2(0.0, h),
			Vector2(0.0, 266.0),
			Vector2(68.0, 240.0),
			Vector2(138.0, 258.0),
			Vector2(204.0, 232.0),
			Vector2(276.0, 252.0),
			Vector2(340.0, 236.0),
			Vector2(414.0, 248.0),
			Vector2(486.0, 224.0),
			Vector2(560.0, 246.0),
			Vector2(w, 238.0),
			Vector2(w, h),
		])
		draw_colored_polygon(ridge, Color("#0C0F1C"))

		# Gothic pointed-arch cathedral silhouettes flanking left & right
		_draw_cathedral_wing(0.0, 1.0, h, pulse)
		_draw_cathedral_wing(w, -1.0, h, pulse)

		# Central stone dais / terrace floor
		draw_rect(Rect2(0.0, h - 30.0, w, 30.0), Color("#070810"), true)
		draw_line(Vector2(0.0, h - 30.0), Vector2(w, h - 30.0), Color(0.72, 0.57, 0.27, 0.42), 1.0)
		draw_line(Vector2(118.0, h - 30.0), Vector2(522.0, h - 30.0), Color(0.26, 0.96, 0.90, 0.24 + 0.16 * pulse), 1.0)

		# Twin flickering brass braziers flanking dais
		_draw_brazier(Vector2(132.0, h - 30.0), 0.0)
		_draw_brazier(Vector2(508.0, h - 30.0), 2.1)

		# Rising brazier embers
		for e_var in _embers:
			var e: Dictionary = e_var
			var age: float = float(e["age"])
			var life: float = float(e["life"])
			var t: float = clampf(age / maxf(0.1, life), 0.0, 1.0)
			var ex: float = float(e["bx"]) + float(e["ox"]) + sin(_time * 2.8 + float(e["phase"])) * 4.5
			var ey: float = (h - 52.0) - age * float(e["vy"])
			var ecol: Color = Color(1.0, lerpf(0.82, 0.34, t), 0.22, (1.0 - t) * 0.85)
			draw_rect(Rect2(floor(ex), floor(ey), 1.5, 1.5), ecol, true)

		# Floating tri-arcane dust motes
		for p_var in _particles:
			var p: Dictionary = p_var
			var px: float = float(p["x"]) + sin(_time * 1.05 + float(p["phase"])) * float(p["sway"])
			var py: float = float(p["y"])
			var pcol: Color = p["color"] as Color
			var fade: float = clampf(minf(py / 46.0, (h - py) / 46.0), 0.14, 0.82)
			pcol.a = fade
			var psz: float = float(p["size"])
			draw_rect(Rect2(floor(px), floor(py), psz, psz), pcol, true)

	func _draw_astrolabe(center: Vector2, pulse: float) -> void:
		var r_outer: float = 114.0
		var r_mid: float = 92.0
		var r_inner: float = 68.0
		var rot_a: float = _time * 0.14
		var rot_b: float = -_time * 0.24

		var brass_faint := Color(UiTheme.BRASS_BORDER.r, UiTheme.BRASS_BORDER.g, UiTheme.BRASS_BORDER.b, 0.17)
		var brass_glow := Color(UiTheme.BRASS_BRIGHT.r, UiTheme.BRASS_BRIGHT.g, UiTheme.BRASS_BRIGHT.b, 0.26 + 0.10 * pulse)
		var cyan_ring := Color(UiTheme.TESLA_CYAN.r, UiTheme.TESLA_CYAN.g, UiTheme.TESLA_CYAN.b, 0.16 + 0.10 * pulse)
		var violet_ring := Color(UiTheme.VOID_VIOLET.r, UiTheme.VOID_VIOLET.g, UiTheme.VOID_VIOLET.b, 0.22)

		# Outer brass graduated ring
		draw_arc(center, r_outer, 0.0, TAU, 72, brass_faint, 1.5)
		draw_arc(center, r_outer - 5.0, 0.0, TAU, 72, Color(brass_faint.r, brass_faint.g, brass_faint.b, 0.15), 1.0)
		for i: int in range(24):
			var ang: float = rot_a + float(i) * (TAU / 24.0)
			var dir := Vector2(cos(ang), sin(ang))
			var inner_r: float = r_outer - (7.0 if i % 3 == 0 else 4.0)
			draw_line(center + dir * inner_r, center + dir * r_outer, brass_glow if i % 6 == 0 else brass_faint, 1.0)
			if i % 6 == 0:
				var glyph_pt: Vector2 = center + dir * (r_outer + 5.0)
				draw_rect(Rect2(glyph_pt.x - 1.5, glyph_pt.y - 1.5, 3.0, 3.0), UiTheme.BRASS_BRIGHT, true)

		# Middle segmented Tesla cyan conduit ring
		for seg: int in range(4):
			var sa: float = rot_b + float(seg) * (TAU / 4.0)
			draw_arc(center, r_mid, sa, sa + 1.08, 16, cyan_ring, 1.5)
			var node_p: Vector2 = center + Vector2(cos(sa), sin(sa)) * r_mid
			draw_circle(node_p, 2.5, Color(UiTheme.TESLA_CYAN.r, UiTheme.TESLA_CYAN.g, UiTheme.TESLA_CYAN.b, 0.55 + 0.35 * pulse))

		# Tilted inner violet orbital ring (approximated via polyline)
		var ell_pts := PackedVector2Array()
		for k: int in range(49):
			var t: float = float(k) / 48.0 * TAU
			var lx: float = cos(t) * (r_inner + 16.0)
			var ly: float = sin(t) * (r_inner * 0.42)
			var ca: float = cos(rot_a * 0.8 + 0.38)
			var sa2: float = sin(rot_a * 0.8 + 0.38)
			ell_pts.append(center + Vector2(lx * ca - ly * sa2, lx * sa2 + ly * ca))
		draw_polyline(ell_pts, violet_ring, 1.2)

		# Sacred cross-axis hairlines
		draw_arc(center, r_inner, 0.0, TAU, 48, Color(brass_faint.r, brass_faint.g, brass_faint.b, 0.22), 1.0)
		draw_line(center + Vector2(-r_outer - 12.0, 0.0), center + Vector2(r_outer + 12.0, 0.0), Color(brass_faint.r, brass_faint.g, brass_faint.b, 0.14), 1.0)
		draw_line(center + Vector2(0.0, -r_outer - 8.0), center + Vector2(0.0, r_outer + 8.0), Color(brass_faint.r, brass_faint.g, brass_faint.b, 0.14), 1.0)

	func _draw_cathedral_wing(edge_x: float, dir: float, h: float, pulse: float) -> void:
		var stone := Color("#080A14")
		var trim := Color(0.28, 0.26, 0.30, 0.45)

		# Outer tall gothic belltower spire
		var spire_pts := PackedVector2Array([
			Vector2(edge_x, h),
			Vector2(edge_x, 76.0),
			Vector2(edge_x + dir * 24.0, 34.0),
			Vector2(edge_x + dir * 48.0, 82.0),
			Vector2(edge_x + dir * 48.0, 146.0),
			Vector2(edge_x + dir * 68.0, 108.0),
			Vector2(edge_x + dir * 88.0, 150.0),
			Vector2(edge_x + dir * 88.0, 212.0),
			Vector2(edge_x + dir * 110.0, 184.0),
			Vector2(edge_x + dir * 110.0, h),
		])
		draw_colored_polygon(spire_pts, stone)

		# Pointed arch rim highlight
		draw_line(Vector2(edge_x + dir * 24.0, 34.0), Vector2(edge_x + dir * 48.0, 82.0), trim, 1.0)
		draw_line(Vector2(edge_x + dir * 68.0, 108.0), Vector2(edge_x + dir * 88.0, 150.0), trim, 1.0)

		# Glowing Tesla finial on main spire pinnacle
		var fin_x: float = edge_x + dir * 24.0
		draw_line(Vector2(fin_x, 22.0), Vector2(fin_x, 38.0), UiTheme.BRASS_BORDER, 1.2)
		draw_circle(Vector2(fin_x, 22.0), 2.5, Color(UiTheme.TESLA_CYAN.r, UiTheme.TESLA_CYAN.g, UiTheme.TESLA_CYAN.b, 0.45 + 0.45 * pulse))

		# Stained-glass lancet windows
		var wcol_gold := Color(UiTheme.BRASS_BRIGHT.r, UiTheme.BRASS_BRIGHT.g, UiTheme.BRASS_BRIGHT.b, 0.24 + 0.16 * pulse)
		var wcol_vio := Color(UiTheme.VOID_VIOLET.r, UiTheme.VOID_VIOLET.g, UiTheme.VOID_VIOLET.b, 0.22 + 0.14 * pulse)
		var wcol_cyan := Color(UiTheme.TESLA_CYAN.r, UiTheme.TESLA_CYAN.g, UiTheme.TESLA_CYAN.b, 0.26 + 0.18 * pulse)
		_draw_lancet(Vector2(edge_x + dir * 24.0, 104.0), 10.0, 34.0, wcol_gold)
		_draw_lancet(Vector2(edge_x + dir * 68.0, 168.0), 9.0, 28.0, wcol_vio if dir < 0.0 else wcol_cyan)
		_draw_lancet(Vector2(edge_x + dir * 94.0, 226.0), 8.0, 24.0, wcol_cyan if dir < 0.0 else wcol_vio)

		# Flying buttress arch silhouette
		draw_arc(Vector2(edge_x + dir * 102.0, 232.0), 18.0, PI * 1.1, PI * 1.9, 10, Color(0.16, 0.18, 0.26, 0.85), 2.5)

	func _draw_lancet(top_center: Vector2, width: float, height: float, color: Color) -> void:
		var hw: float = width * 0.5
		var pts := PackedVector2Array([
			Vector2(top_center.x, top_center.y - 6.0),
			Vector2(top_center.x + hw, top_center.y + 4.0),
			Vector2(top_center.x + hw, top_center.y + height),
			Vector2(top_center.x - hw, top_center.y + height),
			Vector2(top_center.x - hw, top_center.y + 4.0),
		])
		draw_colored_polygon(pts, color)
		draw_line(Vector2(top_center.x, top_center.y - 4.0), Vector2(top_center.x, top_center.y + height), Color(0.05, 0.06, 0.10, 0.72), 1.0)

	func _draw_brazier(base_pos: Vector2, phase_off: float) -> void:
		var flicker: float = sin(_time * 9.5 + phase_off) * 1.5
		var glow_r: float = 20.0 + sin(_time * 7.2 + phase_off) * 2.5
		# Pedestal column
		draw_rect(Rect2(base_pos.x - 4.0, base_pos.y - 16.0, 8.0, 16.0), Color("#15141C"), true)
		draw_rect(Rect2(base_pos.x - 7.0, base_pos.y - 20.0, 14.0, 5.0), UiTheme.BRASS_DARK, true)
		draw_rect(Rect2(base_pos.x - 6.0, base_pos.y - 20.0, 12.0, 1.5), UiTheme.BRASS_BRIGHT, true)
		# Warm halo
		draw_circle(base_pos + Vector2(0.0, -25.0), glow_r, Color(1.0, 0.58, 0.16, 0.085))
		draw_circle(base_pos + Vector2(0.0, -24.0), glow_r * 0.52, Color(1.0, 0.72, 0.24, 0.14))
		# Crisp pixel flame tongues
		draw_rect(Rect2(base_pos.x - 4.0, base_pos.y - 25.0, 8.0, 5.0), Color("#D9531E"), true)
		draw_rect(Rect2(base_pos.x - 3.0, base_pos.y - 29.0 + flicker * 0.4, 6.0, 5.0), Color("#FF9B2E"), true)
		draw_rect(Rect2(base_pos.x - 1.5, base_pos.y - 31.0 + flicker * 0.7, 3.0, 4.0), Color("#FFF1A8"), true)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var backdrop := _CathedralAstrolabeBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_build_content()
	_build_modals()
	MusicManager.play_theme("title")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_mute"):
		SoundManager.toggle_mute()
		if _settings_panel.visible:
			_settings_panel.refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") and _modal_backdrop.visible:
		SoundManager.play_sfx("ui_click")
		_close_modals()
		get_viewport().set_input_as_handled()


func _build_content() -> void:
	var logo := GlorpLogo.new()
	logo.position = Vector2((640.0 - logo.size.x) * 0.5, 42.0)
	add_child(logo)

	var menu := VBoxContainer.new()
	menu.position = Vector2(256.0, 206.0)
	menu.custom_minimum_size = Vector2(128.0, 0.0)
	menu.add_theme_constant_override("separation", 6)
	add_child(menu)

	menu.add_child(_make_menu_button("Jugar", true, _on_play_pressed))
	menu.add_child(_make_menu_button("Ajustes", false, func() -> void: _open_modal(_settings_panel)))
	menu.add_child(_make_menu_button("Controles", false, func() -> void: _open_modal(_controls_panel)))
	menu.add_child(_make_menu_button("Salir", false, func() -> void: get_tree().quit()))


func _make_menu_button(text: String, primary: bool, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(128.0, 27.0 if primary else 21.0)
	btn.add_theme_font_size_override("font_size", 14 if primary else 11)
	UiTheme.style_button(btn, UiTheme.BRASS_BRIGHT if primary else UiTheme.BRASS_BORDER, primary, 8, 2)
	btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		callback.call()
	)
	return btn


func _build_modals() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.visible = false
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.015, 0.018, 0.034, 0.78)
	add_child(_modal_backdrop)

	_settings_panel = SettingsPanel.new()
	_settings_panel.closed.connect(_close_modals)
	add_child(_settings_panel)

	_controls_panel = PanelContainer.new()
	_controls_panel.visible = false
	_controls_panel.add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 14, 10))
	UiTheme.attach_corner_rivets(_controls_panel)
	add_child(_controls_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	_controls_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	hdr.add_child(UiTheme.make_title("Controles"))
	var close_btn := UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		_close_modals()
	)
	hdr.add_child(close_btn)
	vbox.add_child(UiTheme.make_divider())

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(grid)

	var entries: Array[Array] = [
		["WASD / Flechas", "Moverse"],
		["I", "Inventario"],
		["Clic izq. / J", "Atacar"],
		["C", "Estadísticas"],
		["Mayús / Espacio", "Impulso"],
		["T", "Habilidades"],
		["Clic der. / K", "Habilidad 1"],
		["Tab", "Mapa"],
		["Q", "Habilidad 2"],
		["Alt", "Ver botín"],
		["R", "Habilidad 3"],
		["1 – 4", "Pociones"],
		["E", "Interactuar"],
		["M", "Silenciar"],
		["Esc", "Cerrar / Pausa"],
	]
	for pair: Array in entries:
		for i: int in range(2):
			var lbl := Label.new()
			lbl.text = String(pair[i])
			lbl.custom_minimum_size = Vector2(78.0, 0.0)
			lbl.add_theme_font_size_override("font_size", 9)
			lbl.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if i == 0 else UiTheme.TEXT_PARCHMENT)
			grid.add_child(lbl)


func _open_modal(panel: Control) -> void:
	_close_modals()
	_modal_backdrop.visible = true
	if panel == _settings_panel:
		_settings_panel.open_panel()
	else:
		panel.visible = true
	panel.reset_size()
	panel.position = ((Vector2(640.0, 360.0) - panel.get_combined_minimum_size()) * 0.5).round()


func _close_modals() -> void:
	_modal_backdrop.visible = false
	_controls_panel.visible = false
	_settings_panel.close_panel()


func _on_play_pressed() -> void:
	GameState.start_new_run()
	get_tree().paused = false
	get_tree().change_scene_to_file(WORLD_SCENE_PATH)
