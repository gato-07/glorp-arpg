class_name CharacterPanel
extends PanelContainer
## Hoja de personaje de solo lectura. Los puntos de atributo se gastan con la maestra del Bastión.

signal closed()
signal edit_origin_requested()

const ATTRS: Array[Dictionary] = [
	{"key": "strength", "label": "Fuerza", "color": Color("#E0D8C8")},
	{"key": "dexterity", "label": "Destreza", "color": Color("#9CE8B4")},
	{"key": "vitality", "label": "Vitalidad", "color": Color("#FF7A85")},
	{"key": "intelligence", "label": "Inteligencia", "color": Color("#74C7FF")},
	{"key": "white_magic", "label": "Magia Blanca", "color": Color("#FFF3A8")},
	{"key": "dark_magic", "label": "Magia Oscura", "color": Color("#B46BFF")},
	{"key": "bizarre_tech", "label": "Tech Bizarra", "color": Color("#42F5E6")},
]
const OFFENSE: Array[Dictionary] = [
	{"key": "dps", "label": "Daño/s"},
	{"key": "dmg_phys", "label": "Daño físico"},
	{"key": "dmg_white", "label": "Daño blanco"},
	{"key": "dmg_dark", "label": "Daño oscuro"},
	{"key": "dmg_tech", "label": "Daño tech"},
	{"key": "crit", "label": "Crítico"},
	{"key": "aspeed", "label": "Vel. ataque"},
	{"key": "tech_proc", "label": "Proc tech"},
	{"key": "cdr", "label": "Enfriamiento"},
]
const DEFENSE: Array[Dictionary] = [
	{"key": "hp", "label": "Vida"},
	{"key": "mana", "label": "Maná"},
	{"key": "regen", "label": "Regen. V / M"},
	{"key": "armor", "label": "Armadura"},
	{"key": "leech", "label": "Robo de vida"},
	{"key": "mspeed", "label": "Movimiento"},
	{"key": "res_a", "label": "Res. fís. / blanca"},
	{"key": "res_b", "label": "Res. osc. / tech"},
	{"key": "xp_gain", "label": "Ganancia de XP"},
]

var _level_label: Label
var _xp_bar: ProgressBar
var _xp_label: Label
var _note_label: Label
var _story_label: Label
var _story_button: Button
var _values: Dictionary = {}
var _names: Dictionary = {}


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(440.0, 268.0)
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, Color(0.050, 0.058, 0.090, 0.97), 10, 8))
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.TESLA_CYAN)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root.add_child(header)
	_level_label = _label("Nivel 1", 13, UiTheme.BRASS_BRIGHT)
	header.add_child(_level_label)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0.0, 5.0)
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_xp_bar.show_percentage = false
	_xp_bar.add_theme_stylebox_override("background", UiTheme.make_bar_style(Color(0.07, 0.08, 0.12, 0.95), UiTheme.BRASS_DARK))
	_xp_bar.add_theme_stylebox_override("fill", UiTheme.make_bar_style(UiTheme.BRASS_BRIGHT, Color(0.0, 0.0, 0.0, 0.0)))
	header.add_child(_xp_bar)
	_xp_label = _label("", 8, UiTheme.TEXT_MUTED)
	_xp_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_xp_label)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		visible = false
		closed.emit()
	)
	header.add_child(close_btn)
	root.add_child(UiTheme.make_divider())
	var story_row := HBoxContainer.new()
	story_row.add_theme_constant_override("separation", 8)
	root.add_child(story_row)
	var story_title := _label("Origen", 9, UiTheme.BRASS_BRIGHT)
	story_title.custom_minimum_size.x = 44.0
	story_row.add_child(story_title)
	_story_label = _label("Aún sin escribir. Tu historia empieza cuando quieras.", 8, UiTheme.TEXT_MUTED)
	_story_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_label.custom_minimum_size.y = 26.0
	_story_label.max_lines_visible = 2
	_story_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_WORD_ELLIPSIS
	_story_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	story_row.add_child(_story_label)
	_story_button = TitleScreen.make_button("Escribir", false, edit_origin_requested.emit, 54.0, 8)
	story_row.add_child(_story_button)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	root.add_child(body)
	_add_column(body, "Atributos", ATTRS)
	body.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.25), true))
	_add_column(body, "Ofensiva", OFFENSE)
	body.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.25), true))
	_add_column(body, "Defensa", DEFENSE)

	_note_label = _label("", 9, UiTheme.AETHER_GOLD)
	_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_note_label)

	EventBus.player_stats_changed.connect(refresh)
	EventBus.player_level_changed.connect(_on_level_changed)
	refresh()


func _label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _add_column(parent: HBoxContainer, title: String, entries: Array[Dictionary]) -> void:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_stretch_ratio = 0.85 if title == "Atributos" else 1.0
	col.add_theme_constant_override("separation", 4)
	parent.add_child(col)
	col.add_child(_label(title, 10, UiTheme.BRASS_BRIGHT))
	for entry: Dictionary in entries:
		var row := HBoxContainer.new()
		col.add_child(row)
		var name_lbl := _label(str(entry["label"]), 9, entry.get("color", UiTheme.TEXT_MUTED) as Color)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_lbl)
		var value := _label("-", 9, UiTheme.TEXT_PARCHMENT)
		row.add_child(value)
		_values[entry["key"]] = value
		_names[entry["key"]] = name_lbl


func _on_level_changed(_level: int, _xp: int, _xp_to_next: int, _unspent: int) -> void:
	refresh()


func refresh() -> void:
	if _story_label != null:
		# Aquí solo asoma el comienzo; entera se lee en el editor.
		var story: String = GameState.origin_story.strip_edges()
		_story_label.text = story.replace("\n", " ") if story != "" else "Aún sin escribir. Tu historia empieza cuando quieras."
		_story_button.text = "Editar" if story != "" else "Escribir"
	_level_label.text = "Nivel %d" % GameState.level
	if GameState.character_name != "":
		_level_label.text = "%s · Nivel %d" % [GameState.character_name, GameState.level]
	_xp_bar.max_value = maxf(1.0, float(GameState.xp_to_next))
	_xp_bar.value = float(GameState.xp)
	_xp_label.text = "%d / %d XP" % [GameState.xp, GameState.xp_to_next]

	var points: int = GameState.unspent_attr_points
	_note_label.visible = points > 0
	_note_label.text = "%d %s de atributo sin usar: habla con Orvelia en el Bastión" % [points, "punto" if points == 1 else "puntos"]

	var s: ComputedStats = GameState.computed_stats
	if s == null:
		return
	for def: Dictionary in ATTRS:
		_set_value(str(def["key"]), str(s.attributes.get_attr(str(def["key"]))))
	_set_value("dmg_phys", "%d-%d" % [roundi(s.min_damage), roundi(s.max_damage)])
	# El mismo número que enseñan las fichas; con dos armas, el de cada botón del ratón.
	var eq: Equipment = GameState.equipment
	var both: bool = eq.is_dual_wielding()
	(_names["dps"] as Label).text = "Daño/s izq. / der." if both else "Daño/s"
	_set_value("dps", "%d / %d" % [roundi(ItemVerdict.dps(GameState.hand_stats(GameEnums.EquipSlot.MAIN_HAND))), roundi(ItemVerdict.dps(GameState.hand_stats(GameEnums.EquipSlot.OFF_HAND)))] if both else str(roundi(ItemVerdict.dps(s))))
	_set_value("dmg_white", str(roundi(s.white_damage)))
	_set_value("dmg_dark", str(roundi(s.dark_damage)))
	_set_value("dmg_tech", str(roundi(s.tech_damage)))
	_set_value("crit", "%.1f%% ×%.2f" % [s.crit_chance * 100.0, s.crit_multiplier])
	_set_value("aspeed", "%.2f" % s.attack_speed)
	_set_value("tech_proc", "%.1f%%" % (s.tech_proc_chance * 100.0))
	_set_value("cdr", "%.1f%%" % -(s.cooldown_reduction * 100.0) if s.cooldown_reduction > 0.0 else "0.0%")
	_set_value("hp", str(roundi(s.max_hp)))
	_set_value("mana", str(roundi(s.max_mana)))
	_set_value("regen", "%.1f / %.1f" % [s.hp_regen, s.mana_regen])
	_set_value("armor", str(roundi(s.armor)))
	_set_value("leech", "%.1f%%" % (s.life_leech * 100.0))
	_set_value("mspeed", str(roundi(s.move_speed)))
	_set_value("res_a", "%d%% / %d%%" % [roundi(s.res_physical * 100.0), roundi(s.res_white * 100.0)])
	_set_value("res_b", "%d%% / %d%%" % [roundi(s.res_dark * 100.0), roundi(s.res_tech * 100.0)])
	_set_value("xp_gain", "%+d%%" % roundi(s.xp_gain * 100.0) if s.xp_gain > 0.0 else "0%")


func _set_value(key: String, text: String) -> void:
	(_values[key] as Label).text = text
