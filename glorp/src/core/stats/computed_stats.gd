class_name ComputedStats
extends RefCounted

var attributes: StatBlock = StatBlock.new()
var max_hp: float = 100.0
var max_mana: float = 50.0
## Vida por segundo en calma; peleando queda PlayerPassives.FIGHT_REGEN de ella.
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
## Ataques por segundo de verdad. Ritmo base del arma y lo que lo acelera van aparte para que las
## mejoras temporales pasen por la misma curva (StatCalculator.attack_rate).
var attack_speed: float = 1.0
var attack_speed_base: float = 1.0
var attack_speed_extra: float = 0.0
## Píxeles por segundo, y lo que suman destreza, equipo y comida antes de la curva (move_rate).
var move_speed: float = 108.0
var move_extra: float = 0.0
var life_leech: float = 0.0
var tech_proc_chance: float = 0.0
var cooldown_reduction: float = 0.0
## Parte extra de toda la experiencia ganada (0.22 = 22 %). La pone GameState desde las mejoras.
var xp_gain: float = 0.0

var res_physical: float = 0.0
var res_white: float = 0.0
var res_dark: float = 0.0
var res_tech: float = 0.0
