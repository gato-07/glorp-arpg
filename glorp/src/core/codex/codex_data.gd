class_name CodexData
extends RefCounted
## Fichas del códice. Historia del mundo según docs/LORE.md (solo Canon).

const CATEGORIES: Array[String] = ["Mundo", "Bastión", "Criaturas", "Jefes"]

## id = tipo de enemigo o jefe, id del NPC o ficha de mundo. `sprite` es el id para PixelArtFactory.
## `always_discovered` marca fichas visibles desde el inicio sin depender de GameState.codex.
const ENTRIES: Array[Dictionary] = [
	{"id": "world_earth", "category": "Mundo", "name": "La Tierra, 2711", "role": "Registro planetario", "sprite": "lore_earth", "zone": "", "always_discovered": true, "accent": Color("#54A0DF"),
		"text": "Planeta Tierra, año 2711. Sigue girando, que ya es bastante. Hoy casi nadie recuerda qué era este mundo ni para qué servían sus objetos, pero todos los usan con mucha seguridad."},
	{"id": "world_asteroid", "category": "Mundo", "name": "El Asteroide", "role": "Incidente atmosférico", "sprite": "lore_asteroid", "zone": "", "always_discovered": true, "accent": Color("#74EB5E"),
		"text": "Hace cientos de años pasó cerca de la Tierra, no chocó y dejó la atmósfera llena de polvo. De dónde venía y si fue casualidad: [CENSURADO]. No ha vuelto para pedir disculpas."},
	{"id": "world_glorp", "category": "Mundo", "name": "El Glorp", "role": "Material particulado", "sprite": "lore_glorp", "zone": "", "always_discovered": true, "accent": Color("#4FE366"),
		"text": "Al tocar el agua, el polvo del asteroide se vuelve viscoso; el equipo científico ([CENSURADO]) lo llamó glorp. Da energía y reacciones bizarras. No se recomienda lamerlo. Se recomendó tarde."},
	{"id": "world_magic", "category": "Mundo", "name": "La Magia", "role": "Glorp en reacción", "sprite": "lore_magic", "zone": "", "always_discovered": true, "accent": Color("#42F5E6"),
		"text": "Lo que se llama magia es glorp reaccionando al infundir cualquier objeto. Por eso magia y tecnología se cruzan en todas partes. La garantía no cubre efectos arcanos."},
	{"id": "world_censorship", "category": "Mundo", "name": "Guerras y Censura", "role": "Expediente incompleto", "sprite": "lore_censorship", "zone": "", "always_discovered": true, "accent": Color("#CF3242"),
		"text": "Tras el glorp llegaron las guerras y una censura meticulosa. Quién luchó, quién borró los archivos y si aún queda alguien haciéndolo es [CENSURADO]. El contexto se perdió."},
	{"id": "world_dump", "category": "Mundo", "name": "El Vertedero", "role": "Dimensión residual", "sprite": "lore_dump", "zone": "", "always_discovered": true, "accent": Color("#B46BFF"),
		"text": "Dimensión que nació cuando el glorp reaccionó con los pensamientos asquerosos, lujuriosos y negativos de la gente. No admite devoluciones. A veces abre la boca."},
	{"id": "world_ashfrost_pass", "category": "Mundo", "name": "Cumbre de los Refrigeradores", "role": "Zona de paso", "sprite": "prop_fridge", "zone": "", "always_discovered": true, "accent": Color("#8FDCFF"),
		"text": "El glorp interactuó con un gran contenedor de refrigeradores. Fue un accidente. Siguen enterrados, siguen encendidos, y de ahí sale el frío de toda la cumbre."},
	{"id": "world_drowned_rails", "category": "Mundo", "name": "Vías Anegadas", "role": "Zona de paso", "sprite": "prop_dead_signal", "zone": "", "always_discovered": true, "accent": Color("#6FC2A8"),
		"text": "Era una humilde estación de trenes. Su trabajador coleccionaba y reparaba relojes; durante las guerras se refugió en eso mientras el lugar se inundaba de glorp."},
	{"id": "world_overworld_cave", "category": "Mundo", "name": "Gruta de Esporas", "role": "Caverna", "sprite": "prop_cave_shroom", "zone": "", "always_discovered": true, "accent": Color("#6CD97B"),
		"text": "Era una reserva de vida, flora y fauna. El glorp interactuó con su gran red de hongos subterráneos, y el reino fungi desarrolló vida y consciencia."},
	{"id": "world_ashen_foundry_cave", "category": "Mundo", "name": "Gran Fábrica Fundida", "role": "Caverna", "sprite": "prop_giant_bolt", "zone": "", "always_discovered": true, "accent": Color("#FF7A38"),
		"text": "Aquí se fabricaban grandes piezas para ensamblar maquinaria industrial gigantesca. Quedan los pernos. Ninguno es de tu medida."},
	{"id": "world_crystal_glacier_cave", "category": "Mundo", "name": "Sima Cristalina", "role": "Caverna", "sprite": "prop_cave_crystal", "zone": "", "always_discovered": true, "accent": Color("#6CD4FF"),
		"text": "Su Acólito Helado era un ermitaño que vivía aquí. Técnicamente, sigue viviendo aquí."},
	# Provisional: las demás cavernas aún no tienen historia propia.
	{"id": "world_caves", "category": "Mundo", "name": "Cavernas", "role": "Subniveles", "sprite": "cave_mouth_overworld", "zone": "", "always_discovered": true, "accent": Color("#8FB8FF"),
		"text": "Bocas abiertas en las zonas principales que bajan a galerías oscuras y estrechas. Algunas continúan a una segunda planta. Al fondo suele aguardar un guardián."},
	{"id": "merchant", "category": "Bastión", "name": "Bibb Tresbolsas", "role": "Mercader", "sprite": "npc_merchant", "zone": "hub",
		"text": "Vende equipo y consumibles a cambio de Esquirlas. Renueva su género cuando subes de nivel o derrotas a un jefe."},
	{"id": "trainer", "category": "Bastión", "name": "Orvelia, la Séptima Mano", "role": "Maestra", "sprite": "npc_trainer", "zone": "hub",
		"text": "Convierte tus puntos de atributo en fuerza real. Es la única que puede hacerlo."},
	{"id": "cook", "category": "Bastión", "name": "Moraga", "role": "Cocinero", "sprite": "npc_moraga", "zone": "hub",
		"text": "Era un gato; se comió una bolita de glorp y se transformó en cocinero. Sirve comidas que otorgan mejoras temporales y amplía la despensa al subir de nivel."},
	{"id": "juan", "category": "Bastión", "name": "Juan", "role": "Vecino", "sprite": "npc_juan", "zone": "hub",
		"text": "Está en el Bastión desde hace un tiempo. Nadie sabe de dónde salió y él tampoco le da vueltas. Pide favores corrientes que acaban en manos de jefes."},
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


static func is_always_discovered(entry: Dictionary) -> bool:
	return bool(entry.get("always_discovered", false))


static func is_entry_discovered(entry: Dictionary, unlocked: Dictionary) -> bool:
	if entry.is_empty():
		return false
	return is_always_discovered(entry) or unlocked.has(str(entry["id"]))
