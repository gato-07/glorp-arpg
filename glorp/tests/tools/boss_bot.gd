extends RefCounted
## Dos bots contra los jefes reales, con equipo del nivel de su zona y sin pociones: uno se queda
## quieto pegando y otro esquiva lo que ve venir (con reflejos de persona) y pega cuando puede.
##   godot --headless --fixed-fps 60 --path . --script res://tests/tools/run_boss_bot.gd -- [zona...] [runs=2] [level=+1]

const REACTION: float = 0.28
const LIMIT: float = 150.0
const BOT_BUILDS: Array[String] = ["fuerza", "ninja", "oscuro"]
const REACH: Dictionary = {"fuerza": 30.0, "ninja": 30.0, "oscuro": 95.0}
const ACTIONS: Array[String] = ["move_left", "move_right", "move_up", "move_down"]

var _tree: SceneTree
var _gs: Node
var _world: Node
var _player: Node2D
var _boss: Node2D
var _dead: bool = false
var _seen: Dictionary = {}
var _hits: int = 0
var _worst: float = 0.0
var _last_hp: float = 0.0


func go(tree: SceneTree) -> void:
	_tree = tree
	var root: Window = tree.root
	_gs = root.get_node("GameState")
	root.get_node("SoundManager").set("muted", true)
	root.get_node("EventBus").connect("player_died", func() -> void: _dead = true)
	var runs: int = 2
	var over: int = 1
	var zones: Array[String] = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("runs="):
			runs = int(a.trim_prefix("runs="))
		elif a.begins_with("level="):
			over = int(a.trim_prefix("level="))
		else:
			zones.append(a)
	if zones.is_empty():
		for z: Dictionary in ZoneRegistry.route():
			if str(z["boss"]) != "":
				zones.append(str(z["id"]))
	var bench: GDScript = load("res://tests/tools/tree_bench.gd") as GDScript
	var sim: RefCounted = (load("res://tests/tools/balance_sim.gd") as GDScript).new(_gs)
	print("zona            build    nv  | quieto: muere en  golpes  peor | esquiva: resultado  tiempo  Vida  jefe  golpes")
	for zone: String in zones:
		for build: String in BOT_BUILDS:
			var level: int = int(ZoneRegistry.get_zone(zone)["min_level"]) + over
			var still: Array[float] = [0.0, 0.0, 0.0]
			var wins: int = 0
			var dodge: Array[float] = [0.0, 0.0, 0.0, 0.0]
			for r: int in range(runs):
				var a: Array = await _duel(sim, bench, zone, build, level, false, r)
				still[0] += float(a[1]) / runs
				still[1] += float(a[4]) / runs
				still[2] = maxf(still[2], float(a[5]))
				var b: Array = await _duel(sim, bench, zone, build, level, true, r)
				wins += 1 if b[0] else 0
				for k: int in range(4):
					dodge[k] += float(b[k + 1]) / runs
			print("%-15s %-8s %2d  | %14.1f s %6.1f %5.0f%% | %8d/%d %8.1f s %4.0f%% %4.0f%% %6.1f" % [zone, build, level, still[0], still[1], still[2] * 100.0, wins, runs, dodge[0], dodge[1] * 100.0, dodge[2] * 100.0, dodge[3]])


## [gana, segundos, vida final, vida del jefe, golpes recibidos, peor golpe]
func _duel(sim: RefCounted, bench: GDScript, zone: String, build: String, level: int, dodging: bool, salt: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 900 + salt
	seed(50 + salt)
	_gs.call("start_new_run", 4242 + salt)
	if _world != null:
		_tree.root.remove_child(_world)
		_world.queue_free()
	_gs.set("level", level)
	var hero: RefCounted = sim.call("hero_at", build, level, rng)
	(_gs.get("allocated_attrs") as StatBlock).add_inplace(hero.get("attrs") as StatBlock)
	var worn: Dictionary = (hero.get("eq") as Equipment).slots
	var mine: Equipment = _gs.get("equipment") as Equipment
	for slot: Variant in worn:
		mine.slots[slot] = worn[slot]
	var tree_id: String = str((hero.get("build") as Dictionary)["tree"])
	var ranks: Dictionary = bench.call("ranks_at", tree_id, level)
	var cast: Array = ((bench.get("BUILDS") as Dictionary)[tree_id]["cast"] as Array).filter(func(id: String) -> bool: return ranks.has(id))
	var state: SkillTreeState = _gs.get("skill_tree") as SkillTreeState
	state.ranks = ranks
	for i: int in range(6):
		state.equipped_active_slots[i] = cast[i] if i < cast.size() else ""
	_world = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	_tree.root.add_child(_world)
	await _tree.physics_frame
	_world.call("load_zone", zone, "default")
	_player = _world.call("get_player") as Node2D
	for n: Node in _tree.get_nodes_in_group("enemies"):
		if n.is_in_group("boss"):
			_boss = n as Node2D
		else:
			n.queue_free()
	_gs.call("recompute_stats", false)
	_gs.call("full_heal")
	_player.global_position = _boss.call("safe_spot", _boss.global_position + Vector2(0.0, 70.0))
	_boss.call("_activate")
	_dead = false
	_seen.clear()
	_hits = 0
	_worst = 0.0
	_last_hp = float(_gs.get("current_hp"))
	var spot: Vector2 = _player.global_position
	var time: float = 0.0
	var won: bool = false
	while time < LIMIT and not _dead:
		if not is_instance_valid(_boss) or _boss.is_queued_for_deletion() or float(_boss.get("hp")) <= 0.0:
			won = true
			break
		if float(_boss.get("_wake_timer")) <= 0.0:
			time += 1.0 / 60.0
		_fight(cast)
		if dodging:
			_dodge(float(REACH[build]))
		elif _player.get("_forced_time") <= 0.0:
			_player.global_position = spot
		await _tree.physics_frame
		Engine.time_scale = 1.0
		var hp: float = float(_gs.get("current_hp"))
		if hp < _last_hp - 0.5:
			_hits += 1
			_worst = maxf(_worst, (_last_hp - hp) / (_gs.get("computed_stats") as ComputedStats).max_hp)
		_last_hp = hp
	for a: String in ACTIONS:
		Input.action_release(a)
	var left: float = float(_boss.get("hp")) / float(_boss.get("max_hp")) if is_instance_valid(_boss) and not won else 0.0
	return [won, time, _last_hp / (_gs.get("computed_stats") as ComputedStats).max_hp, left, _hits, _worst]


func _fight(cast: Array) -> void:
	_player.set("aim_override", _boss.global_position + Vector2(0.0, -4.0))
	if _player.get("_forced_time") > 0.0 or _player.get("_dash_timer") > 0.0:
		return
	if float(_player.get("_windup")) < 0.0:
		for i: int in range(cast.size()):
			var node: SkillNodeDefinition = SkillTreeDatabase.get_node(cast[i])
			if float((_player.get("_cooldowns") as Array)[2 + i]) <= 0.0 and float(_gs.get("current_mana")) >= float(_player.call("_effective_mana_cost", node.mana_cost)) and _player.global_position.distance_to(_boss.global_position) <= maxf(node.range_px, 60.0):
				_player.call("_try_cast_active_slot", i)
	_player.call("_try_cast_primary")


## Peligro de estar en `at` dentro de `t` segundos. Solo cuenta lo que ya lleva un rato a la vista.
func _danger(at: Vector2, t: float) -> float:
	var sum: float = 0.0
	var layer: HazardLayer = _boss.get("_layer") as HazardLayer
	for h: Dictionary in layer.warnings:
		if float(h["elapsed"]) < REACTION:
			continue
		var left: float = float(h["duration"]) - float(h["elapsed"])
		if HazardLayer.contains(h, at) or HazardLayer.contains(h, at + (at - (h["pos"] as Vector2)).limit_length(5.0) * -1.0):
			sum += 3.0 if t + 0.05 >= left else 0.8
	for z: Dictionary in layer.zones:
		var soon: Dictionary = z.duplicate()
		soon["dir"] = float(z.get("dir", 0.0)) + float(z.get("spin", 0.0)) * t
		if HazardLayer.contains(soon, at):
			sum += 1.5
	for p: Node in _shots():
		var from: Vector2 = (p as Node2D).global_position
		var vel: Vector2 = p.get("vel") if p is BoneGear else (p.get("_dir") as Vector2) * float(p.get("_speed"))
		if (from + vel * t).distance_to(at) < 17.0:
			sum += 1.6
	return sum


func _shots() -> Array[Node]:
	var out: Array[Node] = []
	for n: Node in _world.call("get_effects_layer").get_children():
		if (n is Projectile and not (n as Projectile).is_from_player()) or n is BoneGear:
			var id: int = n.get_instance_id()
			_seen[id] = float(_seen.get(id, 0.0)) + 1.0 / 60.0
			if float(_seen[id]) >= REACTION * 0.6 and (n as Node2D).global_position.distance_to(_player.global_position) < 95.0:
				out.append(n)
	return out


func _dodge(reach: float) -> void:
	var here: Vector2 = _player.global_position
	var speed: float = float(_player.call("walk_speed"))
	var best: Vector2 = Vector2.ZERO
	var best_score: float = INF
	for i: int in range(-1, 8):
		var dir: Vector2 = Vector2.ZERO if i < 0 else Vector2.from_angle(TAU * float(i) / 8.0)
		var end: Vector2 = _player.call("last_walkable_between", here, here + dir * speed * 0.45)
		var stuck: bool = i >= 0 and end.distance_to(here) < speed * 0.2
		var score: float = 2.0 if stuck else 0.0
		for t: float in [0.1, 0.22, 0.34, 0.46, 0.6]:
			score += _danger(here + dir * minf(speed * t, end.distance_to(here)), t)
		score += absf(end.distance_to(_boss.global_position) - reach) * 0.006
		if score < best_score:
			best_score = score
			best = dir
	for a: String in ACTIONS:
		Input.action_release(a)
	if best.x < -0.3:
		Input.action_press("move_left")
	elif best.x > 0.3:
		Input.action_press("move_right")
	if best.y < -0.3:
		Input.action_press("move_up")
	elif best.y > 0.3:
		Input.action_press("move_down")
	if best_score > 6.0 and best != Vector2.ZERO and float((_player.get("_cooldowns") as Array)[1]) <= 0.0:
		_player.call("_try_cast_dash")
