class_name WaypointModal
extends PanelContainer

signal closed()

const ZONES: Array[Dictionary] = [
	{
		"id": "hub",
		"name": "Bastión de Petrichor",
		"sub": "Refugio seguro",
		"accent": Color("#F0CA74"),
	},
	{
		"id": "overworld",
		"name": "Páramo de Esporas",
		"sub": "Matriarca Fúngica",
		"accent": Color("#6CD97B"),
	},
	{
		"id": "ashen_foundry",
		"name": "Forja Cenicienta",
		"sub": "Coloso de Escoria",
		"accent": Color("#FF7A38"),
	},
	{
		"id": "crystal_glacier",
		"name": "Páramo Cristalino",
		"sub": "Serafín Criogénico",
		"accent": Color("#6CD4FF"),
	},
	{
		"id": "dungeon_boss",
		"name": "Catedral de la Bobina Oscura",
		"sub": "Arconte Crono-Viscoso",
		"accent": Color("#B46BFF"),
	},
]

var _zone_buttons: Dictionary = {}
var _zone_status_labels: Dictionary = {}


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(300.0, 0.0)
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 14, 10))
	UiTheme.attach_corner_rivets(self)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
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

	# Zone list
	for entry_var in ZONES:
		var entry: Dictionary = entry_var
		var zid: String = String(entry["id"])
		var zname: String = String(entry["name"])
		var zsub: String = String(entry["sub"])
		var zaccent: Color = entry["accent"] as Color

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 30.0)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(_on_zone_pressed.bind(zid))

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8.0
		row.offset_right = -8.0
		row.offset_top = 3.0
		row.offset_bottom = -3.0
		row.add_theme_constant_override("separation", 6)
		btn.add_child(row)

		var dot := ColorRect.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.custom_minimum_size = Vector2(6.0, 6.0)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.color = zaccent
		row.add_child(dot)

		var text_col := VBoxContainer.new()
		text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.add_theme_constant_override("separation", 0)
		row.add_child(text_col)

		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.text = zname
		name_lbl.add_theme_font_size_override("font_size", 10)
		name_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
		text_col.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc_lbl.text = zsub
		desc_lbl.add_theme_font_size_override("font_size", 8)
		desc_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		text_col.add_child(desc_lbl)

		var status_lbl := Label.new()
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
	for entry_var in ZONES:
		var entry: Dictionary = entry_var
		var zid: String = String(entry["id"])
		var zaccent: Color = entry["accent"] as Color
		var btn: Button = _zone_buttons.get(zid, null) as Button
		var status_lbl: Label = _zone_status_labels.get(zid, null) as Label
		if btn == null or status_lbl == null:
			continue

		var is_current: bool = (zid == current_id)
		var discovered: bool = is_current or _is_zone_discovered(zid)

		if is_current:
			btn.disabled = false
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
			status_lbl.text = "Aquí"
			status_lbl.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
			UiTheme.style_button(btn, UiTheme.BRASS_BRIGHT, true, 4, 2)
		elif discovered:
			btn.disabled = false
			btn.modulate = Color(1.0, 1.0, 1.0, 1.0)
			status_lbl.text = "Ir"
			status_lbl.add_theme_color_override("font_color", zaccent)
			UiTheme.style_button(btn, UiTheme.BRASS_BORDER, false, 4, 2)
		else:
			btn.disabled = true
			btn.modulate = Color(0.64, 0.66, 0.72, 0.72)
			status_lbl.text = "Sin descubrir"
			status_lbl.add_theme_color_override("font_color", Color("#7A8092"))
			UiTheme.style_button(btn, Color(0.28, 0.30, 0.36, 0.65), false, 4, 2)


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
