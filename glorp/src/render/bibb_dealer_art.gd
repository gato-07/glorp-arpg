class_name BibbDealerArt
extends RefCounted
## Bibb de repartidor, de cintura para arriba: la capucha, los tres ojos, el embozo y Socio en su
## frasco son los de su retrato (NpcArt); aquí además tiene brazos y los usa.

const SIZE := Vector2i(264, 104)
## Centro del cuerpo y fila donde lo tapa la mesa; lo que baja de ahí son solo las manos.
const MID: int = 120
const EDGE: int = 78
const ANIMS: Dictionary = {
	"calm": {"frames": 16, "fps": 6.0, "loop": true},
	"talk": {"frames": 8, "fps": 9.0, "loop": true},
	"watch": {"frames": 12, "fps": 8.0, "loop": true}, # espera tu jugada
	"deal": {"frames": 8, "fps": 26.0, "loop": false}, # del zapato a la mesa
	"flip": {"frames": 7, "fps": 18.0, "loop": false}, # vuelve la tapada
	"pays": {"frames": 16, "fps": 9.0, "loop": false}, # ganas tú
	"gloat": {"frames": 16, "fps": 10.0, "loop": false}, # gana él
	"shock": {"frames": 18, "fps": 10.0, "loop": false}, # blackjack
	"shrug": {"frames": 14, "fps": 9.0, "loop": false}, # empate
}
const LEFT := Vector2(56.0, 89.0)
const RIGHT := Vector2(184.0, 89.0)
const SHOE := Vector2(238.0, 90.0)
const GLOVE: Array[Color] = [Color("#7a4569"), Color("#c479a8"), Color("#eba6cc")]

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
	}
	match anim:
		"calm":
			o["look"] = Vector2i([0, 0, 0, 0, 1, 1, 1, 1, 0, 0, -1, -1, -1, -1, 0, 0][fr], 0)
			o["blink"] = fr in [3, 9]
			o["hop"] = [0, 1, 2, 1][fr % 4] if fr >= 8 else 0
		"talk":
			o["puff"] = [0, 1, 2, 1, 0, 2, 1, 0][fr]
			o["breath"] = fr % 2
			o["right"] = RIGHT + Vector2(-4.0, -6.0 * absf(sin(ph)))
			o["blink"] = fr == 5
		"watch":
			o["look"] = Vector2i(0, 2)
			o["tap"] = [0, 1, 2, 3][fr % 4] if fr < 8 else 0
			o["blink"] = fr == 10
		"deal":
			var out: float = _hold(t, 0.0, 2.0, 3.0, 5.0)
			var toss: float = _hold(t, 3.0, 5.0, 6.0, 8.0)
			o["right"] = RIGHT.lerp(SHOE, out).lerp(Vector2(150.0, 96.0), toss)
			o["look"] = Vector2i(2 if out > 0.5 else 0, 1)
			o["card"] = fr >= 3 and fr <= 5
		"flip":
			o["left"] = LEFT.lerp(Vector2(112.0, 96.0), _hold(t, 0.0, 2.0, 4.0, 6.0))
			o["look"] = Vector2i(-1, 2)
		"pays":
			var give: float = _hold(t, 1.0, 5.0, 10.0, 15.0)
			o["right"] = RIGHT.lerp(Vector2(152.0, 99.0), give)
			o["head"] = Vector2i(roundi(-2.0 * give), roundi(give))
			o["look"] = Vector2i(1, 2)
			o["eye"] = 0 if fr >= 3 and fr <= 12 else 1
			o["hop"] = absi((fr % 6) - 3)
			o["coin"] = 0.0 if fr >= 3 and fr <= 9 else -1.0
		"gloat":
			var rub: float = _hold(t, 0.0, 3.0, 12.0, 15.0)
			var swing: float = 3.0 * sin(t * 1.6)
			o["left"] = LEFT.lerp(Vector2(108.0 + swing, 90.0 - swing * 0.5), rub)
			o["right"] = RIGHT.lerp(Vector2(131.0 - swing, 90.0 + swing * 0.5), rub)
			o["eye"] = 0
			o["puff"] = 1 + fr % 2
			o["breath"] = fr % 2
			o["look"] = Vector2i(0, 1)
		"shock":
			var up: float = _hold(t, 0.0, 2.0, 11.0, 17.0)
			o["left"] = LEFT.lerp(Vector2(46.0, 52.0 + float(fr % 2)), up)
			o["right"] = RIGHT.lerp(Vector2(196.0, 52.0 + float((fr + 1) % 2)), up)
			o["eye"] = 2 if fr <= 13 else 1
			o["head"] = Vector2i(0, roundi(-3.0 * up))
			o["hop"] = absi((fr % 8) - 4) * 2
		"shrug":
			var wide: float = _hold(t, 0.0, 3.0, 8.0, 13.0)
			o["left"] = LEFT.lerp(Vector2(42.0, 76.0), wide)
			o["right"] = RIGHT.lerp(Vector2(200.0, 76.0), wide)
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
	_arm(img, Vector2(84.0, float(66 + b)), o["left"] as Vector2, -1, 0)
	_arm(img, Vector2(156.0, float(66 + b)), o["right"] as Vector2, 1, int(o["tap"]))
	var palm: Vector2 = o["right"]
	if bool(o["card"]):
		NpcArt._r(img, int(palm.x) - 14, int(palm.y) - 6, 12, 9, CardArt.PAPER[2])
		NpcArt._r(img, int(palm.x) - 13, int(palm.y) - 5, 10, 7, Color("#3a1f63"))
	if float(o["coin"]) >= 0.0:
		img.blend_rect(CardArt._chip(3), Rect2i(Vector2i.ZERO, CardArt.CHIP), Vector2i(int(palm.x) - 24, int(palm.y) - 9))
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


## Manga en dos tramos con el codo hacia fuera, puño y guante. `tap`: dedo levantado (0 = ninguno).
static func _arm(img: Image, from: Vector2, hand: Vector2, side: int, tap: int) -> void:
	var elbow: Vector2 = from.lerp(hand, 0.5) + Vector2(float(side) * maxf(2.0, 14.0 - from.distance_to(hand) * 0.12), 3.0)
	for coat: Array in [[8.0, NpcArt.COAT[0], Vector2.ZERO], [7.0, NpcArt.COAT[2], Vector2.ZERO], [4.0, NpcArt.COAT[3], Vector2(-1.0, -2.0)]]:
		for k: int in range(25):
			var t: float = float(k) / 24.0
			var p: Vector2 = from.lerp(elbow, t).lerp(elbow.lerp(hand, t), t) + (coat[2] as Vector2)
			var r: float = float(coat[0]) * lerpf(1.0, 0.78, t)
			PixelBrush.disc(img, roundf(p.x), roundf(p.y), r, r, coat[1] as Color)
	var h: Vector2 = hand.round()
	PixelBrush.disc(img, h.x, h.y, 7.0, 6.0, NpcArt.BRASS) # puño
	PixelBrush.disc(img, h.x, h.y + 1.0, 6.0, 5.0, NpcArt.INK)
	PixelBrush.blob(img, h.x, h.y + 3.0, 6.4, 5.0, [GLOVE[0], GLOVE[1], GLOVE[1], GLOVE[2]])
	for k: int in range(4):
		var lift: int = 2 if tap == k + 1 else 0
		var fx: int = int(h.x) - 6 + k * 3
		NpcArt._r(img, fx, int(h.y) + 6 - lift, 2, 4, GLOVE[1])
		NpcArt._p(img, fx, int(h.y) + 6 - lift, GLOVE[2])
		NpcArt._p(img, fx + 2, int(h.y) + 7, GLOVE[0])
