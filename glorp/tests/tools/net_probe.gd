class_name NetProbe
extends Node
## Mando a distancia para las pruebas de sala: el anfitrión ordena acciones al otro proceso y lee
## el resultado. Vive en /root/NetProbe en los dos lados.

var _answers: Dictionary = {}
var _next: int = 1
var seen: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	EventBus.boss_spawned.connect(func(n: String, _s: String, _h: float, _m: float) -> void: seen["boss_spawned"] = n)
	EventBus.boss_defeated.connect(func(n: String) -> void: seen["boss_defeated"] = n)
	EventBus.enemy_killed_by_player.connect(func(_p: Vector2) -> void: seen["kills"] = int(seen.get("kills", 0)) + 1)


## Pide al invitado que ejecute uno de los métodos de abajo. null si no contesta en 6 s.
func ask(peer_id: int, method: String, args: Array = []) -> Variant:
	var id: int = _next
	_next += 1
	_order.rpc_id(peer_id, id, method, args)
	var until: int = Time.get_ticks_msec() + 6000
	while not _answers.has(id) and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	return _answers.get(id)


@rpc("any_peer", "call_remote", "reliable")
func _order(id: int, method: String, args: Array) -> void:
	_answer.rpc_id(1, id, await callv(method, args))


@rpc("any_peer", "call_remote", "reliable")
func _answer(id: int, value: Variant) -> void:
	_answers[id] = value


func world() -> WorldRoot:
	return get_tree().get_first_node_in_group("world_root") as WorldRoot


func status() -> Dictionary:
	var w: WorldRoot = world()
	var foes: Array = get_tree().get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	return {
		"state": Net.state, "zone": w.current_zone.id, "tiles": hash(w.current_zone.tiles), "ready": Net.world.loaded_epoch == Net.world.epoch,
		"foes": foes.size(), "pos": w.get_player().global_position, "hp": GameState.current_hp, "xp": GameState.xp + GameState.level * 100000,
		"down": w.get_player().is_down(), "members": Net.members().size(), "allies": Net.allies(), "seed": GameState.run_seed,
		"bosses": GameState.defeated_bosses.keys(), "seen": seen, "loot": get_tree().get_nodes_in_group("loot_drops").size(),
		"level": Net.world.zone_level(w.current_zone.id), "paused": get_tree().paused,
	}


## Estado de la expedición tal como lo ve este equipo.
func trip() -> Dictionary:
	var w: WorldRoot = world()
	var m: ZoneMemory = w.current_memory()
	if m == null: # entre dos mundos
		return {}
	return {
		"mine": GameState.expedition, "host": Net.world.world_expedition(), "pois": w.pois.net_state(), "boss_dead": m.boss_dead, "cleared": m.cleared, "guardian_dead": m.guardian_dead,
		"portal": w.expedition.portal, "chests": Net.world.opened_chests().size(), "gate": get_tree().get_nodes_in_group("town_portal").size(), "buffs": GameState.computed_stats.max_hp,
		"shards": GameState.shards, "own_chests": GameState.opened_chests.size(),
	}


func use_poi(index: int, choice: int) -> bool:
	world().pois.request(index, choice)
	return true


func give_shards(amount: int) -> bool:
	GameState.shards = amount
	return true


func use_chest(index: int) -> bool:
	(world().call("_chest_node", index) as WorldInteractable).activate(world().get_player())
	return true


## Pide un cofre al anfitrión sin abrirlo aquí, como haría un cliente trucado.
func ask_chest(index: int) -> bool:
	Net.world.share_chest(index)
	return true


func open_portal() -> bool:
	world().open_town_portal()
	return true


func cross_portal() -> bool:
	(get_tree().get_first_node_in_group("town_portal") as TownPortal).activate(world().get_player())
	return true


func put(at: Vector2) -> bool:
	world().get_player().global_position = at
	return true


func foe(id: int) -> Dictionary:
	var f: Node2D = Net.world._live(id)
	if f == null:
		return {}
	var layer: HazardLayer = f.get("_layer") as HazardLayer
	return {
		"pos": f.global_position, "hp": f.get("hp"), "max": f.get("max_hp"), "puppet": f.get("puppet"), "anim": f.get("_shown_anim"),
		"slow": (f.get("status") as StatusEffects).slow_time, "hazards": layer.warnings.size() + layer.zones.size() if layer != null else 0,
		"phase2": f.get("_second_look") == true, "state": f.get("_state"),
	}


func hit(id: int, amount: float) -> float:
	var f: Node2D = Net.world._live(id)
	return float(f.call("take_damage", amount, GameEnums.DamageType.PHYSICAL)) if f != null else -1.0


func slow(id: int) -> bool:
	(Net.world._live(id).get("status") as StatusEffects).apply_slow(0.5, 5.0)
	return true


func curse(id: int, what: String, power: float, time: float) -> bool:
	return (Net.world._live(id).get("status") as StatusEffects).apply_curse(what, power, time)


## Mensaje de maldición sin pasar por las reglas, como lo mandaría un tramposo.
func curse_raw(id: int, args: Array) -> bool:
	Net.world.send_status(Net.world._live(id), "curse", args)
	return true


## Maldiciones que se ven aquí en ese enemigo: {id: [fuerza, segundos]}.
func curses(id: int) -> Dictionary:
	var out: Dictionary = {}
	var foe_node: Node2D = Net.world._live(id)
	if foe_node != null:
		var all: Dictionary = (foe_node.get("status") as StatusEffects).curses
		for what: String in all:
			out[what] = [all[what]["power"], all[what]["time"]]
	return out


func push(id: int, impulse: Vector2) -> bool:
	Net.world._live(id).call("apply_knockback", impulse)
	return true


## Pega a menudo hasta tumbar al jugador, saltándose la invulnerabilidad entre golpes.
func fall() -> bool:
	var p: Player = world().get_player()
	for i: int in range(60):
		p.set("_invuln_timer", 0.0)
		p.receive_damage(99999.0, GameEnums.DamageType.PHYSICAL)
		if p.is_down():
			return true
	return false


func travel(zone_id: String) -> bool:
	EventBus.zone_transition_requested.emit(zone_id, "default")
	return true


func projectiles() -> int:
	return world().get_effects_layer().get_children().filter(func(n: Node) -> bool: return n is Projectile or n is BoneGear).size()


## Lo que se ve de los demás: entidades y disparos ajenos.
func sights() -> Dictionary:
	var types: Array = []
	for mine: Dictionary in Net.ghosts._ghosts.values():
		for g: Dictionary in mine.values():
			types.append(g["type"])
	return {"ghosts": types, "shots": world().get_effects_layer().get_children().filter(func(n: Node) -> bool: return n is Projectile and (n as Projectile).ghost).size(),
		"fx": get_tree().get_node_count_in_group("forge_fx")}


## Planta un tótem, dispara y echa humo como si lanzara habilidades.
func show_off() -> bool:
	var p: Player = world().get_player()
	var totem := WarTotem.new()
	totem.life = 3.0
	totem.position = p.global_position
	p.get_parent().add_child(totem)
	p.spawn_projectile(p.global_position + Vector2(0.0, -6.0), Vector2.UP, 40.0, 0.0, GameEnums.DamageType.PHYSICAL, "proj_arcane", 3.0, true, false, 0.0)
	VfxForge.play("smoke", p.global_position, {"life": 3.0, "follow": p})
	return true


## Aguanta la pelea sin caer: el jefe no debe acabar con la prueba.
func tough() -> bool:
	GameState.computed_stats.max_hp = 1.0e6
	GameState.current_hp = 1.0e6
	return true


func heal() -> bool:
	GameState.full_heal()
	return true


func leave() -> bool:
	(func() -> void: Net.leave_room()).call_deferred()
	return true


# --- Comercio ---------------------------------------------------------------------------

func trade_view() -> Dictionary:
	var p: TradeParty = Net.trade.party
	var hud: HUD = world().get("_hud") as HUD
	return {
		"state": p.state, "partner": p.partner, "mine": p.wire(), "my_shards": p.my_shards, "theirs": p.their_items, "their_shards": p.their_shards,
		"my_ok": p.my_ok, "their_ok": p.their_ok, "ready": p.can_accept(), "asker": Net.trade.asker, "id": Net.my_id(),
		"window": hud.trade_panel.visible, "notice": hud.trade_notice.visible, "shards": GameState.shards, "pending": GameState.trades.pending.size(), "bag": bag(),
	}


## Unidades de cada objeto en el inventario.
func bag() -> Dictionary:
	var out: Dictionary = {}
	for it: ItemInstance in GameState.inventory.slots:
		if it != null:
			var key: String = "%s/%d" % [it.base_data.id, it.rarity]
			out[key] = int(out.get(key, 0)) + it.quantity
	return out


## op: ask, answer, offer (casilla, cantidad), shards, accept, cancel.
func trade_do(op: String, value: Variant = null, qty: int = -1) -> String:
	match op:
		"ask":
			EventBus.trade_requested.emit(value)
		"answer":
			Net.trade.answer(value)
		"offer":
			return Net.trade.party.offer(GameState.inventory.get_item(value), qty)
		"shards":
			Net.trade.party.set_shards(value)
		"accept":
			Net.trade.party.set_accepted(true)
		"cancel":
			Net.trade.party.cancel()
		"interact":
			world().get_player().call("_try_interact")
	return ""


## Mensaje crudo al anfitrión, como haría un cliente trucado.
func trade_raw(kind: String, args: Array) -> bool:
	Net.trade._to_host(kind, args)
	return true


# --- Montaje ----------------------------------------------------------------------------

## Partida nueva con su mundo, sin tocar red local ni router.
static func boot(tree: SceneTree, run_seed: int, hero: String) -> NetProbe:
	Net.open_to_network = false
	GameState.start_new_run(run_seed)
	GameState.character_name = hero
	var wr: Node = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(wr)
	var probe := NetProbe.new()
	probe.name = "NetProbe"
	tree.root.add_child(probe)
	return probe


## Lanza otra copia del juego que entra en la sala. Devuelve su PID.
static func launch_guest(port: int, hero: String, protocol: int = Net.PROTOCOL) -> int:
	DirAccess.remove_absolute(guest_log(hero)) # el de otra pasada engañaría a la prueba
	return OS.create_process(OS.get_executable_path(), [
		"--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file", guest_log(hero),
		"--script", "res://tests/tools/net_guest.gd", "--", str(port), hero, str(protocol),
	])


static func guest_log(hero: String) -> String:
	return ProjectSettings.globalize_path("user://guest_%s.log" % hero)


## Errores de script que dejó escritos el invitado.
static func guest_errors(hero: String) -> String:
	var text: String = FileAccess.get_file_as_string(guest_log(hero))
	var bad: PackedStringArray = []
	for line: String in text.split("\n"):
		if line.contains("SCRIPT ERROR") or line.contains("ERROR:") and not line.contains("ObjectDB") and not line.contains("resources still in use"):
			bad.append(line)
	return "\n".join(bad.slice(0, 5)) if text != "" else "sin registro del invitado"


static func wait_until(tree: SceneTree, cond: Callable, seconds: float) -> bool:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		if bool(await cond.call()):
			return true
		await tree.process_frame
	return false


# --- Cavernas ---------------------------------------------------------------------------

## Cruza la boca que lleva a esa zona, como con la E.
func cross_mouth(to: String) -> bool:
	for n: Node in get_tree().get_nodes_in_group("cave_mouths"):
		if (n as CaveMouth).target_zone == to:
			(n as CaveMouth).activate(world().get_player())
			return true
	return false


func guardian() -> Dictionary:
	for n: Node in get_tree().get_nodes_in_group("enemies"):
		var e: Enemy = n as Enemy
		if e != null and e.is_guardian() and not e.is_queued_for_deletion():
			return {"puppet": e.puppet, "max": e.max_hp, "name": str(ZoneRegistry.guardian_of(world().current_zone.id).get("name", ""))}
	return {}


# --- Chat -------------------------------------------------------------------------------

## Lo que se lee en el chat de este equipo, con el bocadillo que lleve cada figura.
func chat_view() -> Dictionary:
	var heads: Dictionary = {}
	for r: RemotePlayer in Net.remotes():
		var b: ChatBubble = r.get_node_or_null("ChatBubble") as ChatBubble
		if b != null:
			heads[Net.member_name(r.peer_id)] = " ".join(b._lines)
	return {
		"lines": Net.chat.entries.map(func(e: Dictionary) -> String: return "%s|%s" % [e["name"], e["text"]]),
		"heads": heads, "rows": (world().get("_hud") as HUD).chat_box._shown_rows().size(),
	}


func chat_say(text: String) -> String:
	return Net.chat.say(text)


## Mensajes crudos al anfitrión, como haría un cliente trucado (sin freno ni limpieza).
func chat_raw(texts: Array) -> bool:
	for t: Variant in texts:
		Net.chat.rpc_id(1, "_say_up", t)
	return true


## Un invitado intenta hablar en nombre de otro.
func chat_forge(as_peer: int, text: String) -> bool:
	Net.chat.rpc_id(1, "_say_down", as_peer, text)
	return true

# --- Objetos que se rompen --------------------------------------------------------------

## Los rotos que ve este equipo y cuántos hay en total.
func crates() -> Dictionary:
	return {"broken": Array(Scenery.breakables.broken_list()), "total": Scenery.breakables.items.size(), "kinds": hash(Scenery.breakables.items.map(func(i: BreakableField.Item) -> Array: return [i.kind, i.at]))}


## Golpea uno de verdad, a su lado, hasta que cae.
func smash(index: int) -> bool:
	var it: BreakableField.Item = Scenery.breakables.items[index]
	put(it.at + Vector2(0.0, 12.0))
	await get_tree().create_timer(0.4).timeout
	for i: int in range(it.hits):
		Scenery.breakables.hit_area(it.at, 1.0)
		await get_tree().create_timer(0.2).timeout
	return true


## Peticiones crudas al anfitrión, como haría un cliente trucado.
func crates_raw(list: PackedInt32Array) -> bool:
	Net.world._ask_break.rpc_id(1, list)
	return true
