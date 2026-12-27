extends "res://tests/suites/skills_suite.gd"
## Lo que un compañero ve de tus habilidades y armas. Cada una se lanza de verdad, se graba lo que
## saldría a la red (serializado) y se reproduce como si viniera de otro: tiene que verse, sin
## tocar a los enemigos ni al jugador, y sin dejar restos.

const PEER: int = 2
const STEP: float = 1.0 / 60.0
## Grupos que cuentan para límites y pasivas: los ajenos no entran.
const COUNTED: Array[String] = ["skill_mines", "umbral_tentacles", "hornet_drones", "war_totems", "turrets", "tesla_fences", "void_avatars", "shadow_clones", "enemies"]

var _remote: RemotePlayer
## {step, fx: bool, kind, data}
var _tape: Array[Dictionary] = []
var _now: int = 0
var _recording: bool = false
var _seen_types: Dictionary = {}
var _seen_fx: Dictionary = {}
## Un mensaje bueno de cada clase, para estropearlo después.
var _samples: Dictionary = {}


func _sections() -> void:
	# Un ciclo de cargas con el autoload Net deja la escena vacía sin avisar.
	for scene: PackedScene in [WorldRoot.PLAYER_SCENE, WorldRoot.ENEMY_SCENE, WorldRoot.BOSS_SCENE, WorldRoot.TURRET_SCENE, WorldRoot.SHADOW_CLONE_SCENE, WorldRoot.LOOT_DROP_SCENE]:
		_ok(scene.can_instantiate(), "%s se carga entera" % scene.resource_path)
	NetFx.capture = func(kind: String, args: Array) -> void: _record(true, kind, args)
	Net.ghosts.capture = func(op: String, payload: Array) -> void: _record(false, op, payload)
	_remote = RemotePlayer.new()
	_remote.peer_id = PEER
	_world.add_actor(_remote)
	_remote.dress({"name": "Otro", "level": 3, "appearance": _gs.appearance, "items": [{}, {}]}, Color.CYAN)
	Net._remotes[PEER] = _remote
	await _scenes()
	await _test_junk()
	_ok(_seen_types.size() == SkillGhosts.TYPES.size(), "se han visto todas las entidades (faltan %s)" % [SkillGhosts.TYPES.keys().filter(func(t: String) -> bool: return not _seen_types.has(t))])
	for kind: String in ["burst", "beam", "weapon", "arcane", "forge", "shot"]:
		_ok(_seen_fx.has(kind), "se han visto efectos de tipo %s" % kind)
	NetFx.capture = Callable()
	Net.ghosts.capture = Callable()
	Net.ghosts.clear()
	Net.ghosts._own.clear()
	Net._remotes.erase(PEER)
	_remote.queue_free()


func _record(is_fx: bool, kind: String, data: Array) -> void:
	_tape.append({"step": _now, "fx": is_fx, "kind": kind, "data": var_to_bytes(data)})


func _scenes() -> void:
	for n: Variant in _db.get_active_nodes():
		# Al máximo, con su maestría; el rango 1 comparte dibujos y solo se comprueba que viaja.
		await _scene(n.id, {n.id: n.max_rank}, _cast.bind(n.id), 3.4)
	# Lo que solo nace de una pasiva o en una situación concreta
	await _scene("Satélites", {"mage_orbs": 3}, func() -> void: pass, 1.0)
	await _scene("Emboscada", {"ninja_ambush": 3}, func() -> void: NinjaSkills.ambush_cut(_player, 48.0, 5.0), 0.8)
	await _scene("almas", {"warlock_harvest": 3, "warlock_lance": 1}, func() -> void:
		var soul := ReapedSoul.new()
		soul.position = _base
		_player.get_parent().add_child(soul), 1.5)
	await _scene("bomba", {}, func() -> void:
		ConsumableEffects._throw_bomb({"radius": 40.0, "color": Color.ORANGE, "damage_type": PHYS, "damage": 5.0, "per_level": 1.0, "sfx": "explosion"}, "health_potion"), 1.0)
	var styles: Dictionary = {}
	for d: ItemData in ItemDatabase.get_equippable_pool():
		if d.category == GameEnums.ItemCategory.WEAPON and d.base_max_damage > 0.0 and not styles.has(d.attack_style):
			styles[d.attack_style] = d.id
	for style: int in styles:
		await _scene("arma %s" % styles[style], {}, func() -> void:
			_gs.equipment.slots[GameEnums.EquipSlot.MAIN_HAND] = LootGenerator.create_instance(styles[style], GameEnums.ItemRarity.COMMON, 1, 1)
			_player._cooldowns[0] = 0.0
			_player._try_cast_primary(), 1.2)
	await _scene("arma 2", {}, func() -> void:
		_gs.equipment.slots[GameEnums.EquipSlot.MAIN_HAND] = LootGenerator.create_instance("iron_blade_1h", GameEnums.ItemRarity.COMMON, 1, 1)
		_gs.equipment.slots[GameEnums.EquipSlot.OFF_HAND] = LootGenerator.create_instance("void_dagger_1h", GameEnums.ItemRarity.COMMON, 1, 1)
		_gs.recompute_stats(false)
		_player._try_attack(GameEnums.EquipSlot.OFF_HAND)
		_pose()
		await _steps(3)
		var shown: String = HeroMotion.names()[int(_player.net_pose()[RemotePlayer.ANIM])]
		_ok(shown.trim_suffix("_run").ends_with("_off"), "los demás ven qué mano ataca (%s)" % shown), 1.2)
	_gs.equipment.slots[GameEnums.EquipSlot.OFF_HAND] = null
	_gs.recompute_stats(false)
	_ok(styles.size() == 7, "los siete estilos de arma (%d)" % styles.size())


func _advance(seconds: float, tick: Callable = Callable()) -> void:
	for i: int in range(int(seconds * 60.0)):
		if tick.is_valid():
			tick.call()
		Net.ghosts.tick(STEP)
		await _steps(1)
		_now += 1


func _pose() -> void:
	var data: PackedFloat32Array = _player.net_pose()
	data[0] = _base.x
	data[1] = _base.y
	_remote.apply_pose(data)


func _scene(title: String, ranks: Dictionary, act: Callable, seconds: float) -> void:
	# Grabación
	await _reset(ranks)
	_dummy(Vector2(34.0, 0.0))
	_dummy(Vector2(60.0, 0.0))
	_dummy(Vector2(75.0, 25.0), 1.0)
	await _steps(1)
	_tape.clear()
	_now = 0
	act.call()
	await _advance(seconds)
	var tape: Array[Dictionary] = _tape.duplicate()
	var biggest: int = 0
	for m: Dictionary in tape:
		biggest = maxi(biggest, (m["data"] as PackedByteArray).size())
		_samples.get_or_add(m["kind"] + (str(bytes_to_var(m["data"])[1]) if m["kind"] == "add" else ""), m)
	_ok(not tape.is_empty(), "%s: se anuncia (%d mensajes)" % [title, tape.size()])
	_ok(biggest < 1300, "%s: cada mensaje cabe en un paquete (%d bytes)" % [title, biggest])
	_ok(tape.size() < seconds * 60.0 + 60.0, "%s: tráfico contenido (%d mensajes en %.1f s)" % [title, tape.size(), seconds])

	# Reproducción
	await _reset()
	_gs.equipment.slots[GameEnums.EquipSlot.MAIN_HAND] = null
	_gs.recompute_stats(false)
	Net.ghosts.clear()
	_player.global_position = _base + Vector2(0.0, 90.0)
	var foes: Array[Node2D] = [_dummy(Vector2(34.0, 0.0)), _dummy(Vector2(60.0, 0.0))]
	_pose()
	await _steps(2)
	_tape.clear()
	_now = 0
	var spots: Array = foes.map(func(e: Node2D) -> Vector2: return e.global_position)
	var before: Array = _state()
	var next: Array[int] = [0]
	var most: Array[int] = [0]
	var clean: Array[bool] = [true]
	await _advance(seconds + 0.1, func() -> void:
		_pose()
		while next[0] < tape.size() and int(tape[next[0]]["step"]) <= _now:
			var m: Dictionary = tape[next[0]]
			next[0] += 1
			var data: Array = bytes_to_var(m["data"])
			if m["fx"]:
				_seen_fx[m["kind"]] = true
				NetFx.play(_world, PEER, m["kind"], data)
			else:
				if m["kind"] == "add":
					_seen_types[data[1]] = true
				Net.ghosts.receive(PEER, m["kind"], data)
		most[0] = maxi(most[0], Net.ghosts.count(PEER))
		clean[0] = clean[0] and _state() == before)
	var adds: int = tape.filter(func(m: Dictionary) -> bool: return m["kind"] == "add").size()
	_ok((most[0] > 0) == (adds > 0), "%s: sus entidades se ven (%d)" % [title, most[0]])
	_ok(clean[0] and _lost(foes[0]) == 0.0 and _lost(foes[1]) == 0.0, "%s: no daña ni cambia nada aquí %s / %s" % [title, before, _state()])
	_ok(foes.map(func(e: Node2D) -> Vector2: return e.global_position) == spots and foes[0].status.time_scale() == 1.0, "%s: no mueve ni frena a los enemigos" % title)
	_ok(_tape.is_empty(), "%s: lo reproducido no se vuelve a emitir %s" % [title, _tape.map(func(m: Dictionary) -> String: return m["kind"]).slice(0, 5)])
	Net.ghosts.clear()
	await _steps(2)
	_ok(Net.ghosts.count(PEER) == 0 and _ghost_nodes() == 0, "%s: todo se limpia" % title)


func _state() -> Array:
	return [_gs.current_hp, _gs.current_mana, _gs.current_shield, _gs.xp, _player.global_position,
		_player._invuln_timer > 0.0, COUNTED.map(func(g: String) -> int: return _tree.get_node_count_in_group(g))]


func _ghost_nodes() -> int:
	var n: int = 0
	for parent: Node in [_player.get_parent(), _world.get_effects_layer()]:
		for c: Node in parent.get_children():
			if not c.is_queued_for_deletion() and c.get("ghost_of") != null and int(c.get("ghost_of")) != 0:
				n += 1
	return n


## Cada mensaje bueno, con cada pieza cambiada por basura: se descarta sin errores.
func _test_junk() -> void:
	await _reset()
	var foe: Node2D = _dummy(Vector2(34.0, 0.0))
	await _steps(2)
	_pose()
	var before: Array = _state()
	var junk: Array = [null, "x", "../../project.godot", NAN, INF, -1, 1 << 60, 1e30, Vector2(INF, NAN), Vector2(1e12, 0.0), Color(NAN, 0.0, 0.0), [], {}, [[]], range(500), {"follow": 99999, "refs": [1, "a", null], "colors": [1, 2, 3], "ramp": "nada", "tex": 7, 5: 5},
		PackedFloat32Array([NAN]), PackedVector2Array([Vector2(INF, 0.0), Vector2.ZERO])]
	var tried: int = 0
	for key: String in _samples:
		var m: Dictionary = _samples[key]
		for i: int in range((bytes_to_var(m["data"]) as Array).size() + 1):
			for bad: Variant in junk:
				var data: Array = bytes_to_var(m["data"])
				if i == data.size():
					data.append(bad)
				else:
					data[i] = bad
				_feed(m, data)
				if i < data.size() and bytes_to_var(m["data"])[mini(i, data.size() - 2)] is Array:
					var inner: Array = bytes_to_var(m["data"])
					for k: int in range((inner[mini(i, inner.size() - 1)] as Array).size()):
						var deep: Array = bytes_to_var(m["data"])
						(deep[mini(i, deep.size() - 1)] as Array)[k] = bad
						_feed(m, deep)
				tried += 1
	for i: int in range(300):
		Net.ghosts.receive(PEER, "add", [Net.world.loaded_epoch, "smoke", 5000 + i, 0.0, _base, false, [40.0, true], [3.0]])
	_ok(Net.ghosts.count(PEER) <= SkillGhosts.MAX_PER_PEER, "un compañero no puede llenar la zona (%d)" % Net.ghosts.count(PEER))
	await _advance(0.5)
	_ok(tried > 1000 and _lost(foe) == 0.0 and _state() == before, "la basura (%d mensajes) no hace nada" % tried)
	NetFx.play(_world, PEER, "many", [["burst", 5], 7, [1, []], ["nada", []], ["burst", [Vector2.ZERO, Color.RED, 5]]])
	Net.ghosts.clear()
	await _steps(2)
	_ok(_ghost_nodes() == 0, "tras la basura no queda nada")


func _feed(m: Dictionary, data: Array) -> void:
	if m["fx"]:
		NetFx.play(_world, PEER, m["kind"], data)
	else:
		Net.ghosts.receive(PEER, m["kind"], data)
