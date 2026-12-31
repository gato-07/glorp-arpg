class_name RoulettePanel
extends PanelContainer
## Ruleta del salón de Bibb. Poner fichas no cobra; Roulette.spin() cobra, decide, paga y guarda antes
## de que nada se mueva: aquí solo se enseña. Acelerar el giro o cerrar a medias no cambia el resultado.

signal closed()

const PANEL_SIZE := Vector2(574.0, 292.0)
const HISTORY: int = 12
const ROLL_SOUND_EVERY: float = 0.20
const GOLD := Color("#ffd94a")
const GOOD := Color("#9be8c8")
const BAD := Color("#ff94a0")
const SOUNDS: Array[String] = ["roulette_chip", "roulette_roll", "roulette_hop", "roulette_drop", "roulette_win", "roulette_lose"]
const HINT: String = "Clic pone la ficha, clic derecho la quita. Entre dos números cuentan los dos."
const HINT_KEYS: String = "Flechas: mover · E: poner · Q: quitar · 1-4: ficha · Espacio: girar · R: repetir · F: doblar"
const PAD_MOVES: Dictionary = {
	JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN,
	JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT,
}
const KEY_MOVES: Dictionary = {
	KEY_UP: Vector2i.UP, KEY_W: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_S: Vector2i.DOWN,
	KEY_LEFT: Vector2i.LEFT, KEY_A: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_D: Vector2i.RIGHT,
}

## Ficha elegida, 0-3.
var chip: int = 0

## Mesa de ahora y la del último giro: id -> lista de [ficha, Esquirlas].
var _stacks: Dictionary = {}
var _last: Dictionary = {}
var _result: Dictionary = {}
var _spinning: bool = false
var _past: Array[int] = []
var _sound_left: float = 0.0
var _stick_free: Dictionary = {} # eje -> si ya volvió al centro
var _quiet: bool = false # se está cerrando: sin sonidos de la bola

var _wheel: RouletteWheel
var _table: RouletteTable
var _shards_label: Label
var _display: Label
var _detail: Label
var _plaque: TextureRect
var _hint: Label
var _help: Label
var _staked: Label
var _history: _History
var _chip_btns: Array[Button] = []
var _spin_btn: Button
var _repeat_btn: Button
var _double_btn: Button
var _clear_btn: Button
var _speech: NpcSpeechStrip


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, Color(0.050, 0.046, 0.082, 0.97), 8, 6))
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.VOID_VIOLET)
	_build()
	RouletteArt.warm()
	EventBus.shards_changed.connect(_on_shards_changed)


func _exit_tree() -> void:
	RouletteArt.finish()


func open_panel() -> void:
	RouletteArt.warm()
	SoundManager.warm(SOUNDS)
	_result = {}
	_stacks = {}
	# Las fichas valen más al subir de nivel: «Repetir» usa las mismas, a su precio de hoy
	for id: String in _last:
		for piece: Array in _last[id]:
			piece[1] = Casino.chip(int(piece[0]))
	_table.set_stacks(_stacks)
	_table.clear_result()
	_wheel.glow = 0.0
	visible = true
	size = PANEL_SIZE
	position = Vector2(roundf((get_viewport_rect().size.x - PANEL_SIZE.x) * 0.5), 11.0)
	_say_display("Hagan juego", UiTheme.TESLA_CYAN)
	_detail.text = "Un solo cero. Vuelven 36 de cada 37."
	_show_hint(_table.spot)
	refresh()
	_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "roulette_open"))


func close_panel() -> void:
	if not visible:
		return
	if _spinning: # ya está cobrado y pagado: solo falta decirlo
		_quiet = true
		_wheel.finish()
		_quiet = false
		_tell_outcome()
	visible = false
	_speech.hush()
	closed.emit()


func is_spinning() -> bool:
	return _spinning


## Lo que hay en la mesa, como lo entiende Roulette: id -> Esquirlas.
func bets() -> Dictionary:
	return _sums(_stacks)


static func _sums(stacks: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id: String in stacks:
		var sum: int = 0
		for piece: Array in stacks[id]:
			sum += int(piece[1])
		out[id] = sum
	return out


static func _sum(stacks: Dictionary) -> int:
	var sum: int = 0
	for amount: int in _sums(stacks).values():
		sum += amount
	return sum


func set_chip(index: int) -> void:
	var next: int = clampi(index, 0, Casino.CHIPS.size() - 1)
	if next == chip:
		return
	chip = next
	SoundManager.play_sfx("ui_click")
	refresh()


# --- Mesa ------------------------------------------------------------------------------

## Pone la ficha elegida. No cobra nada, pero no deja poner más de lo que se tiene ni pasar del tope.
func place(id: String) -> void:
	if _spinning:
		_wheel.rush()
		return
	if not Roulette.has_spot(id):
		return
	var amount: int = Casino.chip(chip)
	if not _fits(_sum(_stacks) + amount):
		return
	_new_round()
	if not _stacks.has(id):
		_stacks[id] = []
	(_stacks[id] as Array).append([chip, amount])
	SoundManager.play_sfx("roulette_chip", 0.08, -9.0)
	_table.set_stacks(_stacks, id)
	refresh()


## Quita la última ficha puesta en esa casilla.
func take(id: String) -> void:
	if _spinning or not _stacks.has(id):
		return
	var stack: Array = _stacks[id]
	stack.pop_back()
	if stack.is_empty():
		_stacks.erase(id)
	SoundManager.play_sfx("roulette_chip", 0.08, -13.0, 0.8)
	_table.set_stacks(_stacks)
	refresh()


func clear_bets() -> void:
	if _spinning or _stacks.is_empty():
		return
	_stacks = {}
	SoundManager.play_sfx("roulette_chip", 0.08, -11.0, 0.7)
	_table.set_stacks(_stacks)
	refresh()


## Vuelve a poner la mesa del último giro.
func repeat_bets() -> void:
	if _spinning or _last.is_empty() or not _fits(_sum(_last)):
		return
	_new_round()
	_stacks = _last.duplicate(true)
	SoundManager.play_sfx("roulette_chip", 0.05, -8.0)
	_table.set_stacks(_stacks)
	refresh()


func double_bets() -> void:
	if _spinning or _stacks.is_empty() or not _fits(_sum(_stacks) * 2):
		return
	for id: String in _stacks:
		(_stacks[id] as Array).append_array((_stacks[id] as Array).duplicate(true))
	SoundManager.play_sfx("roulette_chip", 0.05, -8.0)
	_table.set_stacks(_stacks)
	refresh()


func _fits(sum: int) -> bool:
	if sum > GameState.shards:
		_refuse("poor", sum)
		return false
	if sum > Casino.table_max():
		_refuse("limit", sum)
		return false
	return true


func _refuse(why: String, sum: int = 0) -> void:
	SoundManager.play_sfx("shop_deny")
	match why:
		"poor":
			_say_display("Te faltan %d Esquirlas" % (sum - GameState.shards), BAD)
			_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "roulette_poor"))
		"limit":
			_say_display("Tope de la mesa: %d" % Casino.table_max(), BAD)
		"empty":
			_say_display("Pon alguna ficha", BAD)
		_:
			_say_display("Esa apuesta no vale", BAD)


## Se empieza a apostar otra vez: fuera lo del giro anterior.
func _new_round() -> void:
	_table.clear_result()
	_wheel.glow = 0.0
	if not _result.is_empty() or _display.text != "Hagan juego":
		_say_display("Hagan juego", UiTheme.TESLA_CYAN)
	_result = {}


# --- Giro ------------------------------------------------------------------------------

## Gira, o acelera el giro que ya está en marcha.
func spin() -> void:
	if _spinning:
		_wheel.rush()
		return
	var res: Dictionary = Roulette.spin(bets())
	if not bool(res["ok"]):
		_refuse(str(res["why"]), _sum(_stacks))
		return
	play_result(res)


## Anima un giro ya resuelto por Roulette.
func play_result(res: Dictionary) -> void:
	_table.clear_result()
	_result = res
	_spinning = true
	_sound_left = 0.0
	if not _stacks.is_empty():
		_last = _stacks.duplicate(true)
	_wheel.start(int(res["number"]))
	_say_display("No va más", UiTheme.TESLA_CYAN)
	_detail.text = "La bola está en ello."
	_plaque.visible = false
	if randf() < 0.3:
		_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "roulette_spin"))
	refresh()


func _on_landed() -> void:
	_spinning = false
	var number: int = int(_result["number"])
	var won: int = int(_result["won"])
	var cost: int = int(_result["cost"])
	_past.push_front(number)
	if _past.size() > HISTORY:
		_past.resize(HISTORY)
	_history.numbers = _past
	_history.queue_redraw()
	_plaque.texture = RouletteArt.plaque(number)
	_plaque.visible = true
	_detail.text = describe(number)
	_wheel.glow = 5.0 if won > 0 else 2.4
	_table.show_result(number, _result["hits"] as Array, _stacks)
	_stacks = {}
	_table.set_stacks(_stacks)
	var straight: bool = (_result["hits"] as Array).has(str(number))
	if won == 0:
		_say_display("Sale el %d. Nada" % number, UiTheme.TEXT_PARCHMENT)
	elif won < cost:
		_say_display("Vuelven %d de %d" % [won, cost], GOOD)
	elif won == cost:
		_say_display("Recuperas lo apostado", GOOD)
	else:
		_say_display("Cobras %d (+%d)" % [won, won - cost], GOLD)
	if not _quiet:
		_react(number, won, cost, straight)
	refresh()


func _react(number: int, won: int, cost: int, straight: bool) -> void:
	var moment: String = ""
	if straight:
		moment = "roulette_straight"
	elif won > 0:
		moment = "roulette_win" if won >= cost * 5 or (won > cost and randf() < 0.45) else ""
	elif number == 0:
		moment = "roulette_zero"
	elif randf() < 0.3:
		moment = "roulette_lose"
	if won > cost:
		SoundManager.play_sfx("roulette_win", 0.0, -5.0 if straight else -9.0, 1.06 if straight else 1.0)
	elif won == 0:
		SoundManager.play_sfx("roulette_lose", 0.03, -13.0)
	if moment != "":
		_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, moment))


## "Rojo, impar y falta". El cero no es nada de eso.
static func describe(number: int) -> String:
	if number == 0:
		return "Cero. Ni color, ni par, ni nada."
	return "%s, %s y %s" % ["Rojo" if Roulette.is_red(number) else "Negro", "par" if number % 2 == 0 else "impar", "falta" if number <= 18 else "pasa"]


## Si se cierra a medio giro, el resultado se cuenta con un aviso.
func _tell_outcome() -> void:
	var won: int = int(_result["won"])
	if won > 0:
		EventBus.toast_message.emit("Ruleta: sale el %d y cobras %d Esquirlas" % [int(_result["number"]), won], GOLD)
	else:
		EventBus.toast_message.emit("Ruleta: sale el %d. Nada" % int(_result["number"]), UiTheme.TEXT_MUTED)


func _on_hopped(strength: float) -> void:
	if _quiet:
		return
	if strength > 0.3:
		SoundManager.play_sfx("roulette_hop", 0.05, -16.0 + 6.0 * strength, 1.25 - 0.25 * strength)
	else:
		SoundManager.play_sfx("roulette_drop", 0.0, -9.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_wheel.tick(delta)
	_table.tick(delta)
	if _wheel.is_rolling():
		_sound_left -= delta
		if _sound_left <= 0.0:
			_sound_left = ROLL_SOUND_EVERY
			var speed: float = _wheel.ball_speed()
			SoundManager.play_sfx("roulette_roll", 0.02, -19.0 + 7.0 * speed, 0.75 + 0.5 * speed)


func _on_shards_changed(_value: int) -> void:
	if visible:
		refresh()


func _say_display(text: String, color: Color) -> void:
	_display.text = text
	_display.add_theme_color_override("font_color", color)


## Lo que cubre y paga la casilla señalada.
func _show_hint(id: String) -> void:
	_help.text = HINT_KEYS if _table.is_keyboard() else HINT
	if id == "":
		_hint.text = "Señala una casilla para ver lo que cubre"
		_hint.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		return
	_hint.text = "%s · paga %d:1" % [Roulette.spot_name(id), Roulette.payout(id)]
	if _stacks.has(id):
		_hint.text += " · llevas %d" % int(bets()[id])
	_hint.add_theme_color_override("font_color", UiTheme.AETHER_GOLD)


func refresh() -> void:
	# Mientras gira, el saldo no adelanta el premio
	var hidden_win: int = int(_result["won"]) if _spinning else 0
	_shards_label.text = "%d Esquirlas" % (GameState.shards - hidden_win)
	var sum: int = int(_result["cost"]) if _spinning else _sum(_stacks)
	_staked.text = "Apostado %d de %d" % [sum, Casino.table_max()]
	if not _spinning and not _result.is_empty():
		_staked.text = "Apostaste %d · cobras %d" % [int(_result["cost"]), int(_result["won"])]
	for i: int in range(_chip_btns.size()):
		_chip_btns[i].text = str(Casino.chip(i))
		_chip_btns[i].disabled = _spinning
		UiTheme.skin_tab(_chip_btns[i], i == chip, UiTheme.BRASS_BRIGHT, 3, 1)
	_spin_btn.text = "Acelerar" if _spinning else "Girar"
	_repeat_btn.disabled = _spinning or _last.is_empty()
	_double_btn.disabled = _spinning or _stacks.is_empty()
	_clear_btn.disabled = _spinning or _stacks.is_empty()
	_show_hint(_table.spot)


# --- Teclado y mando ----------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible or ChatBox.is_busy():
		return
	var used: bool = false
	if event is InputEventKey and event.is_pressed():
		used = _on_key(event as InputEventKey)
	elif event is InputEventJoypadButton and event.is_pressed():
		used = _on_pad((event as InputEventJoypadButton).button_index)
	elif event is InputEventJoypadMotion:
		used = _on_stick(event as InputEventJoypadMotion)
	if used and is_inside_tree():
		get_viewport().set_input_as_handled()


func _on_key(key: InputEventKey) -> bool:
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	if KEY_MOVES.has(key.keycode): # dejarla apretada sigue moviendo
		_table.move_cursor(KEY_MOVES[key.keycode] as Vector2i)
		return true
	if not (key.keycode in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_E, KEY_ENTER, KEY_KP_ENTER, KEY_Q, KEY_SPACE, KEY_R, KEY_F, KEY_BACKSPACE, KEY_DELETE]):
		return false
	if key.echo: # ni fichas ni giros en cadena
		return true
	match key.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			if not _spinning:
				set_chip(key.keycode - KEY_1)
		KEY_E, KEY_ENTER, KEY_KP_ENTER:
			place(_table.spot)
		KEY_Q:
			take(_table.spot)
		KEY_SPACE:
			spin()
		KEY_R:
			repeat_bets()
		KEY_F:
			double_bets()
		_:
			clear_bets()
	return true


func _on_pad(button: JoyButton) -> bool:
	if PAD_MOVES.has(button):
		_table.move_cursor(PAD_MOVES[button] as Vector2i)
		return true
	match button:
		JOY_BUTTON_A:
			place(_table.spot)
		JOY_BUTTON_X:
			take(_table.spot)
		JOY_BUTTON_Y:
			spin()
		JOY_BUTTON_B:
			close_panel()
		JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
			if not _spinning:
				set_chip(chip + (-1 if button == JOY_BUTTON_LEFT_SHOULDER else 1))
		JOY_BUTTON_LEFT_STICK:
			repeat_bets()
		JOY_BUTTON_RIGHT_STICK:
			double_bets()
		JOY_BUTTON_BACK:
			clear_bets()
		_:
			return false
	return true


## Un paso por cada empujón de la palanca; hay que soltarla para dar otro.
func _on_stick(motion: InputEventJoypadMotion) -> bool:
	if not (motion.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]):
		return false
	if absf(motion.axis_value) < 0.3:
		_stick_free[motion.axis] = true
	elif absf(motion.axis_value) > 0.65 and bool(_stick_free.get(motion.axis, true)):
		_stick_free[motion.axis] = false
		var step: int = 1 if motion.axis_value > 0.0 else -1
		_table.move_cursor(Vector2i(step, 0) if motion.axis == JOY_AXIS_LEFT_X else Vector2i(0, step))
	return true


# --- Montaje ------------------------------------------------------------------------------

static func _label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 3)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root.add_child(header)
	header.add_child(UiTheme.make_title("Ruleta de Bibb"))
	_shards_label = _label("", 10, GOOD)
	_shards_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_shards_label)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)
	root.add_child(UiTheme.make_divider())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 9)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	_build_wheel(body)
	_build_side(body)

	_speech = NpcSpeechStrip.new(NpcDialogue.MERCHANT)
	root.add_child(_speech)


func _build_wheel(body: HBoxContainer) -> void:
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 3)
	body.add_child(left)
	_wheel = RouletteWheel.new()
	_wheel.pressed.connect(spin)
	_wheel.hopped.connect(_on_hopped)
	_wheel.landed.connect(_on_landed)
	left.add_child(_wheel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	left.add_child(row)
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(32.0, 32.0)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.draw.connect(func() -> void: slot.draw_rect(Rect2(0.5, 0.5, 31.0, 31.0), Color(UiTheme.BRASS_BORDER, 0.35), false, 1.0))
	row.add_child(slot)
	_plaque = TextureRect.new()
	_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plaque.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_plaque.visible = false
	slot.add_child(_plaque)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	_display = _label("", 12, UiTheme.TESLA_CYAN)
	_display.clip_text = true
	words.add_child(_display)
	_detail = _label("", 8, UiTheme.TEXT_MUTED)
	_detail.clip_text = true
	words.add_child(_detail)

	_history = _History.new()
	left.add_child(_history)


func _build_side(body: HBoxContainer) -> void:
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 2)
	body.add_child(side)
	_table = RouletteTable.new()
	_table.placed.connect(place)
	_table.removed.connect(take)
	_table.pointed.connect(_show_hint)
	side.add_child(_table)
	_hint = _label("", 9, UiTheme.TEXT_MUTED)
	_hint.clip_text = true
	side.add_child(_hint)
	_help = _label("", 7, UiTheme.TEXT_MUTED)
	_help.clip_text = true
	side.add_child(_help)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	side.add_child(gap)

	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 4)
	side.add_child(chips)
	for i: int in range(Casino.CHIPS.size()):
		var btn: Button = _button("Chip%d" % i, "", set_chip.bind(i), Vector2(48.0, 21.0), 9)
		btn.icon = RouletteArt.chip(i)
		btn.add_theme_constant_override("h_separation", 3)
		chips.add_child(btn)
		_chip_btns.append(btn)
	_staked = _label("", 9, UiTheme.TEXT_PARCHMENT)
	_staked.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_staked.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_staked.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_staked.clip_text = true
	chips.add_child(_staked)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 4)
	side.add_child(actions)
	_repeat_btn = _button("RepeatButton", "Repetir", repeat_bets, Vector2(62.0, 24.0), 9)
	_double_btn = _button("DoubleButton", "Doblar", double_bets, Vector2(62.0, 24.0), 9)
	_clear_btn = _button("ClearButton", "Limpiar", clear_bets, Vector2(62.0, 24.0), 9)
	for btn: Button in [_repeat_btn, _double_btn, _clear_btn]:
		UiTheme.skin_button(btn, UiTheme.ButtonLevel.NORMAL, UiTheme.BRASS_BORDER, 4, 2)
		actions.add_child(btn)
	_spin_btn = _button("SpinButton", "Girar", spin, Vector2(0.0, 24.0), 12)
	_spin_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.skin_button(_spin_btn, UiTheme.ButtonLevel.IMPORTANT, UiTheme.VOID_VIOLET, 6, 2)
	actions.add_child(_spin_btn)


func _button(id: String, text: String, action: Callable, least: Vector2, font_size: int) -> Button:
	var btn := Button.new()
	btn.name = id
	btn.text = text
	btn.custom_minimum_size = least
	btn.add_theme_font_size_override("font_size", font_size)
	btn.pressed.connect(action)
	return btn


## Los últimos números, el más nuevo a la izquierda.
class _History:
	extends Control

	var numbers: Array[int] = []

	func _init() -> void:
		custom_minimum_size = Vector2(RouletteArt.BOWL.x, 14.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		for i: int in range(RoulettePanel.HISTORY):
			var r := Rect2(float(i) * 17.0 + 1.0, 0.0, 16.0, 13.0)
			if i >= numbers.size():
				draw_rect(r.grow(-0.5), Color(UiTheme.BRASS_BORDER, 0.22), false, 1.0)
				continue
			var n: int = numbers[i]
			draw_rect(r, RouletteArt.BRASS[2] if i == 0 else RouletteArt.BRASS[0])
			draw_rect(r.grow(-1.0), RouletteArt.POCKET[Roulette.color_of(n)] as Color)
			var tex: Texture2D = RouletteArt.tag(str(n))
			draw_texture(tex, (r.get_center() - tex.get_size() * 0.5).floor(), Color(1.0, 0.96, 0.86, 1.0 if i < 6 else 0.75))
