class_name TradeParty
extends RefCounted
## Un jugador dentro de un trato: lo que ofrece, lo que ve del otro y su parte del cierre.
## Nunca acepta una versión que no sea la que tiene en pantalla ni entrega nada sin apartarlo antes.

signal opened()
signal changed()
## done: el trato se cerró. code: motivo si no.
signal closed(done: bool, code: String)

enum State { IDLE, OPEN, SEALED }

## Los cambios seguidos salen en un solo mensaje.
const SEND_DELAY: float = 0.12
const RESEND: float = 1.5

## (kind: String, args: Array)
var out: Callable
var purse: TradePurse

var state: int = State.IDLE
var tid: String = ""
var partner: int = 0
var partner_name: String = ""
## [{"item": ItemInstance, "qty": int}]
var stakes: Array[Dictionary] = []
var my_shards: int = 0
var their_items: Array = []
var their_shards: int = 0
var my_ok: bool = false
var their_ok: bool = false
## Segundos que el botón sigue inactivo tras el último cambio.
var hold: float = 0.0
## Caben en mi inventario las cosas del otro.
var room: bool = true

var _side: int = 0
var _key: String = ""
var _rev: int = 0
var _seen: Array = []       # mi oferta según el árbitro: [items, esquirlas]
var _sent: Array = []       # lo último que le mandé
var _send_in: float = -1.0
var _unsynced: float = 0.0


func is_busy() -> bool:
	return state != State.IDLE


func handle(kind: String, args: Array) -> void:
	match kind:
		"open":
			if state == State.IDLE and TradeArbiter.fits(args, [TYPE_STRING, TYPE_INT, TYPE_STRING, TYPE_INT]):
				_open(args)
		"state":
			if TradeArbiter.fits(args, [TYPE_STRING, TYPE_INT, TYPE_ARRAY, TYPE_INT, TYPE_ARRAY, TYPE_INT, TYPE_BOOL, TYPE_BOOL]) and args[0] == tid and state == State.OPEN:
				_on_state(args)
		"prepare":
			if TradeArbiter.fits(args, [TYPE_STRING, TYPE_STRING]):
				_on_prepare(args[0], args[1])
		"done", "undone":
			if args.size() >= 1 and args[0] is String and tid != "" and args[0] == tid:
				_finish(kind == "done", str(args[1]) if args.size() > 1 and args[1] is String else "")


func _open(args: Array) -> void:
	_clear()
	tid = args[0]
	_side = clampi(args[1] as int, 0, 1)
	_key = args[2]
	partner = args[3]
	state = State.OPEN
	opened.emit()


func _clear() -> void:
	state = State.IDLE
	tid = ""
	stakes = []
	my_shards = 0
	their_items = []
	their_shards = 0
	my_ok = false
	their_ok = false
	hold = 0.0
	room = true
	_rev = 0
	_seen = [[], 0]
	_sent = [[], 0]
	_send_in = -1.0
	_unsynced = 0.0
	purse.lock({})


func _on_state(a: Array) -> void:
	var theirs: Variant = TradeItem.clean_list(a[4 - _side * 2], TradeArbiter.MAX_ITEMS)
	var gold: int = a[5 - _side * 2]
	if theirs == null or gold < 0 or gold > TradeArbiter.MAX_SHARDS:
		cancel("invalid")
		return
	_seen = [a[2 + _side * 2], a[3 + _side * 2]]
	if int(a[1]) != _rev:
		_rev = a[1]
		hold = TradeArbiter.HOLD if _rev > 1 else 0.0
	their_items = theirs
	their_shards = gold
	my_ok = bool(a[6 + _side]) and is_synced()
	their_ok = a[7 - _side]
	_measure()
	changed.emit()


# --- Mi oferta ---

func wire() -> Array:
	return stakes.map(func(s: Dictionary) -> Dictionary: return TradeItem.of(s["item"], int(s["qty"])))


## El árbitro ya tiene exactamente lo que veo en mi lado.
func is_synced() -> bool:
	return _send_in < 0.0 and _seen == [wire(), my_shards]


func offered(item: ItemInstance) -> int:
	for s: Dictionary in stakes:
		if is_same(s["item"], item):
			return int(s["qty"])
	return 0


## Añade unidades de una pieza a mi oferta. "" si se pudo; si no, el motivo.
func offer(item: ItemInstance, qty: int = -1) -> String:
	if state != State.OPEN:
		return "El trato ya no admite cambios"
	if item == null or not purse.inv().slots.has(item):
		return "Ahí no hay nada que ofrecer"
	var why: String = TradeItem.why_not(item)
	if why != "":
		return why
	var had: int = offered(item)
	var free: int = item.quantity - had
	var more: int = free if qty < 0 else mini(qty, free)
	if more <= 0:
		return "Ya lo has ofrecido"
	if had > 0:
		for s: Dictionary in stakes:
			if is_same(s["item"], item):
				s["qty"] = had + more
	elif stakes.size() >= TradeArbiter.MAX_ITEMS:
		return "No caben más objetos en la oferta"
	else:
		stakes.append({"item": item, "qty": more})
	_edited()
	return ""


func withdraw(index: int, qty: int = -1) -> void:
	if state != State.OPEN or index < 0 or index >= stakes.size() or qty == 0:
		return
	if qty < 0 or qty >= int(stakes[index]["qty"]):
		stakes.remove_at(index)
	else:
		stakes[index]["qty"] = int(stakes[index]["qty"]) - qty
	_edited()


func set_shards(amount: int) -> void:
	var fixed: int = clampi(amount, 0, mini(purse.shards(), TradeArbiter.MAX_SHARDS))
	if state == State.OPEN and fixed != my_shards:
		my_shards = fixed
		_edited()


func _edited() -> void:
	my_ok = false
	their_ok = false
	hold = TradeArbiter.HOLD
	_send_in = SEND_DELAY
	var reserved: Dictionary = {}
	for s: Dictionary in stakes:
		reserved[(s["item"] as ItemInstance).uid] = int(s["qty"])
	purse.lock(reserved)
	_measure()
	changed.emit()


## Algo cambió en el inventario por otra vía: lo que ya no esté sale de la oferta.
func recheck() -> void:
	if state != State.OPEN:
		return
	var kept: Array[Dictionary] = stakes.filter(func(s: Dictionary) -> bool: return purse.holds([s] as Array[Dictionary], 0))
	if kept.size() != stakes.size() or my_shards > purse.shards():
		stakes = kept
		my_shards = mini(my_shards, purse.shards())
		_edited()
		return
	_measure()
	changed.emit()


func _measure() -> void:
	room = purse.has_room(stakes, their_items)


# --- Aceptar y cerrar ---

func is_empty() -> bool:
	return stakes.is_empty() and my_shards == 0 and their_items.is_empty() and their_shards == 0


func can_accept() -> bool:
	return state == State.OPEN and hold <= 0.0 and room and not is_empty() and is_synced()


func _digest() -> String:
	var mine: Array = [wire(), my_shards]
	var theirs: Array = [their_items, their_shards]
	var first: Array = mine if _side == 0 else theirs
	var second: Array = theirs if _side == 0 else mine
	return TradeArbiter.digest_of(tid, [first[0], second[0]], [int(first[1]), int(second[1])] as Array[int])


func set_accepted(yes: bool) -> void:
	if state != State.OPEN or yes == my_ok:
		return
	if not yes:
		my_ok = false
		out.call("unaccept", [tid])
	elif can_accept():
		my_ok = true
		out.call("accept", [tid, _rev, _digest()])
	changed.emit()


func _on_prepare(p_tid: String, digest: String) -> void:
	if state == State.SEALED and p_tid == tid:
		return
	if state != State.OPEN or p_tid != tid or not my_ok or digest != _digest():
		out.call("vote", [p_tid, false, "cancel"])
		return
	var why: String = ""
	if not purse.holds(stakes, my_shards):
		why = "gone"
	elif not purse.has_room(stakes, their_items):
		why = "room"
	elif not purse.set_aside({
		"tid": tid, "key": _key, "side": _side, "partner": partner_name, "give": wire(), "give_shards": my_shards,
		"get": their_items.duplicate(true), "get_shards": their_shards,
	}, stakes):
		why = "save"
	if why != "":
		out.call("vote", [tid, false, why])
		return
	state = State.SEALED
	purse.lock({})
	out.call("vote", [tid, true, ""])
	changed.emit()


func _finish(done: bool, code: String) -> void:
	var old: String = tid
	var was_sealed: bool = state == State.SEALED
	if state == State.IDLE or done and not was_sealed:
		return
	_clear()
	if was_sealed:
		purse.settle(old, done)
	closed.emit(done, code)


## Un trato en duda se resolvió por el diario: si era el que está en pantalla, se cierra.
func resolved(p_tid: String, done: bool) -> void:
	if state == State.SEALED and p_tid == tid:
		_clear()
		closed.emit(done, "" if done else "left")


## Me retiro. Con el «sí» ya votado no hay vuelta atrás: decide el árbitro.
func cancel(code: String = "mine") -> void:
	if state != State.OPEN:
		return
	var old: String = tid
	_clear()
	out.call("cancel", [old])
	closed.emit(false, code)


## Se cortó la sala. Lo que estuviera apartado sigue en el diario hasta saber qué pasó.
func drop() -> void:
	if state == State.IDLE:
		return
	var sealed: bool = state == State.SEALED
	_clear()
	closed.emit(false, "limbo" if sealed else "left")


func tick(delta: float) -> void:
	if state != State.OPEN:
		return
	var waiting: bool = hold > 0.0
	hold = maxf(0.0, hold - delta)
	if _send_in >= 0.0:
		_send_in -= delta
		if _send_in < 0.0:
			_send()
	elif not _was_heard():
		_unsynced += delta
		if _unsynced >= RESEND:
			_send()
	if waiting and hold <= 0.0:
		changed.emit()


func _send() -> void:
	_send_in = -1.0
	_unsynced = 0.0
	_sent = [wire(), my_shards]
	out.call("offer", [tid, _sent[0], _sent[1]])


# Como is_synced(), pero sin reconstruir la oferta en cada fotograma.
func _was_heard() -> bool:
	return _seen == _sent
