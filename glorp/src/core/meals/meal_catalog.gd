class_name MealCatalog
extends RefCounted
## Cocina de Moraga: ingredientes, platos y lo que dan. Los ingredientes los pone la carta, no el
## inventario; cada uno se desbloquea al llegar a su nivel. Se combinan de 1 a MAX_PICK distintos:
## los bonos se suman y, si la mezcla exacta es un plato de la carta, este añade los suyos.
## Un ingrediente o plato nuevo es una entrada más aquí y su dibujo en MealArt.

const MAX_PICK: int = 3
const DURATION: float = 900.0
## Solo hay una comida de Moraga a la vez. Es independiente de la comida de bolsillo ("food").
const BUFF_ID: String = "meal"
const HOUSE_DISH: String = "dish_house"

## `bonuses`: campos de StatBlock. `per_level`: lo que crece cada uno por nivel del héroe a partir del 1.
const INGREDIENTS: Array[Dictionary] = [
	{"id": "ing_meat", "level": 1, "name": "Carne de Algo", "text": "Nadie ha preguntado de qué. Por educación.",
		"bonuses": {"strength": 1, "flat_physical_damage": 2.0}, "per_level": {"flat_physical_damage": 0.4}},
	{"id": "ing_mushroom", "level": 1, "name": "Seta con Párpado", "text": "Se corta cuando parpadea.",
		"bonuses": {"flat_hp": 14.0}, "per_level": {"flat_hp": 3.0}},
	{"id": "ing_root", "level": 1, "name": "Nabo Testarudo", "text": "Tres horas de cocción y sigue sin ceder.",
		"bonuses": {"flat_armor": 8.0}, "per_level": {"flat_armor": 1.2}},
	{"id": "ing_herb", "level": 1, "name": "Hierba que Susurra", "text": "Da consejos. Casi todos son sobre sal.",
		"bonuses": {"flat_mana": 10.0}, "per_level": {"flat_mana": 1.5}},
	{"id": "ing_fish", "level": 3, "name": "Pez de Charco Alto", "text": "Pescado a pie. Se resistió corriendo.",
		"bonuses": {"move_speed_bonus": 8.0}, "per_level": {}},
	{"id": "ing_egg", "level": 4, "name": "Huevo Cuadrado", "text": "Se apila de maravilla. Ponerlo, menos.",
		"bonuses": {"res_physical": 0.04, "vitality": 1}, "per_level": {}},
	{"id": "ing_chili", "level": 6, "name": "Guindilla Iracunda", "text": "Ya venía enfadada de la huerta.",
		"bonuses": {"attack_speed_bonus": 0.05}, "per_level": {}},
	{"id": "ing_salt", "level": 7, "name": "Sal de Luna", "text": "Sin certificado. La luna tampoco lo tiene.",
		"bonuses": {"flat_white_damage": 3.0, "res_white": 0.03}, "per_level": {"flat_white_damage": 0.4}},
	{"id": "ing_onion", "level": 9, "name": "Cebolla Rencorosa", "text": "Esta vez es ella quien te hace llorar adrede.",
		"bonuses": {"flat_dark_damage": 3.0, "res_dark": 0.03}, "per_level": {"flat_dark_damage": 0.4}},
	{"id": "ing_noodles", "level": 10, "name": "Fideos de Cobre", "text": "Al dente. Al diente le da calambre.",
		"bonuses": {"flat_tech_damage": 3.0, "res_tech": 0.03}, "per_level": {"flat_tech_damage": 0.4}},
	{"id": "ing_cheese", "level": 12, "name": "Queso con Historial", "text": "Curado. De qué, consta en su expediente.",
		"bonuses": {"crit_chance_bonus": 0.04}, "per_level": {}},
	{"id": "ing_honey", "level": 14, "name": "Miel Sin Prisa", "text": "Tarda en caer. Lo demás, menos.",
		"bonuses": {"cooldown_reduction_bonus": 0.04}, "per_level": {}},
	{"id": "ing_eel", "level": 16, "name": "Anguila en Conserva", "text": "La lata vibra. Se considera frescura.",
		"bonuses": {"life_leech_bonus": 0.015}, "per_level": {}},
	{"id": "ing_glorp", "level": 18, "name": "Bolita de Glorp", "text": "Moraga la sirve con pinzas y sin mirarla.",
		"bonuses": {"strength": 2, "dexterity": 2, "vitality": 2, "intelligence": 2, "white_magic": 2, "dark_magic": 2, "bizarre_tech": 2}, "per_level": {}},
]

const RECIPES: Array[Dictionary] = [
	{"id": "dish_stew", "name": "Guiso Reglamentario", "uses": ["ing_meat", "ing_mushroom"], "text": "Cumple la norma. Nadie recuerda cuál.",
		"bonuses": {"flat_hp": 12.0, "vitality": 1}, "per_level": {"flat_hp": 2.0}},
	{"id": "dish_soup", "name": "Sopa sin Preguntas", "uses": ["ing_root", "ing_herb"], "text": "Reconforta. No responde.",
		"bonuses": {"flat_mana": 10.0, "intelligence": 1}, "per_level": {"flat_mana": 1.5}},
	{"id": "dish_skewer", "name": "Brocheta de Tres Testigos", "uses": ["ing_meat", "ing_root", "ing_herb"], "text": "Los tres cuentan lo mismo. Sospechoso.",
		"bonuses": {"strength": 2, "flat_armor": 6.0}, "per_level": {"flat_armor": 0.8}},
	{"id": "dish_pie", "name": "Empanada de Charco", "uses": ["ing_fish", "ing_mushroom"], "text": "Conviene comerla antes de que se vaya.",
		"bonuses": {"move_speed_bonus": 8.0, "dexterity": 2}, "per_level": {}},
	{"id": "dish_omelette", "name": "Tortilla de Ángulos Rectos", "uses": ["ing_egg", "ing_root", "ing_mushroom"], "text": "Cuatro esquinas. Cuatro defensas.",
		"bonuses": {"res_physical": 0.03, "res_white": 0.03, "res_dark": 0.03, "res_tech": 0.03}, "per_level": {}},
	{"id": "dish_steak", "name": "Filete con Antecedentes", "uses": ["ing_meat", "ing_chili"], "text": "Reincidente en fuego vivo.",
		"bonuses": {"attack_speed_bonus": 0.05, "strength": 2}, "per_level": {}},
	{"id": "dish_broth", "name": "Caldo de Luna", "uses": ["ing_salt", "ing_fish", "ing_herb"], "text": "Sube y baja en el cuenco según la hora.",
		"bonuses": {"white_magic": 3, "flat_white_damage": 3.0}, "per_level": {"flat_white_damage": 0.3}},
	{"id": "dish_mourning", "name": "Estofado de Luto", "uses": ["ing_onion", "ing_herb", "ing_chili"], "text": "Se come en silencio. Pica en silencio.",
		"bonuses": {"dark_magic": 3, "flat_dark_damage": 3.0}, "per_level": {"flat_dark_damage": 0.3}},
	{"id": "dish_ramen", "name": "Ramen de Alto Voltaje", "uses": ["ing_noodles", "ing_egg", "ing_chili"], "text": "No sorber cerca de otros aparatos.",
		"bonuses": {"bizarre_tech": 3, "flat_tech_damage": 3.0}, "per_level": {"flat_tech_damage": 0.3}},
	{"id": "dish_fondue", "name": "Fundido Judicial", "uses": ["ing_cheese", "ing_meat", "ing_chili"], "text": "El queso se declara culpable.",
		"bonuses": {"crit_chance_bonus": 0.04, "dexterity": 3}, "per_level": {}},
	{"id": "dish_glazed", "name": "Pescado Glaseado con Calma", "uses": ["ing_honey", "ing_fish", "ing_salt"], "text": "Se sirve ayer.",
		"bonuses": {"cooldown_reduction_bonus": 0.04, "intelligence": 3}, "per_level": {}},
	{"id": "dish_eel", "name": "Anguila a la Viuda", "uses": ["ing_eel", "ing_onion", "ing_noodles"], "text": "Conserva la corriente y el rencor.",
		"bonuses": {"life_leech_bonus": 0.015, "vitality": 4}, "per_level": {}},
	{"id": "dish_feast", "name": "Banquete Viscoso", "uses": ["ing_glorp", "ing_meat", "ing_cheese"], "text": "Moraga no hace comentarios. Sirve y se aparta.",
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
	return StatBlock.from_dict(values)


## El plato que saldría: {"id", "name", "text", "is_recipe": bool, "bonuses": StatBlock}. {} si no se puede.
static func cook(ids: Array, level: int) -> Dictionary:
	if why_not(ids, level) != "":
		return {}
	var total := StatBlock.new()
	for id: String in ids:
		total.add_inplace(bonuses_of(get_ingredient(id), level))
	var recipe: Dictionary = find_recipe(ids)
	if recipe.is_empty():
		return {"id": HOUSE_DISH, "name": "Plato de la Casa", "text": "No figura en la carta. Moraga tampoco lo comenta.", "is_recipe": false, "bonuses": total}
	total.add_inplace(bonuses_of(recipe, level))
	return {"id": recipe["id"], "name": recipe["name"], "text": recipe["text"], "is_recipe": true, "bonuses": total}


## Aplica el plato ya comido: sustituye a la comida anterior y deja al héroe lleno.
static func eat(dish: Dictionary) -> void:
	if dish.is_empty():
		return
	GameState.buffs.add(BUFF_ID, dish["bonuses"] as StatBlock, DURATION, str(dish["name"]), str(dish["id"]))
	GameState.full_heal()
