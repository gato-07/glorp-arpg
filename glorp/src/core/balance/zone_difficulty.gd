class_name ZoneDifficulty
extends RefCounted
## Dureza extra por progreso de zona (tier 1..6). El equipo hace crecer el daño del jugador mucho
## más deprisa que la vida lineal por nivel de Enemy y BossEntity; esto cierra esa brecha sin tocar
## sus fórmulas. Un bicho normal aguanta unos 2 o 3 golpes de arma (al
## limpiar la primera zona, uno). Calibrado con tests/tools/balance_sim.gd.

const ENEMY_HP: Array[float] = [3.2, 6.2, 8.2, 8.8, 9.6, 9.8]
const BOSS_HP: Array[float] = [14.0, 21.0, 26.0, 29.0, 32.0, 38.0]
const DAMAGE: Array[float] = [1.3, 1.9, 2.4, 2.7, 3.0, 3.3]


static func _at(table: Array[float], tier: int) -> float:
	return 1.0 if tier <= 0 else table[mini(tier, table.size()) - 1]


static func hp_mult(tier: int, is_boss: bool) -> float:
	return _at(BOSS_HP if is_boss else ENEMY_HP, tier)


static func damage_mult(tier: int) -> float:
	return _at(DAMAGE, tier)


## Llamar justo después de setup() de un enemigo o jefe.
static func apply(foe: Node, tier: int, is_boss: bool = false) -> void:
	var hp: float = roundf(float(foe.get("max_hp")) * hp_mult(tier, is_boss))
	foe.set("max_hp", hp)
	foe.set("hp", hp)
