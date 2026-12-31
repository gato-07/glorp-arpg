class_name SkillTuning
extends RefCounted
## Punto único de los números de las habilidades activas: espera, maná y peso del daño.
## Se lanzan menos veces que antes y cada lanzamiento se nota: en las de daño, la espera subió
## x1,5-1,7 y el golpe x1,75-1,9; en las de defensa y utilidad, la espera subió alrededor de x1,25.
## SkillTreeDatabase copia estas cifras en cada nodo y SkillContext.scale lleva el daño.
## El maná manda: la rotación completa vacía la barra en 10-18 s y luego la regeneración paga
## alrededor de un tercio (mana_suite y `run_tree_bench.gd -- real mana`).

## id -> [espera en segundos, maná, multiplicador del daño]
const ACTIVES: Dictionary = {
	"cleric_aegis": [5.6, 24.0, 1.40],
	"cleric_hammer": [5.2, 41.0, 1.85],
	"cleric_judgment": [9.0, 52.0, 1.85],
	"cleric_sanctuary": [17.5, 42.0, 1.40],
	"cleric_guard": [9.0, 26.0, 1.45],
	"cleric_chains": [19.0, 54.0, 1.80],
	"cleric_bell": [32.0, 62.0, 1.80],
	"cleric_choir": [24.0, 34.0, 1.40],

	"mage_bolt": [1.5, 19.0, 1.90],
	"mage_nova": [7.8, 46.0, 1.85],
	"mage_meteor": [11.5, 62.0, 1.90],
	"mage_blizzard": [16.0, 52.0, 1.80],
	"mage_blink": [7.5, 24.0, 1.40],
	"mage_singularity": [22.0, 62.0, 1.80],
	"mage_prism": [32.0, 72.0, 1.80],
	"mage_twin": [24.0, 38.0, 1.0],

	"warlock_lance": [1.8, 18.0, 1.85],
	"warlock_entropy": [8.4, 34.0, 1.85],
	"warlock_agony": [3.3, 23.0, 1.90],
	"warlock_tentacle": [16.0, 40.0, 1.80],
	"warlock_debt": [9.6, 28.0, 1.80],
	"warlock_avatar": [28.0, 44.0, 1.40],
	"warlock_maw": [32.0, 56.0, 1.80],
	"warlock_seam": [10.0, 26.0, 1.0],
	"warlock_tithe": [16.0, 28.0, 1.0],

	"eng_tesla": [2.2, 16.0, 1.80],
	"eng_turret": [13.0, 25.0, 1.85],
	"eng_mines": [11.5, 22.0, 1.85],
	"eng_drone": [26.0, 28.0, 1.65],
	"eng_hook": [8.0, 15.0, 1.50],
	"eng_fence": [20.0, 30.0, 1.75],
	"eng_express": [32.0, 42.0, 1.80],
	"eng_battery": [24.0, 22.0, 1.40],

	"ninja_clones": [14.5, 34.0, 1.85],
	"ninja_shuriken": [2.1, 23.0, 1.80],
	"ninja_smoke": [17.5, 20.0, 1.0],
	"ninja_rush": [8.0, 27.0, 1.85],
	"ninja_swap": [9.0, 21.0, 1.45],
	"ninja_thousand": [25.0, 40.0, 1.75],
	"ninja_onecut": [32.0, 42.0, 1.80],
	"ninja_step": [22.0, 26.0, 1.40],

	"orc_whirlwind": [6.0, 33.0, 1.80],
	"orc_warcry": [14.0, 26.0, 1.65],
	"orc_leap": [10.5, 30.0, 1.70],
	"orc_totem": [20.0, 30.0, 1.40],
	"orc_fissure": [9.6, 33.0, 1.80],
	"orc_undying": [30.0, 34.0, 1.40],
	"orc_boulder": [32.0, 38.0, 1.80],
}

## Ajuste entre árboles, medido con tests/tools/tree_bench.gd y el mejor equipo del catálogo (`real`),
## 60 % objetivo único y 40 % grupo, de nivel 5 a 24. Cinco árboles rondan su media; el Brujo se
## deja por debajo a propósito, porque el resto lo ponen sus maldiciones. Multiplica al peso de la
## tabla de arriba, que solo dice cuánto debe pegar una habilidad por lo que se espera. Sin fila = 1.
const BALANCE: Dictionary = {
	"cleric_aegis": 3.08, "cleric_hammer": 3.92, "cleric_judgment": 3.38, "cleric_sanctuary": 3.0, "cleric_guard": 3.9, "cleric_chains": 5.38, "cleric_bell": 1.69,
	"mage_bolt": 4.0, "mage_nova": 2.34, "mage_meteor": 3.05, "mage_blizzard": 2.09, "mage_blink": 2.6, "mage_singularity": 2.47, "mage_prism": 1.89,
	"warlock_lance": 1.82, "warlock_entropy": 1.73, "warlock_agony": 1.96, "warlock_tentacle": 0.19, "warlock_debt": 1.68, "warlock_avatar": 0.59, "warlock_maw": 1.5,
	"eng_tesla": 1.43, "eng_turret": 0.5, "eng_mines": 1.48, "eng_drone": 0.52, "eng_hook": 1.6, "eng_fence": 1.09, "eng_express": 4.08,
	"ninja_clones": 0.65, "ninja_shuriken": 0.64, "ninja_rush": 2.62, "ninja_swap": 1.8, "ninja_thousand": 4.14, "ninja_step": 2.32, "ninja_onecut": 3.25,
	"orc_whirlwind": 0.22, "orc_warcry": 0.3, "orc_leap": 2.43, "orc_totem": 5.17, "orc_fissure": 2.59, "orc_undying": 2.4, "orc_boulder": 0.91,
}

## Por mucho que se recorte (Entropía, Eco de Maná), siempre queda esta parte de la espera.
const MIN_WAIT_SHARE: float = 0.30
## Espera de una habilidad que «se recarga» al matar: lista enseguida, pero nunca encadenada sin fin.
const REFRESH_WAIT: float = 1.5


## Recorte de maná por rango de Eco de Maná y lo mínimo que se paga siempre.
const COST_CUT: float = 0.10
const MIN_COST_SHARE: float = 0.75


## Una habilidad que no esté en la tabla conserva los números que traiga su nodo.
static func apply(node: SkillNodeDefinition) -> void:
	if not ACTIVES.has(node.id):
		return
	var row: Array = ACTIVES[node.id]
	node.cooldown = row[0]
	node.mana_cost = row[1]
	node.damage_multiplier = float(row[2]) * float(BALANCE.get(node.id, 1.0))


## Maná que se paga de verdad con ese rango de Eco de Maná («mana_efficiency»): es también lo que
## enseñan la barra y las fichas. Aquí no se nombran autoloads: run_tests.gd compila esto sin ellos.
static func paid_cost(base_cost: float, echo_rank: int) -> float:
	return maxf(0.0, base_cost) * maxf(MIN_COST_SHARE, 1.0 - COST_CUT * float(echo_rank))


static func final_wait(full: float, cut: float, factor: float) -> float:
	return maxf(full * MIN_WAIT_SHARE, (full - cut) * factor)
