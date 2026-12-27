class_name FakeServices
extends Node
## Tablón MQTT y servidor STUN mínimos en este equipo, para probar NetBridge sin internet.

var url: String = ""
var stun: String = ""
var muted: bool = false
## Todo lo que pasa por el tablón.
var overheard: Array[PackedByteArray] = []

var _tcp := TCPServer.new()
var _udp := PacketPeerUDP.new()
var _clients: Array[Dictionary] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tcp.listen(0, "127.0.0.1")
	_udp.bind(0, "127.0.0.1")
	url = "ws://127.0.0.1:%d/" % _tcp.get_local_port()
	stun = "127.0.0.1:%d" % _udp.get_local_port()


## Corta a todos, como si el servicio se cayera.
func drop_all() -> void:
	for c: Dictionary in _clients:
		(c["ws"] as WebSocketPeer).close()


func _process(_delta: float) -> void:
	while _udp.get_available_packet_count() > 0:
		var q: PackedByteArray = _udp.get_packet()
		if q.size() != 20:
			continue
		var a := PackedByteArray([1, 1, 0, 12])
		a.append_array(q.slice(4, 20))
		var p: int = _udp.get_packet_port() ^ 0x2112
		a.append_array([0, 0x20, 0, 8, 0, 1, p >> 8, p & 255, 127 ^ 0x21, 0 ^ 0x12, 0 ^ 0xA4, 1 ^ 0x42])
		_udp.set_dest_address(_udp.get_packet_ip(), _udp.get_packet_port())
		_udp.put_packet(a)
	while _tcp.is_connection_available():
		var ws := WebSocketPeer.new()
		ws.supported_protocols = PackedStringArray(["mqtt"])
		ws.accept_stream(_tcp.take_connection())
		_clients.append({"ws": ws, "topic": ""})
	for c: Dictionary in _clients.duplicate():
		var ws: WebSocketPeer = c["ws"]
		ws.poll()
		if ws.get_ready_state() == WebSocketPeer.STATE_CLOSED:
			_clients.erase(c)
		while ws.get_ready_state() == WebSocketPeer.STATE_OPEN and ws.get_available_packet_count() > 0:
			_serve(c, ws.get_packet())


# El cliente manda un mensaje MQTT por trama.
func _serve(c: Dictionary, m: PackedByteArray) -> void:
	var ws: WebSocketPeer = c["ws"]
	var at: int = 2 if m[1] < 128 else 3
	match m[0] >> 4:
		1:
			ws.send(PackedByteArray([0x20, 2, 0, 0]))
		8:
			c["topic"] = m.slice(at + 4, -1).get_string_from_utf8()
			# Partido en dos: un mensaje puede llegar a trozos.
			ws.send(PackedByteArray([0x90, 3]))
			ws.send(PackedByteArray([m[at], m[at + 1], 0]))
		3:
			var topic: String = m.slice(at + 2, at + 2 + m[at + 1]).get_string_from_utf8()
			overheard.append(m.slice(at + 2 + m[at + 1]))
			for other: Dictionary in _clients:
				if other["topic"] == topic and not muted:
					(other["ws"] as WebSocketPeer).send(m)
