extends "res://tests/suites/skills_suite.gd"
## Todas las habilidades activas y estilos de arma contra un muñeco de prácticas: lo encaja todo.


func _sections() -> void:
	for n: Variant in _db.get_active_nodes():
		var d: TrainingDummy = await _face({n.id: n.max_rank})
		_cast(n.id)
		await _secs(3.0)
		if n.id == "ninja_swap": # se queda con su sitio: vuelve cuando se aparta
			_ok(d.global_position != _spot(), "la permuta cambia de sitio al muñeco")
			_player.global_position = _base
			await _steps(2)
		_ok(is_instance_valid(d) and d.hp == 600.0 and d.global_position == _spot(), "%s: el muñeco sigue en pie y en su sitio" % n.id)
		_ok(d.total > 0.0 or NO_PLAIN_DAMAGE.has(n.id), "%s le hace daño" % n.id)
	var seen: Dictionary = {}
	for item: ItemData in ItemDatabase.get_equippable_pool():
		if item.category != GameEnums.ItemCategory.WEAPON or item.base_max_damage <= 0.0 or seen.has(item.attack_style):
			continue
		seen[item.attack_style] = true
		var d: TrainingDummy = await _face({})
		_gs.equipment.slots[GameEnums.EquipSlot.MAIN_HAND] = LootGenerator.create_instance(item.id, GameEnums.ItemRarity.COMMON, 1, 1)
		_gs.recompute_stats(false)
		_player._cooldowns[0] = 0.0
		_player._try_cast_primary()
		await _secs(1.2)
		_ok(d.total > 0.0, "%s (estilo %d) le hace daño" % [item.id, item.attack_style])
	_ok(seen.size() == 7, "los siete estilos de arma")
	# Las pasivas que miran la vida no se disparan
	var last: TrainingDummy = await _face({"ninja_first_cut": 3, "warlock_execute": 3})
	_ok(is_equal_approx(last.take_damage(100.0, PHYS), 100.0), "ni primer corte ni ejecución")


func _spot() -> Vector2:
	return _base + Vector2(34.0, 0.0)


func _face(ranks: Dictionary) -> TrainingDummy:
	await _reset(ranks)
	_player.global_position = _base
	var d := TrainingDummy.new()
	d.position = _spot()
	_world.add_zone_node(d)
	await _steps(2)
	return d
