class_name RoomCode
extends RefCounted
## Código de una sala para copiar o dictar: XXXX-XXXX-XXXX. Hay dos clases, que distinguen los dos
## primeros bits: 01 es una sala por internet (48 bits al azar, ver NetBridge) y 00 una dirección
## (IPv4 y puerto) para la red local. Un CRC de 10 bits detecta cualquier letra mal o dos vecinas cambiadas.

const DEFAULT_PORT: int = 24847
## Sin I, L, O ni U: al leerlo, I y L valen 1 y O vale 0.
const ALPHABET: String = "0123456789ABCDEFGHJKMNPQRSTVWXYZ"
const LENGTH: int = 12
const CRC_POLY: int = 0x633
const ROOM_TAG: int = 1
## Separa las dos clases también en el CRC: un fallo en la primera letra no convierte una en otra.
const ROOM_CRC: int = 0x2A5


static func encode(ipv4: String, port: int) -> String:
	var octets: PackedInt32Array = octets_of(ipv4)
	if octets.is_empty() or port < 1 or port > 65535:
		return ""
	var value: int = 0
	for o: int in octets:
		value = (value << 8) | o
	value = (value << 16) | port
	return pretty(_letters((value << 10) | _crc(value)))


## Código nuevo para una sala por internet, sin guiones.
static func new_room(secret: PackedByteArray = Crypto.new().generate_random_bytes(6)) -> String:
	var value: int = 0
	for b: int in secret.slice(0, 6):
		value = (value << 8) | b
	return _letters((ROOM_TAG << 58) | (value << 10) | (_crc(value) ^ ROOM_CRC))


static func pretty(letters: String) -> String:
	return "%s-%s-%s" % [letters.left(4), letters.substr(4, 4), letters.substr(8)] if letters.length() == LENGTH else ""


# 58 bits y los dos de la clase en 12 letras de 5.
static func _letters(value: int) -> String:
	var out: String = ""
	for i: int in range(LENGTH):
		out += ALPHABET[(value >> (5 * (LENGTH - 1 - i))) & 31]
	return out


## {"room"} si es una sala por internet; {"ip", "port"} si es una dirección en código, "ip" o
## "ip:puerto"; {} si no es ninguna de esas cosas.
static func parse(text: String) -> Dictionary:
	var t: String = text.strip_edges().to_upper()
	if t.contains("."):
		return _parse_address(t)
	t = t.replace(" ", "").replace("-", "").replace("O", "0").replace("I", "1").replace("L", "1")
	if t.length() != LENGTH:
		return {}
	var value: int = 0
	for c: String in t:
		var digit: int = ALPHABET.find(c)
		if digit < 0:
			return {}
		value = (value << 5) | digit
	var body: int = value >> 10
	if value >> 58 == ROOM_TAG:
		return {"room": t} if (_crc(body) ^ ROOM_CRC) == (value & 1023) else {}
	var port: int = body & 0xFFFF
	if value >> 58 != 0 or _crc(body) != (value & 1023) or port == 0:
		return {}
	return {"ip": "%d.%d.%d.%d" % [(body >> 40) & 255, (body >> 32) & 255, (body >> 24) & 255, (body >> 16) & 255], "port": port}


static func _parse_address(t: String) -> Dictionary:
	var parts: PackedStringArray = t.split(":")
	var port: int = DEFAULT_PORT
	if parts.size() == 2:
		port = int(parts[1]) if parts[1].is_valid_int() else 0
	if parts.size() > 2 or port < 1 or port > 65535 or octets_of(parts[0]).is_empty():
		return {}
	return {"ip": parts[0], "port": port}


## Los cuatro números de una IPv4, o vacío si no lo es.
static func octets_of(ipv4: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for part: String in ipv4.split("."):
		if part.length() > 3 or not part.is_valid_int() or int(part) < 0 or int(part) > 255 or str(int(part)) != part:
			return PackedInt32Array()
		out.append(int(part))
	return out if out.size() == 4 else PackedInt32Array()


static func _crc(value: int) -> int:
	# Arranca desplazado para que un código todo ceros no sea válido.
	var crc: int = 0x155
	for i: int in range(47, -1, -1):
		var top: int = ((crc >> 9) ^ (value >> i)) & 1
		crc = (crc << 1) & 1023
		if top == 1:
			crc ^= CRC_POLY & 1023
	return crc
