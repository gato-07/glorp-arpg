extends Node

signal player_stats_changed()
signal player_vitals_changed(hp: float, max_hp: float, mana: float, max_mana: float, shield: float)
signal player_level_changed(level: int, xp: int, xp_to_next: int, unspent_points: int)
signal shards_changed(shards: int)
signal inventory_changed()
signal equipment_changed()
signal skill_tree_changed()
signal skill_slots_changed()
## El jugador cambió las teclas de las habilidades (SkillKeys)
signal skill_keys_changed()
signal enemy_killed_by_player(world_pos: Vector2)
signal player_died()
signal zone_changed(zone_id: String, zone_name: String)
signal zone_transition_requested(target_zone_id: String, spawn_tag: String)
signal waypoint_modal_requested()
signal dialog_requested(npc_id: String)
signal shop_requested()
signal slot_machine_requested()
signal blackjack_requested()
signal roulette_requested()
signal trainer_requested()
signal codex_requested()
signal room_requested()
## Sentarse a la mesa redonda: el mundo sienta al héroe y el HUD abre la carta de Moraga.
signal meal_requested()
## Alijo del Bastión: el cofre pide abrirlo y el panel avisa de cómo queda (la tapa lo sigue)
signal stash_requested(chest: Node2D)
signal stash_toggled(open: bool)
signal codex_entry_unlocked(entry_id: String)
signal merchant_stock_changed()
signal expedition_started(number: int)
## Cambió algún encargo de Juan
signal quests_changed()
## Botón o tecla del portal de vuelta al Bastión
signal town_portal_requested()
## Pedir comercio al compañero con ese número en la sala
signal trade_requested(peer_id: int)
signal boss_spawned(boss_name: String, subtitle: String, hp: float, max_hp: float)
signal boss_hp_changed(hp: float, max_hp: float)
signal boss_defeated(boss_name: String)
signal floating_text_requested(world_pos: Vector2, text: String, color: Color)
signal toast_message(text: String, color: Color)
signal skill_cooldown_updated(slot_index: int, remaining: float, duration: float)


func _ready() -> void:
	_setup_input_map()


func _setup_input_map() -> void:
	_ensure_key_action("move_up", [KEY_W, KEY_UP])
	_ensure_key_action("move_down", [KEY_S, KEY_DOWN])
	_ensure_key_action("move_left", [KEY_A, KEY_LEFT])
	_ensure_key_action("move_right", [KEY_D, KEY_RIGHT])

	_ensure_key_action("attack_primary", [KEY_J])
	_ensure_mouse_action("attack_primary", MOUSE_BUTTON_LEFT)

	_ensure_key_action("attack_secondary", [KEY_K])
	_ensure_mouse_action("attack_secondary", MOUSE_BUTTON_RIGHT)

	_ensure_key_action("dash", [KEY_SHIFT, KEY_SPACE])
	_ensure_key_action("interact", [KEY_E])
	_ensure_key_action("toggle_inventory", [KEY_I])
	_ensure_key_action("toggle_character", [KEY_C])
	_ensure_key_action("toggle_skills", [KEY_T])
	_ensure_key_action("toggle_map", [KEY_TAB])
	_ensure_key_action("show_loot_labels", [KEY_ALT])
	_ensure_key_action("belt_1", [KEY_1])
	_ensure_key_action("belt_2", [KEY_2])
	_ensure_key_action("belt_3", [KEY_3])
	_ensure_key_action("belt_4", [KEY_4])
	_ensure_key_action("town_portal", [KEY_B])
	_ensure_key_action("toggle_quests", [KEY_L])
	_ensure_key_action("toggle_mute", [KEY_M])
	_ensure_key_action("pause", [KEY_ESCAPE])
	_ensure_key_action("chat", [KEY_ENTER, KEY_KP_ENTER])
	# Las de habilidad (skill_slot_1..12 y skill_special) las elige el jugador. Al final: miran que no choquen.
	SkillKeys.apply()


func _ensure_key_action(action_name: String, keys: Array) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	for key_code in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = key_code as Key
		if not InputMap.action_has_event(action_name, ev):
			InputMap.action_add_event(action_name, ev)


func _ensure_mouse_action(action_name: String, button: MouseButton) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	if not InputMap.action_has_event(action_name, ev):
		InputMap.action_add_event(action_name, ev)
