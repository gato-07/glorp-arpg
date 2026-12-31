class_name BonewrightBrain
extends BossBrain
## Relojero de Hueso: todo cae a compás. Agujas que barren, engranajes que rebotan, centinelas
## que se levantan y, en fase 2, tres campanadas.

const BEAT: float = 0.48
const HAND_HALF: float = 6.0

var _beat: float = 0.0


func cast(pattern: String, dir: Vector2, player_pos: Vector2) -> void:
	match pattern:
		"hands":
			_hands(dir.angle())
			# Clavado bajo las agujas no se queda manso: suelta engranajes mientras giran
			for i: int in range(3 if boss._phase2 else 2):
				boss._queued_actions.append({"delay": BEAT * (3.0 + 2.0 * float(i)), "kind": "gear", "off": 0.0, "speed": 118.0, "damage": hit(1.0)})
		"gears":
			var speed: float = 142.0 if boss._phase2 else 126.0
			var dmg: float = hit(1.15)
			for volley: int in range(2):
				var fan: Array = [-0.42, 0.0, 0.42] if boss._phase2 and volley == 1 else ([-0.28, 0.0, 0.28] if boss._phase2 or volley == 1 else [0.0])
				for off: float in fan:
					boss._queued_actions.append({"delay": float(volley) * 0.32, "kind": "gear", "off": off, "speed": speed, "damage": dmg})
		"raise":
			_raise(player_pos)
		"toll":
			# Resuena en vez de golpear: la armadura no la para.
			# Tres aros, uno por campanada, de dentro afuera: se esquiva entrando en el que ya sonó
			for i: int in range(3):
				boss._add_hazard(boss.global_position, 36.0 * float(i + 1), BEAT * (float(i) + 1.3), hit(2.0), GameEnums.DamageType.BIZARRE_TECH, Color("#FF9A4A"), {"shape": "ring", "inner": 36.0 * float(i), "shake": 2.8})


# Dos o tres agujas. Las largas tienen un hueco en medio; las cortas dejan libre la punta.
func _hands(aim: float) -> void:
	boss.sfx("boss_bonewright_hands", -7.0)
	var arms: Array = [
		[Vector2(12.0, 46.0), Vector2(74.0, 108.0)],
		[Vector2(12.0, 76.0)],
	]
	if boss._phase2:
		arms.append([Vector2(40.0, 108.0)])
	var spin: float = (1.15 if not boss._phase2 else 1.40) * (1.0 if randf() < 0.5 else -1.0)
	var linger: float = BEAT * 6.0
	# Nunca arranca con una aguja sobre el jugador
	var start: float = aim + PI / float(arms.size())
	boss._add_hazard(boss.global_position, 108.0, BEAT * 2.0, hit(2.3), GameEnums.DamageType.PHYSICAL, boss.aura_now(), {
		"shape": "hands", "arms": arms, "dir": start, "spin": spin, "half": HAND_HALF,
		"linger": linger, "tick_damage": hit(1.2), "shake": 3.0,
	})
	# Las agujas giran sobre él: no se mueve hasta que paran
	boss.root_for(BEAT * 2.0 + linger)


func _raise(player_pos: Vector2) -> void:
	boss.sfx("boss_bonewright_raise", -8.0)
	var cap: int = 3 if boss._phase2 else 2
	var free: int = maxi(0, cap - boss.minions_alive("bone_sentinel"))
	var side: Vector2 = boss.aim_at(boss.get_player()).orthogonal()
	for i: int in range(mini(2, free)):
		var at: Vector2 = boss.safe_spot(boss.global_position + side * (48.0 if i == 0 else -48.0))
		boss._add_hazard(at, 18.0, BEAT * 2.0, hit(1.6), GameEnums.DamageType.PHYSICAL, Color("#E2D2AE"), {"raise": true, "shake": 1.4})
	# Astillas que brotan bajo el jugador, una por compás
	for i: int in range(4 if boss._phase2 or free == 0 else 3):
		var off: Vector2 = Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * randf_range(30.0, 50.0)
		boss._add_hazard(player_pos + off, 25.0, BEAT * (2.0 + float(i) * 0.5), hit(1.7), GameEnums.DamageType.BIZARRE_TECH, Color("#FFCF5A"))


func on_blast(blown: Array[Dictionary]) -> void:
	for h: Dictionary in blown:
		if h.has("raise") and boss.minions_alive("bone_sentinel") < 3:
			boss.summon("bone_sentinel", (h["pos"] as Vector2) - boss.global_position)
	match str(blown[0]["shape"]):
		"ring":
			boss.sfx("boss_bonewright_toll", -4.0)
		"hands":
			boss.sfx("boss_bonewright_snap", -6.0)
		_:
			boss.sfx("boss_bonewright_shards", -6.0)


func run_action(act: Dictionary, player: Node2D) -> void:
	boss.spawn_gear(boss.aim_at(player).rotated(float(act["off"])), float(act["speed"]), float(act["damage"]))
	boss.sfx("boss_gear", -8.0)


## Tictac audible mientras hay algo pendiente.
func tick(delta: float, _player: Node2D) -> void:
	if boss._layer.warnings.is_empty() and boss._layer.zones.is_empty():
		_beat = 0.0
		return
	_beat -= delta
	if _beat <= 0.0:
		_beat += BEAT
		boss.sfx("boss_tick", -8.0)


func on_phase_two() -> void:
	boss.wave(Color("#FF6A3C"), 60.0)
	if boss.minions_alive("bone_sentinel") < 3:
		boss.summon("bone_sentinel", Vector2(40.0, 10.0))
