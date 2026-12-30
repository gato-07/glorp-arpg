class_name ZoneRegistry
extends RefCounted
## Orden, nombres y nivel de las zonas. Única fuente: menú de viaje, selección de personaje,
## nivel de los enemigos y botín leen de aquí. `tier` es el progreso (0 = lobby); las zonas de paso
## ("mid") y las cavernas ("cave") heredan el de una principal ("main").
## El orden de las principales y las de paso es también el de sus portales; las cavernas van al final.
## `guardian`: quién guarda una zona sin jefe {name, type (enemigo), move (ver Enemy.GUARDIAN_MOVES)}.
## Los nombres de zonas de paso, cavernas y guardianes son provisionales.

const ZONES: Array[Dictionary] = [
	{"id": "hub", "kind": "hub", "name": "Bastión de Petrichor", "short": "Bastión de Petrichor", "boss": "", "boss_name": "", "tier": 0, "min_level": 1, "accent": Color("#F0CA74")},
	{"id": "overworld", "kind": "main", "name": "Páramo de Esporas", "short": "Páramo de Esporas", "boss": "boss_matriarch", "boss_name": "Matriarca Fúngica", "tier": 1, "min_level": 1, "accent": Color("#6CD97B")},
	{"id": "ashen_foundry", "kind": "main", "name": "Forja Cenicienta", "short": "Forja Cenicienta", "boss": "boss_colossus", "boss_name": "Coloso de Escoria", "tier": 2, "min_level": 3, "accent": Color("#FF7A38")},
	{"id": "ashfrost_pass", "kind": "mid", "name": "Cumbre de los Refrigeradores", "short": "Los Refrigeradores", "boss": "", "boss_name": "", "tier": 2, "min_level": 5, "accent": Color("#C49684"),
		"guardian": {"name": "Vigía de la Escarcha", "type": "void_acolyte", "move": "fan"}},
	{"id": "crystal_glacier", "kind": "main", "name": "Páramo Cristalino", "short": "Páramo Cristalino", "boss": "boss_seraph", "boss_name": "Serafín Criogénico", "tier": 3, "min_level": 6, "accent": Color("#6CD4FF")},
	{"id": "volt_marsh", "kind": "main", "name": "Ciénaga Voltaica", "short": "Ciénaga Voltaica", "boss": "boss_eel", "boss_name": "Anguila Madre", "tier": 4, "min_level": 8, "accent": Color("#C8F046")},
	{"id": "drowned_rails", "kind": "mid", "name": "Vías Anegadas", "short": "Vías Anegadas", "boss": "", "boss_name": "", "tier": 4, "min_level": 10, "accent": Color("#6FC2A8"),
		"guardian": {"name": "Guardagujas Hundido", "type": "bone_sentinel", "move": "mortar"}},
	{"id": "bone_clockwork", "kind": "main", "name": "Osario Mecánico", "short": "Osario Mecánico", "boss": "boss_bonewright", "boss_name": "Relojero de Hueso", "tier": 5, "min_level": 11, "accent": Color("#E8D9B0")},
	{"id": "dungeon_boss", "kind": "main", "name": "Catedral de la Bobina Oscura", "short": "Catedral Oscura", "boss": "boss_archon", "boss_name": "Arconte Crono-Viscoso", "tier": 6, "min_level": 13, "accent": Color("#B46BFF")},
	{"id": "overworld_cave", "kind": "cave", "parent": "overworld", "name": "Gruta de Esporas", "short": "Gruta de Esporas", "boss": "", "boss_name": "", "tier": 1, "min_level": 2, "accent": Color("#6CD97B"),
		"guardian": {"name": "Reptador Viejo", "type": "spore_crawler", "move": "nova"}},
	{"id": "ashen_foundry_cave", "kind": "cave", "parent": "ashen_foundry", "name": "Gran Fábrica Fundida", "short": "Gran Fábrica Fundida", "boss": "", "boss_name": "", "tier": 2, "min_level": 4, "accent": Color("#FF7A38"),
		"guardian": {"name": "Capataz de Escoria", "type": "coil_drone", "move": "fan"}},
	{"id": "ashen_foundry_cave2", "kind": "cave", "parent": "ashen_foundry", "name": "Gran Fábrica Fundida · Fondo", "short": "Fondo de la Fábrica", "boss": "", "boss_name": "", "tier": 2, "min_level": 5, "accent": Color("#FF7A38"),
		"guardian": {"name": "Fogonero del Fondo", "type": "void_acolyte", "move": "mortar"}},
	{"id": "crystal_glacier_cave", "kind": "cave", "parent": "crystal_glacier", "name": "Sima Cristalina", "short": "Sima Cristalina", "boss": "", "boss_name": "", "tier": 3, "min_level": 7, "accent": Color("#6CD4FF"),
		"guardian": {"name": "Acólito Helado", "type": "void_acolyte", "move": "nova"}},
	{"id": "volt_marsh_cave", "kind": "cave", "parent": "volt_marsh", "name": "Sumidero Voltaico", "short": "Sumidero Voltaico", "boss": "", "boss_name": "", "tier": 4, "min_level": 9, "accent": Color("#C8F046"),
		"guardian": {"name": "Sanguijuela Gorda", "type": "volt_leech", "move": "nova"}},
	{"id": "volt_marsh_cave2", "kind": "cave", "parent": "volt_marsh", "name": "Sumidero Voltaico · Fondo", "short": "Fondo del Sumidero", "boss": "", "boss_name": "", "tier": 4, "min_level": 10, "accent": Color("#C8F046"),
		"guardian": {"name": "Dron Ahogado", "type": "coil_drone", "move": "mortar"}},
	{"id": "bone_clockwork_cave", "kind": "cave", "parent": "bone_clockwork", "name": "Fosa del Osario", "short": "Fosa del Osario", "boss": "", "boss_name": "", "tier": 5, "min_level": 12, "accent": Color("#E8D9B0"),
		"guardian": {"name": "Centinela sin Turno", "type": "bone_sentinel", "move": "nova"}},
	{"id": "dungeon_boss_cave", "kind": "cave", "parent": "dungeon_boss", "name": "Cripta de la Bobina", "short": "Cripta de la Bobina", "boss": "", "boss_name": "", "tier": 6, "min_level": 14, "accent": Color("#B46BFF"),
		"guardian": {"name": "Sacristán del Vacío", "type": "void_acolyte", "move": "fan"}},
	{"id": "dungeon_boss_cave2", "kind": "cave", "parent": "dungeon_boss", "name": "Cripta de la Bobina · Fondo", "short": "Fondo de la Cripta", "boss": "", "boss_name": "", "tier": 6, "min_level": 15, "accent": Color("#B46BFF"),
		"guardian": {"name": "Centinela de la Bobina", "type": "bone_sentinel", "move": "mortar"}},
]

## Niveles que una zona acompaña al jugador por encima de su mínimo.
const LEVEL_ROOM: int = 3


static func get_zone(zone_id: String) -> Dictionary:
	for z: Dictionary in ZONES:
		if z["id"] == zone_id:
			return z
	return {}


static func tier_of(zone_id: String) -> int:
	return int(get_zone(zone_id).get("tier", 0))


## Paso del viaje: el nivel mínimo de la zona, cavernas y zonas de paso incluidas (0 = Bastión). De él
## sale su dureza (ZoneDifficulty); el tier es solo el progreso del botín.
static func step_of(zone_id: String) -> int:
	return int(get_zone(zone_id).get("min_level", 0)) if tier_of(zone_id) > 0 else 0


## "hub", "main", "mid" o "cave"; "" si la zona no existe.
static func kind_of(zone_id: String) -> String:
	return str(get_zone(zone_id).get("kind", ""))


static func is_cave(zone_id: String) -> bool:
	return kind_of(zone_id) == "cave"


## Zona principal a la que pertenece una caverna; "" en las demás.
static func parent_of(zone_id: String) -> String:
	return str(get_zone(zone_id).get("parent", ""))


static func guardian_of(zone_id: String) -> Dictionary:
	return get_zone(zone_id).get("guardian", {}) as Dictionary


static func short_name(zone_id: String) -> String:
	return str(get_zone(zone_id).get("short", zone_id))


## Zonas en el orden del viaje (Bastión, principales y de paso), sin cavernas.
static func route() -> Array[Dictionary]:
	return ZONES.filter(func(z: Dictionary) -> bool: return z["kind"] != "cave")


## Plantas de la caverna de una zona principal, de arriba abajo.
static func caves_of(zone_id: String) -> Array[String]:
	var out: Array[String] = []
	for z: Dictionary in ZONES:
		if z.get("parent", "") == zone_id:
			out.append(str(z["id"]))
	return out


## Zona a `step` pasos en la cadena de portales; "" fuera de ella.
static func neighbor(zone_id: String, step: int) -> String:
	var chain: Array[Dictionary] = route()
	for i: int in range(chain.size()):
		if chain[i]["id"] == zone_id:
			return str(chain[i + step]["id"]) if i + step >= 0 and i + step < chain.size() else ""
	return ""


## Adónde lleva la boca de caverna de una zona: su primera planta o, dentro, la siguiente. "" si no hay.
static func below(zone_id: String) -> String:
	var floors: Array[String] = caves_of(parent_of(zone_id) if is_cave(zone_id) else zone_id)
	var next: int = floors.find(zone_id) + 1
	return floors[next] if next < floors.size() else ""


## Adónde se sale de una caverna: la planta de encima o la zona principal. "" fuera de ellas.
static func above(zone_id: String) -> String:
	if not is_cave(zone_id):
		return ""
	var at: int = caves_of(parent_of(zone_id)).find(zone_id)
	return parent_of(zone_id) if at <= 0 else caves_of(parent_of(zone_id))[at - 1]


## Nivel de la zona para un jugador de player_level. Lo acompaña solo en una ventana sobre su mínimo:
## llegar pronto cuesta y volver con ventaja se nota. La última zona y sus cavernas no tienen techo.
static func level_for(zone_id: String, player_level: int) -> int:
	var z: Dictionary = get_zone(zone_id)
	if int(z.get("tier", 0)) == 0:
		return 1
	var from: int = int(z["min_level"])
	var last: String = str(route()[-1]["id"])
	if zone_id == last or parent_of(zone_id) == last:
		return maxi(from, player_level)
	return clampi(player_level, from, from + LEVEL_ROOM)


## "Nivel 5–8" para el subtítulo de las zonas de paso y las cavernas.
static func level_text(zone_id: String) -> String:
	var from: int = int(get_zone(zone_id).get("min_level", 1))
	return "Nivel %d+" % from if level_for(zone_id, 999) == 999 else "Nivel %d–%d" % [from, from + LEVEL_ROOM]
