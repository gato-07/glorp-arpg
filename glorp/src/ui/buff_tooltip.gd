class_name BuffTooltip
extends PanelContainer
## Recuadro flotante del HUD para las mejoras activas (efectos y desbordamiento) y la barra de XP.
## Sigue el aspecto del tooltip de habilidades (UiTheme.make_tooltip) y nunca captura clics.

const SCREEN_SIZE := Vector2(640.0, 360.0)
const MARGIN: float = 4.0
const MAX_WIDTH: float = 188.0
const NEGATIVE_COLOR: Color = Color("#FF8A94")
const XP_BONUS_COLOR: Color = Color("#7CFF9E")

## Nombres de respaldo si un efecto llega sin nombre visible (evita mostrar ids internos).
const KNOWN_NAMES: Dictionary = {
	"bell_joy": "Campana del Gozo",
	"poi_shrine": "Bendición de santuario",
	"bizarre_pact_hp": "Pacto de Bibb",
	"meal": "Comida de Moraga",
	"fury": "Elixir de Furia",
	"stone": "Elixir de Piedra",
	"haste": "Elixir de Prisa",
	"focus": "Elixir del Tercer Ojo",
	"hunter": "Suero del Cazador",
	"food": "Tentempié",
	"warranty": "Póliza de Garantía Extendida",
	"glorp_cola": "Refresco de Glorp 2711",
}

var _title_label: Label
var _lines_box: VBoxContainer
var _footer_label: Label
var _last_key: Array = []
var _last_border: Color = Color.TRANSPARENT
var _anchor: Rect2 = Rect2()
var _place_above: bool = false
var _avoid_rect: Rect2 = Rect2()


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 90
	resized.connect(_reposition)

	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 1)
	add_child(box)

	_title_label = Label.new()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_size_override("font_size", 9)
	_title_label.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	box.add_child(_title_label)

	_lines_box = VBoxContainer.new()
	_lines_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines_box.add_theme_constant_override("separation", 0)
	box.add_child(_lines_box)

	_footer_label = Label.new()
	_footer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_footer_label.add_theme_font_size_override("font_size", 8)
	_footer_label.add_theme_color_override("font_color", UiTheme.TESLA_CYAN)
	box.add_child(_footer_label)

	_apply_border(UiTheme.BRASS_BORDER)


## Título legible de un efecto activo: nunca devuelve un identificador interno vacío o crudo.
static func title_of(entry: Dictionary) -> String:
	var id: String = str(entry.get("id", ""))
	var raw: String = str(entry.get("name", "")).strip_edges()
	if raw != "" and raw != id:
		return raw
	if KNOWN_NAMES.has(id):
		return str(KNOWN_NAMES[id])
	return "Efecto activo"


## Líneas de efecto de una entrada de BuffState.get_active(), reutilizando StatBlock.get_summary_lines().
static func describe_lines(entry: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var bonuses: StatBlock = entry.get("bonuses", null) as StatBlock
	if bonuses != null:
		lines = bonuses.get_summary_lines()
	var id: String = str(entry.get("id", ""))
	var val: float = float(entry.get("value", 0.0))
	if lines.is_empty():
		if id == DawnBell.BUFF_ID:
			if absf(val) > 0.0001:
				lines.append("%+d%% Daño Blanco" % roundi(val * 100.0))
			else:
				lines.append("Bendición de Magia Blanca")
		elif absf(val) > 0.0001:
			lines.append("%+d%% Efecto activo" % roundi(val * 100.0))
		else:
			lines.append("Efecto temporal activo")
	return lines


## Formato corto para el contador de tiempo (p. ej. "42 s", "14:58"), alineado con _BuffStrip.
static func format_time_short(seconds: float) -> String:
	var left: float = maxf(0.0, seconds)
	if left < 60.0:
		return "%d s" % ceili(left)
	var total: int = int(left)
	return "%d:%02d" % [total / 60, total % 60]


## Texto de tiempo restante para el pie del recuadro, alineado con la cuenta atrás de la miniatura.
static func format_remaining(seconds: float) -> String:
	var left: float = maxf(0.0, seconds)
	if left < 60.0:
		var secs: int = ceili(left)
		return "Queda 1 s" if secs == 1 else "Quedan %d s" % secs
	var total: int = int(left)
	return "Quedan %d:%02d" % [total / 60, total % 60]


## Separador de miles con punto al estilo español (1240 -> "1.240").
static func format_int(value: int) -> String:
	var neg: bool = value < 0
	var digits: String = str(absi(value))
	var out: String = ""
	var n: int = digits.length()
	for i: int in range(n):
		if i > 0 and (n - i) % 3 == 0:
			out += "."
		out += digits[i]
	return ("-" + out) if neg else out


## Datos formateados de la barra de experiencia (respeta nivel máximo si existiera).
static func describe_xp(level: int, xp: int, xp_to_next: int, xp_bonus: float, is_max_level: bool = false) -> Dictionary:
	var lvl: int = maxi(1, level)
	var bonus_pct: int = roundi(maxf(0.0, xp_bonus) * 100.0)
	var footer: String = "+%d%% ganancia de XP activa" % bonus_pct if bonus_pct > 0 else ""
	if is_max_level or xp_to_next <= 0:
		return {
			"title": "Nivel %d (máximo)" % lvl,
			"lines": ["Experiencia al máximo"],
			"footer": footer,
		}
	var cur: int = maxi(0, xp)
	var need: int = maxi(1, xp_to_next)
	var missing: int = maxi(0, need - cur)
	var pct: int = clampi(floori(float(cur) * 100.0 / float(need)), 0, 99 if cur < need else 100)
	return {
		"title": "Nivel %d" % lvl,
		"lines": [
			"%s / %s XP (%d %%)" % [format_int(cur), format_int(need), pct],
			"Faltan %s para el nivel %d" % [format_int(missing), lvl + 1],
		],
		"footer": footer,
	}


## Muestra el recuadro de un efecto activo debajo de su miniatura.
func show_buff(entry: Dictionary, anchor_rect: Rect2) -> void:
	var title: String = title_of(entry)
	var lines: Array[String] = describe_lines(entry)
	var left: float = maxf(0.0, float(entry.get("remaining", 0.0)))
	var footer: String = format_remaining(left)
	var all_neg: bool = not lines.is_empty() and lines.all(func(l: String) -> bool: return l.begins_with("-"))
	var border_col: Color = UiTheme.CRIMSON_BLOOD if all_neg else UiTheme.BRASS_BORDER
	var title_col: Color = NEGATIVE_COLOR if all_neg else UiTheme.BRASS_BRIGHT
	var footer_col: Color = NEGATIVE_COLOR if left < 5.0 else UiTheme.TESLA_CYAN
	var styled: Array[Dictionary] = []
	for line: String in lines:
		styled.append({"text": line, "color": _line_color(line), "wrap": false})
	_present("buff", title, title_col, styled, footer, footer_col, border_col, anchor_rect, false, Rect2())


## Muestra la lista de efectos ocultos cuando hay más que miniaturas visibles.
func show_overflow(hidden_entries: Array, anchor_rect: Rect2) -> void:
	var count: int = hidden_entries.size()
	if count <= 0:
		hide_tooltip()
		return
	var title: String = "Otro efecto activo" if count == 1 else "Otros %d efectos activos" % count
	var styled: Array[Dictionary] = []
	for raw: Variant in hidden_entries:
		if not raw is Dictionary:
			continue
		var e: Dictionary = raw as Dictionary
		var name_txt: String = title_of(e)
		var time_txt: String = format_time_short(float(e.get("remaining", 0.0)))
		var summary: String = ", ".join(PackedStringArray(describe_lines(e)))
		styled.append({"text": "%s (%s)" % [name_txt, time_txt], "color": UiTheme.BRASS_BRIGHT, "wrap": false})
		styled.append({"text": "  " + summary, "color": _line_color(summary), "wrap": true})
	_present("overflow", title, UiTheme.BRASS_BRIGHT, styled, "", UiTheme.TESLA_CYAN, UiTheme.BRASS_BORDER, anchor_rect, false, Rect2())


## Muestra el recuadro de la barra de experiencia sobre la consola (esquivando la barra extra).
func show_xp(level: int, xp: int, xp_to_next: int, xp_bonus: float, anchor_rect: Rect2, avoid_rect: Rect2 = Rect2(), is_max_level: bool = false) -> void:
	var info: Dictionary = describe_xp(level, xp, xp_to_next, xp_bonus, is_max_level)
	var styled: Array[Dictionary] = []
	for line: String in info["lines"]:
		styled.append({"text": line, "color": UiTheme.TEXT_PARCHMENT, "wrap": false})
	_present("xp", str(info["title"]), UiTheme.BRASS_BRIGHT, styled, str(info["footer"]), XP_BONUS_COLOR, UiTheme.BRASS_BORDER, anchor_rect, true, avoid_rect)


func hide_tooltip() -> void:
	if not visible:
		return
	visible = false
	_last_key = []


## Texto completo visible (título, líneas y pie) para inspección y pruebas.
func full_text() -> String:
	var parts: PackedStringArray = []
	if _title_label != null and _title_label.text != "":
		parts.append(_title_label.text)
	if _lines_box != null:
		for child: Node in _lines_box.get_children():
			if child is Label and (child as Label).text != "":
				parts.append((child as Label).text)
	if _footer_label != null and _footer_label.visible and _footer_label.text != "":
		parts.append(_footer_label.text)
	return "\n".join(parts)


static func _line_color(line: String) -> Color:
	var trimmed: String = line.strip_edges()
	if trimmed.begins_with("-"):
		return NEGATIVE_COLOR
	if trimmed.contains("Ganancia de XP"):
		return XP_BONUS_COLOR
	return UiTheme.TEXT_PARCHMENT


func _apply_border(border_col: Color) -> void:
	if _last_border == border_col:
		return
	_last_border = border_col
	add_theme_stylebox_override("panel", UiTheme.make_tooltip(border_col, 6, 4))


func _present(
	mode: String,
	title: String,
	title_col: Color,
	lines: Array[Dictionary],
	footer: String,
	footer_col: Color,
	border_col: Color,
	anchor_rect: Rect2,
	place_above: bool,
	avoid_rect: Rect2
) -> void:
	var anchor_changed: bool = _anchor != anchor_rect or _place_above != place_above or _avoid_rect != avoid_rect
	_anchor = anchor_rect
	_place_above = place_above
	_avoid_rect = avoid_rect
	_apply_border(border_col)

	var body_key: Array = [mode, title, title_col, lines]
	var body_changed: bool = _last_key != body_key
	if body_changed:
		_last_key = body_key
		_title_label.text = title
		_title_label.add_theme_color_override("font_color", title_col)
		_rebuild_lines(lines)

	var show_footer: bool = footer != ""
	var footer_changed: bool = _footer_label.visible != show_footer or _footer_label.text != footer
	_footer_label.visible = show_footer
	_footer_label.text = footer
	_footer_label.add_theme_color_override("font_color", footer_col)

	var was_hidden: bool = not visible
	visible = true
	if was_hidden or body_changed or footer_changed:
		reset_size()
		_reposition()
	elif anchor_changed:
		_reposition()


func _rebuild_lines(lines: Array[Dictionary]) -> void:
	for child: Node in _lines_box.get_children():
		_lines_box.remove_child(child)
		child.queue_free()
	for row: Dictionary in lines:
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = str(row["text"])
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", row["color"] as Color)
		if bool(row.get("wrap", false)):
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.custom_minimum_size = Vector2(MAX_WIDTH - 12.0, 0.0)
		_lines_box.add_child(lbl)


func _reposition() -> void:
	if not visible:
		return
	var min_sz: Vector2 = get_combined_minimum_size()
	var panel_sz := Vector2(maxf(size.x, min_sz.x), maxf(size.y, min_sz.y))
	var tx: float
	var ty: float
	if _place_above:
		tx = _anchor.position.x + _anchor.size.x * 0.5 - panel_sz.x * 0.5
		tx = clampf(tx, MARGIN, maxf(MARGIN, SCREEN_SIZE.x - panel_sz.x - MARGIN))
		var top_limit: float = _anchor.position.y
		if _avoid_rect.has_area() and tx + panel_sz.x > _avoid_rect.position.x and tx < _avoid_rect.end.x:
			top_limit = minf(top_limit, _avoid_rect.position.y)
		ty = top_limit - panel_sz.y - 2.0
		if ty < MARGIN:
			ty = _anchor.end.y + 3.0
	else:
		tx = clampf(_anchor.position.x, MARGIN, maxf(MARGIN, SCREEN_SIZE.x - panel_sz.x - MARGIN))
		ty = _anchor.end.y + 3.0
		if ty + panel_sz.y > SCREEN_SIZE.y - MARGIN:
			ty = _anchor.position.y - panel_sz.y - 3.0
	tx = clampf(tx, MARGIN, maxf(MARGIN, SCREEN_SIZE.x - panel_sz.x - MARGIN))
	ty = clampf(ty, MARGIN, maxf(MARGIN, SCREEN_SIZE.y - panel_sz.y - MARGIN))
	position = Vector2(roundf(tx), roundf(ty))
