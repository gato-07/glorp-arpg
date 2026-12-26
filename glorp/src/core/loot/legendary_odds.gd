class_name LegendaryOdds
extends RefCounted
## Probabilidad de los objetos únicos según la fuente y el progreso (tier 1..6, ver ZoneRegistry).
## `pity` es la mala suerte acumulada: suma la probabilidad de cada intento fallido, sube las
## siguientes y se pone a cero al caer uno. GameState la guarda con la partida.

const CHANCE: Dictionary = {
	"boss": [0.02, 0.10, 0.15, 0.20, 0.25, 0.30],
	"champion": [0.002, 0.010, 0.016, 0.022, 0.028, 0.035],
	"chest": [0.003, 0.014, 0.022, 0.030, 0.038, 0.045],
	"normal": [0.001, 0.006, 0.010, 0.014, 0.018, 0.022],
	"dispenser": [0.005, 0.020, 0.030, 0.040, 0.050, 0.060],
}
## Hueco de escaparate del mercader. No usa la mala suerte: sus ofertas dependen solo de la semilla.
const MERCHANT: Array[float] = [0.0, 0.08, 0.13, 0.18, 0.23, 0.28]
const PITY_GUARANTEE: float = 2.5

static var pity: float = 0.0


static func at_tier(table: Array, zone_tier: int) -> float:
	return float(table[clampi(zone_tier, 1, table.size()) - 1])


static func base_chance(source: String, zone_tier: int) -> float:
	return at_tier(CHANCE.get(source, CHANCE["normal"]), zone_tier)


## Recién caído uno la suerte baja a la mitad; con un único "debido" ya es normal y sigue subiendo.
static func chance(source: String, zone_tier: int) -> float:
	if zone_tier > 1 and pity >= PITY_GUARANTEE:
		return 1.0
	return minf(1.0, base_chance(source, zone_tier) * (0.5 + pity))


static func roll(source: String, zone_tier: int, rng: RandomNumberGenerator) -> bool:
	if rng.randf() < chance(source, zone_tier):
		pity = 0.0
		return true
	pity += base_chance(source, zone_tier)
	return false
