class_name CodexData
extends RefCounted
## Fichas del códice. Historia del mundo según docs/LORE.md (solo Canon).

const CATEGORIES: Array[String] = ["Mundo", "Bastión", "Criaturas", "Jefes"]

## id = criatura (su dibujo; ver creature_id) o jefe, id del NPC o ficha de mundo. `sprite` es el id para PixelArtFactory.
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
	{"id": "world_glass_dunes", "category": "Mundo", "name": "Dunas de Vidrio", "role": "Zona principal", "sprite": "prop_fulgurite", "zone": "", "always_discovered": true, "accent": Color("#4FD8C8"),
		"text": "Arena rosada y vidrio donde cayó algún rayo. Asoman ruinas a medio enterrar. Se recomienda calzado cerrado."},
	{"id": "world_amber_hive", "category": "Mundo", "name": "Colmena de Ámbar", "role": "Zona principal", "sprite": "prop_amber_block", "zone": "", "always_discovered": true, "accent": Color("#FFB52E"),
		"text": "Celdas de cera del tamaño de una casa, comunicadas por pasillos de miel espesa. El ámbar guarda cosas dentro. No las devuelve."},
	{"id": "world_endless_archive", "category": "Mundo", "name": "Archivo sin Fondo", "role": "Zona principal", "sprite": "prop_paper_lantern", "zone": "", "always_discovered": true, "accent": Color("#8FA8FF"),
		"text": "Estanterías hasta donde alcanza la vista y después más estanterías. La tinta gotea. Se ruega silencio, aunque nadie sabe quién lo ruega."},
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
	# Una por criatura y zona. Las cinco primeras especies conservan su id de siempre (partidas viejas).
	{"id": "spore_crawler", "category": "Criaturas", "name": "Reptador de Esporas", "role": "Cuerpo a cuerpo", "sprite": "spore_crawler", "zone": "overworld",
		"text": "Se arrastra hasta su presa y muerde. Se agazapa justo antes de atacar."},
	{"id": "coil_drone", "category": "Criaturas", "name": "Esporón Flotante", "role": "A distancia", "sprite": "coil_drone_spore", "zone": "overworld",
		"text": "Flota en círculos y dispara polen a toda prisa. No es alergia: es puntería."},
	{"id": "void_acolyte_spore", "category": "Criaturas", "name": "Micelita del Páramo", "role": "A distancia", "sprite": "void_acolyte_spore", "zone": "overworld",
		"text": "Guarda las distancias y lanza esporas lentas y pesadas. El sombrero es suyo."},
	{"id": "spore_crawler_ember", "category": "Criaturas", "name": "Reptador de Lava", "role": "Cuerpo a cuerpo", "sprite": "spore_crawler_ember", "zone": "ashen_foundry",
		"text": "Un volcán con patas. Se agacha antes de morder, y muerde caliente."},
	{"id": "coil_drone_ember", "category": "Criaturas", "name": "Caldera Volante", "role": "A distancia", "sprite": "coil_drone_ember", "zone": "ashen_foundry",
		"text": "Rodea a su presa y escupe escoria. Pierde vapor, no velocidad."},
	{"id": "void_acolyte_ember", "category": "Criaturas", "name": "Fogonero de Brasas", "role": "A distancia", "sprite": "void_acolyte_ember", "zone": "ashen_foundry",
		"text": "Lanza brasas lentas desde lejos. Si te acercas, retrocede echando humo."},
	{"id": "spore_crawler_fridge", "category": "Criaturas", "name": "Neverita Mordedora", "role": "Cuerpo a cuerpo", "sprite": "spore_crawler_fridge", "zone": "ashfrost_pass",
		"text": "Se acerca con la puerta entornada y la cierra encima de ti."},
	{"id": "coil_drone_fridge", "category": "Criaturas", "name": "Compresor Errante", "role": "A distancia", "sprite": "coil_drone_fridge", "zone": "ashfrost_pass",
		"text": "Zumba a tu alrededor y dispara latas. Están frías."},
	{"id": "void_acolyte_fridge", "category": "Criaturas", "name": "Heladero Enterrado", "role": "A distancia", "sprite": "void_acolyte_fridge", "zone": "ashfrost_pass",
		"text": "Lanza bolas de frío desde lejos. No pregunta el sabor."},
	{"id": "spore_crawler_ice", "category": "Criaturas", "name": "Rastrero de Escarcha", "role": "Cuerpo a cuerpo", "sprite": "spore_crawler_ice", "zone": "crystal_glacier",
		"text": "Camina bajo su propio iceberg. Se agazapa justo antes de atacar."},
	{"id": "coil_drone_ice", "category": "Criaturas", "name": "Prisma del Glaciar", "role": "A distancia", "sprite": "coil_drone_ice", "zone": "crystal_glacier",
		"text": "Gira sin parar y dispara carámbanos rápidos."},
	{"id": "void_acolyte_ice", "category": "Criaturas", "name": "Acólito Escarchado", "role": "A distancia", "sprite": "void_acolyte_ice", "zone": "crystal_glacier",
		"text": "Lanza escarcha lenta y se aparta si alguien se le acerca."},
	{"id": "volt_leech", "category": "Criaturas", "name": "Sanguijuela Voltaica", "role": "Emboscada", "sprite": "volt_leech", "zone": "volt_marsh",
		"text": "Se desliza bajo el agua y salta sobre quien se acerca, soltando una descarga al caer."},
	{"id": "spore_crawler_marsh", "category": "Criaturas", "name": "Sapo de Junco", "role": "Cuerpo a cuerpo", "sprite": "spore_crawler_marsh", "zone": "volt_marsh",
		"text": "Se arrastra entre los juncos y muerde. Las antenas son para saber dónde."},
	{"id": "coil_drone_marsh", "category": "Criaturas", "name": "Bombilla de Ciénaga", "role": "A distancia", "sprite": "coil_drone_marsh", "zone": "volt_marsh",
		"text": "Vuela en círculos y suelta arcos eléctricos. Nadie ha encontrado el interruptor."},
	{"id": "void_acolyte_marsh", "category": "Criaturas", "name": "Junquero Voltaico", "role": "A distancia", "sprite": "void_acolyte_marsh", "zone": "volt_marsh",
		"text": "Mantiene la distancia y lanza orbes cargados, lentos pero dañinos."},
	{"id": "volt_leech_rails", "category": "Criaturas", "name": "Sanguijuela de Riel", "role": "Emboscada", "sprite": "volt_leech_rails", "zone": "drowned_rails",
		"text": "Nada bajo el agua y salta puntual sobre quien se acerca."},
	{"id": "coil_drone_rails", "category": "Criaturas", "name": "Semáforo Errante", "role": "A distancia", "sprite": "coil_drone_rails", "zone": "drowned_rails",
		"text": "Da vueltas y dispara. Todas sus señales significan lo mismo."},
	{"id": "bone_sentinel_rails", "category": "Criaturas", "name": "Guardabarreras", "role": "Defensor", "sprite": "bone_sentinel_rails", "zone": "drowned_rails",
		"text": "Su reloj frena los golpes de frente. Tras el mazazo se queda sin guardia."},
	{"id": "void_acolyte_rails", "category": "Criaturas", "name": "Farolero Anegado", "role": "A distancia", "sprite": "void_acolyte_rails", "zone": "drowned_rails",
		"text": "Lanza luces lentas desde lejos. Alumbra más de lo que conviene."},
	{"id": "bone_sentinel", "category": "Criaturas", "name": "Centinela de Hueso", "role": "Defensor", "sprite": "bone_sentinel", "zone": "bone_clockwork",
		"text": "Avanza despacio tras su escudo, que frena los golpes de frente. Es vulnerable después de atacar."},
	{"id": "void_acolyte_bone", "category": "Criaturas", "name": "Diácono de Cuerda", "role": "A distancia", "sprite": "void_acolyte_bone", "zone": "bone_clockwork",
		"text": "Lanza ascuas sin acercarse. Hay que darle cuerda; alguien se la da."},
	{"id": "coil_drone_bone", "category": "Criaturas", "name": "Cráneo de Cuerda", "role": "A distancia", "sprite": "coil_drone_bone", "zone": "bone_clockwork",
		"text": "Vuela en círculos y dispara engranajes. Le sobran."},
	{"id": "volt_leech_bone", "category": "Criaturas", "name": "Espinazo de Muelle", "role": "Emboscada", "sprite": "volt_leech_bone", "zone": "bone_clockwork",
		"text": "Repta oculto y salta como lo que es: un muelle con dientes."},
	{"id": "void_acolyte", "category": "Criaturas", "name": "Acólito del Vacío", "role": "A distancia", "sprite": "void_acolyte", "zone": "dungeon_boss",
		"text": "Lanza proyectiles de Magia Oscura, lentos pero dañinos, y procura mantener la distancia."},
	{"id": "coil_drone_crypt", "category": "Criaturas", "name": "Incensario Oscuro", "role": "A distancia", "sprite": "coil_drone_crypt", "zone": "dungeon_boss",
		"text": "Gira a tu alrededor y suelta descargas violetas. El olor es lo de menos."},
	{"id": "spore_crawler_crypt", "category": "Criaturas", "name": "Gárgola de Nave", "role": "Cuerpo a cuerpo", "sprite": "spore_crawler_crypt", "zone": "dungeon_boss",
		"text": "Se agazapa y muerde. Bajó de la cornisa y no piensa volver."},
	{"id": "bone_sentinel_crypt", "category": "Criaturas", "name": "Custodio de Vidriera", "role": "Defensor", "sprite": "bone_sentinel_crypt", "zone": "dungeon_boss",
		"text": "Avanza tras su vidriera, que frena los golpes de frente. Atácalo cuando la baje."},
	{"id": "glass_scarab_dune", "category": "Criaturas", "name": "Escarabajo de Vidrio", "role": "Embestida", "sprite": "glass_scarab_dune", "zone": "glass_dunes",
		"text": "Se hace bola, marca una línea y embiste. Después queda volcado: es el momento."},
	{"id": "spore_crawler_dune", "category": "Criaturas", "name": "Ermitaño de Ánfora", "role": "Cuerpo a cuerpo", "sprite": "spore_crawler_dune", "zone": "glass_dunes",
		"text": "Muerde con la pinza grande. La casa es de segunda mano."},
	{"id": "coil_drone_dune", "category": "Criaturas", "name": "Obelisco Errante", "role": "A distancia", "sprite": "coil_drone_dune", "zone": "glass_dunes",
		"text": "Flota alrededor de su presa y dispara esquirlas de vidrio."},
	{"id": "bone_sentinel_dune", "category": "Criaturas", "name": "Coloso de Arenisca", "role": "Defensor", "sprite": "bone_sentinel_dune", "zone": "glass_dunes",
		"text": "Lento y bien cubierto por su escudo de vidrio. Tras golpear, se descubre."},
	{"id": "amber_wasp_hive", "category": "Criaturas", "name": "Avispa de Ámbar", "role": "Enjambre", "sprite": "amber_wasp_hive", "zone": "amber_hive",
		"text": "Vuela en grupo, marca el suelo y pica en picado. Le cuesta remontar."},
	{"id": "spore_crawler_hive", "category": "Criaturas", "name": "Oruga de Panal", "role": "Cuerpo a cuerpo", "sprite": "spore_crawler_hive", "zone": "amber_hive",
		"text": "Avanza a pliegues y muerde. Lleva las provisiones encima."},
	{"id": "bone_sentinel_hive", "category": "Criaturas", "name": "Guardia de Cera", "role": "Defensor", "sprite": "bone_sentinel_hive", "zone": "amber_hive",
		"text": "Frena los golpes con una celda llena de miel. Queda abierta tras el mazazo."},
	{"id": "void_acolyte_hive", "category": "Criaturas", "name": "Cirio Goteante", "role": "A distancia", "sprite": "void_acolyte_hive", "zone": "amber_hive",
		"text": "Lanza gotas de cera ardiente desde lejos. Se consume, pero sin prisa."},
	{"id": "ink_tome_archive", "category": "Criaturas", "name": "Tomo de Tinta", "role": "Resistente", "sprite": "ink_tome_archive", "zone": "endless_archive",
		"text": "Cerrado casi no siente los golpes. Se abre para lanzar páginas y se queda en blanco."},
	{"id": "void_acolyte_archive", "category": "Criaturas", "name": "Escriba Plegado", "role": "A distancia", "sprite": "void_acolyte_archive", "zone": "endless_archive",
		"text": "Escribe una hoja en el aire y te la lanza. No admite correcciones."},
	{"id": "coil_drone_archive", "category": "Criaturas", "name": "Farolillo de Tinta", "role": "A distancia", "sprite": "coil_drone_archive", "zone": "endless_archive",
		"text": "Revolotea y dispara tinta encendida. Alumbra lo justo para apuntar."},
	{"id": "volt_leech_archive", "category": "Criaturas", "name": "Lombriz de Biblioteca", "role": "Emboscada", "sprite": "volt_leech_archive", "zone": "endless_archive",
		"text": "Nada bajo la tinta y salta sobre quien pasa. Lee mucho; digiere más."},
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
	{"id": "boss_scorpion", "category": "Jefes", "name": "Escorpión de Vidrio", "role": "Jefe de las Dunas de Vidrio", "sprite": "boss_scorpion", "zone": "glass_dunes",
		"text": "Cava bajo la arena, levanta cristales y dispara un rayo que rebota en ellos. Sus esquirlas también rebotan."},
	{"id": "boss_queen", "category": "Jefes", "name": "Reina de Ámbar", "role": "Jefa de la Colmena de Ámbar", "sprite": "boss_queen", "zone": "amber_hive",
		"text": "Derrama miel que frena el paso, hace estallar el panal por colores y llama a sus avispas."},
	{"id": "boss_librarian", "category": "Jefes", "name": "Bibliotecario sin Fondo", "role": "Jefe del Archivo sin Fondo", "sprite": "boss_librarian", "zone": "endless_archive",
		"text": "Cierra el paso con estanterías, lanza páginas que van y vuelven, y tacha el suelo con tinta."},
]


## Ficha de una criatura según su dibujo (FoeLooks). El guardián comparte la de su especie.
static func creature_id(look: String) -> String:
	var id: String = look.trim_suffix(FoeLooks.CHIEF)
	return "coil_drone" if id == "coil_drone_spore" else id


## Dibujos de la categoría Criaturas, para prepararlos al abrir el códice.
static func creature_sprites() -> Array[String]:
	var out: Array[String] = []
	for e: Dictionary in ENTRIES:
		if e["category"] == "Criaturas":
			out.append(str(e["sprite"]))
	return out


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
