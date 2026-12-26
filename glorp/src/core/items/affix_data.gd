class_name AffixData
extends RefCounted

var id: String = ""
var display_name: String = ""
var is_prefix: bool = true
var school: int = GameEnums.DamageType.PHYSICAL
var bonuses: StatBlock = StatBlock.new()
var summary_text: String = ""
