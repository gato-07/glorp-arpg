class_name ComputedStats
extends RefCounted

var attributes: StatBlock = StatBlock.new()
var max_hp: float = 100.0
var max_mana: float = 50.0
var hp_regen: float = 1.0
var mana_regen: float = 2.0

var min_damage: float = 5.0
var max_damage: float = 10.0
var physical_damage: float = 10.0
var white_damage: float = 0.0
var dark_damage: float = 0.0
var tech_damage: float = 0.0

var armor: float = 5.0
var crit_chance: float = 0.05
var crit_multiplier: float = 1.65
## Ataques por segundo de verdad, y el valor sin suavizar al que se aplican las mejoras temporales.
var attack_speed: float = 1.0
var attack_speed_raw: float = 1.0
var move_speed: float = 110.0
var life_leech: float = 0.0
var tech_proc_chance: float = 0.0
var cooldown_reduction: float = 0.0

var res_physical: float = 0.0
var res_white: float = 0.0
var res_dark: float = 0.0
var res_tech: float = 0.0
