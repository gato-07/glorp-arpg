class_name ItemTooltip
extends PanelContainer

const MAX_TOOLTIP_WIDTH: float = 176.0
const TOO_HIGH := Color("#FF6B73")

var _title_label: Label
var _separator: ColorRect
var _lines_box: VBoxContainer
var _compare_line: ColorRect
var _compare_box: VBoxContainer
var _current_item: ItemInstance = null
var _last_screen_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	top_level = true
	# El texto con saltos de línea tarda un cuadro en fijar su altura.
	resized.connect(func() -> void: _clamp_to_viewport(_last_screen_pos))

	_apply_border_color(GameEnums.rarity_color(GameEnums.ItemRarity.COMMON))

	var root_box := VBoxContainer.new()
	root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_theme_constant_override("separation", 2)
	var columns := HBoxContainer.new()
	columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_theme_constant_override("separation", 6)
	add_child(columns)
	columns.add_child(root_box)
	_compare_line = UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.45), true)
	columns.add_child(_compare_line)
	_compare_box = VBoxContainer.new()
	_compare_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compare_box.add_theme_constant_override("separation", 1)
	columns.add_child(_compare_box)

	_title_label = Label.new()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_size_override("font_size", 11)
	_title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_title_label.add_theme_constant_override("shadow_offset_x", 1)
	_title_label.add_theme_constant_override("shadow_offset_y", 1)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.custom_minimum_size = Vector2(118.0, 0.0)
	root_box.add_child(_title_label)

	_separator = UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.65))
	root_box.add_child(_separator)

	_lines_box = VBoxContainer.new()
	_lines_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines_box.add_theme_constant_override("separation", 1)
	root_box.add_child(_lines_box)
	UiTheme.attach_corner_rivets(self)


func show_item(item: ItemInstance, screen_pos: Vector2) -> void:
	if item == null:
		hide_tooltip()
		return

	_current_item = item
	_last_screen_pos = screen_pos

	var rarity_col: Color = GameEnums.rarity_color(item.rarity)
	_apply_border_color(rarity_col)

	var item_name: String = item.display_name
	if item_name == "" and item.base_data != null:
		item_name = item.base_data.display_name
	if item_name == "":
		item_name = "Objeto"

	_title_label.text = item_name
	_title_label.add_theme_color_override("font_color", rarity_col)
	_separator.color = Color(rarity_col.r, rarity_col.g, rarity_col.b, 0.60)

	_clear(_lines_box)
	_fill_comparison(item)

	var desc_text: String = ""
	if item.base_data != null:
		desc_text = item.base_data.description

	var need: int = item.required_level()
	if need > 1:
		var reached: bool = GameState.level >= need
		_add_line(_lines_box, "Requiere nivel %d" % need if reached else "Requiere nivel %d (tienes %d)" % [need, GameState.level], UiTheme.TEXT_MUTED if reached else TOO_HIGH)
	var lines: Array[String] = item.get_tooltip_lines()
	# Con muchos afijos los bonos van en dos columnas para que quepa en pantalla.
	var bonus_grid: GridContainer = null
	if lines.filter(func(l: String) -> bool: return l.begins_with("+")).size() > 9:
		bonus_grid = GridContainer.new()
		bonus_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bonus_grid.columns = 2
		bonus_grid.add_theme_constant_override("h_separation", 6)
		bonus_grid.add_theme_constant_override("v_separation", 1)
	for i: int in range(lines.size()):
		var line_text: String = lines[i]
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = line_text
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.add_theme_color_override("font_color", _pick_line_color(line_text, desc_text, i == lines.size() - 1))
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 1)
		if line_text.length() > 26:
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.custom_minimum_size = Vector2(MAX_TOOLTIP_WIDTH - 14.0, 0.0)
		if bonus_grid != null and line_text.begins_with("+"):
			if bonus_grid.get_parent() == null:
				_lines_box.add_child(bonus_grid)
			bonus_grid.add_child(lbl)
		else:
			_lines_box.add_child(lbl)

	visible = true
	reset_size()
	_clamp_to_viewport(screen_pos)
	call_deferred("_clamp_deferred")


## Aviso corto con el mismo marco (por ejemplo, el nombre de una ranura vacía).
func show_text(title: String, body: String, screen_pos: Vector2) -> void:
	_current_item = null
	_last_screen_pos = screen_pos
	_apply_border_color(UiTheme.BRASS_BORDER)
	_title_label.text = title
	_title_label.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	_separator.color = Color(0.72, 0.57, 0.27, 0.5)
	_clear(_lines_box)
	_clear(_compare_box)
	_compare_box.visible = false
	_compare_line.visible = false
	_add_line(_lines_box, body, UiTheme.TEXT_MUTED)
	visible = true
	reset_size()
	_clamp_to_viewport(screen_pos)
	_clamp_deferred.call_deferred()


func _clear(box: VBoxContainer) -> void:
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _add_line(box: VBoxContainer, text: String, color: Color, width: float = 0.0) -> void:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 9)
	lbl.add_theme_color_override("font_color", color)
	if width > 0.0:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(width, 0.0)
	box.add_child(lbl)


## Piezas que saldrían al equipar esta; vacío si ya está puesta o no hay nada que comparar.
static func rivals_of(item: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var eq: Equipment = GameState.equipment
	if item == null or not item.is_equippable() or eq == null or eq.slots.values().has(item):
		return out
	var slot: int = eq.get_default_slot_for(item)
	var slots: Array[int] = [slot]
	if item.base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND:
		slots.append(GameEnums.EquipSlot.OFF_HAND)
	elif slot == GameEnums.EquipSlot.OFF_HAND and eq.is_offhand_blocked_by_two_hand():
		slots = [GameEnums.EquipSlot.MAIN_HAND]
	for s: int in slots:
		var worn: ItemInstance = eq.get_item(s)
		if worn != null:
			out.append(worn)
	return out


const _COMPARED: Array[Array] = [
	["strength", "Fuerza", 1.0, ""], ["dexterity", "Destreza", 1.0, ""], ["vitality", "Vitalidad", 1.0, ""],
	["intelligence", "Inteligencia", 1.0, ""], ["white_magic", "M. Blanca", 1.0, ""], ["dark_magic", "M. Oscura", 1.0, ""],
	["bizarre_tech", "Tech Bizarra", 1.0, ""], ["flat_hp", "Vida", 1.0, ""], ["flat_mana", "Maná", 1.0, ""],
	["flat_physical_damage", "D. Físico", 1.0, ""], ["flat_white_damage", "D. Blanco", 1.0, ""],
	["flat_dark_damage", "D. Oscuro", 1.0, ""], ["flat_tech_damage", "D. Tech", 1.0, ""],
	["crit_chance_bonus", "Crítico", 100.0, "%"], ["move_speed_bonus", "Movimiento", 1.0, ""],
	["life_leech_bonus", "Robo de vida", 100.0, "%"], ["tech_proc_bonus", "Proc Tech", 100.0, "%"],
	["cooldown_reduction_bonus", "Enfriam.", 100.0, "%"], ["res_physical", "R. Física", 100.0, "%"],
	["res_white", "R. Blanca", 100.0, "%"], ["res_dark", "R. Oscura", 100.0, "%"], ["res_tech", "R. Tech", 100.0, "%"],
]


## Lo que cambia de verdad en la ficha del personaje al ponérselo, ya con sus atributos y todos los
## bonos: [texto, delta] del daño de arma por segundo y por golpe. Vacío si no se puede calcular.
static func real_change(item: ItemInstance, rivals: Array[ItemInstance]) -> Array[Array]:
	var out: Array[Array] = []
	var now: Equipment = GameState.equipment
	if now == null or not item.is_equippable():
		return out
	var then := Equipment.new()
	then.slots = now.slots.duplicate()
	var slot: int = now.get_default_slot_for(item)
	for s: int in then.slots:
		if then.slots[s] != null and rivals.has(then.slots[s]):
			then.slots[s] = null
	then.slots[slot] = item
	var a: ComputedStats = _sheet(now)
	var b: ComputedStats = _sheet(then)
	_push_delta(out, "DPS real", (b.min_damage + b.max_damage) * 0.5 * b.attack_speed - (a.min_damage + a.max_damage) * 0.5 * a.attack_speed, "", 0)
	_push_delta(out, "Daño por golpe", (b.min_damage + b.max_damage - a.min_damage - a.max_damage) * 0.5, "", 0)
	return out


static func _sheet(eq: Equipment) -> ComputedStats:
	var passive: StatBlock = GameState.skill_tree.get_total_passive_bonuses() if GameState.skill_tree != null else StatBlock.new()
	passive.add_inplace(GameState.buffs.get_total())
	return StatCalculator.compute(GameState.level, GameState.allocated_attrs, passive, eq.get_total_stat_bonuses(), eq.get_weapon_summary())


## Diferencias [texto, delta] de llevar item en vez de rivals.
static func compare(item: ItemInstance, rivals: Array[ItemInstance]) -> Array[Array]:
	var out: Array[Array] = []
	var mine: StatBlock = item.get_total_bonuses()
	var theirs := StatBlock.new()
	var d: ItemData = item.base_data
	var hit: Vector2 = item.damage_range()
	var dmg: float = (hit.x + hit.y) * 0.5
	var armor: float = item.armor() + mine.flat_armor
	var speed: float = mine.attack_speed_bonus + (d.base_attack_speed if d.base_max_damage > 0.0 else 0.0)
	var rival_armed: bool = false
	for r: ItemInstance in rivals:
		theirs.add_inplace(r.get_total_bonuses())
		var hits: bool = r.base_data.base_max_damage > 0.0
		dmg -= (r.damage_range().x + r.damage_range().y) * 0.5
		armor -= r.armor()
		if hits and not rival_armed:
			rival_armed = true
			speed -= r.base_data.base_attack_speed
	armor -= theirs.flat_armor
	speed -= theirs.attack_speed_bonus
	_push_delta(out, "Daño del arma", dmg, "")
	_push_delta(out, "Armadura", armor, "")
	# La velocidad base solo es comparable entre dos armas
	if (d.base_max_damage > 0.0) == rival_armed:
		_push_delta(out, "Vel. ataque", speed, "", 2)
	for f: Array in _COMPARED:
		_push_delta(out, str(f[1]), (float(mine.get(f[0])) - float(theirs.get(f[0]))) * float(f[2]), str(f[3]))
	return out


static func _push_delta(out: Array[Array], label: String, delta: float, suffix: String, decimals: int = 1) -> void:
	var v: float = snappedf(delta, pow(10.0, -decimals))
	if is_zero_approx(v):
		return
	var num: String = String.num(absf(v), decimals)
	if num.contains("."):
		num = num.rstrip("0").rstrip(".")
	out.append(["%s %s%s %s" % ["▲" if v > 0.0 else "▼", num, suffix, label], v])


func _fill_comparison(item: ItemInstance) -> void:
	_clear(_compare_box)
	var rivals: Array[ItemInstance] = rivals_of(item)
	_compare_box.visible = not rivals.is_empty()
	_compare_line.visible = _compare_box.visible
	if rivals.is_empty():
		return
	_add_line(_compare_box, "Si cambias", UiTheme.TEXT_MUTED)
	for r: ItemInstance in rivals:
		_add_line(_compare_box, r.display_name, GameEnums.rarity_color(r.rarity), 104.0)
	var rows: Array[Array] = real_change(item, rivals) + compare(item, rivals)
	if rows.is_empty():
		_add_line(_compare_box, "Sin diferencias", UiTheme.TEXT_MUTED)
	for row: Array in rows:
		_add_line(_compare_box, str(row[0]), Color("#7CE88C") if float(row[1]) > 0.0 else Color("#FF7A85"))


func update_position(screen_pos: Vector2) -> void:
	if not visible:
		return
	_last_screen_pos = screen_pos
	_clamp_to_viewport(screen_pos)


func hide_tooltip() -> void:
	visible = false
	_current_item = null


func _clamp_deferred() -> void:
	if visible:
		reset_size()
		_clamp_to_viewport(_last_screen_pos)


func _clamp_to_viewport(screen_pos: Vector2) -> void:
	var vp_size := Vector2(640.0, 360.0)
	var vp: Viewport = get_viewport()
	if vp != null:
		var rect_size: Vector2 = vp.get_visible_rect().size
		if rect_size.x > 0.0 and rect_size.y > 0.0:
			vp_size = rect_size

	var min_sz: Vector2 = get_combined_minimum_size()
	var panel_sz := Vector2(maxf(size.x, min_sz.x), maxf(size.y, min_sz.y))

	var margin: float = 4.0
	var target_x: float = screen_pos.x + 10.0
	var target_y: float = screen_pos.y + 8.0

	if target_x + panel_sz.x > vp_size.x - margin:
		target_x = screen_pos.x - panel_sz.x - 8.0
	if target_y + panel_sz.y > vp_size.y - margin:
		target_y = screen_pos.y - panel_sz.y - 6.0

	target_x = clampf(target_x, margin, maxf(margin, vp_size.x - panel_sz.x - margin))
	target_y = clampf(target_y, margin, maxf(margin, vp_size.y - panel_sz.y - margin))

	global_position = Vector2(roundf(target_x), roundf(target_y))


func _pick_line_color(line_text: String, desc_text: String, is_last: bool) -> Color:
	if is_last and desc_text != "" and line_text == desc_text:
		return UiTheme.TEXT_MUTED
	if line_text.begins_with("★"):
		return UiTheme.BRASS_BRIGHT
	if line_text.find("Magia Blanca") != -1:
		return UiTheme.AETHER_GOLD
	if line_text.find("Magia Oscura") != -1:
		return UiTheme.VOID_VIOLET
	if line_text.find("Tech Bizarra") != -1:
		return UiTheme.TESLA_CYAN
	if line_text.begins_with("+"):
		return Color("#8CE8C4")
	if line_text.begins_with("Restaura"):
		return Color("#7CE88C")
	if line_text.begins_with("DPS del arma") or line_text.begins_with("Total: "):
		return UiTheme.AETHER_GOLD
	if line_text.begins_with("Daño base") or line_text.begins_with("Armadura base"):
		return UiTheme.TEXT_PARCHMENT
	if line_text.begins_with("Cantidad"):
		return UiTheme.BRASS_BRIGHT
	return Color("#C6CEDC")


func _apply_border_color(border_col: Color) -> void:
	var sb := UiTheme.make_ornate_panel(border_col, UiTheme.PANEL_BG, 8, 6)
	add_theme_stylebox_override("panel", sb)
