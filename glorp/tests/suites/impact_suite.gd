extends RefCounted
## Peso, epicidad, contacto en STRIKE_AT, impactos, hit-stop, cámara direccional,
## números de daño, topes, limpieza y reglas de sala.


func run(tree: SceneTree, check: Callable) -> void:
	_test_strike_timing(check)
	_test_hit_sfx(tree, check)
	await _test_world_impacts(tree, check)


func _test_strike_timing(check: Callable) -> void:
	check.call(is_equal_approx(HeroMotion.STRIKE_AT, 0.35), "HeroMotion.STRIKE_AT es 0.35")
	for act: String in HeroMotion.names():
		if act.ends_with("_run") or (HeroMotion.ANIMS.has(act) and not HeroMotion.ACTIONS.has(act)):
			continue
		var list: Array[HeroPose] = HeroMotion.poses(act)
		var sf: int = HeroMotion.strike_frame(act)
		var total: float = HeroMotion.duration(act)
		var before: float = 0.0
		for i: int in range(maxi(0, sf)):
			before += list[i].time
		var ratio: float = before / maxf(0.001, total)
		check.call(sf >= 1 and absf(ratio - HeroMotion.STRIKE_AT) < 0.001, "%s: el contacto empieza exactamente en STRIKE_AT (%.3f, frame %d)" % [act, ratio, sf])
		check.call(HeroMotion.action_frame(act, HeroMotion.STRIKE_AT - 0.002) == sf - 1, "%s: justo antes de STRIKE_AT sigue en anticipación" % act)
		check.call(HeroMotion.action_frame(act, HeroMotion.STRIKE_AT) == sf, "%s: en STRIKE_AT entra en el frame de contacto" % act)
		check.call(list.size() > sf + 1, "%s: tiene acompañamiento y recuperación tras el contacto" % act)
		var run_poses: Array[HeroPose] = HeroMotion.poses(act + "_run")
		check.call(run_poses.size() == list.size() * HeroMotion.RUN_LEGS and run_poses[sf * HeroMotion.RUN_LEGS].strike, "%s_run: conserva el frame de contacto y tamaño" % act)

	# slam: salto corto (ambos pies levantados y torso alto) antes de la caída pesada
	var slam_poses: Array[HeroPose] = HeroMotion.poses("slam")
	var slam_sf: int = HeroMotion.strike_frame("slam")
	var has_jump: bool = false
	for i: int in range(slam_sf):
		if slam_poses[i].foot_back.y > 0 and slam_poses[i].foot_front.y > 0 and slam_poses[i].body < 0:
			has_jump = true
	check.call(has_jump and slam_poses[slam_sf].body > 0, "slam: salto corto en anticipación y caída pesada en el impacto")


func _test_hit_sfx(tree: SceneTree, check: Callable) -> void:
	var sm: Node = tree.root.get_node("SoundManager")
	for id: String in ["swing", "thrust", "hit", "crit", "slam", "heavy_slam", "player_hurt"]:
		var wav: AudioStreamWAV = sm.call("get_stream", id) as AudioStreamWAV
		check.call(wav != null and wav.data.size() > 1000, "SFX %s disponible" % id)
		if wav == null:
			continue
		var pcm: PackedByteArray = wav.data
		var peak: int = 0
		for i: int in range(0, pcm.size() - 1, 2):
			peak = maxi(peak, absi(pcm.decode_s16(i)))
		check.call(peak > 3500 and peak < 26000, "SFX %s con cuerpo y sin saturar (pico %d)" % [id, peak])


func _frames(tree: SceneTree, n: int) -> void:
	for i: int in range(n):
		await tree.process_frame


func _test_world_impacts(tree: SceneTree, check: Callable) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 777)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	tree.root.add_child(world)
	world.load_zone("overworld", "default")
	world.set("_sleep_timer", 1e9)
	for n: Node in tree.get_nodes_in_group("enemies"):
		n.queue_free()
	await _frames(tree, 3)

	var layer: Node2D = world.get_effects_layer()
	var dfx: DeathFx = world.get_node("DeathFx") as DeathFx
	var pl: Player = world.get_player()
	pl.set("_invuln_timer", 1e9)
	var base: Vector2 = pl.global_position

	await _light(tree, check, world, base)

	# 1. Topes de CombatFx y limpieza automática y al cambiar de zona
	for i: int in range(60):
		CombatFx.impact(layer, base + Vector2(float(i), 0.0), Vector2.RIGHT, 0.7, Color.ORANGE, i % 2 == 0)
	check.call(tree.get_node_count_in_group(CombatFx.GROUP_IMPACT) <= CombatFx.MAX_IMPACTS, "Tope de CombatFx.impact respetado (%d <= %d)" % [tree.get_node_count_in_group(CombatFx.GROUP_IMPACT), CombatFx.MAX_IMPACTS])
	for i: int in range(120):
		CombatFx.slash_arc(layer, base, Vector2.RIGHT, 38.0, Color.WHITE)
		CombatFx.beam(layer, base, base + Vector2(60.0, 0.0), Color.CYAN)
		CombatFx.beam(layer, base, base + Vector2(180.0, 0.0), Color.CYAN)
		CombatFx.burst(layer, base, Color.ORANGE, 50.0)
	check.call(tree.get_node_count_in_group(CombatFx.GROUP_FX) <= CombatFx.MAX_ACTIVE, "Tope global de CombatFx respetado (%d <= %d)" % [tree.get_node_count_in_group(CombatFx.GROUP_FX), CombatFx.MAX_ACTIVE])

	EventBus.zone_changed.emit("test", "test")
	await _frames(tree, 2)
	check.call(tree.get_node_count_in_group(CombatFx.GROUP_FX) == 0, "CombatFx se limpia al cambiar de zona")

	# Auto-limpieza tras acabar la vida del efecto
	CombatFx.impact(layer, base, Vector2.RIGHT, 0.8, Color.YELLOW, true)
	CombatFx.slash_arc(layer, base, Vector2.RIGHT, 38.0, Color.WHITE)
	check.call(tree.get_node_count_in_group(CombatFx.GROUP_FX) == 2, "Los efectos nacen en la capa")
	var deadline: int = Time.get_ticks_msec() + 1500
	while tree.get_node_count_in_group(CombatFx.GROUP_FX) > 0 and Time.get_ticks_msec() < deadline:
		await tree.process_frame
	check.call(tree.get_node_count_in_group(CombatFx.GROUP_FX) == 0, "CombatFx se borra solo al terminar")

	# 2. Reacción de enemigo a golpe directo vs daño en el tiempo
	var foe: Enemy = world.spawn_enemy("spore_crawler", base + Vector2(40.0, 0.0), 1, false)
	foe.max_hp = 500.0
	foe.hp = 500.0
	foe.set("_aggro_range", 0.0)
	await _frames(tree, 2)
	foe.take_dot_damage(10.0, GameEnums.DamageType.DARK_MAGIC, Color.PURPLE)
	check.call(tree.get_node_count_in_group(CombatFx.GROUP_IMPACT) == 0, "El daño en el tiempo no dispara CombatFx.impact")
	check.call(is_equal_approx(Engine.time_scale, 1.0), "El daño en el tiempo no toca Engine.time_scale")

	foe.take_damage(120.0, GameEnums.DamageType.PHYSICAL, false)
	check.call(tree.get_node_count_in_group(CombatFx.GROUP_IMPACT) == 1, "Un golpe directo a enemigo dispara CombatFx.impact")
	check.call(float(foe.get("_flash_timer")) > 0.0, "El enemigo destella en blanco al golpe")
	check.call((foe.get("_squash") as Vector2) != Vector2.ONE, "El enemigo se aplasta al golpe")
	check.call(float(foe.get("_hit_tilt")) > 0.0, "El enemigo se inclina hacia atrás según el empuje (+X -> +rot)")
	foe.queue_free()
	EventBus.zone_changed.emit("test", "test")
	await _frames(tree, 2)

	# 3. Jefe acusa el golpe sin perder su telegrafiado
	var boss: BossEntity = (load("res://src/entities/boss.tscn") as PackedScene).instantiate() as BossEntity
	boss.global_position = base + Vector2(60.0, 0.0)
	pl.get_parent().add_child(boss)
	boss.setup(3, "boss_colossus")
	boss._activate()
	boss.set("_wake_timer", 0.0)
	boss.set("_gesture", "leap")
	boss.set("_windup_timer", 0.5)
	boss.set("_windup_total", 0.5)
	dfx.clear()
	boss.take_damage(boss.max_hp * 0.06, GameEnums.DamageType.PHYSICAL, true)
	check.call(tree.get_node_count_in_group(CombatFx.GROUP_IMPACT) == 1, "Un golpe directo a jefe dispara CombatFx.impact")
	check.call(float(boss.get("_flash_timer")) > 0.0 and absf(float(boss.get("_hit_tilt"))) > 0.0, "El jefe acusa el golpe visualmente")
	check.call(float(boss.get("_windup_timer")) > 0.4 and str(boss.get("_gesture")) == "leap", "El jefe conserva su telegrafiado al recibir daño")
	check.call(Engine.time_scale < 1.0, "Golpe fuerte a jefe dispara micro-pausa en solitario")
	# Esperar a que time_scale vuelva solo a 1.0
	var wait_until: int = Time.get_ticks_msec() + 500
	while not is_equal_approx(Engine.time_scale, 1.0) and Time.get_ticks_msec() < wait_until:
		await tree.process_frame
	check.call(is_equal_approx(Engine.time_scale, 1.0), "Engine.time_scale vuelve a 1.0 automáticamente tras la micro-pausa")

	# 4. Descanso entre micro-pausas: no se encadenan de continuo
	dfx.clear()
	var first_ok: bool = dfx.request_hit_stop(45, 0.06)
	var second_ok: bool = dfx.request_hit_stop(45, 0.06)
	check.call(first_ok and not second_ok, "La micro-pausa respeta su descanso y no se encadena")
	dfx.clear()
	check.call(is_equal_approx(Engine.time_scale, 1.0), "DeathFx.clear() restaura Engine.time_scale a 1.0")

	# 5. En sala (Net.is_online()): jamás pausa global; solo congela el sprite golpeado
	var prev_state: int = Net.state
	Net.state = Net.State.HOST
	dfx.clear()
	var online_stop: bool = dfx.request_hit_stop(50, 0.05, true)
	check.call(not online_stop and is_equal_approx(Engine.time_scale, 1.0), "En sala DeathFx jamás modifica Engine.time_scale")

	var foe_net: Enemy = world.spawn_enemy("spore_crawler", base + Vector2(36.0, 0.0), 1, true)
	foe_net.max_hp = 500.0
	foe_net.hp = 500.0
	foe_net.take_damage(240.0, GameEnums.DamageType.PHYSICAL, true)
	check.call(is_equal_approx(Engine.time_scale, 1.0), "Crítico fuerte en sala deja Engine.time_scale en 1.0")
	check.call(float(foe_net.get("_hit_freeze")) > 0.0, "En sala el crítico congela solo el sprite del enemigo golpeado")

	boss.set("_hit_freeze", 0.0)
	boss.take_damage(boss.max_hp * 0.06, GameEnums.DamageType.PHYSICAL, true)
	check.call(is_equal_approx(Engine.time_scale, 1.0) and float(boss.get("_hit_freeze")) > 0.0, "En sala un golpe a jefe congela solo su sprite y nunca el juego")
	Net.state = prev_state
	foe_net.queue_free()
	boss.queue_free()

	# 6. Sacudida direccional con caída rápida y sin marear con 30 enemigos
	for i: int in range(30):
		world.add_shake(3.8, Vector2.RIGHT)
	check.call(float(world.get("_shake_strength")) <= 7.5, "30 golpes a la vez no acumulan sacudida descontrolada")
	var cam: Camera2D = world.get_node("MainCamera") as Camera2D
	world._update_camera(0.016)
	check.call(cam.offset.x > 0.0, "La sacudida direccional empuja inicialmente en la dirección del golpe")
	for i: int in range(28):
		world._update_camera(0.016)
	check.call(float(world.get("_shake_strength")) < 0.1 and cam.offset == Vector2.ZERO, "La sacudida cae rápido a cero")

	# 7. Números de daño: jerarquía y tope
	EventBus.zone_changed.emit("test", "test")
	await _frames(tree, 2)
	world.spawn_floating_text(base, "5", Color.WHITE, false)
	world.spawn_floating_text(base, "180!", Color.YELLOW, true)
	var fts: Array[Node] = tree.get_nodes_in_group(FloatingText.GROUP)
	var small_ft: FloatingText = fts[0] as FloatingText
	var crit_ft: FloatingText = fts[1] as FloatingText
	check.call(crit_ft.scale.x > small_ft.scale.x and float(crit_ft.get("_gravity")) > float(small_ft.get("_gravity")), "Críticos salen más grandes y con física de rebote")
	for i: int in range(60):
		world.spawn_floating_text(base + Vector2(float(i), 0.0), "4", Color.WHITE, false)
	await _frames(tree, 2)
	check.call(tree.get_node_count_in_group(FloatingText.GROUP) <= FloatingText.MAX_ACTIVE, "FloatingText respeta el tope máximo (%d <= %d)" % [tree.get_node_count_in_group(FloatingText.GROUP), FloatingText.MAX_ACTIVE])
	EventBus.zone_changed.emit("test", "test")
	await _frames(tree, 2)
	check.call(tree.get_node_count_in_group(FloatingText.GROUP) == 0, "FloatingText se limpia al cambiar de zona")

	# Salida limpia: time_scale siempre en 1.0
	dfx.request_hit_stop(60, 0.05, true)
	tree.root.remove_child(world)
	world.queue_free()
	await tree.process_frame
	check.call(is_equal_approx(Engine.time_scale, 1.0), "Al salir del árbol Engine.time_scale siempre vuelve a 1.0")
	gs.call("start_new_run", 777)


# Capa de luz y partículas: topes, luces que se van con su dueño y ajuste guardado.
func _light(tree: SceneTree, check: Callable, world: WorldRoot, base: Vector2) -> void:
	var light: LightField = world.get_node("LightField") as LightField
	var bits: FxParticles = world.get_node("FxParticles") as FxParticles
	var before: int = LightField.quality()
	LightField.set_quality(LightField.HIGH, false)
	await _frames(tree, 2)
	check.call(light.visible and light.light_count() >= 1, "La luz se enciende y ve al héroe (%d)" % light.light_count())
	for i: int in range(200):
		LightField.flash(world, base + Vector2(float(i % 20), 0.0), 60.0, Color.ORANGE, 0.2)
		FxParticles.burst("spark", base, 12, FxParticles.HOT)
	await _frames(tree, 1)
	check.call(light.light_count() <= LightField.MAX_LIGHTS and (light.get("_flashes") as Array).size() <= LightField.MAX_FLASHES, "Tope de luces (%d)" % light.light_count())
	check.call(bits.alive() > 20 and bits.alive() <= FxParticles.MAX_ALIVE, "Tope de partículas (%d)" % bits.alive())
	LightField.flash(null, base, 60.0, Color.WHITE, 1.0)
	var lamp := Node2D.new()
	world.add_child(lamp)
	var glows: int = (light.get("_glows") as Array).size()
	LightField.glow(lamp, 40.0, Color.CYAN)
	check.call((light.get("_glows") as Array).size() == glows + 1, "Una luz se puede pegar a un nodo")
	lamp.free()
	await _frames(tree, 2)
	check.call((light.get("_glows") as Array).size() <= glows, "y se va con él")
	LightField.set_quality(LightField.OFF, false)
	check.call(not light.visible, "Apagados: al aire libre no se dibuja nada")
	world.load_zone("overworld_cave", "default")
	check.call(light.visible and light.is_dark(), "Apagados: una caverna sigue a oscuras")
	world.load_zone("overworld", "default")
	world.set("_sleep_timer", 1e9)
	for n: Node in tree.get_nodes_in_group("enemies"):
		n.queue_free()
	world.get_player().global_position = base
	LightField.set_quality(before, false)
	var deadline: int = Time.get_ticks_msec() + 4000
	while bits.alive() > FxParticles.MAX_AMBIENT and Time.get_ticks_msec() < deadline:
		await tree.process_frame
