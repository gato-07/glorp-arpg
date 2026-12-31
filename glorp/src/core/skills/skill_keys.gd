class_name SkillKeys
extends RefCounted
## Teclas de los doce huecos de habilidad y la opción «Barra extra». Son del equipo, no del personaje:
## viven en su propio archivo y aguantan que esté roto.
##
## Una tecla es un Vector3i(tipo, código, modificadores); NONE es «sin tecla». El código de teclado es el
## físico (la posición), y su nombre sale de la distribución del jugador.

const SLOTS: int = SkillTreeState.ACTIVE_SLOT_COUNT
const MAIN: int = SkillTreeState.MAIN_SLOT_COUNT
const ACTIONS: Array[String] = [
	"skill_slot_1", "skill_special", "skill_slot_3", "skill_slot_4", "skill_slot_5", "skill_slot_6",
	"skill_slot_7", "skill_slot_8", "skill_slot_9", "skill_slot_10", "skill_slot_11", "skill_slot_12",
]

const NONE := Vector3i.ZERO
const KIND_KEY: int = 1
const KIND_MOUSE: int = 2
const SHIFT: int = 1
const CTRL: int = 2
const ALT: int = 4
const LAST_BUTTON: int = MOUSE_BUTTON_XBUTTON2
const MODIFIER_KEYS: Array[Key] = [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]

const DEFAULTS: Array[Vector3i] = [
	Vector3i(KIND_KEY, KEY_X, 0), Vector3i(KIND_KEY, KEY_Q, 0), Vector3i(KIND_KEY, KEY_R, 0),
	Vector3i(KIND_KEY, KEY_F, 0), Vector3i(KIND_KEY, KEY_G, 0), Vector3i(KIND_KEY, KEY_V, 0),
	Vector3i(KIND_KEY, KEY_Z, 0), Vector3i(KIND_KEY, KEY_H, 0), Vector3i(KIND_KEY, KEY_N, 0),
	Vector3i(KIND_KEY, KEY_Y, 0), Vector3i(KIND_KEY, KEY_U, 0), Vector3i(KIND_KEY, KEY_5, 0),
]

## Acciones del juego cuyas teclas no se ceden, ni siquiera en combinación, y para qué sirven.
const GAME_ACTIONS: Dictionary = {
	"move_up": "moverse", "move_down": "moverse", "move_left": "moverse", "move_right": "moverse",
	"attack_primary": "atacar", "attack_secondary": "atacar", "dash": "el Impulso", "interact": "interactuar",
	"toggle_inventory": "el inventario", "toggle_character": "las estadísticas", "toggle_skills": "el árbol de habilidades",
	"toggle_map": "el mapa", "show_loot_labels": "ver el botín", "belt_1": "el cinturón", "belt_2": "el cinturón",
	"belt_3": "el cinturón", "belt_4": "el cinturón", "town_portal": "el portal", "toggle_quests": "los encargos",
	"toggle_mute": "silenciar", "pause": "la pausa", "chat": "el chat",
}

## código -> [nombre, abreviatura]
const KEY_NAMES: Dictionary = {
	KEY_SPACE: ["Espacio", "Esp"], KEY_BACKSPACE: ["Retroceso", "Retr"], KEY_CAPSLOCK: ["Bloq Mayús", "BlM"],
	KEY_HOME: ["Inicio", "Ini"], KEY_END: ["Fin", "Fin"], KEY_PAGEUP: ["Re Pág", "RePg"], KEY_PAGEDOWN: ["Av Pág", "AvPg"],
	KEY_INSERT: ["Insertar", "Ins"], KEY_DELETE: ["Supr", "Supr"], KEY_PAUSE: ["Pausa", "Paus"], KEY_PRINT: ["Impr Pant", "Impr"],
	KEY_NUMLOCK: ["Bloq Núm", "BlN"], KEY_SCROLLLOCK: ["Bloq Despl", "BlD"], KEY_MENU: ["Menú", "Menú"],
	KEY_TAB: ["Tab", "Tab"], KEY_ENTER: ["Enter", "Entr"], KEY_ESCAPE: ["Esc", "Esc"], KEY_KP_ENTER: ["Núm Enter", "NEnt"],
	KEY_UP: ["Arriba", "Arr"], KEY_DOWN: ["Abajo", "Ab"], KEY_LEFT: ["Izquierda", "Izq"], KEY_RIGHT: ["Derecha", "Der"],
	KEY_SHIFT: ["Mayús", "May"], KEY_CTRL: ["Ctrl", "Ctrl"], KEY_ALT: ["Alt", "Alt"],
	KEY_KP_ADD: ["Núm +", "N+"], KEY_KP_SUBTRACT: ["Núm -", "N-"], KEY_KP_MULTIPLY: ["Núm *", "N*"],
	KEY_KP_DIVIDE: ["Núm /", "N/"], KEY_KP_PERIOD: ["Núm .", "N."],
}
const BUTTON_NAMES: Dictionary = {
	MOUSE_BUTTON_LEFT: ["Clic izquierdo", "CIz"], MOUSE_BUTTON_RIGHT: ["Clic derecho", "CDe"], MOUSE_BUTTON_MIDDLE: ["Botón central", "M3"],
	MOUSE_BUTTON_WHEEL_UP: ["Rueda arriba", "R.Arr"], MOUSE_BUTTON_WHEEL_DOWN: ["Rueda abajo", "R.Ab"],
	MOUSE_BUTTON_WHEEL_LEFT: ["Rueda izq.", "R.Iz"], MOUSE_BUTTON_WHEEL_RIGHT: ["Rueda der.", "R.De"],
	MOUSE_BUTTON_XBUTTON1: ["Ratón 4", "M4"], MOUSE_BUTTON_XBUTTON2: ["Ratón 5", "M5"],
}

## Las pruebas lo cambian para no tocar los ajustes del jugador.
static var path: String = "user://controls.cfg"

static var _keys: Array[Vector3i] = []
static var _extra: bool = false


# --- Barra extra ------------------------------------------------------------------------

static func extra_enabled() -> bool:
	_ensure_loaded()
	return _extra


static func set_extra_enabled(on: bool) -> void:
	_ensure_loaded()
	if _extra == on:
		return
	_extra = on
	_save()
	_announce("skill_slots_changed") # el jugador guarda o recupera las esperas de la barra


## Huecos que se pueden usar ahora mismo: 6, o 12 con la barra extra.
static func slot_count() -> int:
	return SLOTS if extra_enabled() else MAIN


# --- Consultar --------------------------------------------------------------------------

static func key_of(slot: int) -> Vector3i:
	_ensure_loaded()
	return _keys[slot] if slot >= 0 and slot < SLOTS else NONE


## Texto corto para la casilla: «X», «R.Arr», «M4», «C+Q».
static func label(slot: int) -> String:
	return short_name(key_of(slot))


## Nombre completo: «Ctrl+Q», «Rueda arriba».
static func long_label(slot: int) -> String:
	return long_name(key_of(slot))


## Varias seguidas, para la lista de controles: summary(0, 3) = «X / Q / R».
static func summary(first: int, count: int) -> String:
	var out: PackedStringArray = []
	for i: int in range(first, mini(first + count, SLOTS)):
		out.append(label(i))
	return " / ".join(out)


static func slot_name(slot: int) -> String:
	return "Habilidad %d" % (slot + 1) if slot < MAIN else "Extra %d" % (slot - MAIN + 1)


## «[X]» o, sin tecla, el nombre del hueco. Para los avisos.
static func place_name(slot: int) -> String:
	return "[%s]" % long_label(slot) if key_of(slot) != NONE else "%s (sin tecla)" % slot_name(slot)


static func long_name(key: Vector3i) -> String:
	if key == NONE:
		return "Sin tecla"
	return mods_name(key.z) + _base_name(key, 0)


static func mods_name(mods: int) -> String:
	return ("Ctrl+" if mods & CTRL else "") + ("Alt+" if mods & ALT else "") + ("Mayús+" if mods & SHIFT else "")


static func short_name(key: Vector3i) -> String:
	if key == NONE:
		return "-"
	var base: String = _base_name(key, 1)
	if key.z == 0:
		return base
	var mods: String = ("C" if key.z & CTRL else "") + ("A" if key.z & ALT else "") + ("M" if key.z & SHIFT else "")
	return mods + "+" + base.replace(".", "").left(3)


static func _base_name(key: Vector3i, form: int) -> String:
	if key.x == KIND_MOUSE:
		return str((BUTTON_NAMES.get(key.y, ["Ratón", "M"]) as Array)[form])
	var code: int = key.y
	if code >= KEY_KP_0 and code <= KEY_KP_9:
		return ("Núm %d" if form == 0 else "N%d") % (code - KEY_KP_0)
	if not KEY_NAMES.has(code) and DisplayServer.get_name() != "headless":
		var printed: int = DisplayServer.keyboard_get_label_from_physical(code as Key)
		code = printed if printed != KEY_NONE else code
	if KEY_NAMES.has(code):
		return str((KEY_NAMES[code] as Array)[form])
	var text: String = OS.get_keycode_string(code as Key)
	return text if form == 0 else text.left(5)


# --- Entrada ----------------------------------------------------------------------------

## Tecla o botón recién pulsado, con sus modificadores; NONE si no lo es (repeticiones, soltar...).
static func read(event: InputEvent) -> Vector3i:
	if not event.is_pressed() or event.is_echo():
		return NONE
	var mods: int = 0
	if event is InputEventWithModifiers:
		var m: InputEventWithModifiers = event as InputEventWithModifiers
		mods = (SHIFT if m.shift_pressed else 0) | (CTRL if m.ctrl_pressed else 0) | (ALT if m.alt_pressed else 0)
	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		var code: int = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		return Vector3i(KIND_KEY, code, mods) if code != KEY_NONE else NONE
	if event is InputEventMouseButton:
		return Vector3i(KIND_MOUSE, (event as InputEventMouseButton).button_index, mods)
	return NONE


## Hueco que lanza este evento, o -1. Entre «Q» y «Ctrl+Q» gana la combinación más completa, así nunca
## salen las dos; sin combinación propia, «Q» sirve aunque haya un modificador apretado.
static func slot_of(event: InputEvent) -> int:
	if event is InputEventAction:
		for i: int in range(slot_count()):
			if event.is_action_pressed(ACTIONS[i]):
				return i
		return -1
	var hit: Vector3i = read(event)
	if hit == NONE:
		return -1
	var best: int = -1
	var best_mods: int = -1
	for i: int in range(slot_count()):
		var k: Vector3i = _keys[i]
		if k.x != hit.x or k.y != hit.y or (k.z & hit.z) != k.z:
			continue
		var mods: int = (k.z & 1) + (k.z >> 1 & 1) + (k.z >> 2 & 1)
		if mods > best_mods:
			best = i
			best_mods = mods
	return best


## Mayús es también el Impulso: si alguna habilidad la combina, hay que esperar un instante a ver qué viene.
static func shift_may_combine(event: InputEvent) -> bool:
	return read(event).y == KEY_SHIFT and uses_shift()


static func uses_shift() -> bool:
	for i: int in range(slot_count()):
		if _keys[i].z & SHIFT:
			return true
	return false


# --- Cambiar ----------------------------------------------------------------------------

## Por qué no vale esa tecla; vacío si vale.
static func refusal(key: Vector3i) -> String:
	if key.x == KIND_MOUSE:
		if key.y == MOUSE_BUTTON_LEFT or key.y == MOUSE_BUTTON_RIGHT:
			return "%s ya sirve para atacar" % _base_name(key, 0)
		return "" if key.y > 0 and key.y <= LAST_BUTTON else "Ese botón no vale"
	# Letras y signos, o las especiales de Godot (F1, Inicio, numérico...), que empiezan tras KEY_SPECIAL
	if key.x != KIND_KEY or key.y <= 0 or key.y > 0xFFFF and key.y <= KEY_SPECIAL or key.y > KEY_SPECIAL + 0xFFF:
		return "Esa tecla no vale"
	if key.y == KEY_DELETE or key.y == KEY_META or key.y == KEY_F4 and key.z & ALT:
		return "Esa tecla está reservada"
	if key.y == KEY_CTRL:
		return "Ctrl solo vale junto a otra tecla"
	for action: String in GAME_ACTIONS:
		for ev: InputEvent in InputMap.action_get_events(action) if InputMap.has_action(action) else []:
			if ev is InputEventKey and (ev as InputEventKey).physical_keycode == key.y:
				return "%s ya sirve para %s" % [_base_name(key, 0), GAME_ACTIONS[action]]
	return ""


## Asigna una tecla. Si la tenía otra habilidad, se intercambian. Devuelve {"ok", "text"}.
static func assign(slot: int, key: Vector3i) -> Dictionary:
	_ensure_loaded()
	if slot < 0 or slot >= SLOTS:
		return {"ok": false, "text": ""}
	var why: String = refusal(key)
	if why != "":
		return {"ok": false, "text": why}
	var text: String = "%s: %s" % [slot_name(slot), long_name(key)]
	var other: int = _keys.find(key)
	if other >= 0 and other != slot:
		_keys[other] = _keys[slot]
		text += ". %s pasa a %s" % [slot_name(other), long_name(_keys[other])] if _keys[other] != NONE else ". %s se queda sin tecla" % slot_name(other)
	_keys[slot] = key
	_commit()
	return {"ok": true, "text": text}


static func clear(slot: int) -> void:
	_ensure_loaded()
	if slot < 0 or slot >= SLOTS:
		return
	_keys[slot] = NONE
	_commit()


static func restore_defaults() -> void:
	_ensure_loaded()
	_keys.assign(DEFAULTS)
	_commit()


static func _commit() -> void:
	apply()
	_save()
	_announce("skill_keys_changed")


# Sin nombrar el autoload: run_tests.gd compila esta clase antes de que existan.
static func _announce(what: String) -> void:
	var loop: SceneTree = Engine.get_main_loop() as SceneTree
	var bus: Node = loop.root.get_node_or_null("EventBus") if loop != null else null
	if bus != null:
		bus.emit_signal(what)


## Vuelca las teclas a las acciones de Godot. EventBus lo llama al arrancar.
static func apply() -> void:
	_ensure_loaded()
	for i: int in range(SLOTS):
		if not InputMap.has_action(ACTIONS[i]):
			InputMap.add_action(ACTIONS[i])
		InputMap.action_erase_events(ACTIONS[i])
		var k: Vector3i = _keys[i]
		var ev: InputEventWithModifiers = null
		if k.x == KIND_KEY:
			ev = InputEventKey.new()
			(ev as InputEventKey).physical_keycode = k.y as Key
		elif k.x == KIND_MOUSE:
			ev = InputEventMouseButton.new()
			(ev as InputEventMouseButton).button_index = k.y as MouseButton
		if ev != null:
			ev.shift_pressed = k.z & SHIFT != 0
			ev.ctrl_pressed = k.z & CTRL != 0
			ev.alt_pressed = k.z & ALT != 0
			InputMap.action_add_event(ACTIONS[i], ev)


# --- Archivo ----------------------------------------------------------------------------

static func _ensure_loaded() -> void:
	if _keys.is_empty():
		load_keys()


## Lee el archivo. Lo que falte, esté roto, choque con el juego o se repita vuelve a su tecla de fábrica.
static func load_keys() -> void:
	_extra = false
	_keys.clear()
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(path) and cfg.load(path) != OK:
		cfg = ConfigFile.new()
	var on: Variant = cfg.get_value("skills", "extra_bar", false)
	_extra = on is bool and on
	var good: Array[Vector3i] = []
	var pending: Array[int] = []
	for i: int in range(SLOTS):
		var key: Variant = _parse(cfg.get_value("skills", "slot_%d" % (i + 1), false))
		if key == null or key != NONE and good.has(key):
			pending.append(i)
			key = NONE
		good.append(key)
	for i: int in pending:
		good[i] = DEFAULTS[i] if not good.has(DEFAULTS[i]) else NONE
	_keys = good


# [tipo, código, modificadores] -> Vector3i, o null si no es una tecla válida.
static func _parse(raw: Variant) -> Variant:
	if not (raw is Array) or (raw as Array).size() != 3:
		return null
	for n: Variant in raw as Array:
		if not (n is int):
			return null
	var key := Vector3i(raw[0], raw[1], raw[2])
	if key == NONE:
		return NONE
	return key if key.z >= 0 and key.z <= (SHIFT | CTRL | ALT) and refusal(key) == "" else null


static func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("skills", "extra_bar", _extra)
	for i: int in range(SLOTS):
		cfg.set_value("skills", "slot_%d" % (i + 1), [_keys[i].x, _keys[i].y, _keys[i].z])
	if cfg.save(path) != OK:
		push_warning("No se pudo guardar %s" % path)
