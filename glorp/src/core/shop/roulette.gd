class_name Roulette
extends RefCounted
## Ruleta europea de Bibb: un solo cero, 0-36. Una apuesta es la lista de números que cubre y lo que
## paga sale de cuántos son (36 / cuántos - 1), así que todas devuelven 36/37 exactos.
## Las fichas de la mesa son un diccionario {id de casilla: Esquirlas}; hasta girar no se cobra nada.

const POCKETS: int = 37
## Orden real de la rueda, en el sentido de las agujas del reloj.
const WHEEL: Array[int] = [
	0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10,
	5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26,
]
const REDS: Array[int] = [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
const COLUMNS: int = 12
const ROWS: int = 3
## Nombre de la apuesta según los números que cubre.
const KIND_NAMES: Dictionary = {1: "Pleno", 2: "Caballo", 3: "Calle", 4: "Cuadro", 6: "Seisena"}
const OUTSIDE_NAMES: Dictionary = {
	"d0": "Primera docena", "d1": "Segunda docena", "d2": "Tercera docena",
	"c0": "Primera columna", "c1": "Segunda columna", "c2": "Tercera columna",
	"red": "Rojo", "black": "Negro", "even": "Par", "odd": "Impar", "low": "Falta (1 a 18)", "high": "Pasa (19 a 36)",
}

static var _spots: Dictionary = {}


static func is_red(n: int) -> bool:
	return REDS.has(n)


## "red", "black" o "zero".
static func color_of(n: int) -> String:
	return "zero" if n == 0 else ("red" if is_red(n) else "black")


## Número en la fila (0 = arriba) y la columna (0-11) del tapete.
static func number_at(row: int, col: int) -> int:
	return col * ROWS + ROWS - row


## Identificador de una apuesta de dentro: "4-5-7-8".
static func id_of(numbers: Array[int]) -> String:
	var sorted: Array[int] = numbers.duplicate()
	sorted.sort()
	return "-".join(sorted.map(func(n: int) -> String: return str(n)))


## Todas las casillas del tapete: id -> números que cubre (de menor a mayor).
static func spots() -> Dictionary:
	if _spots.is_empty():
		_spots = _build_spots()
	return _spots


static func _build_spots() -> Dictionary:
	var out: Dictionary = {}
	var add := func(numbers: Array[int]) -> void: out[id_of(numbers)] = numbers
	add.call([0] as Array[int])
	# El cero linda con el 1, el 2 y el 3
	for around: Array in [[0, 1], [0, 2], [0, 3], [0, 1, 2], [0, 2, 3], [0, 1, 2, 3]]:
		var typed: Array[int] = []
		typed.assign(around)
		add.call(typed)
	for col: int in range(COLUMNS):
		var low: int = col * ROWS + 1
		add.call([low, low + 1, low + 2] as Array[int])
		if col < COLUMNS - 1:
			add.call([low, low + 1, low + 2, low + 3, low + 4, low + 5] as Array[int])
		for n: int in range(low, low + ROWS):
			add.call([n] as Array[int])
			if n < low + 2:
				add.call([n, n + 1] as Array[int])
			if col < COLUMNS - 1:
				add.call([n, n + 3] as Array[int])
				if n < low + 2:
					add.call([n, n + 1, n + 3, n + 4] as Array[int])
	for i: int in range(3):
		out["d%d" % i] = _pick(func(n: int) -> bool: return (n - 1) / 12 == i)
		out["c%d" % i] = _pick(func(n: int) -> bool: return (n - 1) % 3 == i)
	out["red"] = _pick(is_red)
	out["black"] = _pick(func(n: int) -> bool: return not is_red(n))
	out["even"] = _pick(func(n: int) -> bool: return n % 2 == 0)
	out["odd"] = _pick(func(n: int) -> bool: return n % 2 == 1)
	out["low"] = _pick(func(n: int) -> bool: return n <= 18)
	out["high"] = _pick(func(n: int) -> bool: return n > 18)
	return out


static func _pick(rule: Callable) -> Array[int]:
	var out: Array[int] = []
	for n: int in range(1, POCKETS):
		if rule.call(n):
			out.append(n)
	return out


static func has_spot(id: String) -> bool:
	return spots().has(id)


static func numbers_of(id: String) -> Array[int]:
	var none: Array[int] = []
	return spots().get(id, none) as Array[int]


## Lo que gana cada Esquirla apostada, además de recuperarse: 35, 17, 11, 8, 5, 2 o 1.
static func payout(id: String) -> int:
	var covered: int = numbers_of(id).size()
	return 0 if covered == 0 else 36 / covered - 1


static func spot_name(id: String) -> String:
	if OUTSIDE_NAMES.has(id):
		return str(OUTSIDE_NAMES[id])
	return "%s %s" % [KIND_NAMES.get(numbers_of(id).size(), ""), id]


## Suma de la mesa; -1 si algo no es una apuesta válida.
static func total(bets: Dictionary) -> int:
	var sum: int = 0
	for id: Variant in bets:
		var amount: Variant = bets[id]
		if not (id is String) or not (amount is int) or not has_spot(id as String):
			return -1
		# Una a una, para que ninguna cifra absurda desborde la suma
		if int(amount) <= 0 or int(amount) > Casino.table_max():
			return -1
		sum += int(amount)
	return sum


## Lo que devuelve la mesa si sale `number`, apuesta acertada incluida.
static func winnings(bets: Dictionary, number: int) -> int:
	var won: int = 0
	for id: String in bets:
		if numbers_of(id).has(number):
			won += int(bets[id]) * (payout(id) + 1)
	return won


## "" si se puede girar; si no, "empty", "bad", "limit" (tope de la mesa) o "poor".
static func why_not(bets: Dictionary) -> String:
	if bets.is_empty():
		return "empty"
	for id: Variant in bets:
		if bets[id] is int and int(bets[id]) > Casino.table_max():
			return "limit"
	var sum: int = total(bets)
	if sum <= 0:
		return "bad"
	if sum > Casino.table_max():
		return "limit"
	return "poor" if sum > GameState.shards else ""


static func roll(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(0, POCKETS - 1)


## Giro completo: comprueba, cobra, decide, paga y guarda antes de volver. El panel solo lo enseña,
## así que cerrarlo o apagar el juego a media animación no cambia nada.
static func spin(bets: Dictionary, rng: RandomNumberGenerator = null) -> Dictionary:
	var r: RandomNumberGenerator = rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	return settle(bets, roll(r))


## La parte de `spin` que toca la partida, con el número ya decidido.
static func settle(bets: Dictionary, number: int) -> Dictionary:
	var why: String = why_not(bets)
	if why == "" and (number < 0 or number >= POCKETS):
		why = "bad"
	if why != "":
		return {"ok": false, "why": why}
	var cost: int = total(bets)
	var won: int = winnings(bets, number)
	if not Casino.settle(cost, won):
		return {"ok": false, "why": "poor"}
	var hits: Array[String] = []
	for id: String in bets:
		if numbers_of(id).has(number):
			hits.append(id)
	return {"ok": true, "why": "", "number": number, "cost": cost, "won": won, "hits": hits, "bets": bets.duplicate()}
