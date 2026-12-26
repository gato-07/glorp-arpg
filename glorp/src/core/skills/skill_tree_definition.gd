class_name SkillTreeDefinition
extends RefCounted

var id: String = ""
var display_name: String = ""
var subtitle: String = ""
var description: String = ""
var theme_color: Color = Color("#D8B86A")
var accent_color: Color = Color("#42F5E6")
var primary_damage_type: int = GameEnums.DamageType.PHYSICAL
var icon_id: String = "tree_cleric"
var nodes: Array[SkillNodeDefinition] = []
