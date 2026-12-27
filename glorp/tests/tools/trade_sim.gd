extends RefCounted
## Sala de mentira para probar el comercio sin red: retrasos, cortes y cierres bruscos.

const VOTE_AND_MORE: float = 9.0


## Bolsa con su propio «disco»: solo sobrevive a un cierre brusco lo guardado con save().
class SimPurse:
	extends TradePurse
	var disk: String = ""
	var broken: bool = false
	var locked: Dictionary = {}

	func save() -> bool:
		if broken:
			return false
		var bag: Array = []
		for i: int in range(Inventory.CAPACITY):
			if _inv.get_item(i) != null:
				bag.append([i, _inv.get_item(i).to_dict()])
		disk = JSON.stringify({"bag": bag, "shards": _shards, "journal": _journal.to_dict()}, "", false, true)
		return true

	func lock(reserved: Dictionary) -> void:
		locked = reserved

	func crash() -> void:
		var d: Dictionary = JSON.parse_string(disk)
		_inv = Inventory.new()
		for e: Array in d["bag"]:
			_inv.set_item(int(e[0]), ItemInstance.from_dict(e[1]))
		_shards = int(d["shards"])
		_journal = TradeJournal.new()
		_journal.load_dict(d["journal"])


## Sala de mentira: cada mensaje tarda, y se puede cortar a un jugador en cualquier momento.
class Room:
	extends RefCounted
	var purses: Dictionary = {}
	var parties: Dictionary = {}
	var arbiter: TradeArbiter = null
	var online: Dictionary = {}
	var mail: Array = []
	var delivered: int = 0
	var lag: float = 0.05
	var now: float = 0.0
	var dist: float = 10.0
	var log: Array = []

	func _init(peers: Array) -> void:
		for id: int in peers:
			purses[id] = SimPurse.new()
			join(id)
		start_host()

	func start_host() -> void:
		arbiter = TradeArbiter.new()
		arbiter.purse = purses[1]
		arbiter.out = func(to: int, kind: String, args: Array) -> void: mail.append([now + lag, to, 0, kind, args.duplicate(true)])
		arbiter.gap = func(a: int, b: int) -> float: return dist if online.has(a) and online.has(b) else -1.0

	func join(id: int) -> void:
		var p := TradeParty.new()
		p.purse = purses[id]
		p.out = func(kind: String, args: Array) -> void: mail.append([now + lag, 0, id, kind, args.duplicate(true)])
		p.closed.connect(func(done: bool, code: String) -> void: log.append([id, done, code]))
		parties[id] = p
		online[id] = true

	# `stop_at`: se detiene tras entregar ese número de mensajes.
	func run(seconds: float, stop_at: int = -1) -> bool:
		var until: float = now + seconds
		while now < until:
			now += 0.02
			while not mail.is_empty() and float(mail[0][0]) <= now:
				var m: Array = mail.pop_front()
				delivered += 1
				if m[1] == 0:
					arbiter.handle(m[2], m[3], m[4])
				elif online.has(m[1]):
					if m[3] == "verdict":
						(purses[m[1]] as SimPurse).resolve(m[4][0], m[4][1], m[4][2])
					else:
						(parties[m[1]] as TradeParty).handle(m[3], m[4])
				if delivered == stop_at:
					return true
			arbiter.tick(0.02)
			for p: TradeParty in parties.values():
				p.tick(0.02)
		return false

	func cut(id: int, crash: bool) -> void:
		online.erase(id)
		mail = mail.filter(func(m: Array) -> bool: return m[1] != id and m[2] != id)
		arbiter.peer_gone(id)
		(parties[id] as TradeParty).drop()
		if crash:
			(purses[id] as SimPurse).crash()

	func host_down(crash: bool) -> void:
		mail.clear()
		if not crash:
			arbiter.stop()
			mail.clear()
		for id: int in parties:
			(parties[id] as TradeParty).drop()
		if crash:
			(purses[1] as SimPurse).crash()
		(purses[1] as SimPurse).resolve_own()

	func reunite() -> void:
		mail.clear()
		start_host()
		for id: int in purses:
			join(id)
		for id: int in purses:
			for rec: Dictionary in (purses[id] as SimPurse).journal().pending:
				(parties[id] as TradeParty).out.call("query", [rec["tid"], rec["side"]])
		run(1.0)

	## Todo lo que alguien puede usar ahora mismo.
	func wealth() -> Dictionary:
		var out: Dictionary = {"shards": 0}
		for id: int in purses:
			var p: SimPurse = purses[id]
			out["shards"] += p.shards()
			for it: ItemInstance in p.inv().slots:
				if it != null:
					_add(out, it.to_dict())
			for d: Dictionary in p.journal().owed:
				_add(out, d)
		return out

	static func _add(out: Dictionary, d: Dictionary) -> void:
		var key: String = "%s/%s/%d/%d" % [d["id"], d["name"], d["level"], d["look"] if ItemDatabase.get_item_data(d["id"]).max_stack == 1 else 0]
		out[key] = int(out.get(key, 0)) + int(d["qty"])

	func has(id: int, item_id: String) -> int:
		var n: int = 0
		for it: ItemInstance in (purses[id] as SimPurse).inv().slots:
			if it != null and it.base_data.id == item_id:
				n += it.quantity
		return n


static func sword(level: int = 1, rarity: int = GameEnums.ItemRarity.RARE) -> ItemInstance:
	return LootGenerator.create_instance("iron_blade_1h", rarity, level, 1)


static func stack(id: String, qty: int) -> ItemInstance:
	return LootGenerator.create_instance(id, GameEnums.ItemRarity.COMMON, 1, qty)


static func room(peers: Array, a: int, b: int) -> Room:
	var r := Room.new(peers)
	for id: int in peers:
		(r.purses[id] as SimPurse)._shards = 100
		(r.purses[id] as SimPurse).save()
	(r.purses[a] as SimPurse).inv().set_item(5, sword(4))
	(r.purses[a] as SimPurse).inv().set_item(6, stack("potion_hp", 5))
	(r.purses[b] as SimPurse).inv().set_item(0, LootGenerator.create_instance("greatsword_2h", GameEnums.ItemRarity.UNIQUE, 6, 1))
	(r.purses[b] as SimPurse).inv().set_item(9, stack("potion_mana", 4))
	for id: int in peers:
		(r.purses[id] as SimPurse).save()
	return r


static func open(r: Room, a: int, b: int) -> void:
	r.parties[a].out.call("ask", [b])
	r.run(0.3)
	r.parties[b].out.call("answer", [a, true])
	r.run(0.3)


static func fill(r: Room, a: int, b: int) -> void:
	var pa: TradeParty = r.parties[a]
	var pb: TradeParty = r.parties[b]
	pa.offer(pa.purse.inv().get_item(5))
	pa.offer(pa.purse.inv().get_item(6), 2)
	pa.set_shards(30)
	pb.offer(pb.purse.inv().get_item(0))


static func play(r: Room, a: int, b: int, stop_at: int) -> bool:
	r.parties[a].out.call("ask", [b])
	if r.run(1.0, stop_at):
		return true
	r.parties[b].out.call("answer", [a, true])
	if r.run(1.0, stop_at):
		return true
	fill(r, a, b)
	if r.run(3.5, stop_at):
		return true
	r.parties[a].set_accepted(true)
	r.parties[b].set_accepted(true)
	return r.run(4.0, stop_at)


static func never_more(now: Dictionary, before: Dictionary) -> bool:
	for key: String in now:
		if int(now[key]) > int(before.get(key, 0)):
			return false
	return true


## Corta la conexión tras cada mensaje, de todas las formas posibles.
static func cuts(pair: Array, hows: Array, check: Callable) -> void:
	var problems: Array[String] = []
	var kinds: Dictionary = {"cerrado": 0, "anulado": 0, "en duda": 0}
	for how: String in hows:
		for victim: int in ([2, 3] if pair == [2, 3] else [2]):
			for lag: float in [0.0, 0.07, 0.4]:
				for n: int in range(1, 60):
					var r: Room = room([1, 2, 3], pair[0], pair[1])
					r.lag = lag
					var before: Dictionary = r.wealth()
					var hit: bool = play(r, pair[0], pair[1], n)
					if not hit:
						break
					match how:
						"corte":
							r.cut(victim, false)
						"cierre brusco":
							r.cut(victim, true)
						"anfitrión fuera":
							r.host_down(false)
						"anfitrión muerto":
							r.host_down(true)
					if how in ["corte", "cierre brusco"]:
						r.run(VOTE_AND_MORE)
					var tag: String = "%s %s %d lag %.2f mensaje %d" % [pair, how, victim, lag, n]
					if not never_more(r.wealth(), before):
						problems.append("de más: " + tag)
					var doubt: bool = r.purses.values().any(func(p: SimPurse) -> bool: return not p.journal().pending.is_empty())
					r.reunite()
					if r.wealth() != before or r.purses.values().any(func(p: SimPurse) -> bool: return not p.journal().pending.is_empty()):
						problems.append("no cuadra al volver: " + tag)
					var moved: bool = r.has(pair[1], "iron_blade_1h") == 1
					if moved != (r.has(pair[0], "greatsword_2h") == 1) or moved != (r.purses[pair[0]].shards() == 70):
						problems.append("a medias: " + tag)
					kinds["cerrado" if moved else "anulado"] += 1
					if doubt:
						kinds["en duda"] += 1
	check.call(problems.is_empty(), "%s %s: ningún corte duplica ni pierde (%d fallos: %s)" % [pair, hows, problems.size(), problems.slice(0, 4)])
	check.call(kinds["cerrado"] > 0 and kinds["anulado"] > 0 and kinds["en duda"] > 0, "%s %s: los cortes cubren los tres finales %s" % [pair, hows, kinds])
