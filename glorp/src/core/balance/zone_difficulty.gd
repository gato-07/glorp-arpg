class_name ZoneDifficulty
extends RefCounted
## Dureza extra por paso del viaje (ZoneRegistry.step_of: el nivel mínimo de la zona, 1..24, con las
## cavernas y las zonas de paso). El equipo hace crecer el daño del jugador mucho más deprisa que la
## vida lineal por nivel de Enemy y BossEntity; esto cierra esa brecha sin tocar sus fórmulas. Un
## valor por paso y sin escalones: cada zona aprieta un poco más que la anterior. Depende solo de la
## zona, así anfitrión e invitados sacan siempre lo mismo. Calibrado con tests/tools/balance_sim.gd.

const ENEMY_HP: Array[float] = [3.2, 4.3, 5.1, 5.7, 6.3, 7.0, 8.0, 9.1, 10.1, 11.1, 12.1, 13.2, 14.4, 15.6, 16.8, 17.4, 18.5, 19.7, 21.2, 22.5, 23.9, 25.5, 26.8, 28.0]
const BOSS_HP: Array[float] = [14.6, 16.4, 18.2, 20.0, 21.3, 23.0, 26.2, 30.4, 33.0, 35.2, 37.4, 40.0, 42.8, 45.0, 47.0, 50.9, 53.1, 55.3, 57.9, 60.4, 62.9, 65.5, 68.3, 71.0]
const DAMAGE: Array[float] = [1.44, 1.52, 1.62, 1.73, 1.85, 1.97, 2.1, 2.24, 2.39, 2.55, 2.71, 2.87, 3.03, 3.18, 3.32, 3.37, 3.42, 3.47, 3.57, 3.67, 3.78, 3.86, 3.94, 4.02]
## Los jefes no usan DAMAGE: su golpe se mide en vida de un personaje de su nivel. Peso 1 (un
## proyectil suelto) = BOSS_HIT de esa vida; los golpes fuertes y avisados pesan hasta 2,75.
const BOSS_HIT: float = 0.12
## Por nivel de enemigo a partir del último paso.
const LATE_HP: float = 0.027


## Experiencia de más por cada nivel que el enemigo te saca: quien va con prisa acaba alcanzando a la
## zona en vez de quedarse atrás para siempre. A la par o por encima no cambia nada.
const CATCH_UP: float = 0.40
const CATCH_UP_LEVELS: int = 5
## Y al revés: pasarse de nivel no rinde. Con uno o dos de más no se nota; después, cada nivel quita
## esto hasta quedarse en el mínimo.
const OVER_FREE: int = 2
const OVER_STEP: float = 0.17
const OVER_MIN: float = 0.15


## Parte de la experiencia de un enemigo que se lleva alguien de ese nivel.
static func catch_up(foe_level: int, player_level: int) -> float:
	var over: int = player_level - foe_level - OVER_FREE
	if over > 0:
		return maxf(OVER_MIN, 1.0 - OVER_STEP * float(over))
	return 1.0 + CATCH_UP * float(clampi(foe_level - player_level, 0, CATCH_UP_LEVELS))


static func _at(table: Array[float], step: int) -> float:
	return 1.0 if step <= 0 else table[mini(step, table.size()) - 1]


static func hp_mult(step: int, is_boss: bool) -> float:
	return _at(BOSS_HP if is_boss else ENEMY_HP, step)


static func damage_mult(step: int) -> float:
	return _at(DAMAGE, step)


## Vida efectiva (Vida entre lo que dejan pasar sus resistencias) de un personaje medio de ese nivel
## con equipo normal. Ajustada a balance_sim.hero_at(): 1 -> 289, 6 -> 587, 11 -> 925, 16 -> 1427.
static func hero_life(level: int) -> float:
	return 230.0 + 50.0 * float(level) + 1.5 * float(level * level)


## Daño final (antes de resistencias) de un golpe de jefe de ese peso.
static func boss_hit(weight: float, level: int) -> float:
	return weight * BOSS_HIT * hero_life(level)


## Lo mismo, tal como lo debe emitir el jefe: GameState.damage_player lo multiplicará por la zona, y
## así ningún aviso ni proyectil necesita decir por la red si es de un jefe.
static func boss_raw(weight: float, level: int, step: int) -> float:
	return boss_hit(weight, level) / damage_mult(step)


## Vida de más de un enemigo de ese nivel cuando el viaje ya no tiene más pasos: la última zona acompaña
## al jugador sin techo y el equipo crece más deprisa que la vida por nivel.
static func late_hp(level: int) -> float:
	return pow(1.0 + LATE_HP, float(maxi(0, level - ENEMY_HP.size())))


## Llamar justo después de setup() de un enemigo o jefe.
static func apply(foe: Node, step: int, is_boss: bool = false) -> void:
	var level: int = int(foe.get("boss_level" if is_boss else "enemy_level"))
	var hp: float = roundf(float(foe.get("max_hp")) * hp_mult(step, is_boss) * late_hp(level))
	foe.set("max_hp", hp)
	foe.set("hp", hp)
