class_name NetBridge
extends Node
## Une una sala por internet solo con su código. El código es un secreto: de él salen el tema del
## tablón (RoomBeacon) y las claves que cifran los recados. Por ahí se cambian las direcciones y
## NetTunnel abre el camino directo entre los dos equipos.

## Anfitrión: cambió is_ready() o is_strict().
signal changed()
## Invitado: hay camino; ENet debe conectarse a este puerto del propio equipo.
signal linked(port: int)
## Invitado: no se pudo. Texto listo para mostrar.
signal failed(reason: String)

const HELLO_EVERY: float = 1.2
## Para encontrar la sala, y después para abrir el camino.
const FIND_LIMIT: float = 14.0
const PUNCH_LIMIT: float = 13.0
const KEY_ROUNDS: int = 4096
const MAX_MESSAGE: int = 2048

## Las pruebas entre equipos distintos acuerdan aquí el código; normalmente es al azar.
static var fixed_code: String = ""

var _code: String = ""
var _is_host: bool = false
var _tunnel: NetTunnel = null
var _beacon: RoomBeacon = null
var _topic: String = ""
var _keys: Dictionary = {}
var _public: PackedStringArray = []
var _router: String = ""
var _strict: bool = false
var _looked: bool = false
var _my_id: String = ""
var _hello_left: float = 0.0
var _limit: float = 0.0
var _answered: bool = false


## Prepara la entrada por internet de una sala recién abierta. Devuelve el puerto UDP que usa (0 si falla).
func open_host(enet_port: int) -> int:
	stop()
	_is_host = true
	return _tunnel.port() if _begin(fixed_code if fixed_code != "" else RoomCode.new_room(), enet_port) else 0


## Busca al anfitrión de ese código. El resultado llega por linked o failed.
func join(room: String) -> bool:
	stop()
	_is_host = false
	_my_id = Crypto.new().generate_random_bytes(8).hex_encode()
	_limit = FIND_LIMIT
	return _begin(room, 0)


func stop() -> void:
	if _tunnel != null:
		_tunnel.close()
		_tunnel = null
	if _beacon != null:
		_beacon.close()
		_beacon.queue_free()
		_beacon = null
	_code = ""
	_public = PackedStringArray()
	_router = ""
	_strict = false
	_looked = false
	_answered = false


func code() -> String:
	return RoomCode.pretty(_code)


## El código ya sirve: nos oyen en el tablón y sabemos nuestra dirección.
func is_ready() -> bool:
	return _beacon != null and _beacon.online() and _looked and (not _public.is_empty() or _router != "")


## El router complica las conexiones: algún invitado podría no poder entrar.
func is_strict() -> bool:
	return _strict and _router == ""


## El router aceptó abrir el puerto del túnel: es el camino más seguro.
func set_router_ip(ip: String) -> void:
	if _tunnel != null and ip != "":
		_router = "%s:%d" % [ip, _tunnel.port()]
		changed.emit()


func _begin(room: String, enet_port: int) -> bool:
	_code = room
	_keys = derive(room)
	_topic = _keys["topic"]
	_tunnel = NetTunnel.new()
	add_child(_tunnel)
	_tunnel.found.connect(_on_found.bind(_tunnel))
	_tunnel.linked.connect(_on_linked)
	if not _tunnel.start(_keys["punch"], enet_port):
		stop()
		return false
	_beacon = RoomBeacon.new()
	add_child(_beacon)
	_beacon.message.connect(_on_message)
	_beacon.changed.connect(func() -> void:
		_hello_left = 0.0
		changed.emit())
	_beacon.open("%s/h" % _topic if _is_host else "%s/%s" % [_topic, _my_id])
	return true


static func derive(room: String) -> Dictionary:
	var h: PackedByteArray = ("glorp-sala-1|" + room).sha256_buffer()
	for i: int in range(KEY_ROUNDS):
		var c := HashingContext.new()
		c.start(HashingContext.HASH_SHA256)
		c.update(h)
		h = c.finish()
	var out: Dictionary = {}
	for part: String in ["topic", "box", "seal", "punch"]:
		out[part] = (h.hex_encode() + part).sha256_buffer()
	out["topic"] = "glorp/" + (out["topic"] as PackedByteArray).hex_encode().left(32)
	return out


func _on_found(addresses: PackedStringArray, strict: bool, from: NetTunnel) -> void:
	if from != _tunnel:
		return
	_public = addresses
	_strict = strict
	_looked = true
	_hello_left = 0.0
	changed.emit()


## Por dónde se me puede llegar: router, dirección pública y red de casa.
func _addresses() -> PackedStringArray:
	var out := PackedStringArray()
	if _router != "":
		out.append(_router)
	for a: String in _public:
		if not out.has(a):
			out.append(a)
	var home: Array[String] = [PortMapper.local_ipv4()]
	home.append_array(IP.get_local_addresses())
	for ip: String in home:
		var o: PackedInt32Array = RoomCode.octets_of(ip)
		var text: String = ""
		if not o.is_empty() and o[0] != 127 and not (o[0] == 169 and o[1] == 254):
			text = "%s:%d" % [ip, _tunnel.port()]
		elif ip.contains(":") and (ip.begins_with("2") or ip.begins_with("3")):
			text = "[%s]:%d" % [ip, _tunnel.port()]
		if text != "" and not out.has(text) and out.size() < NetTunnel.MAX_ADDRESSES:
			out.append(text)
	return out


func _process(delta: float) -> void:
	if _beacon == null or _is_host:
		return
	_limit -= delta
	if _limit <= 0.0:
		var reason: String = "No se pudo contactar con el servicio que encuentra las salas: revisa tu conexión a internet"
		if _answered:
			reason = "Los routers no dejan una conexión directa: prueben a que otra persona cree la sala"
		elif _beacon.online():
			reason = "No hay ninguna sala abierta con ese código"
		stop()
		failed.emit(reason)
		return
	_hello_left -= delta
	if _hello_left <= 0.0 and _beacon.online() and _looked:
		_hello_left = HELLO_EVERY
		_beacon.publish(_topic + "/h", seal(_letter(_my_id), _keys, false))


func _letter(id: String) -> Dictionary:
	return {"id": id, "at": Array(_addresses()), "strict": is_strict()}


func _on_message(_t: String, payload: PackedByteArray) -> void:
	var d: Dictionary = unseal(payload, _keys, not _is_host)
	if d.is_empty() or _tunnel == null:
		return
	var id: String = d["id"]
	if _is_host:
		_tunnel.punch(id, d["at"], d["strict"])
		_beacon.publish("%s/%s" % [_topic, id], seal(_letter(id), _keys, true))
	elif id == _my_id:
		if not _answered:
			_answered = true
			_limit = PUNCH_LIMIT
		_tunnel.punch(id, d["at"], d["strict"])


func _on_linked(id: String, inner_port: int) -> void:
	if _is_host or _tunnel == null or id != _my_id:
		return
	# El tablón ya no hace falta.
	_beacon.close()
	_beacon.queue_free()
	_beacon = null
	linked.emit(inner_port)


# --- Recados cifrados ------------------------------------------------------------------

static func seal(d: Dictionary, keys: Dictionary, from_host: bool) -> PackedByteArray:
	var plain: PackedByteArray = JSON.stringify(d).to_utf8_buffer()
	var pad: int = 16 - plain.size() % 16
	for i: int in range(pad):
		plain.append(pad)
	var out: PackedByteArray = Crypto.new().generate_random_bytes(16)
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_ENCRYPT, keys["box"], out)
	out.append_array(aes.update(plain))
	aes.finish()
	out.append_array(_stamp(out, keys, from_host))
	return out


## {"id": String, "at": PackedStringArray, "strict": bool} o {} si no viene de quien tiene el código.
static func unseal(raw: PackedByteArray, keys: Dictionary, from_host: bool) -> Dictionary:
	if raw.size() < 64 or raw.size() > MAX_MESSAGE or raw.size() % 16 != 0:
		return {}
	var body: PackedByteArray = raw.slice(0, -32)
	if not Crypto.new().constant_time_compare(_stamp(body, keys, from_host), raw.slice(-32)):
		return {}
	var aes := AESContext.new()
	aes.start(AESContext.MODE_CBC_DECRYPT, keys["box"], body.slice(0, 16))
	var plain: PackedByteArray = aes.update(body.slice(16))
	aes.finish()
	var pad: int = plain[-1]
	if pad < 1 or pad > 16:
		return {}
	var json := JSON.new()
	if json.parse(plain.slice(0, -pad).get_string_from_utf8()) != OK or not json.data is Dictionary:
		return {}
	var d: Dictionary = json.data
	if not d.get("id") is String or not (d["id"] as String).is_valid_hex_number() or (d["id"] as String).length() != 16 or not d.get("at") is Array:
		return {}
	var at := PackedStringArray()
	for a: Variant in (d["at"] as Array).slice(0, NetTunnel.MAX_ADDRESSES):
		if a is String and not NetTunnel.split_address(a).is_empty():
			at.append(a)
	return {"id": (d["id"] as String).to_lower(), "at": at, "strict": d.get("strict") == true}


static func _stamp(body: PackedByteArray, keys: Dictionary, from_host: bool) -> PackedByteArray:
	var all := PackedByteArray([1 if from_host else 0])
	all.append_array(body)
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, keys["seal"], all)
