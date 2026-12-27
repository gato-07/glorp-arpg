class_name NetTrade
extends Node
## Comercio entre jugadores de una sala (`Net.trade`). Reparte los mensajes entre las tres piezas de
## src/core/trade/: TradeArbiter (solo el anfitrión), TradeParty (cada jugador) y TradePurse (la
## partida). Todo pasa por el anfitrión, también un trato entre dos invitados. Los motivos viajan como
## códigos: ningún texto ajeno llega a la pantalla. Qué pasa en cada corte: ver TradeArbiter.

## Alguien quiere comerciar conmigo. peer_id = 0: la petición ya no está.
signal ask_changed(peer_id: int)

const CHANNEL: int = 4
## A esta distancia se ofrece «[E] Comerciar con…» (la de los demás avisos del mundo).
const PROMPT_DIST: float = 36.0
const LOOK_EVERY: float = 0.12
const QUERY_EVERY: float = 4.0

const WHY: Dictionary = {
	"zone": "%s no está en esta zona", "down": "No se puede comerciar con alguien caído", "busy": "%s está ocupado con otra petición",
	"mine": "Ya tienes un trato abierto", "wait": "Espera un poco antes de volver a pedírselo a %s", "sent": "Has propuesto un trato a %s",
	"declined": "%s no quiere comerciar ahora", "expired": "%s no ha respondido",
}
const END: Dictionary = {
	"zone": "Trato cancelado: ya no estáis en la misma zona", "down": "Trato cancelado: alguien ha caído", "far": "Trato cancelado: os habéis alejado",
	"cancel": "%s ha cancelado el trato", "left": "Trato cancelado: se cortó la conexión", "room": "Trato anulado: a alguien no le cabía todo",
	"gone": "Trato anulado: faltaba algo de lo ofrecido", "save": "Trato anulado: no se pudo guardar la partida", "timeout": "Trato anulado: alguien no respondió a tiempo",
	"invalid": "Trato anulado: había un objeto que no es válido",
	"limbo": "Se cortó al cerrar el trato con %s. Lo que ofreciste queda apartado hasta que volváis a coincidir en una sala",
}
const GOOD := Color("#7CFF9E")
const WARN := Color("#FFB347")


## La partida de verdad.
class GameTradePurse:
	extends TradePurse

	func inv() -> Inventory:
		return GameState.inventory

	func shards() -> int:
		return GameState.shards

	func journal() -> TradeJournal:
		return GameState.trades

	func _set_shards(value: int) -> void:
		GameState.shards = value

	func save() -> bool:
		return not SaveManager.has_current() or SaveManager.save_current()

	func touched() -> void:
		EventBus.shards_changed.emit(GameState.shards)
		EventBus.inventory_changed.emit()

	func lock(reserved: Dictionary) -> void:
		GameState.reserved = reserved


var purse: TradePurse = GameTradePurse.new()
var party := TradeParty.new()
var arbiter := TradeArbiter.new()
## Quien me ha propuesto un trato y espera respuesta; 0 si nadie.
var asker: int = 0
## Segundos que le quedan a esa petición.
var ask_left: float = 0.0
## Compañero con quien comerciaría la tecla E ahora mismo; 0 si ninguno.
var prompt_peer: int = 0

## Mensajes entre el anfitrión y él mismo: en el siguiente fotograma, como si vinieran de fuera.
var _inbox: Array[Array] = []
## tid -> true: preguntas hechas; una respuesta que nadie pidió no cuenta.
var _asked: Dictionary = {}
var _look_left: float = 0.0
var _query_left: float = 0.0
var _told_limbo: Dictionary = {}


func _ready() -> void:
	party.purse = purse
	party.out = _to_host
	arbiter.purse = purse
	arbiter.out = _to_peer
	arbiter.gap = _gap
	party.opened.connect(func() -> void: party.partner_name = Net.member_name(party.partner))
	party.closed.connect(_on_closed)
	EventBus.trade_requested.connect(request)
	EventBus.inventory_changed.connect(party.recheck)
	EventBus.shards_changed.connect(func(_s: int) -> void: party.recheck())
	EventBus.zone_changed.connect(func(_id: String, _n: String) -> void: party.cancel("zone"))
	EventBus.player_died.connect(func() -> void: party.cancel("down"))


# --- Lo que usan el mundo y la interfaz ---------------------------------------------

func request(peer_id: int) -> void:
	if not Net.is_online() or peer_id == Net.my_id():
		return
	if peer_id == asker:
		answer(true)
	elif party.is_busy():
		_say(WHY["mine"], WARN)
	else:
		_to_host("ask", [peer_id])


func answer(yes: bool) -> void:
	if asker != 0:
		_to_host("answer", [asker, yes])
		_set_asker(0)


## La tecla E junto a un compañero. true si se encargó.
func use_prompt() -> bool:
	_look_around()
	if prompt_peer == 0:
		return false
	request(prompt_peer)
	return true


func _set_asker(peer_id: int) -> void:
	asker = peer_id
	ask_left = TradeArbiter.ASK_LIFE
	ask_changed.emit(peer_id)


func _say(text: String, color: Color, who: String = "") -> void:
	EventBus.toast_message.emit(text % who if text.contains("%s") else text, color)


func _on_closed(done: bool, code: String) -> void:
	if done:
		SoundManager.play_sfx("shop_buy")
		_say("Trato cerrado con %s", GOOD, party.partner_name)
		if not purse.journal().owed.is_empty():
			_say("No te cabe todo: el resto llegará cuando hagas sitio", WARN)
	elif END.has(code):
		SoundManager.play_sfx("shop_deny")
		_say(END[code], WARN, party.partner_name)


# --- Sala ---------------------------------------------------------------------------

## Fin de la sala, sea cual sea el motivo.
func stop() -> void:
	arbiter.stop()
	_inbox.clear()
	_asked.clear()
	_set_asker(0)
	_mark_prompt(0)
	# Si arbitraba este mismo equipo no hay duda: su diario ya sabe cómo acabó.
	var tid: String = party.tid
	purse.resolve_own()
	if party.state == TradeParty.State.SEALED and purse.journal().is_mine(tid):
		party.resolved(tid, purse.journal().verdict(tid) == "commit")
	party.drop()


func peer_gone(peer_id: int) -> void:
	arbiter.peer_gone(peer_id)


# Distancia entre dos miembros según el anfitrión. Quien está cargando otra zona no cuenta.
func _gap(a: int, b: int) -> float:
	var at: Array[Vector2] = []
	var wr: WorldRoot = Net.world.root()
	if wr == null or Net.world.loaded_epoch != Net.world.epoch:
		return -1.0
	for id: int in [a, b]:
		if id == Net.my_id():
			if wr.get_player().is_down():
				return -2.0
			at.append(wr.get_player().global_position)
			continue
		var r: RemotePlayer = Net.remote(id)
		if r == null:
			return -1.0
		if r.is_down():
			return -2.0
		at.append(r.global_position)
	return at[0].distance_to(at[1])


# --- Mensajes -----------------------------------------------------------------------

func _to_host(kind: String, args: Array) -> void:
	if Net.is_host():
		_inbox.append(["up", kind, args.duplicate(true)])
	elif Net.is_client():
		_up.rpc_id(1, kind, args)


func _to_peer(peer_id: int, kind: String, args: Array) -> void:
	if peer_id == Net.my_id():
		_inbox.append(["down", kind, args.duplicate(true)])
	elif Net.is_host() and multiplayer.get_peers().has(peer_id):
		_down.rpc_id(peer_id, kind, args)


@rpc("any_peer", "call_remote", "reliable", CHANNEL)
func _up(kind: String, args: Array) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not Net.is_host() or not Net.is_member(id):
		return
	if kind == "verdict":
		_on_verdict(args)
	else:
		arbiter.handle(id, kind, args)


@rpc("authority", "call_remote", "reliable", CHANNEL)
func _down(kind: String, args: Array) -> void:
	if Net.is_client():
		_receive(kind, args)


func _receive(kind: String, args: Array) -> void:
	match kind:
		"asked":
			if TradeArbiter.fits(args, [TYPE_INT]) and Net.is_member(args[0]) and not party.is_busy():
				SoundManager.play_sfx("dialog_pop")
				_set_asker(args[0])
		"ask_gone":
			if TradeArbiter.fits(args, [TYPE_INT]) and args[0] == asker:
				_set_asker(0)
		"reply":
			if TradeArbiter.fits(args, [TYPE_INT, TYPE_STRING]) and WHY.has(args[1]):
				_say(WHY[args[1]], GOOD if args[1] == "sent" else WARN, Net.member_name(args[0]))
		"query":
			if TradeArbiter.fits(args, [TYPE_STRING, TYPE_INT]):
				var j: TradeJournal = purse.journal()
				var v: String = j.verdict(args[0])
				if v != "unknown":
					_to_host("verdict", [args[0], v, j.key_for(args[0], clampi(args[1], 0, 1))])
		"verdict":
			_on_verdict(args)
		_:
			party.handle(kind, args)


# --- Tratos que un corte dejó en duda ------------------------------------------------

func _on_verdict(args: Array) -> void:
	if not TradeArbiter.fits(args, [TYPE_STRING, TYPE_STRING, TYPE_STRING]) or not _asked.has(args[0]):
		return
	var tid: String = args[0]
	var who: String = str(purse.journal().find(tid).get("partner", ""))
	var live: bool = party.tid == tid
	if not purse.resolve(tid, args[1], args[2]):
		return
	_asked.erase(tid)
	if live:
		party.resolved(tid, args[1] == "commit")
	else:
		_say("El trato pendiente con %s se cerró: aquí tienes lo tuyo" if args[1] == "commit" else "El trato pendiente con %s se anuló: recuperas lo que ofreciste", GOOD, who)


# El anfitrión pregunta a sus invitados y cada invitado al anfitrión: quien arbitró lo sabrá.
func _ask_about_limbo() -> void:
	for rec: Dictionary in purse.journal().pending:
		var tid: String = rec["tid"]
		if purse.journal().is_mine(tid):
			continue
		if not _told_limbo.has(tid) and party.tid != tid:
			_told_limbo[tid] = true
			_say("Trato a medias con %s: se resolverá cuando coincidáis en una sala", WARN, str(rec["partner"]))
		if Net.is_client():
			_asked[tid] = true
			_to_host("query", [tid, rec["side"]])
		elif Net.is_host():
			_asked[tid] = true
			for m: Dictionary in Net.members():
				if not bool(m["is_me"]):
					_to_peer(int(m["id"]), "query", [tid, rec["side"]])


# --- Bucle --------------------------------------------------------------------------

func _process(delta: float) -> void:
	if Net.is_online():
		var mail: Array[Array] = _inbox
		_inbox = []
		for m: Array in mail:
			if m[0] == "up":
				arbiter.handle(Net.my_id(), m[1], m[2])
			else:
				_receive(m[1], m[2])
		if Net.is_host():
			arbiter.tick(delta)
		party.tick(delta)
		if asker != 0:
			ask_left -= delta
			if ask_left <= -1.0: # el aviso de que caducó se perdió con algún corte
				_set_asker(0)
		_look_left -= delta
		if _look_left <= 0.0:
			_look_left = LOOK_EVERY
			_look_around()
	_query_left -= delta
	if _query_left <= 0.0:
		_query_left = QUERY_EVERY
		if Net.world.root() != null:
			if not party.is_busy():
				purse.resolve_own()
				purse.deliver_owed()
			_ask_about_limbo()


# --- Aviso junto a un compañero ------------------------------------------------------

# Misma regla que la tecla E del jugador: gana lo que esté más cerca.
func _look_around() -> void:
	var best: int = 0
	var wr: WorldRoot = Net.world.root()
	var near: float = PROMPT_DIST
	if Net.is_online() and wr != null and not party.is_busy() and not wr.is_ui_blocking_attack() and not wr.get_player().is_down():
		var here: Vector2 = wr.get_player().global_position
		for r: RemotePlayer in Net.remotes():
			var d: float = here.distance_to(r.global_position)
			if d < near and not r.is_down():
				near = d
				best = r.peer_id
		if best != 0:
			for group: StringName in [&"interactables", &"loot_drops"]:
				for n: Node in get_tree().get_nodes_in_group(group):
					if n is WorldInteractable and (n as WorldInteractable).kind == WorldInteractable.Kind.CHEST and (n as WorldInteractable).opened:
						continue
					if n is Node2D and here.distance_to((n as Node2D).global_position) <= near:
						best = 0
						break
				if best == 0:
					break
	_mark_prompt(best)


func _mark_prompt(peer_id: int) -> void:
	prompt_peer = peer_id
	for r: RemotePlayer in Net.remotes():
		r.show_prompt("" if r.peer_id != peer_id else "[E] Comerciar con %s" % Net.member_name(peer_id))
