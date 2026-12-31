class_name NpcDialogue
extends RefCounted
## Guion de los NPC del lobby. Los datos van en LINES[npc][momento]; greeting() elige según lo vivido.
## Añadir una charla o un comentario es añadir una línea.

const MERCHANT: String = "merchant"
const TRAINER: String = "trainer"
const COOK: String = "cook"
const JUAN: String = "juan"

const NAMES: Dictionary = {
	MERCHANT: "Bibb Tresbolsas",
	TRAINER: "Orvelia, la Séptima Mano",
	COOK: "Moraga",
	JUAN: "Juan",
}

const LINES: Dictionary = {
	MERCHANT: {
		"first": [
			"¡Jeh! Cara nueva, y con todos los dientes. Acércate, forastero. Bibb tiene lo que buscas. Y lo que no deberías buscar.",
			"Psst. Aquí, forastero. ¿Ves este abrigo? Pesa más que una conciencia. Y está todo en venta.",
		],
		"return": [
			"¡Ah, mi cliente favorito! Se lo digo a todos los que vuelven. Son pocos.",
			"Jeh, jeh… Ya oía tintinear esas esquirlas desde la plaza.",
			"¡Bienvenido, forastero! Mercancía fresca. Bueno… fresca para estar enterrada.",
			"Mira despacio. Toca rápido. Paga antes de lo segundo.",
			"Baja la voz y sube la bolsa, amigo. Hoy hay género del bueno.",
			"¿Otra vez por aquí? Eso es que sigues entero. Más o menos.",
		],
		"death": [
			"¡Jeh! Otra vez chorreando glorp. Te sienta bien. No me toques el género.",
			"Te vi morir, forastero. Muy de cerca. Muy muerto. En fin: ¿quieres ver escudos?",
			"Has vuelto. No sé cómo y no quiero saberlo. La garantía no cubre fallecimientos.",
		],
		"boss_matriarch": ["¿Tumbaste a la Matriarca? ¡Jeh! Llevo una semana estornudando de alegría."],
		"boss_colossus": ["El Coloso de la forja, hecho chatarra… ¿No te habrás guardado un tornillo para Bibb?"],
		"boss_seraph": ["Dicen que el Serafín cayó del cielo de hielo. Dicen que fuiste tú. Yo digo: ¡descuento! …Es broma."],
		"boss_archon": ["Entraste en la Catedral y saliste. Nadie sale. Voy a cobrarte igual, pero con respeto."],
		"boss_scorpion": ["¿Hiciste añicos al Escorpión? ¡Jeh! Trae los trozos grandes. Los vendo como ventanas."],
		"boss_queen": ["¿La Reina de Ámbar? ¡Jeh! Con cuidado al pisar mi alfombra: vienes goteando miel."],
		"boss_librarian": ["¿Venciste al Bibliotecario? Jeh… Oye, ¿no verías por ahí una factura a mi nombre?"],
		"boss_eel": ["¿La Anguila Madre? ¡Jeh! Por fin. Llevaba meses dándole calambre a mi mejor cliente. A mis dos clientes."],
		"boss_bonewright": ["Así que paraste al Relojero. Jeh. Ahora nadie sabe qué hora es. Cobro el doble a partir de las seis."],
		"veteran": [
			"Mírate. Cuando llegaste no levantabas ni mis precios.",
			"Con esos brazos ya puedes cargar mercancía seria. De la que muerde.",
		],
		"broke": [
			"Bolsillos vacíos, ¿eh? Mirar es gratis. Suspirar, casi.",
			"Oigo tus pasos, pero no tus esquirlas. Mal asunto, amigo.",
		],
		"open": [
			"¿Qué va a ser?",
			"Elige bien. O elige caro, jeh.",
			"Todo tiene historia. No la preguntes.",
		],
		"buy": [
			"¡Jeh, jeh! Gracias, forastero.",
			"Buen ojo. El otro que tenía ese ojo también era bueno.",
			"Trato hecho. Sin recibos, sin testigos.",
			"Un placer. Para mí, al menos.",
			"¡Vendido! Límpiale la sangre antes de usarlo.",
		],
		"buy_rare": [
			"Ohh… esa pieza. Me dará pena hasta la cena.",
			"¡Eso es género de reyes! De reyes muertos, pero reyes.",
		],
		"buy_potion": [
			"De un trago. Y no mires el fondo del frasco.",
			"Sabe a óxido. Es que lleva óxido.",
		],
		"poor": [
			"¡Eso no llega, amigo! Vuelve con el bolsillo más gordo.",
			"¿Fiado? Jeh. Fiado se murió en la forja.",
			"Te faltan esquirlas. A mí me falta paciencia.",
		],
		"full": [
			"No te cabe ni una excusa más. Vacía ese petate.",
			"¿Dónde lo vas a meter? ¿En la bota? Haz sitio primero.",
		],
		"sold": [
			"Voló. Y no, no guardo otro debajo del sombrero.",
			"Tarde. Ese ya tiene dueño: tú, probablemente.",
		],
		"sell": [
			"¡Jeh! Trato hecho, forastero. En mis manos esto sube de precio solo.",
			"Buena chatarra. Digo… pieza de colección. Toma tus esquirlas.",
			"Así me gusta: tú vacías la mochila y yo lleno el abrigo.",
			"Pagado al contado. Si era robado, no me lo cuentes.",
		],
		"sell_bulk": [
			"¡Jeh, jeh! Limpieza general. Esto sí que da gusto verlo.",
			"Todo el lote para Bibb. Te quito peso de encima, forastero.",
			"Qué descarga más bonita. Si traes otro saco así, te pongo silla.",
		],
		"no_want": [
			"Eso ni regalado, forastero. Tiene pinta de dar problemas con el papeleo.",
			"Jeh… eso no lo compro. Ni Socio lo quiere morder.",
			"Guárdate eso, amigo. Aquí solo entra género con salida.",
		],
		"buyback": [
			"¿Arrepentido ya, forastero? Jeh. Al mismo precio, por ser tú.",
			"Sabía que volverías a por ello. Ni lo había metido al fondo del abrigo.",
			"Devuelto sin recargo. Pero cuando salgas de expedición, se perdió.",
		],
		"market_open": [
			"Psst… baja la voz, forastero. Esto es la trastienda. Nada de recibos.",
			"¡Jeh! Género que no sale en ningún catálogo. Lee la letra pequeña antes.",
			"Bienvenido al Mercado bizarro. Si brilla raro, es que vale el doble.",
		],
		"market_locked": [
			"Todavía no, forastero. Tumba primero a un jefe y abrimos la trampilla.",
			"Jeh… la trastienda es solo para clientes con cicatriz de jefe.",
		],
		"market_deal": [
			"¡Trato bizarro cerrado! Que no se diga que Bibb no cumple.",
			"Jeh, jeh… valiente decisión, forastero. Que te aproveche.",
			"Hecho. Socio ya ha tachado tu nombre de la lista.",
		],
		"slot_open": [
			"La máquina es honrada, forastero. Los números están ahí escritos. Por eso me da de comer.",
			"Tira de la palanca con cariño. Con el mismo con que yo recojo la bandeja.",
			"Tres bolsas y te llevas algo legendario. Tres polillas y te llevas la experiencia.",
		],
		"slot_lose": [
			"Nada. Pero qué bien ha sonado, ¿eh?",
			"Jeh. Esa esquirla no te quería.",
			"La máquina te lo agradece. Yo también, un poco más.",
			"Polillas. Es el símbolo de tu bolsillo, forastero.",
		],
		"slot_win": [
			"¡Mira, si también escupe! Guárdatelas. O no.",
			"Premio. Pequeño, pero de los que hacen ruido.",
			"Eso sale de mi bandeja, ¿sabes? Jeh. Disfrútalo.",
		],
		"slot_big": [
			"¡Eh, eh, eh! Esas las tenía contadas.",
			"Socio está mordiendo el frasco. No le pasa con cualquiera.",
		],
		"slot_jackpot": [
			"¡Tres bolsas! Las tres mías. Llévatelo antes de que se me pase la honradez.",
		],
		"slot_poor": [
			"Con eso no se mueve ni la palanca, amigo. Vuelve con esquirlas.",
			"La máquina no fía. La enseñé yo.",
		],
		"slot_full": [
			"Haz sitio en el petate. Si salen las tres bolsas, no pienso guardártelo yo.",
		],
		"bj_open": [
			"Siéntate, forastero. Reparto yo. Las cartas no tienen la culpa de nada.",
			"Seis barajas, un tapete y ninguna silla. Las sillas invitan a pensar.",
			"Me planto en diecisiete. Es una norma de la casa y también de mi espalda.",
		],
		"bj_blackjack": [
			"Blackjack. Tres a dos. Socio, no mires.",
			"Veintiuno de salida. Eso no se hace en casa ajena, forastero.",
			"As y figura. Voy a contar las barajas en cuanto te vayas.",
		],
		"bj_win": [
			"Tuyas. Las empujo despacio, a ver si cambias de idea.",
			"Ganas. Lo apunto en la bolsa de las desgracias.",
			"Bien jugado. Lo digo sin mover la cara, que es lo difícil.",
		],
		"bj_dealer_bust": [
			"Me he pasado. Con tres ojos y no la he visto venir.",
			"Demasiadas. Me ocurre también con las bolsas.",
		],
		"bj_lose": [
			"Para la casa. La casa soy yo, y te lo agradece.",
			"Jeh. Faltó poco. Poco es lo que me da de comer.",
			"Recojo. No es nada personal: es aritmética.",
		],
		"bj_bank_natural": [
			"Veintiuno. Yo también me he sorprendido, solo que por dentro.",
			"Blackjack de la casa. Por eso miro antes: para no hacerte sufrir.",
		],
		"bj_bust": [
			"Te has pasado. El veintiuno era ahí atrás.",
			"Una carta de más. Siempre es la última.",
			"Reventado. Limpio el tapete y aquí no ha pasado nada.",
		],
		"bj_push": [
			"Empate. Nadie gana, nadie llora, nadie cena.",
			"Iguales. Coge lo tuyo y hagamos como que no nos hemos visto.",
		],
		"bj_poor": [
			"Con eso no llegas, forastero. El tapete no fía.",
			"Te faltan esquirlas. Acepto disculpas, pero no como pago.",
		],
		"bj_double": [
			"El doble y una sola carta. Así se hacen las leyendas y las deudas.",
			"Doblas. Socio ha dejado de masticar.",
		],
		"bj_split": [
			"Dos manos. Yo también tengo dos y mira dónde estoy.",
			"Separadas. Ahora puedes equivocarte por partida doble.",
		],
		"roulette_open": [
			"Treinta y siete casillas, forastero. La bola solo necesita una. Tú también.",
			"Pon las fichas donde quieras. La bola no mira el tapete. Se lo tengo prohibido.",
			"La rueda está nivelada. Le puse un papel doblado debajo.",
		],
		"roulette_spin": [
			"No va más. Tampoco iba menos.",
			"Ahí va la bola. No la distraigas.",
			"Gira. Es lo único que le pido.",
		],
		"roulette_win": [
			"Ha caído en lo tuyo. Que conste en acta.",
			"Paga la mesa. La mesa soy yo. Jeh.",
			"Has acertado. Lo cuento dos veces, para que duela una.",
		],
		"roulette_straight": [
			"¡Pleno! Treinta y cinco a uno. Voy a necesitar la otra mano para contar.",
			"¡Pleno! Luego hablaré con la bola. A solas.",
		],
		"roulette_lose": [
			"Ha caído al lado. Al lado es un sitio muy amplio.",
			"Nada. La bola lo siente. Las fichas se quedan.",
			"Esa casilla no la tenías. Había treinta y siete, no te culpo.",
		],
		"roulette_poor": [
			"Sin esquirlas no hay fichas, y sin fichas esto es una rueda.",
			"La mesa no fía, forastero. Lo pone en la mesa. Por debajo.",
		],
		"roulette_zero": [
			"Cero. Ni rojo, ni negro, ni tuyo.",
			"El cero. Es un número muy educado: no molesta a nadie y cobro yo.",
		],
		"leave": [
			"Vuelve pronto… o vuelve, sin más.",
			"Que no te maten sin pasar antes por aquí, ¿eh?",
			"Jeh. Hasta la próxima, forastero.",
			"Aquí estaré. El abrigo no me deja correr.",
		],
		"talk": [
			"¿Glorp? Jeh. Cae al agua, se pone viscoso y hace magia. Yo no lo entiendo. Yo lo embotello.",
			"Hace siglos pasó un asteroide de largo. Ni saludó. Dejó todo lleno de polvo y se fue. Como mi primo.",
			"Hubo guerras por el glorp. Ganaron unos. O los otros. El que lo apuntó ya no tiene cabeza para recordarlo.",
			"Hay una palabra prohibida. Prohibieron también decir cuál. Yo llevo años hablando poco, por si acaso.",
			"Mira esto: un cetro antiguo con cuarenta botones. Antes mandaba sobre una caja con gente dentro. Hoy solo manda sobre mí.",
			"Tengo un pergamino sagrado. Dice «dos cafés, un bollo, gracias por su visita». Me emociona cada vez que lo leo.",
			"Vendí un trono con ruedas. Los antiguos pasaban en él ocho horas al día. ¡Ocho! Serían reyes muy ocupados.",
			"El del frasco se llama Socio. Entiende de cuentas. Mastica a los morosos.",
			"El dispensador de la plaza no es mío. Escupe cosas raras y no saluda. Competencia desleal, lo llamo.",
			"¿Qué hay debajo del embozo? Jeh… Eso, forastero, sí que no está en venta.",
		],
		"barks": [
			"Psst… por aquí, forastero.",
			"¿Qué te falta, amigo? ¿Un brazo?",
			"Género raro. Precios raros.",
			"Lo que llevas da pena. Tengo remedio.",
			"Garantía de por vida. La tuya, no la mía.",
			"¿Esquirlas? Las huelo desde aquí.",
			"Si gotea, es que funciona.",
			"Jeh, jeh, jeh…",
		],
	},
	TRAINER: {
		"first": [
			"Has llegado… Descansa la mirada en esta llama. Soy Orvelia. Doy forma a la fuerza de quienes aún caminan. Y de quienes gotean.",
			"Otro viajero que la lluvia no quiso llevarse. Acércate. Lo que hayas aprendido con dolor, yo puedo volverlo fuerza.",
		],
		"return": [
			"Has vuelto, viajero. La vela no se ha apagado.",
			"Escuché tus pasos antes que tu nombre. Son más firmes que ayer.",
			"Bienvenido de nuevo. Toma aliento. Aquí nada te persigue.",
			"La piedra recuerda a pocos. Yo procuro recordarlos a todos.",
			"Sigues en pie. Hay días en que eso ya es una plegaria cumplida.",
		],
		"death": [
			"Caíste, viajero. Y aquí estás, cubierto de glorp hasta las cejas. No sé por qué vuelves. Te he guardado una toalla.",
			"Encendí una vela por ti. Luego entraste por la puerta. Ha sido un funeral muy corto, pero muy bonito.",
			"Respira. Esto no debería ocurrir, y ocurre. Hay días en que el mundo entero se resume así.",
		],
		"boss_matriarch": ["La Matriarca ya no canta entre las esporas. Fue madre de muchos… Llévala contigo con cuidado."],
		"boss_colossus": ["El Coloso duerme al fin. Su fuego fue un deber que nadie le perdonó. Tú lo liberaste."],
		"boss_seraph": ["Incluso el hielo guarda luto por el Serafín. En tu mano queda su frío. No dejes que llegue al pecho."],
		"boss_archon": ["El Arconte ha callado. Esperé siglos ese silencio… y ahora no sé qué hacer con él."],
		"boss_scorpion": ["El Escorpión se quebró sobre la arena. Era hermoso a su manera, viajero… Cuida tus manos de sus restos."],
		"boss_queen": ["La Reina ya no llama a los suyos. Qué silencio tan ancho deja una colmena cuando nadie zumba."],
		"boss_librarian": ["El Bibliotecario cerró su último libro. Ojalá alguien, alguna vez, lo recuerde a él."],
		"boss_eel": ["La Anguila Madre ya no brilla bajo el agua. Era temible, viajero. Y también la única luz de su calle."],
		"boss_bonewright": ["El Relojero dejó caer sus agujas. Pasó la vida midiendo el tiempo… y nunca le sobró ni un rato."],
		"veteran": [
			"Apenas reconozco a quien llegó temblando a esta plaza. Conserva algo de aquel temblor: era honesto.",
			"Tu sombra se ha hecho larga, viajero. Procura que siga siendo tuya.",
		],
		"points": [
			"Siento en ti fuerza sin nombre todavía. Dame la mano, y se lo pondremos.",
			"Traes experiencia que aún no es tuya del todo. Permíteme.",
		],
		"open": [
			"Dime qué deseas llegar a ser.",
			"Cierra los ojos. Elige sin prisa.",
			"Siete senderos. Ninguno es mentira.",
		],
		"train": [
			"Así sea. Que te sostenga cuando yo no pueda.",
			"Hecho está. ¿Lo notas? Duele un poco, al principio.",
			"Tu forma cambia. Tu nombre permanece.",
			"Bien. Un peldaño más lejos de la ceniza.",
		],
		"train_strength": ["Que tu brazo sea firme… y tu mano, capaz de soltar."],
		"train_dexterity": ["Sé como la lluvia: nadie esquiva lo que no ve venir."],
		"train_vitality": ["Late más hondo. Que al mundo le cueste perderte."],
		"train_intelligence": ["Comprender también es una herida. La llevarás bien."],
		"train_white_magic": ["Una luz pequeña basta, si no la escondes. Si parpadea, dale un golpecito."],
		"train_dark_magic": ["Mira al abismo, si has de hacerlo. Pero no le des tu dirección."],
		"train_bizarre_tech": ["¿Milagro o aparato? Si hace ruido, aparato. Si te pide perdón, no lo sé."],
		"respec": [
			"Deshacer lo aprendido duele menos que insistir en ello. Vuelve a empezar, viajero.",
			"He soltado tus viejos nudos. Te sobran manos, o te faltan: ya lo veremos.",
		],
		"empty": [
			"No queda en ti fuerza que moldear. Sal, viajero. Mide tu voluntad con almas más vastas que la tuya… y vuelve.",
			"Aún no. Busca a los grandes que duermen tras el portal. Lo que guardan te hará crecer.",
			"Mis manos están vacías, como las tuyas. El camino las llenará.",
		],
		"leave": [
			"Ve con calma. La llama estará encendida.",
			"Que el camino te sea leve… o que te haga fuerte.",
			"Busca almas más grandes, viajero. Y no pierdas la tuya.",
			"Hasta que vuelvas. Porque volverás.",
		],
		"talk": [
			"El glorp no es bueno ni malo, viajero. Es pegajoso. Con los años he aprendido a respetar eso.",
			"Dicen que un asteroide pasó junto a la Tierra y siguió su camino. A veces pienso en él. Espero que llegara bien.",
			"Hubo quien estudió el glorp y le puso nombre. Tanta sabiduría, viajero… y lo llamaron por el ruido que hace al caer.",
			"Hubo guerras. Después prohibieron contarlas. Yo guardo un minuto de silencio cada noche, por si era por eso.",
			"Tuve un libro con la verdad de todo. Estaba tachado, salvo la palabra «casi». La leo cuando dudo.",
			"Los antiguos dejaron un trono que gira. Me siento en él, doy una vuelta entera, y nada ha cambiado. Es muy sabio.",
			"Bibb finge que no recuerda. Pero cada noche deja una moneda junto a la fuente. Siempre la misma.",
			"Me llaman la Séptima Mano. Tengo dos, viajero. Nunca encontré el momento de aclararlo.",
			"Los muñecos del patio llevan el nombre de mis maestros. Golpéalos sin culpa: lo habrían preferido.",
			"Una vez soñé que la lluvia cesaba. Desperté llorando, y no supe si de alivio.",
		],
		"barks": [
			"Viajero… acércate a la luz.",
			"La lluvia recuerda todos los nombres.",
			"Hay fuerza en ti que aún no despierta.",
			"Te gotea el hombro, viajero. Es normal.",
			"No te apresures. El final sabe esperar.",
			"Toda llama pequeña tuvo miedo del viento.",
		],
	},
	COOK: {
		"first": [
			"Soy Moraga. Llevo los fogones del Bastión. Antes era un gato; me comí una bolita de glorp y ahora cocino. Siéntate cuando tengas hambre.",
			"Moraga. Cocina del Bastión. Los precios están en la carta, el horario es estricto y las raciones no admiten reclamaciones. Toma asiento si vas a pedir.",
		],
		"return": [
			"El fuego sigue encendido. La carta está a tu disposición.",
			"Has vuelto. La olla también sigue en su sitio.",
			"Siéntate. Salir con el estómago vacío es una negligencia.",
			"Llegas a buena hora. El caldo acaba de dejar de moverse.",
			"La mesa está limpia. El género de hoy ya pasó inspección.",
		],
		"death": [
			"Has regresado con manchas de glorp. Sacúdete antes de sentarte a la mesa.",
			"Consta tu fallecimiento reciente. Recomiendo algo caliente antes de volver a salir.",
			"Otra vuelta desde el suelo. Deja el arma aparte y come algo con sustancia.",
		],
		"boss_matriarch": ["Me informan de que cayó la Matriarca. Buena noticia para la ventilación de la despensa."],
		"boss_colossus": ["El Coloso de la forja ya no estorba. Lástima el desperdicio de brasas."],
		"boss_seraph": ["Cayó el Serafín. Si te sobra hielo de allí, aquí no hace falta; enfría demasiado el guiso."],
		"boss_archon": ["El Arconte ha cesado su actividad. Conviene celebrar los trámites cerrados con un plato hondo."],
		"boss_scorpion": ["Queda constancia de la rotura del Escorpión. Se ruega sacudirse el vidrio antes de sentarse a la mesa."],
		"boss_queen": ["La Reina de Ámbar ha causado baja. Si sobró miel, la cocina la acepta. Sin alas, por favor."],
		"boss_librarian": ["El Bibliotecario ya no reclama devoluciones. Si traes un libro de recetas, aquí nadie preguntará."],
		"boss_eel": ["La Anguila Madre fuera de servicio. Por fin las latas de la estantería han dejado de zumbar."],
		"boss_bonewright": ["El Relojero ya no marca la hora. Aquí los tiempos de cocción se miden igual, a pulso."],
		"veteran": [
			"Tu expediente empieza a pesar. Ya puedo servirte género que antes no te habría convenido.",
			"Has durado bastante. La despensa tiene ya poco que ocultarte.",
		],
		"open": [
			"Elige hasta tres ingredientes. Sin prisas.",
			"La carta está abierta. Todo se prepara al momento.",
			"Indica la combinación. El fogón ya tiene temperatura.",
		],
		"order": [
			"Plato de la carta. Receta probada y conforme.",
			"Elección reglamentaria. Saldrá exactamente como debe.",
			"Conozco esa fórmula. Buen equilibrio.",
			"Receta oficial. Ninguna objeción desde cocina.",
		],
		"order_house": [
			"Eso no figura en la carta. Lo serviré sin hacer preguntas.",
			"Combinación libre. Queda bajo tu exclusiva responsabilidad.",
			"Plato de la casa. Cumple los mínimos legales.",
		],
		"poor": [
			"No te alcanza. La cocina no fía; hay platos más baratos.",
			"Faltan esquirlas. Retira un ingrediente y volvemos a contar.",
		],
		"locked": [
			"Ese género requiere más experiencia. Aún no te lo sirvo.",
			"Producto restringido por nivel. Sube antes de pedirlo.",
			"No tienes autorización para ese ingrediente todavía.",
		],
		"full": [
			"Ya llevas una comida encima. Si pides otra, sustituye a la anterior.",
			"Consta un servicio activo. Un plato nuevo anula el previo.",
			"Sigues con el efecto del último plato. El siguiente lo reemplaza.",
		],
		"leave": [
			"Buen servicio. No pelees en ayunas.",
			"Vuelve cuando baje el efecto del plato.",
			"La cocina permanece abierta. Sin excepciones.",
			"Retírate con orden. Limpiaré la mesa.",
		],
		"talk": [
			"Antes era un gato normal. Un martes me comí una bolita de glorp. Al día siguiente sabía deshuesar y llevar inventario. No hay más historia.",
			"El glorp reacciona con el agua y produce magia. En la sopa se comporta igual, pero con peor temperamento. Hay que remover despacio.",
			"Hace siglos pasó un asteroide y llenó el aire de polvo. Desde entonces la sal se comporta distinto. Yo ajusto las medidas y sigo.",
			"Hubo guerras y luego borraron los registros. También se perdieron casi todos los recetarios antiguos. Eso es lo más grave del asunto.",
			"Encontré un manual antiguo llamado Libro de Reclamaciones. Estaba en blanco. Lo tengo detrás del fogón por si alguien quiere estrenarlo.",
			"Los antiguos fabricaban cajas metálicas que calentaban la comida girándola con luz invisible. Me parece una falta de respeto al fuego.",
			"Bibb intenta venderme especias que se mueven solas. Le exijo factura y se marcha. Es un acuerdo que funciona para ambos.",
			"Orvelia no come casi nunca. Dice que le basta la vela. Como cocinero, desapruebo esa dieta de forma oficial.",
			"La carta cobra en esquirlas. Se paga al servir, una sola vez, y consta en el libro. El fuego no se alimenta de agradecimientos.",
			"A veces me preguntan si echo de menos ser un gato corriente. Antes dormía dieciséis horas. Ahora tengo horarios. Saca tus conclusiones.",
		],
		"barks": [
			"El caldo está listo.",
			"Comer es parte del equipamiento.",
			"No se fía. Tampoco se cobra.",
			"Mesa libre. Siéntate.",
			"El guiso no espera a nadie.",
			"Lávate las manos antes de pedir.",
			"Todo ingrediente tiene su nivel.",
		],
	},
	JUAN: {
		"first": [
			"Buenas. Soy Juan. Llevo un rato por aquí tomando el aire. Si vas a salir, igual te pido un favorcillo sin importancia.",
			"Hola, ¿qué tal? Juan. Me puse esta silla cerca de la plaza porque da buena sombra. Cuando te aburras de pegar tiros, pásate.",
		],
		"return": [
			"Hombre, buenas. ¿Todo bien por ahí fuera?",
			"Hola de nuevo. Yo sigo aquí, tranquilamente.",
			"¿Qué pasa? Parece que hoy despeja un poco, ¿no?",
			"Buenas. Siéntate si quieres, aunque solo traje una silla.",
			"Otra vez por la plaza. Se agradece ver a alguien que no flote ni gruña.",
		],
		"death": [
			"Oye, te he visto volver un poco empapado en glorp. Tómate un respiro, que no hay prisa.",
			"Menudo golpe te habrás llevado. Si te sirve de consuelo, aquí tampoco ha pasado gran cosa.",
			"Vaya susto. Bueno, lo importante es que estás entero. Sécate bien, que luego coges frío.",
		],
		"boss_matriarch": ["Me dijeron que tumbaste a la Matriarca. Oye, fenomenal, así se puede pasear por el páramo sin esporas en las zapatillas."],
		"boss_colossus": ["¿Así que paraste al Coloso de la forja? Normal, hacía un calor insoportable allá abajo."],
		"boss_seraph": ["Dicen que venciste al Serafín del glaciar. Buena paliza. A mí el frío seco me sienta fatal para la garganta."],
		"boss_archon": ["¿Que entraste en la Catedral y venciste al Arconte? Madre mía, qué mérito. Yo ni me acerco por ese barrio."],
		"boss_scorpion": ["¿Un escorpión entero de vidrio? Uf, con lo mal que se barren luego los cristalitos."],
		"boss_queen": ["Anda, venciste a la Reina de Ámbar. Yo con una avispa en la cocina ya me salgo al patio."],
		"boss_librarian": ["¿Pudiste con el Bibliotecario? Qué bueno. Yo una vez devolví un libro tarde y todavía me da apuro."],
		"boss_eel": ["Bien hecho con la Anguila Madre. Últimamente daba unos calambrazos que ni enchufar una tostadora."],
		"boss_bonewright": ["Al fin alguien frena al Relojero. Con tanto tictac no había quien echara una cabezada."],
		"veteran": [
			"Oye, vaya nivel llevas ya. Se te ve muy suelto con todo eso de los rayos y las espadas.",
			"Cada vez vuelves con mejor pinta. Da gusto ver a alguien que le cunde el día.",
		],
		"ready": [
			"¡Anda, si lo traes encima! Pasa al panel cuando quieras y te doy lo tuyo.",
			"Oye, ¿eso es lo que te pedí? Qué eficiencia. Dámelo cuando te venga bien.",
		],
		"open": [
			"Mira, esto es lo que me hace falta ahora. Sin ningún apuro.",
			"Echa un vistazo a ver si algo te pilla de paso.",
			"Lo de siempre: cosas normales que por algún motivo tiene un bicho enorme.",
		],
		"accept": [
			"Genial, mil gracias. Cuando vuelvas con ello me avisas.",
			"Perfecto. Si ves que se complica, tampoco pasa nada.",
			"Hecho. Yo me quedo por aquí guardando el sitio.",
		],
		"swap": [
			"Sin problema, cambiamos de recado. Lo que mejor te cuadre.",
			"Vale, dejamos el otro para luego y vamos con este.",
		],
		"turn_in": [
			"¡Qué maravilla! Justo lo que necesitaba. Toma esto por las molestias.",
			"Oye, ni un rasguño tiene. Muchas gracias, de verdad.",
			"Así da gusto. Si te apetece hacer otro recado luego, aquí estoy.",
		],
		"busy": [
			"Tómate tu tiempo. El bicho no se va a ir de vacaciones.",
			"Cuando pases por esa zona te acuerdas de mí. Sin agobios.",
		],
		"full": [
			"Oye, llevas la mochila hasta arriba. Haz un hueco antes o no te cabe el premio.",
			"No te cabe nada más en el inventario. Suelta algo y te doy esto.",
		],
		"leave": [
			"Venga, cuídate. Abrígate si vas al glaciar.",
			"Nos vemos luego. Que se dé bien el paseo.",
			"Hasta ahora. Si ves una silla libre me avisas.",
			"Pásalo bien por ahí fuera. Con cabeza, ¿eh?",
		],
		"talk": [
			"Todo el mundo aquí habla de glorp, de asteroides y de censura. Yo solo quiero que no me goteen las cosas encima del polo.",
			"Me preguntan mucho cómo llegué al Bastión. Pues andando, supongo. La verdad es que tampoco le doy muchas vueltas.",
			"Bibb intentó venderme un escudo que susurra. Le dije que ya tengo bastante ruido con las tuberías.",
			"Orvelia es majísima, muy intensa eso sí. Ayer le pregunté la hora y me habló diez minutos sobre la ceniza.",
			"Moraga cocina de escándalo. Es un gato serio con delantal, vale, pero las sopas le quedan en su punto de sal.",
			"Lo del dispensador de la plaza no lo entiendo. Metes esquirlas y escupe botas con muelles. Yo preferiría una máquina de agua fría.",
			"No sé por qué los jefes de por aquí guardan cosas tan normales. Se ve que en 2711 todo el mundo colecciona lo que pilla.",
			"Hace siglos pasó un asteroide y cambió el mundo entero. Desde entonces no hay manera de encontrar un enchufe que encaje a la primera.",
			"A veces me dicen que desentono con vaqueros y zapatillas. Mira, es ropa cómoda y se lava bien. No hace falta más.",
			"La gente pasa corriendo con rayos y guadañas y yo aquí sentado con mi termo. Cada uno lleva el fin del mundo a su ritmo.",
		],
		"barks": [
			"Buenas. ¿Qué tal el día?",
			"Hace buena temperatura hoy.",
			"Si pasas por ahí, avisa.",
			"Aquí se está bastante a gusto.",
			"A ver si no llueve luego.",
			"Sin prisa, yo no me muevo.",
			"Qué tranquilo está el patio.",
			"Oye, cuando tengas un rato.",
		],
	},
}

const BOSS_BY_ZONE: Dictionary = {
	"overworld": "boss_matriarch", "ashen_foundry": "boss_colossus",
	"crystal_glacier": "boss_seraph", "dungeon_boss": "boss_archon",
	"volt_marsh": "boss_eel", "bone_clockwork": "boss_bonewright",
	"glass_dunes": "boss_scorpion", "amber_hive": "boss_queen",
	"endless_archive": "boss_librarian",
}

## Lo que cada NPC ya sabe de esta partida. Se reinicia al cambiar de run_seed (otro personaje o partida).
static var _seed: int = -1
static var _met: Dictionary = {}
static var _told: Dictionary = {}
static var _died: Dictionary = {}
static var _last: Dictionary = {}


static func _sync() -> void:
	if _seed == GameState.run_seed:
		return
	_seed = GameState.run_seed
	_met.clear()
	_told.clear()
	_died.clear()
	# Una partida cargada ya avanzada: se conocían de antes, y sus jefes ya son noticia vieja.
	if GameState.level > 1 or not GameState.defeated_bosses.is_empty():
		for npc: String in LINES:
			_met[npc] = true
			for zone: String in GameState.defeated_bosses:
				_told[npc + zone] = true


static func notify_player_died() -> void:
	_sync()
	for npc: String in LINES:
		_died[npc] = true


## Línea al azar de un momento, sin repetir la inmediatamente anterior.
static func pick(npc: String, moment: String) -> String:
	var pool: Array = (LINES[npc] as Dictionary).get(moment, [])
	if pool.is_empty():
		return ""
	var key: String = npc + moment
	var i: int = randi() % pool.size()
	if pool.size() > 1 and i == int(_last.get(key, -1)):
		i = (i + 1) % pool.size()
	_last[key] = i
	return str(pool[i])


## Las charlas van en orden y dan la vuelta: así se escuchan todas.
static func next_talk(npc: String) -> String:
	var pool: Array = LINES[npc]["talk"]
	var i: int = int(_last.get(npc + "talk", -1)) + 1
	_last[npc + "talk"] = i
	return str(pool[i % pool.size()])


static func greeting_moment(npc: String) -> String:
	_sync()
	if not _met.has(npc):
		return "first"
	if _died.has(npc):
		return "death"
	for zone: String in BOSS_BY_ZONE:
		if GameState.defeated_bosses.has(zone) and not _told.has(npc + zone):
			return BOSS_BY_ZONE[zone]
	if npc == TRAINER and GameState.unspent_attr_points > 0 and randf() < 0.6:
		return "points"
	if npc == MERCHANT and GameState.shards < MerchantStock.potion_price() and randf() < 0.6:
		return "broke"
	if npc == COOK and _has_active_meal() and randf() < 0.6:
		return "full"
	if npc == JUAN and GameState.quests != null and GameState.quests.is_ready_to_turn_in():
		return "ready"
	if GameState.level >= 8 and randf() < 0.3:
		return "veteran"
	return "return"


static func _has_active_meal() -> bool:
	for b: Dictionary in GameState.buffs.get_active():
		if str(b.get("id", "")) == MealCatalog.BUFF_ID:
			return true
	return false


static func greeting(npc: String) -> String:
	var moment: String = greeting_moment(npc)
	_met[npc] = true
	if moment == "death":
		_died.erase(npc)
	for zone: String in BOSS_BY_ZONE:
		if BOSS_BY_ZONE[zone] == moment:
			_told[npc + zone] = true
	return pick(npc, moment)


## Reacción de Bibb a MerchantStock.buy().
static func shop_reaction(ok: bool, offer: MerchantStock.Offer) -> String:
	if ok:
		if offer.item.is_consumable():
			return pick(MERCHANT, "buy_potion")
		return pick(MERCHANT, "buy_rare" if offer.item.rarity >= GameEnums.ItemRarity.RARE else "buy")
	if offer.sold:
		return pick(MERCHANT, "sold")
	return pick(MERCHANT, "poor" if GameState.shards < offer.price else "full")


static func sell_reaction(ok: bool, is_bulk: bool = false, unwanted: bool = false) -> String:
	if ok:
		return pick(MERCHANT, "sell_bulk" if is_bulk else "sell")
	return pick(MERCHANT, "no_want" if unwanted else "open")


static func buyback_reaction(ok: bool, poor: bool = false) -> String:
	if ok:
		return pick(MERCHANT, "buyback")
	return pick(MERCHANT, "poor" if poor else "full")


static func market_reaction(ok: bool, locked: bool = false, poor: bool = false, sold: bool = false) -> String:
	if ok:
		return pick(MERCHANT, "market_deal")
	if locked:
		return pick(MERCHANT, "market_locked")
	if sold:
		return pick(MERCHANT, "sold")
	return pick(MERCHANT, "poor" if poor else "full")


static func train_reaction(attr_key: String, spent: int) -> String:
	if spent <= 0:
		return pick(TRAINER, "empty")
	return pick(TRAINER, "train_" + attr_key if randf() < 0.5 else "train")
