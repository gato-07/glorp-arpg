class_name MealCatalog
extends RefCounted
## Cocina de Moraga: ingredientes, platos y lo que dan. Los ingredientes los pone la carta, no el
## inventario; cada uno se desbloquea al llegar a su nivel. Se combinan de 1 a MAX_PICK distintos:
## los bonos se suman y, si la mezcla exacta es un plato de la carta, este añade los suyos.
## Un ingrediente o plato nuevo es una entrada más aquí y su dibujo en MealArt.
## Precio: `cost` de cada ingrediente más el del plato, en Esquirlas de nivel 1, y sube con Economy.
## La experiencia (xp_gain_bonus) sale casi toda del plato de la carta, así que mezclar por libre los
## ingredientes que la dan rinde menos que cualquiera de sus platos fuertes.

const MAX_PICK: int = 3
const DURATION: float = 900.0
## Solo hay una comida de Moraga a la vez. Es independiente de la comida de bolsillo ("food").
const BUFF_ID: String = "meal"
const HOUSE_DISH: String = "dish_house"
## Lo más que puede subir la experiencia ganada, venga de donde venga.
const XP_CAP: float = 0.22

## `bonuses`: campos de StatBlock. `per_level`: lo que crece cada uno por nivel del héroe a partir del 1.
const INGREDIENTS: Array[Dictionary] = [
	{"id": "ing_meat", "cost": 4, "level": 1, "name": "Carne de Algo", "text": "Nadie ha preguntado de qué. Por educación.",
		"bonuses": {"strength": 1, "flat_physical_damage": 2.0}, "per_level": {"flat_physical_damage": 0.4}},
	{"id": "ing_mushroom", "cost": 3, "level": 1, "name": "Seta con Párpado", "text": "Se corta cuando parpadea.",
		"bonuses": {"flat_hp": 14.0}, "per_level": {"flat_hp": 3.0}},
	{"id": "ing_root", "cost": 3, "level": 1, "name": "Nabo Testarudo", "text": "Tres horas de cocción y sigue sin ceder.",
		"bonuses": {"flat_armor": 8.0}, "per_level": {"flat_armor": 1.2}},
	{"id": "ing_herb", "cost": 3, "level": 1, "name": "Hierba que Susurra", "text": "Da consejos. Casi todos son sobre sal.",
		"bonuses": {"flat_mana": 10.0}, "per_level": {"flat_mana": 1.5}},
	{"id": "ing_beans", "cost": 6, "level": 1, "name": "Poroto Costero", "text": "Alumbra la despensa. Moraga ya no gasta en velas.",
		"bonuses": {"xp_gain_bonus": 0.04, "flat_mana": 6.0}, "per_level": {"flat_mana": 0.8}},
	{"id": "ing_fish", "cost": 5, "level": 3, "name": "Pez de Charco Alto", "text": "Pescado a pie. Se resistió corriendo.",
		"bonuses": {"move_speed_bonus": 8.0}, "per_level": {}},
	{"id": "ing_sunflower", "cost": 9, "level": 3, "name": "Flor de Girasol", "text": "Se orienta hacia el fogón. Es comprensible.",
		"bonuses": {"xp_gain_bonus": 0.05, "flat_hp": 8.0}, "per_level": {"flat_hp": 1.5}},
	{"id": "ing_teriyaki", "cost": 5, "level": 3, "name": "Salsa Glorp Teriyaki", "text": "Brilla con la luz apagada. Se sirve igual.",
		"bonuses": {"attack_speed_bonus": 0.02, "flat_mana": 6.0}, "per_level": {"flat_mana": 0.8}},
	{"id": "ing_egg", "cost": 5, "level": 4, "name": "Huevo Cuadrado", "text": "Se apila de maravilla. Ponerlo, menos.",
		"bonuses": {"res_physical": 0.04, "vitality": 1}, "per_level": {}},
	{"id": "ing_chili", "cost": 6, "level": 6, "name": "Guindilla Iracunda", "text": "Ya venía enfadada de la huerta.",
		"bonuses": {"attack_speed_bonus": 0.05}, "per_level": {}},
	{"id": "ing_salt", "cost": 6, "level": 7, "name": "Sal de Luna", "text": "Sin certificado. La luna tampoco lo tiene.",
		"bonuses": {"flat_white_damage": 3.0, "res_white": 0.03}, "per_level": {"flat_white_damage": 0.4}},
	{"id": "ing_onion", "cost": 6, "level": 9, "name": "Cebolla Rencorosa", "text": "Esta vez es ella quien te hace llorar adrede.",
		"bonuses": {"flat_dark_damage": 3.0, "res_dark": 0.03}, "per_level": {"flat_dark_damage": 0.4}},
	{"id": "ing_noodles", "cost": 6, "level": 10, "name": "Fideos de Cobre", "text": "Al dente. Al diente le da calambre.",
		"bonuses": {"flat_tech_damage": 3.0, "res_tech": 0.03}, "per_level": {"flat_tech_damage": 0.4}},
	{"id": "ing_cheese", "cost": 8, "level": 12, "name": "Queso con Historial", "text": "Curado. De qué, consta en su expediente.",
		"bonuses": {"crit_chance_bonus": 0.04}, "per_level": {}},
	{"id": "ing_honey", "cost": 8, "level": 14, "name": "Miel Sin Prisa", "text": "Tarda en caer. Lo demás, menos.",
		"bonuses": {"cooldown_reduction_bonus": 0.04}, "per_level": {}},
	{"id": "ing_eel", "cost": 8, "level": 16, "name": "Anguila en Conserva", "text": "La lata vibra. Se considera frescura.",
		"bonuses": {"life_leech_bonus": 0.015}, "per_level": {}},
	{"id": "ing_glorp", "cost": 10, "level": 18, "name": "Bolita de Glorp", "text": "Moraga la sirve con pinzas y sin mirarla.",
		"bonuses": {"strength": 2, "dexterity": 2, "vitality": 2, "intelligence": 2, "white_magic": 2, "dark_magic": 2, "bizarre_tech": 2}, "per_level": {}},
]

const RECIPES: Array[Dictionary] = [
	{"id": "dish_stew", "cost": 2, "name": "Guiso Reglamentario", "uses": ["ing_meat", "ing_mushroom"], "text": "Cumple la norma. Nadie recuerda cuál.",
		"bonuses": {"flat_hp": 12.0, "vitality": 1}, "per_level": {"flat_hp": 2.0}},
	{"id": "dish_soup", "cost": 2, "name": "Sopa sin Preguntas", "uses": ["ing_root", "ing_herb"], "text": "Reconforta. No responde.",
		"bonuses": {"flat_mana": 10.0, "intelligence": 1}, "per_level": {"flat_mana": 1.5}},
	{"id": "dish_skewer", "cost": 3, "name": "Brocheta de Tres Testigos", "uses": ["ing_meat", "ing_root", "ing_herb"], "text": "Los tres cuentan lo mismo. Sospechoso.",
		"bonuses": {"strength": 2, "flat_armor": 6.0}, "per_level": {"flat_armor": 0.8}},
	{"id": "dish_beans", "cost": 11, "name": "Porotos de mar", "uses": ["ing_beans", "ing_herb"], "text": "Porotos que brillan verde y que, por alguna razón, crecen sus matas en la costa como algas. Poseen gran concentración de glorp, anda tú a saber por qué.",
		"bonuses": {"xp_gain_bonus": 0.11, "flat_mana": 8.0, "intelligence": 2}, "per_level": {"flat_mana": 0.8}},
	{"id": "dish_potage", "cost": 2, "name": "Potaje de Marea Baja", "uses": ["ing_beans", "ing_root"], "text": "Se sirve cuando el caldo se retira. Suele volver.",
		"bonuses": {"xp_gain_bonus": 0.04, "flat_armor": 6.0, "vitality": 1}, "per_level": {"flat_armor": 0.8}},
	{"id": "dish_sunflower", "cost": 16, "name": "Girasol Empanizado Frito", "uses": ["ing_sunflower", "ing_teriyaki"], "text": "Flor de girasol frita cubierta con salsa glorp teriyaki, la receta la proporcionó el mismo Juan...",
		"bonuses": {"xp_gain_bonus": 0.17, "vitality": 2, "move_speed_bonus": 5.0}, "per_level": {}},
	{"id": "dish_scramble", "cost": 2, "name": "Revuelto de Girasol", "uses": ["ing_sunflower", "ing_egg"], "text": "Cuaja mirando a la ventana. Hay que girar la sartén.",
		"bonuses": {"xp_gain_bonus": 0.05, "flat_hp": 10.0, "strength": 1, "dexterity": 1}, "per_level": {"flat_hp": 1.5}},
	{"id": "dish_pie", "cost": 3, "name": "Empanada de Charco", "uses": ["ing_fish", "ing_mushroom"], "text": "Conviene comerla antes de que se vaya.",
		"bonuses": {"move_speed_bonus": 8.0, "dexterity": 2}, "per_level": {}},
	{"id": "dish_omelette", "cost": 4, "name": "Tortilla de Ángulos Rectos", "uses": ["ing_egg", "ing_root", "ing_mushroom"], "text": "Cuatro esquinas. Cuatro defensas.",
		"bonuses": {"res_physical": 0.03, "res_white": 0.03, "res_dark": 0.03, "res_tech": 0.03}, "per_level": {}},
	{"id": "dish_steak", "cost": 4, "name": "Filete con Antecedentes", "uses": ["ing_meat", "ing_chili"], "text": "Reincidente en fuego vivo.",
		"bonuses": {"attack_speed_bonus": 0.05, "strength": 2}, "per_level": {}},
	{"id": "dish_broth", "cost": 4, "name": "Caldo de Luna", "uses": ["ing_salt", "ing_fish", "ing_herb"], "text": "Sube y baja en el cuenco según la hora.",
		"bonuses": {"white_magic": 3, "flat_white_damage": 3.0}, "per_level": {"flat_white_damage": 0.3}},
	{"id": "dish_mourning", "cost": 4, "name": "Estofado de Luto", "uses": ["ing_onion", "ing_herb", "ing_chili"], "text": "Se come en silencio. Pica en silencio.",
		"bonuses": {"dark_magic": 3, "flat_dark_damage": 3.0}, "per_level": {"flat_dark_damage": 0.3}},
	{"id": "dish_ramen", "cost": 4, "name": "Ramen de Alto Voltaje", "uses": ["ing_noodles", "ing_egg", "ing_chili"], "text": "No sorber cerca de otros aparatos.",
		"bonuses": {"bizarre_tech": 3, "flat_tech_damage": 3.0}, "per_level": {"flat_tech_damage": 0.3}},
	{"id": "dish_fondue", "cost": 5, "name": "Fundido Judicial", "uses": ["ing_cheese", "ing_meat", "ing_chili"], "text": "El queso se declara culpable.",
		"bonuses": {"crit_chance_bonus": 0.04, "dexterity": 3}, "per_level": {}},
	{"id": "dish_glazed", "cost": 5, "name": "Pescado Glaseado con Calma", "uses": ["ing_honey", "ing_fish", "ing_salt"], "text": "Se sirve ayer.",
		"bonuses": {"cooldown_reduction_bonus": 0.04, "intelligence": 3}, "per_level": {}},
	{"id": "dish_eel", "cost": 5, "name": "Anguila a la Viuda", "uses": ["ing_eel", "ing_onion", "ing_noodles"], "text": "Conserva la corriente y el rencor.",
		"bonuses": {"life_leech_bonus": 0.015, "vitality": 4}, "per_level": {}},
	{"id": "dish_feast", "cost": 6, "name": "Banquete Viscoso", "uses": ["ing_glorp", "ing_meat", "ing_cheese"], "text": "Moraga no hace comentarios. Sirve y se aparta.",
		"bonuses": {"flat_hp": 30.0, "crit_chance_bonus": 0.03, "attack_speed_bonus": 0.04, "strength": 3, "intelligence": 3}, "per_level": {"flat_hp": 2.0}},
]


static func get_ingredient(id: String) -> Dictionary:
	for e: Dictionary in INGREDIENTS:
		if e["id"] == id:
			return e
	return {}


static func get_recipe(id: String) -> Dictionary:
	for r: Dictionary in RECIPES:
		if r["id"] == id:
			return r
	return {}


static func is_unlocked(ingredient_id: String, level: int) -> bool:
	var e: Dictionary = get_ingredient(ingredient_id)
	return not e.is_empty() and level >= int(e["level"])


## Nivel al que se tienen todos los ingredientes del plato.
static func recipe_level(recipe: Dictionary) -> int:
	var need: int = 1
	for id: String in recipe["uses"]:
		need = maxi(need, int(get_ingredient(id)["level"]))
	return need


## Ingredientes que se abren al pasar de un nivel a otro (sin incluir `from`).
static func unlocked_between(from: int, to: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Dictionary in INGREDIENTS:
		if int(e["level"]) > from and int(e["level"]) <= to:
			out.append(e)
	return out


## Plato de la carta hecho exactamente con esos ingredientes, en cualquier orden. {} si no hay.
static func find_recipe(ids: Array) -> Dictionary:
	for r: Dictionary in RECIPES:
		var uses: Array = r["uses"]
		if uses.size() == ids.size() and uses.all(func(id: String) -> bool: return ids.has(id)):
			return r
	return {}


## "" si se puede cocinar, o el motivo por el que no.
static func why_not(ids: Array, level: int) -> String:
	if ids.is_empty():
		return "Elige al menos un ingrediente"
	if ids.size() > MAX_PICK:
		return "Como mucho %d ingredientes" % MAX_PICK
	var seen: Dictionary = {}
	for id: Variant in ids:
		if not id is String or get_ingredient(id).is_empty():
			return "Ese ingrediente no está en la carta"
		if seen.has(id):
			return "Un ingrediente no se repite"
		if not is_unlocked(id, level):
			return "%s se sirve desde el nivel %d" % [get_ingredient(id)["name"], get_ingredient(id)["level"]]
		seen[id] = true
	return ""


static func bonuses_of(entry: Dictionary, level: int) -> StatBlock:
	var values: Dictionary = (entry["bonuses"] as Dictionary).duplicate()
	for key: String in entry["per_level"]:
		values[key] = float(values.get(key, 0.0)) + float(entry["per_level"][key]) * float(maxi(0, level - 1))
	var block: StatBlock = StatBlock.from_dict(values)
	block.xp_gain_bonus = float(values.get("xp_gain_bonus", 0.0)) # from_dict no la acepta
	return block


## Esquirlas de esa mezcla a ese nivel. 0 si la mesa está vacía.
static func price_of(ids: Array, level: int) -> int:
	if ids.is_empty():
		return 0
	var base: float = float(find_recipe(ids).get("cost", 0))
	for id: String in ids:
		base += float(get_ingredient(id).get("cost", 0))
	return Economy.price(base, level)


static func ingredient_price(entry: Dictionary, level: int) -> int:
	return Economy.price(float(entry["cost"]), level)


## Ganancia de experiencia del plato entero, con sus ingredientes.
static func xp_of(recipe: Dictionary) -> float:
	var total: float = float(recipe["bonuses"].get("xp_gain_bonus", 0.0))
	for id: String in recipe["uses"]:
		total += float(get_ingredient(id)["bonuses"].get("xp_gain_bonus", 0.0))
	return total


## "" si alcanza para pagarlo, o cuánto falta.
static func why_not_pay(price: int) -> String:
	var short: int = price - GameState.shards
	return "" if short <= 0 else ("Te falta 1 Esquirla" if short == 1 else "Te faltan %d Esquirlas" % short)


## El plato que saldría: {"id", "name", "text", "price", "is_recipe": bool, "bonuses": StatBlock, "made": {"ids", "level"}}. {} si no se puede.
static func cook(ids: Array, level: int) -> Dictionary:
	if why_not(ids, level) != "":
		return {}
	var total := StatBlock.new()
	for id: String in ids:
		total.add_inplace(bonuses_of(get_ingredient(id), level))
	var price: int = price_of(ids, level)
	var recipe: Dictionary = find_recipe(ids)
	var made: Dictionary = {"ids": ids.duplicate(), "level": level}
	if recipe.is_empty():
		return {"id": HOUSE_DISH, "name": "Plato de la Casa", "text": "No figura en la carta. Moraga tampoco lo comenta.", "price": price, "is_recipe": false, "bonuses": total, "made": made}
	total.add_inplace(bonuses_of(recipe, level))
	return {"id": recipe["id"], "name": recipe["name"], "text": recipe["text"], "price": price, "is_recipe": true, "bonuses": total, "made": made}


## Cobra y sirve en el mismo paso, con un solo guardado: nunca queda cobrado sin servir ni al revés.
## Se llama al acabar la escena; salir del juego antes no cuesta nada. "" si se sirvió, o el motivo.
static func serve(dish: Dictionary) -> String:
	if dish.is_empty():
		return "No hay plato que servir"
	var price: int = int(dish["price"])
	var why: String = why_not_pay(price)
	if why != "" or not GameState.spend_shards(price):
		return why
	eat(dish)
	if SaveManager.has_current():
		SaveManager.save_current()
	return ""


## Aplica el plato ya comido, sin cobrar: sustituye a la comida anterior y deja al héroe lleno.
static func eat(dish: Dictionary) -> void:
	if dish.is_empty():
		return
	GameState.buffs.add(BUFF_ID, dish["bonuses"] as StatBlock, DURATION, str(dish["name"]), str(dish["id"]))
	GameState.buffs.note(BUFF_ID, dish.get("made", {}), DURATION)
	GameState.full_heal()


# --- Guardado ---

## La comida en curso: con qué se hizo, a qué nivel y cuánto le queda. {} si no hay.
static func to_save() -> Dictionary:
	var made: Dictionary = GameState.buffs.recipe_of(BUFF_ID)
	if made.is_empty():
		return {}
	return {"ids": (made["ids"] as Array).duplicate(), "level": int(made["level"]), "left": GameState.buffs.remaining_of(BUFF_ID)}


## Rehace el plato con la carta de ahora: los bonos nunca se leen de la partida. Lo que no cuadre se
## descarta. Se llama con el personaje ya cargado.
static func restore(raw: Variant) -> void:
	if not raw is Dictionary:
		return
	var d: Dictionary = raw
	var level: Variant = d.get("level")
	var left: Variant = d.get("left")
	if not d.get("ids") is Array or not (level is float or level is int) or not (left is float or left is int):
		return
	var time: float = float(left)
	var dish: Dictionary = cook(d["ids"] as Array, clampi(int(level), 1, GameState.level))
	if dish.is_empty() or not time > 0.0: # tampoco vale NaN
		return
	GameState.buffs.add(BUFF_ID, dish["bonuses"] as StatBlock, minf(time, DURATION), str(dish["name"]), str(dish["id"]))
	GameState.buffs.note(BUFF_ID, dish["made"], DURATION)
