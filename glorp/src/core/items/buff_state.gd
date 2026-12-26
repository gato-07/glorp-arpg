class_name BuffState
extends RefCounted
## Mejoras temporales (elixires, comida). GameState suma get_total() a las estadísticas.

var _active: Dictionary = {}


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


func get_total() -> StatBlock:
	var total := StatBlock.new()
	for b: Dictionary in _active.values():
		total.add_inplace(b["bonuses"] as StatBlock)
	return total


## Devuelve true si alguna mejora expiró y hay que recalcular.
func tick(delta: float) -> bool:
	var expired: bool = false
	for id: String in _active.keys():
		var b: Dictionary = _active[id]
		b["remaining"] = float(b["remaining"]) - delta
		if float(b["remaining"]) <= 0.0:
			_active.erase(id)
			expired = true
	return expired


## Para el HUD: {id, name, icon_id, remaining, duration} por mejora, en orden de aplicación.
func get_active() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b: Dictionary in _active.values():
		out.append({
			"id": b["id"], "name": b["name"], "icon_id": b["icon_id"],
			"remaining": b["remaining"], "duration": b["duration"],
		})
	return out
