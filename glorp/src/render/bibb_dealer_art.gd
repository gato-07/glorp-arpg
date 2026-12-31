class_name BibbDealerArt
extends RefCounted
## Bibb de repartidor, de cintura para arriba: la capucha, los tres ojos, el embozo y Socio en su
## frasco son los de su retrato (NpcArt); aquí además tiene brazos y los usa.

const SIZE := Vector2i(280, 140)
## Centro del cuerpo y fila donde lo tapa la mesa; lo que baja de ahí son solo las manos.
const MID: int = 120
const EDGE: int = 78
const ANIMS: Dictionary = {
	"calm": {"frames": 16, "fps": 6.0, "loop": true},
	"talk": {"frames": 8, "fps": 9.0, "loop": true},
	"watch": {"frames": 12, "fps": 8.0, "loop": true}, # espera tu jugada
	"deal": {"frames": 10, "fps": 30.0, "loop": false}, # del zapato a la mesa
	"flip": {"frames": 9, "fps": 22.0, "loop": false}, # vuelve la tapada
	"pays": {"frames": 16, "fps": 9.0, "loop": false}, # ganas tú
	"gloat": {"frames": 16, "fps": 10.0, "loop": false}, # gana él
	"shock": {"frames": 18, "fps": 10.0, "loop": false}, # blackjack
	"shrug": {"frames": 14, "fps": 9.0, "loop": false}, # empate
}
const LEFT := Vector2(56.0, 89.0)
const RIGHT := Vector2(184.0, 89.0)
const SHOE := Vector2(228.0, 102.0)
## Punto (en coordenadas de Bibb) donde suelta la carta al repartir, ángulo inicial y demora exacta.
const DEAL_RELEASE := Vector2(194.0, 110.0)
const DEAL_RELEASE_ANGLE: float = 0.42
const DEAL_RELEASE_DELAY: float = 0.12
const FLIP_SYNC_DELAY: float = 0.12
const GLOVE: Array[Color] = [Color("#7a4569"), Color("#c479a8"), Color("#eba6cc")]
const GLOVE_DARK := Color("#4a2240")
const GLOVE_MID_D := Color("#a55c8c")
const GLOVE_SPEC := Color("#ffd4ea")
const LIGHT_DIR := Vector3(-0.52, -0.68, 0.52)

static var _cache: Dictionary = {}
static var _ready_images: Dictionary = {}
static var _mutex: Mutex = Mutex.new()
static var _task: int = -1
static var _stop: bool = false


static func frame(anim: String, f: int) -> Texture2D:
	var id: String = anim if ANIMS.has(anim) else "calm"
	var n: int = posmod(f, int(ANIMS[id]["frames"]))
	var key: String = "%s:%d" % [id, n]
	if not _cache.has(key):
		_mutex.lock()
		var img: Image = _ready_images.get(key) as Image
		_ready_images.erase(key)
		_mutex.unlock()
		_cache[key] = ImageTexture.create_from_image(img if img != null else build(id, n))
	return _cache[key] as Texture2D


## Dibuja todos los cuadros en segundo plano: son unos 25 ms cada uno y se notarían al repartir.
static func warm() -> void:
	if _task == -1:
		_stop = false
		_task = WorkerThreadPool.add_task(_warm_up, false, "Bibb repartidor")


static func _warm_up() -> void:
	for id: String in ["deal", "calm", "talk", "watch", "flip", "gloat", "pays", "shrug", "shock"]:
		for n: int in range(int(ANIMS[id]["frames"])):
			if _stop:
				return
			var img: Image = build(id, n)
			_mutex.lock()
			_ready_images["%s:%d" % [id, n]] = img
			_mutex.unlock()


## Espera a que acabe la tarea; hay que llamarlo antes de cerrar el juego.
static func settle() -> void:
	if _task != -1:
		_stop = true
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


static func _hold(f: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, f) * (1.0 - smoothstep(c, d, f))


## Postura de un cuadro. eye: 0 entornado, 1 normal, 2 como platos.
static func pose(anim: String, f: int) -> Dictionary:
	var n: int = int(ANIMS[anim]["frames"])
	var fr: int = posmod(f, n)
	var t: float = float(fr)
	var ph: float = TAU * t / float(n)
	var o: Dictionary = {
		"breath": roundi(0.5 - 0.5 * cos(ph)), "look": Vector2i.ZERO, "blink": false, "eye": 1, "left": LEFT, "right": RIGHT,
		"puff": 0, "hop": 0, "head": Vector2i.ZERO, "tap": 0, "coin": -1.0, "card": false,
		"l_pose": "rest", "r_pose": "rest",
		"l_ang": PI * 0.5 - 0.12, "r_ang": PI * 0.5 + 0.12,
		"l_blend": 0.0, "r_blend": 0.0,
		"l_elbow_down": 0.0, "r_elbow_down": 0.0,
		"card_t": -1.0, "flip_card": -1.0,
	}
	match anim:
		"calm":
			o["look"] = Vector2i([0, 0, 0, 0, 1, 1, 1, 1, 0, 0, -1, -1, -1, -1, 0, 0][fr], 0)
			o["blink"] = fr in [3, 9]
			o["hop"] = [0, 1, 2, 1][fr % 4] if fr >= 8 else 0
		"talk":
			var lift: float = absf(sin(ph))
			o["puff"] = [0, 1, 2, 1, 0, 2, 1, 0][fr]
			o["breath"] = fr % 2
			o["right"] = RIGHT + Vector2(3.0 - 2.0 * lift, -14.0 - 5.0 * lift)
			o["r_pose"] = "talk"
			o["r_ang"] = -PI * 0.5 - 0.18 - 0.12 * lift
			o["r_blend"] = lift
			o["r_elbow_down"] = 1.0
			o["blink"] = fr == 5
		"watch":
			o["look"] = Vector2i(0, 2)
			o["blink"] = fr == 10
			if fr < 8:
				o["tap"] = [1, 2, 3, 4][fr % 4]
				o["r_pose"] = "tap"
			else:
				# Golpecito doble sobre el tapete
				var rap_y: Array[float] = [-4.5, 1.0, -2.5, 0.0]
				var rap_b: Array[float] = [1.0, 0.0, 0.6, 0.0]
				o["right"] = RIGHT + Vector2(0.0, rap_y[fr - 8])
				o["r_pose"] = "rap"
				o["r_blend"] = rap_b[fr - 8]
		"deal":
			# 0: alcanza zapato · 1: sujeta el mazo · 2-3: pellizca y desliza carta · 4-5: suelta · 6-9: vuelve
			var pts: Array[Vector2] = [
				Vector2(208.0, 95.0), SHOE, Vector2(221.0, 100.0), Vector2(202.0, 99.0),
				Vector2(189.0, 99.0), Vector2(186.0, 96.0), Vector2(185.0, 93.0), Vector2(184.0, 91.0),
				Vector2(184.0, 90.0), RIGHT,
			]
			var angs: Array[float] = [0.64, 0.24, 0.54, 1.18, 1.70, 1.74, 1.72, 1.70, 1.69, PI * 0.5 + 0.12]
			var poses: Array[String] = ["reach", "deck", "pinch", "pinch", "flick", "flick", "rest", "rest", "rest", "rest"]
			o["right"] = pts[fr]
			o["r_ang"] = angs[fr]
			o["r_pose"] = poses[fr]
			o["look"] = Vector2i(2 if fr <= 2 else (1 if fr <= 4 else 0), 1)
			o["card"] = fr == 2 or fr == 3
			o["card_t"] = 0.28 if fr == 2 else (0.86 if fr == 3 else -1.0)
			o["r_blend"] = 1.0 if fr == 4 else (0.5 if fr == 5 else 0.0)
		"flip":
			# Mano izquierda alcanza la tapada (codo siempre detrás del borde), pellizca, gira la muñeca y vuelve
			var pts: Array[Vector2] = [
				Vector2(74.0, 91.0), Vector2(96.0, 94.0), Vector2(109.0, 96.0), Vector2(111.0, 94.0),
				Vector2(108.0, 91.0), Vector2(103.0, 92.0), Vector2(88.0, 91.0), Vector2(70.0, 90.0), LEFT,
			]
			var angs: Array[float] = [1.28, 1.14, 1.06, 0.96, 0.68, 0.88, 1.16, 1.32, PI * 0.5 - 0.12]
			var poses: Array[String] = ["reach", "reach", "flip_grab", "flip_grab", "flip_turn", "flip_turn", "rest", "rest", "rest"]
			o["left"] = pts[fr]
			o["l_ang"] = angs[fr]
			o["l_pose"] = poses[fr]
			o["l_blend"] = 0.35 if fr == 3 else (1.0 if fr == 4 else (0.55 if fr == 5 else 0.0))
			o["flip_card"] = 0.28 if fr == 3 else (0.78 if fr == 4 else -1.0)
			o["look"] = Vector2i(-1 if fr >= 1 and fr <= 6 else 0, 2 if fr >= 2 and fr <= 5 else 1)
		"pays":
			var give: float = _hold(t, 1.0, 5.0, 10.0, 15.0)
			o["right"] = RIGHT.lerp(Vector2(158.0, 94.0), give)
			o["r_ang"] = lerpf(PI * 0.5 + 0.12, PI * 0.5 + 0.32, give)
			o["r_pose"] = "push" if fr >= 2 and fr <= 11 else "rest"
			o["r_blend"] = give
			o["head"] = Vector2i(roundi(-2.0 * give), roundi(give))
			o["look"] = Vector2i(1, 2)
			o["eye"] = 0 if fr >= 3 and fr <= 12 else 1
			o["hop"] = absi((fr % 6) - 3)
			o["coin"] = give if fr >= 3 and fr <= 9 else -1.0
		"gloat":
			# 0-6: barre y recoge fichas hacia el centro · 7-12: se frota las manos · 13-15: vuelve
			o["eye"] = 0
			o["puff"] = 1 + fr % 2
			o["breath"] = fr % 2
			o["look"] = Vector2i(0, 1)
			if fr <= 6:
				var sweep_l: Array[Vector2] = [
					Vector2(49.0, 90.0), Vector2(45.0, 92.0), Vector2(58.0, 95.0), Vector2(76.0, 95.0),
					Vector2(92.0, 93.0), Vector2(101.0, 90.0), Vector2(105.0, 88.0),
				]
				var sweep_r: Array[Vector2] = [
					Vector2(191.0, 90.0), Vector2(195.0, 92.0), Vector2(182.0, 95.0), Vector2(164.0, 95.0),
					Vector2(148.0, 93.0), Vector2(139.0, 90.0), Vector2(135.0, 88.0),
				]
				var u: float = float(fr) / 6.0
				o["left"] = sweep_l[fr]
				o["right"] = sweep_r[fr]
				o["l_pose"] = "gather"
				o["r_pose"] = "gather"
				o["l_ang"] = lerpf(1.24, 0.72, u)
				o["r_ang"] = lerpf(PI - 1.24, PI - 0.72, u)
				o["l_blend"] = sin(u * PI)
				o["r_blend"] = sin(u * PI)
			elif fr <= 12:
				var swing: float = 2.0 * sin(float(fr - 6) * 1.9)
				o["left"] = Vector2(107.0 + swing * 0.5, 87.0 - swing * 0.7)
				o["right"] = Vector2(133.0 - swing * 0.5, 89.0 + swing * 0.7)
				o["l_pose"] = "rub"
				o["r_pose"] = "rub"
				o["l_ang"] = 0.24
				o["r_ang"] = PI - 0.24
				o["l_blend"] = 0.5 + 0.5 * sin(float(fr - 6) * 1.9)
				o["r_blend"] = 0.5 - 0.5 * sin(float(fr - 6) * 1.9)
			else:
				var back: float = float(fr - 12) / 3.0
				o["left"] = Vector2(105.0, 88.0).lerp(LEFT, back)
				o["right"] = Vector2(135.0, 88.0).lerp(RIGHT, back)
				o["l_ang"] = lerpf(0.72, PI * 0.5 - 0.12, back)
				o["r_ang"] = lerpf(PI - 0.72, PI * 0.5 + 0.12, back)
		"shock":
			var up: float = _hold(t, 0.0, 2.5, 11.0, 17.0)
			o["left"] = LEFT.lerp(Vector2(50.0, 56.0 + float(fr % 2)), up)
			o["right"] = RIGHT.lerp(Vector2(190.0, 56.0 + float((fr + 1) % 2)), up)
			o["l_pose"] = "shock" if up > 0.42 else "rest"
			o["r_pose"] = "shock" if up > 0.42 else "rest"
			# Gira hacia fuera (izq pasa por PI, der pasa por 0) para una transición fluida sin saltos
			o["l_ang"] = lerpf(PI * 0.5 - 0.12, 4.54, up)
			o["r_ang"] = lerpf(PI * 0.5 + 0.12, -1.40, up)
			o["l_blend"] = up
			o["r_blend"] = up
			o["l_elbow_down"] = up
			o["r_elbow_down"] = up
			o["eye"] = 2 if fr <= 13 else 1
			o["head"] = Vector2i(0, roundi(-3.0 * up))
			o["hop"] = absi((fr % 8) - 4) * 2
		"shrug":
			var wide: float = _hold(t, 0.0, 3.0, 8.0, 13.0)
			o["left"] = LEFT.lerp(Vector2(48.0, 76.0), wide)
			o["right"] = RIGHT.lerp(Vector2(192.0, 76.0), wide)
			o["l_pose"] = "shrug" if wide > 0.38 else "rest"
			o["r_pose"] = "shrug" if wide > 0.38 else "rest"
			o["l_ang"] = lerpf(PI * 0.5 - 0.12, 2.26, wide)
			o["r_ang"] = lerpf(PI * 0.5 + 0.12, PI - 2.26, wide)
			o["l_blend"] = wide
			o["r_blend"] = wide
			o["l_elbow_down"] = wide
			o["r_elbow_down"] = wide
			o["head"] = Vector2i(roundi(3.0 * wide), roundi(2.0 * wide))
			o["blink"] = fr in [4, 5, 6]
	return o


static func build(anim: String, f: int) -> Image:
	var o: Dictionary = pose(anim, f)
	var img: Image = PixelBrush.canvas(SIZE.x, SIZE.y)
	var b: int = int(o["breath"]) + 4
	var fr: int = posmod(f, int(ANIMS[anim]["frames"]))
	# Mochila: bolsas, alfombra y farol a un lado; Socio al otro
	NpcArt._ball(img, 83.0, float(56 + b), 20.0, 22.0, [Color("#2a1a10"), NpcArt.WOOD_D, NpcArt.WOOD, Color("#8a5c36"), NpcArt.WOOD_L])
	NpcArt._ball(img, 70.0, float(66 + b), 10.0, 11.0, [Color("#331d54"), NpcArt.VIOLET_D, Color("#69409e")])
	NpcArt._r(img, 66, 31 + b, 32, 8, NpcArt.RED_D)
	NpcArt._r(img, 66, 31 + b, 32, 4, NpcArt.RED)
	for x: int in [70, 92]:
		NpcArt._r(img, x, 31 + b, 2, 8, NpcArt.BRASS_L)
	NpcArt._l(img, 90, 32 + b, 72, 8 + b, NpcArt.WOOD_L)
	NpcArt._l(img, 91, 32 + b, 73, 8 + b, NpcArt.WOOD)
	var sway: int = roundi(sin(TAU * float(fr) / float(ANIMS[anim]["frames"])))
	NpcArt._r(img, 67 + sway, 10 + b, 11, 2, NpcArt.BRASS)
	NpcArt._r(img, 68 + sway, 12 + b, 9, 11, NpcArt.BRASS_D)
	NpcArt._r(img, 69 + sway, 13 + b, 7, 9, NpcArt.AMBER)
	NpcArt._ball(img, 72.5 + float(sway), float(17 + b), 2.6, 3.8, [Color("#ffe6a6"), Color("#fffbe6")])
	NpcArt._r(img, 67 + sway, 23 + b, 11, 1, NpcArt.BRASS_L)
	var hop: int = int(o["hop"])
	NpcArt._r(img, 143, 26 + b, 17, 22, Color("#123a34"))
	NpcArt._r(img, 144, 26 + b, 15, 21, Color("#1f5a4c"))
	NpcArt._r(img, 145, 27 + b, 1, 17, Color("#9fe8d0"))
	NpcArt._ball(img, 151.0, float(40 + b - hop), 5.6, 6.0, [Color("#2f9a62"), Color("#62e08a"), Color("#b8ffcf")])
	NpcArt._r(img, 148, 38 + b - hop, 2, 2, NpcArt.INK)
	NpcArt._r(img, 153, 38 + b - hop, 2, 2, NpcArt.INK)
	NpcArt._r(img, 150, 42 + b - hop, 3, 1 if hop < 5 else 2, NpcArt.INK)
	NpcArt._r(img, 145, 21 + b, 13, 5, NpcArt.WOOD_L)
	NpcArt._r(img, 145, 25 + b, 13, 1, NpcArt.WOOD_D)

	# Cuerpo: hombros, solapas con género y correas
	NpcArt._ball(img, 120.0, float(82 + b), 44.0, 30.0, NpcArt.COAT, 0.86)
	NpcArt._ball(img, 87.0, float(70 + b), 15.0, 15.0, NpcArt.COAT, 0.95)
	NpcArt._ball(img, 153.0, float(70 + b), 15.0, 15.0, NpcArt.COAT, 0.78)
	for k: int in range(22):
		NpcArt._r(img, 108 - k / 3, 58 + b + k, 5, 1, NpcArt.LINING[1] if k % 5 != 0 else NpcArt.LINING[2])
		NpcArt._r(img, 128 + k / 3, 58 + b + k, 5, 1, NpcArt.LINING[0] if k % 5 != 0 else NpcArt.LINING[1])
	NpcArt._ware_flask(img, 104, 67 + b, Color("#ff5a6e"))
	NpcArt._ware_flask(img, 133, 67 + b, NpcArt.CYAN)
	NpcArt._l(img, 86, 58 + b, 102, 78, NpcArt.WOOD)
	NpcArt._l(img, 87, 58 + b, 103, 78, NpcArt.WOOD_L)
	NpcArt._r(img, 92, 64 + b, 4, 4, NpcArt.BRASS_L)
	img.fill_rect(Rect2i(0, EDGE, SIZE.x, SIZE.y - EDGE), Color.TRANSPARENT)
	_head(img, o, b)
	# Si empuja fichas (pays), la ficha va delante de los dedos empujadores
	var coin_t: float = float(o["coin"])
	if coin_t >= 0.0:
		var rhand: Vector2 = o["right"] as Vector2
		var chip_pos := Vector2i(int(roundf(rhand.x)) - 23, int(roundf(rhand.y)) + 11)
		img.blend_rect(CardArt._chip(3), Rect2i(Vector2i.ZERO, CardArt.CHIP), chip_pos)
	_arm(img, Vector2(float(MID - 32), float(67 + b)), o["left"] as Vector2, -1, {
		"pose": str(o["l_pose"]), "ang": float(o["l_ang"]), "blend": float(o["l_blend"]),
		"elbow_down": float(o["l_elbow_down"]), "tap": 0, "card_t": -1.0, "flip_card": float(o["flip_card"]),
	})
	_arm(img, Vector2(float(MID + 32), float(67 + b)), o["right"] as Vector2, 1, {
		"pose": str(o["r_pose"]), "ang": float(o["r_ang"]), "blend": float(o["r_blend"]),
		"elbow_down": float(o["r_elbow_down"]), "tap": int(o["tap"]), "card_t": float(o["card_t"]), "flip_card": -1.0,
	})
	PixelBrush.outline(img, NpcArt.INK)
	return img


static func _head(img: Image, o: Dictionary, b0: int) -> void:
	var at: Vector2i = o["head"]
	var b: int = b0 + at.y
	var x0: int = MID - 38 + at.x
	NpcArt._ball(img, float(x0 + 23), float(13 + b), 11.0, 9.0, NpcArt.COAT, 0.92)
	NpcArt._ball(img, float(x0 + 35), float(29 + b), 21.0, 25.0, NpcArt.COAT, 1.0)
	NpcArt._ball(img, float(x0) + 37.5, float(32 + b), 15.0, 18.5, [Color("#050409"), Color("#0a0812"), Color("#120e1c")], 0.9)
	for k: int in range(60):
		var a: float = -3.3 + 3.6 * float(k) / 59.0
		var p := Vector2(float(x0) + 37.5 + cos(a) * 15.6, 32.0 + float(b) + sin(a) * 19.2)
		NpcArt._r(img, int(p.x), int(p.y), 2, 2, NpcArt.COAT[4] if k < 34 else NpcArt.COAT[3])
		if k % 6 == 0:
			NpcArt._p(img, int(p.x), int(p.y), NpcArt.CREAM_D)
	NpcArt._l(img, x0 + 17, 25 + b, x0 + 20, 40 + b, NpcArt.COAT[1])
	NpcArt._l(img, x0 + 24, 10 + b, x0 + 19, 20 + b, NpcArt.COAT[1])
	NpcArt._r(img, x0 + 20, 42 + b, 5, 4, NpcArt.VIOLET_D)
	NpcArt._p(img, x0 + 19, 43 + b, NpcArt.CREAM_D)
	NpcArt._p(img, x0 + 25, 45 + b, NpcArt.CREAM_D)

	var look: Vector2i = o["look"]
	var eye: int = int(o["eye"])
	for side: int in [0, 1]:
		var ex: int = x0 + (28 if side == 0 else 42) + look.x
		var ey: int = 28 + b + look.y
		NpcArt._ball(img, float(ex) + 3.0, float(ey) + 2.5, 7.0, 5.6, [Color("#1c0f12"), Color("#4a2416")], 1.2)
		if bool(o["blink"]):
			NpcArt._r(img, ex, ey + 2, 6, 1, NpcArt.AMBER.darkened(0.5))
			continue
		var tall: int = [3, 5, 8][eye]
		var top: int = ey + [2, 0, -2][eye]
		NpcArt._r(img, ex + 1, top, 5, tall, NpcArt.AMBER)
		NpcArt._r(img, ex, top + 1, 7, maxi(1, tall - 2), NpcArt.AMBER)
		NpcArt._r(img, ex + 1, top + 1, 4, maxi(1, tall - 2), Color("#ffe08a"))
		NpcArt._r(img, ex + 3 + signi(look.x), top + (1 if eye > 0 else 0), 1 if eye < 2 else 2, maxi(2, tall - 2), Color("#7a2a10"))
		NpcArt._p(img, ex + 1, top + 1, Color("#fffbe6"))
		if eye < 2: # párpado socarrón
			NpcArt._l(img, ex - 1, top + (-1 if side == 0 else 1), ex + 7, top + (1 if side == 0 else -1), Color("#120e1c"))
	var third: int = [1, 3, 5][eye] if not bool(o["blink"]) else 1
	NpcArt._ball(img, float(x0 + 38 + look.x), float(19 + b), 3.8, 3.6, [Color("#2a1214"), Color("#4a1c18")], 1.3)
	NpcArt._r(img, x0 + 37 + look.x, 19 + b - third / 2, 3, third, Color("#ff7a4a"))
	NpcArt._p(img, x0 + 37 + look.x, 19 + b - third / 2, Color("#ffd9b0"))

	# Embozo a rayas: se hincha al hablar
	var puff: int = int(o["puff"])
	for row: int in range(18 + puff):
		var t: float = float(row) / 17.0
		var half: float = 14.0 + 2.5 * sin(t * PI) + (1.0 if puff == 2 and row > 5 and row < 12 else 0.0)
		for x: int in range(int(37.0 - half), int(38.0 + half) + 1):
			var u: float = (float(x) - 37.5) / half
			var y: int = 40 + b + row + int(2.0 * u * u * -1.0)
			var tone: float = 0.62 - u * 0.26 - 0.30 * t + (0.14 if (row + int(3.0 * u)) % 6 < 2 else 0.0)
			NpcArt._p(img, x0 + x, y, NpcArt._tone(NpcArt.SCARF, tone, x, y))


## Manga caída natural con codo redondeado (siempre tras el borde de la mesa), pliegues, puño continuo y mano.
static func _arm(img: Image, from: Vector2, wrist: Vector2, side: int, cfg: Dictionary) -> void:
	var elbow_down: float = float(cfg.get("elbow_down", 0.0))
	var ctrl: Vector2 = _elbow(from, wrist, side, elbow_down)
	var coat_ramp: Array[Color] = [NpcArt.COAT[0], NpcArt.COAT[1], NpcArt.COAT[2], NpcArt.COAT[3], NpcArt.COAT[4]]
	# Tubo Bézier continuo en una sola pasada (sin anillos por solapamiento)
	_sleeve_curve(img, from, ctrl, wrist, 7.5, 4.6, coat_ramp)
	# Pliegues sutiles de la tela en el interior del codo
	var mid_pt: Vector2 = from.lerp(ctrl, 0.5).lerp(ctrl.lerp(wrist, 0.5), 0.5)
	var inward: Vector2 = ((from + wrist) * 0.5 - mid_pt).normalized()
	if inward.length_squared() > 0.1:
		var tang: Vector2 = (wrist - from).normalized()
		var f0: Vector2 = mid_pt + inward * 2.0 - tang * 1.6
		var f1: Vector2 = mid_pt + inward * 4.2 + tang * 0.8
		_flat_seg(img, f0, f1, 0.65, NpcArt.COAT[0])
		_flat_seg(img, f0 + tang * 2.4, f1 + tang * 2.0, 0.55, NpcArt.COAT[1])

	var fore_dir: Vector2 = (wrist - ctrl).normalized()
	if fore_dir.length_squared() < 0.01:
		fore_dir = Vector2(float(side) * 0.4, 0.9).normalized()
	var hand_dir: Vector2 = Vector2.from_angle(float(cfg.get("ang", PI * 0.5)))
	var pose_id: String = str(cfg.get("pose", "rest"))

	# 1) Empalme enguantado de la muñeca · 2) Puño de latón continuo encima · 3) Mano naciendo limpia del puño
	var hand_base: Vector2 = wrist + fore_dir * 1.0
	_shaded_seg(img, wrist + fore_dir * 0.6, hand_base + hand_dir * 3.0, 3.2, 3.6, [GLOVE[0], GLOVE_MID_D, GLOVE[1], GLOVE[2]], false)
	_cuff(img, wrist, fore_dir)
	_hand(img, hand_base + hand_dir * 1.6, hand_dir, side, pose_id, cfg)


## Rasterizador continuo de manga Bézier: un solo cálculo de distancia por píxel, cero anillos ni cortes.
static func _sleeve_curve(img: Image, p0: Vector2, p1: Vector2, p2: Vector2, r0: float, r1: float, ramp: Array[Color]) -> void:
	const SEGS: int = 12
	var pts: Array[Vector2] = []
	var rs: Array[float] = []
	pts.resize(SEGS + 1)
	rs.resize(SEGS + 1)
	var min_x: float = 1e9
	var max_x: float = -1e9
	var min_y: float = 1e9
	var max_y: float = -1e9
	for i: int in range(SEGS + 1):
		var t: float = float(i) / float(SEGS)
		var pt: Vector2 = p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)
		var r: float = lerpf(r0, r1, pow(t, 0.85))
		pts[i] = pt
		rs[i] = r
		min_x = minf(min_x, pt.x - r)
		max_x = maxf(max_x, pt.x + r)
		min_y = minf(min_y, pt.y - r)
		max_y = maxf(max_y, pt.y + r)
	var x0: int = maxi(0, floori(min_x - 1.0))
	var x1: int = mini(img.get_width() - 1, ceili(max_x + 1.0))
	var y0: int = maxi(0, floori(min_y - 1.0))
	var y1: int = mini(img.get_height() - 1, ceili(max_y + 1.0))
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var p := Vector2(float(x), float(y))
			var best_ratio: float = 2.0
			var best_off := Vector2.ZERO
			var best_r: float = 1.0
			for i: int in range(SEGS):
				var a: Vector2 = pts[i]
				var ab: Vector2 = pts[i + 1] - a
				var lsq: float = maxf(0.0001, ab.length_squared())
				var u: float = clampf((p - a).dot(ab) / lsq, 0.0, 1.0)
				var c: Vector2 = a + ab * u
				var r: float = lerpf(rs[i], rs[i + 1], u)
				var off: Vector2 = p - c
				var ratio: float = off.length_squared() / (r * r)
				if ratio < best_ratio:
					best_ratio = ratio
					best_off = off
					best_r = r
			if best_ratio <= 1.0:
				var inv_r: float = 1.0 / maxf(0.5, best_r)
				var nx: float = best_off.x * inv_r
				var ny: float = best_off.y * inv_r
				var nz: float = sqrt(maxf(0.0, 1.0 - best_ratio))
				var ndl: float = nx * LIGHT_DIR.x + ny * LIGHT_DIR.y + nz * LIGHT_DIR.z
				var shade: float = clampf(0.30 + ndl * 0.56, 0.0, 0.999)
				img.set_pixel(x, y, NpcArt._tone(ramp, shade, x, y))


## Codo redondeado que baja del hombro y queda siempre detrás del borde de la mesa (y <= EDGE - 2).
static func _elbow(shoulder: Vector2, wrist: Vector2, side: int, down_bias: float) -> Vector2:
	var reach_out: float = maxf(0.0, (wrist.x - shoulder.x) * float(side) - 20.0)
	var out_x: float = clampf(16.0 + reach_out * 0.52, 14.0, 44.0)
	var table_y: float = clampf(shoulder.y + 4.5 + maxf(0.0, wrist.y - 89.0) * 0.14, float(EDGE - 6), float(EDGE - 2))
	var table_ctrl := Vector2(shoulder.x + float(side) * out_x, table_y)
	var raised_ctrl := Vector2(shoulder.x + float(side) * 20.0, float(EDGE - 1))
	return table_ctrl.lerp(raised_ctrl, clampf(down_bias, 0.0, 1.0))


## Puño de latón ajustado al ancho de la manga, orientado perpendicular al antebrazo.
static func _cuff(img: Image, wrist: Vector2, fore_dir: Vector2) -> void:
	var perp := Vector2(-fore_dir.y, fore_dir.x)
	var back: Vector2 = wrist - fore_dir * 1.7
	var front: Vector2 = wrist + fore_dir * 1.2
	_flat_seg(img, back - perp * 4.3, back + perp * 4.3, 1.1, NpcArt.COAT[0])
	var brass_ramp: Array[Color] = [NpcArt.BRASS_D, NpcArt.BRASS_D, NpcArt.BRASS, NpcArt.BRASS_L]
	_shaded_seg(img, wrist - perp * 4.4, wrist + perp * 4.4, 1.8, 1.8, brass_ramp, false)
	_flat_seg(img, front - perp * 3.5, front + perp * 3.5, 0.85, NpcArt.INK)
	var stud: Vector2 = wrist - perp * 1.7 - fore_dir * 0.2
	NpcArt._p(img, roundi(stud.x), roundi(stud.y), Color("#fff3b8"))


## Dibuja la mano enguantada en coordenadas locales (fwd = hacia los dedos, med = hacia el pulgar en dorso).
static func _hand(img: Image, base: Vector2, fwd: Vector2, side: int, pose_id: String, cfg: Dictionary) -> void:
	# En dorso (palma abajo), el pulgar queda hacia el interior del cuerpo: med = Vector2(-fwd.y, fwd.x) * side
	var med := Vector2(-fwd.y, fwd.x) * float(side)
	var tap: int = int(cfg.get("tap", 0))
	var blend: float = float(cfg.get("blend", 0.0))
	var card_t: float = float(cfg.get("card_t", -1.0))
	var flip_card: float = float(cfg.get("flip_card", -1.0))

	match pose_id:
		"deck":
			_hand_deck(img, base, fwd, med)
		"pinch":
			_hand_pinch(img, base, fwd, med, card_t)
		"flick":
			_hand_flick(img, base, fwd, med, blend)
		"reach":
			_hand_reach(img, base, fwd, med)
		"flip_grab":
			_hand_flip_grab(img, base, fwd, med, blend, flip_card)
		"flip_turn":
			_hand_flip_turn(img, base, fwd, med, blend, flip_card)
		"tap":
			_hand_rest(img, base, fwd, med, tap, 0.0)
		"rap":
			_hand_rap(img, base, fwd, med, blend)
		"push":
			_hand_push(img, base, fwd, med, blend)
		"gather":
			_hand_gather(img, base, fwd, med, blend)
		"rub":
			_hand_rub(img, base, fwd, med, blend, side)
		"talk":
			_hand_talk(img, base, fwd, med, blend)
		"shock":
			_hand_shock(img, base, fwd, med)
		"shrug":
			_hand_shrug(img, base, fwd, med)
		_:
			_hand_rest(img, base, fwd, med, 0, 0.0)


## Mano en reposo sobre la mesa (dorso arriba en espejo): palma +1-2 px, nudillos claros, pulgar separado y 4 dedos con huecos.
static func _hand_rest(img: Image, base: Vector2, fwd: Vector2, med: Vector2, tap: int, lift: float) -> void:
	_palm_dorsal(img, base, fwd, med, 5.4, 6.6)
	# Pulgar robusto claramente separado del índice con hueco visible
	var th0: Vector2 = base + fwd * 2.2 + med * 4.3
	var th1: Vector2 = base + fwd * 5.6 + med * 8.0
	var th2: Vector2 = base + fwd * 9.0 + med * 8.8
	_finger(img, th0, th1, th2, 1.70, 1.38, 1.12, true)
	# Cuatro dedos bien separados y escalonados (índice, corazón, anular, meñique)
	var offsets: Array[float] = [3.6, 1.2, -1.3, -3.8]
	var lengths: Array[float] = [6.6, 7.8, 6.8, 5.2]
	var splays: Array[float] = [0.9, 0.1, -0.7, -1.8]
	for k: int in range(4):
		var raised: bool = tap == k + 1
		var u: float = offsets[k]
		var fl: float = lengths[k] * (0.72 if raised else 1.0)
		var kn: Vector2 = base + fwd * 6.4 + med * u
		var mid: Vector2 = kn + fwd * (fl * 0.50) + med * (splays[k] * 0.48) - (Vector2(0.0, 2.8) if raised else Vector2.ZERO)
		var tip: Vector2 = kn + fwd * fl + med * splays[k] - (Vector2(0.0, 3.8) if raised else Vector2.ZERO)
		if raised:
			var sh: Vector2 = kn + fwd * (lengths[k] + 0.5) + med * splays[k]
			NpcArt._p(img, roundi(sh.x), roundi(sh.y), GLOVE_DARK)
			NpcArt._p(img, roundi(sh.x) + 1, roundi(sh.y), GLOVE_DARK)
		_finger(img, kn, mid, tip, 1.34, 1.18, 1.04, raised)
	# Surcos limpios solo en las comisuras entre dedos + brillos de nudillos en el dorso
	for k: int in range(3):
		var u_mid: float = (offsets[k] + offsets[k + 1]) * 0.5
		var s0: Vector2 = base + fwd * 6.6 + med * u_mid
		var s1: Vector2 = base + fwd * 9.8 + med * u_mid
		_crease(img, s0, s1)
	for u_k: float in [3.4, 1.1, -1.3, -3.6]:
		var kp: Vector2 = base + fwd * 5.8 + med * u_k
		NpcArt._p(img, roundi(kp.x), roundi(kp.y), GLOVE_SPEC if lift > 0.0 else GLOVE[2])


## Golpeando la mesa (watch): dedos arqueados listos para dar el toque y posarse planos.
static func _hand_rap(img: Image, base: Vector2, fwd: Vector2, med: Vector2, blend: float) -> void:
	_palm_dorsal(img, base, fwd, med, 5.4, 6.2 - blend * 0.6)
	var th0: Vector2 = base + fwd * 2.2 + med * 4.3
	var th1: Vector2 = base + fwd * 5.4 + med * 7.8
	var th2: Vector2 = base + fwd * 8.6 + med * 8.4
	_finger(img, th0, th1, th2, 1.68, 1.34, 1.10, true)
	var offsets: Array[float] = [3.6, 1.2, -1.3, -3.8]
	var lengths: Array[float] = [6.3, 7.4, 6.5, 4.9]
	var splays: Array[float] = [0.8, 0.1, -0.6, -1.6]
	for k: int in range(4):
		var u: float = offsets[k]
		var fl: float = lengths[k] * (1.0 - 0.30 * blend)
		var kn: Vector2 = base + fwd * (6.2 - 0.5 * blend) + med * u
		var mid: Vector2 = kn + fwd * (fl * 0.52) + med * (splays[k] * 0.45) - Vector2(0.0, 2.2 * blend)
		var tip: Vector2 = kn + fwd * fl + med * splays[k] + Vector2(0.0, 0.6 * blend)
		_finger(img, kn, mid, tip, 1.32, 1.16, 1.02, blend > 0.4)
	for k: int in range(3):
		var u_mid: float = (offsets[k] + offsets[k + 1]) * 0.5
		_crease(img, base + fwd * 6.4 + med * u_mid, base + fwd * 9.0 + med * u_mid)


## Mano extendiéndose hacia el zapato o hacia una carta (dedos ligeramente abiertos).
static func _hand_reach(img: Image, base: Vector2, fwd: Vector2, med: Vector2) -> void:
	_palm_dorsal(img, base, fwd, med, 4.7, 5.8)
	var th0: Vector2 = base + fwd * 2.2 + med * 3.6
	var th1: Vector2 = base + fwd * 5.4 + med * 7.0
	var th2: Vector2 = base + fwd * 8.6 + med * 7.8
	_finger(img, th0, th1, th2, 1.60, 1.26, 1.04, true)
	var offsets: Array[float] = [3.0, 1.0, -1.2, -3.3]
	var lengths: Array[float] = [6.2, 7.2, 6.3, 4.8]
	var splays: Array[float] = [1.0, 0.2, -0.6, -1.6]
	for k: int in range(4):
		var u: float = offsets[k]
		var kn: Vector2 = base + fwd * 5.6 + med * u
		var mid: Vector2 = kn + fwd * (lengths[k] * 0.52) + med * (splays[k] * 0.45)
		var tip: Vector2 = kn + fwd * lengths[k] + med * splays[k]
		_finger(img, kn, mid, tip, 1.30, 1.14, 1.0, false)
	for k: int in range(3):
		var u_mid: float = (offsets[k] + offsets[k + 1]) * 0.5
		_crease(img, base + fwd * 5.8 + med * u_mid, base + fwd * 8.2 + med * u_mid)


## Sujetando el mazo en el zapato: pulgar claramente ENCIMA de las cartas y 4 dedos curvados POR DEBAJO.
static func _hand_deck(img: Image, base: Vector2, fwd: Vector2, med: Vector2) -> void:
	var up: Vector2 = -med # cara superior del mazo
	var down: Vector2 = med # cara inferior del mazo
	# 1. Palma de canto sujetando el costado del mazo
	_palm_dorsal(img, base, fwd, up * 0.2, 4.5, 5.8)
	# 2. Cuatro dedos claramente visibles POR DEBAJO agarrando la base del mazo
	for k: int in range(4):
		var step: float = float(k) * 1.4
		var f0: Vector2 = base + fwd * (4.2 + step * 0.45) + down * (1.8 + float(k) * 0.85)
		var f1: Vector2 = base + fwd * (8.4 + step * 0.55) + down * (4.8 + float(k) * 0.85)
		var f2: Vector2 = base + fwd * (11.8 + step * 0.45) + down * (3.8 + float(k) * 0.75)
		_finger_shadowed(img, f0, f1, f2, 1.32, 1.16, 1.02)
		if k > 0:
			_crease(img, f0 - down * 0.9, f1 - down * 0.9)
	# 3. Canto de la carta superior asomando entre los dedos inferiores y el pulgar superior
	var card_p: Vector2 = base + fwd * 8.2 + down * 0.2
	_mini_card(img, card_p, fwd, 0.15)
	# 4. Pulgar grueso y nítido ENCIMA del mazo presionando la carta superior
	var th0: Vector2 = base + fwd * 2.0 + up * 3.0
	var th1: Vector2 = base + fwd * 6.8 + up * 4.6
	var th2: Vector2 = base + fwd * 12.2 + up * 2.0
	_crease(img, th1 + down * 1.4, th2 + down * 1.4)
	_finger(img, th0, th1, th2, 1.75, 1.40, 1.12, true)


## Pellizcando y deslizando la carta al repartir: dedos de soporte debajo, carta en medio, pulgar e índice encima.
static func _hand_pinch(img: Image, base: Vector2, fwd: Vector2, med: Vector2, card_t: float) -> void:
	var slide: float = clampf(card_t, 0.0, 1.0)
	# 1. Dedos inferiores (corazón, anular, meñique) visibles por debajo sosteniendo el naipe
	for k: int in range(3):
		var u: float = -0.2 - float(k) * 2.0
		var kn: Vector2 = base + fwd * 5.2 + med * u
		var mid: Vector2 = kn + fwd * 4.4 + med * (0.6 - float(k) * 0.35)
		var tip: Vector2 = kn + fwd * (7.2 - float(k) * 0.7) + med * (1.8 - float(k) * 0.25)
		_finger_shadowed(img, kn, mid, tip, 1.28, 1.12, 0.98)
	# 2. Palma inclinada en el gesto de arrastre
	_palm_dorsal(img, base, fwd, med, 4.6, 5.6)
	# 3. Carta saliendo DE ENTRE LOS DEDOS, deslizando hacia adelante-izquierda según card_t
	var card_dir: Vector2 = (fwd * 0.65 + med * 0.75).normalized()
	var card_anchor: Vector2 = base + fwd * (7.0 + 2.4 * slide) + med * (2.6 + 3.2 * slide)
	_mini_card(img, card_anchor, card_dir, slide)
	# 4. Dedo índice curvado encima del canto exterior de la carta (con sombra breve sobre el naipe)
	var ix0: Vector2 = base + fwd * 5.4 + med * 1.4
	var ix1: Vector2 = base + fwd * 8.4 + med * 1.8
	var ix2: Vector2 = base + fwd * 10.6 + med * 3.0
	_crease(img, ix1 + fwd * 0.4 + med * 1.0, ix2 + fwd * 0.4 + med * 1.0)
	_finger(img, ix0, ix1, ix2, 1.32, 1.14, 1.0, true)
	# 5. Pulgar claramente separado pellizcando el borde superior-interior de la carta
	var th0: Vector2 = base + fwd * 1.8 + med * 3.8
	var th1: Vector2 = base + fwd * 4.8 + med * 7.2
	var th2: Vector2 = base + fwd * 8.0 + med * 6.8
	_crease(img, th1 + fwd * 1.2, th2 + fwd * 1.2)
	_finger(img, th0, th1, th2, 1.68, 1.34, 1.08, true)


## Instante tras soltar la carta: pulgar e índice abiertos en chasquido de seguimiento.
static func _hand_flick(img: Image, base: Vector2, fwd: Vector2, med: Vector2, blend: float) -> void:
	_palm_dorsal(img, base, fwd, med, 4.7, 5.8)
	var th0: Vector2 = base + fwd * 2.0 + med * 3.8
	var th1: Vector2 = base + fwd * 4.6 + med * (7.4 + 1.2 * blend)
	var th2: Vector2 = base + fwd * 7.4 + med * (8.8 + 1.2 * blend)
	_finger(img, th0, th1, th2, 1.62, 1.28, 1.05, true)
	var offsets: Array[float] = [3.1, 1.0, -1.2, -3.3]
	var lengths: Array[float] = [7.0, 7.4, 5.6, 4.2]
	var splays: Array[float] = [1.8 * blend + 0.6, 0.5 * blend, -0.7, -1.7]
	for k: int in range(4):
		var u: float = offsets[k]
		var kn: Vector2 = base + fwd * 5.6 + med * u
		var mid: Vector2 = kn + fwd * (lengths[k] * 0.52) + med * (splays[k] * 0.5)
		var tip: Vector2 = kn + fwd * lengths[k] + med * splays[k]
		_finger(img, kn, mid, tip, 1.30, 1.14, 1.0, k == 0)
	for k: int in range(3):
		var u_mid: float = (offsets[k] + offsets[k + 1]) * 0.5
		_crease(img, base + fwd * 5.8 + med * u_mid, base + fwd * 8.2 + med * u_mid)


## Enganchando la esquina de su carta tapada antes de voltearla (mano izquierda).
static func _hand_flip_grab(img: Image, base: Vector2, fwd: Vector2, med: Vector2, blend: float, flip_card: float) -> void:
	for k: int in range(3):
		var u: float = -0.2 - float(k) * 1.9
		var kn: Vector2 = base + fwd * 5.2 + med * u
		var mid: Vector2 = kn + fwd * 4.2 + med * 0.5
		var tip: Vector2 = kn + fwd * (6.6 - float(k) * 0.7) + med * 1.4
		_finger_shadowed(img, kn, mid, tip, 1.28, 1.10, 0.96)
	_palm_dorsal(img, base, fwd, med, 4.6, 5.8)
	if flip_card >= 0.0:
		var edge_p: Vector2 = base + fwd * (8.4 - 1.4 * blend) + med * 2.4
		_mini_card(img, edge_p, (fwd + med * 0.55).normalized(), 0.35)
	var ix0: Vector2 = base + fwd * 5.4 + med * 1.8
	var ix1: Vector2 = base + fwd * 8.6 + med * 2.4
	var ix2: Vector2 = base + fwd * (10.6 - 0.8 * blend) + med * 3.6
	_finger(img, ix0, ix1, ix2, 1.30, 1.14, 1.0, true)
	var th0: Vector2 = base + fwd * 2.0 + med * 3.8
	var th1: Vector2 = base + fwd * 5.0 + med * 7.0
	var th2: Vector2 = base + fwd * (8.0 - 0.8 * blend) + med * 6.8
	_finger(img, th0, th1, th2, 1.64, 1.30, 1.06, true)


## Girando la muñeca (palma medio vuelta hacia arriba) al voltear su carta tapada.
static func _hand_flip_turn(img: Image, base: Vector2, fwd: Vector2, med: Vector2, blend: float, flip_card: float) -> void:
	var th_side: Vector2 = -med
	_palm_palmar(img, base, fwd, th_side, 4.9, 5.8)
	var th0: Vector2 = base + fwd * 2.0 + th_side * 3.8
	var th1: Vector2 = base + fwd * 5.0 + th_side * (7.2 + blend)
	var th2: Vector2 = base + fwd * 8.0 + th_side * (8.0 + blend)
	_finger(img, th0, th1, th2, 1.64, 1.30, 1.06, true)
	var offsets: Array[float] = [3.1, 1.0, -1.2, -3.4]
	var lengths: Array[float] = [5.6, 6.4, 5.6, 4.4]
	for k: int in range(4):
		var u: float = offsets[k]
		var kn: Vector2 = base + fwd * 5.6 + th_side * u
		var mid: Vector2 = kn + fwd * (lengths[k] * 0.56) - Vector2(0.0, 1.0 * blend)
		var tip: Vector2 = kn + fwd * (lengths[k] * 0.90) - th_side * 0.4 - Vector2(0.0, 1.6 * blend)
		_finger(img, kn, mid, tip, 1.30, 1.14, 1.0, k < 2)
	for k: int in range(3):
		var u_mid: float = (offsets[k] + offsets[k + 1]) * 0.5
		_crease(img, base + fwd * 5.8 + th_side * u_mid, base + fwd * 8.2 + th_side * u_mid)
	if flip_card >= 0.0:
		# Carta girando de canto justo en la punta de los dedos
		var cp: Vector2 = base + fwd * 9.8 - th_side * 0.8
		var cdir: Vector2 = (fwd * 0.25 - th_side * 0.97).normalized()
		_flat_seg(img, cp - cdir * 6.5, cp + cdir * 6.5, 2.4, NpcArt.INK)
		_flat_seg(img, cp - cdir * 5.8, cp + cdir * 5.8, 1.6, CardArt.PAPER[2])
		_flat_seg(img, cp - cdir * 4.5, cp + cdir * 4.5, 0.9, CardArt.PAPER[3])


## Empujando fichas hacia el jugador (pays): mano arqueada apoyada en el borde trasero de la ficha.
static func _hand_push(img: Image, base: Vector2, fwd: Vector2, med: Vector2, blend: float) -> void:
	_palm_dorsal(img, base, fwd, med, 4.9, 5.6)
	var th0: Vector2 = base + fwd * 2.0 + med * 3.8
	var th1: Vector2 = base + fwd * 4.8 + med * 7.2
	var th2: Vector2 = base + fwd * 7.8 + med * 7.8
	_finger(img, th0, th1, th2, 1.64, 1.30, 1.06, true)
	var offsets: Array[float] = [3.1, 1.0, -1.2, -3.3]
	var lengths: Array[float] = [5.2, 6.0, 5.3, 4.1]
	for k: int in range(4):
		var u: float = offsets[k]
		var kn: Vector2 = base + fwd * 5.5 + med * u
		var mid: Vector2 = kn + fwd * (lengths[k] * 0.55) + med * (0.4 if k < 2 else -0.4)
		var tip: Vector2 = kn + fwd * (lengths[k] * (0.94 + 0.06 * blend)) + med * (0.8 if k == 0 else -0.5)
		_finger(img, kn, mid, tip, 1.30, 1.14, 1.0, k < 2)
	for k: int in range(3):
		var u_mid: float = (offsets[k] + offsets[k + 1]) * 0.5
		_crease(img, base + fwd * 5.7 + med * u_mid, base + fwd * 8.0 + med * u_mid)


## Recogiendo fichas/cartas hacia sí (gloat): manos ahuecadas con dedos curvos barriendo hacia el centro.
static func _hand_gather(img: Image, base: Vector2, fwd: Vector2, med: Vector2, blend: float) -> void:
	_palm_dorsal(img, base, fwd, med * 0.7, 4.5, 5.8)
	# Pulgar arriba/interior cerrando el barrido
	var th0: Vector2 = base + fwd * 1.8 + med * 3.6
	var th1: Vector2 = base + fwd * 4.8 + med * 6.8
	var th2: Vector2 = base + fwd * 8.4 + med * 6.0
	_finger(img, th0, th1, th2, 1.64, 1.30, 1.06, true)
	# Cuatro dedos en rastrillo curvados hacia el interior (+med) con puntas claras y separadas
	var offsets: Array[float] = [2.7, 0.7, -1.3, -3.3]
	var lengths: Array[float] = [5.8, 6.6, 5.9, 4.6]
	var hook: float = 2.6 + 1.5 * blend
	for k: int in range(4):
		var u: float = offsets[k]
		var kn: Vector2 = base + fwd * 5.5 + med * u
		var mid: Vector2 = kn + fwd * (lengths[k] * 0.58) + med * (hook * 0.45)
		var tip: Vector2 = kn + fwd * (lengths[k] * 0.85) + med * hook
		_finger(img, kn, mid, tip, 1.28, 1.12, 0.98, k == 0)
	for k: int in range(3):
		var u_mid: float = (offsets[k] + offsets[k + 1]) * 0.5
		_crease(img, base + fwd * 5.8 + med * u_mid, base + fwd * 8.2 + med * (u_mid + hook * 0.35))


## Frotándose las manos con malicia (gloat): dos manos claramente separadas, pulgares arriba y dedos cruzados.
static func _hand_rub(img: Image, base: Vector2, fwd: Vector2, med: Vector2, blend: float, side: int) -> void:
	var up: Vector2 = -med
	# La mano derecha (que se dibuja segunda) lleva un borde oscuro suave detrás para no fundirse con la izquierda
	if side == 1:
		_flat_seg(img, base + fwd * 1.5, base + fwd * 8.5, 4.8, NpcArt.INK)
	_palm_dorsal(img, base, fwd, up * 0.15, 4.3, 5.4)
	# Pulgar bien separado arriba
	var th0: Vector2 = base + fwd * 1.8 + up * 3.0
	var th1: Vector2 = base + fwd * 5.2 + up * (5.2 + 0.8 * blend)
	var th2: Vector2 = base + fwd * 8.6 + up * (4.0 + 0.8 * blend)
	_finger(img, th0, th1, th2, 1.58, 1.26, 1.02, true)
	# Cuatro dedos en abanico cerrado hacia el encuentro
	var vs: Array[float] = [2.5, 0.7, -1.2, -3.1]
	for k: int in range(4):
		var v: float = vs[k]
		var fl: float = 5.4 + 0.8 * blend - absf(float(k) - 1.2) * 0.45
		var kn: Vector2 = base + fwd * 5.2 + up * v
		var mid: Vector2 = kn + fwd * (fl * 0.55)
		var tip: Vector2 = kn + fwd * fl
		_finger(img, kn, mid, tip, 1.26, 1.10, 0.98, k == 0)
	for k: int in range(3):
		var v_mid: float = (vs[k] + vs[k + 1]) * 0.5
		_crease(img, base + fwd * 5.4 + up * v_mid, base + fwd * 7.8 + up * v_mid)


## Gesto de mercader al hablar (talk): mano alzada por encima del puño, pulgar e índice explicando.
static func _hand_talk(img: Image, base: Vector2, fwd: Vector2, med: Vector2, blend: float) -> void:
	# fwd apunta arriba-izquierda; -med apunta hacia dentro (hacia la cara de Bibb)
	var th_side: Vector2 = -med
	_palm_palmar(img, base, fwd, th_side, 4.5, 5.5)
	# Anular y meñique suavemente recogidos
	for k: int in [2, 3]:
		var u: float = 1.4 - float(k) * 1.8
		var kn: Vector2 = base + fwd * 5.0 + th_side * u
		var mid: Vector2 = kn + fwd * 2.8 - th_side * 0.4
		var tip: Vector2 = kn + fwd * 4.2 + th_side * 0.6
		_finger_shadowed(img, kn, mid, tip, 1.24, 1.08, 0.94)
	# Corazón e índice extendidos hacia arriba
	for k: int in [1, 0]:
		var u: float = 2.8 - float(k) * 2.0
		var fl: float = (6.0 if k == 0 else 6.5) + 0.8 * blend
		var kn: Vector2 = base + fwd * 5.2 + th_side * u
		var mid: Vector2 = kn + fwd * (fl * 0.54) + th_side * (0.4 * float(1 - k))
		var tip: Vector2 = kn + fwd * fl + th_side * (0.8 if k == 0 else 0.1)
		_finger(img, kn, mid, tip, 1.28, 1.12, 0.98, k == 0)
	_crease(img, base + fwd * 5.4 + th_side * 1.8, base + fwd * 7.8 + th_side * 1.8)
	# Pulgar separado en gesto elocuente
	var th0: Vector2 = base + fwd * 2.0 + th_side * 3.4
	var th1: Vector2 = base + fwd * 4.8 + th_side * (6.8 + 0.8 * blend)
	var th2: Vector2 = base + fwd * 7.8 + th_side * (6.4 + 0.6 * blend)
	_finger(img, th0, th1, th2, 1.60, 1.28, 1.04, true)


## Sobresalto (shock): palmas abiertas hacia el jugador, pulgares hacia dentro, dedos en abanico arriba.
static func _hand_shock(img: Image, base: Vector2, fwd: Vector2, med: Vector2) -> void:
	var th_side: Vector2 = -med
	_palm_palmar(img, base, fwd, th_side, 5.0, 6.0)
	var th0: Vector2 = base + fwd * 2.2 + th_side * 3.8
	var th1: Vector2 = base + fwd * 5.0 + th_side * 7.4
	var th2: Vector2 = base + fwd * 8.2 + th_side * 8.4
	_finger(img, th0, th1, th2, 1.64, 1.30, 1.06, true)
	var offsets: Array[float] = [3.1, 1.0, -1.2, -3.4]
	var lengths: Array[float] = [6.4, 7.4, 6.5, 5.0]
	var splays: Array[float] = [2.0, 0.4, -1.1, -2.5]
	for k: int in range(4):
		var u: float = offsets[k]
		var kn: Vector2 = base + fwd * 5.8 + th_side * u
		var mid: Vector2 = kn + fwd * (lengths[k] * 0.52) + th_side * (splays[k] * 0.48)
		var tip: Vector2 = kn + fwd * lengths[k] + th_side * splays[k]
		_finger(img, kn, mid, tip, 1.32, 1.15, 1.02, k < 2)
	for k: int in range(3):
		var u_mid: float = (offsets[k] + offsets[k + 1]) * 0.5
		_crease(img, base + fwd * 5.9 + th_side * u_mid, base + fwd * 7.6 + th_side * u_mid)


## Encogerse de hombros (shrug): palmas abiertas hacia arriba-fuera, pulgares hacia arriba-exterior.
static func _hand_shrug(img: Image, base: Vector2, fwd: Vector2, med: Vector2) -> void:
	var th_side: Vector2 = -med
	_palm_palmar(img, base, fwd, th_side, 4.9, 5.8)
	var th0: Vector2 = base + fwd * 2.0 + th_side * 3.8
	var th1: Vector2 = base + fwd * 4.8 + th_side * 7.4
	var th2: Vector2 = base + fwd * 7.4 + th_side * 8.4
	_finger(img, th0, th1, th2, 1.62, 1.28, 1.05, true)
	var offsets: Array[float] = [3.0, 1.0, -1.2, -3.3]
	var lengths: Array[float] = [5.8, 6.8, 6.0, 4.6]
	var splays: Array[float] = [1.4, 0.3, -0.8, -2.0]
	for k: int in range(4):
		var u: float = offsets[k]
		var kn: Vector2 = base + fwd * 5.6 + th_side * u
		var mid: Vector2 = kn + fwd * (lengths[k] * 0.54) + th_side * (splays[k] * 0.48)
		var tip: Vector2 = kn + fwd * lengths[k] + th_side * splays[k] + Vector2(0.0, -0.8)
		_finger(img, kn, mid, tip, 1.30, 1.14, 1.0, k < 2)
	for k: int in range(3):
		var u_mid: float = (offsets[k] + offsets[k + 1]) * 0.5
		_crease(img, base + fwd * 5.8 + th_side * u_mid, base + fwd * 7.8 + th_side * u_mid)


# --- Primitivas anatómicas nítidas -----------------------------------------------------------

## Palma vista por el dorso: convexa, paleta malva fiel a Bibb, línea de nudillos marcada y sin sombra de palma.
static func _palm_dorsal(img: Image, base: Vector2, fwd: Vector2, med: Vector2, half_w: float, length: float) -> void:
	var ramp: Array[Color] = [GLOVE[0], GLOVE_MID_D, GLOVE[1], GLOVE[2]]
	_shaded_seg(img, base + fwd * 0.8, base + fwd * (length - 0.4), half_w * 0.80, half_w, ramp, false)
	_shaded_seg(img, base + fwd * (length - 0.5) - med * (half_w * 0.58), base + fwd * (length - 0.3) + med * (half_w * 0.60), 2.2, 2.3, ramp, false)
	_shaded_seg(img, base + fwd * 1.4 + med * 1.6, base + fwd * 3.5 + med * (half_w * 0.78), 2.2, 2.0, ramp, false)
	# Relieve suave del dorso (tendones metacarpianos convexos: distingue el dorso de la palma)
	var back_hl: Vector2 = base + fwd * (length * 0.52)
	PixelBrush.disc(img, roundf(back_hl.x), roundf(back_hl.y), 2.4, 1.8, GLOVE[1])
	var ridge_a: Vector2 = base + fwd * (length * 0.35) + med * 1.0
	var ridge_b: Vector2 = base + fwd * (length * 0.72) + med * 1.0
	_flat_seg(img, ridge_a, ridge_b, 0.7, GLOVE[2])


## Palma vista por delante/arriba: contorno redondeado con hueco central sombreado y pliegue limpio.
static func _palm_palmar(img: Image, base: Vector2, fwd: Vector2, th_side: Vector2, half_w: float, length: float) -> void:
	var ramp: Array[Color] = [GLOVE[0], GLOVE_MID_D, GLOVE[1], GLOVE[2]]
	_shaded_seg(img, base + fwd * 0.8, base + fwd * (length - 0.4), half_w * 0.84, half_w, ramp, false)
	_shaded_seg(img, base + fwd * (length - 0.5) - th_side * (half_w * 0.55), base + fwd * (length - 0.3) + th_side * (half_w * 0.58), 2.0, 2.1, ramp, false)
	_shaded_seg(img, base + fwd * 1.6 + th_side * 1.8, base + fwd * 3.8 + th_side * (half_w * 0.78), 2.3, 2.0, ramp, false)
	var hollow: Vector2 = base + fwd * (length * 0.55) - th_side * 0.5
	PixelBrush.disc(img, roundf(hollow.x), roundf(hollow.y), 2.2, 1.9, GLOVE_MID_D)
	_crease(img, base + fwd * (length * 0.66) + th_side * 1.4, base + fwd * (length * 0.56) - th_side * 2.4)


static func _finger(img: Image, a: Vector2, b: Vector2, c: Vector2, r0: float, r1: float, r2: float, bright: bool) -> void:
	var ramp: Array[Color] = [GLOVE[0], GLOVE_MID_D, GLOVE[1], GLOVE[2]]
	_shaded_seg(img, a, b, r0, r1, ramp, false)
	_shaded_seg(img, b, c, r1, r2, ramp, false)
	if bright:
		var hl: Vector2 = a.lerp(b, 0.5) + Vector2(-0.4, -0.5)
		NpcArt._p(img, roundi(hl.x), roundi(hl.y), GLOVE_SPEC)


static func _finger_shadowed(img: Image, a: Vector2, b: Vector2, c: Vector2, r0: float, r1: float, r2: float) -> void:
	var ramp: Array[Color] = [GLOVE_DARK, GLOVE[0], GLOVE[0], GLOVE_MID_D]
	_shaded_seg(img, a, b, r0, r1, ramp, false)
	_shaded_seg(img, b, c, r1, r2, ramp, false)


static func _crease(img: Image, a: Vector2, b: Vector2) -> void:
	var d: Vector2 = b - a
	var n: int = maxi(1, int(ceilf(maxf(absf(d.x), absf(d.y)))))
	for i: int in range(n + 1):
		var p: Vector2 = a + d * (float(i) / float(n))
		NpcArt._p(img, roundi(p.x), roundi(p.y), GLOVE_DARK)


static func _flat_seg(img: Image, a: Vector2, b: Vector2, r: float, col: Color) -> void:
	var ab: Vector2 = b - a
	var len_sq: float = maxf(0.0001, ab.length_squared())
	var x0: int = maxi(0, floori(minf(a.x, b.x) - r - 1.0))
	var x1: int = mini(img.get_width() - 1, ceili(maxf(a.x, b.x) + r + 1.0))
	var y0: int = maxi(0, floori(minf(a.y, b.y) - r - 1.0))
	var y1: int = mini(img.get_height() - 1, ceili(maxf(a.y, b.y) + r + 1.0))
	var r_sq: float = r * r
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var p := Vector2(float(x), float(y))
			var t: float = clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
			if p.distance_squared_to(a + ab * t) <= r_sq:
				img.set_pixel(x, y, col)


## Cápsula cónica con sombreado cilíndrico 3D coherente con la luz superior-izquierda de Bibb.
static func _shaded_seg(img: Image, a: Vector2, b: Vector2, r0: float, r1: float, ramp: Array[Color], dither: bool) -> void:
	var ab: Vector2 = b - a
	var seg_len: float = maxf(0.001, ab.length())
	var len_sq: float = seg_len * seg_len
	var r_max: float = maxf(r0, r1)
	var x0: int = maxi(0, floori(minf(a.x, b.x) - r_max - 1.0))
	var x1: int = mini(img.get_width() - 1, ceili(maxf(a.x, b.x) + r_max + 1.0))
	var y0: int = maxi(0, floori(minf(a.y, b.y) - r_max - 1.0))
	var y1: int = mini(img.get_height() - 1, ceili(maxf(a.y, b.y) + r_max + 1.0))
	var last: int = ramp.size() - 1
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var p := Vector2(float(x), float(y))
			var t: float = clampf((p - a).dot(ab) / len_sq, 0.0, 1.0)
			var c: Vector2 = a + ab * t
			var r: float = lerpf(r0, r1, t)
			var off: Vector2 = p - c
			var d_sq: float = off.length_squared()
			if d_sq > r * r:
				continue
			var inv_r: float = 1.0 / maxf(0.5, r)
			var nx: float = off.x * inv_r
			var ny: float = off.y * inv_r
			var nz: float = sqrt(maxf(0.0, 1.0 - d_sq * inv_r * inv_r))
			var ndl: float = nx * LIGHT_DIR.x + ny * LIGHT_DIR.y + nz * LIGHT_DIR.z
			var shade: float = clampf(0.28 + ndl * 0.56, 0.0, 0.999)
			var col: Color
			if dither:
				col = NpcArt._tone(ramp, shade, x, y)
			else:
				col = ramp[mini(last, int(shade * float(ramp.size())))]
			img.set_pixel(x, y, col)


## Carta en perspectiva saliendo de entre los dedos al repartir o voltear (tamaño cercano al naipe en vuelo).
static func _mini_card(img: Image, anchor: Vector2, dir: Vector2, progress: float) -> void:
	var u: Vector2 = dir.normalized()
	var v := Vector2(-u.y, u.x)
	# Crece hasta ~20x28 px al soltar, enlazando sin salto con el naipe de 34x48 que despega en 0.62x
	var half_l: float = lerpf(8.5, 13.5, progress)
	var half_w: float = lerpf(6.0, 9.5, progress)
	var center: Vector2 = anchor + u * (half_l * 0.48)
	var bound: float = half_l + half_w + 2.0
	var x0: int = maxi(0, floori(center.x - bound))
	var x1: int = mini(img.get_width() - 1, ceili(center.x + bound))
	var y0: int = maxi(0, floori(center.y - bound))
	var y1: int = mini(img.get_height() - 1, ceili(center.y + bound))
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var d := Vector2(float(x) - center.x, float(y) - center.y)
			var du: float = absf(d.dot(u))
			var dv: float = absf(d.dot(v))
			if du > half_l + 1.0 or dv > half_w + 1.0:
				continue
			if du > half_l or dv > half_w:
				img.set_pixel(x, y, NpcArt.INK)
			elif du > half_l - 1.6 or dv > half_w - 1.6:
				img.set_pixel(x, y, CardArt.PAPER[2] if d.y < 0.0 else CardArt.PAPER[1])
			elif du > half_l - 2.6 or dv > half_w - 2.6:
				img.set_pixel(x, y, CardArt.BRASS[1])
			elif du * du + dv * dv < 13.0:
				if du * du + dv * dv > 9.0:
					img.set_pixel(x, y, CardArt.BRASS[0])
				elif du < 1.8 and dv < 1.8:
					img.set_pixel(x, y, NpcArt.AMBER)
				else:
					img.set_pixel(x, y, Color("#241340"))
			else:
				img.set_pixel(x, y, Color("#3a1f63") if (x + y) % 4 != 0 else Color("#532c88"))
