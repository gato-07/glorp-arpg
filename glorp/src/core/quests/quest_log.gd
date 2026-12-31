class_name QuestLog
extends RefCounted
## Encargos de Juan: el que está en marcha, los cumplidos y lo que falta. Solo datos y reglas; la
## interfaz y el mundo consultan aquí. Tolera partidas viejas o campos rotos.

const MAX_HISTORY: int = 30
const REPEAT_OFFER_COUNT: int = 3
const REWARD_CHOICES: int = 3
const REPEAT_CHOICE_EVERY: int = 3

var active_id: String = ""
## Ids de encargos de la cadena principal ya cumplidos (set: id -> true).
var completed: Dictionary = {}
## Cuántos encargos repetibles se han cumplido tras terminar la cadena.
var repeat_count: int = 0
## Datos del encargo repetible en curso, cuando active_id es un repetible.
var _active_repeatable: Dictionary = {}
## Historial reciente de encargos cumplidos (cadena y repetibles) para el diario.
var history: Array[Dictionary] = []

# Opciones de premio cacheadas para el encargo activo actual (evita cambiar al abrir/cerrar).
var _choices_key: String = ""
var _reward_choices: Array[ItemInstance] = []


func reset() -> void:
	active_id = ""
	completed.clear()
	repeat_count = 0
	_active_repeatable = {}
	history.clear()
	_clear_reward_cache()


func _clear_reward_cache() -> void:
	_choices_key = ""
	_reward_choices.clear()


func to_dict() -> Dictionary:
	var comp_list: Array = completed.keys()
	comp_list.sort()
	var hist_copy: Array = []
	for h: Dictionary in history:
		hist_copy.append(h.duplicate())
	return {
		"active": active_id,
		"completed": comp_list,
		"repeat_count": repeat_count,
		"repeat_offer": _active_repeatable.duplicate() if not _active_repeatable.is_empty() else {},
		"history": hist_copy,
	}


func load_dict(d: Dictionary) -> void:
	reset()
	if d.is_empty():
		return

	var raw_comp: Variant = d.get("completed")
	if raw_comp is Array:
		for v: Variant in raw_comp as Array:
			var qid: String = str(v)
			if QuestCatalog.is_main(qid):
				completed[qid] = true

	var raw_rep_count: Variant = d.get("repeat_count")
	if raw_rep_count is int or raw_rep_count is float:
		repeat_count = maxi(0, int(raw_rep_count))

	var raw_hist: Variant = d.get("history")
	if raw_hist is Array:
		for raw_entry: Variant in raw_hist as Array:
			if not (raw_entry is Dictionary):
				continue
			var ed: Dictionary = raw_entry as Dictionary
			var title: String = str(ed.get("title", "")).strip_edges()
			var item_id: String = str(ed.get("item_id", ""))
			if title == "" or ItemDatabase.get_item_data(item_id) == null:
				continue
			history.append({
				"id": str(ed.get("id", "")),
				"title": title,
				"item_id": item_id,
				"boss_type": str(ed.get("boss_type", "")),
				"zone_id": str(ed.get("zone_id", "")),
				"repeatable": bool(ed.get("repeatable", false)),
			})
			if history.size() >= MAX_HISTORY:
				break
	# Partida guardada con completed pero sin historial: reconstruimos lo básico para el diario.
	if history.is_empty() and not completed.is_empty():
		for q: Dictionary in QuestCatalog.MAIN_QUESTS:
			if completed.has(str(q["id"])):
				history.append({
					"id": str(q["id"]),
					"title": str(q["title"]),
					"item_id": str(q["item_id"]),
					"boss_type": str(q["boss_type"]),
					"zone_id": str(q["zone_id"]),
					"repeatable": false,
				})

	var raw_active: Variant = d.get("active")
	if raw_active is String:
		var cand: String = str(raw_active)
		if QuestCatalog.is_main(cand):
			if not completed.has(cand):
				active_id = cand
		elif cand.begins_with("rep_"):
			var raw_offer: Variant = d.get("repeat_offer")
			if raw_offer is Dictionary:
				var sanitized: Dictionary = _sanitize_repeatable(raw_offer as Dictionary, cand)
				if not sanitized.is_empty():
					active_id = str(sanitized["id"])
					_active_repeatable = sanitized


func _sanitize_repeatable(raw: Dictionary, expected_id: String) -> Dictionary:
	var tpl_id: String = str(raw.get("tpl_id", ""))
	var tpl: Dictionary = QuestCatalog.get_repeatable_template(tpl_id)
	if tpl.is_empty():
		return {}
	var item_id: String = str(tpl["item_id"])
	if ItemDatabase.get_item_data(item_id) == null:
		return {}
	return {
		"id": expected_id,
		"tpl_id": tpl_id,
		"title": str(tpl["title"]),
		"prompt": str(tpl["prompt"]),
		"item_id": item_id,
		"boss_type": str(tpl["boss_type"]),
		"zone_id": str(tpl["zone_id"]),
		"shards": int(tpl["shards"]), # el premio es el de hoy, no el que se guardó
		"xp_pct": float(tpl["xp_pct"]),
		"reward_choice": bool(raw.get("reward_choice", false)),
		"skill_point": 0,
		"repeatable": true,
	}


## Id del objeto de encargo que debe soltar ese jefe ahora mismo; "" si ninguno.
func boss_drop(boss_type: String) -> String:
	if boss_type == "" or active_id == "":
		return ""
	var q: Dictionary = get_active_quest()
	if q.is_empty() or str(q.get("boss_type", "")) != boss_type:
		return ""
	var item_id: String = str(q.get("item_id", ""))
	if item_id == "" or has_item(item_id):
		return ""
	return item_id


func has_active() -> bool:
	return not get_active_quest().is_empty()


func get_active_quest() -> Dictionary:
	if active_id == "":
		return {}
	var main_q: Dictionary = QuestCatalog.get_main(active_id)
	if not main_q.is_empty():
		var out: Dictionary = main_q.duplicate()
		out["repeatable"] = false
		return out
	if not _active_repeatable.is_empty() and str(_active_repeatable.get("id", "")) == active_id:
		return _active_repeatable.duplicate()
	return {}


func is_main_chain_complete() -> bool:
	return completed.size() >= QuestCatalog.MAIN_QUESTS.size()


func main_completed_count() -> int:
	return completed.size()


func total_completed_count() -> int:
	return completed.size() + repeat_count


func has_item(item_id: String) -> bool:
	return find_item_slot(item_id) != -1


func find_item_slot(item_id: String) -> int:
	if item_id == "" or GameState.inventory == null:
		return -1
	for i: int in range(Inventory.CAPACITY):
		var it: ItemInstance = GameState.inventory.get_item(i)
		if it != null and it.base_data != null and it.base_data.id == item_id:
			return i
	return -1


func has_active_item() -> bool:
	var q: Dictionary = get_active_quest()
	if q.is_empty():
		return false
	return has_item(str(q.get("item_id", "")))


func is_ready_to_turn_in() -> bool:
	return has_active() and has_active_item()


## Marca flotante sobre Juan: "?" listo para entregar, "!" encargo nuevo disponible, "" nada.
func juan_marker() -> String:
	if is_ready_to_turn_in():
		return "?"
	if not has_active() and not available_quests().is_empty():
		return "!"
	return ""


## Zonas desbloqueadas para encargos de la cadena principal: siempre tier 1,
## cualquier zona ya descubierta o cuyo jefe anterior ya cayó.
func _is_tier_unlocked(req_tier: int) -> bool:
	if req_tier <= 1:
		return true
	if GameState.progress_tier() >= req_tier:
		return true
	for z: Dictionary in ZoneRegistry.ZONES:
		var t: int = int(z.get("tier", 0))
		if t == req_tier - 1 and GameState.defeated_bosses.has(str(z["id"])):
			return true
	return false


## Encargos que Juan ofrece ahora mismo (en orden durante la cadena; repetibles de jefes vencidos al acabarla).
func available_quests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not is_main_chain_complete():
		for q: Dictionary in QuestCatalog.MAIN_QUESTS:
			var qid: String = str(q["id"])
			if completed.has(qid):
				continue
			if _is_tier_unlocked(int(q["req_tier"])):
				var copy: Dictionary = q.duplicate()
				copy["repeatable"] = false
				out.append(copy)
		if not out.is_empty() or not completed.has(QuestCatalog.REPEATS_FROM):
			# Quien traía un repetible a medias (partida de cuando la cadena era más corta) lo conserva
			if not _active_repeatable.is_empty():
				out.insert(0, _active_repeatable.duplicate())
			return out

	# Cadena terminada, o a la espera de la zona siguiente: repetibles entre los jefes ya vencidos.
	var eligible: Array[Dictionary] = []
	for tpl: Dictionary in QuestCatalog.REPEATABLE_TEMPLATES:
		if GameState.defeated_bosses.has(str(tpl["zone_id"])):
			eligible.append(tpl)
	if eligible.is_empty():
		return out

	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.run_seed, repeat_count, "juan_repeatables"])
	var pool: Array[Dictionary] = eligible.duplicate()
	var want: int = mini(REPEAT_OFFER_COUNT, pool.size())
	var active_tpl: String = str(_active_repeatable.get("tpl_id", ""))
	for i: int in range(want):
		var pick_idx: int = rng.randi_range(0, pool.size() - 1)
		var tpl: Dictionary = pool[pick_idx]
		pool.remove_at(pick_idx)
		var offer: Dictionary = _build_repeatable_offer(tpl, repeat_count)
		if active_tpl != "" and str(tpl["tpl_id"]) == active_tpl:
			offer = _active_repeatable.duplicate()
		out.append(offer)

	# Si el jugador ya aceptó un repetible cuyo jefe sigue vencido, garantizar que aparece en la lista.
	if not _active_repeatable.is_empty():
		var found: bool = false
		for o: Dictionary in out:
			if str(o["id"]) == active_id:
				found = true
				break
		if not found:
			out.insert(0, _active_repeatable.duplicate())
	return out


func _build_repeatable_offer(tpl: Dictionary, rep_idx: int) -> Dictionary:
	var qid: String = "%s_%d" % [str(tpl["tpl_id"]), rep_idx]
	# Uno de cada tres repetibles deja elegir objeto, y le toca a la terna entera: no hay una oferta
	# mejor que repetir siempre.
	var gives_choice: bool = rep_idx % REPEAT_CHOICE_EVERY == REPEAT_CHOICE_EVERY - 1
	return {
		"id": qid,
		"tpl_id": str(tpl["tpl_id"]),
		"title": str(tpl["title"]),
		"prompt": str(tpl["prompt"]),
		"item_id": str(tpl["item_id"]),
		"boss_type": str(tpl["boss_type"]),
		"zone_id": str(tpl["zone_id"]),
		"shards": int(tpl["shards"]),
		"xp_pct": float(tpl["xp_pct"]),
		"reward_choice": gives_choice,
		"skill_point": 0,
		"repeatable": true,
	}


## Acepta un encargo disponible (o cambia al nuevo si ya había otro activo).
func accept(quest_id: String) -> Dictionary:
	var avail: Array[Dictionary] = available_quests()
	var found: Dictionary = {}
	for q: Dictionary in avail:
		if str(q["id"]) == quest_id:
			found = q
			break
	if found.is_empty():
		return {"ok": false, "reason": "Ese encargo no está disponible ahora"}
	if active_id == quest_id:
		return {"ok": true, "switched": false, "quest": found}

	var switched: bool = active_id != ""
	active_id = quest_id
	if bool(found.get("repeatable", false)):
		_active_repeatable = found.duplicate()
	else:
		_active_repeatable = {}
	_clear_reward_cache()
	_emit_changed()
	return {"ok": true, "switched": switched, "quest": found}


func abandon() -> bool:
	if active_id == "":
		return false
	active_id = ""
	_active_repeatable = {}
	_clear_reward_cache()
	_emit_changed()
	return true


## Experiencia que entrega ese encargo: parte de lo que cuesta subir un nivel al de su zona.
func xp_reward_for(quest: Dictionary) -> int:
	var at: int = mini(QuestCatalog.reward_level(quest, GameState.level), GameState.level)
	return maxi(10, int(round(float(GameState._xp_threshold_for_level(at)) * clampf(float(quest.get("xp_pct", 0.10)), 0.0, 0.15))))


## Genera (y guarda en caché mientras dure el encargo) 3 objetos a elegir, del nivel y el
## tier de la zona del encargo.
func get_reward_choices(quest: Dictionary = {}) -> Array[ItemInstance]:
	var q: Dictionary = quest if not quest.is_empty() else get_active_quest()
	if q.is_empty() or not bool(q.get("reward_choice", false)):
		return []
	var item_level: int = QuestCatalog.reward_level(q, GameState.level)
	var key: String = "%s:%d:%d:%d" % [str(q["id"]), repeat_count, GameState.run_seed, item_level]
	if key == _choices_key and _reward_choices.size() == REWARD_CHOICES:
		return _reward_choices

	_choices_key = key
	_reward_choices.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([GameState.run_seed, str(q["id"]), repeat_count, item_level, "juan_reward"])
	var tree_pts: Dictionary = GameState.skill_tree.get_all_tree_points() if GameState.skill_tree != null else {}
	var rarity: int = QuestCatalog.reward_rarity(q)
	var affixes: int = QuestCatalog.RARE_AFFIXES if rarity == GameEnums.ItemRarity.RARE else QuestCatalog.MAGIC_AFFIXES
	var seen: Dictionary = {}
	for _i: int in range(REWARD_CHOICES):
		var item: ItemInstance = null
		for _try: int in range(8):
			item = LootGenerator.generate_item(item_level, rarity, rng, tree_pts, QuestCatalog.reward_tier(q), affixes)
			if item != null and item.base_data != null and not seen.has(item.base_data.id):
				break
		if item != null:
			if item.base_data != null:
				seen[item.base_data.id] = true
			_reward_choices.append(item)
	return _reward_choices


## Entrega atómica: comprueba todo antes de tocar inventario, esquirlas, XP o estado.
func turn_in(chosen_reward_idx: int = 0) -> Dictionary:
	var q: Dictionary = get_active_quest()
	if q.is_empty():
		return {"ok": false, "reason": "No tienes ningún encargo activo"}

	var item_id: String = str(q.get("item_id", ""))
	var item_slot: int = find_item_slot(item_id)
	if item_slot == -1:
		var data: ItemData = ItemDatabase.get_item_data(item_id)
		var iname: String = data.display_name if data != null else item_id
		return {"ok": false, "reason": "Todavía no llevas %s" % iname}

	var wants_choice: bool = bool(q.get("reward_choice", false))
	var chosen_item: ItemInstance = null
	if wants_choice:
		var choices: Array[ItemInstance] = get_reward_choices(q)
		if choices.is_empty():
			return {"ok": false, "reason": "No se pudo preparar el premio"}
		if chosen_reward_idx < 0 or chosen_reward_idx >= choices.size():
			return {"ok": false, "reason": "Elige uno de los tres objetos de premio"}
		chosen_item = choices[chosen_reward_idx]

	var removed: ItemInstance = GameState.inventory.remove_at(item_slot)
	if removed == null:
		return {"ok": false, "reason": "No se encontró el objeto en el inventario"}

	# El premio ocupa el hueco que deja el objeto entregado: nunca falta sitio.
	if chosen_item != null:
		GameState.inventory.set_item(item_slot, chosen_item)

	var reward_shards: int = int(q.get("shards", 0))
	var reward_xp: int = xp_reward_for(q)
	var reward_sp: int = 0
	var is_rep: bool = bool(q.get("repeatable", false))
	if not is_rep:
		reward_sp = int(q.get("skill_point", 0))

	GameState.add_shards(reward_shards)
	GameState.gain_xp(reward_xp)
	if reward_sp > 0 and GameState.skill_tree != null:
		GameState.skill_tree.unspent_skill_points += reward_sp
		if GameState.is_inside_tree():
			EventBus.skill_tree_changed.emit()

	if is_rep:
		repeat_count += 1
	else:
		completed[str(q["id"])] = true

	history.insert(0, {
		"id": str(q["id"]),
		"title": str(q["title"]),
		"item_id": item_id,
		"boss_type": str(q["boss_type"]),
		"zone_id": str(q["zone_id"]),
		"repeatable": is_rep,
	})
	if history.size() > MAX_HISTORY:
		history.resize(MAX_HISTORY)

	active_id = ""
	_active_repeatable = {}
	_clear_reward_cache()

	if GameState.is_inside_tree():
		EventBus.inventory_changed.emit()
		EventBus.quests_changed.emit()
		var msg: String = "Encargo cumplido: %s (+%d Esq.)" % [str(q["title"]), reward_shards]
		if reward_sp > 0:
			msg += " · +%d Hab." % reward_sp
		EventBus.toast_message.emit(msg, UiTheme.AETHER_GOLD)
		SoundManager.play_sfx("skill_unlock", 0.04, -6.0)

	return {
		"ok": true,
		"quest": q,
		"shards": reward_shards,
		"xp": reward_xp,
		"skill_point": reward_sp,
		"item": chosen_item,
	}


func _emit_changed() -> void:
	if GameState.is_inside_tree():
		EventBus.quests_changed.emit()
