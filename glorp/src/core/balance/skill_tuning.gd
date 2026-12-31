class_name SkillTuning
extends RefCounted
## Punto único de los números de las habilidades activas: espera, maná y peso del daño.
## Se lanzan menos veces que antes y cada lanzamiento se nota: en las de daño, la espera subió
## x1,5-1,7 y el golpe x1,75-1,9; en las de defensa y utilidad, la espera subió alrededor de x1,25.
## SkillTreeDatabase copia estas cifras en cada nodo y SkillContext.scale lleva el daño.

## id -> [espera en segundos, maná, multiplicador del daño]
const ACTIVES: Dictionary = {
	"cleric_aegis": [5.6, 14.0, 1.40],
	"cleric_hammer": [5.2, 22.0, 1.85],
	"cleric_judgment": [9.0, 32.0, 1.85],
	"cleric_sanctuary": [17.5, 30.0, 1.40],
	"cleric_guard": [9.0, 16.0, 1.45],
	"cleric_chains": [19.0, 40.0, 1.80],
	"cleric_bell": [32.0, 50.0, 1.80],
	"cleric_choir": [24.0, 26.0, 1.40],

	"mage_bolt": [1.5, 14.0, 1.90],
	"mage_nova": [7.8, 30.0, 1.85],
	"mage_meteor": [11.5, 43.0, 1.90],
	"mage_blizzard": [16.0, 40.0, 1.80],
	"mage_blink": [7.5, 18.0, 1.40],
	"mage_singularity": [22.0, 46.0, 1.80],
	"mage_prism": [32.0, 55.0, 1.80],
	"mage_twin": [24.0, 28.0, 1.0],

	"warlock_lance": [1.8, 15.0, 1.85],
	"warlock_entropy": [8.4, 27.0, 1.85],
	"warlock_agony": [3.3, 19.0, 1.90],
	"warlock_tentacle": [16.0, 32.0, 1.80],
	"warlock_debt": [9.6, 22.0, 1.80],
	"warlock_avatar": [28.0, 38.0, 1.40],
	"warlock_maw": [32.0, 48.0, 1.80],
	"warlock_seam": [10.0, 20.0, 1.0],
	"warlock_tithe": [16.0, 24.0, 1.0],

	"eng_tesla": [2.2, 16.0, 1.80],
	"eng_turret": [13.0, 32.0, 1.85],
	"eng_mines": [11.5, 27.0, 1.85],
	"eng_drone": [26.0, 36.0, 1.65],
	"eng_hook": [8.0, 17.0, 1.50],
	"eng_fence": [20.0, 37.0, 1.75],
	"eng_express": [32.0, 50.0, 1.80],
	"eng_battery": [24.0, 28.0, 1.40],

	"ninja_clones": [14.5, 24.0, 1.85],
	"ninja_shuriken": [2.1, 14.0, 1.80],
	"ninja_smoke": [17.5, 20.0, 1.0],
	"ninja_rush": [8.0, 19.0, 1.85],
	"ninja_swap": [9.0, 18.0, 1.45],
	"ninja_thousand": [25.0, 46.0, 1.75],
	"ninja_onecut": [32.0, 48.0, 1.80],
	"ninja_step": [22.0, 24.0, 1.40],

	"orc_whirlwind": [6.0, 19.0, 1.80],
	"orc_warcry": [14.0, 17.0, 1.65],
	"orc_leap": [10.5, 21.0, 1.70],
	"orc_totem": [20.0, 25.0, 1.40],
	"orc_fissure": [9.6, 24.0, 1.80],
	"orc_undying": [30.0, 29.0, 1.40],
	"orc_boulder": [32.0, 36.0, 1.80],
}

## Ajuste entre árboles, medido con tests/tools/tree_bench.gd y el mejor equipo del catálogo (`real`),
## 60 % objetivo único y 40 % grupo, de nivel 5 a 24. Cinco árboles rondan su media; el Brujo se
## deja por debajo a propósito, porque el resto lo ponen sus maldiciones. Multiplica al peso de la
## tabla de arriba, que solo dice cuánto debe pegar una habilidad por lo que se espera. Sin fila = 1.
const BALANCE: Dictionary = {
	"cleric_aegis": 2.2, "cleric_hammer": 2.8, "cleric_judgment": 2.6, "cleric_sanctuary": 2.4, "cleric_guard": 3.0, "cleric_chains": 4.3, "cleric_bell": 1.3,
	"mage_bolt": 2.5, "mage_nova": 2.6, "mage_meteor": 2.5, "mage_blizzard": 2.2, "mage_blink": 2.0, "mage_singularity": 3.3, "mage_prism": 1.45,
	"warlock_lance": 1.32, "warlock_entropy": 1.65, "warlock_agony": 1.85, "warlock_tentacle": 0.3, "warlock_debt": 1.4, "warlock_avatar": 0.9, "warlock_maw": 1.25,
	"eng_tesla": 1.3, "eng_turret": 0.62, "eng_mines": 1.7, "eng_drone": 0.52, "eng_hook": 1.6, "eng_fence": 0.95, "eng_express": 4.3,
	"ninja_clones": 0.55, "ninja_shuriken": 0.56, "ninja_rush": 1.5, "ninja_swap": 1.5, "ninja_thousand": 2.3, "ninja_step": 1.6, "ninja_onecut": 2.5,
	"orc_whirlwind": 0.20, "orc_warcry": 0.25, "orc_leap": 1.9, "orc_totem": 4.5, "orc_fissure": 1.85, "orc_undying": 2.0, "orc_boulder": 0.7,
}

## Por mucho que se recorte (Entropía, Eco de Maná), siempre queda esta parte de la espera.
const MIN_WAIT_SHARE: float = 0.30
## Espera de una habilidad que «se recarga» al matar: lista enseguida, pero nunca encadenada sin fin.
const REFRESH_WAIT: float = 1.5


## Una habilidad que no esté en la tabla conserva los números que traiga su nodo.
static func apply(node: SkillNodeDefinition) -> void:
	if not ACTIVES.has(node.id):
		return
	var row: Array = ACTIVES[node.id]
	node.cooldown = row[0]
	node.mana_cost = row[1]
	node.damage_multiplier = float(row[2]) * float(BALANCE.get(node.id, 1.0))


static func final_wait(full: float, cut: float, factor: float) -> float:
	return maxf(full * MIN_WAIT_SHARE, (full - cut) * factor)
