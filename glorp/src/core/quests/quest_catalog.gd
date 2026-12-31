class_name QuestCatalog
extends RefCounted
## Catálogo de encargos de Juan: cadena principal (13 encargos repartidos entre los 9 jefes)
## y plantillas repetibles sin fin al terminarla.

const MAX_SKILL_POINTS_IN_CHAIN: int = 2
## Entregado este, los ratos sin encargo principal a mano se llenan con repetibles.
const REPEATS_FROM: String = "q_mug"
## Desde esta zona Juan da raros; antes, mágicos con sus dos afijos.
const RARE_FROM_TIER: int = 3
const RARE_AFFIXES: int = 3
const MAGIC_AFFIXES: int = 2

## Cadena principal en orden de progreso por zonas.
## Todo el premio sale de la ZONA del encargo, no de quien lo entrega: hacerlo tarde no lo mejora.
## xp_pct: fracción de lo que cuesta subir un nivel al nivel de esa zona.
## reward_choice: si es true, al entregar se elige 1 de 3 objetos (mágicos en las dos primeras zonas,
## raros de 3 afijos después), siempre por debajo de lo que garantiza el jefe de la zona.
## skill_point: puntos de habilidad extra (máximo 2 en toda la cadena).
const MAIN_QUESTS: Array[Dictionary] = [
	{
		"id": "q_sandwich",
		"order": 0,
		"title": "Tráeme un sándwich de jamón y queso",
		"prompt": "Oye, ya que sales al páramo… ¿me traes un sándwich de jamón y queso? Lo tiene la Matriarca Fúngica. Ni idea de por qué, la verdad.",
		"item_id": "quest_sandwich",
		"boss_type": "boss_matriarch",
		"zone_id": "overworld",
		"req_tier": 1,
		"shards": 30,
		"xp_pct": 0.10,
		"reward_choice": true,
		"skill_point": 0,
	},
	{
		"id": "q_umbrella",
		"order": 1,
		"title": "Un paraguas plegable",
		"prompt": "Parece que hoy vuelve a llover y me dejé el paraguas por el Páramo de Esporas. Seguro que la Matriarca lo recogió.",
		"item_id": "quest_umbrella",
		"boss_type": "boss_matriarch",
		"zone_id": "overworld",
		"req_tier": 1,
		"shards": 34,
		"xp_pct": 0.10,
		"reward_choice": false,
		"skill_point": 0,
	},
	{
		"id": "q_bulb",
		"order": 2,
		"title": "Una bombilla de luz cálida",
		"prompt": "Se me ha fundido la lámpara de la mesilla. Me han dicho que el Coloso de Escoria guarda una bombilla de luz cálida en la Forja.",
		"item_id": "quest_bulb",
		"boss_type": "boss_colossus",
		"zone_id": "ashen_foundry",
		"req_tier": 2,
		"shards": 42,
		"xp_pct": 0.11,
		"reward_choice": true,
		"skill_point": 0,
	},
	{
		"id": "q_tupper",
		"order": 3,
		"title": "El táper con su tapa",
		"prompt": "Hice lentejas para cuatro días y no encuentro un táper que cierre bien. El Coloso tenía uno de los buenos, con goma y todo.",
		"item_id": "quest_tupper",
		"boss_type": "boss_colossus",
		"zone_id": "ashen_foundry",
		"req_tier": 2,
		"shards": 48,
		"xp_pct": 0.11,
		"reward_choice": false,
		"skill_point": 0,
	},
	{
		"id": "q_keys",
		"order": 4,
		"title": "Las llaves de casa",
		"prompt": "Me cerré la puerta con las llaves dentro. Un clásico. Por lo visto el Serafín Criogénico lleva el juego de repuesto encima.",
		"item_id": "quest_keys",
		"boss_type": "boss_seraph",
		"zone_id": "crystal_glacier",
		"req_tier": 3,
		"shards": 56,
		"xp_pct": 0.12,
		"reward_choice": false,
		"skill_point": 1,
	},
	{
		"id": "q_charger",
		"order": 5,
		"title": "Un cargador que funcione",
		"prompt": "El cable que tengo solo carga si lo sujeto con un libro. Si ves a la Anguila Madre, quítale el cargador bueno que guarda.",
		"item_id": "quest_charger",
		"boss_type": "boss_eel",
		"zone_id": "volt_marsh",
		"req_tier": 4,
		"shards": 64,
		"xp_pct": 0.13,
		"reward_choice": true,
		"skill_point": 0,
	},
	{
		"id": "q_bill",
		"order": 6,
		"title": "El recibo de la luz",
		"prompt": "Me piden el último recibo de la luz para un trámite y no aparece. Me suena que acabó en la ciénaga, con la Anguila Madre.",
		"item_id": "quest_bill",
		"boss_type": "boss_eel",
		"zone_id": "volt_marsh",
		"req_tier": 4,
		"shards": 70,
		"xp_pct": 0.13,
		"reward_choice": false,
		"skill_point": 0,
	},
	{
		"id": "q_battery",
		"order": 7,
		"title": "Una pila de botón",
		"prompt": "Se me ha parado el reloj de pulsera. Necesito una pila de botón normal y corriente; el Relojero de Hueso tiene de sobra.",
		"item_id": "quest_battery",
		"boss_type": "boss_bonewright",
		"zone_id": "bone_clockwork",
		"req_tier": 5,
		"shards": 78,
		"xp_pct": 0.14,
		"reward_choice": true,
		"skill_point": 0,
	},
	{
		"id": "q_remote",
		"order": 8,
		"title": "Un mando universal",
		"prompt": "Encontré un aparato con pantalla y me falta el mando. El Relojero lo tiene en su mesa, pegado con cinta aislante.",
		"item_id": "quest_remote",
		"boss_type": "boss_bonewright",
		"zone_id": "bone_clockwork",
		"req_tier": 5,
		"shards": 84,
		"xp_pct": 0.14,
		"reward_choice": false,
		"skill_point": 0,
	},
	{
		"id": "q_mug",
		"order": 9,
		"title": "Mi taza de café",
		"prompt": "Un favor de los importantes: mi taza blanca de café. El Arconte Crono-Viscoso la puso en un altar. A mí me vale para el desayuno.",
		"item_id": "quest_mug",
		"boss_type": "boss_archon",
		"zone_id": "dungeon_boss",
		"req_tier": 6,
		"shards": 100,
		"xp_pct": 0.15,
		"reward_choice": true,
		"skill_point": 1,
	},
	{
		"id": "q_sunglasses",
		"order": 10,
		"title": "Unas gafas de sol",
		"prompt": "Con tanto reflejo no hay quien lea el periódico. El Escorpión de Vidrio tiene unas gafas de sol. No sé para qué, con esos ojos.",
		"item_id": "quest_sunglasses",
		"boss_type": "boss_scorpion",
		"zone_id": "glass_dunes",
		"req_tier": 7,
		"shards": 112,
		"xp_pct": 0.15,
		"reward_choice": true,
		"skill_point": 0,
	},
	{
		"id": "q_candles",
		"order": 11,
		"title": "Velas de cumpleaños",
		"prompt": "Tengo una tarta y ninguna vela. La Reina de Ámbar vive rodeada de cera; alguna habrá salido con forma de vela.",
		"item_id": "quest_candles",
		"boss_type": "boss_queen",
		"zone_id": "amber_hive",
		"req_tier": 8,
		"shards": 124,
		"xp_pct": 0.15,
		"reward_choice": true,
		"skill_point": 0,
	},
	{
		"id": "q_bookmark",
		"order": 12,
		"title": "Un marcapáginas",
		"prompt": "Llevo años en la página cuarenta y algo, y siempre la pierdo. El Bibliotecario sin Fondo tendrá un marcapáginas. El libro ya lo tengo yo.",
		"item_id": "quest_bookmark",
		"boss_type": "boss_librarian",
		"zone_id": "endless_archive",
		"req_tier": 9,
		"shards": 140,
		"xp_pct": 0.15,
		"reward_choice": true,
		"skill_point": 0,
	},
]

## Plantillas repetibles sin fin (una por jefe), activas al terminar la cadena principal.
const REPEATABLE_TEMPLATES: Array[Dictionary] = [
	{
		"tpl_id": "rep_matriarch",
		"title": "Otro sándwich de jamón y queso",
		"prompt": "Me supo tan bien el otro sándwich que repetiría. Si pasas por el Páramo de Esporas, ya sabes.",
		"item_id": "quest_sandwich",
		"boss_type": "boss_matriarch",
		"zone_id": "overworld",
		"shards": 18,
		"xp_pct": 0.04,
	},
	{
		"tpl_id": "rep_colossus",
		"title": "Otra bombilla de repuesto",
		"prompt": "Se fundió la del pasillo ahora. Si bajas a la Forja Cenicienta, tráeme otra bombilla de las del Coloso.",
		"item_id": "quest_bulb",
		"boss_type": "boss_colossus",
		"zone_id": "ashen_foundry",
		"shards": 24,
		"xp_pct": 0.05,
	},
	{
		"tpl_id": "rep_seraph",
		"title": "Otra copia de las llaves",
		"prompt": "Mejor tener un juego de repuesto a mano, por si las moscas. El Serafín Criogénico siempre guarda unas.",
		"item_id": "quest_keys",
		"boss_type": "boss_seraph",
		"zone_id": "crystal_glacier",
		"shards": 30,
		"xp_pct": 0.05,
	},
	{
		"tpl_id": "rep_eel",
		"title": "Otro cargador de reserva",
		"prompt": "Nunca sobra un cargador que funcione a la primera. Si vuelves a la Ciénaga Voltaica, me haces un favor.",
		"item_id": "quest_charger",
		"boss_type": "boss_eel",
		"zone_id": "volt_marsh",
		"shards": 36,
		"xp_pct": 0.06,
	},
	{
		"tpl_id": "rep_bonewright",
		"title": "Otra pila de botón",
		"prompt": "El despertador ya empieza a atrasar. Si te cruzas con el Relojero de Hueso, píllame una pila.",
		"item_id": "quest_battery",
		"boss_type": "boss_bonewright",
		"zone_id": "bone_clockwork",
		"shards": 42,
		"xp_pct": 0.06,
	},
	{
		"tpl_id": "rep_archon",
		"title": "Otra taza de café normal",
		"prompt": "Para cuando venga visita, que solo tengo una. El Arconte Crono-Viscoso sigue guardando vajilla.",
		"item_id": "quest_mug",
		"boss_type": "boss_archon",
		"zone_id": "dungeon_boss",
		"shards": 50,
		"xp_pct": 0.07,
	},
	{
		"tpl_id": "rep_scorpion",
		"title": "Otras gafas de sol",
		"prompt": "Me senté encima de las otras. Si vuelves por las Dunas de Vidrio, el Escorpión seguro que tiene más pares.",
		"item_id": "quest_sunglasses",
		"boss_type": "boss_scorpion",
		"zone_id": "glass_dunes",
		"shards": 56,
		"xp_pct": 0.07,
	},
	{
		"tpl_id": "rep_queen",
		"title": "Otra caja de velas",
		"prompt": "Este año también cumplo. Si pasas por la Colmena de Ámbar, ya sabes a quién pedírselas.",
		"item_id": "quest_candles",
		"boss_type": "boss_queen",
		"zone_id": "amber_hive",
		"shards": 62,
		"xp_pct": 0.07,
	},
	{
		"tpl_id": "rep_librarian",
		"title": "Otro marcapáginas",
		"prompt": "He empezado un segundo libro. El Bibliotecario sin Fondo no echará en falta otro marcapáginas.",
		"item_id": "quest_bookmark",
		"boss_type": "boss_librarian",
		"zone_id": "endless_archive",
		"shards": 68,
		"xp_pct": 0.07,
	},
]


static func get_main(quest_id: String) -> Dictionary:
	for q: Dictionary in MAIN_QUESTS:
		if str(q["id"]) == quest_id:
			return q
	return {}


static func is_main(quest_id: String) -> bool:
	return not get_main(quest_id).is_empty()


static func get_repeatable_template(tpl_id: String) -> Dictionary:
	for tpl: Dictionary in REPEATABLE_TEMPLATES:
		if str(tpl["tpl_id"]) == tpl_id:
			return tpl
	return {}


## Nivel de lo que se recibe: el de la zona, como mucho el que tiene cuando la visita el jugador.
static func reward_level(quest: Dictionary, player_level: int) -> int:
	return ZoneRegistry.level_for(str(quest.get("zone_id", "overworld")), player_level)


static func reward_tier(quest: Dictionary) -> int:
	return maxi(1, ZoneRegistry.tier_of(str(quest.get("zone_id", "overworld"))))


static func reward_rarity(quest: Dictionary) -> int:
	return GameEnums.ItemRarity.RARE if reward_tier(quest) >= RARE_FROM_TIER else GameEnums.ItemRarity.MAGIC


## Lo que se lee en los paneles: «1 de 3 objetos raros de nivel 9».
static func reward_text(quest: Dictionary, player_level: int) -> String:
	return "1 de 3 objetos %s de nivel %d" % ["raros" if reward_rarity(quest) == GameEnums.ItemRarity.RARE else "mágicos", reward_level(quest, player_level)]


static func boss_name_for(boss_type: String) -> String:
	for z: Dictionary in ZoneRegistry.ZONES:
		if str(z.get("boss", "")) == boss_type:
			return str(z.get("boss_name", boss_type))
	return boss_type


static func zone_name_for(zone_id: String) -> String:
	return ZoneRegistry.short_name(zone_id)


static func zone_accent_for(zone_id: String) -> Color:
	var z: Dictionary = ZoneRegistry.get_zone(zone_id)
	return z.get("accent", UiTheme.BRASS_BRIGHT) as Color
