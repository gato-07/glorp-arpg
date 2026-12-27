class_name ZoneRegistry
extends RefCounted
## Orden, nombres y nivel de las zonas. Única fuente: menú de viaje, selección de personaje,
## nivel de los enemigos y botín leen de aquí. `tier` es el progreso (0 = lobby).

const ZONES: Array[Dictionary] = [
	{"id": "hub", "name": "Bastión de Petrichor", "short": "Bastión de Petrichor", "boss": "", "boss_name": "", "tier": 0, "min_level": 1, "accent": Color("#F0CA74")},
	{"id": "overworld", "name": "Páramo de Esporas", "short": "Páramo de Esporas", "boss": "boss_matriarch", "boss_name": "Matriarca Fúngica", "tier": 1, "min_level": 1, "accent": Color("#6CD97B")},
	{"id": "ashen_foundry", "name": "Forja Cenicienta", "short": "Forja Cenicienta", "boss": "boss_colossus", "boss_name": "Coloso de Escoria", "tier": 2, "min_level": 3, "accent": Color("#FF7A38")},
	{"id": "crystal_glacier", "name": "Páramo Cristalino", "short": "Páramo Cristalino", "boss": "boss_seraph", "boss_name": "Serafín Criogénico", "tier": 3, "min_level": 5, "accent": Color("#6CD4FF")},
	{"id": "volt_marsh", "name": "Ciénaga Voltaica", "short": "Ciénaga Voltaica", "boss": "boss_eel", "boss_name": "Anguila Madre", "tier": 4, "min_level": 7, "accent": Color("#C8F046")},
	{"id": "bone_clockwork", "name": "Osario Mecánico", "short": "Osario Mecánico", "boss": "boss_bonewright", "boss_name": "Relojero de Hueso", "tier": 5, "min_level": 9, "accent": Color("#E8D9B0")},
	{"id": "dungeon_boss", "name": "Catedral de la Bobina Oscura", "short": "Catedral Oscura", "boss": "boss_archon", "boss_name": "Arconte Crono-Viscoso", "tier": 6, "min_level": 11, "accent": Color("#B46BFF")},
]

## Niveles que una zona acompaña al jugador por encima de su mínimo.
const LEVEL_ROOM: int = 8


static func get_zone(zone_id: String) -> Dictionary:
	for z: Dictionary in ZONES:
		if z["id"] == zone_id:
			return z
	return {}


static func tier_of(zone_id: String) -> int:
	return int(get_zone(zone_id).get("tier", 0))


static func short_name(zone_id: String) -> String:
	return str(get_zone(zone_id).get("short", zone_id))


## Nivel de los enemigos de la zona para un jugador de player_level. La ventaja sobre el jugador
## crece cada dos zonas (0, 1, 1, 2, 2, 3); min_level frena a quien corre hacia el final. Salvo en la
## última, el nivel tiene techo: volver con ventaja a una zona vieja debe notarse.
static func level_for(zone_id: String, player_level: int) -> int:
	var z: Dictionary = get_zone(zone_id)
	var tier: int = int(z.get("tier", 0))
	if tier == 0:
		return 1
	var level: int = maxi(int(z["min_level"]), player_level + tier / 2)
	return level if tier == int(ZONES[-1]["tier"]) else mini(level, int(z["min_level"]) + LEVEL_ROOM)
