class_name TradePurse
extends RefCounted
## Lo que un jugador lleva a un trato: inventario, Esquirlas y diario. Todas las entradas y salidas
## del comercio pasan por aquí. Esta base sirve a las pruebas; GameTradePurse usa la partida de verdad.

var _inv := Inventory.new()
var _shards: int = 0
var _journal := TradeJournal.new()


func inv() -> Inventory:
	return _inv


func shards() -> int:
	return _shards


func journal() -> TradeJournal:
	return _journal


func _set_shards(value: int) -> void:
	_shards = value


## Escribe la partida ya. false = no se pudo y el trato no debe seguir.
func save() -> bool:
	return true


## Avisa a la interfaz de que cambió algo.
func touched() -> void:
	pass


## Unidades ofrecidas por uid de objeto: el resto del juego no las puede tocar.
func lock(_reserved: Dictionary) -> void:
	pass


## `stakes`: [{"item": ItemInstance, "qty": int}]. ¿Siguen ahí, sin tocar?
func holds(stakes: Array[Dictionary], p_shards: int) -> bool:
	if p_shards < 0 or p_shards > shards():
		return false
	return stakes.all(func(s: Dictionary) -> bool:
		return inv().slots.has(s["item"]) and int(s["qty"]) > 0 and int(s["qty"]) <= (s["item"] as ItemInstance).quantity)


## ¿Cabe todo lo que llega, contando los huecos que deja lo que se va?
func has_room(stakes: Array[Dictionary], incoming: Array) -> bool:
	var gone: Dictionary = {}
	for s: Dictionary in stakes:
		gone[(s["item"] as ItemInstance).uid] = int(s["qty"])
	var sim := Inventory.new()
	for i: int in range(Inventory.CAPACITY):
		var it: ItemInstance = inv().get_item(i)
		var left: int = it.quantity - int(gone.get(it.uid, 0)) if it != null else 0
		if left > 0:
			sim.set_item(i, it.duplicate_with_quantity(left))
	return incoming.all(func(d: Dictionary) -> bool: return sim.add_item(TradeItem.build(d)))


## Aparta lo ofrecido y lo deja escrito en el diario. O queda guardado entero o no cambia nada.
func set_aside(rec: Dictionary, stakes: Array[Dictionary]) -> bool:
	if not holds(stakes, int(rec["give_shards"])) or journal().pending.size() >= TradeJournal.MAX_PENDING:
		return false
	var undo: Array = []
	for s: Dictionary in stakes:
		var it: ItemInstance = s["item"]
		var at: int = inv().slots.find(it)
		undo.append([at, it, it.quantity])
		if int(s["qty"]) == it.quantity:
			inv().set_item(at, null)
		else:
			it.quantity -= int(s["qty"])
	_set_shards(shards() - int(rec["give_shards"]))
	journal().pending.append(rec)
	if save():
		touched()
		return true
	journal().pending.erase(rec)
	_set_shards(shards() + int(rec["give_shards"]))
	for u: Array in undo:
		(u[1] as ItemInstance).quantity = u[2]
		inv().set_item(u[0], u[1])
	return false


## Cierra un trato pendiente: entrega lo acordado o devuelve lo apartado. Una sola vez por trato.
func settle(tid: String, done: bool) -> bool:
	var rec: Dictionary = journal().find(tid)
	if rec.is_empty():
		return false
	journal().pending.erase(rec)
	_set_shards(shards() + int(rec["get_shards" if done else "give_shards"]))
	for d: Dictionary in rec["get" if done else "give"]:
		_hand_over(d)
	save()
	touched()
	return true


func _hand_over(d: Dictionary) -> void:
	var it: ItemInstance = TradeItem.build(d)
	if it != null and not inv().add_item(it):
		journal().owed.append(d)


## Entrega lo que quedó esperando hueco. true si entró algo.
func deliver_owed() -> bool:
	var waiting: Array[Dictionary] = journal().owed
	var before: int = waiting.size()
	if before == 0:
		return false
	journal().owed = []
	for d: Dictionary in waiting:
		_hand_over(d)
	if journal().owed.size() == before:
		return false
	save()
	touched()
	return true


## Respuesta del árbitro sobre un trato en duda. Sin la contraseña correcta no se le hace caso.
func resolve(tid: String, verdict: String, key: String) -> bool:
	var rec: Dictionary = journal().find(tid)
	if rec.is_empty() or key != rec["key"] or not verdict in ["commit", "abort"]:
		return false
	return settle(tid, verdict == "commit")


## Tratos en duda que arbitraba este mismo personaje: la respuesta está en su propio diario.
func resolve_own() -> void:
	for rec: Dictionary in journal().pending.duplicate():
		var v: String = journal().verdict(str(rec["tid"]))
		if v != "unknown":
			settle(str(rec["tid"]), v == "commit")
