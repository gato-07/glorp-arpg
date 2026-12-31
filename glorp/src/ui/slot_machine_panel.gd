class_name SlotMachinePanel
extends PanelContainer
## Tragaperras de Bibb. SlotMachine.spin() cobra, decide, entrega y guarda antes de que nada se
## mueva: aquí solo se enseña. Parar los rodillos o cerrar a media tirada no cambia el resultado.

signal closed()

const PANEL_SIZE := Vector2(574.0, 292.0)
const SIDE: float = 306.0
## Lo que se aparta a la derecha, abajo, para que Moraga no pise botones ni frases.
const LOUNGE: int = 116
## Segundo en que para cada rodillo, de izquierda a derecha.
const STOP_AT: Array[float] = [0.7, 1.1, 1.5]
const PITCH: float = 30.0
const SPIN_SOUND_EVERY: float = 0.24
const MAX_COINS: int = 40
const GOLD := Color("#ffd94a")
const GOOD := Color("#9be8c8")
const BAD := Color("#ff94a0")

var bet: int = 0

var _result: Dictionary = {}
var _spinning: bool = false
var _time: float = 0.0
var _spin_time: float = 0.0
var _stopped: int = 0
var _sound_left: float = 0.0
var _from: Array[float] = [0.0, 0.0, 0.0]
var _travel: Array[float] = [0.0, 0.0, 0.0]
## Destello del último premio: segundos que quedan y su altura (0 = nada, 4 = premio gordo).
var _glow_left: float = 0.0
var _glow_level: int = 0
var _reels: Array[_Reel] = []

var _machine: _Machine
var _shards_label: Label
var _marquee: Label
var _display: Label
var _facts: Label
var _bet_btns: Array[Button] = []
var _spin_btn: Button
var _pay_rows: Array[Dictionary] = []
var _jackpot_odds: Label
var _speech: NpcSpeechStrip
var _prize: _Prize
var _moraga: _Moraga


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, Color(0.050, 0.046, 0.082, 0.97), 8, 6))
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.VOID_VIOLET)
	_build()
	EventBus.shards_changed.connect(_on_state_changed.unbind(1))
	EventBus.inventory_changed.connect(_on_state_changed)


func open_panel() -> void:
	_prize.visible = false
	_moraga.play("calm")
	_result = {}
	_glow_left = 0.0
	_machine.coins.clear()
	visible = true
	size = PANEL_SIZE
	position = Vector2(roundf((get_viewport_rect().size.x - PANEL_SIZE.x) * 0.5), 11.0)
	_say_display("Elige apuesta y tira", UiTheme.TESLA_CYAN)
	refresh()
	_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "slot_open"))


func close_panel() -> void:
	if not visible:
		return
	if _spinning: # ya está cobrado y entregado: solo falta decirlo
		_spinning = false
		_place_reels()
		_tell_outcome()
	_prize.visible = false
	visible = false
	_speech.hush()
	closed.emit()


func is_spinning() -> bool:
	return _spinning


func is_showing_prize() -> bool:
	return _prize.visible


func set_bet(value: int) -> void:
	var next: int = clampi(value, 0, SlotMachine.BETS.size() - 1)
	if _spinning or next == bet:
		return
	bet = next
	_glow_left = 0.0
	SoundManager.play_sfx("ui_click")
	_say_display("Elige apuesta y tira", UiTheme.TESLA_CYAN)
	refresh()


## Tira, o detiene ya los rodillos si están girando.
func pull() -> void:
	if _prize.visible:
		return
	if _spinning:
		skip()
		return
	var res: Dictionary = SlotMachine.spin(bet)
	if not bool(res["ok"]):
		_refuse(str(res["why"]))
		return
	play_result(res)


func _refuse(why: String) -> void:
	SoundManager.play_sfx("shop_deny")
	match why:
		"poor":
			_moraga.play("empty")
			_say_display("Te faltan %d Esquirlas" % (SlotMachine.price(bet, GameState.level) - GameState.shards), BAD)
			_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "slot_poor"))
		"full":
			_say_display("Deja un hueco en el inventario", BAD)
			_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "slot_full"))
		_:
			_say_display("La máquina se ha atascado", BAD)


## Anima una tirada ya resuelta por SlotMachine.
func play_result(res: Dictionary) -> void:
	_result = res
	_spinning = true
	_moraga.play("watch")
	_spin_time = 0.0
	_sound_left = 0.12
	_stopped = 0
	_glow_left = 0.0
	_machine.coins.clear()
	_machine.pull = 1.0
	var stops: Array[int] = res["stops"]
	for i: int in range(SlotMachine.REELS):
		_from[i] = _reels[i].at
		var ahead: int = posmod(stops[i] - roundi(_from[i]), SlotMachine.STOPS)
		var least: int = 14 + i * 8
		while ahead < least:
			ahead += SlotMachine.STOPS
		_travel[i] = float(roundi(_from[i]) + ahead) - _from[i]
	SoundManager.play_sfx("slot_lever", 0.04, -8.0)
	_say_display("Girando…", UiTheme.TESLA_CYAN)
	refresh()


func skip() -> void:
	if _spinning:
		_spin_time = STOP_AT[SlotMachine.REELS - 1]
		_advance(0.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_glow_left = maxf(0.0, _glow_left - delta)
	if _spinning:
		_advance(delta)
	var lit: Array[bool] = [false, false, false]
	if not _spinning and not _result.is_empty() and _glow_left > 0.0:
		lit = SlotMachine.winning(_result["symbols"] as Array[int])
	for i: int in range(SlotMachine.REELS):
		_reels[i].lit = lit[i] and fposmod(_time, 0.4) < 0.26
		_reels[i].queue_redraw()
	_moraga.tick(delta)
	_machine.tick(delta, _time, _glow_level if _glow_left > 0.0 else 0, _spinning)


func _advance(delta: float) -> void:
	_spin_time += delta
	_sound_left -= delta
	if _sound_left <= 0.0 and _spin_time < STOP_AT[1]:
		_sound_left = SPIN_SOUND_EVERY
		SoundManager.play_sfx("slot_spin", 0.03, -15.0)
	for i: int in range(SlotMachine.REELS):
		var t: float = clampf(_spin_time / STOP_AT[i], 0.0, 1.0)
		# Velocidad constante y un frenazo corto al final
		var way: float = t / 0.9 * 0.96 if t < 0.9 else 1.0 - 0.04 * pow((1.0 - t) / 0.1, 2.0)
		_reels[i].at = _from[i] + _travel[i] * way
		_reels[i].fast = t < 0.9
	var done: int = 0
	for at: float in STOP_AT:
		done += 1 if _spin_time >= at else 0
	if done > _stopped:
		_stopped = done
		SoundManager.play_sfx("slot_stop", 0.03, -9.0, 0.94 + 0.06 * float(done))
	if done == SlotMachine.REELS:
		_spinning = false
		_place_reels()
		_reveal()


func _place_reels() -> void:
	var stops: Array[int] = _result["stops"]
	for i: int in range(SlotMachine.REELS):
		_reels[i].at = float(stops[i])
		_reels[i].fast = false


func _reveal() -> void:
	var mult: int = int(_result["mult"])
	var won: int = int(_result["won"])
	var item: ItemInstance = _result["item"] as ItemInstance
	_glow_level = 4 if item != null else (0 if mult == 0 else (1 if mult <= 3 else (2 if mult <= 15 else 3)))
	_glow_left = [0.0, 1.4, 2.4, 4.0, 8.0][_glow_level]
	_moraga.react(_glow_level, mult)
	if item != null:
		SoundManager.play_sfx("slot_jackpot", 0.0, -5.0)
		_say_display("¡PREMIO GORDO!", GOLD)
		_machine.throw_coins(MAX_COINS)
		_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "slot_jackpot"))
		_prize.show_prize(item, int(SlotMachine.odds(int(_result["bet"]))["jackpot_in"]))
	elif mult == 0:
		SoundManager.play_sfx("slot_lose", 0.03, -14.0)
		_say_display("Nada", UiTheme.TEXT_MUTED)
		if randf() < 0.22:
			_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "slot_lose"))
	else:
		SoundManager.play_sfx("slot_win", 0.0, -12.0 + 1.5 * float(_glow_level), 1.0 + 0.06 * float(_glow_level - 1))
		_say_display("Recuperas la apuesta" if mult == 1 else "Ganas %d · x%d" % [won, mult], GOLD if mult > 1 else GOOD)
		_machine.throw_coins([0, 4, 16, MAX_COINS][_glow_level])
		if _glow_level >= 3 or randf() < 0.35:
			_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "slot_big" if _glow_level >= 3 else "slot_win"))
	refresh()


## Si se cierra a media tirada, el resultado se cuenta con un aviso.
func _tell_outcome() -> void:
	var item: ItemInstance = _result["item"] as ItemInstance
	if item != null:
		SoundManager.play_sfx("slot_jackpot", 0.0, -5.0)
		EventBus.toast_message.emit("¡Premio gordo! %s" % item.display_name, GameEnums.rarity_color(item.rarity))
	elif int(_result["won"]) > 0:
		EventBus.toast_message.emit("Tragaperras: ganas %d Esquirlas" % int(_result["won"]), GOLD)
	else:
		EventBus.toast_message.emit("Tragaperras: nada", UiTheme.TEXT_MUTED)


func _on_state_changed() -> void:
	if visible:
		refresh()


func _say_display(text: String, color: Color) -> void:
	_display.text = text
	_display.add_theme_color_override("font_color", color)


func refresh() -> void:
	# Mientras giran, el saldo no adelanta el premio
	var hidden_win: int = int(_result["won"]) if _spinning else 0
	_shards_label.text = "%d Esquirlas" % (GameState.shards - hidden_win)
	var cost: int = SlotMachine.price(bet, GameState.level)
	for i: int in range(_bet_btns.size()):
		var on: bool = i == bet
		_bet_btns[i].text = "%d Esq." % SlotMachine.price(i, GameState.level)
		_bet_btns[i].disabled = _spinning and not on
		UiTheme.style_button(_bet_btns[i], UiTheme.BRASS_BRIGHT if on else UiTheme.BRASS_BORDER, on, 4, 2)
	_spin_btn.text = "Parar" if _spinning else "Tirar · %d Esquirlas" % cost
	var o: Dictionary = SlotMachine.odds(bet)
	for row: Dictionary in _pay_rows:
		(row["amount"] as Label).text = str(cost * int(row["mult"]))
		(row["odds"] as Label).text = "x%d · 1 de %s" % [int(row["mult"]), _one_in(float(o["total"]) / float((o["ways"] as Dictionary)[int(row["mult"])]))]
	_jackpot_odds.text = "Un legendario de tu nivel (%d). Sale 1 de cada %d tiradas" % [GameState.level, int(o["jackpot_in"])]
	_marquee.text = "PREMIO GORDO: 1 DE %d" % int(o["jackpot_in"])
	_facts.text = "Premio en %d de cada 100 tiradas. De cada 100 Esquirlas apostadas vuelven %d." % [roundi(float(o["hit_rate"]) * 100.0), roundi(float(o["return"]) * 100.0)]
	for r: _Reel in _reels:
		r.strip = SlotMachine.strip(bet)


static func _one_in(n: float) -> String:
	return str(roundi(n)) if n >= 20.0 else String.num(n, 1).trim_suffix(".0").replace(".", ",")


func _input(event: InputEvent) -> void:
	if not visible or ChatBox.is_busy():
		return
	if _prize.visible and event.is_action_pressed("pause"):
		_prize.visible = false
		get_viewport().set_input_as_handled()
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed:
		return
	var used: bool = true
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			if not key.echo and not _prize.visible:
				set_bet(key.keycode - KEY_1)
		KEY_LEFT, KEY_A, KEY_RIGHT, KEY_D:
			if not key.echo and not _prize.visible:
				set_bet(bet + (-1 if key.keycode in [KEY_LEFT, KEY_A] else 1))
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E:
			# Dejar la tecla apretada no encadena tiradas
			if not key.echo:
				if _prize.visible:
					_prize.dismiss()
				else:
					pull()
		_:
			used = false
	if used:
		get_viewport().set_input_as_handled()


# --- Montaje ---------------------------------------------------------------------------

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
	header.add_child(UiTheme.make_title("Tragaperras de Bibb"))
	_shards_label = _label("", 10, GOOD)
	_shards_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_shards_label)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)
	root.add_child(UiTheme.make_divider())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	_build_machine(body)
	_build_side(body)

	_speech = NpcSpeechStrip.new(NpcDialogue.MERCHANT)
	root.add_child(_beside_moraga(_speech))

	_moraga = _Moraga.new()
	add_child(_moraga)

	_prize = _Prize.new()
	_prize.visible = false
	add_child(_prize)


## Deja libre a la derecha el sitio de Moraga.
static func _beside_moraga(what: Control) -> MarginContainer:
	var box := MarginContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("margin_right", LOUNGE)
	box.add_child(what)
	return box


func _build_machine(body: HBoxContainer) -> void:
	_machine = _Machine.new()
	_machine.pulled.connect(pull)
	body.add_child(_machine)
	for i: int in range(SlotMachine.REELS):
		var reel := _Reel.new()
		reel.position = Vector2(SlotMachineArt.WINDOWS[i])
		reel.size = Vector2(SlotMachineArt.WINDOW)
		reel.strip = SlotMachine.strip(0)
		reel.at = float([7, 23, 41][i])
		_machine.add_child(reel)
		_reels.append(reel)
	_marquee = _screen_label(SlotMachineArt.MARQUEE, 9, GOLD)
	_display = _screen_label(SlotMachineArt.DISPLAY, 10, UiTheme.TESLA_CYAN)


func _screen_label(r: Rect2i, font_size: int, color: Color) -> Label:
	var lbl: Label = _label("", font_size, color)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.clip_text = true
	_machine.add_child(lbl)
	lbl.position = Vector2(r.position)
	lbl.size = Vector2(r.size)
	return lbl


func _build_side(body: HBoxContainer) -> void:
	var side := VBoxContainer.new()
	side.custom_minimum_size = Vector2(SIDE, 0.0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side.add_theme_constant_override("separation", 3)
	body.add_child(side)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	side.add_child(top)
	top.add_child(_icons(SlotMachine.Sym.BAG, 3))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -2)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(words)
	words.add_child(_label("Premio gordo", 10, GOLD))
	_jackpot_odds = _label("", 8, UiTheme.TEXT_PARCHMENT)
	_jackpot_odds.clip_text = true
	words.add_child(_jackpot_odds)
	side.add_child(UiTheme.make_divider(Color(0.62, 0.50, 0.28, 0.32)))

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 1)
	side.add_child(grid)
	# De mayor a menor, y las parejas al final
	var syms: Array = SlotMachine.TRIPLES.keys()
	syms.reverse()
	for sym: int in syms:
		_add_pay_row(grid, sym, 3, int(SlotMachine.TRIPLES[sym]))
	grid.move_child(_add_pay_row(grid, SlotMachine.Sym.SCREW, 2, int(SlotMachine.PAIRS[SlotMachine.Sym.SCREW])), 5)
	_add_pay_row(grid, SlotMachine.Sym.FLASK, 2, int(SlotMachine.PAIRS[SlotMachine.Sym.FLASK]))

	var low := VBoxContainer.new()
	low.add_theme_constant_override("separation", 3)
	var low_box: MarginContainer = _beside_moraga(low)
	low_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	side.add_child(low_box)
	_facts = _label("", 8, UiTheme.TEXT_MUTED)
	_facts.add_theme_constant_override("line_spacing", 0)
	_facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_facts.custom_minimum_size = Vector2(SIDE - LOUNGE, 0.0)
	low.add_child(_facts)

	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	low.add_child(gap)

	var bets := HBoxContainer.new()
	bets.add_theme_constant_override("separation", 4)
	low.add_child(bets)
	var tag: Label = _label("Apuesta", 9, UiTheme.TEXT_PARCHMENT)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bets.add_child(tag)
	for i: int in range(SlotMachine.BETS.size()):
		var btn := Button.new()
		btn.name = "Bet%d" % i
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 19.0)
		btn.add_theme_font_size_override("font_size", 9)
		btn.pressed.connect(set_bet.bind(i))
		bets.add_child(btn)
		_bet_btns.append(btn)
	_spin_btn = Button.new()
	_spin_btn.name = "SpinButton"
	_spin_btn.custom_minimum_size = Vector2(0.0, 23.0)
	_spin_btn.add_theme_font_size_override("font_size", 11)
	UiTheme.style_button(_spin_btn, UiTheme.VOID_VIOLET, true, 6, 2)
	_spin_btn.pressed.connect(pull)
	low.add_child(_spin_btn)


func _icons(sym: int, count: int) -> Control:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", -4)
	box.custom_minimum_size = Vector2(64.0, 24.0)
	for i: int in range(count):
		var tex := TextureRect.new()
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tex.texture = SlotMachineArt.symbol(SlotMachine.ART[sym])
		tex.stretch_mode = TextureRect.STRETCH_KEEP
		box.add_child(tex)
	return box


func _add_pay_row(grid: GridContainer, sym: int, count: int, mult: int) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 5)
	row.add_child(_icons(sym, count))
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -3)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	var amount: Label = _label("", 10, UiTheme.AETHER_GOLD)
	words.add_child(amount)
	var chance: Label = _label("", 7, UiTheme.TEXT_MUTED)
	words.add_child(chance)
	grid.add_child(row)
	_pay_rows.append({"mult": mult, "amount": amount, "odds": chance})
	return row


# --- Piezas dibujadas --------------------------------------------------------------------

## Una ventana: tres símbolos de la tira de verdad, el central es el que cuenta.
class _Reel:
	extends Control

	var strip: PackedInt32Array = []
	## Parada centrada; crece mientras gira y los símbolos bajan.
	var at: float = 0.0
	var fast: bool = false
	var lit: bool = false

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		if strip.is_empty():
			return
		draw_rect(Rect2(Vector2.ZERO, size), SlotMachineArt.CREAM)
		var mid := Vector2(size.x * 0.5, size.y * 0.5)
		draw_rect(Rect2(0.0, mid.y - 15.0, size.x, 30.0), Color("#ffe48a") if lit else Color("#fbf2d8"))
		var base: int = floori(at)
		for k: int in range(-1, 4):
			var y: float = mid.y - (float(base + k - 1) - at) * PITCH
			var tex: Texture2D = SlotMachineArt.symbol(SlotMachine.ART[strip[posmod(base + k - 1, strip.size())]])
			var spot := Vector2(roundf(mid.x - 12.0), roundf(y - 12.0))
			if fast: # estela del giro
				draw_texture(tex, spot - Vector2(0.0, 9.0), Color(1.0, 1.0, 1.0, 0.25))
			draw_texture(tex, spot, Color(1.0, 1.0, 1.0, 0.75 if fast else 1.0))
		# El tambor se curva: sombra arriba y abajo
		for i: int in range(6):
			var shade := Color(0.10, 0.06, 0.16, 0.50 - 0.08 * float(i))
			draw_rect(Rect2(0.0, float(i) * 4.0, size.x, 4.0), shade)
			draw_rect(Rect2(0.0, size.y - float(i + 1) * 4.0, size.x, 4.0), shade)
		var line := Color("#c23a4a") if not lit else Color("#ffb020")
		draw_rect(Rect2(0.0, mid.y - 16.0, size.x, 1.0), line)
		draw_rect(Rect2(0.0, mid.y + 15.0, size.x, 1.0), line)


## El mueble: frontal, bombillas, palanca y las Esquirlas que caen a la bandeja.
class _Machine:
	extends Control

	signal pulled()

	const TRAY_Y: float = 166.0

	var pull: float = 0.0
	var coins: Array[Dictionary] = []
	var _time: float = 0.0
	var _glow: int = 0
	var _spinning: bool = false
	var _top: Control

	func _init() -> void:
		custom_minimum_size = Vector2(SlotMachineArt.FRONT)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _ready() -> void:
		_top = Control.new() # por encima de rodillos y rótulos
		_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_top.z_index = 1
		_top.draw.connect(_draw_coins)
		add_child(_top)

	func _gui_input(event: InputEvent) -> void:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pulled.emit()

	func throw_coins(count: int) -> void:
		var n: int = mini(count, SlotMachinePanel.MAX_COINS)
		if LightField.quality() == 0:
			n /= 2
		for i: int in range(n):
			coins.append({
				"p": Vector2(randf_range(80.0, 138.0), 156.0), "v": Vector2(randf_range(-46.0, 46.0), randf_range(-80.0, -30.0)),
				"wait": float(i) * 0.03, "floor": randf_range(163.0, TRAY_Y + 1.0),
			})

	func tick(delta: float, time: float, glow: int, spinning: bool) -> void:
		_time = time
		_glow = glow
		_spinning = spinning
		pull = maxf(0.0, pull - delta * 2.6)
		for c: Dictionary in coins:
			c["wait"] = float(c["wait"]) - delta
			if float(c["wait"]) > 0.0:
				continue
			var v: Vector2 = c["v"]
			v.y += 420.0 * delta
			var p: Vector2 = (c["p"] as Vector2) + v * delta
			p.x = clampf(p.x, 62.0, 156.0)
			if p.y >= float(c["floor"]) and v.y > 0.0:
				p.y = float(c["floor"])
				v = Vector2(v.x * 0.4, -v.y * 0.35) if v.y > 60.0 else Vector2.ZERO
			c["p"] = p
			c["v"] = v
		queue_redraw()
		_top.queue_redraw()

	func _draw() -> void:
		draw_texture(SlotMachineArt.front(), Vector2.ZERO)
		# Bombillas del marco: corren despacio en reposo, deprisa al girar y todas a la vez con premio
		var step: int = int(_time * (14.0 if _spinning else 4.0))
		var x0: float = 17.0
		for i: int in range(24):
			var spot := Vector2(x0 + float(i % 12) * 16.5, 33.0 if i < 12 else 125.0).round()
			var on: bool = int(_time * 8.0) % 2 == 0 if _glow > 0 else (i + step) % 3 == 0
			draw_rect(Rect2(spot, Vector2(3.0, 2.0)), SlotMachineArt.BULBS[0 if on else 1])
		# Palanca: baja al tirar y vuelve con el muelle
		var bend: float = sin(clampf(pull, 0.0, 1.0) * PI)
		var pivot := Vector2(SlotMachineArt.LEVER)
		var tip := pivot + Vector2(4.0, lerpf(-48.0, 34.0, bend)).round()
		var arm := Rect2(pivot.x + 1.0, minf(tip.y, pivot.y), 4.0, absf(tip.y - pivot.y) + (3.0 if tip.y < pivot.y else 0.0))
		draw_rect(arm.grow(1.0), SlotMachineArt.INK)
		draw_rect(arm, Color("#8d99aa"))
		draw_rect(Rect2(arm.position, Vector2(1.0, arm.size.y)), Color("#dfe9ee"))
		for ring: Array in [[8.0, SlotMachineArt.INK], [7.0, SlotMachineArt.RED[0]], [6.0, SlotMachineArt.RED[1]]]:
			_ball(tip + Vector2(-1.0, 0.0), int(ring[0]), ring[1] as Color)
		draw_rect(Rect2(tip + Vector2(-5.0, -4.0), Vector2(3.0, 2.0)), SlotMachineArt.RED[2])

	# Círculo a escalones, sin suavizar
	func _ball(at: Vector2, r: int, c: Color) -> void:
		for y: int in range(-r, r):
			var half: float = floorf(sqrt(maxf(0.0, float(r * r) - (float(y) + 0.5) * (float(y) + 0.5))))
			draw_rect(Rect2(at.x - half, at.y + float(y), half * 2.0, 1.0), c)

	func _draw_coins() -> void:
		for c: Dictionary in coins:
			if float(c["wait"]) > 0.0:
				continue
			var p: Vector2 = (c["p"] as Vector2).round()
			_top.draw_rect(Rect2(p + Vector2(-2.0, -3.0), Vector2(5.0, 5.0)), Color("#0f3a36"))
			_top.draw_rect(Rect2(p + Vector2(-1.0, -2.0), Vector2(3.0, 3.0)), Color("#5fe0c4"))
			_top.draw_rect(Rect2(p + Vector2(-1.0, -2.0), Vector2(1.0, 1.0)), Color("#d8fff4"))


## Moraga, de adorno en la esquina: mira los rodillos, reacciona a la tirada y, si nadie juega, se
## entretiene solo.
class _Moraga:
	extends Control

	const PASTIMES: Array[String] = ["sip", "yawn", "wash"]
	const CHEER_TIME: float = 4.0

	var anim: String = "calm"
	var _time: float = 0.0
	var _rest: float = 4.0
	var _last: String = ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	## Dónde se dibuja, dentro de este control (que ocupa todo el panel).
	func spot() -> Rect2:
		var art := Vector2(MoragaLoungeArt.SIZE)
		return Rect2((size - art).floor(), art)

	func play(id: String) -> void:
		anim = id
		_time = 0.0
		_rest = randf_range(5.0, 9.0)
		queue_redraw()

	## glow: 0 nada, 1 poco, 2 bien, 3 grande, 4 premio gordo. Recuperar la apuesta no le impresiona.
	func react(glow: int, mult: int) -> void:
		if glow >= 3:
			play("cheer")
		elif mult > 1:
			play("toast")
		else:
			play("shake" if glow == 0 else "calm")

	func tick(delta: float) -> void:
		_time += delta
		var info: Dictionary = MoragaLoungeArt.ANIMS[anim]
		var over: bool = _time >= CHEER_TIME if anim == "cheer" else (not bool(info["loop"]) and _time * float(info["fps"]) >= float(info["frames"]))
		if over:
			play("calm")
		elif anim == "calm":
			_rest -= delta
			if _rest <= 0.0:
				var next: Array = PASTIMES.filter(func(id: String) -> bool: return id != _last)
				_last = str(next.pick_random())
				play(_last)
		queue_redraw()

	func _draw() -> void:
		draw_texture(MoragaLoungeArt.frame(anim, int(_time * float(MoragaLoungeArt.ANIMS[anim]["fps"]))), spot().position)


## Celebración del premio gordo: rayos, confeti y la ficha del objeto.
class _Prize:
	extends ColorRect

	const CONFETTI: int = 48
	const COLORS: Array[Color] = [Color("#ffd94a"), Color("#9a66da"), Color("#5fe0c4"), Color("#ecdfc0"), Color("#ff8a8a")]

	var _card: ItemCard
	var _icon: TextureRect
	var _odds: Label
	var _time: float = 0.0
	var _bits: Array[Vector3] = [] # x, y inicial y velocidad

	func _init() -> void:
		color = Color(0.03, 0.02, 0.06, 0.94)
		mouse_filter = Control.MOUSE_FILTER_STOP
		clip_contents = true
		z_index = 3
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _ready() -> void:
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(center)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 26)
		center.add_child(row)

		var left := VBoxContainer.new()
		left.mouse_filter = Control.MOUSE_FILTER_IGNORE
		left.alignment = BoxContainer.ALIGNMENT_CENTER
		left.custom_minimum_size = Vector2(210.0, 0.0)
		left.add_theme_constant_override("separation", 6)
		row.add_child(left)
		var title: Label = SlotMachinePanel._label("¡PREMIO GORDO!", 20, SlotMachinePanel.GOLD)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.add_theme_color_override("font_outline_color", Color("#2f1a52"))
		title.add_theme_constant_override("outline_size", 6)
		left.add_child(title)
		_icon = TextureRect.new()
		_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_icon.custom_minimum_size = Vector2(72.0, 72.0)
		_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		left.add_child(_icon)
		_odds = SlotMachinePanel._label("", 9, UiTheme.TEXT_PARCHMENT)
		_odds.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_odds.add_theme_color_override("font_outline_color", Color("#14121d"))
		_odds.add_theme_constant_override("outline_size", 4)
		left.add_child(_odds)
		var btn := Button.new()
		btn.name = "PrizeButton"
		btn.text = "Llevármelo"
		btn.custom_minimum_size = Vector2(110.0, 23.0)
		btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", 11)
		UiTheme.style_button(btn, UiTheme.BRASS_BRIGHT, true, 6, 2)
		btn.pressed.connect(dismiss)
		left.add_child(btn)

		var frame := PanelContainer.new()
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		frame.add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(GameEnums.rarity_color(GameEnums.ItemRarity.UNIQUE), Color(0.05, 0.045, 0.08, 1.0), 9, 7))
		row.add_child(frame)
		_card = ItemCard.new()
		_card.width = 196.0
		frame.add_child(_card)

	func show_prize(item: ItemInstance, one_in: int) -> void:
		_time = 0.0
		_bits.clear()
		for i: int in range(CONFETTI / 2 if LightField.quality() == 0 else CONFETTI):
			_bits.append(Vector3(randf(), randf_range(-1.0, 0.0), randf_range(0.28, 0.6)))
		_icon.texture = PixelArtFactory.get_instance_icon(item)
		_odds.text = "1 de cada %d tiradas. Era esta.\nYa está en tu inventario." % one_in
		_card.show_item(item)
		visible = true

	func dismiss() -> void:
		SoundManager.play_sfx("equip")
		visible = false

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_time += delta
			queue_redraw()

	func _draw() -> void:
		var hub := Vector2(130.0, size.y * 0.5 - 4.0)
		for i: int in range(12):
			var a: float = TAU * float(i) / 12.0 + _time * 0.25
			var reach: float = 640.0 * minf(1.0, _time * 3.0)
			draw_colored_polygon(PackedVector2Array([hub, hub + Vector2.from_angle(a) * reach, hub + Vector2.from_angle(a + 0.20) * reach]) if reach > 1.0 else PackedVector2Array([hub, hub + Vector2(1, 0), hub + Vector2(0, 1)]), Color(1.0, 0.82, 0.32, 0.13))
		for i: int in range(_bits.size()):
			var b: Vector3 = _bits[i]
			var y: float = fposmod(b.y + _time * b.z, 1.15) - 0.05 if _time * b.z > -b.y else -1.0
			var at := Vector2(b.x * size.x + sin(_time * 3.0 + float(i)) * 6.0, y * size.y).round()
			var flat: bool = int(_time * 6.0 + float(i)) % 2 == 0
			draw_rect(Rect2(at, Vector2(4.0, 2.0) if flat else Vector2(2.0, 4.0)), COLORS[i % COLORS.size()])
