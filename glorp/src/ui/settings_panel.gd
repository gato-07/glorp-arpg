class_name SettingsPanel
extends PanelContainer

signal closed()

const CHANNELS: Array[Dictionary] = [
	{"bus": "Master", "label": "General"},
	{"bus": "Music", "label": "Música"},
	{"bus": "SFX", "label": "Efectos"},
]

var sliders: Dictionary = {}
## LightField.OFF / LOW / HIGH -> su botón
var light_buttons: Dictionary = {}
## «Movimiento de cámara» (CameraDirector)
var camera_button: Button
## «Barra extra de habilidades» y el panel que asigna las teclas (SkillKeys)
var extra_button: Button
var keys_button: Button
var keybind_panel: KeybindPanel
var _value_labels: Dictionary = {}
var _mute_btn: Button


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(264.0, 0.0)
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 14, 10))
	UiTheme.attach_corner_rivets(self)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	add_child(box)

	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(UiTheme.make_title("Ajustes"))
	var close_btn := UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		close_panel()
	)
	header.add_child(close_btn)
	box.add_child(UiTheme.make_divider())

	for ch: Dictionary in CHANNELS:
		var bus: String = String(ch["bus"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)

		var lbl := Label.new()
		lbl.text = String(ch["label"])
		lbl.custom_minimum_size = Vector2(52.0, 0.0)
		lbl.add_theme_font_size_override("font_size", 10)
		lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
		row.add_child(lbl)

		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 100.0
		sl.step = 1.0
		sl.custom_minimum_size = Vector2(130.0, 16.0)
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UiTheme.style_slider(sl)
		sl.focus_mode = Control.FOCUS_ALL
		sl.value_changed.connect(_on_slider_changed.bind(bus))
		sl.drag_ended.connect(_on_drag_ended.bind(bus))
		row.add_child(sl)
		sliders[bus] = sl

		var val := Label.new()
		val.custom_minimum_size = Vector2(32.0, 0.0)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val.add_theme_font_size_override("font_size", 10)
		val.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
		row.add_child(val)
		_value_labels[bus] = val

	box.add_child(UiTheme.make_divider())
	var light_row := HBoxContainer.new()
	light_row.add_theme_constant_override("separation", 4)
	box.add_child(light_row)
	var light_lbl := Label.new()
	light_lbl.text = "Efectos de luz"
	light_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	light_lbl.add_theme_font_size_override("font_size", 10)
	light_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	light_row.add_child(light_lbl)
	for q: int in [LightField.HIGH, LightField.LOW, LightField.OFF]:
		var btn := Button.new()
		btn.text = LightField.NAMES[q]
		btn.custom_minimum_size = Vector2(50.0, 20.0)
		btn.add_theme_font_size_override("font_size", 9)
		btn.pressed.connect(func() -> void:
			LightField.set_quality(q)
			SoundManager.play_sfx("ui_click")
			refresh())
		light_row.add_child(btn)
		light_buttons[q] = btn

	var cam_row := HBoxContainer.new()
	box.add_child(cam_row)
	var cam_lbl := Label.new()
	cam_lbl.text = "Movimiento de cámara"
	cam_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cam_lbl.add_theme_font_size_override("font_size", 10)
	cam_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	cam_row.add_child(cam_lbl)
	camera_button = Button.new()
	camera_button.custom_minimum_size = Vector2(50.0, 20.0)
	camera_button.add_theme_font_size_override("font_size", 9)
	camera_button.pressed.connect(func() -> void:
		CameraDirector.set_enabled(not CameraDirector.is_enabled())
		SoundManager.play_sfx("ui_click")
		refresh())
	cam_row.add_child(camera_button)

	var extra_row := HBoxContainer.new()
	box.add_child(extra_row)
	var extra_lbl := Label.new()
	extra_lbl.text = "Barra extra de habilidades"
	extra_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	extra_lbl.add_theme_font_size_override("font_size", 10)
	extra_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	extra_row.add_child(extra_lbl)
	extra_button = Button.new()
	extra_button.custom_minimum_size = Vector2(50.0, 20.0)
	extra_button.add_theme_font_size_override("font_size", 9)
	extra_button.pressed.connect(func() -> void:
		SkillKeys.set_extra_enabled(not SkillKeys.extra_enabled())
		SoundManager.play_sfx("ui_click")
		refresh())
	extra_row.add_child(extra_button)

	keys_button = Button.new()
	keys_button.text = "Teclas de habilidades"
	keys_button.custom_minimum_size = Vector2(0.0, 22.0)
	keys_button.add_theme_font_size_override("font_size", 10)
	keys_button.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		keybind_panel.open_panel())
	box.add_child(keys_button)

	_mute_btn = Button.new()
	_mute_btn.custom_minimum_size = Vector2(0.0, 22.0)
	_mute_btn.add_theme_font_size_override("font_size", 10)
	_mute_btn.pressed.connect(func() -> void:
		SoundManager.toggle_mute()
		_save()
		SoundManager.play_sfx("ui_click")
		refresh()
	)
	box.add_child(_mute_btn)

	keybind_panel = KeybindPanel.new()
	add_child(keybind_panel)
	keybind_panel.closed.connect(func() -> void:
		refresh()
		keys_button.grab_focus(true))


func open_panel() -> void:
	refresh()
	visible = true
	# El teclado empieza aquí; el marco del foco no sale hasta que se usa.
	(sliders["Master"] as HSlider).grab_focus(true)


func close_panel() -> void:
	if not visible:
		return
	_save()
	keybind_panel.visible = false
	visible = false
	closed.emit()


func refresh() -> void:
	for ch: Dictionary in CHANNELS:
		var bus: String = String(ch["bus"])
		var v: float = roundf(float(SoundManager.get_bus_volume(bus)) * 100.0)
		(sliders[bus] as HSlider).set_value_no_signal(v)
		(_value_labels[bus] as Label).text = "%d%%" % int(v)
	for q: int in light_buttons:
		var on: bool = q == LightField.quality()
		KeybindPanel.style(light_buttons[q] as Button, UiTheme.BRASS_BRIGHT if on else UiTheme.BRASS_BORDER, on, 4, 2)
	var moves: bool = CameraDirector.is_enabled()
	camera_button.text = "Sí" if moves else "No"
	KeybindPanel.style(camera_button, UiTheme.BRASS_BRIGHT if moves else UiTheme.BRASS_BORDER, moves, 4, 2)
	var extra: bool = SkillKeys.extra_enabled()
	extra_button.text = "Sí" if extra else "No"
	KeybindPanel.style(extra_button, UiTheme.BRASS_BRIGHT if extra else UiTheme.BRASS_BORDER, extra, 4, 2)
	KeybindPanel.style(keys_button, UiTheme.BRASS_BORDER, false, 6, 2)
	var muted: bool = SoundManager.muted
	_mute_btn.text = "Activar sonido" if muted else "Silenciar todo"
	KeybindPanel.style(_mute_btn, UiTheme.CRIMSON_BLOOD if muted else UiTheme.BRASS_BORDER, false, 6, 2)
	modulate_sliders(muted)


func modulate_sliders(muted: bool) -> void:
	for s: HSlider in sliders.values():
		s.modulate = Color(0.55, 0.55, 0.62) if muted else Color.WHITE


func _on_slider_changed(value: float, bus: String) -> void:
	SoundManager.set_bus_volume(bus, value / 100.0)
	(_value_labels[bus] as Label).text = "%d%%" % int(value)


func _on_drag_ended(_changed: bool, bus: String) -> void:
	_save()
	if bus != "Music":
		SoundManager.play_sfx("ui_click", 0.0)


func _save() -> void:
	if SoundManager.has_method("save_settings"):
		SoundManager.call("save_settings")
