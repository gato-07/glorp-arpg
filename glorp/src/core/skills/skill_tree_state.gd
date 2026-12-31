class_name SkillTreeState
extends RefCounted

## Barra principal y total con la barra extra (SkillKeys.extra_enabled). Los huecos extra se guardan siempre,
## pero con la barra apagada no cuentan: ni se lanzan, ni se consultan, ni reciben habilidades nuevas.
const MAIN_SLOT_COUNT: int = 6
const ACTIVE_SLOT_COUNT: int = 12

var ranks: Dictionary = {}
var unspent_skill_points: int = 2
var equipped_active_slots: Array[String] = ["", "", "", "", "", "", "", "", "", "", "", ""]


func get_rank(node_id: String) -> int:
	if ranks.has(node_id):
		return int(ranks[node_id])
	return 0


## true con la habilidad al rango máximo: activa su mejora de maestría.
func is_mastered(node_id: String) -> bool:
	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(node_id)
	return node != null and get_rank(node_id) >= node.max_rank


func get_tree_points(tree_id: String) -> int:
	var tree: SkillTreeDefinition = SkillTreeDatabase.get_tree(tree_id)
	if tree == null:
		return 0
	var total: int = 0
	for node in tree.nodes:
		if node != null:
			total += get_rank(node.id)
	return total


func get_all_tree_points() -> Dictionary:
	var result: Dictionary = {}
	for tree in SkillTreeDatabase.get_all_trees():
		if tree == null:
			continue
		result[tree.id] = get_tree_points(tree.id)
	return result


func get_total_points_spent() -> int:
	var total: int = 0
	for key in ranks.keys():
		total += int(ranks[key])
	return total


## Devuelve todos los puntos invertidos y vacía rangos y ranuras activas.
func reset_all() -> int:
	var refunded: int = get_total_points_spent()
	ranks.clear()
	unspent_skill_points += refunded
	for i: int in range(ACTIVE_SLOT_COUNT):
		equipped_active_slots[i] = ""
	return refunded


func can_invest(node_id: String) -> Dictionary:
	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(node_id)
	if node == null:
		return {"ok": false, "reason": "Habilidad inexistente"}
	if unspent_skill_points <= 0:
		return {"ok": false, "reason": "Sin puntos de habilidad disponibles"}
	var cur_rank: int = get_rank(node_id)
	if cur_rank >= node.max_rank:
		return {"ok": false, "reason": "Rango máximo alcanzado"}
	var tree_pts: int = get_tree_points(node.tree_id)
	if tree_pts < node.required_tree_points:
		return {"ok": false, "reason": "Requiere %d pts en este árbol" % node.required_tree_points}
	for req_id: String in node.required_nodes:
		if get_rank(req_id) <= 0:
			var req_node: SkillNodeDefinition = SkillTreeDatabase.get_node(req_id)
			var req_name: String = req_node.display_name if req_node != null else req_id
			return {"ok": false, "reason": "Requiere %s" % req_name}
	return {"ok": true, "reason": ""}


func invest_point(node_id: String) -> Dictionary:
	var check: Dictionary = can_invest(node_id)
	if not bool(check.get("ok", false)):
		return {"ok": false, "reason": str(check.get("reason", "")), "auto_bound_slot": -1}

	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(node_id)
	var prev_rank: int = get_rank(node_id)
	ranks[node_id] = prev_rank + 1
	unspent_skill_points -= 1

	var bound_slot: int = -1
	if node.is_active and prev_rank == 0 and get_equipped_slot_for(node_id) == -1:
		for i: int in range(SkillKeys.slot_count()):
			if equipped_active_slots[i] == "":
				equipped_active_slots[i] = node_id
				bound_slot = i
				break

	return {"ok": true, "reason": "", "auto_bound_slot": bound_slot}


func equip_active_skill(node_id: String, slot_idx: int) -> bool:
	if slot_idx < 0 or slot_idx >= SkillKeys.slot_count():
		return false
	if node_id == "":
		equipped_active_slots[slot_idx] = ""
		return true
	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(node_id)
	if node == null or not node.is_active:
		return false
	if get_rank(node_id) <= 0:
		return false
	for i: int in range(ACTIVE_SLOT_COUNT): # también los de la barra apagada: nunca queda repetida
		if i != slot_idx and equipped_active_slots[i] == node_id:
			equipped_active_slots[i] = equipped_active_slots[slot_idx]
	equipped_active_slots[slot_idx] = node_id
	return true


## Coloca los huecos de una partida guardada, con la barra extra encendida o no. Lo que no vale se queda vacío.
func restore_slots(saved: Array) -> void:
	for i: int in range(mini(saved.size(), ACTIVE_SLOT_COUNT)):
		var id: String = str(saved[i])
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(id) if id != "" else null
		if node != null and node.is_active and get_rank(id) > 0 and not equipped_active_slots.has(id):
			equipped_active_slots[i] = id


## Habilidades de los huecos que se pueden usar ahora.
func usable_slots() -> Array[String]:
	return equipped_active_slots.slice(0, SkillKeys.slot_count())


func get_equipped_skill_id(slot_idx: int) -> String:
	if slot_idx < 0 or slot_idx >= SkillKeys.slot_count():
		return ""
	return equipped_active_slots[slot_idx]


func get_equipped_slot_for(node_id: String) -> int:
	if node_id == "":
		return -1
	for i: int in range(SkillKeys.slot_count()):
		if equipped_active_slots[i] == node_id:
			return i
	return -1


func get_total_passive_bonuses() -> StatBlock:
	var total := StatBlock.new()
	for key in ranks.keys():
		var node_id: String = str(key)
		var r: int = int(ranks[key])
		if r <= 0:
			continue
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(node_id)
		if node == null or node.passive_bonuses_per_rank == null:
			continue
		for _i: int in range(r):
			total.add_inplace(node.passive_bonuses_per_rank)
	return total


func get_tag_rank(tag: String) -> int:
	if tag == "":
		return 0
	var total: int = 0
	for key in ranks.keys():
		var node_id: String = str(key)
		var r: int = int(ranks[key])
		if r <= 0:
			continue
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(node_id)
		if node != null and node.special_tag == tag:
			total += r
	return total
