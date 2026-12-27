class_name ItemCard
extends VBoxContainer
## Contenido de la ficha de un objeto: qué es, si le sirve a este personaje, un número y lo que da.
## Manteniendo Alt enseña todas las cifras. La usan la ficha flotante y el detalle de la tienda.

signal rebuilt()

## La misma tecla que enseña el botín del suelo. Mayús no: parte pilas y es el Impulso.
const DETAIL_ACTION: String = "show_loot_labels"
const MAX_BONUSES: int = 4
const TOO_HIGH := Color("#FF6B73")
const DIM := Color("#6C7486")
const PLUS := Color("#8CE8C4")

var width: float = 168.0
var show_name: bool = true
## En detalle, la comparación con lo puesto va debajo; la ficha flotante la pone al lado.
var stacked: bool = true
var item: ItemInstance = null
var detailed: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 1)


func _process(_delta: float) -> void:
	if item != null and is_visible_in_tree() and detailed != Input.is_action_pressed(DETAIL_ACTION):
		show_item(item)


func show_item(it: ItemInstance) -> void:
	item = it
	detailed = it != null and Input.is_action_pressed(DETAIL_ACTION)
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if it == null or it.base_data == null:
		return
	if show_name:
		var rarity: Color = GameEnums.rarity_color(it.rarity)
		var title: Label = _line(it.display_name if it.display_name != "" else it.base_data.display_name, rarity, 11)
		title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_line(type_text(it), TOO_HIGH if it.level_block(GameState.level) != "" else UiTheme.TEXT_MUTED, 8)
	if not it.is_equippable():
		_plain(it)
	else:
		var v: ItemVerdict = ItemVerdict.of(it)
		_verdict(v)
		if detailed:
			_details(it, v)
		else:
			_summary(it, v)
	rebuilt.emit()


## "Rayo a dos manos · Nivel 8", "Casco · Nivel 3", "Consumible · 2 de 10".
static func type_text(it: ItemInstance) -> String:
	var d: ItemData = it.base_data
	if it.is_quest():
		return "Encargo de Juan"
	if not it.is_equippable():
		var what: String = "Consumible" if it.is_consumable() else "Material"
		return "%s · %d de %d" % [what, it.quantity, d.max_stack] if it.is_stackable() else what
	var kind: String = GameEnums.slot_name(d.equip_slot).trim_suffix(" 1").trim_suffix(" 2")
	if ItemScaling.is_attack_weapon(d):
		kind = "%s a %s" % [GameEnums.attack_style_name(d.attack_style), "dos manos" if d.handedness == GameEnums.WeaponHandedness.TWO_HAND else "una mano"]
	elif d.handedness == GameEnums.WeaponHandedness.OFFHAND_ONLY:
		kind = "Mano secundaria"
	return "%s · Nivel %d" % [kind, it.item_level]


## Una o dos líneas para lo que no se equipa.
static func plain_lines(it: ItemInstance) -> Array[String]:
	var d: ItemData = it.base_data
	var out: Array[String] = []
	if not it.is_consumable():
		return [d.description] if d.description != "" else out
	var p: Dictionary = d.use_params
	var heals: PackedStringArray = []
	if d.heal_hp > 0.0:
		heals.append("%d de vida" % roundi(d.heal_hp))
	if d.restore_mana > 0.0:
		heals.append("%d de maná" % roundi(d.restore_mana))
	if not heals.is_empty():
		out.append("Recuperas %s en %s s" % [" y ".join(heals), String.num(ItemData.DRINK_TIME if d.shares_wait() else ItemData.FOOD_TIME, 1).trim_suffix(".0").replace(".", ",")])
	match d.use_effect:
		"buff":
			out.append("%s durante %d s" % [", ".join(PackedStringArray((p["bonuses"] as StatBlock).get_summary_lines())), int(p["duration"])])
		"bomb":
			var after: String = str({"freeze": " y congela", "burn": " y prende fuego", "slow": " y ralentiza"}.get(str(p.get("status", "")), ""))
			out.append("Explota: %d de daño%s" % [roundi(float(p["damage"]) + float(p["per_level"]) * float(GameState.level - 1)), after])
		"return":
			out.append("Abre un portal de vuelta al Bastión")
		"shield":
			out.append("Escudo del %d %% de tu vida" % roundi(float(p["ratio"]) * 100.0))
	if out.is_empty() and d.description != "":
		out.append(d.description)
	return out


# --- Partes ------------------------------------------------------------------------

func _line(text: String, color: Color, font_size: int = 8, parent: Control = self) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if parent == self:
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(width, 0.0)
	parent.add_child(lbl)
	return lbl


func _row(separation: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", separation)
	return row


func _plain(it: ItemInstance) -> void:
	for text: String in it.get_tooltip_lines() if detailed else plain_lines(it):
		_line(text, UiTheme.TEXT_PARCHMENT)


func _verdict(v: ItemVerdict) -> void:
	var strip := PanelContainer.new()
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.custom_minimum_size = Vector2(width, 0.0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(v.color(), 0.14)
	style.border_color = v.color()
	style.border_width_left = 2
	style.content_margin_left = 6.0
	style.content_margin_right = 4.0
	style.anti_aliasing = false
	strip.add_theme_stylebox_override("panel", style)
	add_child(strip)
	var row: HBoxContainer = _row(6)
	strip.add_child(row)
	var word: Label = _line(v.word(), v.color(), 10, row)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if v.reason != "":
		var why: Label = _line(v.reason, UiTheme.TEXT_PARCHMENT, 8, row)
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		why.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _summary(it: ItemInstance, v: ItemVerdict) -> void:
	if roundf(v.value) != 0.0:
		var row: HBoxContainer = _row(4)
		add_child(row)
		_line(("%+d" if v.relative else "%d") % roundi(v.value), UiTheme.AETHER_GOLD, 14, row)
		_line(v.unit, UiTheme.TEXT_PARCHMENT, 9, row).size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if roundf(v.delta) != 0.0 and not v.rivals.is_empty():
			var diff: Label = _line("%s %d" % ["▲" if v.delta > 0.0 else "▼", absi(roundi(v.delta))], ItemVerdict.GAIN if v.delta > 0.0 else ItemVerdict.LOSS, 11, row)
			diff.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_versus(it, v)
	var rows: Array[Dictionary] = ItemVerdict.bonus_rows(it)
	for r: Dictionary in rows.slice(0, MAX_BONUSES):
		_line(str(r["text"]), ItemVerdict.LOSS if r["bad"] else (PLUS if r["useful"] else DIM), 9)
	if it.unique_effect_text != "":
		_line("★ " + it.unique_effect_text, UiTheme.BRASS_BRIGHT)
	var rest: int = rows.size() - MAX_BONUSES
	_line("%sAlt: ver todo" % ("y %d más · " % rest if rest > 0 else ""), DIM, 7)


# Contra qué se compara y en qué mano iría.
func _versus(it: ItemInstance, v: ItemVerdict) -> void:
	var place: String = ItemVerdict.place_name(v.slot, it)
	var weapon: bool = ItemScaling.is_attack_weapon(it.base_data)
	if v.kind == ItemVerdict.Kind.WORN:
		if weapon:
			_line(place, UiTheme.TEXT_MUTED)
		return
	if weapon:
		_line("%s%s" % [place, ": arrástrala a esa mano" if v.other_hand else ""], UiTheme.ARCANE_BLUE)
	if not v.rivals.is_empty():
		var names: PackedStringArray = []
		for r: ItemInstance in v.rivals:
			names.append(r.display_name)
		_line("En lugar de %s" % " y ".join(names), UiTheme.TEXT_MUTED)


func _details(it: ItemInstance, v: ItemVerdict) -> void:
	var desc: String = it.base_data.description
	var lines: Array[String] = it.get_tooltip_lines()
	# Con muchos bonos van en dos columnas para que quepa en pantalla.
	var grid: GridContainer = null
	if lines.filter(func(l: String) -> bool: return l.begins_with("+")).size() > 8:
		grid = GridContainer.new()
		grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 0)
	for text: String in lines:
		var col: Color = Color("#C6CEDC")
		if text == desc:
			col = UiTheme.TEXT_MUTED
		elif text.begins_with("★"):
			col = UiTheme.BRASS_BRIGHT
		elif text.begins_with("+"):
			col = PLUS
		elif text.begins_with("-"):
			col = ItemVerdict.LOSS
		if grid != null and text.begins_with("+"):
			if grid.get_parent() == null:
				add_child(grid)
			_line(text, col, 8, grid)
		else:
			_line(text, col)
	if stacked and not v.rivals.is_empty():
		add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.35)))
		fill_comparison(self, it, v, width)


## «Si cambias»: todas las diferencias, una por línea.
static func fill_comparison(box: Control, it: ItemInstance, v: ItemVerdict, wide: float) -> void:
	var rows: Array[Array] = [["Si cambias", 0.0]]
	for r: ItemInstance in v.rivals:
		rows.append([r.display_name, 0.0, GameEnums.rarity_color(r.rarity)])
	var diffs: Array[Array] = compare(it, v.rivals)
	if v.unit == "daño/s":
		_push_delta(diffs, "Daño/s", v.delta, "", 0)
	if diffs.is_empty():
		rows.append(["Sin diferencias", 0.0])
	for row: Array in rows + diffs:
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = str(row[0])
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(wide, 0.0)
		lbl.add_theme_font_size_override("font_size", 8)
		var sign_col: Color = UiTheme.TEXT_MUTED if float(row[1]) == 0.0 else (ItemVerdict.GAIN if float(row[1]) > 0.0 else ItemVerdict.LOSS)
		lbl.add_theme_color_override("font_color", row[2] as Color if row.size() > 2 else sign_col)
		box.add_child(lbl)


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


## Diferencias [texto, delta] de llevar item en vez de rivals, dato a dato.
static func compare(it: ItemInstance, rivals: Array[ItemInstance]) -> Array[Array]:
	var out: Array[Array] = []
	var mine: StatBlock = it.get_total_bonuses()
	var theirs := StatBlock.new()
	var d: ItemData = it.base_data
	var hit: Vector2 = it.damage_range()
	var dmg: float = (hit.x + hit.y) * 0.5
	var armor: float = it.armor() + mine.flat_armor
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
