class_name BossBrain
extends RefCounted
## Ataques de un jefe. BossEntity lleva el estado común (avisos, vida, animación) y delega aquí
## qué hace cada patrón. Una maniobra (salto, zambullida, embestida) es el movimiento que el jefe
## ejecuta mientras sus peligros siguen su cuenta atrás.

var boss: BossEntity = null


## Daño de un golpe de ese peso: 1 = proyectil suelto (12 % de la vida de alguien de su nivel),
## 2,75 = el más fuerte, siempre con aviso (33 %).
func hit(weight: float) -> float:
	return boss.status.hit_mult() * ZoneDifficulty.boss_raw(weight * float(boss._data["power"]), boss.boss_level, ZoneRegistry.step_of(GameState.current_zone_id))


## Lanza el patrón; dir y player_pos se toman al acabar el aviso.
func cast(_pattern: String, _dir: Vector2, _player_pos: Vector2) -> void:
	pass


## Refuerzos y adornos al romperse la segunda fase. El ataque de estreno viene después.
func on_phase_two() -> void:
	pass


## Han estallado peligros en este paso.
func on_blast(_blown: Array[Dictionary]) -> void:
	pass


## Se llama cada paso de física, sin ralentizar.
func tick(_delta: float, _player: Node2D) -> void:
	pass


## Dibujo extra por detrás del cuerpo (en coordenadas del jefe).
func draw_under(_canvas: Node2D) -> void:
	pass


## Acción encolada que no es un proyectil normal.
func run_action(_act: Dictionary, _player: Node2D) -> void:
	pass


## Sala: lo que el dibujo de este jefe necesita además de su postura.
func net_state() -> Array:
	return []


func net_apply(_data: Array) -> void:
	pass


## Paso de la marioneta en un invitado: solo dibujo.
func puppet_tick(_delta: float) -> void:
	pass


func ring_of(count: int, base: float, speed: float, dmg: float, dmg_type: int, sprite: String, delay: float = 0.0) -> void:
	for i: int in range(count):
		boss.queue_proj(delay, Vector2.from_angle(base + TAU * float(i) / float(count)), speed, dmg, dmg_type, sprite)
