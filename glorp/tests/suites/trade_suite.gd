extends RefCounted
## Comercio: motor con dos extremos simulados, mensajes maliciosos, nivel requerido y
## ventana. Los cortes están en trade_cuts_*_suite; la sala real, en net_trade_suite.

var _check: Callable
var _tree: SceneTree


const Room = preload("res://tests/tools/trade_sim.gd").Room
const SimPurse = preload("res://tests/tools/trade_sim.gd").SimPurse
const Sim = preload("res://tests/tools/trade_sim.gd")


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_test_items()
	_test_bizarre()
	_test_journal()
	_test_happy()
	_test_reserve_and_hold()
	_test_requests()
	_test_no_room()
	_test_hostile()
	_test_level_rule()
	await _test_window()


# --- Objetos ------------------------------------------------------------------------

# Los valores y no el texto: un 14,5 % justo se escribe 14 o 15 según el último bit del float.
func _same_worth(a: ItemInstance, b: ItemInstance) -> bool:
	if a.get_tooltip_lines().size() != b.get_tooltip_lines().size() or a.affixes.size() != b.affixes.size():
		return false
	for i: int in range(a.affixes.size()):
		var mine: Dictionary = a.affixes[i].bonuses.to_dict()
		var other: Dictionary = b.affixes[i].bonuses.to_dict()
		if mine.size() != other.size():
			return false
		for key: Variant in mine:
			if not other.has(key) or absf(float(mine[key]) - float(other[key])) > 0.0001:
				return false
	return true


func _test_items() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bad: Dictionary = {}
	var unstable: int = 0
	for i: int in range(1500):
		var it: ItemInstance = LootGenerator.generate_item(1 + i % 45, [-1, 1, 2, 3][i % 4], rng, {}, 6)
		var d: Dictionary = TradeItem.of(it, 1)
		if d.is_empty():
			bad[it.base_data.id + "/" + str(it.rarity)] = true
			continue
		var stored: Dictionary = JSON.parse_string(JSON.stringify(it.to_dict(), "", false, true))
		if TradeItem.clean(d) != d or TradeItem.of(ItemInstance.from_dict(stored), 1) != d or TradeItem.of(TradeItem.build(d), 1) != d:
			unstable += 1
		if not _same_worth(TradeItem.build(d), it):
			unstable += 1
	for base: ItemData in ItemDatabase.get_equippable_pool():
		for rarity: int in range(4):
			if TradeItem.of(LootGenerator.create_instance(base.id, rarity, 9, 1), 1).is_empty():
				bad[base.id + "/" + str(rarity)] = true
	_check.call(bad.is_empty(), "Todo lo que genera el juego se puede comerciar (%s)" % str(bad.keys().slice(0, 6)))
	_check.call(unstable == 0, "La forma canónica no cambia al viajar ni al guardarse (%d)" % unstable)
	_check.call(TradeItem.why_not(Sim.stack("glorp_shard", 3)) != "" and TradeItem.of(Sim.stack("glorp_shard", 3), 1).is_empty(), "Las Esquirlas-objeto no se ofrecen")
	var q := ItemData.new()
	q.id = "encargo_de_prueba"
	q.quest = true
	var qi := ItemInstance.new()
	qi.base_data = q
	_check.call(TradeItem.why_not(qi).contains("encargo"), "Los objetos de encargo no se ofrecen")

	var good: Dictionary = TradeItem.of(Sim.sword(5), 1)
	var tricks: Dictionary = {
		"id falso": {"id": "no_existe"}, "id raro": {"id": 7}, "rareza 9": {"rarity": 9}, "rareza texto": {"rarity": "2"}, "nivel 0": {"level": 0},
		"nivel enorme": {"level": 99999}, "nivel NaN": {"level": NAN}, "cantidad 0": {"qty": 0}, "cantidad 50": {"qty": 50}, "cantidad -1": {"qty": -1},
		"cantidad 1.5": {"qty": 1.5}, "afijos texto": {"affixes": "x"}, "común con afijos": {"rarity": 0}, "esquirla": {"id": "glorp_shard", "affixes": []},
	}
	for label: String in tricks:
		var d: Dictionary = good.duplicate(true)
		d.merge(tricks[label], true)
		_check.call(TradeItem.clean(d).is_empty(), "Objeto rechazado: " + label)
	for hack: Array in [["strength", 9999], ["strength", INF], ["flat_hp", NAN], ["inventado", 1.0], [3, 1.0], ["script", 1.0]]:
		var d: Dictionary = good.duplicate(true)
		d["affixes"] = [{"id": "prefix_brutal", "bonuses": {hack[0]: hack[1]}}]
		_check.call(TradeItem.clean(d).is_empty(), "Bono rechazado: %s = %s" % hack)
	var many: Dictionary = good.duplicate(true)
	many["affixes"] = [good["affixes"][0], good["affixes"][0]]
	_check.call(TradeItem.clean(many).is_empty(), "Un afijo repetido se rechaza")
	many["affixes"] = [{"id": "unique_affix", "bonuses": {"strength": 1}}]
	_check.call(TradeItem.clean(many).is_empty(), "Un afijo de único en un raro se rechaza")
	var loud: Dictionary = good.duplicate(true)
	loud["name"] = "\u202E" + "A\n".repeat(500)
	loud["affixes"][0]["name"] = "mentira"
	loud["affixes"][0]["text"] = "x".repeat(9999)
	loud["unique"] = "efecto falso"
	var calm: Dictionary = TradeItem.clean(loud)
	_check.call((calm["name"] as String).length() <= TradeItem.NAME_MAX and not (calm["name"] as String).contains("\n") and calm["affixes"][0]["name"] == good["affixes"][0]["name"] and calm["affixes"][0]["text"] == good["affixes"][0]["text"] and calm["unique"] == "", "Los textos ajenos se recortan o se rehacen con el catálogo")
	_check.call(TradeItem.clean_list([good, null], 10) == null and TradeItem.clean_list("x", 10) == null and TradeItem.clean_list([good, good], 1) == null, "Una lista con algo malo o demasiado larga se rechaza entera")


## Lo del mercado bizarro lleva bonos propios: también se comercia, y la pega no se puede rebajar.
func _test_bizarre() -> void:
	var refused: Array = []
	var inflated: int = 0
	for level: int in [1, 5, 12, 30]:
		for id: String in BizarreMarket.EXCLUSIVE_GEAR_IDS + BizarreMarket.EXCLUSIVE_CONSUMABLE_IDS:
			var it: ItemInstance = BizarreMarket.create_exclusive_item(id, level)
			var sent: Dictionary = TradeItem.of(it, 1)
			var saved: Dictionary = JSON.parse_string(JSON.stringify(it.to_dict()))
			if sent.is_empty() or not _same_worth(it, TradeItem.build(sent)) or TradeItem.clean(saved) != sent:
				refused.append("%s %d" % [id, level])
			elif not it.affixes.is_empty():
				var fake: Dictionary = sent.duplicate(true)
				for key: String in fake["affixes"][0]["bonuses"]:
					fake["affixes"][0]["bonuses"][key] *= 2
				inflated += int(not TradeItem.clean(fake).is_empty())
	_check.call(refused.is_empty(), "Todo lo exclusivo del mercado bizarro se comercia (%s)" % [refused])
	_check.call(inflated == 0, "Un exclusivo con los bonos hinchados se rechaza")
	var seen: int = 0
	var bad: int = 0
	var market := BizarreMarket.new()
	for i: int in range(140): # el saldo sale en la mitad de las tandas
		market.reset(1000 + i)
		market._roll_offers()
		for o: BizarreMarket.Offer in market.offers:
			if o.kind != BizarreMarket.Kind.CURSED_BARGAIN:
				continue
			seen += 1
			var sent: Dictionary = TradeItem.of(o.item, 1)
			if sent.is_empty() or not _same_worth(o.item, TradeItem.build(sent)):
				bad += 1
				continue
			for wrong: Variant in [-1.0, 0.0, 50.0, "x", [], NAN]:
				var fake: Dictionary = sent.duplicate(true)
				var bonuses: Dictionary = fake["affixes"][-1]["bonuses"]
				bonuses[bonuses.keys()[0]] = wrong
				bad += int(not TradeItem.clean(fake).is_empty())
	_check.call(seen >= 50 and bad == 0, "Las piezas de saldo se comercian con su pega entera, nunca rebajada (%d vistas, %d mal)" % [seen, bad])


func _test_journal() -> void:
	var j := TradeJournal.new()
	var tids: Array[String] = []
	for i: int in range(TradeJournal.KEEP + 5):
		tids.append(j.new_deal())
		j.record(tids[i])
	var never: String = j.new_deal()
	_check.call(j.verdict(tids[-1]) == "commit" and j.verdict(never) == "abort" and j.verdict(tids[0]) == "unknown" and j.verdict("otro-1-aa") == "unknown", "El diario distingue cerrado, anulado y olvidado")
	var k := TradeJournal.new()
	k.load_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	_check.call(k.verdict(tids[-1]) == "commit" and k.verdict(tids[0]) == "unknown" and k.key_for(never, 1) == j.key_for(never, 1), "El diario sobrevive al guardado")
	var junk := TradeJournal.new()
	junk.load_dict({"uid": 3, "secret": [], "seq": "x", "closed": 5, "pending": [1, {}, {"tid": "a", "key": "b", "give": [1, {"affixes": "x"}, {"affixes": [2]}], "get": 7}], "owed": {"a": 1}})
	_check.call(junk.uid.length() == 16 and junk.pending.size() == 1 and junk.pending[0]["give"] == [] and junk.owed.is_empty(), "Un diario corrupto no rompe la carga")
	var before: Dictionary = GameState.to_dict()
	_check.call(before.has("trades"), "El diario va en la partida")
	var old: Dictionary = before.duplicate(true)
	old.erase("trades")
	GameState.load_dict(old)
	_check.call(GameState.trades.pending.is_empty() and GameState.trades.uid != "", "Una partida antigua carga sin diario")
	GameState.load_dict(before)
	_check.call(GameState.trades.uid == before["trades"]["uid"], "El diario se recupera con la partida")


# --- Motor --------------------------------------------------------------------------

func _test_happy() -> void:
	for pair: Array in [[1, 2], [2, 1], [2, 3]]:
		var a: int = pair[0]
		var b: int = pair[1]
		var r: Room = Sim.room([1, 2, 3], a, b)
		var before: Dictionary = r.wealth()
		Sim.open(r, a, b)
		var pa: TradeParty = r.parties[a]
		var pb: TradeParty = r.parties[b]
		_check.call(pa.state == TradeParty.State.OPEN and pb.state == TradeParty.State.OPEN and pa.partner == b and pb.partner == a, "%s: se abre el trato" % [pair])
		Sim.fill(r, a, b)
		r.run(0.4)
		_check.call(pb.their_items.size() == 2 and pb.their_shards == 30 and int(pb.their_items[1]["qty"]) == 2 and pa.their_items.size() == 1, "%s: cada uno ve la oferta del otro" % [pair])
		_check.call(r.wealth() == before, "%s: ofrecer no mueve nada" % [pair])
		r.run(1.6)
		pa.set_accepted(true)
		r.run(0.3)
		_check.call(pb.their_ok and not pb.my_ok and pa.is_busy(), "%s: se ve que el otro ha aceptado" % [pair])
		pb.set_accepted(true)
		r.run(0.5)
		_check.call(r.log.size() == 2 and r.log.all(func(e: Array) -> bool: return e[1]), "%s: el trato se cierra en los dos (%s)" % [pair, r.log])
		_check.call(r.has(b, "iron_blade_1h") == 1 and r.has(b, "potion_hp") == 2 and r.has(a, "potion_hp") == 3 and r.has(a, "greatsword_2h") == 1 and r.purses[a].shards() == 70 and r.purses[b].shards() == 130, "%s: cada uno recibe lo acordado" % [pair])
		_check.call(r.wealth() == before and r.purses[a].journal().pending.is_empty() and r.purses[b].journal().pending.is_empty(), "%s: el total no cambia" % [pair])
		var saved: Dictionary = r.wealth()
		for id: int in [1, 2, 3]:
			r.purses[id].crash()
		_check.call(r.wealth() == saved, "%s: queda guardado al momento" % [pair])


func _test_reserve_and_hold() -> void:
	var r: Room = Sim.room([1, 2], 1, 2)
	Sim.open(r, 1, 2)
	var pa: TradeParty = r.parties[1]
	var pb: TradeParty = r.parties[2]
	_check.call(not pa.can_accept(), "Un trato vacío no se acepta")
	var pots: ItemInstance = pa.purse.inv().get_item(6)
	_check.call(pa.offer(pots, 3) == "" and pa.offer(pots) == "" and pa.stakes.size() == 1 and pa.offered(pots) == 5 and pa.offer(pots) != "", "No se ofrece dos veces lo mismo")
	_check.call(r.purses[1].locked == {pots.uid: 5}, "Lo ofrecido queda reservado")
	pa.withdraw(0, 2)
	_check.call(pa.offered(pots) == 3, "Se retira parte de una pila")
	pa.set_shards(5000)
	_check.call(pa.my_shards == 100, "No se ofrecen más Esquirlas de las que hay")
	pa.set_accepted(true)
	_check.call(not pa.my_ok, "Recién cambiado no se puede aceptar")
	r.run(2.0)
	pa.set_accepted(true)
	r.run(0.3)
	_check.call(pb.their_ok, "El otro ve mi «Aceptar»")
	pb.offer(pb.purse.inv().get_item(9), 1)
	_check.call(not pb.my_ok and not pb.their_ok and pb.hold > 1.4, "Cambiar retira los dos «Aceptar» en mi pantalla")
	r.run(0.3)
	_check.call(not pa.my_ok and not pa.their_ok and pa.hold > 1.0 and pa.is_busy(), "Y en la del otro, con espera")
	# Un cliente trucado que acepta sin esperar o una versión vieja
	r.mail.append([r.now, 0, 1, "accept", [pa.tid, pa._rev, pa._digest()]])
	r.mail.append([r.now, 0, 2, "accept", [pa.tid, pa._rev - 1, pa._digest()]])
	r.run(0.2)
	_check.call(not pa.my_ok and not pb.their_ok and not pa.their_ok, "El árbitro tampoco deja aceptar antes de tiempo")
	# Lo ofrecido desaparece por otra vía
	pa.purse.inv().set_item(6, null)
	pa.recheck()
	_check.call(pa.stakes.is_empty(), "Lo que ya no está sale de la oferta")
	r.dist = 400.0
	r.run(0.5)
	_check.call(not pa.is_busy() and r.log[-1][2] == "far" and r.purses[1].locked.is_empty(), "Alejarse cancela y libera lo reservado")
	# Cambiar en el mismo instante en que se cruzan los dos «Aceptar»
	r = Sim.room([1, 2], 1, 2)
	var before: Dictionary = r.wealth()
	Sim.open(r, 1, 2)
	Sim.fill(r, 1, 2)
	r.run(2.0)
	r.parties[1].set_accepted(true)
	r.parties[2].set_accepted(true)
	r.parties[2].withdraw(0)
	r.run(1.0)
	_check.call(r.log.size() == 2 and r.log.all(func(e: Array) -> bool: return not e[1]) and r.wealth() == before, "Arrepentirse a la vez que el otro acepta nunca cierra la versión vieja")


func _test_requests() -> void:
	var r: Room = Sim.room([1, 2, 3], 1, 2)
	var got: Array = []
	var real: Callable = r.arbiter.out
	r.arbiter.out = func(to: int, kind: String, args: Array) -> void:
		got.append([to, kind, args])
		real.call(to, kind, args)
	for i: int in range(200):
		r.arbiter.handle(2, "ask", [3])
	_check.call(got.filter(func(m: Array) -> bool: return m[1] == "asked").size() == 1, "Insistir no llena al otro de avisos")
	r.arbiter.handle(3, "answer", [2, false])
	got.clear()
	for i: int in range(100):
		r.run(0.1)
		r.arbiter.handle(2, "ask", [3 if i % 2 == 0 else 1])
	_check.call(got.filter(func(m: Array) -> bool: return m[1] == "asked").size() <= 3, "Tras un «no», o saltando de uno a otro, hay que esperar (%d avisos en 10 s)" % got.filter(func(m: Array) -> bool: return m[1] == "asked").size())
	r.run(30.0)
	got.clear()
	r.arbiter.handle(2, "ask", [3])
	r.run(16.0)
	_check.call(got.any(func(m: Array) -> bool: return m[0] == 3 and m[1] == "ask_gone") and got.any(func(m: Array) -> bool: return m[0] == 2 and m[2][1] == "expired"), "Una petición sin respuesta caduca sola")
	r.run(30.0)
	r.arbiter.handle(2, "ask", [3])
	r.arbiter.handle(3, "ask", [2])
	r.run(0.2)
	_check.call(r.parties[2].is_busy() and r.parties[3].is_busy(), "Si los dos se lo piden, se abre")
	got.clear()
	r.arbiter.handle(1, "ask", [2])
	_check.call(got == [[1, "reply", [2, "busy"]]], "A quien ya comercia no se le molesta")
	r.dist = -2.0
	r.run(0.5)
	_check.call(r.log[-1][2] == "down", "Caer cancela el trato")
	got.clear()
	r.arbiter.handle(1, "ask", [2])
	_check.call(got == [[1, "reply", [2, "down"]]], "Con alguien caído no se abre")


func _test_no_room() -> void:
	var r: Room = Sim.room([1, 2], 1, 2)
	var tight: SimPurse = r.purses[2]
	for i: int in range(Inventory.CAPACITY):
		if tight.inv().get_item(i) == null:
			tight.inv().set_item(i, Sim.sword())
	Sim.open(r, 1, 2)
	var pa: TradeParty = r.parties[1]
	var pb: TradeParty = r.parties[2]
	pa.offer(pa.purse.inv().get_item(5))
	pa.offer(pa.purse.inv().get_item(6))
	r.run(2.0)
	_check.call(not pb.room and not pb.can_accept(), "Sin sitio no se puede aceptar")
	pb.offer(tight.inv().get_item(0))
	pb.offer(tight.inv().get_item(9))
	r.run(2.0)
	_check.call(pb.room and pb.can_accept(), "Cuentan los huecos que deja lo que entrego")
	var before: Dictionary = r.wealth()
	# El hueco se llena justo entre aceptar y confirmar
	pb.withdraw(1)
	r.run(2.0)
	_check.call(not pb.room, "Al retirar algo vuelve a faltar sitio")
	pb.offer(tight.inv().get_item(9))
	r.run(2.0)
	pa.set_accepted(true)
	pb.set_accepted(true)
	r.run(0.02)
	tight.inv().get_item(9).quantity += 1 # recogió otra poción del mismo montón: ya no libera el hueco
	before["potion_mana/%s/1/0" % ItemDatabase.get_item_data("potion_mana").display_name] += 1
	r.run(1.0)
	_check.call(r.log.size() == 2 and r.log.all(func(e: Array) -> bool: return not e[1] and e[2] == "room") and r.wealth() == before, "Si al confirmar ya no cabe, se anula sin perder nada (%s)" % [r.log])
	# Con el disco roto tampoco
	for who: int in [1, 2]:
		var s: Room = Sim.room([1, 2], 1, 2)
		var all: Dictionary = s.wealth()
		Sim.open(s, 1, 2)
		Sim.fill(s, 1, 2)
		s.run(2.0)
		s.parties[1].set_accepted(true)
		s.parties[2].set_accepted(true)
		s.purses[who].broken = true
		s.run(1.0)
		_check.call(s.log.size() == 2 and s.log.all(func(e: Array) -> bool: return e[2] == "save") and s.wealth() == all, "Sin poder guardar (%d) el trato se anula" % who)


func _test_hostile() -> void:
	var r: Room = Sim.room([1, 2, 3], 1, 2)
	var before: Dictionary = r.wealth()
	Sim.open(r, 1, 2)
	var pa: TradeParty = r.parties[1]
	var tid: String = pa.tid
	var good: Dictionary = TradeItem.of(Sim.sword(), 1)
	for m: Array in [["offer", []], ["offer", [tid, "x", 1]], ["offer", [tid, [], 1.5]], ["offer", [5, [], 1]], ["accept", [tid, "1", ""]], ["vote", [tid]], ["cancel", []], ["", []], ["done", [tid]],
			["ask", ["1"]], ["ask", [2]], ["ask", [999]], ["answer", [1, 1]], ["query", [tid, "x"]], ["query", ["x".repeat(5000), 1]], ["vote", ["x", true, ""]]]:
		r.arbiter.handle(2, m[0], m[1])
	r.run(0.2)
	_check.call(pa.is_busy(), "La basura no tira el trato")
	for m: Array in [["offer", [tid, [good], 5]], ["accept", [tid, 1, ""]], ["vote", [tid, true, ""]], ["cancel", [tid]], ["unaccept", [tid]]]:
		r.arbiter.handle(3, m[0], m[1])
	r.run(0.2)
	_check.call(pa.is_busy() and pa.their_items.is_empty() and pa.their_shards == 0, "Un tercero no toca un trato ajeno")
	r.arbiter.handle(2, "vote", [tid, true, ""])
	r.run(0.2)
	_check.call(pa.is_busy() and r.wealth() == before, "Votar antes de tiempo no cierra nada")
	# El árbitro trucado: pide cerrar algo que no acepté, o lo da por cerrado
	pa.offer(pa.purse.inv().get_item(5))
	r.run(2.0)
	pa.handle("prepare", [tid, pa._digest()])
	_check.call(pa.state == TradeParty.State.OPEN and r.purses[1].journal().pending.is_empty(), "No aparto nada que no haya aceptado")
	pa.handle("done", [tid])
	_check.call(r.wealth() == before, "Un «hecho» sin haber votado no mueve nada")
	r.run(0.3)
	r = Sim.room([1, 2], 1, 2)
	Sim.open(r, 1, 2)
	pa = r.parties[1]
	r.parties[2].offer(r.purses[2].inv().get_item(0))
	r.run(2.0)
	pa.set_accepted(true)
	pa.handle("prepare", [pa.tid, "otro resumen"])
	_check.call(pa.state == TradeParty.State.OPEN and r.purses[1].journal().pending.is_empty(), "Con otro resumen tampoco")
	r.arbiter.handle(2, "offer", [pa.tid, [{"id": "iron_blade_1h", "rarity": 3, "level": 1, "qty": 1, "affixes": [{"id": "prefix_brutal", "bonuses": {"strength": 5000}}]}], 0])
	r.run(0.3)
	_check.call(not pa.is_busy() and r.log[-1][2] == "invalid", "Un objeto imposible anula el trato")
	Sim.open(r, 1, 2)
	r.run(10.0)
	Sim.open(r, 1, 2)
	pa = r.parties[1]
	_check.call(pa.is_busy(), "Se puede volver a empezar")
	pa.handle("state", [pa.tid, 9, [], 0, [{"id": "x"}], 0, false, false])
	_check.call(not pa.is_busy(), "Tampoco se cree un objeto imposible si lo manda el anfitrión")
	# El anfitrión enseña una oferta mía distinta de la real
	r.run(20.0)
	Sim.open(r, 1, 2)
	pa.offer(pa.purse.inv().get_item(5))
	r.run(2.0)
	pa.handle("state", [pa.tid, 50, [TradeItem.of(Sim.sword(), 1)], 0, [], 0, false, true])
	pa.tick(1.6)
	_check.call(not pa.can_accept(), "Si el árbitro no tiene mi oferta real, no puedo aceptar")
	# Preguntas y respuestas falsas sobre un trato en duda
	var p := SimPurse.new()
	p._shards = 10
	p.set_aside({"tid": "aa-1-bb", "key": "clave", "side": 0, "partner": "X", "give": [], "give_shards": 10, "get": [], "get_shards": 50}, [] as Array[Dictionary])
	_check.call(p.shards() == 0 and not p.resolve("aa-1-bb", "commit", "mala") and not p.resolve("aa-1-bb", "quizá", "clave") and p.shards() == 0, "Sin la contraseña del árbitro no hay veredicto")
	_check.call(p.resolve("aa-1-bb", "commit", "clave") and p.shards() == 50 and not p.resolve("aa-1-bb", "commit", "clave") and p.shards() == 50, "Un veredicto se aplica una sola vez")
	# Lo ganado que no cabe espera
	for i: int in range(Inventory.CAPACITY):
		p.inv().set_item(i, Sim.sword())
	p.set_aside({"tid": "aa-2-bb", "key": "c", "side": 0, "partner": "X", "give": [], "give_shards": 0, "get": [good], "get_shards": 0}, [] as Array[Dictionary])
	p.resolve("aa-2-bb", "commit", "c")
	_check.call(p.journal().owed.size() == 1 and not p.deliver_owed(), "Lo que no cabe queda apuntado")
	p.inv().set_item(3, null)
	_check.call(p.deliver_owed() and p.journal().owed.is_empty() and p.inv().get_item(3) != null, "Y llega al hacer sitio")


# --- Nivel requerido ----------------------------------------------------------------

func _test_level_rule() -> void:
	GameState.start_new_run(5)
	var eq: Equipment = GameState.equipment
	var inv: Inventory = GameState.inventory
	var main: int = GameEnums.EquipSlot.MAIN_HAND
	var off: int = GameEnums.EquipSlot.OFF_HAND
	var high: ItemInstance = Sim.sword(8)
	inv.set_item(10, high)
	var worn: ItemInstance = eq.get_item(main)
	var refused: bool = not bool(GameState.equip_from_inventory(10)["ok"]) and not bool(GameState.equip_from_inventory(10, off)["ok"])
	for to: int in [main, off]:
		refused = refused and not bool(ItemMover.move(inv, eq, Vector2i(0, 10), Vector2i(1, to))["ok"])
		refused = refused and not bool(ItemMover.move(inv, eq, Vector2i(1, to), Vector2i(0, 10))["ok"])
	_check.call(refused and eq.get_item(main) == worn and inv.get_item(10) == high, "Ningún camino equipa un arma de nivel superior")
	# Partida antigua que ya la llevaba puesta
	eq.slots[main] = high
	inv.set_item(10, null)
	GameState.load_dict(JSON.parse_string(JSON.stringify(GameState.to_dict(), "", false, true)))
	eq = GameState.equipment
	inv = GameState.inventory
	_check.call(eq.get_item(main) != null and eq.get_item(main).item_level == 8 and eq.wearer_level == 1, "Quien ya la llevaba puesta la conserva")
	eq.slots[off] = null
	_check.call(bool(ItemMover.move(inv, eq, Vector2i(1, main), Vector2i(1, off))["ok"]), "Y puede cambiarla de mano")
	_check.call(GameState.unequip_to_inventory(off), "Se la puede quitar")
	var at: int = inv.slots.find_custom(func(i: Variant) -> bool: return i != null and (i as ItemInstance).item_level == 8)
	_check.call(not bool(GameState.equip_from_inventory(at)["ok"]), "Pero no volver a ponérsela sin nivel")
	GameState.level = 8
	_check.call(bool(GameState.equip_from_inventory(at)["ok"]), "Con el nivel, sí")
	GameState.start_new_run(5)
	var pots: ItemInstance = GameState.inventory.get_item(0)
	GameState.reserved = {pots.uid: 2}
	_check.call(GameState.use_consumable_from_inventory(0) and not GameState.use_consumable_from_inventory(0) and pots.quantity == 2, "De una pila ofrecida solo se bebe lo que sobra")
	GameState.reserved = {GameState.inventory.get_item(2).uid: 1}
	_check.call(not bool(GameState.equip_from_inventory(2)["ok"]), "Lo ofrecido no se equipa")
	GameState.reserved = {}


# --- Ventana ------------------------------------------------------------------------

func _click(panel: TradePanel, cell: Dictionary, button: int = MOUSE_BUTTON_LEFT) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button as MouseButton
		e.pressed = down
		e.position = Vector2(10.0, 10.0)
		(cell["panel"] as Panel).gui_input.emit(e)


func _test_window() -> void:
	GameState.start_new_run(5)
	var tip := ItemTooltip.new()
	_tree.root.add_child(tip)
	var party := TradeParty.new()
	party.purse = NetTrade.GameTradePurse.new()
	party.partner_name = "Ana"
	var sent: Array = []
	party.out = func(kind: String, args: Array) -> void: sent.append([kind, args])
	var panel := TradePanel.new()
	panel.party = party
	panel.tooltip_ref = tip
	_tree.root.add_child(panel)
	party.handle("open", ["t-1-a", 0, "k", 2])
	panel.open_panel()
	await _tree.process_frame
	_check.call(panel.visible and panel._accept.disabled, "La ventana se abre con «Aceptar» inactivo")
	_click(panel, panel._bag[0])
	_check.call(party.stakes.size() == 1 and party.stakes[0]["qty"] == 3 and GameState.reserved.size() == 1, "Un clic ofrece la pila")
	_click(panel, panel._sides[0]["cells"][0], MOUSE_BUTTON_RIGHT)
	_check.call(party.stakes[0]["qty"] == 2, "Clic derecho retira una unidad")
	_click(panel, panel._bag[3])
	_check.call(party.stakes.size() == 1, "Las Esquirlas-objeto no entran")
	panel._on_shard_step(10)
	_check.call(party.my_shards == 10 and panel._shard_edit.text == "10", "Se ofrecen Esquirlas con los botones")
	panel._shard_edit.text = "9a99"
	panel._on_shards_typed("9a99")
	_check.call(party.my_shards == 25 and panel._shard_edit.text == "25", "El campo solo admite cifras y lo que tienes")
	party.tick(0.2)
	var axe: Dictionary = TradeItem.of(LootGenerator.create_instance("war_axe_orc_2h", GameEnums.ItemRarity.RARE, 9, 1), 1)
	party.handle("state", ["t-1-a", 2, sent[-1][1][1], 25, [axe], 7, false, false])
	_check.call(panel._fresh.has(0) and panel._fresh_shards and panel._warn.text.contains("nivel 9") and (panel._sides[1]["cells"][0]["tag"] as Label).text == "Nv9", "Lo nuevo se resalta y avisa del nivel (%s)" % panel._warn.text)
	_check.call(panel._accept.disabled, "Tras un cambio, «Aceptar» espera")
	panel._show_tip(Vector2i(TradePanel.Zone.THEIRS, 0))
	var told: Array = tip._card.find_children("*", "Label", true, false).map(func(n: Node) -> String: return (n as Label).text)
	_check.call(told.has("No te sirve") and told.any(func(l: String) -> bool: return l.begins_with("Nivel 9 (tienes 1)")) and told.any(func(l: String) -> bool: return l.begins_with("En lugar de")), "La ficha dice el nivel y compara con lo puesto (%s)" % str(told))
	party.tick(1.6)
	await _tree.process_frame
	_check.call(not panel._accept.disabled, "Pasada la espera se puede aceptar")
	panel._accept.pressed.emit()
	_check.call(party.my_ok and sent[-1][0] == "accept", "Aceptar manda la versión vista")
	party.handle("state", ["t-1-a", 2, sent[-2][1][1], 25, [axe], 7, true, true])
	_check.call((panel._sides[1]["status"] as Label).text == "Ha aceptado", "Se ve que el otro ha aceptado")
	panel.close_panel()
	_check.call(not panel.visible and not party.is_busy() and sent[-1][0] == "cancel" and GameState.reserved.is_empty(), "Cerrar la ventana cancela y libera")
	panel.free()
	tip.free()
	await _tree.process_frame
