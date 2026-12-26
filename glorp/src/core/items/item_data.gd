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

@export var heal_hp: float = 0.0
@export var restore_mana: float = 0.0

var base_bonuses: StatBlock = StatBlock.new()
