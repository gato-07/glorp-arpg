class_name SwapMark
extends SkillEntity
## Maestría de Permuta Sombría: sello en el punto de partida. Reactivar la habilidad devuelve allí.

const SKILL: String = "ninja_swap"
const WINDOW: float = 3.0
## Pausa mínima antes de poder volver, para que una doble pulsación no lo gaste.
const GATE: float = 0.35

var _settled: bool = false


func _start() -> void:
	life = WINDOW
	z_index = -1
	var player: Player = player_node()
	player.passives.recasts[SKILL] = self
	player.set_skill_cooldown.call_deferred(SKILL, GATE)


func recast() -> void:
	var player: Player = player_node()
	NinjaSkills.shade(player, player.global_position, "jade")
	VfxForge.play("cut", player.global_position + Vector2(0.0, -7.0), {"to": global_position + Vector2(0.0, -7.0), "ramp": "jade", "life": 0.22, "gold": true})
	player.teleport(global_position)
	player.play_skill_pose("attack_up", 0.28, Vector2(0.80, 1.22))
	VfxForge.play("smoke", global_position + Vector2(0.0, -7.0), {"ramp": "jade", "radius": 14.0, "amount": 7, "life": 0.4})
	SoundManager.play_sfx("sk_swap_back", 0.08, -6.5)
	_settle()
	queue_free()


## Cierra la ventana: empieza a contar lo que queda de la espera normal.
func _settle() -> void:
	var player: Player = player_node()
	if _settled or player == null:
		return
	_settled = true
	if player.passives.recasts.get(SKILL) == self:
		player.passives.recasts.erase(SKILL)
	player.set_skill_cooldown(SKILL, player.full_skill_cooldown(SKILL) - elapsed)


func _finish() -> void:
	_settle()


func _on_zone_changed(zone_id: String, zone_name: String) -> void:
	_settle()
	super(zone_id, zone_name)


func _draw() -> void:
	var frame: int = int(elapsed * VfxForge.FPS)
	var left: float = 1.0 - elapsed / life
	var alpha: float = 0.9 if left > 0.25 or frame % 4 < 2 else 0.35
	VfxForge.draw_sigil(self, 13.0, VfxForge.RAMPS["jade"], frame, alpha)
	# Cuenta atrás: doce muescas que se apagan
	for i: int in range(12):
		if float(i) / 12.0 < left:
			var a: float = -PI * 0.5 + TAU * float(i) / 12.0
			VfxForge.px(self, Vector2(cos(a) * 18.0, sin(a) * 18.0 * VfxForge.FLAT) - Vector2.ONE, 3.0, 2.0, Color("#ffd25a", alpha))
