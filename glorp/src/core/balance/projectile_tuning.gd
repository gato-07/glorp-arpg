class_name ProjectileTuning
extends RefCounted
## Punto único de la velocidad de los proyectiles. Quien dispara sigue indicando su velocidad y
## duración de siempre; Projectile.setup() las pasa por aquí. El alcance (velocidad x duración) se
## conserva: si algo vuela más rápido, dura menos.

## Velocidad base del jugador sin equipo (StatCalculator.BASE_MOVE); con todo encima llega a 145.
const PLAYER_BASE_SPEED: float = 108.0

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
	"proj_bolt": 1.45, # virote de ballesta
	"proj_kunai": 1.45,
	# Balas: FIREARMS ya da su velocidad real
	"proj_bullet": 1.0,
	"proj_slug": 1.0,
	"proj_pellet": 1.0,
	"proj_cannonball": 1.0,
}
const PLAYER_MULT_DEFAULT: float = 1.2
const PLAYER_MAX: float = 440.0
## Las balas no obedecen a PLAYER_MAX: se notan por la estela, no por seguirlas con la vista.
const BULLETS: Array[String] = ["proj_bullet", "proj_slug", "proj_pellet", "proj_cannonball"]
const BULLET_MAX: float = 900.0

## Armas de fuego (ItemData.firearm). damage y crit se aplican a cada proyectil; speed x life es el
## alcance; blast, el radio en el que salpica la mitad del daño; muzzle, la distancia a la boca.
const FIREARMS: Dictionary = {
	"pistol": {"sprite": "proj_bullet", "sfx": "gunshot", "count": 1, "spread": 0.0, "speed": 620.0, "life": 0.38, "damage": 1.0, "crit": 0.0, "pierce": false, "blast": 0.0, "muzzle": 15.0, "recoil": 55.0, "shake": 1.2},
	"rifle": {"sprite": "proj_slug", "sfx": "gunshot", "count": 1, "spread": 0.0, "speed": 820.0, "life": 0.42, "damage": 1.0, "crit": 0.10, "pierce": true, "blast": 0.0, "muzzle": 19.0, "recoil": 95.0, "shake": 2.0},
	"shotgun": {"sprite": "proj_pellet", "sfx": "shotgun", "count": 6, "spread": 34.0, "speed": 540.0, "life": 0.22, "damage": 0.35, "crit": 0.0, "pierce": false, "blast": 0.0, "muzzle": 17.0, "recoil": 125.0, "shake": 2.6},
	"cannon": {"sprite": "proj_cannonball", "sfx": "cannon", "count": 1, "spread": 0.0, "speed": 330.0, "life": 0.62, "damage": 1.45, "crit": 0.0, "pierce": false, "blast": 36.0, "muzzle": 17.0, "recoil": 150.0, "shake": 3.6},
}

## Enemigos y jefes: legibles en la primera zona y algo más rápidos después.
const ENEMY_MULT: float = 1.08
const ENEMY_PER_TIER: float = 0.055
const ENEMY_MAX: float = 245.0
## Parte de la velocidad extra del jugador (por encima de la base) que se suma al proyectil: quien
## corre mucho sigue esquivando mejor, pero ya no deja los disparos atrás.
const ENEMY_CHASE: float = 0.50
## El tirador rápido no alcanza a sus propios proyectiles.
const PLAYER_CHASE: float = 0.40


static func is_bullet(sprite_id: String) -> bool:
	return BULLETS.has(sprite_id)


## ¿Es un proyectil de jugador? (los que llegan por la red se comprueban)
static func is_known(sprite_id: String) -> bool:
	return PLAYER_MULT.has(sprite_id) or sprite_id == "proj_ice"


static func tuned_speed(raw: float, from_player: bool, sprite_id: String, zone_tier: int, player_speed: float) -> float:
	if from_player and is_bullet(sprite_id):
		return minf(raw, BULLET_MAX)
	var extra: float = maxf(0.0, player_speed - PLAYER_BASE_SPEED)
	if from_player:
		return minf(maxf(raw, PLAYER_MAX), raw * float(PLAYER_MULT.get(sprite_id, PLAYER_MULT_DEFAULT)) + extra * PLAYER_CHASE)
	var mult: float = ENEMY_MULT + ENEMY_PER_TIER * float(maxi(1, zone_tier) - 1)
	return minf(maxf(raw, ENEMY_MAX), raw * mult + extra * ENEMY_CHASE)
