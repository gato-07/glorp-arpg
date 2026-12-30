class_name ChatBox
extends Control
## Chat de la sala en el HUD: registro abajo a la izquierda y caja de texto. Enter abre y envía, Esc
## cancela. Mientras se escribe cubre la pantalla con un control invisible que se queda los clics, y
## `HUD.is_typing()` frena teclado y movimiento (WorldRoot.is_ui_blocking_attack). Todo se dibuja como
## texto plano: nada de lo recibido se interpreta.

const LEFT: float = 7.0
const WIDTH: float = 204.0
## Base del registro; debajo cabe la caja y luego viene la consola (y = 302).
const BASE: float = 282.0
const FIELD := Rect2(LEFT, 284.0, WIDTH, 15.0)
const LINE: float = 10.0
const FONT_SIZE: int = 8
const ROWS_OPEN: int = 9
const ROWS_IDLE: int = 5
## Segundos que se ve un mensaje sin abrir el chat.
const LIFE: float = 9.0
const FADE: float = 1.2
## Entre dos avisos de «no hay sala».
const HINT_EVERY: int = 3000

static var _active: ChatBox = null

var hud: HUD = null

var _typing: bool = false
var _edit: LineEdit = null
var _hint: String = ""
var _hint_left: float = 0.0
var _hint_at: int = -HINT_EVERY
var _scroll: int = 0
var _was_empty: bool = false
## Renglones ya partidos: {"serial", "x", "text", "color", "name", "name_color"}
var _rows: Array[Dictionary] = []
## serial -> segundos que le quedan a la vista
var _left: Dictionary = {}


## Hay alguien escribiendo en este equipo.
static func is_busy() -> bool:
	return is_instance_valid(_active) and _active.is_typing()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	_active = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_edit = LineEdit.new()
	_edit.visible = false
	_edit.max_length = NetChat.TEXT_MAX
	_edit.context_menu_enabled = false
	_edit.placeholder_text = "Escribe a la sala"
	_edit.add_theme_font_size_override("font_size", FONT_SIZE)
	_edit.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	_edit.add_theme_color_override("font_placeholder_color", UiTheme.TEXT_MUTED)
	_edit.add_theme_color_override("caret_color", UiTheme.TESLA_CYAN)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.03, 0.03, 0.06, 0.94)
	box.border_color = UiTheme.BRASS_BORDER
	box.set_border_width_all(1)
	box.content_margin_left = 4.0
	box.content_margin_right = 4.0
	box.content_margin_top = 1.0
	box.content_margin_bottom = 1.0
	_edit.add_theme_stylebox_override("normal", box)
	_edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	add_child(_edit)
	_edit.position = FIELD.position
	_edit.size = FIELD.size
	_edit.focus_exited.connect(close.bind(true))
	_edit.text_changed.connect(func(_t: String) -> void: queue_redraw())
	Net.chat.changed.connect(_rebuild)
	Net.chat.said.connect(_on_said)
	EventBus.zone_changed.connect(_on_zone_changed)
	_rebuild()


func _exit_tree() -> void:
	_typing = false
	if _active == self:
		_active = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		close(true)


# --- Abrir y cerrar -------------------------------------------------------------------

func is_typing() -> bool:
	return _typing and Net.is_online()


func open() -> void:
	if _typing:
		return
	if not Net.is_online():
		var now: int = Time.get_ticks_msec()
		if now - _hint_at >= HINT_EVERY:
			_hint_at = now
			EventBus.toast_message.emit(NetChat.NO_ROOM, UiTheme.TEXT_MUTED)
		return
	_typing = true
	_scroll = 0
	_hint_left = 0.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_edit.visible = true
	_edit.grab_focus()
	_edit.edit()
	_edit.caret_column = _edit.text.length()
	queue_redraw()


## `keep`: guarda lo escrito para la próxima vez (se cerró sin que el jugador lo pidiera).
func close(keep: bool = false) -> void:
	if not _typing:
		return
	_typing = false
	_scroll = 0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not keep:
		_edit.clear()
	_edit.release_focus()
	_edit.visible = false
	queue_redraw()


func submit() -> void:
	var why: String = Net.chat.say(_edit.text)
	if why == "":
		close()
		return
	_hint = why
	_hint_left = 1.8
	queue_redraw()


func _on_zone_changed(_id: String, _zone_name: String) -> void:
	close(true)


# Antes que nadie: Enter, Esc y las teclas que LineEdit no quiere o que moverían el foco.
func _input(event: InputEvent) -> void:
	if not is_typing():
		return
	if event.is_action_pressed("pause"):
		close()
	elif event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		if not k.pressed or _edit.has_ime_text():
			return
		match k.keycode if k.keycode != KEY_NONE else k.physical_keycode:
			KEY_ENTER, KEY_KP_ENTER:
				if not k.echo:
					submit()
			KEY_UP:
				_scroll_by(1)
			KEY_DOWN:
				_scroll_by(-1)
			KEY_PAGEUP:
				_scroll_by(ROWS_OPEN - 1)
			KEY_PAGEDOWN:
				_scroll_by(1 - ROWS_OPEN)
			KEY_TAB:
				pass
			_:
				return
	else:
		return
	get_viewport().set_input_as_handled()


# Un clic fuera de la caja solo la cierra; la rueda recorre el historial.
func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not _typing or mb == null:
		return
	accept_event()
	if not mb.pressed:
		return
	match mb.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			_scroll_by(2)
		MOUSE_BUTTON_WHEEL_DOWN:
			_scroll_by(-2)
		_:
			if not Rect2(LEFT, BASE - LINE * float(ROWS_OPEN), WIDTH, 120.0).has_point(mb.position):
				close(true)


func _scroll_by(rows: int) -> void:
	_scroll = clampi(_scroll + rows, 0, maxi(0, _rows.size() - ROWS_OPEN))
	queue_redraw()


# --- Registro ---------------------------------------------------------------------------

func _on_said(entry: Dictionary) -> void:
	_left[entry["serial"]] = LIFE
	var peer: int = entry["peer"]
	var mine: bool = peer == Net.my_id()
	if not mine:
		SoundManager.play_sfx("dialog_pop", 0.03, -13.0)
	var actor: Node2D = get_tree().get_first_node_in_group("player") as Node2D if mine else Net.remote(peer) as Node2D
	if actor != null:
		ChatBubble.over(actor, entry["text"], entry["color"])


# Parte solo lo nuevo; lo que salió del historial se quita.
func _rebuild() -> void:
	var entries: Array[Dictionary] = Net.chat.entries
	var first: int = int(entries[0]["serial"]) if not entries.is_empty() else 0x7FFFFFFF
	_rows = _rows.filter(func(r: Dictionary) -> bool: return int(r["serial"]) >= first)
	for s: int in _left.keys():
		if s < first:
			_left.erase(s)
	var last: int = int(_rows[-1]["serial"]) if not _rows.is_empty() else -1
	var font: Font = get_theme_default_font()
	for e: Dictionary in entries:
		if int(e["serial"]) <= last:
			continue
		var who: String = str(e["name"]) + ": " if int(e["peer"]) != 0 else ""
		var x: float = font.get_string_size(who, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
		var lines: PackedStringArray = split_lines(font, FONT_SIZE, e["text"], WIDTH - 10.0 - x, WIDTH - 10.0)
		for i: int in range(lines.size()):
			_rows.append({
				"serial": e["serial"], "x": x if i == 0 else 0.0, "text": lines[i], "name": who if i == 0 else "", "name_color": e["color"],
				"color": UiTheme.TEXT_PARCHMENT if who != "" else Color(e["color"], 0.8),
			})
		if _scroll > 0: # quien está leyendo lo de antes no pierde el sitio
			_scroll += lines.size()
	_scroll = clampi(_scroll, 0, maxi(0, _rows.size() - ROWS_OPEN))
	queue_redraw()


## Parte un texto en renglones; el primero puede ser más corto. Las palabras enormes se cortan.
static func split_lines(font: Font, font_size: int, text: String, first_width: float, width: float) -> PackedStringArray:
	var out: PackedStringArray = []
	var line: String = ""
	var fits: Callable = func(s: String) -> bool:
		return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size).x <= (first_width if out.is_empty() else width)
	for word: String in text.split(" ", false):
		var joined: String = word if line == "" else line + " " + word
		if fits.call(joined):
			line = joined
			continue
		if line != "" or first_width < width and out.is_empty():
			out.append(line)
			line = ""
		while word.length() > 1 and not fits.call(word):
			var n: int = word.length() - 1
			while n > 1 and not fits.call(word.left(n)):
				n -= 1
			out.append(word.left(n))
			word = word.substr(n)
		line = word
	if line != "" or out.is_empty():
		out.append(line)
	return out


func _process(delta: float) -> void:
	var modal: bool = hud != null and hud.is_modal_open()
	if _typing and (modal or not Net.is_online()):
		close(true)
	visible = not modal # tapado por un panel, un mensaje no gasta su tiempo
	if modal:
		return
	if _hint_left > 0.0:
		_hint_left -= delta
	for s: int in _left.keys():
		_left[s] = float(_left[s]) - delta
		if float(_left[s]) <= 0.0:
			_left.erase(s)
	var empty: bool = _left.is_empty() and not _typing
	if not empty or not _was_empty:
		queue_redraw()
	_was_empty = empty


## Lo que ocupa ahora mismo; vacío si no se ve nada.
func used_rect() -> Rect2:
	if not visible:
		return Rect2()
	if _typing:
		var top: float = BASE - LINE * float(ROWS_OPEN) - 3.0
		return Rect2(LEFT, top, WIDTH, FIELD.end.y - top)
	var n: int = _shown_rows().size()
	return Rect2(LEFT, BASE - LINE * float(n), WIDTH, LINE * float(n)) if n > 0 else Rect2()


func _shown_rows() -> Array[Dictionary]:
	if _typing:
		var end: int = _rows.size() - _scroll
		return _rows.slice(maxi(0, end - ROWS_OPEN), end)
	if _left.is_empty():
		return []
	var live: Array[Dictionary] = _rows.slice(maxi(0, _rows.size() - ROWS_IDLE * 2)).filter(func(r: Dictionary) -> bool: return _left.has(r["serial"]))
	return live.slice(maxi(0, live.size() - ROWS_IDLE))


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var rows: Array[Dictionary] = _shown_rows()
	if _typing:
		var h: float = LINE * float(ROWS_OPEN) + 3.0
		draw_rect(Rect2(LEFT, BASE - h, WIDTH, h), Color(0.03, 0.03, 0.06, 0.80))
		draw_rect(Rect2(LEFT + 0.5, BASE - h + 0.5, WIDTH - 1.0, h - 1.0), Color(UiTheme.BRASS_BORDER, 0.45), false, 1.0)
		if _rows.size() > ROWS_OPEN:
			var part: float = maxf(8.0, roundf((h - 4.0) * float(ROWS_OPEN) / float(_rows.size())))
			var up: float = float(_scroll) / float(_rows.size() - ROWS_OPEN)
			draw_rect(Rect2(LEFT + WIDTH - 4.0, roundf(lerpf(BASE - 2.0 - part, BASE - h + 2.0, up)), 2.0, part), UiTheme.BRASS_BORDER)
		if rows.is_empty():
			_text(font, Vector2(LEFT + 4.0, BASE - 4.0), "Nadie ha dicho nada todavía", UiTheme.TEXT_MUTED, 1.0)
	for i: int in range(rows.size()):
		var r: Dictionary = rows[i]
		var y: float = BASE - LINE * float(rows.size() - i)
		var a: float = 1.0 if _typing else clampf(float(_left.get(r["serial"], 0.0)) / FADE, 0.0, 1.0)
		if not _typing:
			var w: float = float(r["x"]) + font.get_string_size(r["text"], HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
			draw_rect(Rect2(LEFT, y, ceilf(w) + 8.0, LINE), Color(0.03, 0.03, 0.06, 0.55 * a))
		if r["name"] != "":
			_text(font, Vector2(LEFT + 4.0, y + 8.0), r["name"], r["name_color"], a)
		_text(font, Vector2(LEFT + 4.0 + float(r["x"]), y + 8.0), r["text"], r["color"], a)
	if _typing and _hint_left > 0.0:
		_text(font, Vector2(FIELD.end.x + 5.0, FIELD.position.y + 11.0), _hint, Color("#FFB347"), 1.0)
	elif _typing and _edit.text.length() > NetChat.TEXT_MAX - 30:
		_text(font, Vector2(FIELD.end.x + 5.0, FIELD.position.y + 11.0), str(NetChat.TEXT_MAX - _edit.text.length()), UiTheme.TEXT_MUTED, 1.0)


func _text(font: Font, at: Vector2, text: String, color: Color, alpha: float) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, 2, Color(0.02, 0.02, 0.04, 0.9 * alpha))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, Color(color, color.a * alpha))
