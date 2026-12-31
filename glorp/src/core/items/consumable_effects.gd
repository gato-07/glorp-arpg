class_name ConsumableEffects
extends RefCounted
## Efectos de los consumibles, según ItemData.use_effect:
##   buff    {id, duration, bonuses}        mejora temporal; mismo id = se renueva
##   bomb    {damage, per_level, radius, damage_type, status, color, sfx}
##   return  {}                             abre al instante el portal al Bastión, sin conjuro
##   shield  {ratio}                        escudo según la vida máxima

const THROW_RANGE: float = 110.0


static func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


static func _player() -> Node2D:
	return _tree().get_first_node_in_group("player") as Node2D


## Devuelve "" si se puede usar o el motivo por el que no. Se llama antes de gastar el objeto.
static func can_use(item: ItemInstance) -> String:
	if item == null or item.base_data == null:
		return "Nada que usar"
	if item.base_data.shares_wait() and GameState.buffs.drink_wait > 0.0:
		return "Aún no puedes tomar otra poción: faltan %d s" % ceili(GameState.buffs.drink_wait)
	match item.base_data.use_effect:
		"bomb":
			if _player() == null:
				return "Aquí no se puede lanzar"
		"return":
			var wr: WorldRoot = _tree().get_first_node_in_group("world_root") as WorldRoot
			return wr.portal_block() if wr != null else "Aquí no hay adónde volver"
		"shield":
			if GameState.current_shield >= GameState.computed_stats.max_hp * GameState._get_shield_cap_ratio() - 1.0:
				return "Tu escudo ya está al máximo"
	return ""


static func apply(item: ItemInstance) -> void:
	var data: ItemData = item.base_data
	GameState.buffs.consume(data)
	var p: Dictionary = data.use_params
	match data.use_effect:
		"buff":
			GameState.buffs.add(str(p["id"]), p["bonuses"] as StatBlock, float(p["duration"]), data.display_name, data.icon_id)
			_float_text(data.display_name, Color("#FFD94A"))
		"bomb":
			_throw_bomb(p, data.icon_id)
		"return":
			(_tree().get_first_node_in_group("world_root") as WorldRoot).open_town_portal()
		"shield":
			GameState.add_shield(GameState.computed_stats.max_hp * float(p["ratio"]))
			_float_text("Égida", Color("#FFF3A8"))
		"bizarre_warranty":
			GameState.add_shield(GameState.computed_stats.max_hp * float(p["ratio"]))
			GameState.buffs.add(str(p["id"]), p["bonuses"] as StatBlock, float(p["duration"]), data.display_name, data.icon_id)
			_float_text("¡Garantía vigente!", Color("#FFD94A"))


static func bomb_damage(p: Dictionary) -> float:
	return float(p["damage"]) + float(p["per_level"]) * float(GameState.level - 1)


static func _throw_bomb(p: Dictionary, icon_id: String) -> void:
	var player: Node2D = _player()
	if player == null or player.get_parent() == null:
		return
	var offset: Vector2 = (player.get_global_mouse_position() - player.global_position).limit_length(THROW_RANGE)
	var target: Vector2 = player.global_position + offset
	if player.has_method("last_walkable_towards"):
		target = player.call("last_walkable_towards", target, false) as Vector2
	var bomb := ThrownBomb.new()
	bomb.params = p
	bomb.icon_id = icon_id
	bomb.damage = bomb_damage(p)
	bomb.from = player.global_position
	bomb.position = target
	player.get_parent().add_child(bomb)
	SoundManager.play_sfx("sk_bomb_throw", 0.08, -8.0)


static func _float_text(text: String, color: Color) -> void:
	var player: Node2D = _player()
	if player != null:
		EventBus.floating_text_requested.emit(player.global_position + Vector2(0.0, -22.0), text, color)
