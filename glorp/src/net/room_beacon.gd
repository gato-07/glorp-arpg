class_name RoomBeacon
extends Node
## Tablón donde anfitrión e invitado se dejan recado para encontrarse: MQTT 3.1.1 sobre WebSocket
## seguro, en varios servicios públicos a la vez por si alguno falla. Solo pasa por aquí el primer
## saludo, ya cifrado por NetBridge; la partida nunca.

signal message(topic: String, payload: PackedByteArray)
## Cambió online().
signal changed()

const KEEPALIVE: int = 30
const RETRY_MIN: float = 2.0
const RETRY_MAX: float = 30.0
const CONNECT_LIMIT: float = 8.0
const MAX_BUFFER: int = 16384

## Las pruebas ponen el suyo.
static var brokers: PackedStringArray = ["wss://broker.emqx.io:8084/mqtt", "wss://broker.hivemq.com:8884/mqtt", "wss://test.mosquitto.org:8081/"]

var _topic: String = ""
## {url, ws, stage ("idle" | "opening" | "greeting" | "ready"), wait, age, ping, buffer}
var _lines: Array[Dictionary] = []


func open(topic: String) -> void:
	close()
	_topic = topic
	for url: String in brokers:
		_lines.append({"url": url, "ws": null, "stage": "idle", "wait": 0.0, "retry": RETRY_MIN, "age": 0.0, "ping": 0.0, "buffer": PackedByteArray()})


func close() -> void:
	for l: Dictionary in _lines:
		if l["ws"] != null:
			(l["ws"] as WebSocketPeer).close()
	_lines.clear()


## Al menos un servicio nos escucha.
func online() -> bool:
	return _lines.any(func(l: Dictionary) -> bool: return l["stage"] == "ready")


func publish(topic: String, payload: PackedByteArray) -> void:
	var body: PackedByteArray = _text(topic)
	body.append_array(payload)
	for l: Dictionary in _lines:
		if l["stage"] == "ready":
			(l["ws"] as WebSocketPeer).send(_packet(0x30, body))


func _process(delta: float) -> void:
	var before: bool = online()
	for l: Dictionary in _lines:
		_tend(l, delta)
	if online() != before:
		changed.emit()


func _tend(l: Dictionary, delta: float) -> void:
	if l["stage"] == "idle":
		l["wait"] = float(l["wait"]) - delta
		if float(l["wait"]) > 0.0:
			return
		var fresh := WebSocketPeer.new()
		fresh.supported_protocols = PackedStringArray(["mqtt"])
		l["ws"] = fresh
		l["age"] = 0.0
		l["buffer"] = PackedByteArray()
		l["stage"] = "opening"
		if fresh.connect_to_url(l["url"], TLSOptions.client() if str(l["url"]).begins_with("wss") else null) != OK:
			_drop(l)
		return
	var ws: WebSocketPeer = l["ws"]
	ws.poll()
	l["age"] = float(l["age"]) + delta
	var st: int = ws.get_ready_state()
	if st == WebSocketPeer.STATE_CLOSED or (l["stage"] != "ready" and float(l["age"]) > CONNECT_LIMIT):
		_drop(l)
		return
	if st != WebSocketPeer.STATE_OPEN:
		return
	if l["stage"] == "opening":
		l["stage"] = "greeting"
		var hi: PackedByteArray = _text("MQTT")
		hi.append_array([4, 2, KEEPALIVE >> 8, KEEPALIVE & 255])
		hi.append_array(_text("g" + Crypto.new().generate_random_bytes(10).hex_encode()))
		ws.send(_packet(0x10, hi))
	var buffer: PackedByteArray = l["buffer"]
	while ws.get_available_packet_count() > 0:
		buffer.append_array(ws.get_packet())
		if buffer.size() > MAX_BUFFER:
			_drop(l)
			return
	l["buffer"] = buffer
	if not _read(l):
		_drop(l)
		return
	if l["stage"] == "ready":
		l["ping"] = float(l["ping"]) + delta
		if float(l["ping"]) > KEEPALIVE * 0.6:
			l["ping"] = 0.0
			ws.send(PackedByteArray([0xC0, 0]))


func _drop(l: Dictionary) -> void:
	(l["ws"] as WebSocketPeer).close()
	l["ws"] = null
	l["stage"] = "idle"
	l["wait"] = l["retry"]
	l["retry"] = minf(RETRY_MAX, float(l["retry"]) * 2.0)


# Consume los mensajes completos. False si el servicio nos rechaza o no habla MQTT.
func _read(l: Dictionary) -> bool:
	var b: PackedByteArray = l["buffer"]
	var at: int = 0
	while b.size() - at >= 2:
		var size: int = 0
		var i: int = 0
		while true:
			if i > 3:
				return false
			if at + 1 + i >= b.size():
				l["buffer"] = b.slice(at)
				return true
			size |= (b[at + 1 + i] & 127) << (7 * i)
			i += 1
			if b[at + i] < 128:
				break
		var start: int = at + 1 + i
		if size > MAX_BUFFER:
			return false
		if start + size > b.size():
			break
		if not _handle(l, b[at], b.slice(start, start + size)):
			return false
		at = start + size
	l["buffer"] = b.slice(at)
	return true


func _handle(l: Dictionary, kind: int, body: PackedByteArray) -> bool:
	match kind >> 4:
		2: # Aceptados: a escuchar nuestro tema
			if body.size() < 2 or body[1] != 0:
				return false
			var ask := PackedByteArray([0, 1])
			ask.append_array(_text(_topic))
			ask.append(0)
			(l["ws"] as WebSocketPeer).send(_packet(0x82, ask))
		9:
			if body.size() < 3 or body[2] > 2:
				return false
			l["stage"] = "ready"
			l["ping"] = 0.0
			l["retry"] = RETRY_MIN
		3:
			if body.size() < 2:
				return false
			var n: int = (body[0] << 8) | body[1]
			if (kind & 6) == 0 and 2 + n <= body.size():
				message.emit(body.slice(2, 2 + n).get_string_from_utf8(), body.slice(2 + n))
	return true


static func _text(s: String) -> PackedByteArray:
	var raw: PackedByteArray = s.to_utf8_buffer()
	var out := PackedByteArray([raw.size() >> 8, raw.size() & 255])
	out.append_array(raw)
	return out


static func _packet(kind: int, body: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray([kind])
	var n: int = body.size()
	while true:
		var digit: int = n & 127
		n >>= 7
		out.append(digit | (128 if n > 0 else 0))
		if n == 0:
			break
	out.append_array(body)
	return out
