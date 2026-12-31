class_name WaypointModal
extends PanelContainer

signal closed()

## Con doce destinos no caben filas más altas sobre el HUD.
const ROW_HEIGHT: float = 17.0

var _zone_buttons: Dictionary = {}
var _zone_status_labels: Dictionary = {}
## zona principal -> marcas de las plantas de su caverna (TextureRect), en orden
var _cave_marks: Dictionary = {}
var _hint_label: Label = null


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(340.0, 0.0)
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 14, 10))
	UiTheme.attach_corner_rivets(self)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 1)
	add_child(root)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)

	header.add_child(UiTheme.make_title("Viajar"))

	var close_btn := UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		close_modal()
	)
	header.add_child(close_btn)

	root.add_child(UiTheme.make_divider())

	_hint_label = Label.new()
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_size_override("font_size", 8)
	_hint_label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	root.add_child(_hint_label)

	# Las cavernas no son destino: su zona las enseña como marca. Las zonas de paso van sangradas.
	for entry_var in ZoneRegistry.route():
		var entry: Dictionary = entry_var
		var zid: String = String(entry["id"])
		var zname: String = String(entry["short"])
		var mid: bool = entry["kind"] == "mid"
		var zsub: String = String(entry["boss_name"])
		if zsub == "":
			zsub = String(ZoneRegistry.guardian_of(zid)["name"]) if mid else "Refugio seguro"
		var zaccent: Color = entry["accent"] as Color

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, ROW_HEIGHT)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_on_zone_pressed.bind(zid))

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 20.0 if mid else 8.0
		row.offset_right = -8.0
		row.offset_top = 0.0
		row.offset_bottom = 0.0
		row.add_theme_constant_override("separation", 6)
		btn.add_child(row)

		var dot := ColorRect.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.custom_minimum_size = Vector2(4.0, 4.0) if mid else Vector2(6.0, 6.0)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = zaccent
		row.add_child(dot)

		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.text = zname
		name_lbl.add_theme_font_size_override("font_size", 10)
		name_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
		row.add_child(name_lbl)

		_cave_marks[zid] = []
		for cave_id: String in ZoneRegistry.caves_of(zid):
			var mark := TextureRect.new()
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mark.texture = CaveMouth.mark(zaccent)
			mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			mark.set_meta("cave", cave_id)
			row.add_child(mark)
			(_cave_marks[zid] as Array).append(mark)

		var gap := Control.new()
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)

		var desc_lbl := Label.new()
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc_lbl.text = zsub
		desc_lbl.add_theme_font_size_override("font_size", 8)
		desc_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		desc_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(desc_lbl)

		var status_lbl := Label.new()
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		status_lbl.custom_minimum_size = Vector2(54.0, 0.0)
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status_lbl.add_theme_font_size_override("font_size", 8)
		row.add_child(status_lbl)

		_zone_buttons[zid] = btn
		_zone_status_labels[zid] = status_lbl
		root.add_child(btn)

	if not EventBus.zone_changed.is_connected(_on_zone_changed):
		EventBus.zone_changed.connect(_on_zone_changed)


func _exit_tree() -> void:
	if EventBus.zone_changed.is_connected(_on_zone_changed):
		EventBus.zone_changed.disconnect(_on_zone_changed)


func open_modal() -> void:
	refresh()
	visible = true


func close_modal() -> void:
	visible = false
	closed.emit()


func refresh() -> void:
	var current_id: String = GameState.current_zone_id
	_hint_label.text = "Salir empieza una expedición: jefes en pie y cofres por encontrar" if current_id == "hub" else "Lo que dejes a medias te espera hasta que salgas del Bastión"
	for entry_var in ZoneRegistry.route():
		var entry: Dictionary = entry_var
		var zid: String = String(entry["id"])
		var zaccent: Color = entry["accent"] as Color
		var btn: Button = _zone_buttons.get(zid, null) as Button
		var status_lbl: Label = _zone_status_labels.get(zid, null) as Label
		if btn == null or status_lbl == null:
			continue

		var found: Array[String] = []
		for mark: TextureRect in _cave_marks[zid] as Array:
			mark.visible = _is_zone_discovered(str(mark.get_meta("cave")))
			if mark.visible:
				found.append(ZoneRegistry.short_name(str(mark.get_meta("cave"))))
		btn.tooltip_text = "Caverna explorada: " + ", ".join(found) if not found.is_empty() else ""

		var is_current: bool = (zid == current_id)
		var discovered: bool = is_current or _is_zone_discovered(zid)

		if is_current:
			btn.disabled = false
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
			status_lbl.text = "Aquí"
			status_lbl.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
			UiTheme.skin_button(btn, UiTheme.ButtonLevel.QUIET, UiTheme.BRASS_BRIGHT, 4, 2)
			btn.add_theme_stylebox_override("normal", UiTheme.make_slot_style(UiTheme.BRASS_BRIGHT, Color(0.17, 0.13, 0.07, 0.96), 2))
		elif discovered:
			btn.disabled = false
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
			status_lbl.text = "Ir"
			status_lbl.add_theme_color_override("font_color", zaccent)
			UiTheme.skin_button(btn, UiTheme.ButtonLevel.QUIET, UiTheme.BRASS_BORDER, 4, 2)
		else:
			btn.disabled = true
			btn.modulate = Color(0.80, 0.82, 0.88, 0.85)
			status_lbl.text = "Sin descubrir"
			status_lbl.add_theme_color_override("font_color", Color("#7A8092"))
			UiTheme.skin_button(btn, UiTheme.ButtonLevel.QUIET, UiTheme.IRON_MID, 4, 2)


func _on_zone_pressed(zone_id: String) -> void:
	if zone_id == GameState.current_zone_id:
		SoundManager.play_sfx("ui_click")
		close_modal()
		return
	if not _is_zone_discovered(zone_id):
		return
	SoundManager.play_sfx("ui_click")
	close_modal()
	EventBus.zone_transition_requested.emit(zone_id, "default")


func _on_zone_changed(_zone_id: String, _zone_name: String) -> void:
	if visible:
		refresh()


func _is_zone_discovered(zone_id: String) -> bool:
	return bool(GameState.discovered_zones.get(zone_id, false))
