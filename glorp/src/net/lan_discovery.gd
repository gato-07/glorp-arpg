class_name LanDiscovery
extends Node
## Salas de la red local: el anfitrión se anuncia por difusión UDP y los demás escuchan.

signal changed()

const PORT: int = 24848
const EVERY: float = 1.0
const EXPIRE: float = 4.0
const MARK: String = "GLORP"
const MAX_PACKET: int = 512
const MAX_ROOMS: int = 32

var _info: Callable = Callable()
var _out: PacketPeerUDP = null
var _in: PacketPeerUDP = null
var _wants_in: bool = false
var _left: float = 0.0
var _retry_left: float = 0.0
var _room_id: String = ""
## id de sala -> {room, age}
var _rooms: Dictionary = {}


## info devuelve {"name", "host", "port", "players", "max", "protocol"} al momento de anunciar.
func advertise(info: Callable) -> void:
	_info = info
	_room_id = "%08x%08x" % [randi(), randi()]
	_out = PacketPeerUDP.new()
	_out.set_broadcast_enabled(true)
	_left = 0.0


func stop_advertising() -> void:
	_info = Callable()
	if _out != null:
		_out.close()
		_out = null


## False si otra copia del juego en este equipo ya escucha: se vuelve a intentar sola.
func listen() -> bool:
	stop_listening()
	_wants_in = true
	return _bind()


func stop_listening() -> void:
	_wants_in = false
	if _in != null:
		_in.close()
		_in = null
	if not _rooms.is_empty():
		_rooms.clear()
		changed.emit()


func rooms() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in _rooms:
		out.append(_rooms[id]["room"])
	return out


func _bind() -> bool:
	_retry_left = 2.0
	var socket := PacketPeerUDP.new()
	if socket.bind(PORT, "0.0.0.0") != OK:
		return false
	_in = socket
	return true


func _process(delta: float) -> void:
	if _out != null:
		_left -= delta
		if _left <= 0.0:
			_left = EVERY
			_announce()
	if not _wants_in:
		return
	if _in == null:
		_retry_left -= delta
		if _retry_left <= 0.0:
			_bind()
		return
	var news: bool = false
	for i: int in range(mini(64, _in.get_available_packet_count())):
		var data: PackedByteArray = _in.get_packet()
		news = _hear(data, _in.get_packet_ip()) or news
	for id: String in _rooms.keys():
		_rooms[id]["age"] = float(_rooms[id]["age"]) + delta
		if float(_rooms[id]["age"]) > EXPIRE:
			_rooms.erase(id)
			news = true
	if news:
		changed.emit()


func _announce() -> void:
	var data: Dictionary = (_info.call() as Dictionary).duplicate()
	data.merge({"mark": MARK, "id": _room_id})
	var packet: PackedByteArray = JSON.stringify(data).to_utf8_buffer()
	var targets: Dictionary = {"255.255.255.255": true, "127.0.0.1": true}
	for address: String in IP.get_local_addresses():
		var o: PackedInt32Array = RoomCode.octets_of(address)
		if not o.is_empty() and o[0] != 127:
			targets["%d.%d.%d.255" % [o[0], o[1], o[2]]] = true
	for address: String in targets:
		_out.set_dest_address(address, PORT)
		_out.put_packet(packet)


# Apunta la sala anunciada. True si cambia algo de la lista.
func _hear(packet: PackedByteArray, from: String) -> bool:
	if packet.is_empty() or packet.size() > MAX_PACKET or RoomCode.octets_of(from).is_empty():
		return false
	var json := JSON.new()
	if json.parse(packet.get_string_from_utf8()) != OK or not json.data is Dictionary:
		return false
	var d: Dictionary = json.data
	for key: String in ["mark", "id", "name", "host"]:
		if not d.get(key) is String:
			return false
	if d["mark"] != MARK:
		return false
	for key: String in ["port", "players", "max", "protocol"]:
		if not d.get(key) is float or not is_finite(d[key]):
			return false
	var id: String = (d["id"] as String).left(16)
	if d["port"] < 1.0 or d["port"] > 65535.0 or (not _rooms.has(id) and _rooms.size() >= MAX_ROOMS):
		return false
	var room: Dictionary = {
		"name": Net.clean_text(d["name"], Net.ROOM_NAME_MAX), "host": Net.clean_text(d["host"], 16), "address": "%s:%d" % [from, int(d["port"])],
		"players": clampi(int(d["players"]), 1, 4), "max": clampi(int(d["max"]), 1, 4), "compatible": int(d["protocol"]) == Net.PROTOCOL,
	}
	# La misma sala llega por varias interfaces: vale la primera vía mientras siga viva.
	if _rooms.has(id):
		room["address"] = _rooms[id]["room"]["address"]
	var same: bool = _rooms.has(id) and _rooms[id]["room"] == room
	_rooms[id] = {"room": room, "age": 0.0}
	return not same
