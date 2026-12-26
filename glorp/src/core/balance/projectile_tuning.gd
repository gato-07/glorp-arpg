class_name ProjectileTuning
extends RefCounted
## Punto único de la velocidad de los proyectiles. Quien dispara sigue indicando su velocidad y
## duración de siempre; Projectile.setup() las pasa por aquí. El alcance (velocidad x duración) se
## conserva: si algo vuela más rápido, dura menos.

## Velocidad base del jugador sin equipo (StatCalculator: 108 + 1,2 x 6 de destreza).
const PLAYER_BASE_SPEED: float = 115.0

## Carácter de cada proyectil del jugador, clon, torreta y drones.
const PLAYER_MULT: Dictionary = {
	"proj_shuriken": 1.45, # filo ligero: lo más rápido
	"proj_magma": 1.45, # perdigones: corto y seco
	"proj_tech": 1.35, # virotes, balas y descargas
	"proj_arcane": 1.22,
	"proj_holy": 1.18,
	"proj_wave": 1.12,
	"proj_boomerang": 1.12, # se tiene que ver ir y volver
	"proj_void": 1.05, # pesado y perforante
}
const PLAYER_MULT_DEFAULT: float = 1.2
const PLAYER_MAX: float = 440.0

## Enemigos y jefes: legibles en la primera zona y algo más rápidos después.
const ENEMY_MULT: float = 1.08
const ENEMY_PER_TIER: float = 0.055
const ENEMY_MAX: float = 245.0
## Parte de la velocidad extra del jugador (por encima de la base) que se suma al proyectil: quien
## corre mucho sigue esquivando mejor, pero ya no deja los disparos atrás.
const ENEMY_CHASE: float = 0.50
## El tirador rápido no alcanza a sus propios proyectiles.
const PLAYER_CHASE: float = 0.40


## ¿Es un proyectil de jugador? (los que llegan por la red se comprueban)
static func is_known(sprite_id: String) -> bool:
	return PLAYER_MULT.has(sprite_id) or sprite_id == "proj_ice"


static func tuned_speed(raw: float, from_player: bool, sprite_id: String, zone_tier: int, player_speed: float) -> float:
	var extra: float = maxf(0.0, player_speed - PLAYER_BASE_SPEED)
	if from_player:
		return minf(maxf(raw, PLAYER_MAX), raw * float(PLAYER_MULT.get(sprite_id, PLAYER_MULT_DEFAULT)) + extra * PLAYER_CHASE)
	var mult: float = ENEMY_MULT + ENEMY_PER_TIER * float(maxi(1, zone_tier) - 1)
	return minf(maxf(raw, ENEMY_MAX), raw * mult + extra * ENEMY_CHASE)
