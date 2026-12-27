class_name ItemVerdict
extends RefCounted
## ¿Le sirve esta pieza a ESTE personaje? Compara su ficha real (nivel, atributos, árbol y equipo)
## con la que tendría al ponérsela. No cuenta bonos: mide daño y aguante. Las mejoras pasajeras
## (comida, pociones) no entran, para que el veredicto no baile.

enum Kind { NONE, WORN, BETTER, SAME, WORSE, USELESS }

const WORDS: Dictionary = {
	Kind.NONE: "", Kind.WORN: "Puesto", Kind.BETTER: "Mejora", Kind.SAME: "Parecido",
	Kind.WORSE: "Peor", Kind.USELESS: "No te sirve",
}
const COLORS: Dictionary = {
	Kind.NONE: Color("#989FB0"), Kind.WORN: Color("#74C7FF"), Kind.BETTER: Color("#7CE88C"), Kind.SAME: Color("#FFD94A"),
	Kind.WORSE: Color("#FF9A5C"), Kind.USELESS: Color("#FF6B73"),
}
const GAIN := Color("#7CE88C")
const LOSS := Color("#FF7A85")

## De qué vive el daño de las habilidades de cada árbol (media de sus fórmulas en entities/skills).
const TREE_DAMAGE: Dictionary = {
	"cleric": {"white_magic": 1.2}, "mage": {"intelligence": 2.3, "white_magic": 0.6},
	"warlock": {"dark_magic": 1.35, "intelligence": 0.2}, "engineer": {"bizarre_tech": 1.15},
	"ninja": {"physical": 0.8, "dexterity": 1.4}, "orc": {"physical": 1.1, "strength": 1.5},
}
const SKILL_BASE: float = 13.0
## Lo que se reparte entre daño y aguante según la pieza.
const WEAPON_SHARE: float = 0.80
const ARMOR_SHARE: float = 0.30
const MIXED_SHARE: float = 0.50
const MOVE_WEIGHT: float = 0.35
const MANA_WEIGHT: float = 0.06
## «Parecido»: la diferencia no llega a esta parte de lo que aporta la pieza.
const CLOSE: float = 0.08
const CLOSE_MIN: float = 0.003
const WEAPON_CLOSE: float = 0.03
## Un atributo o escuela le sirve si rinde al menos esta parte de lo que rinde el que más.
const USEFUL: float = 0.70
const SCHOOLS: Array[String] = [
	"strength", "dexterity", "intelligence", "white_magic", "dark_magic", "bizarre_tech",
	"flat_physical_damage", "flat_white_damage", "flat_dark_damage", "flat_tech_damage", "tech_proc_bonus",
]
## Atributo del que depende cada bono de daño.
const PARENT: Dictionary = {
	"flat_physical_damage": "strength", "flat_white_damage": "white_magic", "flat_dark_damage": "dark_magic",
	"flat_tech_damage": "bizarre_tech", "tech_proc_bonus": "bizarre_tech",
}
const ATTACK_HANDS: Array[int] = [GameEnums.EquipSlot.MAIN_HAND, GameEnums.EquipSlot.OFF_HAND]
const _CACHE_MAX: int = 400

var kind: int = Kind.NONE
var reason: String = ""
## Ranura donde iría y piezas que saldrían.
var slot: int = -1
var rivals: Array[ItemInstance] = []
## Mejora en la otra mano, no en la que se equipa sola: hay que arrastrarla.
var other_hand: bool = false
## Número principal: "daño/s", "armadura" o "aguante". `relative` = es lo que suma, no un total.
var unit: String = ""
var value: float = 0.0
var delta: float = 0.0
var relative: bool = false

static var _cache: Dictionary = {}
static var _stamp: int = 0
static var _passive: StatBlock = null
static var _useful: Dictionary = {}
## Medidas del equipo actual, con o sin las piezas que saldrían: son las mismas para toda la bolsa.
static var _known: Dictionary = {}


func word() -> String:
	return str(WORDS[kind])


func color() -> Color:
	return COLORS[kind] as Color


## Veredicto de la pieza, recordado hasta que cambien equipo, nivel, atributos o árbol. Quien pida
## muchos seguidos llama antes a sync() y pasa `synced`.
static func of(item: ItemInstance, synced: bool = false) -> ItemVerdict:
	if item == null or not item.is_equippable() or GameState.equipment == null:
		return ItemVerdict.new()
	if not synced:
		sync()
	var key: int = hash([item.uid, item.base_data.id, item.item_level, item.affixes])
	var known: ItemVerdict = _cache.get(key) as ItemVerdict
	if known == null:
		if _cache.size() >= _CACHE_MAX:
			_cache.clear()
		known = _judge(item)
		_cache[key] = known
	return known


## Olvida lo calculado si el personaje ya no es el mismo.
static func sync() -> void:
	var now: Array = [GameState.level, GameState.allocated_attrs.to_dict(), GameState.skill_tree.ranks, GameState.skill_tree.equipped_active_slots]
	for s: int in GameState.equipment.slots:
		var it: ItemInstance = GameState.equipment.get_item(s)
		now.append([it.uid, it.item_level, it.affixes] if it != null else s)
	var stamp: int = hash(now)
	if stamp != _stamp or _passive == null:
		_stamp = stamp
		_cache = {}
		_useful = {}
		_known = {}
		_passive = GameState.skill_tree.get_total_passive_bonuses()


## Piezas que saldrían al equipar esta en `at` (por defecto, donde iría sola).
static func rivals_of(item: ItemInstance, at: int = -1) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var eq: Equipment = GameState.equipment
	if item == null or not item.is_equippable() or eq == null or eq.slots.values().has(item):
		return out
	var place: int = at if at >= 0 else eq.get_default_slot_for(item)
	var slots: Array[int] = [place]
	if item.base_data.handedness == GameEnums.WeaponHandedness.TWO_HAND:
		slots.append(GameEnums.EquipSlot.OFF_HAND)
	elif place == GameEnums.EquipSlot.OFF_HAND and eq.is_offhand_blocked_by_two_hand():
		slots = [GameEnums.EquipSlot.MAIN_HAND]
	for s: int in slots:
		var worn: ItemInstance = eq.get_item(s)
		if worn != null:
			out.append(worn)
	return out


## "Arma 1 (clic izq.)" o "Arma 2 (clic der.)"; para el resto, el nombre de la ranura.
static func place_name(at: int, item: ItemInstance = null) -> String:
	if item == null or ItemScaling.is_attack_weapon(item.base_data):
		if at == GameEnums.EquipSlot.MAIN_HAND:
			return "Arma 1 (clic izq.)"
		if at == GameEnums.EquipSlot.OFF_HAND and item != null:
			return "Arma 2 (clic der.)"
	return GameEnums.slot_name(at)


# --- Ficha -------------------------------------------------------------------------

## Ficha del personaje con ese equipo. Con `hand`, atacando con esa mano.
static func sheet(eq: Equipment, hand: int = -1) -> ComputedStats:
	if _passive == null:
		sync()
	return StatCalculator.compute(GameState.level, GameState.allocated_attrs, _passive, eq.get_total_stat_bonuses(),
		eq.get_weapon_summary() if hand < 0 else eq.get_hand_summary(hand))


## Daño por segundo del arma, con críticos.
static func dps(s: ComputedStats) -> float:
	return (s.min_damage + s.max_damage) * 0.5 * s.attack_speed * _crit(s)


## Daño por segundo del arma que hay en esa mano; 0 si no ataca.
static func hand_dps(eq: Equipment, hand: int) -> float:
	return dps(sheet(eq, hand)) if armed(eq, hand) else 0.0


static func armed(eq: Equipment, hand: int) -> bool:
	var it: ItemInstance = eq.get_item(hand)
	return it != null and ItemScaling.is_attack_weapon(it.base_data)


static func _crit(s: ComputedStats) -> float:
	return 1.0 + s.crit_chance * (s.crit_multiplier - 1.0)


## La mano que más pega: con ella se mide lo que no es un arma.
static func _best_hand(eq: Equipment) -> int:
	if not armed(eq, ATTACK_HANDS[1]):
		return ATTACK_HANDS[0] if armed(eq, ATTACK_HANDS[0]) else -1
	if not armed(eq, ATTACK_HANDS[0]):
		return ATTACK_HANDS[1]
	return ATTACK_HANDS[0] if hand_dps(eq, ATTACK_HANDS[0]) >= hand_dps(eq, ATTACK_HANDS[1]) else ATTACK_HANDS[1]


# Daño por segundo de las habilidades equipadas.
static func _skill_dps(s: ComputedStats) -> float:
	var total: float = 0.0
	for id: String in GameState.skill_tree.equipped_active_slots:
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(id) if id != "" else null
		if node == null or not TREE_DAMAGE.has(node.tree_id):
			continue
		var hit: float = SKILL_BASE
		for key: String in TREE_DAMAGE[node.tree_id]:
			hit += float(TREE_DAMAGE[node.tree_id][key]) * _source(s, key)
		hit *= node.damage_multiplier * (1.0 + 0.25 * float(GameState.skill_tree.get_rank(id) - 1))
		total += hit / (maxf(0.5, node.cooldown) * (1.0 - s.cooldown_reduction))
	return total * _crit(s)


static func _source(s: ComputedStats, key: String) -> float:
	match key:
		"physical":
			return s.physical_damage
		"white_magic":
			return s.white_damage
		"dark_magic":
			return s.dark_damage
		"bizarre_tech":
			return s.tech_damage
	return float(s.attributes.get_attr(key))


static func _offense(s: ComputedStats, weapon_dps: float) -> float:
	var arcs: float = s.tech_proc_chance * (s.tech_damage * 0.9 + 5.0) * StatCalculator.ATTACK_WEIGHT * s.attack_speed
	return maxf(1.0, weapon_dps + (arcs if weapon_dps > 0.0 else 0.0) + _skill_dps(s))


## Cuánto daño aguanta antes de caer: vida entre lo que le entra de cada golpe.
static func toughness(s: ComputedStats) -> float:
	var stopped: float = s.res_physical * 0.4 + (s.res_white + s.res_dark + s.res_tech) * 0.2
	return (s.max_hp + s.hp_regen * 0.5) * (1.0 + 2.0 * s.life_leech) / (1.0 - stopped)


static func _has_actives() -> bool:
	for id: String in GameState.skill_tree.equipped_active_slots:
		if id != "":
			return true
	return false


# Logaritmos de daño, aguante, movimiento y maná: así un 10 % más vale igual a cualquier nivel.
# Detrás, el daño por segundo y el aguante tal cual.
static func _measure(eq: Equipment, hand: int) -> Array[float]:
	var s: ComputedStats = sheet(eq, hand if hand >= 0 and armed(eq, hand) else -1)
	var hit: float = dps(s)
	var hold: float = toughness(s)
	var mana: float = (log(s.max_mana) + log(s.mana_regen)) * MANA_WEIGHT if _has_actives() else 0.0
	return [log(_offense(s, hit)), log(hold), log(s.move_speed) * MOVE_WEIGHT, mana, hit, hold]


static func _measure_now(hand: int) -> Array[float]:
	if not _known.has(hand):
		_known[hand] = _measure(GameState.equipment, hand)
	return _known[hand]


# El equipo sin esas piezas.
static func _measure_bare(out: Array[ItemInstance], weapon: bool) -> Array[float]:
	var key: Array = [weapon]
	for it: ItemInstance in out:
		key.append(it.uid)
	if not _known.has(key):
		var bare: Equipment = _swap(null, -1, out)
		_known[key] = _measure(bare, -1 if weapon else _best_hand(bare))
	return _known[key]


static func _score(m: Array[float], share: float) -> float:
	return m[0] * share + m[1] * (1.0 - share) + m[2] + m[3]


static func _share(d: ItemData) -> float:
	if ItemScaling.is_attack_weapon(d):
		return WEAPON_SHARE
	return ARMOR_SHARE if d.base_armor > 0.0 or d.category == GameEnums.ItemCategory.ARMOR else MIXED_SHARE


static func _swap(item: ItemInstance, at: int, out: Array[ItemInstance]) -> Equipment:
	var eq := Equipment.new()
	eq.slots = GameState.equipment.slots.duplicate()
	for s: int in eq.slots:
		if eq.slots[s] != null and out.has(eq.slots[s]):
			eq.slots[s] = null
	if item != null:
		eq.slots[at] = item
	return eq


# --- Veredicto ---------------------------------------------------------------------

static func _judge(item: ItemInstance) -> ItemVerdict:
	var eq: Equipment = GameState.equipment
	for s: int in eq.slots:
		if eq.get_item(s) == item:
			return _judge_worn(item, s)
	var v: ItemVerdict = _judge_at(item, eq.get_default_slot_for(item))
	# Con dos armas puestas, puede ganar a la otra aunque no a la que quitaría.
	if v.kind != Kind.BETTER and item.base_data.handedness == GameEnums.WeaponHandedness.ONE_HAND and armed(eq, ATTACK_HANDS[0]) and armed(eq, ATTACK_HANDS[1]):
		var alt: ItemVerdict = _judge_at(item, ATTACK_HANDS[1] if v.slot == ATTACK_HANDS[0] else ATTACK_HANDS[0])
		if alt.kind == Kind.BETTER:
			alt.other_hand = true
			v = alt
	if item.level_block(GameState.level) != "":
		v.reason = "Nivel %d (tienes %d)%s" % [item.required_level(), GameState.level, "; luego mejora" if v.kind == Kind.BETTER else ""]
		v.kind = Kind.USELESS
	return v


static func _judge_worn(item: ItemInstance, at: int) -> ItemVerdict:
	var v := ItemVerdict.new()
	v.kind = Kind.WORN
	v.slot = at
	var hand: int = at if ItemScaling.is_attack_weapon(item.base_data) else _best_hand(GameState.equipment)
	v._set_number(item, _measure_now(hand), [], _measure_bare([item], false))
	v.delta = 0.0
	return v


static func _judge_at(item: ItemInstance, at: int) -> ItemVerdict:
	var v := ItemVerdict.new()
	v.slot = at
	v.rivals = rivals_of(item, at)
	var then: Equipment = _swap(item, at, v.rivals)
	var weapon: bool = ItemScaling.is_attack_weapon(item.base_data)
	var share: float = _share(item.base_data)
	var had: int = at if weapon else _best_hand(GameState.equipment)
	# Un arma a dos manos sustituye a las dos: se mide contra ambas alternando.
	if weapon and v.rivals.size() == 2:
		had = -1
	elif weapon and not armed(GameState.equipment, at): # si ocupa el sitio de una a dos manos, contra ella
		had = GameEnums.EquipSlot.MAIN_HAND if GameState.equipment.is_offhand_blocked_by_two_hand() else -1
		if had < 0 and not v.rivals.is_empty():
			had = _best_hand(GameState.equipment)
	var a: Array[float] = _measure_now(had)
	var b: Array[float] = _measure(then, at if weapon else _best_hand(then))
	var zero: Array[float] = _measure_bare(v.rivals, weapon)
	v._set_number(item, b, a, zero)
	if weapon and v.rivals.is_empty():
		v.kind = Kind.BETTER
		v.delta = v.value
		v.reason = "No llevas arma ahí"
		return v
	var gain: float = _score(b, share) - _score(a, share)
	var weight: float = maxf(absf(_score(b, share) - _score(zero, share)), absf(_score(a, share) - _score(zero, share)))
	var close: float = maxf(CLOSE_MIN, weight * CLOSE)
	if v.rivals.is_empty():
		v.kind = Kind.BETTER if gain > 0.0005 else (Kind.USELESS if gain > -0.0005 else Kind.WORSE)
		v.reason = "Ranura vacía" if v.kind == Kind.BETTER else ("No te aporta nada" if v.kind == Kind.USELESS else "Quita más de lo que da")
		return v
	v.kind = Kind.SAME if absf(gain) <= close else (Kind.BETTER if gain > 0.0 else Kind.WORSE)
	v.reason = _explain(a, b, share, v.kind)
	# En un arma manda el número que se enseña: si baja no es «Mejora», aunque suban las habilidades.
	if weapon and (gain > 0.0) != (v.delta > 0.0) and absf(v.delta) > a[4] * WEAPON_CLOSE and v.kind != Kind.SAME:
		v.kind = Kind.SAME
		v.reason = "Pega menos, pero mejora lo demás" if gain > 0.0 else "Pega más, pero pierdes lo demás"
	if v.kind == Kind.WORSE:
		var idle: PackedStringArray = _idle_names(item)
		if not idle.is_empty():
			v.kind = Kind.USELESS
			v.reason = "No usas %s" % " ni ".join(idle)
	return v


func _set_number(item: ItemInstance, now: Array[float], before: Array[float], none: Array[float]) -> void:
	if ItemScaling.is_attack_weapon(item.base_data):
		unit = "daño/s"
		value = now[4]
		delta = now[4] - (before[4] if not before.is_empty() else 0.0)
	elif item.armor() > 0.0:
		unit = "armadura"
		value = item.armor() + item.get_total_bonuses().flat_armor
		delta = value
		for r: ItemInstance in rivals:
			delta -= r.armor() + r.get_total_bonuses().flat_armor
	else:
		var hits: bool = absf(now[0] - none[0]) >= absf(now[1] - none[1])
		var i: int = 4 if hits else 5
		relative = true
		unit = "daño/s" if hits else "aguante"
		value = now[i] - none[i]
		delta = now[i] - (before[i] if not before.is_empty() else none[i])


# Qué gana y qué pierde, en pocas palabras. Lo que decide el veredicto va delante y nunca falta.
static func _explain(a: Array[float], b: Array[float], share: float, verdict: int) -> String:
	var up: PackedStringArray = []
	var down: PackedStringArray = []
	var weights: Array[float] = [share, 1.0 - share, 1.0, 1.0]
	var names: Array[String] = ["daño", "aguante", "velocidad", "maná"]
	# El arma pega más pero las habilidades pierden (o al revés): que no parezca un error.
	if (b[0] - a[0]) * (b[4] - a[4]) < 0.0 and absf(b[4] - a[4]) >= 1.0:
		names[0] = "daño de habilidades"
	var most: int = 0
	var most_worth: float = 0.0
	for i: int in range(names.size()):
		var change: float = (b[i] - a[i]) * weights[i]
		var toward: float = change if verdict == Kind.BETTER else -change
		if toward > most_worth:
			most = i
			most_worth = toward
	for i: int in range(names.size()):
		var change: float = (b[i] - a[i]) * weights[i]
		if absf(change) >= 0.005 or (i == most and verdict != Kind.SAME and change != 0.0):
			(up if change > 0.0 else down).append(names[i])
	if verdict == Kind.SAME and (up.is_empty() or down.is_empty()):
		return "Casi igual"
	var more: String = "más %s" % " y ".join(up.slice(0, 2)) if not up.is_empty() else ""
	var less: String = "menos %s" % " y ".join(down.slice(0, 2)) if not down.is_empty() else ""
	var parts: Array = [less, more] if verdict == Kind.WORSE else [more, less]
	var text: String = ", ".join(PackedStringArray(parts.filter(func(p: String) -> bool: return p != "")))
	return text.left(1).to_upper() + text.substr(1)


# --- Bonos -------------------------------------------------------------------------

## ¿Le aporta ese bono a este personaje? Vida, armadura, crítico y demás sirven a cualquiera; los
## atributos y las escuelas, según lo que rinden con su arma, su árbol y sus puntos.
static func useful(key: String) -> bool:
	if _useful.is_empty():
		_learn_useful()
	return bool(_useful.get(key, true))


static func _learn_useful() -> void:
	var hand: int = _best_hand(GameState.equipment)
	var base: Array[float] = _measure(GameState.equipment, hand)
	var gain: Dictionary = {}
	var best: float = 0.0
	var probe := ItemInstance.new()
	probe.base_data = ItemData.new()
	var extra := AffixData.new()
	probe.affixes.append(extra)
	var eq: Equipment = _swap(null, -1, [])
	eq.slots[-1] = probe
	for key: String in SCHOOLS:
		extra.bonuses = StatBlock.new()
		var points: float = 5.0 * ItemScaling.growth(GameState.level)
		if ItemScaling.FLAT.has(key):
			extra.bonuses.set(key, points / float(ItemScaling.FLAT[key]))
		else:
			extra.bonuses.set(key, 5.0 / float(ItemScaling.PCT[key][0]) * ItemScaling.pct_growth(GameState.level))
		gain[key] = _measure(eq, hand)[0] - base[0]
		best = maxf(best, float(gain[key]))
	var spent: int = 0
	for key: String in GameState.PRIMARY_ATTR_KEYS:
		spent += GameState.allocated_attrs.get_attr(key)
	for key: String in SCHOOLS:
		var root: String = str(PARENT.get(key, key))
		var chosen: bool = spent > 0 and float(GameState.allocated_attrs.get_attr(root)) >= float(spent) * 0.25
		_useful[key] = chosen or _feeds_skills(root) or float(gain[key]) >= best * USEFUL
	var casts: bool = _has_actives()
	_useful["flat_mana"] = casts
	_useful["cooldown_reduction_bonus"] = casts


static func _feeds_skills(attr: String) -> bool:
	for id: String in GameState.skill_tree.equipped_active_slots:
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(id) if id != "" else null
		if node != null and float((TREE_DAMAGE.get(node.tree_id, {}) as Dictionary).get("physical" if attr == "strength" else attr, 0.0)) >= 0.5:
			return true
	return false


# Escuelas y atributos que no usa, si son la mayor parte de lo que da la pieza.
static func _idle_names(item: ItemInstance) -> PackedStringArray:
	var b: StatBlock = item.get_total_bonuses()
	var total: float = item.armor() * ItemScaling.ARMOR_WORTH
	if ItemScaling.is_attack_weapon(item.base_data):
		total += ItemScaling.ONE_HAND_BLOW * ItemScaling.growth(item.item_level)
	var idle: Dictionary = {}
	var wasted: float = 0.0
	for key: String in ItemScaling.FLAT.keys() + ItemScaling.PCT.keys():
		var one := StatBlock.new()
		one.set(key, b.get(key))
		var points: float = maxf(0.0, ItemScaling.worth_at(one, item.item_level))
		total += points
		if points > 0.0 and not useful(key):
			wasted += points
			var root: String = str(PARENT.get(key, key))
			idle[root] = float(idle.get(root, 0.0)) + points
	if total <= 0.0 or wasted / total < 0.6:
		return []
	var names: Array = idle.keys()
	names.sort_custom(func(x: String, y: String) -> bool: return float(idle[x]) > float(idle[y]))
	var out: PackedStringArray = []
	for key: String in names.slice(0, 2):
		out.append(str(NAMES[key][0]))
	return out


## clave -> [nombre llano, factor, sufijo]
const NAMES: Dictionary = {
	"strength": ["Fuerza", 1.0, ""], "dexterity": ["Destreza", 1.0, ""], "vitality": ["Vitalidad", 1.0, ""],
	"intelligence": ["Inteligencia", 1.0, ""], "white_magic": ["Magia Blanca", 1.0, ""],
	"dark_magic": ["Magia Oscura", 1.0, ""], "bizarre_tech": ["Tech Bizarra", 1.0, ""],
	"flat_hp": ["de vida", 1.0, ""], "flat_mana": ["de maná", 1.0, ""], "flat_armor": ["de armadura", 1.0, ""],
	"flat_physical_damage": ["de daño físico", 1.0, ""], "flat_white_damage": ["de daño blanco", 1.0, ""],
	"flat_dark_damage": ["de daño oscuro", 1.0, ""], "flat_tech_damage": ["de daño tech", 1.0, ""],
	"crit_chance_bonus": ["de crítico", 100.0, " %"], "attack_speed_bonus": ["vel. de ataque", 100.0 / 1.38, " %"],
	"move_speed_bonus": ["al moverte", 100.0 / StatCalculator.BASE_MOVE, " %"],
	"life_leech_bonus": ["de robo de vida", 100.0, " %"], "tech_proc_bonus": ["de arco Tesla", 100.0, " %"],
	"cooldown_reduction_bonus": ["de recarga", 100.0, " %"],
	"res_physical": ["contra daño físico", 100.0, " %"], "res_white": ["contra magia blanca", 100.0, " %"],
	"res_dark": ["contra magia oscura", 100.0, " %"], "res_tech": ["contra tech", 100.0, " %"],
}


## Bonos de la pieza, de más a menos importante para este personaje: {text, useful, bad}.
static func bonus_rows(item: ItemInstance) -> Array[Dictionary]:
	sync()
	var b: StatBlock = item.get_total_bonuses()
	var rows: Array[Dictionary] = []
	for key: String in NAMES:
		var amount: float = float(b.get(key))
		if amount == 0.0 or key == "flat_armor" and item.armor() > 0.0: # ya va en el número grande
			continue
		var one := StatBlock.new()
		one.set(key, b.get(key))
		var row: Array = NAMES[key]
		var shown: float = snappedf(absf(amount) * float(row[1]), 1.0 if absf(amount) * float(row[1]) >= 10.0 or str(row[2]) == "" else 0.1)
		rows.append({
			"text": "%s%s%s %s" % ["+" if amount > 0.0 else "-", String.num(shown, 1).trim_suffix(".0").replace(".", ","), row[2], row[0]],
			"useful": useful(key), "bad": amount < 0.0, "points": absf(ItemScaling.worth_at(one, item.item_level)),
		})
	rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if x["bad"] != y["bad"]:
			return x["bad"]
		if x["useful"] != y["useful"]:
			return x["useful"]
		return float(x["points"]) > float(y["points"]))
	return rows


# --- Marca de casilla --------------------------------------------------------------

static var _arrow: ImageTexture = null


## Flechita verde para la esquina de una casilla; la enciende quien pinta la casilla.
static func make_mark(cell: Control) -> TextureRect:
	if _arrow == null:
		var img := Image.create_empty(7, 7, false, Image.FORMAT_RGBA8)
		for y: int in range(7):
			for x: int in range(7):
				var dx: int = absi(x - 3)
				var ink: bool = (y >= 1 and y <= 3 and dx <= y - 1) or (y >= 4 and y <= 5 and dx <= 0)
				var edge: bool = (y <= 4 and dx <= y) or (y >= 4 and dx <= 1)
				if ink or edge:
					img.set_pixel(x, y, GAIN if ink else Color(0.02, 0.05, 0.04, 0.95))
		_arrow = ImageTexture.create_from_image(img)
	var mark := TextureRect.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mark.texture = _arrow
	mark.visible = false
	cell.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	mark.position += Vector2(2.0, -2.0)
	return mark
