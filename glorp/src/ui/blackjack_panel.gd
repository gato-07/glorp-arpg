class_name BlackjackPanel
extends PanelContainer
## Mesa de blackjack con Bibb de repartidor. Blackjack cobra, decide, paga y guarda antes de volver:
## aquí solo se enseña, carta a carta. Cerrar a media mano = plantarse; cerrar a media animación no
## cambia nada. Apagar el juego a media mano pierde lo apostado, que ya estaba cobrado.

signal closed()

const PANEL_SIZE := Vector2(574.0, 292.0)
const SOUNDS: Array[String] = ["bj_card", "bj_flip", "bj_chip", "bj_win", "bj_lose"]
const GOLD := Color("#ffd94a")
const GOOD := Color("#9be8c8")
const BAD := Color("#ff94a0")
const FAST: float = 6.0
## Segundos que ocupa cada suceso antes de pasar al siguiente.
const PACE: Dictionary = {"card": 0.34, "peek": 0.45, "bet": 0.18, "split": 0.34, "reveal": 0.44, "result": 0.0}
const TRAVEL: float = 0.18
const FLIP: float = 0.16
const MIDDLE: float = 277.0
const DEALER_Y: float = 86.0
const PLAYER_Y: float = 152.0
const CIRCLE := Vector2(277.0, 178.0)
const SHOE_AT := Vector2(392.0, 83.0)
const MAX_SPARKS: int = 36
const RULES: String = "Gana quien más se acerque a 21 sin pasarse. Las figuras valen 10; el as, 1 u 11.
Bibb se planta en 17 o más. Si empatáis, recuperas lo apostado.
Blackjack (as y diez de salida) paga 3 a 2, redondeado hacia abajo.
Doblar: con dos cartas, otra apuesta igual y una sola carta más.
Separar: dos cartas del mismo valor pasan a ser dos manos, una sola vez. A los ases les toca una carta a cada uno, y un 21 ahí no es blackjack.
Con 21 te plantas solo. No hay seguro. Seis barajas, mezcladas enteras en cada mano.
Si te vas a media mano, te plantas. Si apagas el juego, pierdes lo apostado.
Clic derecho en una ficha: quitar una de esas."


class CardView:
	extends RefCounted
	var id: int = 0
	var hand: int = 0
	var up: bool = true
	var from := Vector2.ZERO
	var pos := Vector2.ZERO
	var travel: float = 0.0
	## Espera mientras la mano de Bibb saca la carta del zapato antes de soltarla.
	var delay: float = 0.0
	## Espera breve antes de girar la tapada hasta que la mano de Bibb la agarra.
	var flip_delay: float = 0.0
	## Ángulo inicial al soltar la carta desde los dedos de Bibb (se endereza en vuelo).
	var start_angle: float = 0.0
	## 0 = dorso, 1 = cara.
	var flip: float = 0.0

	func landed() -> bool:
		return travel >= 1.0


class BetView:
	extends RefCounted
	var chips: Array[int] = []
	var amount: int = 0
	var pos := Vector2.ZERO
	## Se lo lleva Bibb: baja a 0.
	var fade: float = 1.0
	var taken: bool = false
	var prize: Array[int] = []
	var prize_pos := Vector2.ZERO


var game: Blackjack = Blackjack.new()
## Fichas puestas para la próxima mano: índices de Casino.CHIPS.
var chips: Array[int] = []

var _cards: Array[CardView] = []
var _bets: Array[BetView] = []
var _hand_count: int = 1
var _wait: float = 0.0
var _fast: bool = false
## Hay una mano pagada que aún no se ha enseñado: el saldo no la adelanta.
var _unshown: bool = false
var _shown_result: bool = false
var _time: float = 0.0
var _drop: float = 0.0
var _pad: bool = false
var _quitting: bool = false
var _message: String = ""
var _message_color: Color = GOLD
var _peeking: bool = false
var _sparks: Array[Dictionary] = []
var _voice: NpcVoice = NpcVoice.new()
var _speech_left: float = 0.0

var _shards_label: Label
var _felt: _Felt
var _bibb: _Bibb
var _bubble: PanelContainer
var _speech: Label
var _rules: ColorRect
var _rules_btn: Button
var _close_btn: Button
var _bet_row: HBoxContainer
var _play_row: HBoxContainer
var _chip_btns: Array[Button] = []
var _clear_btn: Button
var _deal_btn: Button
var _hit_btn: Button
var _stand_btn: Button
var _double_btn: Button
var _split_btn: Button


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 8, 6))
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.VOID_VIOLET)
	_build()
	EventBus.shards_changed.connect(_on_shards_changed.unbind(1))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: # se levanta de la mesa sin acabar: pierde
		_quitting = true
		game.abandon()


func _exit_tree() -> void:
	if not _quitting:
		game.finish_now()
	BibbDealerArt.settle()


func open_panel() -> void:
	SoundManager.warm(SOUNDS)
	BibbDealerArt.warm()
	_clear_table()
	_rules.visible = false
	_pad = false
	visible = true
	size = PANEL_SIZE
	position = Vector2(roundf((get_viewport_rect().size.x - PANEL_SIZE.x) * 0.5), 11.0)
	_trim_chips()
	_say_rule()
	_bibb.play("calm")
	refresh()
	_say("bj_open")


func close_panel() -> void:
	if not visible:
		return
	var stood: bool = game.finish_now()
	if stood or _unshown:
		_tell_outcome(stood)
	_clear_table()
	_rules.visible = false
	_voice.finish()
	_bubble.visible = false
	visible = false
	closed.emit()


## Se están moviendo cartas: lo que se pulse solo acelera.
func is_busy() -> bool:
	return _wait > 0.0 or not game.events.is_empty()


func bet_total() -> int:
	var sum: int = 0
	for c: int in chips:
		sum += Casino.chip(c)
	return sum


# --- Apuesta -----------------------------------------------------------------------------

func add_chip(index: int) -> void:
	if game.can_act() or is_busy() or index < 0 or index >= Casino.CHIPS.size():
		return
	var next: int = bet_total() + Casino.chip(index)
	if next > Casino.table_max():
		_refuse("La mesa admite hasta %d por mano" % Casino.table_max(), "")
		return
	if next > GameState.shards:
		_refuse("Te faltan %d Esquirlas" % (next - GameState.shards), "bj_poor")
		return
	_leave_result()
	chips.append(index)
	_drop = 1.0
	SoundManager.play_sfx("bj_chip", 0.08, -9.0)
	refresh()


func remove_chip(index: int) -> void:
	if game.can_act() or is_busy():
		return
	var at: int = chips.rfind(index)
	if at >= 0:
		_leave_result()
		chips.remove_at(at)
		SoundManager.play_sfx("bj_chip", 0.08, -12.0, 0.85)
		refresh()


func clear_bet() -> void:
	if game.can_act() or is_busy() or chips.is_empty():
		return
	_leave_result()
	chips.clear()
	SoundManager.play_sfx("bj_chip", 0.08, -10.0, 0.8)
	refresh()


## Al subir de nivel las fichas valen más: que lo puesto siga cabiendo.
func _trim_chips() -> void:
	while not chips.is_empty() and bet_total() > Casino.table_max():
		chips.pop_back()


## Tocar las fichas recoge la mano anterior.
func _leave_result() -> void:
	if _shown_result:
		_clear_table()
	_say_rule()


func _refuse(text: String, moment: String) -> void:
	SoundManager.play_sfx("shop_deny")
	_message = text
	_message_color = BAD
	if moment != "":
		_say(moment)


# --- Jugadas -----------------------------------------------------------------------------

func deal() -> void:
	if game.can_act() or is_busy():
		return
	_trim_chips()
	var bet: int = bet_total()
	var why: String = game.deal(bet)
	match why:
		"":
			pass
		"none":
			_refuse("Pon alguna ficha antes de repartir", "")
			return
		"poor":
			_refuse("Te faltan %d Esquirlas" % (bet - GameState.shards), "bj_poor")
			return
		_:
			_refuse("La mesa admite hasta %d por mano" % Casino.table_max(), "")
			return
	var events: Array[Dictionary] = game.events.duplicate()
	_clear_table()
	game.events = events
	var view := BetView.new()
	view.chips = chips.duplicate()
	view.amount = bet
	view.pos = CIRCLE + Vector2(-11.0, 6.0)
	_bets = [view]
	_message = ""
	SoundManager.play_sfx("bj_chip", 0.05, -10.0, 0.9)
	_start()


func hit() -> void:
	if not is_busy() and game.hit():
		_start()


func stand() -> void:
	if not is_busy() and game.stand():
		SoundManager.play_sfx("ui_click")
		_start()


func double_down() -> void:
	if is_busy():
		return
	var why: String = game.why_not_double()
	if why == "poor":
		_refuse("Para doblar te faltan %d Esquirlas" % (game.current().bet - GameState.shards), "bj_poor")
	elif why == "" and game.double_down():
		_say("bj_double")
		_start()


func split() -> void:
	if is_busy():
		return
	var why: String = game.why_not_split()
	if why == "poor":
		_refuse("Para separar te faltan %d Esquirlas" % (game.current().bet - GameState.shards), "bj_poor")
	elif why == "" and game.split():
		_say("bj_split")
		_start()


func _start() -> void:
	_fast = false
	_unshown = game.phase == Blackjack.Phase.DONE
	if _message_color == BAD:
		_message = ""
	_next_event()
	refresh()


# --- Animación ---------------------------------------------------------------------------

func hurry() -> void:
	if is_busy():
		_fast = true


## Lo enseña todo de golpe (pruebas y prisas).
func skip() -> void:
	while is_busy():
		_advance(0.1)
	_advance(0.0)


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_drop = maxf(0.0, _drop - delta * 6.0)
	var voiced: bool = _voice.talking
	_voice.tick(delta)
	if not _voice.talking:
		_speech_left -= delta
		if voiced:
			_speech_left = 4.5
		if _speech_left <= 0.0:
			_bubble.visible = false
	_advance(delta * (FAST if _fast else 1.0))
	for s: Dictionary in _sparks:
		s["life"] = float(s["life"]) - delta
		s["v"] = (s["v"] as Vector2) + Vector2(0.0, 190.0 * delta)
		s["p"] = (s["p"] as Vector2) + (s["v"] as Vector2) * delta
	_sparks = _sparks.filter(func(s: Dictionary) -> bool: return float(s["life"]) > 0.0)
	_bibb.base = "talk" if _voice.talking else ("watch" if game.can_act() else "calm")
	_bibb.tick(delta * (2.0 if _fast else 1.0))
	_felt.queue_redraw()


func _advance(delta: float) -> void:
	_move(delta)
	if _wait > 0.0:
		_wait -= delta
	if _wait <= 0.0 and not game.events.is_empty():
		_next_event()
	elif _wait <= 0.0 and _wait > -1.0:
		_wait = -1.0 # ha terminado: toca decidir
		_fast = false
		_end_peek()
		refresh()


func _end_peek() -> void:
	if _peeking:
		_peeking = false
		_message = ""


func _move(delta: float) -> void:
	for c: CardView in _cards:
		var dt: float = delta
		if c.delay > 0.0:
			var hold: float = minf(dt, c.delay)
			c.delay -= hold
			dt -= hold
			if c.delay > 0.0:
				continue
		var goal: Vector2 = card_spot(c)
		if not c.landed():
			c.travel = minf(1.0, c.travel + dt / TRAVEL)
			c.pos = c.from.lerp(goal, 1.0 - pow(1.0 - c.travel, 2.0))
		else:
			c.pos = goal if c.pos.distance_to(goal) < 0.6 else c.pos.lerp(goal, 1.0 - exp(-16.0 * dt))
		if c.up and c.travel > 0.48:
			if c.flip_delay > 0.0:
				var fhold: float = minf(dt, c.flip_delay)
				c.flip_delay -= fhold
				dt -= fhold
			if c.flip_delay <= 0.0:
				c.flip = minf(1.0, c.flip + dt / FLIP)
	for i: int in range(_bets.size()):
		var b: BetView = _bets[i]
		var to: Vector2 = Vector2(MIDDLE, 66.0) if b.taken else bet_spot(i)
		b.pos = b.pos.lerp(to, 1.0 - exp(-9.0 * delta))
		if b.taken:
			b.fade = maxf(0.0, b.fade - delta * 1.8)
		b.prize_pos = b.prize_pos.lerp(prize_spot(i), 1.0 - exp(-9.0 * delta))


func _next_event() -> void:
	if game.events.is_empty():
		return
	_end_peek()
	var e: Dictionary = game.events.pop_front()
	_wait = float(PACE[e["t"]])
	match str(e["t"]):
		"card":
			var c := CardView.new()
			c.id = int(e["card"])
			c.hand = int(e["hand"])
			c.up = bool(e["up"])
			# Sale justo desde la punta de los dedos de Bibb cuando la suelta
			c.from = _bibb.position + BibbDealerArt.DEAL_RELEASE - Vector2(float(CardArt.SIZE.x) * 0.5, float(CardArt.SIZE.y) * 0.48)
			c.pos = c.from
			c.delay = BibbDealerArt.DEAL_RELEASE_DELAY
			c.start_angle = BibbDealerArt.DEAL_RELEASE_ANGLE
			_cards.append(c)
			_bibb.play("deal")
			SoundManager.play_sfx("bj_card", 0.08, -8.0)
		"peek":
			_bibb.play("flip")
			_peeking = true
			_message = "Bibb mira su carta tapada"
			_message_color = UiTheme.TEXT_PARCHMENT
		"bet":
			var b: BetView = _bets[int(e["hand"])]
			b.chips.append_array(b.chips.duplicate())
			b.amount *= 2
			SoundManager.play_sfx("bj_chip", 0.05, -8.0)
		"split":
			_hand_count = 2
			var moved: CardView = cards_of(0)[1]
			moved.hand = 1
			var twin := BetView.new()
			twin.chips = _bets[0].chips.duplicate()
			twin.amount = _bets[0].amount
			twin.pos = _bets[0].pos
			_bets.append(twin)
			SoundManager.play_sfx("bj_chip", 0.05, -8.0)
		"reveal":
			for c: CardView in cards_of(Blackjack.DEALER):
				if not c.up:
					c.up = true
					c.flip_delay = BibbDealerArt.FLIP_SYNC_DELAY
			_bibb.play("flip")
			SoundManager.play_sfx("bj_flip", 0.05, -6.0)
		"result":
			_reveal_result()


func _reveal_result() -> void:
	_unshown = false
	_shown_result = true
	var net: int = game.paid - game.total_bet()
	var naturals: bool = false
	var busts: bool = true
	for i: int in range(game.hands.size()):
		var h: Blackjack.Hand = game.hands[i]
		naturals = naturals or h.result == Blackjack.Result.BLACKJACK
		busts = busts and h.result == Blackjack.Result.BUST
		var b: BetView = _bets[i]
		b.taken = h.paid == 0
		if h.paid > h.bet:
			b.prize = chips_for(h.paid - h.bet)
			b.prize_pos = Vector2(MIDDLE, 70.0)
	var pushed: bool = net == 0
	_message = outcome_text()
	_message_color = GOLD if net > 0 else (UiTheme.TEXT_PARCHMENT if pushed else BAD)
	var moment: String = "bj_push"
	if naturals:
		moment = "bj_blackjack"
		_bibb.play("shock")
		_burst()
	elif net > 0:
		moment = "bj_dealer_bust" if Blackjack.total(game.dealer) > 21 else "bj_win"
		_bibb.play("pays")
	elif pushed:
		_bibb.play("shrug")
	else:
		moment = "bj_bust" if busts else ("bj_bank_natural" if Blackjack.is_natural(game.dealer) else "bj_lose")
		_bibb.play("gloat")
	if net > 0:
		SoundManager.play_sfx("bj_win", 0.0, -5.0 if naturals else -8.0, 1.12 if naturals else 1.0)
	else:
		SoundManager.play_sfx("bj_chip" if pushed else "bj_lose", 0.03, -9.0)
	if naturals or randf() < 0.55:
		_say(moment)
	refresh()


## Resultado en una línea, con lo ganado limpio.
func outcome_text() -> String:
	var net: int = game.paid - game.total_bet()
	var first: Blackjack.Hand = game.hands[0]
	if game.hands.size() == 1:
		match first.result:
			Blackjack.Result.BLACKJACK:
				return "¡Blackjack! Ganas %d" % net
			Blackjack.Result.PUSH:
				return "Empate · recuperas %d" % first.bet
			Blackjack.Result.BUST:
				return "Te pasas · pierdes %d" % -net
			Blackjack.Result.LOSE:
				return ("Blackjack de Bibb · pierdes %d" if Blackjack.is_natural(game.dealer) else "Pierdes %d") % -net
		return ("Bibb se pasa · ganas %d" if Blackjack.total(game.dealer) > 21 else "Ganas %d") % net
	if net == 0:
		return "Entre las dos, ni ganas ni pierdes"
	return ("Entre las dos ganas %d" if net > 0 else "Entre las dos pierdes %d") % absi(net)


func _tell_outcome(stood: bool) -> void:
	var net: int = game.paid - game.total_bet()
	SoundManager.play_sfx("bj_win" if net > 0 else "bj_lose", 0.0, -9.0)
	EventBus.toast_message.emit("%s%s" % ["Te plantas. " if stood else "Blackjack: ", outcome_text()], GOLD if net > 0 else UiTheme.TEXT_MUTED)


## Fichas para enseñar una cantidad: las que quepan, de mayor a menor.
static func chips_for(amount: int) -> Array[int]:
	var out: Array[int] = []
	var left: int = amount
	for i: int in range(Casino.CHIPS.size() - 1, -1, -1):
		while left >= Casino.chip(i) and out.size() < 30:
			out.append(i)
			left -= Casino.chip(i)
	if out.is_empty():
		out.append(0)
	return out


func _clear_table() -> void:
	_cards.clear()
	_bets.clear()
	_sparks.clear()
	game.events.clear()
	_hand_count = 1
	_wait = -1.0
	_fast = false
	_unshown = false
	_shown_result = false
	_end_peek()


func _burst() -> void:
	for i: int in range(MAX_SPARKS / 3 if LightField.quality() == 0 else MAX_SPARKS):
		_sparks.append({
			"p": Vector2(MIDDLE + randf_range(-40.0, 40.0), PLAYER_Y + 10.0), "v": Vector2(randf_range(-90.0, 90.0), randf_range(-130.0, -30.0)),
			"life": randf_range(0.5, 1.2), "c": [GOLD, Color("#9a66da"), Color("#5fe0c4")][i % 3],
		})


func _say(moment: String) -> void:
	var text: String = NpcDialogue.pick(NpcDialogue.MERCHANT, moment)
	if text == "":
		return
	_voice.start(NpcDialogue.MERCHANT, _speech, text)
	_bubble.visible = true
	_speech_left = 4.5


func _say_rule() -> void:
	_message = ""
	_message_color = GOLD


# --- Sitios en la mesa -------------------------------------------------------------------

func cards_of(hand: int) -> Array[CardView]:
	return _cards.filter(func(c: CardView) -> bool: return c.hand == hand)


## Hueco que ocupan las cartas de una mano; se aprietan para que quepan siempre.
func hand_rect(hand: int) -> Rect2:
	var n: int = maxi(2, cards_of(hand).size())
	var room: float = 170.0 if hand == Blackjack.DEALER else (210.0 if _hand_count == 1 else 140.0)
	var step: float = card_step(n, room, hand == Blackjack.DEALER)
	var wide: float = float(CardArt.SIZE.x) + step * float(n - 1)
	var mid: float = MIDDLE if hand == Blackjack.DEALER or _hand_count == 1 else (146.0 if hand == 0 else 394.0)
	return Rect2(roundf(mid - wide * 0.5), DEALER_Y if hand == Blackjack.DEALER else PLAYER_Y, wide, float(CardArt.SIZE.y))


static func card_step(count: int, room: float, loose: bool) -> float:
	return minf(37.0 if loose else 24.0, (room - float(CardArt.SIZE.x)) / float(maxi(1, count - 1)))


func card_spot(card: CardView) -> Vector2:
	var mates: Array[CardView] = cards_of(card.hand)
	var r: Rect2 = hand_rect(card.hand)
	var step: float = (r.size.x - float(CardArt.SIZE.x)) / float(maxi(1, maxi(2, mates.size()) - 1))
	return (r.position + Vector2(step * float(mates.find(card)), 0.0)).round()


func bet_spot(hand: int) -> Vector2:
	var r: Rect2 = hand_rect(hand)
	return Vector2(r.end.x + 8.0, r.end.y - 14.0)


func prize_spot(hand: int) -> Vector2:
	return bet_spot(hand) + Vector2(_Top.stack_width(_bets[hand].chips.size()) + (2.0 if _hand_count == 2 else 14.0), 0.0)


## Puntos a la vista: solo cuentan las cartas que ya están en la mesa y boca arriba.
func shown_total(hand: int) -> String:
	var ids := PackedInt32Array()
	for c: CardView in cards_of(hand):
		if c.landed() and c.up and c.flip >= 0.5:
			ids.append(c.id)
	if ids.is_empty():
		return ""
	var t: int = Blackjack.total(ids)
	return "%d/%d" % [t - 10, t] if Blackjack.is_soft(ids) and t < 21 else str(t)


# --- Refresco y teclas -------------------------------------------------------------------

func _on_shards_changed() -> void:
	if visible:
		refresh()


func refresh() -> void:
	_shards_label.text = "%d Esquirlas" % (GameState.shards - (game.paid if _unshown else 0))
	var playing: bool = game.can_act() or is_busy()
	var was_playing: bool = _play_row.visible
	_bet_row.visible = not playing
	_play_row.visible = playing
	var bet: int = bet_total()
	for i: int in range(_chip_btns.size()):
		_chip_btns[i].text = "[%d] %d" % [i + 1, Casino.chip(i)]
	_clear_btn.disabled = chips.is_empty()
	_deal_btn.text = "[Espacio] Repartir · %d" % bet if bet > 0 else "[Espacio] Repartir"
	_deal_btn.disabled = bet == 0
	if game.can_act():
		var more: int = game.current().bet
		_double_btn.text = "[3] Doblar · +%d" % more
		_split_btn.text = "[4] Separar · +%d" % more
		# Sin dinero sigue vivo, para que se sepa cuánto falta
		_double_btn.disabled = game.why_not_double() == "no"
		_split_btn.disabled = game.why_not_split() == "no"
	_hit_btn.disabled = not game.can_act()
	_stand_btn.disabled = not game.can_act()
	if not game.can_act():
		_double_btn.disabled = true
		_split_btn.disabled = true
	if _pad and (was_playing != playing or not _has_focus()):
		_focus_main()
	_felt.queue_redraw()


func _has_focus() -> bool:
	var who: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return who != null and is_ancestor_of(who) and who.is_visible_in_tree() and not (who is Button and (who as Button).disabled)


func _focus_main() -> void:
	if not is_visible_in_tree():
		return
	if not _play_row.visible:
		(_deal_btn if not _deal_btn.disabled else _chip_btns[0]).grab_focus()
	elif not _hit_btn.disabled:
		_hit_btn.grab_focus()


func toggle_rules() -> void:
	_rules.visible = not _rules.visible
	SoundManager.play_sfx("ui_click")


func _input(event: InputEvent) -> void:
	if not visible or ChatBox.is_busy():
		return
	var mouse: InputEventMouseButton = event as InputEventMouseButton
	if mouse != null:
		_pad = false
		if mouse.pressed and is_busy() and get_global_rect().has_point(mouse.position) and not _close_btn.get_global_rect().has_point(mouse.position):
			hurry()
			get_viewport().set_input_as_handled()
		return
	if _rules.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		_rules.visible = false
		get_viewport().set_input_as_handled()
		return
	var joy: InputEventJoypadButton = event as InputEventJoypadButton
	if joy != null:
		if joy.pressed:
			_on_joypad(joy)
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed:
		_on_key(key)


## Mando: la cruceta mueve el foco, A pulsa y B se levanta de la mesa.
func _on_joypad(joy: InputEventJoypadButton) -> void:
	_pad = true
	if joy.is_action_pressed("ui_cancel"):
		close_panel()
	elif is_busy():
		hurry()
	elif not _has_focus():
		_focus_main()
	else:
		return # lo lleva el foco
	get_viewport().set_input_as_handled()


func _on_key(key: InputEventKey) -> void:
	var code: Key = key.keycode
	var action: int = -1
	if code >= KEY_0 and code <= KEY_4:
		action = code - KEY_0
	elif code >= KEY_KP_0 and code <= KEY_KP_4:
		action = code - KEY_KP_0
	elif code in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		_pad = true
		if _has_focus():
			return
		_focus_main()
	elif code in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		if _pad and not is_busy() and not _rules.visible and _has_focus():
			return # pulsa el botón con foco
		action = 9
	elif code == KEY_R:
		action = 8
	else:
		return
	get_viewport().set_input_as_handled()
	if key.echo or action < 0:
		return
	if is_busy():
		hurry()
	elif action == 8:
		toggle_rules()
	elif _rules.visible:
		_rules.visible = false
	elif game.can_act():
		match action:
			1:
				hit()
			2:
				stand()
			3:
				double_down()
			4:
				split()
	elif action == 9:
		deal()
	elif action == 0:
		clear_bet()
	else:
		add_chip(action - 1)


# --- Montaje -----------------------------------------------------------------------------

static func _label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _button(id: String, level: int, press: Callable, accent: Color = UiTheme.BRASS_BORDER) -> Button:
	var btn := Button.new()
	btn.name = id
	btn.custom_minimum_size = Vector2(0.0, 22.0)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override("font_size", 10)
	UiTheme.skin_button(btn, level, accent, 5, 2)
	_allow_focus(btn)
	btn.pressed.connect(func() -> void:
		press.call()
		if not _pad: # el ratón no deja el foco puesto: Espacio no debe repetir la jugada
			btn.release_focus())
	return btn


static func _allow_focus(btn: Button) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_stylebox_override("focus", UiTheme.make_slot_style(UiTheme.TESLA_CYAN, Color.TRANSPARENT, 1))


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 3)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root.add_child(header)
	header.add_child(UiTheme.make_title("Blackjack de Bibb"))
	_shards_label = _label("", 10, GOOD)
	_shards_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_shards_label)
	_rules_btn = _button("RulesButton", UiTheme.ButtonLevel.QUIET, toggle_rules)
	_rules_btn.text = "[R] Reglas"
	_rules_btn.custom_minimum_size = Vector2(62.0, 17.0)
	_rules_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_rules_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_rules_btn.add_theme_font_size_override("font_size", 9)
	UiTheme.skin_button(_rules_btn, UiTheme.ButtonLevel.QUIET, UiTheme.BRASS_BORDER, 4, 0)
	_allow_focus(_rules_btn)
	header.add_child(_rules_btn)
	_close_btn = UiTheme.make_close_button()
	_close_btn.pressed.connect(close_panel)
	header.add_child(_close_btn)

	_felt = _Felt.new()
	_felt.panel = self
	root.add_child(_felt)
	_bibb = _Bibb.new()
	_felt.add_child(_bibb)
	var top := _Top.new() # cartas y fichas, por encima de las manos de Bibb
	top.panel = self
	_felt.add_child(top)
	_felt.top = top
	_build_bubble()
	_build_rules()

	_bet_row = HBoxContainer.new()
	_bet_row.add_theme_constant_override("separation", 4)
	root.add_child(_bet_row)
	for i: int in range(Casino.CHIPS.size()):
		var btn: Button = _button("Chip%d" % i, UiTheme.ButtonLevel.NORMAL, add_chip.bind(i))
		btn.icon = CardArt.chip(i)
		btn.gui_input.connect(_on_chip_input.bind(i))
		_bet_row.add_child(btn)
		_chip_btns.append(btn)
	_clear_btn = _button("ClearButton", UiTheme.ButtonLevel.NORMAL, clear_bet)
	_clear_btn.text = "[0] Retirar"
	_bet_row.add_child(_clear_btn)
	_deal_btn = _button("DealButton", UiTheme.ButtonLevel.IMPORTANT, deal, UiTheme.VOID_VIOLET)
	_deal_btn.size_flags_stretch_ratio = 2.0
	_bet_row.add_child(_deal_btn)

	_play_row = HBoxContainer.new()
	_play_row.visible = false
	_play_row.add_theme_constant_override("separation", 4)
	root.add_child(_play_row)
	_hit_btn = _button("HitButton", UiTheme.ButtonLevel.IMPORTANT, hit, UiTheme.VOID_VIOLET)
	_hit_btn.text = "[1] Pedir"
	_stand_btn = _button("StandButton", UiTheme.ButtonLevel.IMPORTANT, stand, UiTheme.VOID_VIOLET)
	_stand_btn.text = "[2] Plantarse"
	_double_btn = _button("DoubleButton", UiTheme.ButtonLevel.NORMAL, double_down)
	_double_btn.text = "[3] Doblar"
	_split_btn = _button("SplitButton", UiTheme.ButtonLevel.NORMAL, split)
	_split_btn.text = "[4] Separar"
	for btn: Button in [_hit_btn, _stand_btn, _double_btn, _split_btn]:
		_play_row.add_child(btn)


func _on_chip_input(event: InputEvent, index: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		remove_chip(index)
		accept_event()


func _build_bubble() -> void:
	_bubble = PanelContainer.new()
	_bubble.visible = false
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.add_theme_stylebox_override("panel", UiTheme.make_tooltip(NpcSpeechStrip.accent(NpcDialogue.MERCHANT), 7, 4))
	_bubble.position = Vector2(8.0, 20.0)
	_bubble.custom_minimum_size = Vector2(180.0, 40.0)
	_bubble.size = _bubble.custom_minimum_size
	_felt.add_child(_bubble)
	_speech = _label("", 8, NpcSpeechStrip.accent(NpcDialogue.MERCHANT).lerp(UiTheme.TEXT_PARCHMENT, 0.72))
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_speech.add_theme_constant_override("line_spacing", 0)
	_speech.custom_minimum_size = Vector2(164.0, 0.0)
	_bubble.add_child(_speech)


func _build_rules() -> void:
	_rules = ColorRect.new()
	_rules.visible = false
	_rules.color = Color(0.03, 0.02, 0.05, 0.84)
	_felt.add_child(_rules)
	_rules.size = Vector2(CardArt.TABLE)
	var frame := PanelContainer.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UiTheme.make_tooltip(UiTheme.BRASS_BORDER, 12, 8))
	frame.position = Vector2(57.0, 24.0)
	_rules.add_child(frame)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 3)
	frame.add_child(box)
	box.add_child(_label("Reglas de la mesa", 11, UiTheme.BRASS_BRIGHT))
	for line: String in RULES.split("\n"):
		var lbl: Label = _label(line, 9, UiTheme.TEXT_PARCHMENT)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(416.0, 0.0)
		lbl.add_theme_constant_override("line_spacing", 0)
		box.add_child(lbl)
	_rules.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
			_rules.visible = false)


# --- Piezas dibujadas --------------------------------------------------------------------

## Pared, mesa, zapato y tope de la mesa.
class _Felt:
	extends Control

	var panel: BlackjackPanel
	var top: Control

	func _init() -> void:
		custom_minimum_size = Vector2(CardArt.TABLE)
		size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		clip_contents = true
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _draw() -> void:
		draw_texture(CardArt.table(), Vector2.ZERO)
		draw_texture(CardArt.shoe(), BlackjackPanel.SHOE_AT)
		# Placa de la pared
		var plate := Rect2(424.0, 26.0, 104.0, 32.0)
		draw_rect(plate.grow(2.0), CardArt.INK)
		draw_rect(plate.grow(1.0), CardArt.BRASS[1])
		draw_rect(plate, CardArt.WOOD[0])
		BlackjackPanel.write(self, Vector2(plate.get_center().x, 38.0), "Tope por mano", 8, CardArt.BRASS[2])
		BlackjackPanel.write(self, Vector2(plate.get_center().x, 52.0), str(Casino.table_max()), 11, CardArt.BRASS[3])
		top.queue_redraw()


## Todo lo que se mueve: fichas, cartas, totales y resultado.
class _Top:
	extends Control

	var panel: BlackjackPanel

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var p: BlackjackPanel = panel
		if p._cards.is_empty() and p._bets.is_empty():
			_draw_wager()
		for i: int in range(p._bets.size()):
			_draw_bet(i)
		for c: BlackjackPanel.CardView in p._cards:
			if c.landed():
				_draw_card(c)
		for c: BlackjackPanel.CardView in p._cards: # la que vuela, encima
			if not c.landed() and c.delay <= 0.0:
				_draw_card(c)
		_draw_totals()
		_draw_message()
		for s: Dictionary in p._sparks:
			draw_rect(Rect2((s["p"] as Vector2).round(), Vector2(2.0, 2.0)), s["c"] as Color)

	func _draw_wager() -> void:
		var at: Vector2 = BlackjackPanel.CIRCLE
		draw_texture(CardArt.circle(), at - Vector2(53.0, 24.0))
		if panel.chips.is_empty():
			BlackjackPanel.write(self, at + Vector2(0.0, 3.0), "Tu apuesta", 9, Color("#9ed3a6"))
			return
		var wide: float = stack_width(panel.chips.size())
		_stack(panel.chips, at + Vector2(-wide * 0.5, 2.0), 1.0, panel._drop)
		BlackjackPanel.write(self, at + Vector2(0.0, 34.0), str(panel.bet_total()), 10, BlackjackPanel.GOLD)

	static func stack_width(count: int) -> float:
		return 22.0 + 15.0 * float(clampi((count - 1) / 8, 0, 2))

	## Pilas de ocho, hasta tres: lo demás lo dice la cifra.
	func _stack(list: Array[int], at: Vector2, alpha: float, drop: float = 0.0) -> void:
		var n: int = mini(list.size(), 24)
		for i: int in range(n):
			var idx: int = list[list.size() - n + i]
			var lift: float = 16.0 * drop if i == n - 1 else 0.0
			var spot := at + Vector2(15.0 * float(i / 8), -float(CardArt.CHIP_STEP * (i % 8)) - lift)
			draw_texture(CardArt.chip(idx), spot.round(), Color(1.0, 1.0, 1.0, alpha))

	func _draw_bet(i: int) -> void:
		var b: BlackjackPanel.BetView = panel._bets[i]
		if b.fade <= 0.0:
			return
		_stack(b.chips, b.pos, b.fade)
		# Con dos manos no hay sitio para más de una pila; la cifra ya está debajo de cada una
		if not b.prize.is_empty() and (panel._hand_count == 1 or b.chips.size() <= 8):
			var shown: Array[int] = b.prize if panel._hand_count == 1 else b.prize.slice(0, 8)
			_stack(shown, b.prize_pos, 1.0)
			if panel._hand_count == 1:
				BlackjackPanel.write(self, b.prize_pos + Vector2(stack_width(shown.size()) * 0.5, 26.0), "+%d" % (panel.game.paid - b.amount), 9, BlackjackPanel.GOOD)
		if not b.taken:
			BlackjackPanel.write(self, b.pos + Vector2(stack_width(b.chips.size()) * 0.5, 26.0), str(b.amount), 9, BlackjackPanel.GOLD)

	func _draw_card(c: BlackjackPanel.CardView) -> void:
		var at: Vector2 = c.pos.round()
		var full := Vector2(CardArt.SIZE)
		var dim: bool = panel.game.can_act() and not panel.is_busy() and c.hand >= 0 and c.hand != panel.game.active
		var tint: Color = Color(0.62, 0.62, 0.70) if dim else Color.WHITE
		var tex: Texture2D = CardArt.card(c.id) if c.flip >= 0.5 else CardArt.back()
		var wide: float = maxf(2.0, roundf(full.x * absf(cos(c.flip * PI))))
		if not c.landed():
			var grow: float = lerpf(0.62, 1.0, smoothstep(0.0, 0.48, c.travel))
			var tilt: float = lerpf(c.start_angle, 0.0, smoothstep(0.0, 0.52, c.travel))
			var center: Vector2 = at + full * 0.5
			var sz := Vector2(maxf(2.0, roundf(wide * grow)), roundf(full.y * grow))
			draw_set_transform(center, tilt, Vector2.ONE)
			draw_rect(Rect2(-sz * 0.5 + Vector2(3.0, 5.0), sz), Color(0.0, 0.0, 0.0, 0.25))
			draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, tint)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		draw_texture_rect(tex, Rect2(at + Vector2(roundf((full.x - wide) * 0.5), 0.0), Vector2(wide, full.y)), false, tint)

	func _draw_totals() -> void:
		for hand: int in range(Blackjack.DEALER, panel._hand_count):
			var text: String = panel.shown_total(hand)
			if text == "":
				continue
			var r: Rect2 = panel.hand_rect(hand)
			var live: bool = panel.game.can_act() and not panel.is_busy() and hand == panel.game.active
			var box := Rect2(r.position.x - 38.0, r.position.y + 16.0, 32.0, 16.0)
			draw_rect(box.grow(1.0), BlackjackPanel.GOLD if live else CardArt.BRASS[0])
			draw_rect(box, Color("#120d1a"))
			BlackjackPanel.write(self, Vector2(box.get_center().x, box.position.y + 12.0), text, 11, Color.WHITE if live or hand < 0 else UiTheme.TEXT_PARCHMENT)
			if hand < 0:
				BlackjackPanel.write(self, Vector2(box.get_center().x, box.position.y - 3.0), "Bibb", 8, NpcSpeechStrip.accent(NpcDialogue.MERCHANT))
			elif panel._shown_result:
				_draw_verdict(hand, r)
			elif live and panel._hand_count == 2:
				var y: float = r.end.y + 4.0 + (1.0 if fposmod(panel._time, 0.8) < 0.4 else 0.0)
				for k: int in range(4): # flecha hacia la mano que juega
					draw_rect(Rect2(roundf(r.get_center().x) - float(k), y + float(k), float(k * 2 + 1), 1.0), BlackjackPanel.GOLD)
				BlackjackPanel.write(self, Vector2(roundf(r.get_center().x), y + 13.0), "Juega esta", 8, BlackjackPanel.GOLD)

	func _draw_verdict(hand: int, r: Rect2) -> void:
		if panel._hand_count == 1:
			return # ya lo dice el cartel
		var h: Blackjack.Hand = panel.game.hands[hand]
		var text: String = ""
		var color: Color = BlackjackPanel.BAD
		match h.result:
			Blackjack.Result.WIN:
				text = "Gana %d" % (h.paid - h.bet)
				color = BlackjackPanel.GOLD
			Blackjack.Result.PUSH:
				text = "Empate"
				color = UiTheme.TEXT_PARCHMENT
			Blackjack.Result.BUST:
				text = "Se pasa"
			_:
				text = "Pierde %d" % h.bet
		BlackjackPanel.write(self, Vector2(roundf(r.get_center().x), r.end.y + 13.0), text, 10, color)

	func _draw_message() -> void:
		if panel._message == "":
			if not panel._cards.is_empty():
				return
			BlackjackPanel.write(self, Vector2(BlackjackPanel.MIDDLE, 124.0), "Blackjack paga 3 a 2", 11, Color("#c9b45e"))
			BlackjackPanel.write(self, Vector2(BlackjackPanel.MIDDLE, 139.0), "Bibb se planta en 17 · Baraja nueva en cada mano", 8, Color("#9ed3a6"))
			return
		var big: bool = panel._shown_result
		var font: Font = get_theme_default_font()
		var px: int = 11 if big else 9
		var wide: float = roundf(font.get_string_size(panel._message, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x) + 18.0
		var pill := Rect2(roundf(BlackjackPanel.MIDDLE - wide * 0.5), 136.0, wide, 15.0)
		draw_rect(pill.grow(1.0), panel._message_color.darkened(0.35))
		draw_rect(pill, Color(0.07, 0.05, 0.10, 0.96))
		BlackjackPanel.write(self, Vector2(BlackjackPanel.MIDDLE, 147.0), panel._message, px, panel._message_color)


## Texto centrado con contorno; `at` es el centro de la línea base.
static func write(on: Control, at: Vector2, text: String, px: int, color: Color) -> void:
	var font: Font = on.get_theme_default_font()
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var spot := Vector2(roundf(at.x - wide * 0.5), roundf(at.y))
	on.draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3, Color(0.05, 0.04, 0.08, 0.85))
	on.draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## Bibb: hace un gesto cuando toca y luego vuelve a `base`.
class _Bibb:
	extends Control

	var anim: String = "calm"
	var base: String = "calm"
	var _time: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		position = Vector2(BlackjackPanel.MIDDLE - float(BibbDealerArt.MID), float(CardArt.EDGE - BibbDealerArt.EDGE))
		size = Vector2(BibbDealerArt.SIZE)

	func play(id: String) -> void:
		anim = id
		_time = 0.0
		queue_redraw()

	func tick(delta: float) -> void:
		_time += delta
		var info: Dictionary = BibbDealerArt.ANIMS[anim]
		if bool(info["loop"]):
			if anim != base:
				play(base)
		elif _time * float(info["fps"]) >= float(info["frames"]):
			play(base)
		queue_redraw()

	func _draw() -> void:
		draw_texture(BibbDealerArt.frame(anim, int(_time * float(BibbDealerArt.ANIMS[anim]["fps"]))), Vector2.ZERO)
