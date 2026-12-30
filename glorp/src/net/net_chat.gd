class_name NetChat
extends Node
## Chat de la sala (`Net.chat`). Todo pasa por el anfitrión: él pone el remitente, limpia el texto y
## limita la frecuencia. Va en su propio canal, así no espera a nada ni hace esperar a nadie. Los
## mensajes son texto plano y solo viven en memoria. Lo dibujan ChatBox y ChatBubble.

## Alguien habló. Mismo diccionario que en `entries`.
signal said(entry: Dictionary)
## Cambió el registro (mensaje, aviso o sala nueva).
signal changed()

## Canales de ENet: 1 posturas, 2 NetWorld, 3 efectos, 4 comercio.
const CHANNEL: int = 5
const TEXT_MAX: int = 120
const HISTORY: int = 60
## Mensajes seguidos que caben de golpe y cuántos se recuperan por segundo.
const BURST: float = 4.0
const REFILL: float = 0.75
## Margen del anfitrión: la red puede juntar mensajes que salieron separados.
const SLACK: float = 2.0

const NO_ROOM: String = "El chat necesita una sala abierta"
const TOO_FAST: String = "Demasiado deprisa: espera un momento"
const JOINED := Color("#7CFF9E")
const LEFT := Color("#FFB347")
const STRANGER := Color("#A9A3B5")

## {"serial": int, "peer": int (0 = aviso), "name": String, "text": String, "color": Color}
var entries: Array[Dictionary] = []

var _serial: int = 0
## peer -> {"name", "color"}: quién está y quién acaba de irse.
var _here: Dictionary = {}
var _gone: Dictionary = {}
## peer -> [mensajes que le quedan, instante en ms]
var _budget: Dictionary = {}


func _ready() -> void:
	Net.session_changed.connect(_on_session_changed)


## Deja el texto en una línea limpia. Lo usan quien envía, el anfitrión y quien recibe.
static func tidy(raw: Variant) -> String:
	if not raw is String:
		return ""
	var line: String = (raw as String).substr(0, TEXT_MAX * 4)
	for gap: String in ["\n", "\r", "\t"]:
		line = line.replace(gap, " ")
	var out: String = ""
	var marks: int = 0
	for c: String in Net.clean_text(line, TEXT_MAX):
		# Las tildes sueltas valen; una torre de ellas taparía media pantalla.
		var code: int = c.unicode_at(0)
		marks = marks + 1 if code >= 0x0300 and code <= 0x036F else 0
		if marks <= 2:
			out += c
	return out


## Envía a toda la sala. Devuelve "" si salió (o si no había nada que decir) o el motivo.
func say(raw: String) -> String:
	if not Net.is_online():
		return NO_ROOM
	var text: String = tidy(raw)
	if text == "":
		return ""
	if not _spend(Net.my_id(), 0.0):
		return TOO_FAST
	if Net.is_host():
		_spread(1, text)
	else:
		_say_up.rpc_id(1, text)
	return ""


func _spend(peer_id: int, slack: float) -> bool:
	var now: int = Time.get_ticks_msec()
	var b: Array = _budget.get(peer_id, [BURST + slack, now])
	var left: float = minf(BURST + slack, float(b[0]) + float(now - int(b[1])) * 0.001 * REFILL)
	_budget[peer_id] = [left - 1.0 if left >= 1.0 else left, now]
	return left >= 1.0


@rpc("any_peer", "call_remote", "reliable", CHANNEL)
func _say_up(raw: String) -> void:
	var id: int = multiplayer.get_remote_sender_id()
	if not Net.is_host() or not Net.is_member(id) or not _spend(id, SLACK):
		return
	var text: String = tidy(raw)
	if text != "":
		_spread(id, text)


## Solo anfitrión: a todos, también a quien lo escribió.
func _spread(peer_id: int, text: String) -> void:
	for m: Dictionary in Net.members():
		if int(m["id"]) != 1:
			_say_down.rpc_id(int(m["id"]), peer_id, text)
	_receive(peer_id, text)


@rpc("authority", "call_remote", "reliable", CHANNEL)
func _say_down(peer_id: int, raw: String) -> void:
	var text: String = tidy(raw)
	if Net.is_client() and text != "":
		_receive(peer_id, text)


func _receive(peer_id: int, text: String) -> void:
	# El canal no espera al de la lista: quizá quien habló acaba de salir.
	var who: Dictionary = _here.get(peer_id, _gone.get(peer_id, {"name": "Alguien", "color": STRANGER}))
	said.emit(_add(peer_id, who["name"], text, who["color"]))


func _add(peer_id: int, who: String, text: String, color: Color) -> Dictionary:
	_serial += 1
	var e: Dictionary = {"serial": _serial, "peer": peer_id, "name": who, "text": text, "color": color}
	entries.append(e)
	if entries.size() > HISTORY:
		entries.pop_front()
	changed.emit()
	return e


# Las entradas y salidas ya tienen su aviso en pantalla (Net.announce): aquí solo quedan apuntadas.
func _on_session_changed() -> void:
	var now: Dictionary = {}
	for m: Dictionary in Net.members() if Net.is_online() else []:
		now[int(m["id"])] = {"name": m["name"], "color": Net.member_color(m["id"])}
	if now.is_empty():
		_here.clear()
		_gone.clear()
		_budget.clear()
		return
	if _here.is_empty():
		entries.clear() # sala nueva, conversación nueva
		changed.emit()
	else:
		for id: int in _here:
			if not now.has(id):
				if _gone.size() >= 8:
					_gone.erase(_gone.keys()[0])
				_gone[id] = _here[id]
				_budget.erase(id)
				_add(0, "", "%s salió de la sala" % _here[id]["name"], LEFT)
		for id: int in now:
			if not _here.has(id):
				_add(0, "", "%s entró en la sala" % now[id]["name"], JOINED)
	_here = now
