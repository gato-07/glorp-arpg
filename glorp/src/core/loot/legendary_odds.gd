class_name LegendaryOdds
extends RefCounted
## Probabilidad de los objetos únicos según la fuente y el progreso (tier 1..9, ver ZoneRegistry).
## `pity` es la mala suerte acumulada: suma la probabilidad de cada intento fallido, sube las
## siguientes y se pone a cero al caer uno. GameState la guarda con la partida.

const CHANCE: Dictionary = {
	"boss": [0.02, 0.11, 0.17, 0.23, 0.29, 0.35, 0.38, 0.41, 0.44],
	"champion": [0.003, 0.016, 0.025, 0.034, 0.043, 0.052, 0.056, 0.060, 0.064],
	"chest": [0.004, 0.016, 0.025, 0.034, 0.043, 0.052, 0.056, 0.060, 0.064],
	"normal": [0.0005, 0.001, 0.0015, 0.002, 0.0025, 0.003, 0.0033, 0.0036, 0.0039],
	"dispenser": [0.00125, 0.005, 0.0075, 0.010, 0.0125, 0.015, 0.0165, 0.018, 0.0195],
}
## Solo estas fuentes cobran el único «debido»: ni un bicho cualquiera ni el dispensador lo regalan.
const PITY_PAYS: Array[String] = ["boss", "champion", "chest"]
const PITY_GUARANTEE: float = 2.5

static var pity: float = 0.0


static func at_tier(table: Array, zone_tier: int) -> float:
	return float(table[clampi(zone_tier, 1, table.size()) - 1])


static func base_chance(source: String, zone_tier: int) -> float:
	return at_tier(CHANCE.get(source, CHANCE["normal"]), zone_tier)


## Recién caído uno la suerte baja a la mitad; con un único "debido" ya es normal y sigue subiendo.
static func chance(source: String, zone_tier: int) -> float:
	if zone_tier > 1 and pity >= PITY_GUARANTEE and PITY_PAYS.has(source):
		return 1.0
	return minf(1.0, base_chance(source, zone_tier) * (0.5 + pity))


static func roll(source: String, zone_tier: int, rng: RandomNumberGenerator) -> bool:
	if rng.randf() < chance(source, zone_tier):
		pity = 0.0
		return true
	pity += base_chance(source, zone_tier)
	return false
