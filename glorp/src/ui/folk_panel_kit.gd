class_name FolkPanelKit
extends RefCounted
## Piezas comunes de los paneles de personajes: filetes, filas elegibles, barras y el tinte de cada sitio.
## Todo sale de UiTheme y PanelFrameArt; aquí solo se combina. Nada se anima.
##
## Niveles de los botones (uno o dos IMPORTANTES por pantalla):
##   IMPORTANTE  Comprar/Vender, Aceptar o entregar encargo, Aceptar trato, Pedir plato, Crear sala, Unirse,
##               Copiar código, Tirar, Confirmar reinicio, Guardar historia, Actualizar.
##   NORMAL      pestañas, apuestas, Cancelar, Dejar encargo, Vaciar, Vender en lote, Salir de la sala, opciones de diálogo.
##   DISCRETO    cerrar, flechas, +/-, +1/+5, filas de lista, Comerciar/Expulsar de cada plaza.

const SKIN: StringName = &"folk_skin"

static var _rows: Dictionary = {}


## Marco del panel con el fondo apenas teñido del color de su dueño.
static func frame(panel: Control, accent: Color, pad_h: int, pad_v: int) -> void:
	var box: StyleBox = UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, pad_h, pad_v)
	if box is PanelBox:
		(box as PanelBox).tint = Color(accent, 0.045)
		(box as PanelBox).inset = 5.0
	panel.add_theme_stylebox_override("panel", box)


## Viste un botón solo si cambia su nivel o su acento: el marco no baila cuando cambia el texto.
static func skin(btn: Button, level: int, accent: Color = UiTheme.BRASS_BORDER, pad_h: int = 5, pad_v: int = 2) -> void:
	var key: Array = [level, accent, pad_h, pad_v]
	if btn.get_meta(SKIN, []) == key:
		return
	btn.set_meta(SKIN, key)
	UiTheme.skin_button(btn, level, accent, pad_h, pad_v)


## Fondo de una fila o casilla elegible, con sus márgenes. Es compartido: no se toca.
static func row_box(border: Color, bg: Color, lit: bool = false, pad_h: int = 4, pad_v: int = 2) -> StyleBox:
	var key: Array = [border.to_rgba32(), bg.to_rgba32(), lit, pad_h, pad_v]
	var box: StyleBox = _rows.get(key) as StyleBox
	if box == null:
		if _rows.size() > 192:
			_rows.clear()
		var edge := Color(UiTheme.IRON_MID.lerp(border, border.a), 1.0)
		var made: PanelBox = PanelBox.wrap(PanelFrameArt.slot_box(edge, lit), pad_h, pad_v, pad_h, pad_v)
		made.tint = Color(bg, 0.55)
		box = made
		_rows[key] = box
	return box


## Botón que hace de fila de una lista: discreto, y marcado si es el elegido.
static func skin_row(btn: Button, selected: bool, accent: Color, pad_h: int = 5, pad_v: int = 2) -> void:
	UiTheme.skin_button(btn, UiTheme.ButtonLevel.QUIET, accent if selected else UiTheme.IRON_MID.lightened(0.15), pad_h, pad_v)
	if selected:
		btn.add_theme_stylebox_override("normal", row_box(accent, UiTheme.IRON_DARK.lerp(accent, 0.18), true, pad_h, pad_v))
		btn.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)


## Barra de desplazamiento de hierro con cursor de latón.
static func style_scroll(sc: Node) -> void:
	var bar: VScrollBar = null
	if sc is ScrollContainer:
		bar = (sc as ScrollContainer).get_v_scroll_bar()
	elif sc is RichTextLabel:
		bar = (sc as RichTextLabel).get_v_scroll_bar()
	if bar == null:
		return
	var track: StyleBoxFlat = UiTheme.make_flat_slot(MenuFrameArt.IRON[0], MenuFrameArt.NIGHT[0])
	track.content_margin_left = 3.0
	track.content_margin_right = 3.0
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("scroll_focus", track)
	for row: Array in [["grabber", 1], ["grabber_highlight", 2], ["grabber_pressed", 3]]:
		var grab: StyleBoxFlat = UiTheme.make_flat_slot(MenuFrameArt.INK, MenuFrameArt.BRASS[int(row[1])])
		grab.content_margin_top = 6.0
		grab.content_margin_bottom = 6.0
		bar.add_theme_stylebox_override(str(row[0]), grab)


static func rule(accent: Color = Color.TRANSPARENT) -> Control:
	return Rule.new(accent)


## Raya de cabecera: rombo de latón, filete y remate; con acento, el del dueño. Ocupa 1 px de alto.
class Rule:
	extends Control

	var accent: Color

	func _init(p_accent: Color) -> void:
		accent = p_accent
		custom_minimum_size = Vector2(0.0, 1.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var brass: Array[Color] = MenuFrameArt.BRASS
		draw_rect(Rect2(4.0, 0.0, size.x - 8.0, 1.0), brass[1])
		draw_rect(Rect2(4.0, 1.0, size.x - 8.0, 1.0), MenuFrameArt.INK)
		if accent.a > 0.0:
			draw_rect(Rect2(7.0, 0.0, floorf(size.x * 0.34), 1.0), accent.darkened(0.25))
		for x: float in [0.0, size.x - 5.0]:
			for i: int in range(5):
				var h: float = 2.0 - absf(float(i) - 2.0)
				draw_rect(Rect2(x + float(i), -h, 1.0, h * 2.0 + 1.0), brass[3] if i < 3 else brass[2])
			draw_rect(Rect2(x + 2.0, 0.0, 1.0, 1.0), accent if accent.a > 0.0 else brass[0])
