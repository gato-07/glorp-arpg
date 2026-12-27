class_name DialogBox
extends Control
## Viñeta de diálogo: brota junto al NPC con su retrato, escribe letra a letra y ofrece opciones.
## Las opciones emiten EventBus.shop_requested / trainer_requested / meal_requested; el HUD cierra la viñeta y abre el panel.

signal closed()
signal quest_panel_requested()

const BOX: Vector2 = Vector2(304.0, 98.0)
const PORTRAIT_POS: Vector2 = Vector2(8.0, 13.0)
const TEXT_X: float = 90.0
const SAFE: Rect2 = Rect2(6.0, 40.0, 628.0, 230.0) # deja libre la fila superior y la consola
const PAGE_CHARS: int = 116
const OPTION_LABELS: Dictionary = {
	"shop": "Comerciar",
	"train": "Entrenar",
	"eat": "Comer",
	"quests": "Encargo",
	"talk": "Hablar",
	"leave": "Adiós",
}
const PRIMARY_OPTION: Dictionary = {
	NpcDialogue.MERCHANT: "shop",
	NpcDialogue.TRAINER: "train",
	NpcDialogue.COOK: "eat",
	NpcDialogue.JUAN: "quests",
}
const OPEN_SFX: Dictionary = {
	NpcDialogue.MERCHANT: "coat_open",
	NpcDialogue.TRAINER: "emerald_chime",
	NpcDialogue.COOK: "cook_sizzle",
}
const BOX_BG: Dictionary = {
	NpcDialogue.MERCHANT: Color(0.055, 0.040, 0.085, 0.97),
	NpcDialogue.TRAINER: Color(0.030, 0.062, 0.060, 0.97),
	NpcDialogue.COOK: Color(0.052, 0.058, 0.048, 0.97),
	NpcDialogue.JUAN: Color(0.058, 0.048, 0.044, 0.97),
}

var npc_id: String = ""

var _voice: NpcVoice = NpcVoice.new()
var _npc: WorldInteractable = null
var _name_label: Label
var _text_label: Label
var _buttons: Array[Button] = []
var _options: Array[String] = []
var _selected: int = 0
var _pages: Array[String] = []
var _leaving: bool = false
var _leave_timer: float = 0.0
var _time: float = 0.0
var _tween: Tween = null


func _ready() -> void:
	visible = false
	custom_minimum_size = BOX
	size = BOX
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 40
	_name_label = _label(10, UiTheme.BRASS_BRIGHT, Rect2(TEXT_X, 7.0, 206.0, 14.0))
	_text_label = _label(9, UiTheme.TEXT_PARCHMENT, Rect2(TEXT_X, 23.0, 206.0, 48.0))
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text_label.add_theme_constant_override("line_spacing", 0)
	for i: int in range(3):
		var btn := Button.new()
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 8)
		btn.position = Vector2(TEXT_X + 69.0 * float(i), 74.0)
		btn.size = Vector2(66.0, 17.0)
		btn.pressed.connect(choose.bind(i))
		btn.mouse_entered.connect(_select.bind(i))
		add_child(btn)
		_buttons.append(btn)
	if not EventBus.player_died.is_connected(NpcDialogue.notify_player_died):
		EventBus.player_died.connect(NpcDialogue.notify_player_died)


func _label(font_size: int, color: Color, r: Rect2) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.position = r.position
	lbl.size = r.size
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	add_child(lbl)
	return lbl


func open(p_npc_id: String) -> void:
	if visible and p_npc_id == npc_id:
		return
	_release_npc()
	npc_id = p_npc_id if NpcDialogue.NAMES.has(p_npc_id) else NpcDialogue.MERCHANT
	_npc = _find_npc()
	_leaving = false
	_name_label.text = str(NpcDialogue.NAMES[npc_id])
	_name_label.add_theme_color_override("font_color", NpcSpeechStrip.accent(npc_id))
	_options.assign([PRIMARY_OPTION.get(npc_id, "shop"), "talk", "leave"])
	for i: int in range(_buttons.size()):
		_buttons[i].text = "%d  %s" % [i + 1, OPTION_LABELS[_options[i]]]
	_select(0)
	size = BOX
	_place()
	visible = true
	_say(NpcDialogue.greeting(npc_id))
	SoundManager.play_sfx("dialog_pop", 0.05, -9.0)
	var open_sfx: String = str(OPEN_SFX.get(npc_id, ""))
	if open_sfx != "":
		SoundManager.play_sfx(open_sfx, 0.04, -13.0)
	if _npc != null:
		_npc.in_dialog = true
		_npc.play_gesture()
	if _tween != null:
		_tween.kill()
	scale = Vector2(0.25, 0.25)
	modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.30).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, 0.10)


func close_panel() -> void:
	if not visible:
		return
	visible = false
	_voice.finish()
	_release_npc()
	closed.emit()


func _release_npc() -> void:
	if is_instance_valid(_npc):
		_npc.talking = false
		_npc.in_dialog = false
	_npc = null


func _find_npc() -> WorldInteractable:
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var best: WorldInteractable = null
	for n: Node in get_tree().get_nodes_in_group("interactables"):
		var inter: WorldInteractable = n as WorldInteractable
		if inter == null or inter.npc_id() != npc_id:
			continue
		if best == null or (player != null and inter.global_position.distance_to(player.global_position) < best.global_position.distance_to(player.global_position)):
			best = inter
	return best


# --- Conversación -------------------------------------------------------------

## Trocea por frases para que cada página quepa en la viñeta.
static func paginate(text: String) -> Array[String]:
	var pages: Array[String] = []
	var cur: String = ""
	for word: String in text.split(" ", false):
		var full: bool = cur.length() + word.length() + 1 > PAGE_CHARS
		var sentence_end: bool = cur.length() > PAGE_CHARS * 0.55 and cur.right(1) in [".", "!", "?", "…"]
		if cur != "" and (full or sentence_end):
			pages.append(cur)
			cur = word
		else:
			cur = word if cur == "" else cur + " " + word
	if cur != "":
		pages.append(cur)
	# Una última página de dos palabras queda ridícula: se une si cabe
	if pages.size() > 1 and pages[-1].length() + pages[-2].length() + 1 <= PAGE_CHARS + 14:
		var tail: String = pages.pop_back()
		pages[-1] += " " + tail
	return pages


func _say(text: String) -> void:
	_pages = paginate(text)
	_next_page()


func _next_page() -> void:
	_voice.start(npc_id, _text_label, _pages.pop_front())
	_refresh_options()


func _choosing() -> bool:
	return not _voice.talking and _pages.is_empty() and not _leaving


func _refresh_options() -> void:
	var on: bool = _choosing()
	for i: int in range(_buttons.size()):
		_buttons[i].visible = on
	queue_redraw()


## Pulsar completa el texto; con el texto completo, pasa de página.
func advance() -> void:
	if _voice.talking:
		_voice.finish()
		_on_page_done()
	elif not _pages.is_empty():
		SoundManager.play_sfx("ui_click", 0.06, -12.0)
		_next_page()
	elif _leaving:
		close_panel()


func _on_page_done() -> void:
	_leave_timer = 1.1
	_refresh_options()


func _select(i: int) -> void:
	_selected = posmod(i, _buttons.size())
	for k: int in range(_buttons.size()):
		UiTheme.style_button(_buttons[k], NpcSpeechStrip.accent(npc_id) if k == _selected else UiTheme.IRON_MID, k == _selected, 3, 1)


func choose(i: int) -> void:
	if not visible or not _choosing() or i < 0 or i >= _options.size():
		return
	_select(i)
	SoundManager.play_sfx("ui_click", 0.06, -8.0)
	match _options[i]:
		"shop":
			close_panel()
			EventBus.shop_requested.emit()
		"train":
			close_panel()
			EventBus.trainer_requested.emit()
		"eat":
			close_panel()
			EventBus.meal_requested.emit()
		"quests":
			close_panel()
			quest_panel_requested.emit()
		"talk":
			_say(NpcDialogue.next_talk(npc_id))
		"leave":
			_leaving = true
			_say(NpcDialogue.pick(npc_id, "leave"))


# --- Entrada --------------------------------------------------------------------

# En _input para adelantarse al jugador y al cinturón. La E que abre la viñeta llega por
# _unhandled_input, cuando esta función ya vio ese evento cerrada: no puede avanzar nada.
func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed:
		return
	var code: Key = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	var handled: bool = true
	match code:
		KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not key.echo:
				if _choosing():
					choose(_selected)
				else:
					advance()
		KEY_1, KEY_2, KEY_3, KEY_4:
			if not key.echo:
				if _choosing():
					choose(int(code) - int(KEY_1))
				else:
					advance()
		KEY_LEFT, KEY_A, KEY_UP, KEY_W:
			if _choosing():
				_select(_selected - 1)
		KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S:
			if _choosing():
				_select(_selected + 1)
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null:
		accept_event()
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			advance()


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	if _voice.talking:
		_voice.tick(delta)
		if not _voice.talking:
			_on_page_done()
	elif _leaving and _pages.is_empty():
		_leave_timer -= delta
		if _leave_timer <= 0.0:
			close_panel()
			return
	if is_instance_valid(_npc):
		_npc.talking = _voice.talking
	queue_redraw()


# --- Colocación y dibujo ----------------------------------------------------------

func _npc_screen() -> Vector2:
	return get_viewport().get_canvas_transform() * (_npc.global_position + Vector2(0.0, -30.0))


func _place() -> void:
	if _npc == null:
		position = Vector2(roundf((640.0 - BOX.x) * 0.5), SAFE.end.y - BOX.y)
		pivot_offset = Vector2(BOX.x * 0.5, BOX.y)
		return
	var head: Vector2 = _npc_screen()
	var on_right: bool = head.x < 320.0
	var pos := Vector2(head.x + 36.0 if on_right else head.x - 36.0 - BOX.x, head.y - BOX.y * 0.5)
	pos = pos.clamp(SAFE.position, SAFE.end - BOX)
	var player: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	if player != null:
		var feet: Vector2 = get_viewport().get_canvas_transform() * player.global_position
		if Rect2(pos, BOX).intersects(Rect2(feet - Vector2(16.0, 34.0), Vector2(32.0, 40.0))):
			var above: float = feet.y - 40.0 - BOX.y
			pos.y = above if above >= SAFE.position.y else minf(feet.y + 10.0, SAFE.end.y - BOX.y)
	position = pos.round()
	pivot_offset = Vector2(0.0 if on_right else BOX.x, clampf(head.y - position.y, 12.0, BOX.y - 12.0))


func _draw() -> void:
	var col: Color = NpcSpeechStrip.accent(npc_id)
	var bg: Color = BOX_BG.get(npc_id, BOX_BG[NpcDialogue.MERCHANT]) as Color
	var box := Rect2(Vector2.ZERO, BOX)
	# Sombra y marco doble con esquinas recortadas
	draw_rect(Rect2(3.0, 4.0, BOX.x, BOX.y), Color(0.0, 0.0, 0.0, 0.35))
	if is_instance_valid(_npc):
		_draw_tail(bg)
	draw_rect(box.grow_individual(-2.0, 0.0, -2.0, 0.0), UiTheme.BRASS_BORDER)
	draw_rect(box.grow_individual(0.0, -2.0, 0.0, -2.0), UiTheme.BRASS_BORDER)
	draw_rect(box.grow(-1.0), UiTheme.BRASS_DARK)
	draw_rect(box.grow(-2.0), bg)
	draw_rect(Rect2(4.5, 4.5, BOX.x - 9.0, BOX.y - 9.0), Color(col, 0.28), false, 1.0)
	for c: Vector2 in [Vector2(4.0, 4.0), Vector2(BOX.x - 7.0, 4.0), Vector2(4.0, BOX.y - 7.0), BOX - Vector2(7.0, 7.0)]:
		draw_rect(Rect2(c, Vector2(3.0, 3.0)), UiTheme.BRASS_BRIGHT)
	# Retrato
	draw_rect(Rect2(PORTRAIT_POS - Vector2(2.0, 2.0), Vector2(76.0, 76.0)), UiTheme.BRASS_BORDER)
	draw_rect(Rect2(PORTRAIT_POS - Vector2(1.0, 1.0), Vector2(74.0, 74.0)), Color("#0c0a12"))
	draw_texture(NpcArt.get_portrait(npc_id, int(_time * 8.0), _voice.talking), PORTRAIT_POS)
	draw_rect(Rect2(TEXT_X, 21.0, 206.0, 1.0), Color(col, 0.35))
	if not _voice.talking and (not _pages.is_empty() or _leaving):
		var y: float = BOX.y - 17.0 + 1.5 * sin(_time * 7.0)
		draw_colored_polygon(PackedVector2Array([Vector2(BOX.x - 20.0, y), Vector2(BOX.x - 10.0, y), Vector2(BOX.x - 15.0, y + 6.0)]), UiTheme.BRASS_BRIGHT)


func _draw_tail(bg: Color) -> void:
	var tip: Vector2 = _npc_screen() - position
	var side: float = 0.0 if tip.x < BOX.x * 0.5 else BOX.x
	var dir: float = -1.0 if side == 0.0 else 1.0
	var y: float = clampf(tip.y, 14.0, BOX.y - 14.0)
	var reach: float = clampf((tip.x - side) * dir - 12.0, 0.0, 16.0)
	if reach < 5.0:
		return
	var end := Vector2(side + dir * reach, clampf(tip.y, y - 8.0, y + 8.0))
	draw_colored_polygon(PackedVector2Array([Vector2(side, y - 8.0), end, Vector2(side, y + 8.0)]), UiTheme.BRASS_BORDER)
	draw_colored_polygon(PackedVector2Array([Vector2(side - dir * 3.0, y - 6.0), end - Vector2(dir * 3.0, 0.0), Vector2(side - dir * 3.0, y + 6.0)]), bg)
