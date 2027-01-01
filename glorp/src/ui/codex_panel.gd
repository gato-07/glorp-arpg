class_name CodexPanel
extends PanelContainer
## Grimorio abierto del códice. Izquierda: pestañas por categoría y cuadrícula de fichas.
## Derecha: ilustración animada a escala entera sobre pedestal, datos y texto exacto de CodexData.

signal closed()

const PANEL_WIDTH: float = 606.0
const PANEL_HEIGHT: float = 256.0
const LEFT_PAGE_WIDTH: float = 284.0
const SPINE_WIDTH: float = 12.0
const RIGHT_PAGE_WIDTH: float = 294.0
const GRID_COLS: int = 2
const CARD_SIZE: Vector2 = Vector2(130.0, 48.0)
const STAGE_HEIGHT: float = 108.0
const IDLE_FPS: float = 7.0
const MAX_INT_SCALE: float = 4.0

const CODEX_BLUE: Color = Color("#8FB8FF")
const CODEX_BLUE_SOFT: Color = Color("#CFE2FF")
const CODEX_BLUE_DARK: Color = Color("#273A63")
const PAGE_BG: Color = Color(0.068, 0.075, 0.116, 0.96)
const PAGE_BORDER: Color = Color(0.56, 0.44, 0.24, 0.82)
const CARD_BG_LOCKED: Color = Color(0.044, 0.049, 0.076, 0.94)
const CARD_BG_OPEN: Color = Color(0.086, 0.098, 0.146, 0.96)
const CARD_BG_SEL: Color = Color(0.125, 0.142, 0.214, 0.98)

static var _silhouette_cache: Dictionary = {}
static var _bounds_cache: Dictionary = {}

var _selected_category: String = ""
var _selected_id: String = ""
var _unread_ids: Dictionary = {}
var _viewing_unread_id: String = ""
var _opened_frame: int = -1

var _total_label: Label
var _tabs_row: HBoxContainer
var _cards_grid: GridContainer
var _scroll: ScrollContainer
var _card_widgets: Dictionary = {}

var _right_content: VBoxContainer
var _page_turn_overlay: _PageTurnOverlay
var _stage: _CharacterStage
var _detail_name: Label
var _detail_new_badge: PanelContainer
var _detail_role: Label
var _detail_zone: Label
var _detail_text: Label

const WARM_DELAY: float = 3.0
var _open_tween: Tween
var _page_tween: Tween


# --- Utilidades de sprites y siluetas ---------------------------------------

static func _load_idle_frames(sprite_id: String) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	if sprite_id == "":
		return out
	var raw: Array[Texture2D] = PixelArtFactory.get_animation_frames(sprite_id, "idle")
	for tex: Texture2D in raw:
		if tex != null:
			out.append(tex)
	if out.is_empty():
		var single: Texture2D = PixelArtFactory.get_sprite(sprite_id)
		if single != null:
			out.append(single)
	return out


static func _compute_used_rect(cache_key: String, frames: Array[Texture2D]) -> Rect2i:
	if _bounds_cache.has(cache_key):
		return _bounds_cache[cache_key] as Rect2i
	var merged := Rect2i()
	var has_any: bool = false
	for tex: Texture2D in frames:
		if tex == null:
			continue
		var img: Image = tex.get_image()
		if img == null:
			continue
		var r: Rect2i = img.get_used_rect()
		if r.size.x > 0 and r.size.y > 0:
			merged = r if not has_any else merged.merge(r)
			has_any = true
	if not has_any:
		if not frames.is_empty() and frames[0] != null:
			merged = Rect2i(Vector2i.ZERO, Vector2i(maxi(1, frames[0].get_width()), maxi(1, frames[0].get_height())))
		else:
			merged = Rect2i(0, 0, 1, 1)
	_bounds_cache[cache_key] = merged
	return merged


static func _get_silhouette(cache_key: String, tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if _silhouette_cache.has(cache_key):
		return _silhouette_cache[cache_key] as Texture2D
	var src: Image = tex.get_image()
	if src == null:
		return null
	var w: int = src.get_width()
	var h: int = src.get_height()
	var dst: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var fill_col := Color("#121828")
	var rim_col := Color("#2a3a5e")
	for y: int in range(h):
		for x: int in range(w):
			var c: Color = src.get_pixel(x, y)
			if c.a <= 0.12:
				continue
			var edge: bool = (
				x == 0 or y == 0 or x == w - 1 or y == h - 1
				or src.get_pixel(x - 1, y).a <= 0.12
				or src.get_pixel(x + 1, y).a <= 0.12
				or src.get_pixel(x, y - 1).a <= 0.12
				or src.get_pixel(x, y + 1).a <= 0.12
			)
			dst.set_pixel(x, y, rim_col if edge else fill_col)
	var out_tex: ImageTexture = ImageTexture.create_from_image(dst)
	_silhouette_cache[cache_key] = out_tex
	return out_tex


# --- Widgets del grimorio ---------------------------------------------------

## Lomo central con cosido, sombra de páginas curvadas y marcador azulado.
class _BookSpine:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(SPINE_WIDTH, 0.0)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 0.0 or h <= 0.0:
			return
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.025, 0.028, 0.048, 0.98))
		# Sombra suave hacia los pliegues izquierdo y derecho
		draw_rect(Rect2(0.0, 1.0, 2.0, h - 2.0), Color(0.08, 0.09, 0.14, 0.72))
		draw_rect(Rect2(w - 2.0, 1.0, 2.0, h - 2.0), Color(0.08, 0.09, 0.14, 0.72))
		draw_rect(Rect2(2.0, 1.0, 1.0, h - 2.0), Color(0.05, 0.055, 0.09, 0.85))
		draw_rect(Rect2(w - 3.0, 1.0, 1.0, h - 2.0), Color(0.05, 0.055, 0.09, 0.85))
		# Surco central
		var mid: float = floorf(w * 0.5)
		draw_rect(Rect2(mid - 1.0, 0.0, 2.0, h), Color(0.014, 0.016, 0.028, 1.0))
		# Nervios de latón en el lomo
		for frac: float in [0.16, 0.50, 0.84]:
			var y: float = roundf(h * frac)
			draw_rect(Rect2(1.0, y - 1.0, w - 2.0, 3.0), UiTheme.BRASS_DARK)
			draw_rect(Rect2(2.0, y - 1.0, w - 4.0, 1.0), UiTheme.BRASS_BORDER)
			draw_rect(Rect2(mid - 1.0, y, 2.0, 1.0), UiTheme.BRASS_BRIGHT)
		# Cinta marcadora azulada al pie
		draw_rect(Rect2(mid - 2.0, h - 14.0, 4.0, 12.0), CODEX_BLUE_DARK)
		draw_rect(Rect2(mid - 1.0, h - 14.0, 2.0, 10.0), CODEX_BLUE)
		draw_rect(Rect2(mid - 2.0, h - 2.0, 1.0, 2.0), CODEX_BLUE)
		draw_rect(Rect2(mid + 1.0, h - 2.0, 1.0, 2.0), CODEX_BLUE)


## Canto de hojas apiladas en el borde exterior de cada página.
class _PageEdgeOverlay:
	extends Control

	var is_right: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2.ZERO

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
		var sz: Vector2 = p.size.round()
		if sz.x < 12.0 or sz.y < 12.0:
			return
		var x0: float = tl.x + sz.x - 5.0 if is_right else tl.x + 2.0
		for i: int in range(3):
			var lx: float = x0 + (float(i) if is_right else float(2 - i))
			var alpha: float = 0.28 - float(i) * 0.07
			draw_line(Vector2(lx, tl.y + 3.0), Vector2(lx, tl.y + sz.y - 3.0), Color(0.84, 0.76, 0.58, alpha), 1.0)


## Destello breve de paso de página sobre la hoja derecha.
class _PageTurnOverlay:
	extends Control

	var progress: float = 1.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		z_index = 4

	func _draw() -> void:
		if progress >= 0.999 or progress <= 0.001:
			return
		var w: float = size.x
		var h: float = size.y
		var x: float = lerpf(w * 0.95, -18.0, progress)
		var fade: float = sin(progress * PI)
		draw_rect(Rect2(x, 0.0, 16.0, h), Color(0.02, 0.03, 0.06, 0.34 * fade))
		draw_rect(Rect2(x + 12.0, 0.0, 3.0, h), Color(CODEX_BLUE_SOFT, 0.26 * fade))
		draw_rect(Rect2(x + 15.0, 0.0, 1.0, h), Color(UiTheme.TEXT_PARCHMENT, 0.42 * fade))


## Miniatura encuadrada a partir del rectángulo usado, sin deformar ni salirse.
class _SpriteThumb:
	extends Control

	var tex: Texture2D = null
	var used_rect: Rect2i = Rect2i(0, 0, 1, 1)
	var discovered: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		custom_minimum_size = Vector2(32.0, 32.0)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		if tex == null or used_rect.size.x <= 0 or used_rect.size.y <= 0:
			var font: Font = get_theme_default_font()
			draw_string(font, Vector2(0.0, size.y * 0.65), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, UiTheme.TEXT_MUTED)
			return
		var pad: float = 2.0
		var avail_w: float = maxf(4.0, r.size.x - pad * 2.0)
		var avail_h: float = maxf(4.0, r.size.y - pad * 2.0)
		var uw: float = float(used_rect.size.x)
		var uh: float = float(used_rect.size.y)
		var fit: float = minf(avail_w / uw, avail_h / uh)
		var sc: float = clampf(floorf(fit), 1.0, 2.0) if fit >= 1.0 else fit
		var dw: float = roundf(uw * sc)
		var dh: float = roundf(uh * sc)
		var dst := Rect2(
			roundf((r.size.x - dw) * 0.5),
			roundf((r.size.y - dh) * 0.5),
			dw,
			dh
		)
		draw_texture_rect_region(tex, dst, Rect2(used_rect))


## Viñeta derecha: pedestal de piedra y latón con el personaje animado a escala entera.
class _CharacterStage:
	extends Control

	var frames: Array[Texture2D] = []
	var silhouette: Texture2D = null
	var used_rect: Rect2i = Rect2i(0, 0, 1, 1)
	var discovered: bool = false
	var accent: Color = CODEX_BLUE
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		custom_minimum_size = Vector2(0.0, STAGE_HEIGHT)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func set_subject(p_frames: Array[Texture2D], p_sil: Texture2D, p_used: Rect2i, p_discovered: bool, p_accent: Color) -> void:
		frames = p_frames
		silhouette = p_sil
		used_rect = p_used
		discovered = p_discovered
		accent = p_accent
		_t = 0.0
		queue_redraw()

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 16.0 or h < 16.0:
			return
		var cx: float = floorf(w * 0.5)
		var glow_col: Color = accent if discovered else CODEX_BLUE

		# Fondo de la viñeta
		draw_rect(Rect2(0.0, 0.0, w, h), Color(0.040, 0.047, 0.078, 0.96))
		var pulse: float = 0.5 + 0.5 * sin(_t * 2.2)
		var halo_c := Vector2(cx, h * 0.48)
		for i: int in range(4):
			var r: float = 52.0 - float(i) * 11.0
			var a: float = (0.045 if discovered else 0.032) + 0.008 * pulse
			draw_circle(halo_c, r, Color(glow_col.r, glow_col.g, glow_col.b, a))

		# Marco de viñeta y arco interior
		draw_rect(Rect2(0.5, 0.5, w - 1.0, h - 1.0), Color(UiTheme.BRASS_BORDER, 0.58), false, 1.0)
		draw_arc(Vector2(cx, h * 0.54), minf(cx - 24.0, 44.0), PI, TAU, 32, Color(UiTheme.BRASS_BORDER, 0.24), 1.0)
		for pt: Vector2 in [Vector2(3.0, 3.0), Vector2(w - 5.0, 3.0), Vector2(3.0, h - 5.0), Vector2(w - 5.0, h - 5.0)]:
			draw_rect(Rect2(pt, Vector2(2.0, 2.0)), UiTheme.BRASS_DARK)

		# Pedestal de piedra y latón
		var ped_y: float = h - 10.0
		draw_rect(Rect2(cx - 46.0, ped_y, 92.0, 3.0), UiArt.IRON[3])
		draw_rect(Rect2(cx - 46.0, ped_y, 92.0, 1.0), UiArt.BRASS[3])
		draw_rect(Rect2(cx - 54.0, ped_y + 3.0, 108.0, 6.0), UiArt.IRON[1])
		draw_rect(Rect2(cx - 54.0, ped_y + 8.0, 108.0, 1.0), UiArt.BRASS[1])
		draw_rect(Rect2(cx - 2.0, ped_y + 4.0, 4.0, 3.0), Color(glow_col, 0.85 if discovered else 0.45))

		# Sombra bajo los pies
		draw_set_transform(Vector2(cx, ped_y + 1.0), 0.0, Vector2(1.0, 0.26))
		draw_circle(Vector2.ZERO, 26.0, Color(0.0, 0.0, 0.0, 0.48))
		draw_set_transform(Vector2.ZERO)

		var tex: Texture2D = null
		if discovered:
			if not frames.is_empty():
				tex = frames[int(_t * IDLE_FPS) % frames.size()]
		else:
			tex = silhouette

		if tex == null or used_rect.size.x <= 0 or used_rect.size.y <= 0:
			var font: Font = get_theme_default_font()
			draw_string(font, Vector2(0.0, h * 0.56), "?", HORIZONTAL_ALIGNMENT_CENTER, w, 18, UiTheme.TEXT_MUTED)
			return

		var avail_w: float = maxf(16.0, w - 20.0)
		var avail_h: float = maxf(16.0, h - 4.0)
		var uw: float = float(used_rect.size.x)
		var uh: float = float(used_rect.size.y)
		var fit: float = minf(avail_w / uw, avail_h / uh)
		# Escala entera siempre que quepa; solo reduce proporcionalmente si supera el lienzo.
		var sc: float = clampf(floorf(fit), 1.0, MAX_INT_SCALE) if fit >= 1.0 else fit
		var dw: float = roundf(uw * sc)
		var dh: float = roundf(uh * sc)
		var bottom_y: float = ped_y + 1.0
		if bottom_y - dh < 2.0:
			bottom_y = minf(h - 2.0, dh + 2.0)
		var dst := Rect2(
			roundf(cx - dw * 0.5),
			roundf(bottom_y - dh),
			dw,
			dh
		)
		draw_texture_rect_region(tex, dst, Rect2(used_rect))


# --- Ciclo de vida ----------------------------------------------------------

func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	FolkPanelKit.frame(self, CODEX_BLUE, 8, 5)
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, CODEX_BLUE)

	if not CodexData.CATEGORIES.is_empty():
		_selected_category = CodexData.CATEGORIES[0]
	var first_cat: Array[Dictionary] = _entries_in_category(_selected_category)
	if not first_cat.is_empty():
		_selected_id = str(first_cat[0]["id"])

	_build_ui()
	if not EventBus.codex_entry_unlocked.is_connected(_on_entry_unlocked):
		EventBus.codex_entry_unlocked.connect(_on_entry_unlocked)
	refresh()
	# Con la partida ya en marcha, para que la primera visita a Criaturas no la pare. Va por un método
	# suyo a propósito: si el mundo se cierra antes, el aviso muere con él. Hilos dibujando sin un mundo
	# que los espere (WorldRoot -> CreatureArt.finish) cuelgan o tiran el juego al salir.
	get_tree().create_timer(WARM_DELAY).timeout.connect(_warm_creatures)


func _warm_creatures() -> void:
	if is_inside_tree():
		CreatureArt.warm_idles(CodexData.creature_sprites())


func _exit_tree() -> void:
	if EventBus.codex_entry_unlocked.is_connected(_on_entry_unlocked):
		EventBus.codex_entry_unlocked.disconnect(_on_entry_unlocked)


func open_panel() -> void:
	_opened_frame = Engine.get_process_frames()
	_warm_creatures()
	if _selected_category == "" and not CodexData.CATEGORIES.is_empty():
		_selected_category = CodexData.CATEGORIES[0]
	visible = true
	refresh()
	SoundManager.play_sfx("codex_open", 0.04, -8.0)
	_play_open_animation()


func close_panel() -> void:
	if not visible:
		return
	_commit_viewed_unread("")
	if _open_tween != null:
		_open_tween.kill()
	if _page_tween != null:
		_page_tween.kill()
	scale = Vector2.ONE
	modulate.a = 1.0
	if _right_content != null:
		_right_content.modulate.a = 1.0
	if _page_turn_overlay != null:
		_page_turn_overlay.progress = 1.0
		_page_turn_overlay.queue_redraw()
	visible = false
	closed.emit()


func is_entry_unread(entry_id: String) -> bool:
	var e: Dictionary = CodexData.get_entry(entry_id)
	if CodexData.is_always_discovered(e):
		return false
	return _unread_ids.has(entry_id) and GameState.codex.has(entry_id)


# --- Construcción de la interfaz --------------------------------------------

func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 3)
	add_child(root)

	# Cabecera
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)

	var title: Label = UiTheme.make_title("Códice", 12)
	header.add_child(title)

	var total_badge := PanelContainer.new()
	total_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	total_badge.add_theme_stylebox_override(
		"panel",
		UiTheme.make_sub_panel(CODEX_BLUE, Color(0.055, 0.082, 0.145, 0.96), 7, 1)
	)
	header.add_child(total_badge)

	_total_label = Label.new()
	_total_label.text = "0 / 0"
	_total_label.add_theme_font_size_override("font_size", 9)
	_total_label.add_theme_color_override("font_color", CODEX_BLUE_SOFT)
	total_badge.add_child(_total_label)

	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		close_panel()
	)
	header.add_child(close_btn)

	root.add_child(FolkPanelKit.rule(CODEX_BLUE))

	# Libro abierto: página izquierda + lomo + página derecha
	var spread := HBoxContainer.new()
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_theme_constant_override("separation", 0)
	root.add_child(spread)

	# --- Página izquierda ---
	var left_page := PanelContainer.new()
	left_page.custom_minimum_size = Vector2(LEFT_PAGE_WIDTH, 206.0)
	left_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_page.add_theme_stylebox_override("panel", _make_page_style(false))
	spread.add_child(left_page)

	var left_wrap := Control.new()
	left_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_page.add_child(left_wrap)

	var left_box := VBoxContainer.new()
	left_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	left_box.add_theme_constant_override("separation", 4)
	left_wrap.add_child(left_box)

	_tabs_row = HBoxContainer.new()
	_tabs_row.add_theme_constant_override("separation", 2)
	left_box.add_child(_tabs_row)

	left_box.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.42)))

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	FolkPanelKit.style_scroll(_scroll)
	left_box.add_child(_scroll)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = GRID_COLS
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 5)
	_cards_grid.add_theme_constant_override("v_separation", 5)
	_scroll.add_child(_cards_grid)

	var left_edge := _PageEdgeOverlay.new()
	left_edge.is_right = false
	left_page.add_child(left_edge)

	# --- Lomo central ---
	var spine := _BookSpine.new()
	spine.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spread.add_child(spine)

	# --- Página derecha ---
	var right_page := PanelContainer.new()
	right_page.custom_minimum_size = Vector2(RIGHT_PAGE_WIDTH, 206.0)
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_page.add_theme_stylebox_override("panel", _make_page_style(true))
	spread.add_child(right_page)

	var right_wrap := Control.new()
	right_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_wrap.clip_contents = true
	right_page.add_child(right_wrap)

	_right_content = VBoxContainer.new()
	_right_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_right_content.add_theme_constant_override("separation", 2)
	right_wrap.add_child(_right_content)

	_stage = _CharacterStage.new()
	_right_content.add_child(_stage)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 5)
	_right_content.add_child(name_row)

	_detail_name = Label.new()
	_detail_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_name.add_theme_font_size_override("font_size", 11)
	_detail_name.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	_detail_name.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	_detail_name.add_theme_constant_override("shadow_offset_x", 1)
	_detail_name.add_theme_constant_override("shadow_offset_y", 1)
	name_row.add_child(_detail_name)

	_detail_new_badge = _make_new_badge()
	_detail_new_badge.visible = false
	name_row.add_child(_detail_new_badge)

	_detail_role = Label.new()
	_detail_role.add_theme_font_size_override("font_size", 8)
	_detail_role.add_theme_color_override("font_color", Color("#C9C0AA"))
	_right_content.add_child(_detail_role)

	_detail_zone = Label.new()
	_detail_zone.add_theme_font_size_override("font_size", 8)
	_detail_zone.add_theme_color_override("font_color", CODEX_BLUE_SOFT)
	_right_content.add_child(_detail_zone)

	_right_content.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.36)))

	_detail_text = Label.new()
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_text.custom_minimum_size = Vector2(240.0, 0.0)
	_detail_text.add_theme_font_size_override("font_size", 8)
	_detail_text.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	_right_content.add_child(_detail_text)

	_page_turn_overlay = _PageTurnOverlay.new()
	right_wrap.add_child(_page_turn_overlay)

	var right_edge := _PageEdgeOverlay.new()
	right_edge.is_right = true
	right_page.add_child(right_edge)

	# Pie de controles
	var hint := Label.new()
	hint.text = "Flechas / WASD: elegir  ·  Q / E: categoría  ·  Esc: cerrar"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 7)
	hint.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	root.add_child(hint)


static func _make_page_style(is_right: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAGE_BG
	sb.border_color = PAGE_BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(0)
	sb.content_margin_left = 6.0 if is_right else 8.0
	sb.content_margin_right = 8.0 if is_right else 6.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	sb.anti_aliasing = false
	return sb


static func _make_new_badge() -> PanelContainer:
	var badge := PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := UiTheme.make_flat_slot(UiTheme.AETHER_GOLD, Color(0.18, 0.14, 0.05, 0.96), 1)
	sb.content_margin_left = 3.0
	sb.content_margin_right = 3.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	badge.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = "Nuevo"
	lbl.add_theme_font_size_override("font_size", 7)
	lbl.add_theme_color_override("font_color", UiTheme.AETHER_GOLD)
	badge.add_child(lbl)
	return badge


# --- Datos y refresco -------------------------------------------------------

func _entries_in_category(cat: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in CodexData.ENTRIES:
		if str(e["category"]) == cat:
			out.append(e)
	return out


func _is_discovered(entry: Dictionary) -> bool:
	return CodexData.is_entry_discovered(entry, GameState.codex)


func _count_discovered_total() -> int:
	var n: int = 0
	for e: Dictionary in CodexData.ENTRIES:
		if _is_discovered(e):
			n += 1
	return n


func _count_discovered_in(cat: String) -> Vector2i:
	var disc: int = 0
	var total: int = 0
	for e: Dictionary in CodexData.ENTRIES:
		if str(e["category"]) == cat:
			total += 1
			if _is_discovered(e):
				disc += 1
	return Vector2i(disc, total)


func _category_has_unread(cat: String) -> bool:
	for e: Dictionary in CodexData.ENTRIES:
		var id: String = str(e["id"])
		if str(e["category"]) == cat and is_entry_unread(id):
			return true
	return false


func _prune_unread() -> void:
	for id: String in _unread_ids.keys():
		if not GameState.codex.has(id):
			_unread_ids.erase(id)
	if _viewing_unread_id != "" and not _unread_ids.has(_viewing_unread_id):
		_viewing_unread_id = ""


func _commit_viewed_unread(next_id: String) -> void:
	if _viewing_unread_id != "" and _viewing_unread_id != next_id:
		_unread_ids.erase(_viewing_unread_id)
		_viewing_unread_id = ""


func _on_entry_unlocked(entry_id: String) -> void:
	var e: Dictionary = CodexData.get_entry(entry_id)
	if e.is_empty() or CodexData.is_always_discovered(e):
		return
	_unread_ids[entry_id] = true
	if visible:
		refresh()


func select_category(category: String, play_fx: bool = true) -> void:
	if not CodexData.CATEGORIES.has(category):
		return
	if category == _selected_category:
		return
	var entries: Array[Dictionary] = _entries_in_category(category)
	var next_id: String = str(entries[0]["id"]) if not entries.is_empty() else ""
	_commit_viewed_unread(next_id)
	_selected_category = category
	_selected_id = next_id
	if _scroll != null:
		_scroll.scroll_vertical = 0
	refresh()
	if play_fx:
		SoundManager.play_sfx("codex_page", 0.05, -9.0)
		_play_page_turn()


func select_entry(entry_id: String, play_fx: bool = true) -> void:
	var e: Dictionary = CodexData.get_entry(entry_id)
	if e.is_empty():
		return
	var cat: String = str(e["category"])
	var changed: bool = (entry_id != _selected_id or cat != _selected_category)
	if not changed:
		return
	_commit_viewed_unread(entry_id)
	_selected_category = cat
	_selected_id = entry_id
	refresh()
	if play_fx:
		SoundManager.play_sfx("codex_page", 0.06, -9.0)
		_play_page_turn()


func refresh() -> void:
	_prune_unread()
	var entries: Array[Dictionary] = _entries_in_category(_selected_category)
	var found_sel: bool = false
	for e: Dictionary in entries:
		if str(e["id"]) == _selected_id:
			found_sel = true
			break
	if not found_sel:
		_selected_id = str(entries[0]["id"]) if not entries.is_empty() else ""

	if visible and _selected_id != "" and is_entry_unread(_selected_id):
		_viewing_unread_id = _selected_id

	_total_label.text = "%d / %d" % [_count_discovered_total(), CodexData.ENTRIES.size()]
	_rebuild_tabs()
	_rebuild_grid(entries)
	_refresh_detail()


func _rebuild_tabs() -> void:
	for child: Node in _tabs_row.get_children():
		_tabs_row.remove_child(child)
		child.queue_free()

	for cat: String in CodexData.CATEGORIES:
		var counts: Vector2i = _count_discovered_in(cat)
		var is_sel: bool = (cat == _selected_category)
		var btn := Button.new()
		btn.text = "%s %d/%d" % [cat, counts.x, counts.y]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 20.0)
		btn.add_theme_font_size_override("font_size", 7)
		UiTheme.skin_tab(btn, is_sel, CODEX_BLUE if is_sel else UiTheme.BRASS_BORDER, 2, 1)
		if is_sel:
			btn.add_theme_color_override("font_color", CODEX_BLUE_SOFT)
		var cat_copy: String = cat
		btn.pressed.connect(func() -> void: select_category(cat_copy, true))

		if _category_has_unread(cat):
			var dot := ColorRect.new()
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.color = UiTheme.AETHER_GOLD
			dot.size = Vector2(4.0, 4.0)
			dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
			dot.offset_left = -6.0
			dot.offset_right = -2.0
			dot.offset_top = 2.0
			dot.offset_bottom = 6.0
			btn.add_child(dot)

		_tabs_row.add_child(btn)


func _rebuild_grid(entries: Array[Dictionary]) -> void:
	for child: Node in _cards_grid.get_children():
		_cards_grid.remove_child(child)
		child.queue_free()
	_card_widgets.clear()

	for e: Dictionary in entries:
		var id: String = str(e["id"])
		var sprite_id: String = str(e["sprite"])
		var disc: bool = _is_discovered(e)
		var sel: bool = (id == _selected_id)
		var unread: bool = is_entry_unread(id)

		var card := PanelContainer.new()
		card.custom_minimum_size = CARD_SIZE
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var border: Color = CODEX_BLUE if sel else (UiTheme.BRASS_BORDER if disc else Color(0.24, 0.27, 0.36, 0.78))
		var bg: Color = CARD_BG_SEL if sel else (CARD_BG_OPEN if disc else CARD_BG_LOCKED)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.add_theme_stylebox_override("panel", FolkPanelKit.row_box(border, bg, sel, 5, 3))

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 5)
		card.add_child(row)

		var thumb_frame := PanelContainer.new()
		thumb_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb_frame.custom_minimum_size = Vector2(36.0, 36.0)
		thumb_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var t_sb: StyleBoxFlat = UiTheme.make_flat_slot(
			Color(CODEX_BLUE, 0.7) if sel else (Color(UiTheme.BRASS_DARK, 0.9) if disc else Color(0.20, 0.23, 0.31, 0.8)),
			Color(0.032, 0.038, 0.062, 0.96),
			1
		)
		t_sb.content_margin_left = 1.0
		t_sb.content_margin_right = 1.0
		t_sb.content_margin_top = 1.0
		t_sb.content_margin_bottom = 1.0
		thumb_frame.add_theme_stylebox_override("panel", t_sb)
		row.add_child(thumb_frame)

		var frames: Array[Texture2D] = _load_idle_frames(sprite_id)
		var base_tex: Texture2D = frames[0] if not frames.is_empty() else null
		var used: Rect2i = _compute_used_rect(sprite_id, frames)
		var thumb := _SpriteThumb.new()
		thumb.discovered = disc
		thumb.used_rect = used
		thumb.tex = base_tex if disc else _get_silhouette(sprite_id, base_tex)
		thumb_frame.add_child(thumb)

		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.add_theme_constant_override("separation", 1)
		row.add_child(col)

		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.text = str(e["name"]) if disc else "???"
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 8)
		name_lbl.add_theme_constant_override("line_spacing", -1)
		name_lbl.add_theme_color_override(
			"font_color",
			UiTheme.BRASS_BRIGHT if (disc and sel) else (UiTheme.TEXT_PARCHMENT if disc else UiTheme.TEXT_MUTED)
		)
		col.add_child(name_lbl)

		if not disc:
			var lock_lbl := Label.new()
			lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lock_lbl.text = "Sin descubrir"
			lock_lbl.add_theme_font_size_override("font_size", 7)
			lock_lbl.add_theme_color_override("font_color", Color("#646D82"))
			col.add_child(lock_lbl)
		elif unread:
			var badge_row := HBoxContainer.new()
			badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			badge_row.add_child(_make_new_badge())
			col.add_child(badge_row)

		var id_copy: String = id
		card.gui_input.connect(func(ev: InputEvent) -> void:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				select_entry(id_copy, true)
				card.accept_event()
		)
		_cards_grid.add_child(card)
		_card_widgets[id] = card


func _refresh_detail() -> void:
	var e: Dictionary = CodexData.get_entry(_selected_id)
	if e.is_empty():
		_stage.set_subject([], null, Rect2i(0, 0, 1, 1), false, CODEX_BLUE)
		_detail_name.text = "???"
		_detail_new_badge.visible = false
		_detail_role.text = ""
		_detail_role.visible = false
		_detail_zone.text = "Zona: ???"
		_detail_zone.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		_detail_text.text = "Sin descubrir"
		_detail_text.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		return

	var id: String = str(e["id"])
	var sprite_id: String = str(e["sprite"])
	var disc: bool = _is_discovered(e)
	var frames: Array[Texture2D] = _load_idle_frames(sprite_id)
	var base_tex: Texture2D = frames[0] if not frames.is_empty() else null
	var used: Rect2i = _compute_used_rect(sprite_id, frames)
	var sil: Texture2D = _get_silhouette(sprite_id, base_tex)

	var zone_id: String = str(e.get("zone", ""))
	var zone_info: Dictionary = ZoneRegistry.get_zone(zone_id) if zone_id != "" else {}
	var fallback_accent: Color = e.get("accent", CODEX_BLUE) as Color
	var zone_accent: Color = zone_info.get("accent", fallback_accent) as Color

	_stage.set_subject(frames, sil, used, disc, zone_accent)

	if disc:
		_detail_name.text = str(e["name"])
		_detail_name.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
		_detail_new_badge.visible = is_entry_unread(id)
		_detail_role.text = str(e["role"])
		_detail_role.visible = _detail_role.text != ""
		if zone_id != "":
			_detail_zone.text = "Zona: %s" % ZoneRegistry.short_name(zone_id)
			_detail_zone.add_theme_color_override("font_color", zone_accent)
			_detail_zone.visible = true
		else:
			_detail_zone.text = ""
			_detail_zone.visible = false
		_detail_text.text = str(e["text"])
		_detail_text.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	else:
		_detail_name.text = "???"
		_detail_name.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		_detail_new_badge.visible = false
		_detail_role.text = ""
		_detail_role.visible = false
		_detail_zone.text = "Zona: ???"
		_detail_zone.add_theme_color_override("font_color", Color("#646D82"))
		_detail_zone.visible = true
		_detail_text.text = "Sin descubrir"
		_detail_text.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)


# --- Entrada por teclado ----------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if Engine.get_process_frames() == _opened_frame:
		return

	if event.is_action_pressed("pause"):
		# Si está suelto fuera del HUD, Esc también lo cierra aquí.
		if not _is_inside_hud():
			close_panel()
			get_viewport().set_input_as_handled()
		return

	if not (event is InputEventKey):
		return
	var key_ev: InputEventKey = event as InputEventKey
	if not key_ev.pressed:
		return

	if not key_ev.echo:
		if key_ev.physical_keycode == KEY_Q or key_ev.keycode == KEY_Q:
			_step_category(-1)
			get_viewport().set_input_as_handled()
			return
		if key_ev.physical_keycode == KEY_E or key_ev.keycode == KEY_E:
			_step_category(1)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		_step_entry(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		_step_entry(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		_step_entry(-GRID_COLS)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		_step_entry(GRID_COLS)
		get_viewport().set_input_as_handled()


func _is_inside_hud() -> bool:
	var p: Node = get_parent()
	while p != null:
		if p is HUD:
			return true
		p = p.get_parent()
	return false


func _step_category(delta_idx: int) -> void:
	var cats: Array[String] = CodexData.CATEGORIES
	if cats.is_empty():
		return
	var cur: int = cats.find(_selected_category)
	if cur < 0:
		cur = 0
	var nxt: int = posmod(cur + delta_idx, cats.size())
	select_category(cats[nxt], true)


func _step_entry(delta_idx: int) -> void:
	var entries: Array[Dictionary] = _entries_in_category(_selected_category)
	if entries.is_empty():
		return
	var cur: int = 0
	for i: int in range(entries.size()):
		if str(entries[i]["id"]) == _selected_id:
			cur = i
			break
	var nxt: int = posmod(cur + delta_idx, entries.size())
	var next_id: String = str(entries[nxt]["id"])
	select_entry(next_id, true)
	if _card_widgets.has(next_id):
		_scroll.ensure_control_visible(_card_widgets[next_id] as Control)


# --- Animaciones breves -----------------------------------------------------

func _play_open_animation() -> void:
	if _open_tween != null:
		_open_tween.kill()
	pivot_offset = Vector2(PANEL_WIDTH * 0.5, PANEL_HEIGHT * 0.5)
	scale = Vector2(0.93, 0.96)
	modulate.a = 0.0
	_open_tween = create_tween().set_parallel(true)
	_open_tween.tween_property(self, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_open_tween.tween_property(self, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _play_page_turn() -> void:
	if _page_tween != null:
		_page_tween.kill()
	_right_content.modulate.a = 0.42
	_page_turn_overlay.progress = 0.01
	_page_turn_overlay.queue_redraw()
	_page_tween = create_tween().set_parallel(true)
	_page_tween.tween_property(_right_content, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_page_tween.tween_method(_set_turn_progress, 0.01, 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _set_turn_progress(v: float) -> void:
	_page_turn_overlay.progress = v
	_page_turn_overlay.queue_redraw()
