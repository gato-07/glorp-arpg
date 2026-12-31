extends "res://tests/suites/skills_suite.gd"
## SkillTreeUltimate: segundas culminantes, bufos activos y movimiento de cámara.

const CAPSTONES: Array[String] = ["cleric_bell", "mage_prism", "warlock_maw", "eng_express", "ninja_onecut", "orc_boulder"]
const BUFFS: Array[String] = ["cleric_choir", "mage_twin", "eng_battery", "ninja_step"]


## Solo las pruebas de cámara la dejan correr: su cámara lenta va con el reloj real y, con el equipo
## cargado, descuadraría los tiempos de las demás.
var _film: bool = true


func _cast(id: String) -> bool:
	var done: bool = super(id)
	if not _film:
		(_world.get("_director") as CameraDirector).reset()
	return done


func _sections() -> void:
	_test_nodes()
	await _test_camera()
	await _test_camera_per_skill()
	await _test_camera_room()
	_film = false
	await _test_bell()
	await _test_bell_support()
	await _test_bell_ally()
	await _test_prism()
	await _test_maw()
	await _test_express()
	await _test_ride()
	await _test_onecut()
	await _test_boulder()
	await _test_battery()
	await _test_twin()
	await _test_choir()
	await _test_step()
	await _test_clean()


func _one(group: String) -> Node:
	for n: Node in _tree.get_nodes_in_group(group):
		if not n.is_queued_for_deletion():
			return n
	return null


func _find(script: Script) -> Node2D:
	var stack: Array[Node] = [_world]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n.get_script() == script and not n.is_queued_for_deletion():
			return n as Node2D
		stack.append_array(n.get_children())
	return null


func _test_nodes() -> void:
	for id: String in CAPSTONES + BUFFS:
		var n: SkillNodeDefinition = SkillTreeDatabase.get_node(id)
		_ok(n.description.length() <= 150, "%s: descripción breve (%d)" % [id, n.description.length()])
		_ok(n.max_rank == 3 and n.mastery_text != "", "%s: tres rangos y maestría" % id)
		if id in CAPSTONES:
			var old: Array = SkillTreeDatabase.get_tree(n.tree_id).nodes.filter(func(o: SkillNodeDefinition) -> bool: return o.tier == 4 and o.col == 1)
			_ok(n.tier == 4 and n.required_tree_points >= 10 and n.cooldown > float(old[0].cooldown), "%s: compite con la otra culminante, no la sustituye gratis" % id)
			_ok(SkillCaster.has_handler(id), "%s: tiene efecto" % id)


# --- Cámara ---------------------------------------------------------------------

func _test_camera() -> void:
	await _reset()
	var cam: Camera2D = _world.get("_camera")
	var dir: CameraDirector = _world.get("_director")
	CameraDirector.set_enabled(true)
	await _steps(30)
	var at: Vector2 = _player.global_position + Vector2(120.0, 0.0)
	_world.play_camera([{"zoom": 1.5, "at": at, "lead": 1.0, "time": 0.2, "hold": 0.2}] as Array[Dictionary])
	var hidden: bool = false
	var frames: int = 0
	while dir.is_active() and frames < 300:
		await _steps(1)
		frames += 1
		var room: Vector2 = _player.get_viewport_rect().size * 0.5 / cam.zoom.x
		var off: Vector2 = (_player.global_position - cam.global_position).abs()
		hidden = hidden or off.x > room.x * 0.85 or off.y > room.y * 0.85
	_ok(frames > 30 and frames < 120, "la cámara termina sola (%d pasos)" % frames)
	_ok(cam.zoom == Vector2.ONE and dir.shift == Vector2.ZERO, "vuelve a la vista normal")
	# A 60 imágenes por segundo, sin el reloj acelerado de las pruebas
	var solo := CameraDirector.new()
	var was: Vector2 = Vector2.ZERO
	var jump: float = 0.0
	solo.play([{"zoom": 1.5, "at": Vector2(120.0, 0.0), "lead": 0.6, "time": 0.35, "hold": 0.2}] as Array[Dictionary], false)
	while solo.is_active():
		solo.tick(1.0 / 60.0, Vector2.ZERO, Vector2(320.0, 180.0), 2.0, false)
		jump = maxf(jump, solo.shift.distance_to(was))
		was = solo.shift
	_ok(jump < 6.0 and was == Vector2.ZERO, "se mueve sin saltos (%.1f px por imagen)" % jump)
	_ok(not hidden, "el jugador nunca sale de plano")
	for why: String in ["zona", "muerte", "panel"]:
		_world.load_zone("hub", "default")
		await _reset()
		_world.play_camera([{"zoom": 1.5, "at": _base + Vector2(90.0, 0.0), "lead": 1.0, "time": 0.1, "hold": 2.5}] as Array[Dictionary])
		await _secs(0.3)
		_ok(dir.is_active(), "%s: la cámara está en marcha" % why)
		if why == "zona":
			_world.load_zone("hub", "default")
		elif why == "muerte":
			_player._invuln_timer = 0.0
			_player.receive_damage(99999.0, PHYS)
		else:
			_world.get("_hud").call("toggle_skill_tree")
		await _secs(0.4)
		_ok(not dir.is_active() and cam.zoom == Vector2.ONE, "%s: la cámara se suelta" % why)
		if why == "panel":
			_world.get("_hud").call("toggle_skill_tree")
		await _secs(1.2)
	await _reset()
	CameraDirector.set_enabled(false)
	_world.play_camera([{"zoom": 1.5, "at": _base + Vector2(90.0, 0.0), "lead": 1.0, "time": 0.1, "hold": 0.3}] as Array[Dictionary])
	await _secs(0.3)
	_ok(cam.zoom == Vector2.ONE and dir.shift == Vector2.ZERO, "con la opción apagada no se mueve")
	CameraDirector._enabled = -1
	_ok(not CameraDirector.is_enabled(), "la opción se guarda")
	var settings: SettingsPanel = SettingsPanel.new()
	_world.add_child(settings)
	settings.refresh()
	_ok(settings.camera_button.text == "No", "Ajustes enseña la opción apagada")
	settings.camera_button.pressed.emit()
	_ok(settings.camera_button.text == "Sí" and CameraDirector.is_enabled(), "Ajustes la enciende")
	settings.queue_free()
	CameraDirector.set_enabled(true)
	for t: float in [1.0, 2.0, 3.0, 4.0, 6.0]:
		var z: float = CameraDirector.crisp(1.25, t)
		_ok(absf(z * t - roundf(z * t)) < 0.001 and z >= 1.0 and z <= CameraDirector.MAX_ZOOM, "a escala %d el acercamiento cae en píxeles enteros (%.2f)" % [int(t), z])


func _test_camera_per_skill() -> void:
	var dir: CameraDirector = _world.get("_director")
	for id: String in CAPSTONES:
		await _reset({id: 1})
		_dummy(Vector2(60.0, 0.0))
		dir.reset()
		_ok(_cast(id) and dir.is_active(), "%s mueve la cámara" % id)
		_ok(str(_player._action_anim_name) in HeroMotion.ACTIONS or await _has_pose(), "%s tiene gesto propio" % id)
		var held: bool = float(_player._forced_time) > 0.0
		await _secs(3.6)
		_ok(not held, "%s no quita el control" % id)
		_ok(not dir.is_active(), "%s devuelve la cámara" % id)


## En una sala el plano es solo de quien lanza y el tiempo no se frena para nadie.
func _test_camera_room() -> void:
	var dir: CameraDirector = _world.get("_director")
	await _reset({"cleric_bell": 1})
	dir.reset()
	var pace: float = Engine.time_scale # la suite corre acelerada
	var before: int = Net.state
	Net.state = Net.State.HOST
	var steps: Array[Dictionary] = [{"t": 0.2, "zoom": 1.5, "slow": [200, 0.3]}]
	_world.call("play_camera", steps)
	_world.call("_direct_camera", 0.02, 0.1)
	_ok(Engine.time_scale == pace, "en sala la cámara no frena el tiempo")
	_ok(dir.is_active(), "en sala el movimiento sigue para quien lanza")
	Net.state = before
	dir.reset()
	_world.call("play_camera", steps)
	_world.call("_direct_camera", 0.02, 0.1)
	_ok(Engine.time_scale < 1.0, "en solitario sí hay cámara lenta")
	_world.get("_death_fx").call("_restore_time")
	Engine.time_scale = pace
	dir.reset()


func _has_pose() -> bool:
	await _steps(1)
	return str(_player._action_anim_name) in HeroMotion.ACTIONS


# --- Culminantes ----------------------------------------------------------------

func _test_bell() -> void:
	for r: int in [2, 3]:
		await _reset({"cleric_bell": r})
		var near: Node2D = _dummy(Vector2(60.0, 0.0))
		var far: Node2D = _dummy(Vector2(150.0, 0.0))
		_cast("cleric_bell")
		await _secs(0.4)
		_ok(_lost(near) == 0.0, "la campana aún cae")
		await _secs(0.25)
		var crush: float = _lost(near)
		_ok(crush > 0.0 and _lost(far) == 0.0, "aplasta al caer y la onda tarda en llegar")
		await _secs(0.65)
		_ok(_lost(far) > 0.0, "la onda llega al de lejos")
		for i: int in range(26):
			far.global_position = _base + Vector2(150.0, 0.0)
			await _secs(0.1)
		# La caída aún no lleva el bono del primer tañido; los tañidos, sí
		var tolls: float = _lost(far) / (crush * DawnBell.TOLL_SHARE * (1.15 if r == 3 else 1.12))
		_ok(absf(tolls - (4.8 if r == 3 else 3.0)) < 0.1, "tañidos a rango %d: %.2f" % [r, tolls])


## Cura con tope, bono de daño blanco que se renueva sin sumarse y nada de eso lejos de la campana.
func _test_bell_support() -> void:
	for r: int in [1, 3]:
		await _reset({"cleric_bell": r})
		_dummy(Vector2(60.0, 0.0))
		var life: float = _gs.computed_stats.max_hp
		_gs.current_hp = life * 0.5
		_cast("cleric_bell")
		await _secs(0.6)
		_ok(_gs.current_hp == life * 0.5 and _gs.buffs.value_of(DawnBell.BUFF_ID) == 0.0, "la caída no cura")
		await _secs(2.2)
		var got: float = _gs.current_hp / life - 0.5
		_ok(absf(got - (0.10 if r == 3 else 0.045)) < 0.002, "rango %d: los tañidos curan %.3f de la Vida" % [r, got])
		var boon: float = 0.15 if r == 3 else 0.10
		_ok(is_equal_approx(_gs.buffs.value_of(DawnBell.BUFF_ID), boon), "rango %d: el bono no se acumula" % r)
		_ok(_gs.buffs.get_active().size() == 1 and SkillIconArt.has_icon(str(_gs.buffs.get_active()[0]["icon_id"])), "el bono sale entre las mejoras del HUD")
		var e: Node2D = _dummy(Vector2(0.0, 60.0))
		var white: float = e.take_damage(100.0, GameEnums.DamageType.WHITE_MAGIC, false, PlayerPassives.SRC_INDIRECT)
		var other: float = e.take_damage(100.0, PHYS, false, PlayerPassives.SRC_INDIRECT)
		_ok(is_equal_approx(white, other * (1.0 + boon)), "solo sube el daño blanco (%.1f, %.1f)" % [white, other])
		if r == 3:
			_gs._cleanup_after_skill_respec()
		else:
			await _secs(6.2)
		_ok(_gs.buffs.value_of(DawnBell.BUFF_ID) == 0.0, "el bono se va")
	await _reset({"cleric_bell": 1})
	_gs.current_hp = 10.0
	_cast("cleric_bell")
	for i: int in range(26):
		_player.global_position = _base + Vector2(-140.0, 0.0)
		await _secs(0.1)
	_ok(_gs.current_hp == 10.0 and _gs.buffs.get_active().is_empty(), "lejos de la campana no da nada")


## La campana de otro cura y potencia a este jugador, con límite y sin repetir tañidos ya pasados.
func _test_bell_ally() -> void:
	for late: bool in [false, true]:
		await _reset()
		var life: float = _gs.computed_stats.max_hp
		_gs.current_hp = life * 0.5
		DawnBell._ally_ready_ms = 0
		var b := DawnBell.new()
		b.ghost_of = 2
		b.life = 4.0
		_ok(Net.ghosts._assign(b, SkillGhosts.TYPES["bell"]["add"], [105.0, 3, false, 0.9, 9.0]), "los valores ajenos se aceptan recortados")
		_ok(b.mend == 0.025 and b.boon == 0.15, "una campana ajena no pasa del máximo (%.3f, %.2f)" % [b.mend, b.boon])
		b.elapsed = 3.0 if late else 0.0
		b.position = _base + Vector2(40.0, 0.0)
		_player.get_parent().add_child(b)
		await _secs(0.8)
		var got: float = _gs.current_hp / life - 0.5
		if late:
			_ok(got == 0.0 and _gs.buffs.get_active().is_empty(), "los tañidos de antes de llegar no cuentan")
		else:
			_ok(absf(got - 0.025) < 0.001 and _gs.buffs.value_of(DawnBell.BUFF_ID) == 0.15, "un tañido ajeno cura y da el bono (%.3f)" % got)
		b.queue_free()


func _test_prism() -> void:
	await _reset({"mage_prism": 1})
	_player.aim_override = _base + Vector2(60.0, -8.0) # al cuerpo, como con el ratón
	var e: Node2D = _dummy(Vector2(80.0, 0.0))
	_cast("mage_prism")
	await _secs(0.5)
	var early: float = _lost(e)
	for i: int in range(19): # los golpes empujan: se le sujeta en el sitio
		e.global_position = _base + Vector2(80.0, 0.0)
		await _secs(0.1)
	var before: float = _lost(e)
	_ok(early > 0.0 and before > early * 3.0, "quema más cuanto más insiste (%.0f, %.0f)" % [early, before])
	await _reset({"mage_prism": 1})
	_player.aim_override = _base + Vector2(60.0, -8.0) # al cuerpo, como con el ratón
	var up: Node2D = _dummy(Vector2(0.0, 80.0))
	_cast("mage_prism")
	await _steps(2)
	_player.aim_override = _base + Vector2(0.0, 80.0)
	await _secs(0.25)
	_ok(_lost(up) == 0.0, "gira a velocidad limitada")
	await _secs(1.0)
	_ok(_lost(up) > 0.0, "sigue al cursor")
	for r: int in [2, 3]:
		await _reset({"mage_prism": r})
		_player.aim_override = _base + Vector2(60.0, -8.0) # al cuerpo, como con el ratón
		_dummy(Vector2(50.0, 0.0))
		var side: Node2D = _dummy(Vector2(50.0, 0.0) + Vector2.from_angle(PrismRay.SPLIT_ANGLE) * 60.0)
		_cast("mage_prism")
		await _secs(1.5)
		_ok((_lost(side) > 0.0) == (r == 3), "el rayo se parte solo con maestría (rango %d)" % r)


func _test_maw() -> void:
	await _reset({"warlock_maw": 1})
	var whole: Node2D = _dummy(Vector2(60.0, 0.0))
	var hurt: Node2D = _dummy(Vector2(70.0, 10.0))
	hurt.hp = hurt.max_hp * 0.2
	var was: float = hurt.hp
	_cast("warlock_maw")
	await _secs(0.9)
	_ok(absf((was - hurt.hp) / _lost(whole) - 1.48) < 0.03, "muerde más a los malheridos (x%.2f)" % ((was - hurt.hp) / _lost(whole)))
	for r: int in [2, 3]:
		await _reset({"warlock_maw": r})
		_gs.current_hp = _gs.computed_stats.max_hp * 0.5
		var tough: Node2D = _dummy(Vector2(60.0, 0.0))
		_dummy(Vector2(70.0, 10.0), 1.0)
		_cast("warlock_maw")
		await _secs(0.9)
		var one: float = _lost(tough)
		_ok(_gs.current_hp > _gs.computed_stats.max_hp * 0.515, "devorar cura (rango %d)" % r)
		await _secs(2.4)
		_ok(absf(_lost(tough) / one - (4.0 if r == 3 else 3.0)) < 0.05, "mordiscos a rango %d: %.2f" % [r, _lost(tough) / one])


func _test_express() -> void:
	for r: int in [2, 3]:
		await _reset({"eng_express": r})
		var e: Node2D = _dummy(Vector2(70.0, 0.0))
		var out: Node2D = _dummy(Vector2(70.0, 60.0))
		_cast("eng_express")
		await _secs(0.3)
		_ok(_lost(e) == 0.0, "primero tiende la vía")
		await _secs(0.6)
		var one: float = _lost(e)
		e.global_position = _base + Vector2(70.0, 0.0)
		e._knockback = Vector2.ZERO
		await _secs(2.2)
		_ok(one > 0.0 and _lost(out) == 0.0, "arrolla solo a quien está en la vía")
		_ok(is_equal_approx(_lost(e) / one, 1.5 if r == 3 else 1.0), "la vuelta pega la mitad y solo con maestría (rango %d: %.2f)" % [r, _lost(e) / one])


## Quien lanza el Expreso viaja en él.
func _test_ride() -> void:
	await _reset({"eng_express": 3})
	_cast("eng_express")
	var train: ScrapExpress = _find(ScrapExpress) as ScrapExpress
	var end: Vector2 = train.global_position + train.dir * train.length
	_ok(_player.is_riding(), "se sube al tren")
	Input.action_press("move_up")
	await _secs(0.8)
	var on: Vector2 = _player.global_position
	_ok(on.distance_to(train.global_position + train.dir * (train.head() - ScrapExpress.CAR_GAP)) < 1.0 and _player._lift >= ScrapExpress.SEAT, "va encima del vagón y no lo mueven las teclas")
	var hp: float = _gs.current_hp
	_player.receive_damage(50.0, PHYS)
	_ok(_gs.current_hp == hp, "en marcha nada lo hiere")
	Input.action_release("move_up")
	await _secs(0.75)
	_ok(not _player.is_riding() and _player.global_position.distance_to(end) < 2.0 and _player._lift == 0.0, "salta al final de la vía (a %.0f px)" % _player.global_position.distance_to(end))
	await _secs(0.4)
	_ok(is_instance_valid(train) and _player.global_position.distance_to(end) < 2.0, "la vuelta del tren no se lo lleva")
	for how: String in ["impulso", "salto", "reinicio", "zona", "muerte"]:
		await _reset({"eng_express": 1})
		_cast("eng_express")
		await _secs(0.2 if how == "muerte" else 0.6)
		_player._cooldowns[1] = 0.0
		match how:
			"impulso":
				_player._try_cast_dash()
			"salto":
				_player.force_move(_base, 0.1, 0.0, Callable())
			"reinicio":
				_gs._cleanup_after_skill_respec()
			"zona":
				_world.load_zone("hub", "default")
			"muerte":
				_player._invuln_timer = 0.0
				_gs.current_shield = 0.0
				_player.receive_damage(99999.0, PHYS)
		await _steps(3)
		var was: Vector2 = _player.global_position
		_ok(not _player.is_riding(), "%s: se baja" % how)
		await _secs(0.5)
		_ok(_player._lift == 0.0 and _player.z_index == 0 and _player.global_position.distance_to(was) < 70.0, "%s: el tren ya no lo lleva" % how)
		await _secs(1.5)
	# En una zona de verdad y hacia todos lados: nunca acaba dentro de un muro, un foso o fuera del mapa
	for zone_id: String in ["overworld", "ashen_foundry", "volt_marsh"]:
		_world.load_zone(zone_id, "default")
		await _reset({"eng_express": 1})
		var zone: ZoneData = _world.get_current_zone()
		var tried: int = 0
		var cut: int = 0
		var bad: int = 0
		var spot := RandomNumberGenerator.new()
		spot.seed = 5
		while tried < 10:
			var from: Vector2 = zone.tile_to_world(Vector2i(spot.randi_range(2, zone.width - 3), spot.randi_range(2, zone.height - 3)))
			if not Player._has_room(zone, from, 7.0):
				continue
			_player._cancel_force_move()
			_player.global_position = from
			_player.aim_override = from + Vector2.from_angle(spot.randf() * TAU) * 90.0
			_gs.current_mana = _gs.computed_stats.max_mana
			_gs.current_hp = _gs.computed_stats.max_hp
			if not _cast("eng_express"):
				continue
			tried += 1
			var t: ScrapExpress = _find(ScrapExpress) as ScrapExpress
			cut += 1 if t.length < 260.0 else 0
			await _secs(ScrapExpress.LAY + t.travel() + 0.35)
			var tile: Vector2i = zone.world_to_tile(_player.global_position)
			bad += 0 if zone.is_walkable(tile.x, tile.y) and Player._has_room(zone, _player.global_position, 5.0) else 1
			t.queue_free()
			await _steps(2)
		_ok(bad == 0 and cut > 0, "%s: baja siempre en suelo firme (%d viajes, %d cortados por muro o foso)" % [zone_id, tried, cut])
	_world.load_zone("hub", "default")
	await _steps(3)
	_base = _open_spot()


func _test_onecut() -> void:
	var alone: float = 0.0
	for many: int in [1, 5]:
		await _reset({"ninja_onecut": 1})
		_player.aim_override = _base + Vector2(60.0, -8.0) # al cuerpo, como con el ratón
		var foes: Array[Node2D] = []
		for i: int in range(many):
			foes.append(_dummy(Vector2(30.0 + 25.0 * float(i), 0.0)))
		_cast("ninja_onecut")
		await _secs(0.3)
		_ok(_lost(foes[0]) == 0.0, "el tajo espera")
		await _secs(0.4)
		var still: Vector2 = foes[0].global_position
		_ok(_lost(foes[0]) == 0.0 and foes[0].status.is_frozen(), "tras el tajo quedan paralizados y sin herida")
		await _secs(0.45)
		_ok(_lost(foes[0]) == 0.0 and foes[0].global_position == still, "0.8 s de silencio")
		await _secs(0.12)
		if many == 1:
			alone = _lost(foes[0])
			_ok(alone > 0.0, "y entonces se abre la herida")
		else:
			_ok(absf(_lost(foes[0]) / alone - SingleCut.MIN_SHARE) < 0.02, "entre cinco, cada uno recibe el %.0f%%" % (_lost(foes[0]) / alone * 100.0))
			_ok(_lost(foes[4]) > 0.0, "alcanza a toda la fila")
	# Uno se va antes de su herida: el reparto no cambia. Al jefe solo lo frena, pero también le llega.
	await _reset({"ninja_onecut": 1})
	_player.aim_override = _base + Vector2(60.0, -8.0)
	var gone: Node2D = _dummy(Vector2(30.0, 0.0))
	var boss: Node2D = _dummy(Vector2(60.0, 0.0))
	boss.add_to_group("boss")
	boss.status.is_boss = true
	_cast("ninja_onecut")
	await _secs(0.6)
	gone.queue_free()
	_ok(not boss.status.is_frozen() and boss.status.slow_time > 0.0 and _lost(boss) == 0.0, "al jefe solo lo frena")
	await _secs(0.8)
	_ok(absf(_lost(boss) / alone - 0.5) < 0.02, "al jefe le llega su parte a la vez (%.2f)" % (_lost(boss) / alone))
	# El corte desaparece a mitad del silencio
	for why: String in ["muerte", "reinicio"]:
		await _reset({"ninja_onecut": 1})
		_player.aim_override = _base + Vector2(60.0, -8.0)
		var owed: Node2D = _dummy(Vector2(40.0, 0.0))
		_cast("ninja_onecut")
		await _secs(0.7)
		if why == "muerte":
			_player._invuln_timer = 0.0
			_gs.current_shield = 0.0
			_player.receive_damage(99999.0, PHYS)
		else:
			_gs._cleanup_after_skill_respec()
		await _steps(4)
		_ok(is_equal_approx(_lost(owed), alone), "el daño pendiente no se pierde (%s)" % why)
		if why == "muerte":
			_world.load_zone("hub", "default")
			await _secs(1.6)
	for r: int in [2, 3]:
		await _reset({"ninja_onecut": r})
		_player.aim_override = _base + Vector2(60.0, -8.0) # al cuerpo, como con el ratón
		_cast("ninja_onecut")
		await _secs(1.3)
		var late: Node2D = _dummy(Vector2(80.0, 0.0))
		await _secs(1.2)
		_ok((_lost(late) > 0.0) == (r == 3), "el corte queda abierto solo con maestría (rango %d)" % r)


func _test_boulder() -> void:
	for r: int in [2, 3]:
		await _reset({"orc_boulder": r})
		var first: Node2D = _dummy(Vector2(60.0, 0.0))
		var second: Node2D = _dummy(Vector2(60.0, 85.0))
		_cast("orc_boulder")
		await _secs(0.3)
		_ok(_lost(first) == 0.0, "el peñasco sigue en alto")
		await _secs(0.6)
		_ok(_lost(first) > 0.0 and _lost(second) == 0.0, "cae sobre el cursor")
		await _secs(0.5)
		_ok(_lost(second) > 0.0, "rebota al siguiente")
		await _secs(2.0)
		_ok(_find(MountainBoulder) == null, "acaba rompiéndose")


# --- Bufos ----------------------------------------------------------------------

func _test_battery() -> void:
	await _reset({"eng_battery": 3, "eng_turret": 1, "eng_fence": 1, "eng_mines": 1})
	_cast("eng_fence")
	await _steps(2)
	var fence: TeslaFence = _one("tesla_fences") as TeslaFence
	var plain: float = fence.half.length()
	_ok(plain > 50.0 and fence.life >= 8.0, "la valla base es más larga y dura más (%.0f px)" % plain)
	_cast("eng_battery")
	await _secs(1.2)
	var b: FieldBattery = _one(FieldBattery.GROUP) as FieldBattery
	_ok(b != null and b.net_fed.size() >= 2, "la batería tiende un cable a la valla")
	_ok(is_equal_approx(FieldBattery.rate_for(_tree, b.global_position + Vector2(60.0, 0.0)), 1.45), "los aparatos cercanos van un 45% más rápido")
	_ok(FieldBattery.rate_for(_tree, b.global_position + Vector2(140.0, 0.0)) == 1.0, "los de lejos no")
	var walk: float = _gs.computed_stats.move_speed
	var near_speed: float = _player.walk_speed()
	_ok(near_speed > walk * 1.1 and near_speed < walk * 1.2, "cerca de ella corre más (%.0f -> %.0f)" % [walk, near_speed])
	var twin := FieldBattery.new()
	twin.haste = 0.18
	twin.ghost_of = 99 # la de un compañero
	_player.get_parent().add_child(twin)
	twin.global_position = b.global_position
	_ok(_player.walk_speed() == near_speed, "dos baterías no se suman")
	b.remove_from_group(FieldBattery.HASTE_GROUP)
	_ok(_player.walk_speed() == near_speed, "la de un compañero también acelera")
	b.add_to_group(FieldBattery.HASTE_GROUP)
	twin.queue_free()
	_player.global_position = b.global_position + Vector2(FieldBattery.RANGE + 5.0, 0.0)
	_ok(_player.walk_speed() == walk, "al alejarse se va")
	_player.global_position = _base
	_ok(fence.powered and fence.half.length() > plain * 1.3, "la valla crece (%.0f px)" % fence.half.length())
	var off: Node2D = _dummy(Vector2(110.0, 0.0))
	await _secs(1.0)
	_ok(_lost(off) > 0.0, "la valla suelta arcos a quien no la toca")
	b.queue_free()
	await _secs(1.2)
	_ok(not fence.powered and absf(fence.half.length() - plain) < 1.0, "sin batería vuelve a su tamaño")


func _test_twin() -> void:
	for r: int in [2, 3]:
		await _reset({"mage_twin": r, "mage_nova": 1})
		var e: Node2D = _dummy(Vector2(30.0, 0.0))
		_cast("mage_nova")
		var one: float = _lost(e)
		await _reset({"mage_twin": r, "mage_nova": 1})
		_gs.computed_stats.max_mana = 999.0
		_gs.current_mana = 999.0
		e = _dummy(Vector2(30.0, 0.0))
		_cast("mage_twin")
		var gain: Array[float] = []
		for i: int in range(4):
			var was: float = _lost(e)
			_cast("mage_nova")
			await _secs(0.7)
			e.global_position = _base + Vector2(30.0, 0.0)
			e._knockback = Vector2.ZERO
			gain.append((_lost(e) - was) / one - 1.0)
		var share: float = 0.60 if r == 3 else 0.45
		_ok(absf(gain[0] - share) < 0.03 and absf(gain[2] - (1.0 if r == 3 else share)) < 0.03, "el doble repite (rango %d: %s)" % [r, gain])
		_ok(absf(gain[3]) < 0.01, "sin cargas no repite")
	await _reset({"mage_twin": 1, "mage_singularity": 1})
	_gs.computed_stats.max_mana = 999.0
	_gs.current_mana = 999.0
	_cast("mage_twin")
	_cast("mage_singularity")
	_ok((_one(SpellTwin.GROUP) as SpellTwin).charges == 2, "las culminantes no se copian")


func _test_choir() -> void:
	await _reset({"cleric_choir": 3})
	var e: Node2D = _dummy(Vector2(30.0, 0.0))
	_cast("cleric_choir")
	_player.set_skill_cooldown("cleric_choir", 20.0)
	for i: int in range(3):
		e.take_damage(1.0, PHYS)
	await _steps(2)
	_ok(_gs.current_shield == 0.0, "tres golpes no bastan")
	e.take_damage(1.0, PHYS)
	await _steps(2)
	_ok(absf(_gs.current_shield - _gs.computed_stats.max_hp * 0.05) < 0.5 and _lost(e) > 10.0, "al cuarto, la onda daña y da escudo")
	var wait: float = float(_player._cooldowns[2])
	_ok(wait < 19.7 and wait > 19.5, "con maestría cada onda resta 0,3 s (%.2f)" % wait)
	for i: int in range(20):
		e.take_damage(1.0, PHYS, false, PlayerPassives.SRC_INDIRECT)
	await _secs(1.3)
	_ok(absf(_gs.current_shield - _gs.computed_stats.max_hp * 0.05) < 0.5, "los golpes de invocaciones no cuentan")
	# El coro de otro: una onda nueva se oye aquí
	await _reset()
	var sm: Node = _tree.root.get_node("SoundManager")
	var was_muted: bool = sm.muted
	sm.muted = false
	var c := DawnChoir.new()
	c.ghost_of = 2
	c.position = _base
	_player.get_parent().add_child(c)
	await _steps(2)
	sm._recent.erase("sk_choir_wave")
	await _steps(2)
	_ok(not sm._recent.has("sk_choir_wave"), "sin onda no hay acorde")
	c._waves = 1
	await _steps(2)
	_ok(sm._recent.has("sk_choir_wave"), "los demás oyen el acorde de la onda")
	sm.muted = was_muted
	c.queue_free()


func _test_step() -> void:
	for r: int in [2, 3]:
		await _reset({"ninja_step": r})
		var e: Node2D = _dummy(Vector2(30.0, 0.0))
		var side: Node2D = _dummy(Vector2(30.0, 34.0))
		_cast("ninja_step")
		_player._try_cast_dash()
		_ok(float(_player._cooldowns[1]) <= EndlessStep.RECHARGE, "el Impulso vuelve casi al instante")
		await _secs(0.45)
		_player.global_position = _base
		_player._try_cast_dash()
		await _secs(0.4)
		_ok(_lost(e) == 0.0, "las marcas esperan")
		await _secs(1.9)
		_ok(_lost(e) == 0.0, "las marcas aguantan hasta el final")
		await _secs(0.5)
		_ok(_lost(e) > 0.0, "las marcas estallan al acabar")
		_ok((_lost(side) > 0.0) == (r == 3), "salpican solo con maestría (rango %d)" % r)


func _test_clean() -> void:
	for id: String in CAPSTONES + BUFFS:
		for by_death: bool in [false, true]:
			_world.load_zone("hub", "default")
			await _reset({id: 3})
			for i: int in range(3):
				_dummy(Vector2.from_angle(float(i)) * 45.0)
			_cast(id)
			await _secs(0.7)
			if by_death:
				_player._invuln_timer = 0.0
				_gs.current_shield = 0.0
				_player.receive_damage(99999.0, PHYS)
				await _secs(1.7)
			else:
				_gs._cleanup_after_skill_respec()
				await _steps(3)
			_ok(_find((load("res://src/entities/skills/%s.gd" % FILES[id]) as Script)) == null, "%s se limpia (%s)" % [id, "muerte" if by_death else "reinicio del árbol"])


const FILES: Dictionary = {
	"cleric_bell": "dawn_bell", "mage_prism": "prism_ray", "warlock_maw": "abyss_maw", "eng_express": "scrap_express",
	"ninja_onecut": "single_cut", "orc_boulder": "mountain_boulder", "cleric_choir": "dawn_choir", "mage_twin": "spell_twin",
	"eng_battery": "field_battery", "ninja_step": "endless_step",
}
