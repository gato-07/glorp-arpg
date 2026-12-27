class_name TrainerPanel
extends PanelContainer
## Único lugar donde se gastan puntos de atributo.

signal closed()

const PANEL_SIZE: Vector2 = Vector2(456.0, 252.0)

# Los textos reflejan los coeficientes de StatCalculator.compute().
const ATTR_ROWS: Array[Dictionary] = [
	{"key": "strength", "label": "Fuerza", "color": Color("#E0D8C8"), "gain": "+4.9 daño de arma · +1.8 habilidad física · +1.2 armadura"},
	{"key": "dexterity", "label": "Destreza", "color": Color("#9CE8B4"), "gain": "+0.6% crítico · vel. de ataque y movimiento"},
	{"key": "vitality", "label": "Vitalidad", "color": Color("#FF7A85"), "gain": "+14 vida · +0.15 regeneración"},
	{"key": "intelligence", "label": "Inteligencia", "color": Color("#74C7FF"), "gain": "+8 maná · +0.35 regen. · +0.5% res. tech"},
	{"key": "white_magic", "label": "Magia Blanca", "color": Color("#FFF3A8"), "gain": "+2.2 daño blanco · regen. · +0.8% res. oscura"},
	{"key": "dark_magic", "label": "Magia Oscura", "color": Color("#B46BFF"), "gain": "+2.2 daño oscuro · +2% daño crít. · +0.4% robo"},
	{"key": "bizarre_tech", "label": "Tech Bizarra", "color": Color("#42F5E6"), "gain": "+2.2 daño tech · +1.5% proc · +0.8% CDR"},
]

var _points_label: Label
var _value_labels: Dictionary = {}
var _one_buttons: Array[Button] = []
var _five_buttons: Array[Button] = []
var _speech: NpcSpeechStrip


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, Color(0.070, 0.044, 0.056, 0.97), 10, 8))
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.TESLA_CYAN)
	_build()
	EventBus.player_stats_changed.connect(_refresh_if_visible)
	EventBus.player_level_changed.connect(_on_level_changed)


func open_panel() -> void:
	visible = true
	size = PANEL_SIZE
	position = Vector2(roundf((get_viewport_rect().size.x - PANEL_SIZE.x) * 0.5), 36.0)
	refresh()
	_speech.say(NpcDialogue.pick(NpcDialogue.TRAINER, "open" if GameState.unspent_attr_points > 0 else "empty"))


func close_panel() -> void:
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


func _label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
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
	root.add_child(UiTheme.make_divider())

	var rows := VBoxContainer.new()
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	rows.add_theme_constant_override("separation", 2)
	root.add_child(rows)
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


func _make_button(row: HBoxContainer, text: String, key: String, amount: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(28.0, 20.0)
	btn.add_theme_font_size_override("font_size", 9)
	UiTheme.style_button(btn, UiTheme.BRASS_BRIGHT if amount == 1 else UiTheme.BRASS_BORDER, false, 2, 1)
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
