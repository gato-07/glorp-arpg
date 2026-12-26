class_name SettingsPanel
extends PanelContainer

signal closed()

const CHANNELS: Array[Dictionary] = [
	{"bus": "Master", "label": "General"},
	{"bus": "Music", "label": "Música"},
	{"bus": "SFX", "label": "Efectos"},
]

var sliders: Dictionary = {}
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


func open_panel() -> void:
	refresh()
	visible = true


func close_panel() -> void:
	if not visible:
		return
	_save()
	visible = false
	closed.emit()


func refresh() -> void:
	for ch: Dictionary in CHANNELS:
		var bus: String = String(ch["bus"])
		var v: float = roundf(float(SoundManager.get_bus_volume(bus)) * 100.0)
		(sliders[bus] as HSlider).set_value_no_signal(v)
		(_value_labels[bus] as Label).text = "%d%%" % int(v)
	var muted: bool = SoundManager.muted
	_mute_btn.text = "Activar sonido" if muted else "Silenciar todo"
	UiTheme.style_button(_mute_btn, UiTheme.CRIMSON_BLOOD if muted else UiTheme.BRASS_BORDER, false, 6, 2)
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
