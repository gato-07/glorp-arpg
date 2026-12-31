class_name TrainerPanel
extends PanelContainer
## Único lugar donde se gastan puntos de atributo.

signal closed()

const PANEL_SIZE: Vector2 = Vector2(468.0, 260.0)

# Los textos reflejan los coeficientes de StatCalculator.compute().
const ATTR_ROWS: Array[Dictionary] = [
	{"key": "strength", "label": "Fuerza", "color": Color("#E0D8C8"), "gain": "+4.9 daño de arma · +1.8 habilidad física · +1.2 armadura"},
	{"key": "dexterity", "label": "Destreza", "color": Color("#9CE8B4"), "gain": "+0.6% crítico · algo de vel. de ataque y movimiento"},
	{"key": "vitality", "label": "Vitalidad", "color": Color("#FF7A85"), "gain": "+14 vida · +0.5 regen. fuera de combate"},
	{"key": "intelligence", "label": "Inteligencia", "color": Color("#74C7FF"), "gain": "+maná y +regen. de maná, cada vez menos · +0.5% res. tech"},
	{"key": "white_magic", "label": "Magia Blanca", "color": Color("#FFF3A8"), "gain": "+2.2 daño blanco · +0.3 regen. · +0.8% res. oscura"},
	{"key": "dark_magic", "label": "Magia Oscura", "color": Color("#B46BFF"), "gain": "+2.2 daño oscuro · +1% daño crít. · +0.05% robo"},
	{"key": "bizarre_tech", "label": "Tech Bizarra", "color": Color("#42F5E6"), "gain": "+2.2 daño tech · +1.5% proc · +0.6% CDR"},
]

var _points_label: Label
var _value_labels: Dictionary = {}
var _one_buttons: Array[Button] = []
var _five_buttons: Array[Button] = []
var _speech: NpcSpeechStrip
var _respec_btn: Button
var _respec_status_lbl: Label
var _confirm_scrim: ColorRect
var _confirm_body: Label
var _confirm_cost: Label
var _confirm_yes_btn: Button
var _confirm_no_btn: Button


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	FolkPanelKit.frame(self, NpcSpeechStrip.accent(NpcDialogue.TRAINER), 10, 6)
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.TESLA_CYAN)
	_build()
	EventBus.player_stats_changed.connect(_refresh_if_visible)
	EventBus.player_level_changed.connect(_on_level_changed)
	EventBus.shards_changed.connect(_on_shards_changed)


func _exit_tree() -> void:
	if EventBus.player_stats_changed.is_connected(_refresh_if_visible):
		EventBus.player_stats_changed.disconnect(_refresh_if_visible)
	if EventBus.player_level_changed.is_connected(_on_level_changed):
		EventBus.player_level_changed.disconnect(_on_level_changed)
	if EventBus.shards_changed.is_connected(_on_shards_changed):
		EventBus.shards_changed.disconnect(_on_shards_changed)


func _input(event: InputEvent) -> void:
	if visible and _confirm_scrim != null and _confirm_scrim.visible and event.is_action_pressed("pause"):
		SoundManager.play_sfx("ui_click")
		_hide_respec_confirm()
		get_viewport().set_input_as_handled()


func open_panel() -> void:
	_hide_respec_confirm()
	visible = true
	size = PANEL_SIZE
	position = Vector2(roundf((get_viewport_rect().size.x - PANEL_SIZE.x) * 0.5), 36.0)
	refresh()
	_speech.say(NpcDialogue.pick(NpcDialogue.TRAINER, "open" if GameState.unspent_attr_points > 0 else "empty"))


func close_panel() -> void:
	_hide_respec_confirm()
	if not visible:
		return
	visible = false
	_speech.hush()
	closed.emit()


func _refresh_if_visible() -> void:
	if visible:
		refresh()


func _on_level_changed(_level: int, _xp: int, _next: int, _points: int) -> void:
	_refresh_if_visible()


func _on_shards_changed(_shards: int) -> void:
	_refresh_if_visible()


func _label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 3)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root.add_child(header)
	var title := _label("Orvelia, la Séptima Mano", 13, UiTheme.BRASS_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_points_label = _label("", 10, UiTheme.AETHER_GOLD)
	_points_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_points_label)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)
	root.add_child(FolkPanelKit.rule(NpcSpeechStrip.accent(NpcDialogue.TRAINER)))

	var rows := VBoxContainer.new()
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", 1)
	root.add_child(rows)

	root.add_child(UiTheme.make_divider(Color(0.62, 0.50, 0.28, 0.32)))

	var respec_row := HBoxContainer.new()
	respec_row.add_theme_constant_override("separation", 6)
	root.add_child(respec_row)

	_respec_status_lbl = _label("", 8, UiTheme.TEXT_MUTED)
	_respec_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_respec_status_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_respec_status_lbl.clip_text = true
	respec_row.add_child(_respec_status_lbl)

	_respec_btn = Button.new()
	_respec_btn.name = "RespecAttributesButton"
	_respec_btn.text = "Reiniciar"
	_respec_btn.custom_minimum_size = Vector2(126.0, 18.0)
	_respec_btn.add_theme_font_size_override("font_size", 8)
	UiTheme.style_button(_respec_btn, UiTheme.TESLA_CYAN, false, 6, 1)
	_respec_btn.pressed.connect(_on_respec_pressed)
	respec_row.add_child(_respec_btn)

	_speech = NpcSpeechStrip.new(NpcDialogue.TRAINER)
	root.add_child(_speech)
	for def: Dictionary in ATTR_ROWS:
		var key: String = str(def["key"])
		var color: Color = def["color"] as Color
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		rows.add_child(row)

		var name_lbl := _label(str(def["label"]), 10, color)
		name_lbl.custom_minimum_size = Vector2(82.0, 0.0)
		row.add_child(name_lbl)
		var value := _label("0", 12, UiTheme.TEXT_PARCHMENT)
		value.custom_minimum_size = Vector2(26.0, 0.0)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(value)
		_value_labels[key] = value
		var gain := _label(str(def["gain"]), 8, UiTheme.TEXT_MUTED)
		gain.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gain.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gain.clip_text = true
		row.add_child(gain)
		_one_buttons.append(_make_button(row, "+1", key, 1))
		_five_buttons.append(_make_button(row, "+5", key, 5))

	_build_respec_confirm()


func _build_respec_confirm() -> void:
	_confirm_scrim = ColorRect.new()
	_confirm_scrim.name = "RespecConfirmOverlay"
	_confirm_scrim.visible = false
	_confirm_scrim.z_index = 1
	_confirm_scrim.color = Color(0.015, 0.014, 0.024, 0.80)
	_confirm_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_confirm_scrim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_scrim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(288.0, 0.0)
	card.add_theme_stylebox_override(
		"panel",
		UiTheme.make_ornate_panel(UiTheme.TESLA_CYAN, Color(0.072, 0.048, 0.064, 0.99), 12, 9)
	)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var heading := _label("Reiniciar atributos", 11, UiTheme.BRASS_BRIGHT)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(heading)

	vbox.add_child(UiTheme.make_divider(Color(0.26, 0.96, 0.90, 0.40)))

	_confirm_body = _label("", 8, UiTheme.TEXT_PARCHMENT)
	_confirm_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_body.custom_minimum_size = Vector2(256.0, 0.0)
	vbox.add_child(_confirm_body)

	_confirm_cost = _label("", 9, UiTheme.TESLA_CYAN)
	_confirm_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_confirm_cost)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 8)
	vbox.add_child(btns)

	_confirm_yes_btn = Button.new()
	_confirm_yes_btn.name = "RespecAttributesConfirmButton"
	_confirm_yes_btn.text = "Confirmar"
	_confirm_yes_btn.custom_minimum_size = Vector2(92.0, 21.0)
	_confirm_yes_btn.add_theme_font_size_override("font_size", 9)
	UiTheme.style_button(_confirm_yes_btn, UiTheme.TESLA_CYAN, true, 6, 2)
	_confirm_yes_btn.pressed.connect(_on_confirm_respec_pressed)
	btns.add_child(_confirm_yes_btn)

	_confirm_no_btn = Button.new()
	_confirm_no_btn.name = "RespecAttributesCancelButton"
	_confirm_no_btn.text = "Cancelar"
	_confirm_no_btn.custom_minimum_size = Vector2(82.0, 21.0)
	_confirm_no_btn.add_theme_font_size_override("font_size", 9)
	UiTheme.style_button(_confirm_no_btn, UiTheme.BRASS_BORDER, false, 6, 2)
	_confirm_no_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		_hide_respec_confirm()
	)
	btns.add_child(_confirm_no_btn)


func _make_button(row: HBoxContainer, text: String, key: String, amount: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(28.0, 18.0)
	btn.add_theme_font_size_override("font_size", 9)
	UiTheme.skin_button(btn, UiTheme.ButtonLevel.QUIET, UiTheme.BRASS_BRIGHT if amount == 1 else UiTheme.BRASS_BORDER, 2, 0)
	btn.pressed.connect(train.bind(key, amount))
	row.add_child(btn)
	return btn


func train(attr_key: String, amount: int) -> void:
	var spent: int = 0
	while spent < amount and GameState.spend_attribute_point(attr_key):
		spent += 1
	SoundManager.play_sfx("trainer_train" if spent > 0 else "shop_deny")
	_speech.say(NpcDialogue.train_reaction(attr_key, spent))
	refresh()


func refresh() -> void:
	var points: int = GameState.unspent_attr_points
	_points_label.text = "Sin puntos: sube de nivel" if points <= 0 else ("1 punto disponible" if points == 1 else "%d puntos disponibles" % points)
	_points_label.add_theme_color_override("font_color", UiTheme.AETHER_GOLD if points > 0 else UiTheme.TEXT_MUTED)
	var attrs: StatBlock = GameState.computed_stats.attributes
	for key: String in _value_labels:
		(_value_labels[key] as Label).text = str(attrs.get_attr(key))
	for btn: Button in _one_buttons:
		btn.disabled = points < 1
	for btn: Button in _five_buttons:
		btn.disabled = points < 5
	_refresh_respec_state()


func _refresh_respec_state() -> void:
	if _respec_btn == null:
		return
	var info: Dictionary = GameState.can_respec_attributes()
	var ok: bool = bool(info["ok"])
	var spent: int = int(info["spent"])
	var cost: int = int(info["cost"])
	var reason: String = str(info["reason"])
	if spent <= 0:
		_respec_btn.text = "Reiniciar"
		_respec_status_lbl.text = "Sin atributos asignados"
		_respec_status_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	else:
		_respec_btn.text = "Reiniciar · Gratis" if cost == 0 else "Reiniciar · %d Esq." % cost
		if not ok:
			_respec_status_lbl.text = "%s (tienes %d)" % [reason, GameState.shards]
			_respec_status_lbl.add_theme_color_override("font_color", Color("#FF94A0"))
		elif cost == 0:
			_respec_status_lbl.text = "1.er reinicio gratis hasta nv. %d" % GameState.RESPEC_FREE_MAX_LEVEL
			_respec_status_lbl.add_theme_color_override("font_color", UiTheme.AETHER_GOLD)
		else:
			_respec_status_lbl.text = "Esquirlas disponibles: %d" % GameState.shards
			_respec_status_lbl.add_theme_color_override("font_color", Color("#9BE8C8"))
	_respec_btn.disabled = not ok
	_respec_btn.tooltip_text = reason if not ok else ("Recupera %d %s" % [spent, "punto" if spent == 1 else "puntos"])
	if _confirm_scrim != null and _confirm_scrim.visible and not ok:
		_hide_respec_confirm()


func _on_respec_pressed() -> void:
	var info: Dictionary = GameState.can_respec_attributes()
	if not bool(info["ok"]):
		SoundManager.play_sfx("shop_deny")
		EventBus.toast_message.emit(str(info["reason"]), Color("#FF8A94"))
		_refresh_respec_state()
		return
	SoundManager.play_sfx("ui_click")
	var spent: int = int(info["spent"])
	var cost: int = int(info["cost"])
	var pts_txt: String = "1 punto de atributo" if spent == 1 else "%d puntos de atributo" % spent
	_confirm_body.text = "Recuperarás %s.\nLos atributos base y el equipo no cambian." % pts_txt
	if cost == 0:
		_confirm_cost.text = "Coste: Gratis (primer reinicio hasta nv. %d)" % GameState.RESPEC_FREE_MAX_LEVEL
		_confirm_cost.add_theme_color_override("font_color", Color("#7CFF9E"))
	else:
		_confirm_cost.text = "Coste: %d Esquirlas (tienes %d)" % [cost, GameState.shards]
		_confirm_cost.add_theme_color_override("font_color", UiTheme.TESLA_CYAN)
	_confirm_scrim.visible = true


func _hide_respec_confirm() -> void:
	if _confirm_scrim != null:
		_confirm_scrim.visible = false


func _on_confirm_respec_pressed() -> void:
	var res: Dictionary = GameState.respec_attributes()
	_hide_respec_confirm()
	if bool(res["ok"]):
		SoundManager.play_sfx("emerald_chime")
		_speech.say(NpcDialogue.pick(NpcDialogue.TRAINER, "respec"))
		var refunded: int = int(res["refunded"])
		EventBus.toast_message.emit(
			"Atributos reiniciados (+%d %s)" % [refunded, "punto" if refunded == 1 else "puntos"],
			UiTheme.TESLA_CYAN
		)
	else:
		SoundManager.play_sfx("shop_deny")
		EventBus.toast_message.emit(str(res["reason"]), Color("#FF8A94"))
	refresh()
