class_name NetTunnel
extends Node
## Paso directo entre dos equipos que están detrás de routers distintos. Un socket UDP propio
## pregunta por su dirección pública (STUN), abre camino mandando paquetes a la vez que el otro
## lado y después lleva los de ENet, que cree estar hablando con este mismo equipo.
## Va en un hilo: la partida no pasa por ningún servidor y no depende de los fotogramas.

## Direcciones por las que se puede llegar a este equipo. `strict`: el router cambia de puerto
## con cada destino, y con otro igual o cerrado no habrá paso.
signal found(addresses: PackedStringArray, strict: bool)
## El otro lado contesta: ya hay camino. El ENet del invitado se conecta a inner_port, en este equipo.
signal linked(id: String, inner_port: int)

const DATA: int = 0xD0
const PUNCH: int = 0xD1
const ACK: int = 0xD2
const STUN_COOKIE: int = 0x2112A442
const PUNCH_EVERY: int = 150
const PUNCH_FOR: int = 15000
## Repetir la pregunta mantiene abierto el hueco del router mientras se espera a los invitados.
const STUN_AGAIN: int = 15000
const STUN_RETRY: int = 500
const STUN_GIVE_UP: int = 3500
const IDLE_LIMIT: int = 25000
## Al cerrar, lo que tarda en salir el adiós de ENet.
const LINGER: int = 80
const MAX_LINKS: int = 8
const MAX_ADDRESSES: int = 12
## Con un solo router estricto se busca una coincidencia: ese lado abre muchos puertos y el otro
## prueba al azar. Unos 256 abiertos y 250 intentos por segundo aciertan casi siempre en pocos segundos.
const FAN_AFTER: int = 1500
const FAN_SOCKETS: int = 256
const FAN_GUESSES: int = 38

## Las pruebas ponen los suyos.
static var stun_servers: PackedStringArray = ["stun.l.google.com:19302", "stun.cloudflare.com:3478", "stun.nextcloud.com:3478"]

var _is_host: bool = false
var _key: PackedByteArray
var _enet_port: int = 0
var _port: int = 0
var _thread: Thread = null
var _mutex: Mutex = Mutex.new()
var _orders: Array[Callable] = []
var _closing: bool = false

# Solo del hilo
var _public: PacketPeerUDP = null
## id -> {inner, via, to_ip, to_port, inner_port, targets, since, heard, linked, strict, fan}
## via: socket por el que se habla con el otro lado; fan: los de sobra que se abren si hace falta.
var _links: Dictionary = {}
## "ip|puerto" -> id
var _by_address: Dictionary = {}
var _stun: Array[Dictionary] = []
var _stun_seen: Dictionary = {}
var _started: int = 0
var _next_stun: int = 0
var _next_punch: int = 0
var _announced: Variant = null


## Anfitrión: enet_port es el de su servidor. Invitado: 0. False si no hay socket disponible.
func start(key: PackedByteArray, enet_port: int = 0) -> bool:
	_key = key
	_enet_port = enet_port
	_is_host = enet_port != 0
	_public = PacketPeerUDP.new()
	if _public.bind(0, "*", 1 << 20) != OK and _public.bind(0, "0.0.0.0", 1 << 20) != OK:
		return false
	_port = _public.get_local_port()
	for server: String in stun_servers:
		var at: Dictionary = split_address(server, true)
		if not at.is_empty():
			for family: int in [IP.TYPE_IPV4, IP.TYPE_IPV6]:
				_stun.append({"port": at["port"], "ask": IP.resolve_hostname_queue_item(at["ip"], family), "ip": "", "tx": PackedByteArray(), "got": ""})
	_thread = Thread.new()
	_thread.start(_work)
	return true


## Puerto UDP por el que entra el otro lado.
func port() -> int:
	return _port


## Abre camino hacia las direcciones del otro lado. Repetirlo añade las nuevas. `strict`: el suyo.
func punch(id: String, addresses: PackedStringArray, strict: bool) -> void:
	_order(_punch.bind(id, addresses, strict))


## Se despide y se borra solo.
func close() -> void:
	_mutex.lock()
	_closing = true
	_mutex.unlock()
	set_process(true)


func _process(_delta: float) -> void:
	if _closing and (_thread == null or not _thread.is_alive()):
		queue_free()


func _exit_tree() -> void:
	close()
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null


func _order(what: Callable) -> void:
	_mutex.lock()
	_orders.append(what)
	_mutex.unlock()


# --- Hilo --------------------------------------------------------------------------

func _work() -> void:
	_started = Time.get_ticks_msec()
	var end: int = 0
	while true:
		_mutex.lock()
		var orders: Array[Callable] = _orders
		_orders = []
		var closing: bool = _closing
		_mutex.unlock()
		for o: Callable in orders:
			o.call()
		var now: int = Time.get_ticks_msec()
		if closing and end == 0:
			end = now + (LINGER if not _links.is_empty() else 0)
		if end != 0 and now >= end:
			break
		var busy: bool = _read_public(_public, now)
		for l: Dictionary in _links.values():
			for s: PacketPeerUDP in l["fan"]:
				busy = _read_public(s, now) or busy
			if l["linked"] and not (l["fan"] as Array).is_empty():
				_fold(l)
		busy = _read_inner() or busy
		if end == 0:
			_ask_stun(now)
			_keep_links(now)
		if not busy:
			OS.delay_msec(1 if not _links.is_empty() else 8)
	for s: Dictionary in _stun:
		if int(s["ask"]) >= 0:
			IP.erase_resolve_item(int(s["ask"]))
	for l: Dictionary in _links.values():
		_close_link(l)
	_public.close()


func _send(via: PacketPeerUDP, ip: String, to_port: int, packet: PackedByteArray) -> void:
	if via.set_dest_address(ip, to_port) == OK:
		via.put_packet(packet)


## Cierra los puertos de sobra y deja solo el que funcionó.
func _fold(l: Dictionary) -> void:
	for s: PacketPeerUDP in l["fan"]:
		if s != l["via"]:
			s.close()
	l["fan"] = [l["via"]] if l["via"] != _public else []


func _close_link(l: Dictionary) -> void:
	(l["inner"] as PacketPeerUDP).close()
	for s: PacketPeerUDP in l["fan"]:
		s.close()


func _read_public(via: PacketPeerUDP, now: int) -> bool:
	var any: bool = false
	for i: int in range(256):
		if via.get_available_packet_count() <= 0:
			break
		any = true
		var packet: PackedByteArray = via.get_packet()
		var ip: String = via.get_packet_ip()
		var from: int = via.get_packet_port()
		if packet.size() < 2 or from <= 0:
			continue
		match packet[0]:
			DATA:
				var id: String = _by_address.get("%s|%d" % [ip, from], "")
				if id != "":
					var l: Dictionary = _links[id]
					l["to_ip"] = ip
					l["to_port"] = from
					l["via"] = via
					l["heard"] = now
					l["linked"] = true
					if int(l["inner_port"]) != 0:
						var inner: PacketPeerUDP = l["inner"]
						inner.set_dest_address("127.0.0.1", int(l["inner_port"]))
						inner.put_packet(packet.slice(1))
			PUNCH, ACK:
				_on_knock(via, packet, ip, from, now)
			0x01:
				_on_stun(packet)
	return any


func _read_inner() -> bool:
	var any: bool = false
	for l: Dictionary in _links.values():
		var inner: PacketPeerUDP = l["inner"]
		for i: int in range(256):
			if inner.get_available_packet_count() <= 0:
				break
			any = true
			var packet: PackedByteArray = inner.get_packet()
			if not _is_host:
				l["inner_port"] = inner.get_packet_port()
			elif inner.get_packet_port() != _enet_port:
				continue
			if int(l["to_port"]) != 0:
				var out := PackedByteArray([DATA])
				out.append_array(packet)
				_send(l["via"], l["to_ip"], int(l["to_port"]), out)
	return any


# --- Abrir camino --------------------------------------------------------------------

func _punch(id: String, addresses: PackedStringArray, strict: bool) -> void:
	var now: int = Time.get_ticks_msec()
	if not _links.has(id):
		if _links.size() >= MAX_LINKS or id.length() != 16 or not id.is_valid_hex_number():
			return
		var inner := PacketPeerUDP.new()
		if inner.bind(0, "127.0.0.1", 1 << 20) != OK:
			return
		_links[id] = {"inner": inner, "to_ip": "", "to_port": 0, "inner_port": _enet_port, "targets": {}, "since": now, "heard": now, "linked": false, "via": _public, "fan": []}
	var l: Dictionary = _links[id]
	l["strict"] = strict
	for a: String in addresses:
		if (l["targets"] as Dictionary).size() < MAX_ADDRESSES and not split_address(a).is_empty():
			l["targets"][a] = split_address(a)
	_next_punch = 0


func _knock(kind: int, id: String, host_side: bool) -> PackedByteArray:
	var out := PackedByteArray([kind])
	out.append_array(id.hex_decode())
	var seal := PackedByteArray([1 if host_side else 0])
	seal.append_array(out)
	out.append_array(Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _key, seal).slice(0, 16))
	return out


# Solo contesta a quien conoce la clave de la sala.
func _on_knock(via: PacketPeerUDP, packet: PackedByteArray, ip: String, from: int, now: int) -> void:
	if packet.size() != 25:
		return
	var id: String = packet.slice(1, 9).hex_encode()
	if not _links.has(id) or packet != _knock(packet[0], id, not _is_host):
		return
	var l: Dictionary = _links[id]
	var key: String = "%s|%d" % [ip, from]
	if not _by_address.has(key):
		if _by_address.values().count(id) >= MAX_ADDRESSES:
			return
		_by_address[key] = id
	l["heard"] = now
	if packet[0] == PUNCH:
		_send(via, ip, from, _knock(ACK, id, _is_host))
		# Puede llegar desde un puerto que el otro lado no conocía: también se le abre.
		if not l["linked"] and (l["targets"] as Dictionary).size() < MAX_ADDRESSES * 2:
			l["targets"][key] = {"ip": ip, "port": from}
			if not _is_host:
				_send(via, ip, from, _knock(PUNCH, id, false))
	elif not l["linked"] and not _is_host:
		l["linked"] = true
		l["via"] = via
		l["to_ip"] = ip
		l["to_port"] = from
		linked.emit.call_deferred(id, (l["inner"] as PacketPeerUDP).get_local_port())


func _keep_links(now: int) -> void:
	if now < _next_punch:
		return
	_next_punch = now + PUNCH_EVERY
	for id: String in _links.keys():
		var l: Dictionary = _links[id]
		if now - int(l["heard"]) > IDLE_LIMIT:
			_close_link(l)
			_links.erase(id)
			for a: String in _by_address.keys():
				if _by_address[a] == id:
					_by_address.erase(a)
		elif not l["linked"] and now - int(l["since"]) < PUNCH_FOR:
			var packet: PackedByteArray = _knock(PUNCH, id, _is_host)
			for t: Dictionary in (l["targets"] as Dictionary).values():
				_send(_public, t["ip"], int(t["port"]), packet)
			if now - int(l["since"]) > FAN_AFTER and _is_strict() != bool(l["strict"]):
				_fan_out(l, packet)


func _fan_out(l: Dictionary, packet: PackedByteArray) -> void:
	var outside: Array = (l["targets"] as Dictionary).values().filter(func(t: Dictionary) -> bool: return PortMapper.is_public(t["ip"]))
	if outside.is_empty():
		return
	if not l["strict"]:
		# El estricto es este: un puerto nuevo del router por cada socket, todos hacia el otro lado.
		var fan: Array = l["fan"]
		for i: int in range(mini(32, FAN_SOCKETS - fan.size())):
			var s := PacketPeerUDP.new()
			if s.bind(0, "0.0.0.0") != OK:
				break
			fan.append(s)
			_send(s, outside[0]["ip"], int(outside[0]["port"]), packet)
		return
	for i: int in range(FAN_GUESSES):
		_send(_public, outside[0]["ip"], randi_range(1024, 65535), packet)


# --- Dirección pública (STUN) ----------------------------------------------------------

func _ask_stun(now: int) -> void:
	for s: Dictionary in _stun:
		var ask: int = int(s["ask"])
		if ask >= 0 and IP.get_resolve_item_status(ask) != IP.RESOLVER_STATUS_WAITING:
			if IP.get_resolve_item_status(ask) == IP.RESOLVER_STATUS_DONE:
				s["ip"] = IP.get_resolve_item_address(ask)
				_next_stun = 0
			IP.erase_resolve_item(ask)
			s["ask"] = -1
	if now >= _next_stun:
		var early: bool = now - _started < STUN_GIVE_UP
		_next_stun = now + (STUN_RETRY if early else STUN_AGAIN)
		for s: Dictionary in _stun:
			if s["ip"] == "" or (early and s["got"] != ""):
				continue
			var tx: PackedByteArray = Crypto.new().generate_random_bytes(12)
			s["tx"] = tx
			var q := PackedByteArray([0, 1, 0, 0, 0x21, 0x12, 0xA4, 0x42])
			q.append_array(tx)
			_send(_public, s["ip"], int(s["port"]), q)
	# Se anuncia al tener todas las respuestas o al agotarse la espera, y después si algo cambia.
	var pending: bool = _stun.any(func(s: Dictionary) -> bool: return int(s["ask"]) >= 0 or (s["ip"] != "" and s["got"] == ""))
	if pending and now - _started < STUN_GIVE_UP:
		return
	var mine: PackedStringArray = _my_addresses()
	if _announced == null or _announced != mine:
		_announced = mine
		found.emit.call_deferred(mine, _is_strict())


func _on_stun(packet: PackedByteArray) -> void:
	var a: String = parse_stun(packet)
	if a == "":
		return
	var tx: PackedByteArray = packet.slice(8, 20)
	for s: Dictionary in _stun:
		if s["tx"] == tx:
			s["got"] = a


func _my_addresses() -> PackedStringArray:
	var out := PackedStringArray()
	for s: Dictionary in _stun:
		if s["got"] != "" and not out.has(s["got"]):
			out.append(s["got"])
	return out


func _is_strict() -> bool:
	var ports: Dictionary = {}
	for a: String in _my_addresses():
		if not a.begins_with("["):
			ports[a] = true
	return ports.size() > 1


## "ip:puerto" o "[ipv6]:puerto" de una respuesta STUN; "" si no lo es.
static func parse_stun(p: PackedByteArray) -> String:
	if p.size() < 20 or p[0] != 1 or p[1] != 1 or p.slice(4, 8) != PackedByteArray([0x21, 0x12, 0xA4, 0x42]):
		return ""
	var at: int = 20
	while at + 4 <= p.size():
		var kind: int = (p[at] << 8) | p[at + 1]
		var size: int = (p[at + 2] << 8) | p[at + 3]
		if at + 4 + size > p.size():
			return ""
		if kind == 0x0020 and size >= 8:
			var public_port: int = ((p[at + 6] << 8) | p[at + 7]) ^ (STUN_COOKIE >> 16)
			if p[at + 5] == 1:
				return "%d.%d.%d.%d:%d" % [p[at + 8] ^ p[4], p[at + 9] ^ p[5], p[at + 10] ^ p[6], p[at + 11] ^ p[7], public_port]
			if p[at + 5] == 2 and size >= 20:
				var groups := PackedStringArray()
				for i: int in range(0, 16, 2):
					groups.append("%x" % (((p[at + 8 + i] ^ p[4 + i]) << 8) | (p[at + 9 + i] ^ p[5 + i])))
				return "[%s]:%d" % [":".join(groups), public_port]
		at += 4 + ((size + 3) & ~3)
	return ""


## {"ip", "port"} de "ip:puerto" o "[ipv6]:puerto"; {} si no es válida. Con `names` admite nombres.
static func split_address(text: String, names: bool = false) -> Dictionary:
	var cut: int = text.rfind(":")
	if cut < 1 or text.length() > 80:
		return {}
	var tail: String = text.substr(cut + 1)
	var host: String = text.left(cut)
	if not tail.is_valid_int() or int(tail) < 1 or int(tail) > 65535:
		return {}
	if host.begins_with("[") and host.ends_with("]"):
		host = host.substr(1, host.length() - 2)
		if not host.contains(":") or not host.is_valid_ip_address():
			return {}
	elif not names and RoomCode.octets_of(host).is_empty():
		return {}
	return {"ip": host, "port": int(tail)}
