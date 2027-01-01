class_name BuffState
extends RefCounted
## Mejoras temporales (elixires, comida). GameState suma get_total() a las estadísticas.

var _active: Dictionary = {}
## Segundos hasta poder tomar otra poción (ItemData.shares_wait).
var drink_wait: float = 0.0
## Lo que queda por hacer efecto, un trago y un bocado como mucho: "drink"/"food" -> {left, hp, mana}.
var _sips: Dictionary = {}


## Reparte la Vida y el maná de un consumible. Otro del mismo tipo sustituye al que estaba en marcha.
func consume(data: ItemData) -> void:
	var potion: bool = data.shares_wait()
	if potion:
		drink_wait = ItemData.DRINK_WAIT
	elif data.heal_hp <= 0.0 and data.restore_mana <= 0.0:
		return
	var time: float = ItemData.DRINK_TIME if potion else ItemData.FOOD_TIME
	_sips["drink" if potion else "food"] = {"left": time, "hp": data.heal_hp / time, "mana": data.restore_mana / time}


# A un caído no le hace efecto lo que quedaba del trago.
func _sip(delta: float) -> void:
	drink_wait = maxf(0.0, drink_wait - delta)
	if _sips.is_empty() or GameState.buffs != self:
		return
	if GameState.current_hp <= 0.0:
		_sips.clear()
		return
	for kind: String in _sips.keys():
		var s: Dictionary = _sips[kind]
		var part: float = minf(delta, float(s["left"]))
		s["left"] = float(s["left"]) - part
		GameState.current_hp = minf(GameState.computed_stats.max_hp, GameState.current_hp + float(s["hp"]) * part)
		GameState.current_mana = minf(GameState.computed_stats.max_mana, GameState.current_mana + float(s["mana"]) * part)
		if float(s["left"]) <= 0.0:
			_sips.erase(kind)
	GameState.spend_mana(0.0) # refresca los orbes del HUD


## Repetir el mismo id renueva la duración; nunca se acumula consigo mismo.
func add(id: String, bonuses: StatBlock, duration: float, display_name: String = "", icon_id: String = "default") -> void:
	if duration <= 0.0:
		return
	_active[id] = {
		"id": id, "name": display_name if display_name != "" else id, "icon_id": icon_id,
		"bonuses": bonuses, "remaining": duration, "duration": duration,
	}
	if GameState.buffs == self:
		GameState.recompute_stats(true)


## Bono que no toca la ficha: lo lee quien lo aplica, con value_of(). Se renueva, no se acumula.
func mark(id: String, value: float, duration: float, display_name: String, icon_id: String) -> void:
	_active[id] = {"id": id, "name": display_name, "icon_id": icon_id, "bonuses": null, "value": value, "remaining": duration, "duration": duration}


func value_of(id: String) -> float:
	return float((_active.get(id, {}) as Dictionary).get("value", 0.0))


func drop(id: String) -> void:
	_active.erase(id)


## Apunta en una mejora activa cómo rehacerla al cargar la partida y cuánto duraba entera.
func note(id: String, recipe: Dictionary, whole: float) -> void:
	if _active.has(id):
		_active[id]["recipe"] = recipe
		_active[id]["duration"] = whole


func recipe_of(id: String) -> Dictionary:
	return (_active.get(id, {}) as Dictionary).get("recipe", {})


func remaining_of(id: String) -> float:
	return float((_active.get(id, {}) as Dictionary).get("remaining", 0.0))


func get_total() -> StatBlock:
	var total := StatBlock.new()
	for b: Dictionary in _active.values():
		if b["bonuses"] != null:
			total.add_inplace(b["bonuses"] as StatBlock)
	return total


## Devuelve true si alguna mejora expiró y hay que recalcular.
func tick(delta: float) -> bool:
	_sip(delta)
	var expired: bool = false
	for id: String in _active.keys():
		var b: Dictionary = _active[id]
		b["remaining"] = float(b["remaining"]) - delta
		if float(b["remaining"]) <= 0.0:
			_active.erase(id)
			expired = expired or b["bonuses"] != null
	return expired


## Para el HUD: {id, name, icon_id, bonuses, value, remaining, duration} por mejora, en orden de aplicación.
func get_active() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in _active.values():
		out.append({
			"id": b["id"], "name": b["name"], "icon_id": b["icon_id"],
			"bonuses": b.get("bonuses", null), "value": float(b.get("value", 0.0)),
			"remaining": b["remaining"], "duration": b["duration"],
		})
	return out
