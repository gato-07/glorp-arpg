class_name Stash
extends RefCounted
## Alijo del Bastión: TABS pestañas con la misma rejilla que la bolsa, guardado dentro de la partida del
## personaje (`GameState.stash`). Todo lo que entra o sale pasa por aquí; cada operación se valida
## entera antes de tocar nada. Una posición es Vector2i(caja, casilla): BAG es la bolsa y 0.. las pestañas.

const TABS: int = 3
const BAG: int = -1
const NOWHERE := Vector2i(-9, 0)
## Tope de fichas apartadas que se conservan (ver `aside`).
const MAX_ASIDE: int = 64
const MAX_LEVEL: int = 200

var tabs: Array[Inventory] = []
## Fichas del guardado que no se pudieron colocar (objeto que esta versión no conoce, casilla repetida
## sin hueco libre). Se vuelven a guardar tal cual y se reintentan en la siguiente carga.
var aside: Array[Dictionary] = []


func _init() -> void:
	for i: int in range(TABS):
		tabs.append(Inventory.new())


func box(bag: Inventory, which: int) -> Inventory:
	if which == BAG:
		return bag
	return tabs[which] if which >= 0 and which < tabs.size() else null


func item_at(bag: Inventory, at: Vector2i) -> ItemInstance:
	var b: Inventory = box(bag, at.x)
	return b.get_item(at.y) if b != null else null


func count() -> int:
	var n: int = 0
	for t: Inventory in tabs:
		n += Inventory.CAPACITY - t.count_free_slots()
	return n


# --- Mover ---

## Motivo por el que esa pieza no puede entrar en el alijo; "" si puede.
static func refuses(item: ItemInstance) -> String:
	return "Juan espera ese encargo: llévalo encima" if item != null and item.is_quest() else ""


## "" si se puede; si no, el motivo. qty < 0 o la pila entera mueve todo.
func why_not(bag: Inventory, from: Vector2i, to: Vector2i, qty: int = -1) -> String:
	var a: Inventory = box(bag, from.x)
	var b: Inventory = box(bag, to.x)
	var item: ItemInstance = item_at(bag, from)
	if a == null or b == null or item == null or from == to or qty == 0 or to.y < 0 or to.y >= Inventory.CAPACITY:
		return "Nada que mover"
	var other: ItemInstance = b.get_item(to.y)
	if GameState.reserved_of(item) > 0 or GameState.reserved_of(other) > 0:
		return "Está ofrecido en el trato"
	if to.x != BAG and refuses(item) != "":
		return refuses(item)
	if from.x != BAG and refuses(other) != "":
		return refuses(other)
	var part: bool = qty > 0 and qty < item.quantity
	if ItemMover.same_stack(item, other):
		if other.quantity >= other.base_data.max_stack and (part or item.quantity >= item.base_data.max_stack):
			return "La pila está llena"
	elif part and other != null:
		return "La parte de una pila necesita una casilla libre"
	return ""


## Mueve, apila o intercambia. Devuelve "" si se hizo; si no, el motivo y nada ha cambiado.
func move(bag: Inventory, from: Vector2i, to: Vector2i, qty: int = -1) -> String:
	var why: String = why_not(bag, from, to, qty)
	if why != "":
		return why
	var a: Inventory = box(bag, from.x)
	var b: Inventory = box(bag, to.x)
	var item: ItemInstance = a.get_item(from.y)
	var other: ItemInstance = b.get_item(to.y)
	var want: int = item.quantity if qty < 0 else mini(qty, item.quantity)
	if ItemMover.same_stack(item, other) and other.quantity < other.base_data.max_stack:
		var fits: int = mini(want, other.base_data.max_stack - other.quantity)
		other.quantity += fits
		item.quantity -= fits
		if item.quantity <= 0:
			a.set_item(from.y, null)
	elif want < item.quantity:
		b.set_item(to.y, item.duplicate_with_quantity(want))
		item.quantity -= want
	else:
		a.set_item(from.y, other)
		b.set_item(to.y, item)
	return ""


## Manda la pieza (o lo que quepa de la pila) a la otra caja, donde haya sitio. "" si pasó algo.
func send(bag: Inventory, from: Vector2i, which: int, qty: int = -1) -> String:
	var a: Inventory = box(bag, from.x)
	var b: Inventory = box(bag, which)
	var item: ItemInstance = item_at(bag, from)
	if item == null or b == null or a == b or qty == 0:
		return "Nada que mover"
	if GameState.reserved_of(item) > 0:
		return "Está ofrecido en el trato"
	if which != BAG and refuses(item) != "":
		return refuses(item)
	var want: int = mini(item.quantity if qty < 0 else mini(qty, item.quantity), _room(b, item))
	if want <= 0:
		return "Inventario lleno" if which == BAG else "Esta pestaña está llena"
	if want == item.quantity:
		a.set_item(from.y, null)
		if not b.add_item(item):
			a.set_item(from.y, item)
			return "No cabe"
	elif b.add_item(item.duplicate_with_quantity(want)):
		item.quantity -= want
	else:
		return "No cabe"
	return ""


static func _room(b: Inventory, item: ItemInstance) -> int:
	var most: int = maxi(1, item.base_data.max_stack)
	var room: int = 0
	for it: ItemInstance in b.slots:
		if it == null:
			room += most
		elif it.can_stack_with(item):
			room += most - it.quantity
	return room


## Ordena una pestaña, o la bolsa sin tocar el cinturón.
func sort(bag: Inventory, which: int) -> String:
	if which == BAG and not GameState.reserved.is_empty():
		return "No puedes ordenar con un trato abierto"
	var b: Inventory = box(bag, which)
	if b != null:
		b.sort_items(4 if which == BAG else 0)
	return ""


# --- Guardado ---

func to_dict() -> Dictionary:
	var out: Array = []
	for t: Inventory in tabs:
		var d: Dictionary = {}
		for i: int in range(Inventory.CAPACITY):
			var it: ItemInstance = t.get_item(i)
			if it != null:
				d[str(i)] = it.to_dict()
		out.append(d)
	return {"tabs": out, "aside": aside.duplicate(true)}


## Una partida sin alijo, o con uno ilegible, empieza con él vacío.
func load_dict(d: Dictionary) -> void:
	var homeless: Array[Dictionary] = []
	var saved: Array = d["tabs"] as Array if d.get("tabs") is Array else []
	for t: int in range(saved.size()):
		if not saved[t] is Dictionary:
			continue
		for key: Variant in saved[t] as Dictionary:
			var raw: Variant = (saved[t] as Dictionary)[key]
			if not _readable(raw):
				continue
			var at: int = int(str(key)) if str(key).is_valid_int() else -1
			var it: ItemInstance = _build(raw as Dictionary)
			if it != null and t < TABS and at >= 0 and at < Inventory.CAPACITY and tabs[t].get_item(at) == null:
				tabs[t].set_item(at, it)
			else:
				homeless.append(raw as Dictionary)
	for raw: Variant in d["aside"] as Array if d.get("aside") is Array else []:
		if _readable(raw):
			homeless.append(raw as Dictionary)
	for raw: Dictionary in homeless:
		var it: ItemInstance = _build(raw)
		if (it == null or not tabs.any(func(t: Inventory) -> bool: return t.add_item(it))) and aside.size() < MAX_ASIDE:
			aside.append(raw)


static func _build(raw: Dictionary) -> ItemInstance:
	var it: ItemInstance = ItemInstance.from_dict(raw)
	if it != null:
		it.rarity = clampi(it.rarity, 0, GameEnums.ItemRarity.size() - 1)
		it.item_level = clampi(it.item_level, 1, MAX_LEVEL)
	return it


# ItemInstance.from_dict da por buenos los tipos: aquí se miran antes.
static func _readable(raw: Variant) -> bool:
	if not raw is Dictionary or not (raw as Dictionary).get("id") is String:
		return false
	var d: Dictionary = raw
	for key: String in ["rarity", "level", "qty", "look", "v"]:
		if d.has(key) and not _is_num(d[key]):
			return false
	if not d.get("affixes", []) is Array:
		return false
	for a: Variant in d.get("affixes", []) as Array:
		if not a is Dictionary or not (a as Dictionary).get("bonuses", {}) is Dictionary or not _is_num((a as Dictionary).get("school", 0)):
			return false
		var prefix: Variant = (a as Dictionary).get("prefix", true)
		if not (prefix is bool or _is_num(prefix)) or not ((a as Dictionary).get("bonuses", {}) as Dictionary).values().all(_is_num):
			return false
	return true


static func _is_num(v: Variant) -> bool:
	return v is int or v is float and is_finite(v as float)
