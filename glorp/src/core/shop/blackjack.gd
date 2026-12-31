class_name Blackjack
extends RefCounted
## Blackjack de Bibb: reglas y dinero, sin interfaz. Seis barajas, Bibb se planta en todo 17, el
## blackjack paga 3 a 2, se dobla con dos cartas y se separa una vez. Sin seguro.
## Las seis barajas se mezclan enteras en CADA mano: contar cartas no sirve, el retorno es siempre el
## mismo y no hay zapato a medias que guardar.
## Cada jugada cobra ANTES de sacar carta y la última paga antes de volver: el panel solo lo enseña.
## Lo apostado queda guardado al repartir; si el juego se apaga a media mano, se pierde.

enum Phase { IDLE, PLAYER, DONE }
enum Result { NONE, LOSE, BUST, PUSH, WIN, BLACKJACK }

const DECKS: int = 6
const CARDS: int = DECKS * 52
const DEALER_STANDS: int = 17
const DEALER: int = -1


## Una mano del jugador. Carta = 0..51: palo = carta / 13, valor = carta % 13 (0 = as, 12 = rey).
class Hand:
	extends RefCounted
	var cards := PackedInt32Array()
	var bet: int = 0
	var doubled: bool = false
	var split: bool = false
	var done: bool = false
	var result: int = Result.NONE
	var paid: int = 0


var phase: int = Phase.IDLE
var hands: Array[Hand] = []
var dealer := PackedInt32Array()
## Mano que juega ahora.
var active: int = 0
## Total pagado al acabar, apuesta devuelta incluida.
var paid: int = 0
## Lo ocurrido, en orden, para que el panel lo anime. Lo vacía el panel.
var events: Array[Dictionary] = []

var _rng: RandomNumberGenerator
## Mano de prueba: ni toca las Esquirlas ni anota sucesos (simulaciones).
var _dry: bool = false
var _shoe := PackedInt32Array()
var _left: int = 0
## Cartas forzadas, en orden de salida (solo pruebas).
var _stacked := PackedInt32Array()


func _init(rng: RandomNumberGenerator = null, dry: bool = false) -> void:
	_rng = rng
	if _rng == null:
		_rng = RandomNumberGenerator.new()
		_rng.randomize()
	_dry = dry
	_shoe.resize(CARDS)
	for i: int in range(CARDS):
		_shoe[i] = i % 52


# --- Cartas ------------------------------------------------------------------------------

## Puntos de una carta; el as vale 1 aquí.
static func points(card: int) -> int:
	return mini(card % 13 + 1, 10)


static func total(cards: PackedInt32Array) -> int:
	var sum: int = 0
	var ace: bool = false
	for c: int in cards:
		var p: int = mini(c % 13 + 1, 10)
		sum += p
		ace = ace or p == 1
	return sum + 10 if ace and sum <= 11 else sum


## Hay un as contando 11.
static func is_soft(cards: PackedInt32Array) -> bool:
	var sum: int = 0
	var ace: bool = false
	for c: int in cards:
		var p: int = mini(c % 13 + 1, 10)
		sum += p
		ace = ace or p == 1
	return ace and sum <= 11


## 21 con las dos primeras cartas. Tras separar no cuenta: eso lo mira `is_blackjack`.
static func is_natural(cards: PackedInt32Array) -> bool:
	return cards.size() == 2 and total(cards) == 21


static func is_blackjack(hand: Hand) -> bool:
	return not hand.split and is_natural(hand.cards)


## Lo que se devuelve por una mano, apuesta incluida. El 3 a 2 se redondea hacia abajo.
static func payout(bet: int, result: int) -> int:
	match result:
		Result.BLACKJACK:
			return bet + bet * 3 / 2
		Result.WIN:
			return bet * 2
		Result.PUSH:
			return bet
	return 0


## Mezcla parcial: cada carta sale al azar de las que quedan, igual que barajar las 312 de golpe.
func _draw_card() -> int:
	if not _stacked.is_empty():
		var forced: int = _stacked[0]
		_stacked.remove_at(0)
		return forced
	var i: int = _rng.randi_range(0, _left - 1)
	_left -= 1
	var c: int = _shoe[i]
	_shoe[i] = _shoe[_left]
	_shoe[_left] = c
	return c


# --- Jugadas -----------------------------------------------------------------------------

## Cobra, guarda y reparte. "" si se pudo; si no: "busy", "none", "limit" o "poor".
func deal(bet: int) -> String:
	if phase == Phase.PLAYER:
		return "busy"
	if bet <= 0:
		return "none"
	if not _dry and bet > Casino.table_max():
		return "limit"
	if not _charge(bet):
		return "poor"
	phase = Phase.PLAYER
	active = 0
	paid = 0
	events.clear()
	_left = CARDS
	dealer = PackedInt32Array()
	var hand := Hand.new()
	hand.bet = bet
	hands = [hand]
	_give(0)
	_give(DEALER)
	_give(0)
	_give(DEALER, false)
	# Bibb mira la tapada con as o diez: nadie dobla contra un blackjack
	if points(dealer[0]) in [1, 10] and not _dry:
		_note({"t": "peek"})
	if is_natural(dealer) or is_natural(hand.cards):
		hand.done = true
		_finish()
	return ""


func can_act() -> bool:
	return phase == Phase.PLAYER


func current() -> Hand:
	return hands[active] if active >= 0 and active < hands.size() else null


## "" si se puede doblar; si no, "no" (no toca) o "poor".
func why_not_double() -> String:
	if phase != Phase.PLAYER or current().cards.size() != 2:
		return "no"
	return "" if _affords(current().bet) else "poor"


## Se separan dos cartas del mismo valor (una J y un 10 valen), una sola vez por mano.
func why_not_split() -> String:
	if phase != Phase.PLAYER or hands.size() != 1:
		return "no"
	var cards: PackedInt32Array = current().cards
	if cards.size() != 2 or points(cards[0]) != points(cards[1]):
		return "no"
	return "" if _affords(current().bet) else "poor"


func hit() -> bool:
	if phase != Phase.PLAYER:
		return false
	_give(active)
	if total(current().cards) >= 21: # pasado, o 21: no hay nada que decidir
		current().done = true
	_advance()
	return true


func stand() -> bool:
	if phase != Phase.PLAYER:
		return false
	current().done = true
	_advance()
	return true


func double_down() -> bool:
	if why_not_double() != "" or not _charge(current().bet):
		return false
	var hand: Hand = current()
	hand.bet *= 2
	hand.doubled = true
	hand.done = true
	_note({"t": "bet", "hand": active})
	_give(active)
	_advance()
	return true


func split() -> bool:
	if why_not_split() != "" or not _charge(current().bet):
		return false
	var first: Hand = current()
	var second := Hand.new()
	second.bet = first.bet
	second.cards.append(first.cards[1])
	first.cards.remove_at(1)
	first.split = true
	second.split = true
	hands.append(second)
	_note({"t": "split"})
	var aces: bool = points(first.cards[0]) == 1
	for i: int in range(2):
		_give(i)
		hands[i].done = aces or total(hands[i].cards) == 21
	_advance()
	return true


## Cerrar o interrumpir: se planta en todo y Bibb termina. Devuelve si había algo que terminar.
func finish_now() -> bool:
	if phase != Phase.PLAYER:
		return false
	for h: Hand in hands:
		h.done = true
	_advance()
	return true


## Se apaga el juego: la mano se pierde sin pagar.
func abandon() -> void:
	if phase == Phase.PLAYER:
		phase = Phase.IDLE
		hands = []
		dealer = PackedInt32Array()
		events.clear()


func total_bet() -> int:
	var sum: int = 0
	for h: Hand in hands:
		sum += h.bet
	return sum


# --- Por dentro --------------------------------------------------------------------------

func _affords(amount: int) -> bool:
	return _dry or GameState.shards >= amount


func _charge(amount: int) -> bool:
	return _dry or Casino.charge(amount)


func _note(e: Dictionary) -> void:
	if not _dry:
		events.append(e)


func _give(who: int, up: bool = true) -> void:
	var c: int = _draw_card()
	if who == DEALER:
		dealer.append(c)
	else:
		hands[who].cards.append(c)
	if not _dry:
		events.append({"t": "card", "hand": who, "card": c, "up": up})


func _advance() -> void:
	while active < hands.size() and hands[active].done:
		active += 1
	if active >= hands.size():
		_finish()


## Juega Bibb y se paga. `phase` cambia antes de pagar: no hay forma de cobrar dos veces.
func _finish() -> void:
	phase = Phase.DONE
	active = -1
	_note({"t": "reveal"})
	var alive: bool = false
	for h: Hand in hands:
		alive = alive or (total(h.cards) <= 21 and not is_blackjack(h))
	if alive and not is_natural(dealer):
		while total(dealer) < DEALER_STANDS:
			_give(DEALER)
	var bank: int = total(dealer)
	var bank_natural: bool = is_natural(dealer)
	for h: Hand in hands:
		var mine: int = total(h.cards)
		if mine > 21:
			h.result = Result.BUST
		elif is_blackjack(h):
			h.result = Result.PUSH if bank_natural else Result.BLACKJACK
		elif bank_natural or (bank <= 21 and bank > mine):
			h.result = Result.LOSE
		elif bank == mine:
			h.result = Result.PUSH
		else:
			h.result = Result.WIN
		h.paid = payout(h.bet, h.result)
		paid += h.paid
	_note({"t": "result"})
	if not _dry:
		Casino.pay(paid)


# --- Estrategia básica -------------------------------------------------------------------

## Jugada correcta para estas reglas: "hit", "stand", "double" o "split". La usan las medidas.
static func basic(cards: PackedInt32Array, up_card: int, may_double: bool, may_split: bool) -> String:
	var up: int = points(up_card)
	if up == 1:
		up = 11
	var t: int = total(cards)
	var two: bool = cards.size() == 2
	if may_split and two and points(cards[0]) == points(cards[1]):
		var yes: bool = false
		match points(cards[0]):
			1, 8:
				yes = true
			2, 3, 7:
				yes = up <= 7
			4:
				yes = up == 5 or up == 6
			6:
				yes = up <= 6
			9:
				yes = up <= 9 and up != 7
		if yes:
			return "split"
	var dbl: bool = may_double and two
	if is_soft(cards):
		if t >= 19:
			return "stand"
		if t == 18:
			if dbl and up >= 3 and up <= 6:
				return "double"
			return "stand" if up <= 8 else "hit"
		var from: int = 3 if t == 17 else (4 if t >= 15 else 5)
		return "double" if dbl and up >= from and up <= 6 else "hit"
	if t >= 17:
		return "stand"
	if t >= 13:
		return "stand" if up <= 6 else "hit"
	if t == 12:
		return "stand" if up >= 4 and up <= 6 else "hit"
	if dbl and ((t == 11 and up <= 10) or (t == 10 and up <= 9) or (t == 9 and up >= 3 and up <= 6)):
		return "double"
	return "hit"


## Juega `count` manos de `bet` con estrategia básica. Devuelve recuentos y el neto ganado.
static func simulate(count: int, bet: int, rng: RandomNumberGenerator) -> Dictionary:
	var game := Blackjack.new(rng, true)
	var staked: int = 0
	var back: int = 0
	var squares: float = 0.0
	var naturals: int = 0
	var wins: int = 0
	var pushes: int = 0
	for i: int in range(count):
		game.deal(bet)
		while game.phase == Phase.PLAYER:
			var h: Hand = game.hands[game.active]
			match basic(h.cards, game.dealer[0], true, game.hands.size() == 1):
				"hit":
					game.hit()
				"double":
					game.double_down()
				"split":
					game.split()
				_:
					game.stand()
		var put: int = game.total_bet()
		staked += put
		back += game.paid
		var net: float = float(game.paid - put) / float(bet)
		squares += net * net
		wins += 1 if net > 0.0 else 0
		pushes += 1 if net == 0.0 else 0
		naturals += 1 if game.hands[0].result == Result.BLACKJACK else 0
	var edge: float = float(back - staked) / float(bet) / float(count)
	return {
		"hands": count, "return": 1.0 + edge, "error": sqrt((squares / float(count) - edge * edge) / float(count)),
		"staked": staked, "back": back, "wins": wins, "pushes": pushes, "naturals": naturals,
	}
