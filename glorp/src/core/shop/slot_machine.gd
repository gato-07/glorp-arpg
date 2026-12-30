class_name SlotMachine
extends RefCounted
## Tragaperras de Bibb: tres rodillos independientes de 60 paradas, todas igual de probables.
## Lo que se paga sale solo de la tira; `odds()` recorre todas las combinaciones y da cifras exactas.
## Las tiras de las tres apuestas solo cambian polillas por bolsas, y la polilla no paga nada:
## por eso el retorno en Esquirlas es el mismo y solo sube la probabilidad del premio gordo.

enum Sym { MOTH, FLASK, SCREW, TOOTH, EYE, SHARD, BAG }

const NAMES: Array[String] = ["Polilla", "Frasco", "Tornillo", "Diente", "Ojo", "Esquirla", "Bolsa de Bibb"]
## Nombre de cada dibujo en SlotMachineArt.
const ART: Array[String] = ["moth", "flask", "screw", "tooth", "eye", "shard", "bag"]
const REELS: int = 3
const STOPS: int = 60
## Paradas por rodillo. Las que faltan hasta 60 se reparten entre polillas y bolsas.
const WEIGHTS: Dictionary = {Sym.FLASK: 15, Sym.SCREW: 13, Sym.TOOTH: 10, Sym.EYE: 9, Sym.SHARD: 4}
## Bolsas por rodillo según la apuesta: (3/60)³ = 1/8000, (4/60)³ = 1/3375, (5/60)³ = 1/1728.
const BAGS: Array[int] = [3, 4, 5]
## Apuestas a nivel 1; suben con Economy.
const BETS: Array[float] = [25.0, 60.0, 120.0]
## Veces la apuesta. Las parejas valen en cualquier orden.
const TRIPLES: Dictionary = {Sym.FLASK: 5, Sym.SCREW: 8, Sym.TOOTH: 15, Sym.EYE: 25, Sym.SHARD: 50}
const PAIRS: Dictionary = {Sym.FLASK: 1, Sym.SCREW: 3}

static var _strips: Array[PackedInt32Array] = []
static var _odds: Array[Dictionary] = []


static func price(bet: int, level: int) -> int:
	return Economy.price(BETS[clampi(bet, 0, BETS.size() - 1)], level)


## Tira de la apuesta: el símbolo de cada una de las 60 paradas, en orden.
static func strip(bet: int) -> PackedInt32Array:
	if _strips.is_empty():
		for i: int in range(BETS.size()):
			_strips.append(_build_strip(BAGS[i]))
	return _strips[clampi(bet, 0, BETS.size() - 1)]


static func _build_strip(bags: int) -> PackedInt32Array:
	var rest: int = STOPS
	for sym: int in WEIGHTS:
		rest -= int(WEIGHTS[sym])
	var spots: Array[Vector2] = [] # x = lugar en la tira, y = símbolo
	for sym: int in WEIGHTS:
		for k: int in range(int(WEIGHTS[sym])):
			spots.append(Vector2((float(k) + 0.5) / float(WEIGHTS[sym]) + float(sym) * 0.0007, float(sym)))
	# Las bolsas se reparten entre los huecos sin premio, separadas
	var bag_at: Dictionary = {}
	for i: int in range(bags):
		bag_at[(i * rest) / bags] = true
	for k: int in range(rest):
		spots.append(Vector2((float(k) + 0.5) / float(rest), float(Sym.BAG if bag_at.has(k) else Sym.MOTH)))
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var out := PackedInt32Array()
	for s: Vector2 in spots:
		out.append(int(s.y))
	return out


static func symbols_at(bet: int, stops: Array[int]) -> Array[int]:
	var out: Array[int] = []
	for s: int in stops:
		out.append(strip(bet)[posmod(s, STOPS)])
	return out


static func is_jackpot(symbols: Array[int]) -> bool:
	return symbols.count(Sym.BAG) == REELS


## Veces la apuesta que pagan esos tres símbolos (0 = nada). El premio gordo no paga Esquirlas.
static func multiplier(symbols: Array[int]) -> int:
	for sym: int in TRIPLES:
		if symbols.count(sym) == REELS:
			return int(TRIPLES[sym])
	for sym: int in PAIRS:
		if symbols.count(sym) == 2:
			return int(PAIRS[sym])
	return 0


## Símbolos que forman el premio, para iluminarlos: [true, false, true]...
static func winning(symbols: Array[int]) -> Array[bool]:
	var out: Array[bool] = [false, false, false]
	if not is_jackpot(symbols) and multiplier(symbols) == 0:
		return out
	for i: int in range(REELS):
		out[i] = symbols.count(symbols[i]) >= 2
	return out


## Cifras exactas de una apuesta: recorre las 7×7×7 combinaciones de símbolos con el número de
## paradas de cada uno. Los recuentos son enteros sobre `total` = 60³.
static func odds(bet: int) -> Dictionary:
	if _odds.is_empty():
		for i: int in range(BETS.size()):
			_odds.append(_enumerate(strip(i)))
	return _odds[clampi(bet, 0, BETS.size() - 1)]


static func _enumerate(reel: PackedInt32Array) -> Dictionary:
	var paid: int = 0
	var hits: int = 0
	var jackpots: int = 0
	var ways: Dictionary = {} # multiplicador -> combinaciones
	for a: int in range(Sym.size()):
		for b: int in range(Sym.size()):
			for c: int in range(Sym.size()):
				var n: int = reel.count(a) * reel.count(b) * reel.count(c)
				var row: Array[int] = [a, b, c]
				var mult: int = multiplier(row)
				if is_jackpot(row):
					jackpots += n
				elif mult > 0:
					hits += n
					paid += n * mult
					ways[mult] = int(ways.get(mult, 0)) + n
	var total: int = STOPS * STOPS * STOPS
	return {
		"total": total, "paid": paid, "hits": hits, "jackpots": jackpots, "ways": ways,
		"return": float(paid) / float(total), "hit_rate": float(hits + jackpots) / float(total),
		"jackpot_in": roundi(float(total) / float(jackpots)),
	}


static func roll(rng: RandomNumberGenerator) -> Array[int]:
	var out: Array[int] = []
	for i: int in range(REELS):
		out.append(rng.randi_range(0, STOPS - 1))
	return out


## "" si se puede tirar; si no, "poor" (faltan Esquirlas) o "full" (sin hueco para el premio gordo).
static func why_not(bet: int) -> String:
	if GameState.shards < price(bet, GameState.level):
		return "poor"
	return "full" if GameState.inventory.find_free_slot() == -1 else ""


## Tirada completa: comprueba, cobra, decide, entrega y guarda antes de volver. El panel solo la
## enseña, así que cerrarlo o apagar el juego a media animación no cambia nada.
static func spin(bet: int, rng: RandomNumberGenerator = null) -> Dictionary:
	var r: RandomNumberGenerator = rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	return settle(bet, roll(r), r)


## La parte de `spin` que toca la partida, con las paradas ya decididas.
static func settle(bet: int, stops: Array[int], rng: RandomNumberGenerator) -> Dictionary:
	var why: String = why_not(bet)
	if why != "":
		return {"ok": false, "why": why}
	var cost: int = price(bet, GameState.level)
	var symbols: Array[int] = symbols_at(bet, stops)
	var item: ItemInstance = null
	if is_jackpot(symbols):
		var points: Dictionary = GameState.skill_tree.get_all_tree_points() if GameState.skill_tree != null else {}
		item = LootGenerator.generate_item(GameState.level, GameEnums.ItemRarity.UNIQUE, rng, points, GameState.progress_tier())
		if item == null:
			return {"ok": false, "why": "broken"}
	if not GameState.spend_shards(cost):
		return {"ok": false, "why": "poor"}
	if item != null:
		GameState.add_item_to_inventory(item)
	var mult: int = multiplier(symbols)
	GameState.add_shards(cost * mult)
	if SaveManager.has_current():
		SaveManager.save_current()
	return {"ok": true, "why": "", "bet": bet, "cost": cost, "stops": stops, "symbols": symbols, "mult": mult, "won": cost * mult, "item": item}
