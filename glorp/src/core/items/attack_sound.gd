class_name AttackSound
extends RefCounted
## Qué suena al atacar y al acertar. Cada arma tiene su voz (`atk_<arma>`) y cada manera de golpear,
## su impacto (`imp_<manera>`). Si falta un sonido se usa el de su familia.

## Lo que está golpeando ahora mismo: el arma (o el proyectil) lo pone justo antes de take_damage y lo
## vacía después. "" = habilidad u otra cosa: decide el tipo de daño.
static var blow: String = ""

## Un golpe en área alcanza a muchos a la vez: dentro de esta ventana suenan dos impactos (el segundo,
## más bajo) y un solo crítico. El resto no añade nada y taparía lo demás.
const WINDOW_MS: int = 45
const MAX_IMPACTS: int = 2
const SECOND_DB: float = -5.0

static var _since: int = -1000
static var _impacts: int = 0
static var _crits: int = 0


## El arma ataca. id: ItemData.id ("" = puños). extra: tipo de daño que le suman los afijos, o -1.
static func weapon(id: String, family: String, damage_type: int, tone: float = 1.0, extra: int = -1) -> void:
	if extra > GameEnums.DamageType.PHYSICAL and extra != damage_type:
		var layer: String = "elem_" + element(extra)
		SoundManager.play_sfx(layer, 0.08, -15.0)
	var own: String = "atk_" + (id if id != "" else "fist")
	if SoundManager.has_sfx(own):
		SoundManager.play_sfx(own, 0.05, -6.0)
	else:
		WeaponFamily.play_sound(family, damage_type, tone)


## Manera de golpear de cada familia de arma.
static func blow_of(family: String) -> String:
	match family:
		"light", "boomerang":
			return "blade"
		"heavy":
			return "cleave"
		"stab", "lance", "throw":
			return "pierce"
		"slam":
			return "crush"
		"pistol", "rifle", "blast":
			return "bullet"
		"beam":
			return "beam"
	return "" # varitas y bastones: suena la magia


## Apellido de los sonidos de cada tipo de daño.
static func element(damage_type: int) -> String:
	match damage_type:
		GameEnums.DamageType.WHITE_MAGIC:
			return "white"
		GameEnums.DamageType.DARK_MAGIC:
			return "dark"
		GameEnums.DamageType.BIZARRE_TECH:
			return "tech"
	return "phys"


## Impacto que toca. Lo indirecto (salpicaduras, arcos, aparatos) no hereda el arma en curso.
static func impact_of(damage_type: int, blocked: bool, source: int = PlayerPassives.SRC_DIRECT) -> String:
	if blocked:
		return "imp_block"
	return "imp_" + (blow if blow != "" and source == PlayerPassives.SRC_DIRECT else element(damage_type))


## El golpe llega a alguien.
static func hit(damage_type: int, is_crit: bool, blocked: bool, volume_db: float, source: int = PlayerPassives.SRC_DIRECT) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _since > WINDOW_MS:
		_since = now
		_impacts = 0
		_crits = 0
	if _impacts < MAX_IMPACTS:
		SoundManager.play_sfx(impact_of(damage_type, blocked, source), 0.07, volume_db + SECOND_DB * float(_impacts))
		_impacts += 1
	if is_crit and not blocked and _crits == 0:
		_crits = 1
		SoundManager.play_sfx("imp_crit", 0.05, volume_db)
