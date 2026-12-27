class_name TradeArbiter
extends RefCounted
## Árbitro de los tratos de una sala: vive en el anfitrión, comercie él o no. Guarda la versión
## buena de cada oferta y decide si un trato se cierra. No conoce la red: habla por `out`.
##
## Cierre en dos fases. Con los dos «Aceptar» sobre la misma versión pide a cada parte que aparte lo
## suyo («prepare»); cada una lo saca del inventario, lo guarda en su diario y vota. Con dos «sí», el
## árbitro guarda la decisión y solo entonces la anuncia («done»). Cualquier otra cosa anula.
##
## Si se corta la conexión...
## - editando o aceptando: se anula; nada había salido de ningún inventario.
## - pedido el cierre, sin votar: se anula y quien ya votó recupera lo suyo.
## - votado «sí», sin noticias: lo entregado se queda en el diario de esa parte. Al volver a coincidir
##   con el árbitro pregunta: si constaba, recibe lo acordado; si no, recupera lo suyo.
## - el anfitrión se cierra antes de guardar la decisión: anulado. Después: cerrado, aunque nadie
##   llegara a oírlo.
## - el árbitro no vuelve nunca: lo apartado sigue apartado. Se pierde antes que duplicarse.

const MAX_ITEMS: int = 10
const MAX_SHARDS: int = 999999999
## Tras cualquier cambio nadie puede aceptar durante este rato.
const HOLD: float = 1.5
const VOTE_WAIT: float = 8.0
const ASK_LIFE: float = 15.0
const COOL_DECLINED: float = 20.0
const COOL_EXPIRED: float = 8.0
const CHECK_EVERY: float = 0.25
## Distancia que cierra el trato; si se abrió desde más lejos, cuenta esa más un margen.
const FAR: float = 200.0
const FAR_SLACK: float = 60.0
## Mensajes por jugador: ráfaga y ritmo sostenido.
const BURST: float = 40.0
const REFILL: float = 15.0

enum Phase { OPEN, VOTING }


class Deal:
	extends RefCounted
	var tid: String = ""
	var who: Array[int] = [0, 0]
	var items: Array = [[], []]
	var shards: Array[int] = [0, 0]
	var ok: Array[bool] = [false, false]
	var voted: Array[bool] = [false, false]
	var rev: int = 1
	var hold: float = 0.0
	var phase: int = Phase.OPEN
	var vote_left: float = 0.0
	var reach: float = 0.0

	func digest() -> String:
		return TradeArbiter.digest_of(tid, items, shards)


## (peer: int, kind: String, args: Array)
var out: Callable
## (a: int, b: int) -> float: distancia, -1 si no comparten zona o no están, -2 si alguno ha caído
var gap: Callable
var purse: TradePurse

var _deals: Dictionary = {}
## quien pide -> {"to", "left"}
var _asks: Dictionary = {}
## "de>a" -> segundos hasta poder insistir
var _cool: Dictionary = {}
var _budget: Dictionary = {}
var _check_left: float = 0.0


static func digest_of(tid: String, items: Array, shards: Array[int]) -> String:
	var h := HashingContext.new()
	h.start(HashingContext.HASH_SHA256)
	h.update(var_to_bytes([tid, items[0], int(shards[0]), items[1], int(shards[1])]))
	return h.finish().hex_encode()


func deal_of(peer: int) -> Deal:
	for d: Deal in _deals.values():
		if d.who.has(peer):
			return d
	return null


## Un mensaje de un jugador de la sala. Lo que no encaje se ignora.
func handle(from: int, kind: String, args: Array) -> void:
	if not _well_formed(kind, args) or not _afford(from, kind):
		return
	match kind:
		"ask":
			_on_ask(from, args[0])
		"answer":
			_on_answer(from, args[0], args[1])
		"query":
			_on_query(from, args[0], args[1])
		_:
			var d: Deal = _deals.get(args[0]) as Deal
			if d != null and d.who.has(from):
				_on_deal(d, d.who.find(from), kind, args)


static func _well_formed(kind: String, args: Array) -> bool:
	var types: Array = {
		"ask": [TYPE_INT], "answer": [TYPE_INT, TYPE_BOOL], "query": [TYPE_STRING, TYPE_INT],
		"offer": [TYPE_STRING, TYPE_ARRAY, TYPE_INT], "accept": [TYPE_STRING, TYPE_INT, TYPE_STRING], "unaccept": [TYPE_STRING],
		"vote": [TYPE_STRING, TYPE_BOOL, TYPE_STRING], "cancel": [TYPE_STRING],
	}.get(kind, [])
	return fits(args, types)


static func fits(args: Array, types: Array) -> bool:
	if types.is_empty() or args.size() != types.size():
		return false
	for i: int in range(types.size()):
		if typeof(args[i]) != types[i] or args[i] is String and (args[i] as String).length() > 80:
			return false
	return true


# Votar y retirarse nunca se descartan: de ellos depende devolver lo apartado.
func _afford(from: int, kind: String) -> bool:
	if kind == "vote" or kind == "cancel":
		return true
	var left: float = float(_budget.get(from, BURST))
	if left < 1.0:
		return false
	_budget[from] = left - 1.0
	return true


# --- Peticiones ---

func _on_ask(from: int, to: int) -> void:
	if from == to:
		return
	var mine: Dictionary = _asks.get(from, {})
	if not mine.is_empty() and mine["to"] == to:
		return
	# Quien pide a quien ya le pidió está aceptando.
	if _asks.has(to) and _asks[to]["to"] == from:
		_on_answer(from, to, true)
		return
	var why: String = _apart(from, to, INF)
	if why == "" and deal_of(from) != null:
		why = "mine"
	if why == "" and (deal_of(to) != null or _asks.has(to) or _asks.values().any(func(a: Dictionary) -> bool: return a["to"] == to)):
		why = "busy"
	if why == "" and _cool.has("%d>%d" % [from, to]):
		why = "wait"
	if why != "":
		out.call(from, "reply", [to, why])
		return
	if not mine.is_empty():
		_end_ask(from, "", COOL_EXPIRED) # ir saltando de uno a otro también es insistir
	_asks[from] = {"to": to, "left": ASK_LIFE}
	out.call(to, "asked", [from])
	out.call(from, "reply", [to, "sent"])


func _on_answer(from: int, asker: int, yes: bool) -> void:
	if not _asks.has(asker) or _asks[asker]["to"] != from:
		return
	if not yes:
		_end_ask(asker, "declined", COOL_DECLINED)
		return
	var why: String = _apart(asker, from, INF)
	if why == "" and (deal_of(asker) != null or deal_of(from) != null):
		why = "busy"
	_end_ask(asker, why, 0.0)
	if why != "":
		out.call(from, "reply", [asker, why])
		return
	for other: int in [asker, from]:
		if _asks.has(other):
			_end_ask(other, "", 0.0)
	var d := Deal.new()
	d.tid = purse.journal().new_deal()
	d.who = [asker, from]
	d.reach = maxf(FAR, float(gap.call(asker, from)) + FAR_SLACK)
	_deals[d.tid] = d
	for side: int in range(2):
		out.call(d.who[side], "open", [d.tid, side, purse.journal().key_for(d.tid, side), d.who[1 - side]])
	_share(d)


func _end_ask(from: int, code: String, cool: float) -> void:
	var to: int = _asks[from]["to"]
	_asks.erase(from)
	if cool > 0.0:
		_cool["%d>%d" % [from, to]] = cool
	out.call(to, "ask_gone", [from])
	if code != "":
		out.call(from, "reply", [to, code])


func _apart(a: int, b: int, reach: float) -> String:
	var dist: float = float(gap.call(a, b))
	if dist < 0.0:
		return "down" if dist < -1.5 else "zone"
	return "far" if dist > reach else ""


# --- Trato abierto ---

func _on_deal(d: Deal, side: int, kind: String, args: Array) -> void:
	match kind:
		"offer":
			if d.phase != Phase.OPEN:
				return
			var items: Variant = TradeItem.clean_list(args[1], MAX_ITEMS)
			if items == null or int(args[2]) < 0 or int(args[2]) > MAX_SHARDS:
				_abort(d, "invalid")
				return
			if d.items[side] == items and d.shards[side] == int(args[2]):
				_share(d) # repetida: puede que no le llegara la respuesta
				return
			d.items[side] = items
			d.shards[side] = args[2]
			d.ok = [false, false]
			d.hold = HOLD
			d.rev += 1
			_share(d)
		"accept":
			if d.phase != Phase.OPEN:
				return
			# El margen perdona el desfase de fotogramas entre los dos relojes.
			if args[1] != d.rev or d.hold > 0.15 or _is_empty(d) or args[2] != d.digest():
				_share(d)
				return
			d.ok[side] = true
			_share(d)
			if d.ok[0] and d.ok[1]:
				_start_vote(d)
		"unaccept":
			if d.phase == Phase.OPEN and d.ok[side]:
				d.ok[side] = false
				_share(d)
		"vote":
			if not args[1]:
				_abort(d, args[2] if args[2] in ["room", "gone", "save"] else "cancel")
			elif d.phase == Phase.VOTING:
				d.voted[side] = true
				if d.voted[0] and d.voted[1]:
					_commit(d)
		"cancel":
			_abort(d, "cancel")


static func _is_empty(d: Deal) -> bool:
	return (d.items[0] as Array).is_empty() and (d.items[1] as Array).is_empty() and d.shards[0] == 0 and d.shards[1] == 0


func _share(d: Deal) -> void:
	for peer: int in d.who:
		out.call(peer, "state", [d.tid, d.rev, d.items[0], d.shards[0], d.items[1], d.shards[1], d.ok[0], d.ok[1]])


func _start_vote(d: Deal) -> void:
	d.phase = Phase.VOTING
	d.vote_left = VOTE_WAIT
	for peer: int in d.who:
		out.call(peer, "prepare", [d.tid, d.digest()])


# La decisión se guarda antes de anunciarla: así «no consta» siempre significa «anulado».
func _commit(d: Deal) -> void:
	purse.journal().record(d.tid)
	if not purse.save():
		purse.journal().forget_last(d.tid)
		_abort(d, "save")
		return
	_deals.erase(d.tid)
	for peer: int in d.who:
		out.call(peer, "done", [d.tid])


func _abort(d: Deal, code: String) -> void:
	_deals.erase(d.tid)
	for peer: int in d.who:
		out.call(peer, "undone", [d.tid, code])


## Alguien pregunta por un trato que se le quedó a medias.
func _on_query(from: int, tid: String, side: int) -> void:
	var d: Deal = _deals.get(tid) as Deal
	if d != null:
		if d.who.has(from):
			return # aún se está votando: tendrá su respuesta
		_abort(d, "left") # volvió con otra conexión antes de que la vieja caducara
	var v: String = purse.journal().verdict(tid)
	out.call(from, "verdict", [tid, v, purse.journal().key_for(tid, clampi(side, 0, 1)) if v != "unknown" else ""])


## Un jugador salió, fue expulsado o se le cortó.
func peer_gone(peer: int) -> void:
	for asker: int in _asks.keys():
		if asker == peer or _asks[asker]["to"] == peer:
			_end_ask(asker, "zone", 0.0)
	var d: Deal = deal_of(peer)
	if d != null:
		_abort(d, "left")
	_budget.erase(peer)
	for key: String in _cool.keys():
		if key.begins_with("%d>" % peer) or key.ends_with(">%d" % peer):
			_cool.erase(key)


func stop() -> void:
	for d: Deal in _deals.values():
		_abort(d, "left")
	_asks.clear()
	_cool.clear()
	_budget.clear()


func tick(delta: float) -> void:
	for peer: int in _budget.keys():
		_budget[peer] = minf(BURST, float(_budget[peer]) + REFILL * delta)
	for key: String in _cool.keys():
		_cool[key] = float(_cool[key]) - delta
		if float(_cool[key]) <= 0.0:
			_cool.erase(key)
	for asker: int in _asks.keys():
		_asks[asker]["left"] = float(_asks[asker]["left"]) - delta
		if float(_asks[asker]["left"]) <= 0.0:
			_end_ask(asker, "expired", COOL_EXPIRED)
	_check_left -= delta
	var check: bool = _check_left <= 0.0
	if check:
		_check_left = CHECK_EVERY
	for d: Deal in _deals.values():
		d.hold = maxf(0.0, d.hold - delta)
		if d.phase == Phase.VOTING:
			d.vote_left -= delta
			if d.vote_left <= 0.0:
				_abort(d, "timeout")
		elif check:
			var why: String = _apart(d.who[0], d.who[1], d.reach)
			if why != "":
				_abort(d, why)
