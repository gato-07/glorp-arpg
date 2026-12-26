class_name CodexData
extends RefCounted
## Fichas del códice. Solo lo justo: quién es, dónde está y qué hace en el juego.
## La historia del mundo se escribirá con el usuario; no ampliar estos textos por cuenta propia.

const CATEGORIES: Array[String] = ["Bastión", "Criaturas", "Jefes"]

## id = tipo de enemigo o jefe, o id del NPC. `sprite` es el id para PixelArtFactory.
const ENTRIES: Array[Dictionary] = [
	{"id": "merchant", "category": "Bastión", "name": "Bibb Tresbolsas", "role": "Mercader", "sprite": "npc_merchant", "zone": "hub",
		"text": "Vende equipo y consumibles a cambio de Esquirlas. Renueva su género cuando subes de nivel o derrotas a un jefe."},
	{"id": "trainer", "category": "Bastión", "name": "Orvelia, la Séptima Mano", "role": "Maestra", "sprite": "npc_trainer", "zone": "hub",
		"text": "Convierte tus puntos de atributo en fuerza real. Es la única que puede hacerlo."},
	{"id": "spore_crawler", "category": "Criaturas", "name": "Reptador de Esporas", "role": "Cuerpo a cuerpo", "sprite": "spore_crawler", "zone": "overworld",
		"text": "Se arrastra hasta su presa y muerde. Se agazapa justo antes de atacar."},
	{"id": "void_acolyte", "category": "Criaturas", "name": "Acólito del Vacío", "role": "A distancia", "sprite": "void_acolyte", "zone": "overworld",
		"text": "Lanza proyectiles de Magia Oscura, lentos pero dañinos, y procura mantener la distancia."},
	{"id": "coil_drone", "category": "Criaturas", "name": "Dron de Bobina", "role": "A distancia", "sprite": "coil_drone", "zone": "overworld",
		"text": "Máquina voladora y rápida. Dispara descargas de Tech Bizarra."},
	{"id": "volt_leech", "category": "Criaturas", "name": "Sanguijuela Voltaica", "role": "Emboscada", "sprite": "volt_leech", "zone": "volt_marsh",
		"text": "Se desliza bajo el agua y salta sobre quien se acerca, soltando una descarga al caer."},
	{"id": "bone_sentinel", "category": "Criaturas", "name": "Centinela de Hueso", "role": "Defensor", "sprite": "bone_sentinel", "zone": "bone_clockwork",
		"text": "Avanza despacio tras su escudo, que frena los golpes de frente. Es vulnerable después de atacar."},
	{"id": "boss_matriarch", "category": "Jefes", "name": "Matriarca Fúngica", "role": "Jefa del Páramo de Esporas", "sprite": "boss_matriarch", "zone": "overworld",
		"text": "Dispara espirales de esporas, siembra pústulas que estallan y embiste."},
	{"id": "boss_colossus", "category": "Jefes", "name": "Coloso de Escoria", "role": "Jefe de la Forja Cenicienta", "sprite": "boss_colossus", "zone": "ashen_foundry",
		"text": "Lento y durísimo. Arroja magma en abanico, salta para aplastar y agrieta el suelo en cruz."},
	{"id": "boss_seraph", "category": "Jefes", "name": "Serafín Criogénico", "role": "Jefe del Páramo Cristalino", "sprite": "boss_seraph", "zone": "crystal_glacier",
		"text": "Flota, se teletransporta y ataca con prismas y estrellas de hielo."},
	{"id": "boss_eel", "category": "Jefes", "name": "Anguila Madre", "role": "Jefa de la Ciénaga Voltaica", "sprite": "boss_eel", "zone": "volt_marsh",
		"text": "Se sumerge, emerge bajo su presa y electrifica el suelo a su alrededor."},
	{"id": "boss_bonewright", "category": "Jefes", "name": "Relojero de Hueso", "role": "Jefe del Osario Mecánico", "sprite": "boss_bonewright", "zone": "bone_clockwork",
		"text": "Ataca al compás: barre con agujas de reloj, lanza engranajes y levanta centinelas."},
	{"id": "boss_archon", "category": "Jefes", "name": "Arconte Crono-Viscoso", "role": "Jefe de la Catedral de la Bobina Oscura", "sprite": "boss_archon", "zone": "dungeon_boss",
		"text": "Combina abanicos de Vacío, anillos eléctricos y un pulso que lo abarca todo."},
]


static func get_entry(id: String) -> Dictionary:
	for e: Dictionary in ENTRIES:
		if e["id"] == id:
			return e
	return {}
