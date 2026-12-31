class_name WeaponFamily
extends RefCounted
## Tipo de ataque de un arma, sacado de los datos que ya tiene. De él salen el gesto, el movimiento
## del arma (WeaponMotion), la estela (WeaponFx) y el sonido.

## Gestos de HeroMotion (si hay dos, se alternan) y sonido: [efecto, volumen, tono]. El sonido es
## el de reserva: cada arma del catálogo tiene el suyo (AttackSound.weapon).
const SPECS: Dictionary = {
	"light": {"gestures": ["attack", "attack_up"], "sound": ["swing", -7.5, 1.18]},
	"heavy": {"gestures": ["sweep"], "sound": ["swing", -4.5, 0.66]},
	"stab": {"gestures": ["stab"], "sound": ["thrust", -7.0, 1.28]},
	"lance": {"gestures": ["thrust"], "sound": ["thrust", -5.5, 0.80]},
	"slam": {"gestures": ["slam"], "sound": ["slam", -5.5, 0.92]},
	"pistol": {"gestures": ["pistol"], "sound": ["gunshot", -6.5, 1.0]},
	"rifle": {"gestures": ["shoot"], "sound": ["gunshot", -6.0, 0.86]},
	"blast": {"gestures": ["blast"], "sound": ["shotgun", -6.5, 1.0]},
	"throw": {"gestures": ["throw"], "sound": ["shuriken", -7.0, 1.08]},
	"boomerang": {"gestures": ["toss"], "sound": ["boomerang", -6.5, 0.92]},
	"wand": {"gestures": ["wand"], "sound": ["shoot", -7.5, 1.16]},
	"staff": {"gestures": ["staff"], "sound": ["shoot", -5.5, 0.72]},
	"beam": {"gestures": ["beam"], "sound": ["beam", -6.5, 1.0]},
}


## Sin arma (puños) se pelea como con una ligera.
static func of(d: ItemData) -> String:
	if d == null:
		return "light"
	var two: bool = d.handedness == GameEnums.WeaponHandedness.TWO_HAND
	match d.firearm:
		"pistol", "rifle":
			return d.firearm
		"shotgun", "cannon":
			return "blast"
	match d.attack_style:
		GameEnums.WeaponAttackStyle.THRUST:
			return "lance" if two else "stab"
		GameEnums.WeaponAttackStyle.BOOMERANG:
			return "boomerang"
		GameEnums.WeaponAttackStyle.BEAM:
			return "beam"
		GameEnums.WeaponAttackStyle.NOVA_SLAM:
			return "slam"
		GameEnums.WeaponAttackStyle.BURST_SHOT:
			return "staff"
		GameEnums.WeaponAttackStyle.PROJECTILE:
			if d.ammo == "bolt":
				return "rifle"
			if d.ammo != "" or d.icon_id.contains("shuriken"):
				return "throw"
			return "staff" if two else "wand"
	return "heavy" if two else "light"


static func gestures(family: String, off_hand: bool) -> Array[String]:
	var out: Array[String] = []
	for anim: String in SPECS[family]["gestures"]:
		out.append(anim + "_off" if off_hand else anim)
	return out


## ¿Da un paso adelante al golpear?
static func steps_in(family: String) -> bool:
	return family in ["light", "heavy", "stab", "lance"]


## tone: matiz propio del arma (WeaponFlair.pitch).
static func play_sound(family: String, damage_type: int, tone: float = 1.0) -> void:
	var s: Array = SPECS[family]["sound"]
	SoundManager.play_sfx(s[0], 0.06, s[1], float(s[2]) * type_pitch(damage_type) * tone)


## Matiz de cada tipo de daño: lo blanco suena más claro, lo oscuro más hondo.
static func type_pitch(damage_type: int) -> float:
	match damage_type:
		GameEnums.DamageType.WHITE_MAGIC:
			return 1.07
		GameEnums.DamageType.DARK_MAGIC:
			return 0.88
		GameEnums.DamageType.BIZARRE_TECH:
			return 1.14
	return 1.0
