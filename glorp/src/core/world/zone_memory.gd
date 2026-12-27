class_name ZoneMemory
extends RefCounted
## Lo que se recuerda de una zona mientras dura la expedición: el mapa, quién queda vivo y dónde,
## el botín del suelo y el estado del jefe y de los lugares de interés.

## Botín que aguanta en el suelo entre visitas; de más, se pierde lo peor.
const LOOT_MAX: int = 30

var zone: ZoneData = null
var level: int = 1
## Ya se pobló una vez: a partir de ahí manda `foes`.
var visited: bool = false
## {type, level, champion, health (0 a 1), pos, poi}
var foes: Array[Dictionary] = []
## {item (ItemInstance o null), shards, pos}
var loot: Array[Dictionary] = []
var boss_dead: bool = false
## Un estado por lugar de interés, en el orden de zone.pois: {found, stage, n}
var pois: Array[Dictionary] = []
## Ya se cobró el premio por despejarla.
var cleared: bool = false


func _init(p_zone: ZoneData = null, p_level: int = 1) -> void:
	zone = p_zone
	level = p_level
	if zone != null:
		for i: int in range(zone.pois.size()):
			pois.append({"found": false, "stage": 0, "n": 0})


func has_boss() -> bool:
	return zone != null and zone.boss_spawn.x >= 0


func found_count() -> int:
	return pois.filter(func(p: Dictionary) -> bool: return bool(p["found"])).size()


func is_done() -> bool:
	return has_boss() and boss_dead and found_count() == pois.size()


## Lo pendiente en una línea; "" donde no hay nada que perseguir.
func objective() -> String:
	if not has_boss():
		return ""
	if is_done():
		return "Zona despejada"
	return "%s · Lugares %d/%d" % ["Jefe vencido" if boss_dead else "Jefe vivo", found_count(), pois.size()]


## Guarda los drops del suelo, primero lo que más duele perder.
func keep_loot(drops: Array[Dictionary]) -> void:
	drops.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _worth(a) > _worth(b))
	loot = drops.slice(0, LOOT_MAX)


static func _worth(d: Dictionary) -> int:
	var item: ItemInstance = d["item"] as ItemInstance
	if item == null:
		return 0
	return 1000 if item.is_quest() else item.rarity * 10 + (1 if item.is_equippable() else 0)
