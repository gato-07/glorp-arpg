class_name ZoneDifficulty
extends RefCounted
## Dureza extra por progreso de zona (tier 1..6). El equipo hace crecer el daño del jugador mucho
## más deprisa que la vida lineal por nivel de Enemy y BossEntity; esto cierra esa brecha sin tocar
## sus fórmulas. Un bicho normal aguanta unos 2 o 3 golpes de arma (al
## limpiar la primera zona, uno). Calibrado con tests/tools/balance_sim.gd.

const ENEMY_HP: Array[float] = [3.2, 6.2, 8.2, 8.8, 9.6, 9.8]
const BOSS_HP: Array[float] = [14.0, 21.0, 25.0, 28.0, 31.0, 34.0]
const DAMAGE: Array[float] = [1.3, 1.9, 2.4, 2.7, 3.0, 3.3]
## Los jefes no usan DAMAGE: su golpe se mide en vida de un personaje de su nivel. Peso 1 (un
## proyectil suelto) = BOSS_HIT de esa vida; los golpes fuertes y avisados pesan hasta 2,75.
## BOSS_DAMAGE es el ajuste por zona, 1 = lo dicho.
const BOSS_DAMAGE: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
const BOSS_HIT: float = 0.12


## Experiencia de más por cada nivel que el enemigo te saca: quien va con prisa acaba alcanzando a la
## zona en vez de quedarse atrás para siempre. A la par o por encima no cambia nada.
const CATCH_UP: float = 0.30
const CATCH_UP_LEVELS: int = 5


static func catch_up(foe_level: int, player_level: int) -> float:
	return 1.0 + CATCH_UP * float(clampi(foe_level - player_level, 0, CATCH_UP_LEVELS))


static func _at(table: Array[float], tier: int) -> float:
	return 1.0 if tier <= 0 else table[mini(tier, table.size()) - 1]


static func hp_mult(tier: int, is_boss: bool) -> float:
	return _at(BOSS_HP if is_boss else ENEMY_HP, tier)


static func damage_mult(tier: int) -> float:
	return _at(DAMAGE, tier)


## Vida efectiva (Vida entre lo que dejan pasar sus resistencias) de un personaje medio de ese nivel
## con equipo normal. Ajustada a balance_sim.hero_at(): 1 -> 289, 6 -> 587, 11 -> 925, 16 -> 1427.
static func hero_life(level: int) -> float:
	return 230.0 + 50.0 * float(level) + 1.5 * float(level * level)


## Daño final (antes de resistencias) de un golpe de jefe de ese peso.
static func boss_hit(weight: float, level: int, tier: int) -> float:
	return weight * BOSS_HIT * hero_life(level) * _at(BOSS_DAMAGE, tier)


## Lo mismo, tal como lo debe emitir el jefe: GameState.damage_player lo multiplicará por la zona, y
## así ningún aviso ni proyectil necesita decir por la red si es de un jefe.
static func boss_raw(weight: float, level: int, tier: int) -> float:
	return boss_hit(weight, level, tier) / damage_mult(tier)


## Llamar justo después de setup() de un enemigo o jefe.
static func apply(foe: Node, tier: int, is_boss: bool = false) -> void:
	var hp: float = roundf(float(foe.get("max_hp")) * hp_mult(tier, is_boss))
	foe.set("max_hp", hp)
	foe.set("hp", hp)
