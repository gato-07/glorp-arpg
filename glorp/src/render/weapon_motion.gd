class_name WeaponMotion
extends RefCounted
## Recorrido del arma durante cada gesto de ataque. El contacto cae en HeroMotion.STRIKE_AT.


## Devuelve (x, y, giro) del puño. t: avance 0..1; side: 1 mira a la derecha, -1 a la izquierda;
## parity: sentido del tajo; grip: mano dibujada; chest: centro del pecho.
static func at(gesture: String, t: float, aim_dir: Vector2, side: float, parity: float, grip: Vector2, chest: Vector2) -> Vector3:
	var aim: float = aim_dir.angle()
	var angle: float = aim
	var hand: Vector2 = grip
	# wind: 0..1 hasta el contacto. snap: último tirón antes de él. after: 0..1 hasta el final.
	var wind: float = minf(1.0, t / HeroMotion.STRIKE_AT)
	var snap: float = clampf((wind - 0.6) / 0.4, 0.0, 1.0)
	var after: float = clampf((t - HeroMotion.STRIKE_AT) / (1.0 - HeroMotion.STRIKE_AT), 0.0, 1.0)
	var kick: float = pow(1.0 - after, 2.0) if wind >= 1.0 else 0.0
	match gesture:
		"sweep":
			# Barrido: se carga lejos por detrás y la inercia lo lleva casi media vuelta más allá
			if wind < 1.0:
				angle += side * lerpf(lerpf(-1.9, -2.7, wind / 0.6 if wind < 0.6 else 1.0), 0.0, snap * snap)
			else:
				angle += side * lerpf(0.0, 2.3, 1.0 - pow(1.0 - minf(1.0, after * 1.35), 2.0))
			hand = (chest + Vector2.from_angle(angle) * 10.0).lerp(grip, 0.35)
		"thrust":
			# Lanza: recoge el asta y la estira entera; tarda en volver
			hand = chest + aim_dir * (lerpf(4.0, -3.0, wind / 0.6) if wind < 0.6 else lerpf(-3.0, 16.0, snap) - 7.0 * after * after)
		"stab":
			# Daga: pica y vuelve en un suspiro
			hand = chest + aim_dir * (lerpf(3.0, 0.0, wind / 0.6) if wind < 0.6 else lerpf(0.0, 13.0, snap) - 11.0 * minf(1.0, after * 2.6))
			angle += side * 0.22 * sin(minf(1.0, after * 2.6) * PI)
		"shoot":
			# Al hombro: culatazo recto hacia atrás, casi sin subir
			angle -= side * kick * 0.18
			hand = chest + aim_dir * (8.0 - 6.0 * kick)
		"pistol":
			# A un brazo: el cañón salta hacia arriba
			angle -= side * (kick * 0.85 - 0.5 * (1.0 - wind))
			hand = chest + aim_dir * (lerpf(4.0, 11.0, wind) - 2.0 * kick) + Vector2(0.0, -2.0 * kick)
		"blast":
			# A la cadera: el arma entera sube y empuja al tirador
			var heave: float = 1.0 - smoothstep(0.0, 0.8, after) if wind >= 1.0 else 0.0
			angle -= side * heave * 0.50
			hand = chest + Vector2(0.0, 3.0) + aim_dir * (7.0 - 9.0 * heave)
		"throw":
			angle += side * (lerpf(-2.2, -2.7, wind / 0.6) if wind < 0.6 else lerpf(-2.7, 0.0, snap) + 1.6 * minf(1.0, after * 1.6))
			hand = (chest + Vector2.from_angle(angle) * 9.0).lerp(grip, 0.5)
		"toss":
			angle += side * (lerpf(1.6, 2.5, wind / 0.6) if wind < 0.6 else lerpf(2.5, 0.0, snap))
			hand = (chest + Vector2.from_angle(angle) * 9.0).lerp(grip, 0.5)
		"wand":
			# Toque de muñeca: la punta baja hasta la mira y rebota un poco
			angle += side * (lerpf(-0.9, -1.5, wind / 0.6) if wind < 0.6 else lerpf(-1.5, 0.12, snap) - 0.12 * minf(1.0, after * 2.0))
			hand = grip.lerp(chest + aim_dir * 9.0, 0.6 * snap)
		"staff":
			# En vertical y arriba; al soltar, la cabeza del bastón cae hacia la mira
			angle = lerp_angle(-PI * 0.5 - side * 0.12, aim, snap * 0.8 * (1.0 - 0.5 * after))
			hand = grip.lerp(chest + Vector2(side * 2.0, -4.0 * wind) + aim_dir * 7.0 * snap, 0.6)
		"beam":
			# Aguanta el chorro: tiembla mientras dura
			var shake: float = sin(t * 90.0) * (1.0 - after) if wind >= 1.0 else 0.0
			angle += side * 0.05 * shake
			hand = chest + aim_dir * (lerpf(3.0, 9.0, wind) - 3.0 * kick) + aim_dir.orthogonal() * shake
		"slam":
			var fall: float = clampf((wind - 0.45) / 0.55, 0.0, 1.0)
			angle = lerpf(-PI * 0.5 - side * 0.75, PI * 0.5 - side * 1.05, fall * fall)
			hand = chest + Vector2.from_angle(angle) * 7.0
		_:
			# Tajo ligero: toma aire un instante y barre el arco alrededor de la mira
			var turn: float = parity * side
			if wind < 0.6:
				angle += turn * lerpf(-1.6, -2.1, wind / 0.6)
			elif wind < 1.0:
				angle += turn * lerpf(-2.1, 0.1, snap)
			else:
				angle += turn * lerpf(0.1, 1.55, 1.0 - pow(1.0 - minf(1.0, after * 1.8), 2.4))
			# La mano dibujada manda: si no, el puño acaba flotando sobre la cabeza
			hand = (chest + Vector2.from_angle(angle) * (6.0 + sin(t * PI) * 4.0)).lerp(grip, 0.65)
	return Vector3(hand.x, hand.y, angle)
