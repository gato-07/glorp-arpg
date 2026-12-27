class_name ItemData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
@export var description: String = ""
@export var icon_id: String = "default"
@export var category: int = GameEnums.ItemCategory.MATERIAL
@export var equip_slot: int = GameEnums.EquipSlot.MAIN_HAND
@export var handedness: int = GameEnums.WeaponHandedness.NONE
@export var attack_style: int = GameEnums.WeaponAttackStyle.SWING
@export var affinity_tree: String = ""
@export var max_stack: int = 1

@export var base_min_damage: float = 0.0
@export var base_max_damage: float = 0.0
@export var base_attack_speed: float = 1.0
@export var base_armor: float = 0.0
@export var damage_type: int = GameEnums.DamageType.PHYSICAL
## Arma de fuego: clave de ProjectileTuning.FIREARMS ("pistol", "rifle", "shotgun", "cannon"); "" = no lo es
@export var firearm: String = ""
## Dibujo propio de lo que lanza ("bolt", "kunai"); "" = según el tipo de daño
@export var ammo: String = ""

@export var heal_hp: float = 0.0
@export var restore_mana: float = 0.0

## Consumibles especiales: lo interpreta ConsumableEffects.apply()
@export var use_effect: String = ""
var use_params: Dictionary = {}

## Peso relativo en el botín (equipo entre equipo, consumibles entre consumibles)
@export var drop_weight: float = 1.0
## Precio en Esquirlas del consumible en la tienda; 0 = precio de poción
@export var shop_price: int = 0

## Objeto de encargo: no se vende, no se comercia ni sale como botín normal
@export var quest: bool = false

## Tier de zona (ZoneRegistry) entre los que cae este objeto
@export var min_tier: int = 1
@export var max_tier: int = 6

## Daño, armadura y bonos base son los de NIVEL 1, ya ajustados al presupuesto de la ranura; los de
## una pieza concreta los da ItemInstance (ver ItemScaling).
var base_bonuses: StatBlock = StatBlock.new()
## Proporciones tal como están en el catálogo y por cuánto se multiplican
var raw_bonuses: StatBlock = base_bonuses
var stat_share: float = 1.0


## Pociones: actúan en DRINK_TIME segundos y comparten espera, así que nunca se acumulan entre sí.
## La comida y lo demás que cura no gasta esa espera, pero tarda FOOD_TIME y repetir solo empieza de
## nuevo. Lo aplica BuffState.
const DRINK_TIME: float = 3.5
const DRINK_WAIT: float = 10.0
const FOOD_TIME: float = 10.0


## ¿Es una poción? Lo que además da una mejora, escudo o portal no cuenta.
func shares_wait() -> bool:
	return use_effect == "" and (heal_hp > 0.0 or restore_mana > 0.0)


## Líneas del tooltip. Aquí y no en ConsumableEffects para que ItemInstance no dependa de los autoloads.
func get_use_lines() -> Array[String]:
	var lines: Array[String] = []
	var p: Dictionary = use_params
	match use_effect:
		"buff":
			for l: String in (p["bonuses"] as StatBlock).get_summary_lines():
				lines.append(l)
			lines.append("Duración: %d s" % int(p["duration"]))
		"bomb":
			lines.append("Área: %d de daño +%d por nivel (%s)" % [int(p["damage"]), int(p["per_level"]), GameEnums.damage_type_name(int(p["damage_type"]))])
			match str(p.get("status", "")):
				"freeze":
					lines.append("Congela a los enemigos")
				"burn":
					lines.append("Los deja ardiendo")
				"slow":
					lines.append("Los ralentiza")
		"return":
			lines.append("Abre un portal de vuelta al lobby")
		"shield":
			lines.append("Escudo del %d%% de la vida máxima" % int(round(float(p["ratio"]) * 100.0)))
	if heal_hp > 0.0 or restore_mana > 0.0:
		lines.append("Hace efecto en %s s" % String.num(DRINK_TIME if shares_wait() else FOOD_TIME, 1).replace(".", ","))
	if shares_wait():
		lines.append("Espera compartida: %d s" % int(DRINK_WAIT))
	return lines
