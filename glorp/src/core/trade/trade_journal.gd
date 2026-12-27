class_name TradeJournal
extends RefCounted
## Lo único que un trato deja escrito en la partida, para resolver un corte justo al confirmar:
## - `closed`: tratos que este personaje confirmó como árbitro (solo su número).
## - `pending`: tratos en los que votó «sí» y aún no sabe cómo acabaron. Lo entregado ya no está en
##   el inventario: vive aquí hasta que el árbitro diga si se cerró o se anuló.
## - `owed`: objetos ya suyos que no cupieron; se entregan en cuanto haya hueco.

## Tratos confirmados que se recuerdan. De los más viejos se dice «no lo sé», nunca «se anuló».
const KEEP: int = 128
const MAX_PENDING: int = 8
const MAX_OWED: int = 64

var uid: String = ""
var closed: Array[String] = []
var pending: Array[Dictionary] = []
var owed: Array[Dictionary] = []

var _secret: String = ""
var _seq: int = 0
var _forgotten: int = 0


func _init() -> void:
	uid = random_hex(8)
	_secret = random_hex(16)


static func random_hex(bytes: int) -> String:
	return Crypto.new().generate_random_bytes(bytes).hex_encode()


## Número irrepetible: quién arbitra, orden y azar (por si se pierde el guardado con el último orden).
func new_deal() -> String:
	_seq += 1
	return "%s-%d-%s" % [uid, _seq, random_hex(4)]


## Contraseña de cada parte: demuestra que un veredicto viene del árbitro. Se recalcula, no se guarda.
func key_for(tid: String, side: int) -> String:
	return ("%s|%s|%d" % [_secret, tid, side]).sha256_text().left(32)


func is_mine(tid: String) -> bool:
	return tid.begins_with(uid + "-")


static func order_of(tid: String) -> int:
	var parts: PackedStringArray = tid.split("-")
	return int(parts[1]) if parts.size() == 3 else 0


func record(tid: String) -> void:
	closed.append(tid)
	while closed.size() > KEEP:
		_forgotten = maxi(_forgotten, order_of(closed.pop_front() as String))


func forget_last(tid: String) -> void:
	closed.erase(tid)


## "commit", "abort" o "unknown". Un trato que no consta como confirmado se anuló, porque la
## confirmación se guarda antes de anunciarla.
func verdict(tid: String) -> String:
	if not is_mine(tid):
		return "unknown"
	if closed.has(tid):
		return "commit"
	return "abort" if order_of(tid) > _forgotten else "unknown"


func find(tid: String) -> Dictionary:
	for p: Dictionary in pending:
		if p["tid"] == tid:
			return p
	return {}


func to_dict() -> Dictionary:
	return {"uid": uid, "secret": _secret, "seq": _seq, "forgotten": _forgotten, "closed": closed.duplicate(), "pending": pending.duplicate(true), "owed": owed.duplicate(true)}


func load_dict(d: Dictionary) -> void:
	if d.get("uid") is String and (d["uid"] as String).length() == 16 and d.get("secret") is String and (d["secret"] as String).length() == 32:
		uid = d["uid"]
		_secret = d["secret"]
		_seq = maxi(0, _num(d.get("seq")))
		_forgotten = maxi(0, _num(d.get("forgotten")))
		for t: Variant in _list(d.get("closed")).slice(-KEEP):
			if t is String:
				closed.append(t)
				_seq = maxi(_seq, order_of(t as String))
	for raw: Variant in _list(d.get("pending")).slice(0, MAX_PENDING):
		if raw is Dictionary and (raw as Dictionary).get("tid") is String and (raw as Dictionary).get("key") is String:
			var p: Dictionary = raw
			pending.append({
				"tid": p["tid"], "key": p["key"], "side": clampi(_num(p.get("side")), 0, 1), "partner": Net.clean_text(p.get("partner"), 16),
				"give": _items(p.get("give")), "give_shards": maxi(0, _num(p.get("give_shards"))),
				"get": _items(p.get("get")), "get_shards": maxi(0, _num(p.get("get_shards"))),
			})
	owed.assign(_items(d.get("owed")).slice(0, MAX_OWED))


static func _num(v: Variant) -> int:
	return int(v) if v is int or v is float and is_finite(v as float) else 0


static func _list(v: Variant) -> Array:
	return v as Array if v is Array else []


# El guardado propio se lee con manga ancha (una pieza antigua no debe perderse), pero sin romperse.
static func _items(v: Variant) -> Array:
	return _list(v).filter(func(raw: Variant) -> bool:
		if not raw is Dictionary or not (raw as Dictionary).get("affixes", []) is Array:
			return false
		for a: Variant in (raw as Dictionary).get("affixes", []) as Array:
			if not a is Dictionary or not (a as Dictionary).get("bonuses", {}) is Dictionary:
				return false
		return true)
