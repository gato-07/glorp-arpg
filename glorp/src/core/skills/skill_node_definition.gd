class_name SkillNodeDefinition
extends RefCounted

var id: String = ""
var tree_id: String = ""
var display_name: String = ""
var description: String = ""
var icon_id: String = "skill_empty"

## Mejora especial al llegar al rango máximo; "" si no tiene.
var mastery_text: String = ""

var is_active: bool = false
var tier: int = 0
var col: int = 1
var max_rank: int = 3

var required_nodes: Array[String] = []
var required_tree_points: int = 0

var damage_type: int = GameEnums.DamageType.PHYSICAL
var mana_cost: float = 0.0
var cooldown: float = 1.0
var damage_multiplier: float = 1.0
var range_px: float = 120.0

var passive_bonuses_per_rank: StatBlock = StatBlock.new()
var special_tag: String = ""
