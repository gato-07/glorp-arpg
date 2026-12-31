class_name UiTheme
extends RefCounted
## Botones, tres niveles y una sola puerta: UiTheme.skin_button(btn, UiTheme.ButtonLevel.X, acento).
## IMPORTANT · acción principal del panel: marco completo, suena al pasar, se hunde, destello y chispas AL PULSAR.
## NORMAL · secundarios (y pestañas, con skin_tab): marco compacto y clic, sin animación. El clic se calla si la acción ya suena.
## QUIET · cerrar, flechas, +/-, filas, casillas: solo cambia de color y no suena. (style_button = IMPORTANT o NORMAL según is_primary.)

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

enum ButtonLevel { QUIET, NORMAL, IMPORTANT }

const FULL_FROM: float = 20.0 # alto a partir del cual cabe el marco completo
const BOX_CACHE_MAX: int = 384
const STATES: Dictionary[String, int] = {
	"normal": PanelFrameArt.State.NORMAL, "hover": PanelFrameArt.State.HOVER, "pressed": PanelFrameArt.State.PRESSED,
	"hover_pressed": PanelFrameArt.State.PRESSED, "disabled": PanelFrameArt.State.DISABLED,
}

static var _boxes: Dictionary = {}


## Marco grande de panel. El fondo lo pone el arte: `bg_color` se conserva por las llamadas antiguas.
static func make_ornate_panel(
	border_color: Color = BRASS_BORDER,
	_bg_color: Color = PANEL_BG,
	pad_h: int = 8,
	pad_v: int = 6
) -> StyleBox:
	return PanelBox.wrap(PanelFrameArt.panel_box(border_color), pad_h, pad_v, pad_h, pad_v)


## Recuadro interior. Un fondo con color de aviso (rojo, ámbar...) se nota como velo.
static func make_sub_panel(
	border_color: Color = Color(0.45, 0.36, 0.20, 0.72),
	bg_color: Color = Color(0.064, 0.076, 0.114, 0.92),
	pad_h: int = 6,
	pad_v: int = 5
) -> StyleBox:
	var box: PanelBox = PanelBox.wrap(PanelFrameArt.sub_box(_solid(border_color)), pad_h, pad_v, pad_h, pad_v)
	box.tint = _state_tint(bg_color)
	return box


## Cartelito flotante: descripciones y avisos.
static func make_tooltip(border_color: Color = BRASS_BORDER, pad_h: int = 8, pad_v: int = 6) -> StyleBox:
	return PanelBox.wrap(PanelFrameArt.tooltip_box(_solid(border_color)), pad_h, pad_v, pad_h, pad_v)


## Recuadro para dibujar sobre el mundo con draw_style_box(): deja pasar un poco de lo de detrás.
static func make_glass(border_color: Color, alpha: float) -> StyleBox:
	var box: StyleBox = PanelFrameArt.sub_box(border_color)
	if box is StyleBoxTexture:
		(box as StyleBoxTexture).modulate_color = Color(1.0, 1.0, 1.0, alpha)
	return box


## Campo de texto o visor.
static func make_field(focused: bool = false, pad_h: int = 5, pad_v: int = 1) -> StyleBox:
	return PanelBox.wrap(PanelFrameArt.field_box(focused), pad_h, pad_v, pad_h, pad_v)


# El arte no admite acentos traslúcidos: se mezclan con el hierro.
static func _solid(c: Color) -> Color:
	return Color(IRON_MID.lerp(c, c.a), 1.0)


# Los fondos oscuros de siempre no tiñen; los que dicen algo (elegido, aviso), sí.
static func _state_tint(bg: Color) -> Color:
	return Color(bg, 0.55) if maxf(bg.r, maxf(bg.g, bg.b)) * bg.a > 0.135 else Color.TRANSPARENT


static func _cached_box(key: Array, build: Callable) -> StyleBox:
	var box: StyleBox = _boxes.get(key) as StyleBox
	if box == null:
		if _boxes.is_empty():
			_free_on_exit()
		if _boxes.size() >= BOX_CACHE_MAX:
			_boxes.clear()
		box = build.call() as StyleBox
		_boxes[key] = box
	return box


# Al salir se sueltan con el árbol, no cuando Godot ya está desmontando los guiones.
static func _free_on_exit() -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null and not tree.root.tree_exiting.is_connected(_drop_boxes):
		tree.root.tree_exiting.connect(_drop_boxes)


static func _drop_boxes() -> void:
	_boxes.clear()


## Casilla con marco. Es compartida: no la cambies; para mover bordes o márgenes usa make_flat_slot().
## Con fondo transparente devuelve el aro plano de siempre (foco).
static func make_slot_style(
	border_color: Color,
	bg_color: Color = Color(0.06, 0.07, 0.11, 0.94),
	border_w: int = 1
) -> StyleBox:
	if bg_color.a <= 0.0:
		return make_flat_slot(border_color, bg_color, border_w)
	return _cached_box(["slot", border_color.to_rgba32(), bg_color.to_rgba32(), border_w], func() -> StyleBox:
		var box: PanelBox = PanelBox.wrap(PanelFrameArt.slot_box(_solid(border_color), border_w >= 2), 0.0, 0.0, 0.0, 0.0)
		box.tint = _state_tint(bg_color)
		return box)


## Caja plana y propia: para animar color, tocar bordes o cambiar márgenes.
static func make_flat_slot(
	border_color: Color,
	bg_color: Color = Color(0.06, 0.07, 0.11, 0.94),
	border_w: int = 1
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(0)
	sb.anti_aliasing = false
	return sb


static func make_button_style(
	bg: Color,
	border: Color,
	text_col: Color = TEXT_PARCHMENT
) -> Dictionary:
	var normal := make_flat_slot(Color(border.r, border.g, border.b, 0.82), bg, 1)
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


## Puerta de siempre: principal = IMPORTANT, lo demás = NORMAL.
static func style_button(
	btn: Button,
	accent: Color = BRASS_BORDER,
	is_primary: bool = false,
	pad_h: int = 5,
	pad_v: int = 2
) -> void:
	skin_button(btn, ButtonLevel.IMPORTANT if is_primary else ButtonLevel.NORMAL, accent, pad_h, pad_v)


## Viste un botón según su nivel. Se puede repetir en cada refresco: las cajas son compartidas.
static func skin_button(
	btn: Button,
	level: int = ButtonLevel.NORMAL,
	accent: Color = BRASS_BORDER,
	pad_h: int = 5,
	pad_v: int = 2
) -> void:
	if btn == null:
		return
	var primary: bool = level == ButtonLevel.IMPORTANT
	_button_text(btn, BRASS_BRIGHT if primary else TEXT_PARCHMENT)
	if level == ButtonLevel.QUIET:
		_quiet_boxes(btn, accent, pad_h, pad_v)
	else:
		# El marco completo no cabe en menos de 20 px
		var tall: bool = maxf(btn.custom_minimum_size.y, btn.size.y) >= FULL_FROM
		var variant: int = absi(hash(btn.text)) % 4 if primary else 0
		for state: String in STATES:
			btn.add_theme_stylebox_override(state, _button_box(STATES[state], variant, primary, not (primary and tall), accent, pad_h, pad_v))
	PanelButtonFx.attach(btn, level)


## Pestaña o casilla de elección única: la elegida se une al panel. Clic, sin animación.
static func skin_tab(btn: Button, selected: bool, accent: Color = BRASS_BORDER, pad_h: int = 5, pad_v: int = 2) -> void:
	if btn == null:
		return
	_button_text(btn, BRASS_BRIGHT if selected else TEXT_PARCHMENT)
	for state: String in STATES:
		btn.add_theme_stylebox_override(state, _cached_box(["tab", STATES[state], selected, accent.to_rgba32(), pad_h, pad_v], func() -> StyleBox:
			var box: PanelBox = PanelBox.wrap(PanelFrameArt.tab_box(STATES[state], selected), pad_h, pad_v, pad_h, pad_v)
			box.mark = Color(accent, 0.9 if selected else 0.4) if _has_accent(accent) else Color.TRANSPARENT
			return box))
	PanelButtonFx.attach(btn, ButtonLevel.NORMAL)


static func _button_text(btn: Button, col: Color) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
	btn.add_theme_color_override("font_pressed_color", AETHER_GOLD)
	btn.add_theme_color_override("font_hover_pressed_color", AETHER_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color("#767D90"))


static func _button_box(state: int, variant: int, primary: bool, compact: bool, accent: Color, pad_h: int, pad_v: int) -> StyleBox:
	return _cached_box(["btn", state, variant, primary, compact, accent.to_rgba32(), pad_h, pad_v], func() -> StyleBox:
		# Al hundirse, el texto baja 1 px sin que cambie el tamaño mínimo
		var sink: int = 1 if state == PanelFrameArt.State.PRESSED and pad_v > 0 else 0
		var box: PanelBox = PanelBox.wrap(PanelFrameArt.button_box(state, variant, primary, compact), pad_h, pad_v + sink, pad_h, pad_v - sink)
		if _has_accent(accent) and state != PanelFrameArt.State.DISABLED:
			box.mark = Color(accent, 0.95 if state == PanelFrameArt.State.HOVER else 0.7)
		return box)


# El latón y el hierro ya son del marco: solo los demás acentos llevan filete.
static func _has_accent(c: Color) -> bool:
	return c.a > 0.7 and c.s > 0.35 and not (c.h > 0.09 and c.h < 0.15)


static func _quiet_boxes(btn: Button, accent: Color, pad_h: int, pad_v: int) -> void:
	for state: String in STATES:
		btn.add_theme_stylebox_override(state, _cached_box(["quiet", STATES[state], accent.to_rgba32(), pad_h, pad_v], func() -> StyleBox:
			var bg := Color(0.082, 0.098, 0.144, 0.94)
			var edge := Color(accent, accent.a * 0.55)
			match STATES[state]:
				PanelFrameArt.State.HOVER:
					bg = bg.lightened(0.10).lerp(Color(accent, bg.a), 0.16)
					edge = accent.lightened(0.18)
				PanelFrameArt.State.PRESSED:
					bg = bg.darkened(0.25)
					edge = AETHER_GOLD
				PanelFrameArt.State.DISABLED:
					bg = Color(0.055, 0.060, 0.085, 0.72)
					edge = Color(0.24, 0.25, 0.30, 0.58)
			var box: StyleBoxFlat = make_flat_slot(edge, bg)
			box.content_margin_left = pad_h
			box.content_margin_right = pad_h
			box.content_margin_top = pad_v
			box.content_margin_bottom = pad_v
			return box))


## Clic de respaldo de los botones: solo si en este cuadro no ha sonado nada.
static func click_if_silent(level: int) -> void:
	if SoundManager.last_sfx_frame != Engine.get_process_frames():
		SoundManager.play_sfx("ui_press" if level == ButtonLevel.IMPORTANT else "ui_click", 0.06, -9.0)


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
	skin_button(btn, ButtonLevel.QUIET, Color("#D2505F"), 2, 0)
	btn.add_theme_color_override("font_color", Color("#F5D8DC"))
	btn.add_theme_color_override("font_hover_color", Color("#FF94A0"))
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


## Adornos quietos del panel (PanelTrim). `panel_id` decide dónde caen los pegotes; sin él, la clase del panel.
static func attach_corner_rivets(
	parent: Control,
	_color: Color = BRASS_BRIGHT,
	_arcane_color: Color = Color(0.26, 0.96, 0.90, 0.36),
	panel_id: String = ""
) -> void:
	if parent != null:
		PanelTrim.attach(parent, panel_id)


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
	var track := make_flat_slot(BRASS_DARK, Color("#070a10"), 1)
	track.content_margin_top = 3.0
	track.content_margin_bottom = 3.0
	var fill := make_flat_slot(BRASS_BORDER, Color("#1fa8a6"), 1)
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
