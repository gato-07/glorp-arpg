class_name SkillMasteries
extends RefCounted
## Mejora especial de cada habilidad al llegar al rango máximo: {id de nodo: texto}.
## El efecto se activa en el código de la habilidad con GameState.is_mastered(id).

# --- Clérigo ---
const CLERIC: Dictionary = {
	"cleric_aegis": "Deshace los proyectiles enemigos a su alcance; cada uno suma un 2% de tu Vida al escudo (hasta 5).",
	"cleric_vow": "Mientras te quede escudo, recuperas un 0.5% de tu Vida por segundo.",
	"cleric_hammer": "El martillo atraviesa a los enemigos y vuelve a tu mano, golpeando con la mitad de daño.",
	"cleric_consecration": "Si Égida del Alba llena el escudo hasta el tope, la nova sagrada se repite a los 0.4s.",
	"cleric_retribution": "El estallido lanza además 8 cristales que atraviesan a los enemigos en todas direcciones.",
	"cleric_judgment": "0.3s después caen otros 4 pilares en cruz: la mitad de daño y el mismo aturdimiento.",
	"cleric_martyr": "Cada enemigo que derrotas resta 2s a la recarga de la Reliquia.",
	"cleric_sanctuary": "El suelo consagrado te sigue mientras dura.",
	"cleric_guard": "Tras bloquear, tu próximo golpe en 4s es crítico y hace un 50% más de daño.",
	"cleric_chalice": "El escudo que ya no cabe cae como luz sobre el enemigo más cercano y le hace ese mismo daño.",
	"cleric_chains": "Si muere un encadenado, su cadena se engancha a otro enemigo cercano. Hasta 4 veces.",
	"cleric_bell": "Un cuarto tañido, casi el doble de fuerte que los demás.",
	"cleric_choir": "Cada onda resta 0.3s a la espera de todas tus habilidades.",
}

# --- Mago ---
const MAGE: Dictionary = {
	"mage_bolt": "Al impactar se parte en 2 esquirlas que buscan a otros enemigos con el 40% del daño.",
	"mage_mind": "Con menos del 30% de maná, lo regeneras un 25% más rápido.",
	"mage_nova": "A los 0.9s la onda se contrae: atrae a los enemigos y les hace la mitad de daño.",
	"mage_echo": "Cada 200 de maná gastado, tu siguiente habilidad se recarga en la mitad de tiempo.",
	"mage_orbs": "Al lanzar una habilidad, los orbes abren su órbita 1.5s: llegan más lejos y golpean el doble.",
	"mage_blizzard": "Quien pasa 2.5s seguidos dentro queda congelado 1s.",
	"mage_clearcast": "Guardas hasta 3 lucideces y las gastas de una en una.",
	"mage_meteor": "El cráter arde 4s y prende a los enemigos que lo pisan.",
	"mage_blink": "Durante 2.5s puedes lanzarla otra vez, gratis, para volver al lugar del reflejo.",
	"mage_brittle": "Los enemigos que mueren helados estallan: dañan y ralentizan un 30% a los que tienen cerca.",
	"mage_singularity": "Se traga los proyectiles enemigos: cada uno suma un 10% a la implosión, hasta un 50%.",
	"mage_prism": "Al tocar al primer enemigo, el rayo se parte en otros 2 con el 40% del daño.",
	"mage_twin": "La última repetición sale con toda su fuerza.",
}

# --- Brujo ---
const WARLOCK: Dictionary = {
	"warlock_lance": "Cada enemigo atravesado la afila: el siguiente recibe un 20% más de daño, hasta un 60%.",
	"warlock_pact": "Con menos del 35% de Vida, tu robo de vida y tus curaciones rinden un 50% más.",
	"warlock_entropy": "Cada enemigo alcanzado resta 0.8s a su espera, hasta 3.2s.",
	"warlock_harvest": "Cada caído suelta un alma que persigue y daña a otro enemigo cercano.",
	"warlock_blood_magic": "Si derrotas a un enemigo antes de 4s, recuperas esa Vida, hasta tu tope de curación.",
	"warlock_agony": "Lanzarlo sobre un enemigo ya maldito le cobra al instante un tercio del daño pendiente.",
	"warlock_execute": "Cada ejecución recarga tu Impulso y te da hasta un 15% de velocidad durante 3s.",
	"warlock_tentacle": "Uno de cada tres azotes barre en círculo y golpea a todos los que alcanza.",
	"warlock_debt": "Si el marcado muere, el pagaré pasa a otro con la mitad de lo acumulado. Hasta 2 veces.",
	"warlock_misery": "Cada golpe tuyo alarga 1s todos los males del enemigo, hasta 12s restantes.",
	"warlock_avatar": "Transformado, tu Impulso desgarra a quienes atraviesas y te cura un 2% de Vida por cada uno.",
	"warlock_eye": "El mal de ojo mira también a otro enemigo a menos de 60 px.",
	"warlock_seam": "Dura 1.5s más por cada otra maldición que ya lleve encima, hasta 6s más.",
	"warlock_tithe": "Cuando golpeas tú, recuperas además maná: hasta un 1% de tu barra por segundo.",
	"warlock_maw": "Cada enemigo devorado le da un mordisco más, hasta 3.",
}

# --- Ingeniero ---
const ENGINEER: Dictionary = {
	"eng_tesla": "El último enemigo de la cadena queda cargado: a los 0.8s estalla en 40 px con el 60% del daño.",
	"eng_coil": "Cada 5s, tu siguiente golpe directo suelta un arco Tesla que salta a otros 3 enemigos.",
	"eng_turret": "Cada tercer disparo es una ráfaga de 3 pernos en abanico.",
	"eng_swarm": "Cada enemigo alcanzado por tus propios arcos Tesla te da 1 de escudo (máximo 4 por arco).",
	"eng_mines": "En vez de esperar a que las pisen, las minas saltan sobre quien pase a 46 px.",
	"eng_plating": "El arco de respuesta alcanza a 2 enemigos más y los aturde a todos 0.5s.",
	"eng_overclock": "Cada muerte que causen tus aparatos alarga 1s tus torretas y drones (máximo +5s cada uno).",
	"eng_hive": "Al agotarse, tus torretas, drones y vallas estallan y dañan en 44 px.",
	"eng_drone": "Cada 2s derriba un proyectil enemigo que pase a menos de 64 px de ti.",
	"eng_hook": "El arpón ensarta hasta 3 enemigos en fila y los trae a todos.",
	"eng_fence": "Los proyectiles que detiene salen rebotados contra el enemigo más cercano.",
	"eng_express": "Tras reventar vuelve marcha atrás y arrolla otra vez con la mitad de daño.",
	"eng_battery": "Los cables electrocutan a los enemigos que los cruzan.",
}

# --- Ninja ---
const NINJA: Dictionary = {
	"ninja_clones": "Un clon se sacrifica para anular cualquier golpe que te quitaría más del 15% de tu Vida.",
	"ninja_agility": "Cada Impulso acorta 0.6s la espera de todas tus habilidades.",
	"ninja_shuriken": "Los shurikens vuelven a tu mano y cortan otra vez con la mitad de daño.",
	"ninja_ambush": "El tajo sombrío se repite donde termina el Impulso, con el 60% del daño.",
	"ninja_smoke": "La nube dura 4s: dentro esquivas un 30% más de golpes y los enemigos siguen ralentizados.",
	"ninja_venom": "Al llegar a 5 dosis, la cicuta paraliza 1s (una vez cada 6s por enemigo).",
	"ninja_evasion": "Al esquivar lanzas 3 shurikens al enemigo más cercano.",
	"ninja_rush": "Tu estela vuelve a cortar 0.4s después con el 50% del daño.",
	"ninja_first_cut": "El primer golpe a cada enemigo casi intacto lo aturde 0.4s y te acelera hasta un 15% durante 2s.",
	"ninja_swap": "Durante 3s puedes usarla otra vez, sin coste, para volver a tu punto de partida.",
	"ninja_thousand": "Cada muerte durante la Danza añade 2 tajos (máximo +6).",
	"ninja_onecut": "El corte queda abierto 2s y hiere a quien lo cruza.",
	"ninja_step": "Las marcas salpican el 40% de su daño a 40 px.",
}

# --- Orco ---
const ORC: Dictionary = {
	"orc_whirlwind": "El giro atrae a los enemigos en vez de empujarlos y da un quinto impacto.",
	"orc_thick_skin": "Ningún golpe puede quitarte más del 30% de tu Vida máxima.",
	"orc_warcry": "Cada enemigo alcanzado queda aturdido 0.5s y alarga la Furia 1s (máximo +5s).",
	"orc_bloodfury": "Con menos del 35% de Vida, tus golpes directos te curan el 3% del daño que hacen.",
	"orc_leap": "Si aplastas a 3 enemigos o a un jefe, recuperas la mitad de la espera.",
	"orc_bleed": "Matar a un enemigo que sangra te cura el 2% de tu Vida.",
	"orc_frenzy": "Con 5 cargas, tus golpes directos salpican el 30% del daño a 40 px.",
	"orc_totem": "El tótem pisotea el suelo cada 2.5s: daña a todos en su área y los ralentiza 30%.",
	"orc_fissure": "La grieta se abre al final en dos ramas de 70 px.",
	"orc_undying": "Vuelve a usarla, sin coste, para rugir antes de tiempo.",
	"orc_boulder": "En el último golpe revienta: 80% del daño a 60 px y aturde 0.8s.",
	"orc_grudge": "Al llegar a 5 cargas empujas a los cercanos y ganas un 10% de tu Vida como escudo (cada 12s).",
}


static func text_for(node_id: String) -> String:
	for group: Dictionary in [CLERIC, MAGE, WARLOCK, ENGINEER, NINJA, ORC]:
		if group.has(node_id):
			return str(group[node_id])
	return ""
