class_name UiTheme
extends RefCounted

# Medieval Forged Iron x Tarnished Brass/Gold x Bizarre Cyan Conduit palette
const PANEL_BG: Color = Color(0.047, 0.050, 0.078, 0.97)
const BG_OBSIDIAN: Color = Color("#0B0D14")
const BG_SLATE: Color = Color("#121622")
const IRON_DARK: Color = Color("#1E2433")
const IRON_MID: Color = Color("#2C354A")
const BRASS_DARK: Color = Color("#6B5022")
const BRASS_BORDER: Color = Color("#B89246")
const BRASS_BRIGHT: Color = Color("#F0CA74")
const TESLA_CYAN: Color = Color("#42F5E6")
const VOID_VIOLET: Color = Color("#B46BFF")
const AETHER_GOLD: Color = Color("#FFF3A8")
const ARCANE_BLUE: Color = Color("#74C7FF")
const CRIMSON_BLOOD: Color = Color("#C93444")
const TEXT_PARCHMENT: Color = Color("#EDE5D2")
const TEXT_MUTED: Color = Color("#989FB0")


# Herrajes del marco: esquineros con roleos, filete interior y un ojo como cimera.
class _CornerRivetsOverlay:
	extends Control

	var rivet_color: Color = Color("#F0CA74")
	var arcane_color: Color = Color(0.26, 0.96, 0.90, 0.38)

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		z_index = 2

	func _ready() -> void:
		var p: Control = get_parent() as Control
		if p != null and not p.resized.is_connected(queue_redraw):
			p.resized.connect(queue_redraw)
		call_deferred("queue_redraw")

	func _draw() -> void:
		var p: Control = get_parent() as Control
		if p == null:
			return
		var tl: Vector2 = -position.round()
		var br: Vector2 = tl + p.size.round()
		var w: float = br.x - tl.x
		var h: float = br.y - tl.y
		if w < 16.0 or h < 16.0:
			return
		if w < 90.0 or h < 60.0:
			for pt: Vector2 in [tl, Vector2(br.x - 2.0, tl.y), Vector2(tl.x, br.y - 2.0), br - Vector2(2.0, 2.0)]:
				draw_rect(Rect2(pt, Vector2(2.0, 2.0)), rivet_color)
			return

		var hair := Color(rivet_color.r, rivet_color.g, rivet_color.b, 0.16)
		draw_rect(Rect2(tl + Vector2(3.5, 3.5), Vector2(w - 7.0, h - 7.0)), hair, false, 1.0)

		var tex: Texture2D = UiArt.corner()
		var gem := Color(arcane_color.r, arcane_color.g, arcane_color.b, 1.0)
		for c: Array in [[tl, Vector2(1.0, 1.0)], [Vector2(br.x, tl.y), Vector2(-1.0, 1.0)], [Vector2(tl.x, br.y), Vector2(1.0, -1.0)], [br, Vector2(-1.0, -1.0)]]:
			draw_set_transform(c[0] as Vector2, 0.0, c[1] as Vector2)
			draw_texture(tex, Vector2(-7.0, -7.0))
			draw_rect(Rect2(-1.0, 0.0, 3.0, 1.0), gem)
			draw_rect(Rect2(0.0, -1.0, 1.0, 3.0), gem)
		draw_set_transform(Vector2.ZERO)
		if w >= 180.0:
			draw_texture(UiArt.crest(), Vector2(floorf(tl.x + w * 0.5) - 30.0, tl.y - 8.0))


static func make_ornate_panel(
	border_color: Color = BRASS_BORDER,
	bg_color: Color = Color(0.055, 0.062, 0.095, 0.96),
	pad_h: int = 8,
	pad_v: int = 6
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color.darkened(0.12)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	# Contorno de hierro casi negro alrededor del filete de latón
	sb.shadow_color = Color(0.03, 0.025, 0.045, 0.90)
	sb.shadow_size = 2
	sb.anti_aliasing = false
	return sb


static func make_sub_panel(
	border_color: Color = Color(0.45, 0.36, 0.20, 0.72),
	bg_color: Color = Color(0.064, 0.076, 0.114, 0.92),
	pad_h: int = 6,
	pad_v: int = 5
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = Color(border_color.r, border_color.g, border_color.b, border_color.a * 0.62)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = float(pad_h)
	sb.content_margin_right = float(pad_h)
	sb.content_margin_top = float(pad_v)
	sb.content_margin_bottom = float(pad_v)
	sb.anti_aliasing = false
	return sb


static func make_slot_style(
	border_color: Color,
	bg_color: Color = Color(0.06, 0.07, 0.11, 0.94),
	border_w: int = 1
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(1)
	sb.anti_aliasing = false
	return sb


static func make_button_style(
	bg: Color,
	border: Color,
	text_col: Color = TEXT_PARCHMENT
) -> Dictionary:
	var normal := make_slot_style(Color(border.r, border.g, border.b, 0.82), bg, 1)
	normal.corner_radius_top_left = 2
	normal.corner_radius_top_right = 2
	normal.corner_radius_bottom_left = 2
	normal.corner_radius_bottom_right = 2
	normal.content_margin_left = 5.0
	normal.content_margin_right = 5.0
	normal.content_margin_top = 2.0
	normal.content_margin_bottom = 2.0

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.14)
	hover.border_color = border.lightened(0.18)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.12)
	pressed.border_color = Color("#FFFDF4")

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.055, 0.060, 0.085, 0.72)
	disabled.border_color = Color(0.24, 0.26, 0.32, 0.58)

	return {
		"normal": normal,
		"hover": hover,
		"pressed": pressed,
		"disabled": disabled,
		"font_color": text_col,
	}


static func style_button(
	btn: Button,
	accent: Color = BRASS_BORDER,
	is_primary: bool = false,
	pad_h: int = 5,
	pad_v: int = 2
) -> void:
	if btn == null:
		return
	var bg: Color = Color(0.15, 0.12, 0.08, 0.96) if is_primary else Color(0.082, 0.098, 0.144, 0.94)
	var border_w: int = 1
	var text_col: Color = BRASS_BRIGHT if is_primary else TEXT_PARCHMENT

	var normal := make_slot_style(Color(accent.r, accent.g, accent.b, 0.95 if is_primary else 0.55), bg, border_w)
	normal.set_corner_radius_all(0)
	normal.border_width_bottom = border_w + 1
	normal.shadow_color = Color(0.03, 0.025, 0.045, 0.85)
	normal.shadow_size = 1
	normal.content_margin_left = float(pad_h)
	normal.content_margin_right = float(pad_h)
	normal.content_margin_top = float(pad_v)
	normal.content_margin_bottom = float(pad_v)

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg.lightened(0.16)
	hover.border_color = accent.lightened(0.22)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = bg.darkened(0.12)
	pressed.border_color = AETHER_GOLD

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.055, 0.060, 0.085, 0.72)
	disabled.border_color = Color(0.24, 0.25, 0.30, 0.58)

	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", AETHER_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color("#646B7D"))
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)


static func make_bar_style(
	fill_col: Color,
	border_col: Color = Color(0.25, 0.22, 0.18, 0.85)
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill_col
	if border_col.a > 0.0:
		sb.border_color = border_col
		sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	sb.anti_aliasing = false
	return sb


static func make_close_button() -> Button:
	var btn := Button.new()
	btn.text = "×"
	btn.custom_minimum_size = Vector2(20.0, 17.0)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 11)
	style_button(btn, Color("#B04654"), false, 2, 0)
	btn.add_theme_color_override("font_color", Color("#F5D8DC"))
	btn.add_theme_color_override("font_hover_color", Color("#FF94A0"))
	var hover_sb := make_slot_style(Color("#E65C6C"), Color(0.28, 0.09, 0.13, 0.98), 1)
	hover_sb.set_corner_radius_all(0)
	btn.add_theme_stylebox_override("hover", hover_sb)
	return btn


static func make_divider(
	color: Color = Color(0.72, 0.57, 0.27, 0.48),
	vertical: bool = false
) -> ColorRect:
	var sep := ColorRect.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sep.color = color
	if vertical:
		sep.custom_minimum_size = Vector2(1.0, 0.0)
	else:
		sep.custom_minimum_size = Vector2(0.0, 1.0)
	return sep


static func attach_corner_rivets(
	parent: Control,
	color: Color = BRASS_BRIGHT,
	arcane_color: Color = Color(0.26, 0.96, 0.90, 0.36)
) -> void:
	if parent == null:
		return
	var ov := _CornerRivetsOverlay.new()
	ov.rivet_color = color
	ov.arcane_color = arcane_color
	ov.custom_minimum_size = Vector2.ZERO
	parent.add_child(ov)
	if not (parent is Container):
		ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


# Título de panel. Se expande para empujar el botón de cierre a la derecha.
static func make_title(text: String, font_size: int = 13) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", BRASS_BRIGHT)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	return lbl


# Deslizador: tubo de vidrio con líquido Tesla y perilla de engranaje.
static func style_slider(sl: Slider) -> void:
	var track := make_slot_style(BRASS_DARK, Color("#070a10"), 1)
	track.content_margin_top = 3.0
	track.content_margin_bottom = 3.0
	var fill := make_slot_style(BRASS_BORDER, Color("#1fa8a6"), 1)
	fill.content_margin_top = 3.0
	fill.content_margin_bottom = 3.0
	var fill_hi := fill.duplicate() as StyleBoxFlat
	fill_hi.bg_color = TESLA_CYAN
	sl.focus_mode = Control.FOCUS_NONE
	sl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sl.add_theme_stylebox_override("slider", track)
	sl.add_theme_stylebox_override("grabber_area", fill)
	sl.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
	for icon_name: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		sl.add_theme_icon_override(icon_name, UiArt.knob())
