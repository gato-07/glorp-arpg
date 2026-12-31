extends RefCounted
## Pruebas de la cámara cooperativa del Bastión, el altar de 4 pedestales y RoomPanel.

var _check: Callable


class _FakeNet:
	extends Node

	signal session_changed()
	signal session_failed(reason: String)
	signal lan_rooms_changed()

	var state: int = Net.State.OFFLINE
	var fake_room_name: String = ""
	var fake_room_code: String = ""
	var fake_internet: String = "lan"
	var fake_members: Array[Dictionary] = []
	var fake_lan_rooms: Array[Dictionary] = []
	var fake_colors: Dictionary = {
		1: Color("#F0CA74"),
		2: Color("#6CD4FF"),
		3: Color("#FF7CA8"),
		4: Color("#7CFF9E"),
	}

	var calls: Array[Dictionary] = []

	func room_port() -> int:
		return 24849

	var next_host_err: String = ""
	var next_join_err: String = ""

	func is_online() -> bool:
		return state == Net.State.HOST or state == Net.State.CLIENT

	func is_host() -> bool:
		return state == Net.State.HOST

	func is_client() -> bool:
		return state == Net.State.CLIENT

	func host_room(rname: String) -> String:
		calls.append({"fn": "host_room", "arg": rname})
		return next_host_err

	func join_room(addr: String) -> String:
		calls.append({"fn": "join_room", "arg": addr})
		return next_join_err

	func leave_room() -> void:
		calls.append({"fn": "leave_room"})

	func kick(peer_id: int) -> void:
		calls.append({"fn": "kick", "arg": peer_id})

	func room_name() -> String:
		return fake_room_name

	func room_code() -> String:
		return fake_room_code

	func internet_status() -> String:
		return fake_internet

	func members() -> Array[Dictionary]:
		return fake_members

	func member_color(peer_id: int) -> Color:
		return fake_colors.get(peer_id, Color("#6CD4FF")) as Color

	func start_discovery() -> void:
		calls.append({"fn": "start_discovery"})

	func stop_discovery() -> void:
		calls.append({"fn": "stop_discovery"})

	func lan_rooms() -> Array[Dictionary]:
		return fake_lan_rooms


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_test_hub_layout()
	_test_room_art()
	await _test_interactable_and_world(tree)
	await _test_room_panel_states(tree)
	await _test_typing_blocks_shortcuts(tree)


func _test_hub_layout() -> void:
	var hub: ZoneData = ZoneGenerator.generate_zone("hub", 100)
	var west: int = ZoneGenerator.CASINO_WIDTH # el salón de juego corre el resto del Bastión
	_check.call(hub.room_tile.x >= west + 30 and hub.room_tile.x <= west + 38 and hub.room_tile.y >= 3 and hub.room_tile.y <= 7,
		"Hub: room_tile en la cámara noreste (%s)" % str(hub.room_tile))
	_check.call(hub.is_walkable(hub.room_tile.x, hub.room_tile.y), "Hub: room_tile es transitable")

	# Separada del patio de armas al sur (fila y = 8 debe ser muro bajo la cámara)
	var separated: bool = true
	for x: int in range(west + 30, west + 39):
		if hub.is_walkable(x, 8):
			separated = false
	_check.call(separated, "Hub: la cámara cooperativa está separada del patio de armas")

	# Ningún prop se monta sobre room_tile
	var overlaps_prop: bool = false
	for p: Dictionary in hub.props:
		if (p["tile"] as Vector2i) == hub.room_tile:
			overlaps_prop = true
	_check.call(not overlaps_prop, "Hub: ningún prop pisa room_tile")

	# Alcanzable incluso tapiando props sólidos
	for p: Dictionary in hub.props:
		if p.has("solid"):
			var half: int = int(ceil(((p["solid"] as Vector2).x - 16.0) / 32.0))
			for dx: int in range(-half, half + 1):
				hub.set_tile((p["tile"] as Vector2i).x + dx, (p["tile"] as Vector2i).y, ZoneData.TileType.WALL)
	var start: Vector2i = hub.spawns["default"] as Vector2i
	_check.call(ZoneGenerator.is_reachable(hub, start, hub.room_tile), "Hub: se llega andando a room_tile")
	# Las cuatro casillas vecinas directas de room_tile están despejadas
	for off: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var nb: Vector2i = hub.room_tile + off
		_check.call(hub.is_walkable(nb.x, nb.y), "Hub: entorno inmediato de room_tile despejado (%s)" % str(nb))


func _test_room_art() -> void:
	var idle_frames: Array[Texture2D] = PixelArtFactory.get_animation_frames("coop_altar", "idle")
	_check.call(idle_frames.size() == 8, "RoomArt: 8 fotogramas en reposo (%d)" % idle_frames.size())
	_check.call(idle_frames[0].get_width() == RoomArt.WIDTH and idle_frames[0].get_height() == RoomArt.HEIGHT,
		"RoomArt: tamaño %dx%d" % [idle_frames[0].get_width(), idle_frames[0].get_height()])
	var animates: bool = false
	var first_bytes: PackedByteArray = idle_frames[0].get_image().get_data()
	for f: Texture2D in idle_frames:
		if f.get_image().get_data() != first_bytes:
			animates = true
			break
	_check.call(animates, "RoomArt: la animación de 8 fotogramas tiene movimiento real")

	var f0: PackedByteArray = RoomArt.get_frames_for_colors([])[0].get_image().get_data()
	var f1: PackedByteArray = RoomArt.get_frames_for_colors([Color("#F0CA74")])[0].get_image().get_data()
	var f2: PackedByteArray = RoomArt.get_frames_for_colors([Color("#F0CA74"), Color("#6CD4FF")])[0].get_image().get_data()
	var f4: PackedByteArray = RoomArt.get_frames_for_colors([
		Color("#F0CA74"), Color("#6CD4FF"), Color("#FF7CA8"), Color("#7CFF9E")
	])[0].get_image().get_data()
	var f4_alt: PackedByteArray = RoomArt.get_frames_for_colors([
		Color("#FF4444"), Color("#6CD4FF"), Color("#FF7CA8"), Color("#7CFF9E")
	])[0].get_image().get_data()
	_check.call(f0 != f1 and f1 != f2 and f2 != f4, "RoomArt: cada jugador adicional enciende un pedestal más")
	_check.call(f4 != f4_alt, "RoomArt: el color del jugador cambia el brillo del pedestal")


func _test_interactable_and_world(tree: SceneTree) -> void:
	_check.call(WorldInteractable.Kind.ROOM == 8, "WorldInteractable: Kind.ROOM conserva su valor")

	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 777)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	tree.root.add_child(world)
	await tree.process_frame
	await tree.process_frame

	var room_node: WorldInteractable = null
	for n: Node in tree.get_nodes_in_group("interactables"):
		if n is WorldInteractable and (n as WorldInteractable).kind == WorldInteractable.Kind.ROOM:
			room_node = n as WorldInteractable
			break
	_check.call(room_node != null, "Hub: WorldRoot coloca el interactuable Kind.ROOM")
	if room_node != null:
		_check.call(room_node.label_text == "Sala cooperativa", "Kind.ROOM: etiqueta 'Sala cooperativa'")
		var expected_pos: Vector2 = world.current_zone.tile_to_world(world.current_zone.room_tile)
		_check.call(room_node.global_position.distance_to(expected_pos) < 1.0, "Kind.ROOM: situado en room_tile")

		# Verificar que el altar responde al estado del doble de Net
		var fake := _FakeNet.new()
		tree.root.add_child(fake)
		room_node.set_net(fake)
		_check.call(not bool(room_node.get("_room_active")), "Kind.ROOM: sin sala el núcleo está en reposo")
		var tex_off: Texture2D = (room_node.get("_sprite") as Sprite2D).texture
		fake.state = Net.State.HOST
		fake.fake_members = [
			{"id": 1, "name": "Host", "level": 5, "appearance": {}, "hp": 1.0, "down": false, "is_host": true, "is_me": true, "ping": 0},
			{"id": 2, "name": "Inv", "level": 4, "appearance": {}, "hp": 1.0, "down": false, "is_host": false, "is_me": false, "ping": 24},
		]
		fake.session_changed.emit()
		var tex_on: Texture2D = (room_node.get("_sprite") as Sprite2D).texture
		_check.call(bool(room_node.get("_room_active")) and tex_on != tex_off, "Kind.ROOM: en sala enciende pedestales")
		room_node.set_net(null)
		fake.free()

		# Activarlo abre el panel en HUD
		var hud: HUD = world.get("_hud") as HUD
		_check.call(hud != null and hud.room_panel != null and not hud.room_panel.visible, "HUD: RoomPanel empieza cerrado")
		room_node.activate(world.get_player())
		await tree.process_frame
		_check.call(hud.room_panel.visible and hud.is_modal_open(), "Kind.ROOM: activarlo abre RoomPanel en HUD")
		_press(tree, "pause")
		await tree.process_frame
		_check.call(not hud.room_panel.visible and not tree.paused, "HUD: Escape cierra RoomPanel sin pausar")

	world.queue_free()
	await tree.process_frame


func _test_room_panel_states(tree: SceneTree) -> void:
	var gs: Node = tree.root.get_node("GameState")
	gs.call("start_new_run", 4242)
	gs.set("character_name", "Valeriano")
	var fake := _FakeNet.new()
	tree.root.add_child(fake)
	var hud := HUD.new()
	tree.root.add_child(hud)
	await tree.process_frame

	var panel: RoomPanel = hud.room_panel
	panel.set_net(fake)

	# 8 salas en la red local (mezcla de accesibles, llenas e incompatibles)
	fake.fake_lan_rooms = [
		{"name": "Sala de Prueba Larga 01", "host": "AnfitrionLargo01", "address": "192.168.1.10:24847", "players": 2, "max": 4, "compatible": true},
		{"name": "Expedición Llena", "host": "Maga", "address": "192.168.1.11:24847", "players": 4, "max": 4, "compatible": true},
		{"name": "Versión Antigua", "host": "Viejo", "address": "192.168.1.12:24847", "players": 1, "max": 4, "compatible": false},
		{"name": "Cámara de Esporas", "host": "Bibb", "address": "192.168.1.13:24847", "players": 3, "max": 4, "compatible": true},
		{"name": "Ronda Nocturna", "host": "Orvelia", "address": "192.168.1.14:24847", "players": 1, "max": 4, "compatible": true},
		{"name": "Sin Hueco", "host": "Guerrero", "address": "192.168.1.15:24847", "players": 4, "max": 4, "compatible": true},
		{"name": "Protocolo Viejo", "host": "Tester", "address": "192.168.1.16:24847", "players": 2, "max": 4, "compatible": false},
		{"name": "Octava Sala Local", "host": "Octavo", "address": "192.168.1.17:24847", "players": 2, "max": 4, "compatible": true},
	]

	# --- Estado OFFLINE ---
	hud.call("_open_panel", panel)
	await tree.process_frame
	await tree.process_frame
	_check.call(_has_call(fake.calls, "start_discovery"), "RoomPanel: llama a start_discovery() al abrir")
	_check.call(panel._create_name_edit.text == "Sala de Valeriano", "RoomPanel: nombre por defecto 'Sala de <personaje>' (%s)" % panel._create_name_edit.text)
	_check_layout(panel, "OFFLINE (8 salas)")

	# Verificar filas de red local: llenas e incompatibles desactivadas con su motivo
	var lan_btns: Array[Button] = []
	for c: Node in panel._lan_list.get_children():
		if c is Button:
			lan_btns.append(c as Button)
	_check.call(lan_btns.size() == 8, "OFFLINE: muestra las 8 salas LAN (%d)" % lan_btns.size())
	_check.call(not lan_btns[0].disabled and lan_btns[1].disabled and lan_btns[2].disabled,
		"OFFLINE: sala libre activa, llena e incompatible desactivadas")
	_check.call(_node_texts(lan_btns[1]).has("Llena") and _node_texts(lan_btns[1]).has("4/4"),
		"OFFLINE: sala llena muestra 'Llena' y '4/4'")
	_check.call(_node_texts(lan_btns[2]).has("Incompatible"),
		"OFFLINE: sala incompatible dice 'Incompatible'")

	# Botones en OFFLINE llaman a los métodos correctos
	fake.calls.clear()
	panel._create_name_edit.text = "Mi Sala Co-op"
	panel._create_btn.pressed.emit()
	_check.call(_last_call(fake.calls) == {"fn": "host_room", "arg": "Mi Sala Co-op"}, "OFFLINE: Crear sala llama a host_room")

	fake.calls.clear()
	lan_btns[0].pressed.emit()
	_check.call(_last_call(fake.calls) == {"fn": "join_room", "arg": "192.168.1.10:24847"}, "OFFLINE: clic en sala LAN llama a join_room")

	fake.calls.clear()
	panel._join_code_edit.text = "GLORP-ABCD-1234"
	panel._join_btn.pressed.emit()
	_check.call(_last_call(fake.calls) == {"fn": "join_room", "arg": "GLORP-ABCD-1234"}, "OFFLINE: Unirse llama a join_room con el campo")

	# --- Estado CONNECTING ---
	fake.state = Net.State.CONNECTING
	fake.session_changed.emit()
	await tree.process_frame
	await tree.process_frame
	_check_layout(panel, "CONNECTING")
	fake.calls.clear()
	panel._cancel_btn.pressed.emit()
	_check.call(_last_call(fake.calls) == {"fn": "leave_room"}, "CONNECTING: Cancelar llama a leave_room")

	# --- Estado HOST (4 miembros de 16 letras, código largo, internet open) ---
	fake.state = Net.State.HOST
	fake.fake_room_name = "Sala de Prueba Extremadamente"
	fake.fake_room_code = "GLORP-9999-LONG-CODE-ABCDEFGHIJKLMNOPQRSTUVWXYZ-1234567890"
	fake.fake_internet = "open"
	fake.fake_members = _four_long_members(true)
	fake.session_changed.emit()
	await tree.process_frame
	await tree.process_frame
	_check_layout(panel, "HOST (4 miembros largos + código largo)")

	_check.call(panel._leave_btn.text == "Cerrar sala", "HOST: el botón dice 'Cerrar sala'")
	_check.call(panel._net_status_lbl.text == "Listo para invitar por internet", "HOST: internet_status 'open'")
	_check.call(panel._privacy_lbl.visible and panel._privacy_lbl.text.to_lower().contains("ip"), "HOST: aviso sobre dirección IP visible")

	fake.fake_internet = "strict"
	fake.session_changed.emit()
	await tree.process_frame
	await tree.process_frame
	_check_layout(panel, "HOST (router estricto)")
	_check.call(panel._net_status_lbl.text.contains("estricto"), "HOST: internet_status 'strict' avisa")
	fake.fake_internet = "open"
	fake.session_changed.emit()
	await tree.process_frame

	# Expulsar solo en invitados (plazas 1..3), nunca en el anfitrión (plaza 0)
	_check.call(not (panel._slot_cards[0]["kick"] as Button).visible, "HOST: no hay botón Expulsar sobre el anfitrión")
	_check.call((panel._slot_cards[1]["kick"] as Button).visible and (panel._slot_cards[3]["kick"] as Button).visible,
		"HOST: hay botón Expulsar en los invitados")
	fake.calls.clear()
	(panel._slot_cards[2]["kick"] as Button).pressed.emit()
	_check.call(_last_call(fake.calls) == {"fn": "kick", "arg": 3}, "HOST: Expulsar llama a kick(peer_id)")

	# Botón Copiar confirma "Copiado"
	panel._copy_btn.pressed.emit()
	_check.call(panel._copy_btn.text == "Copiado", "HOST: Copiar confirma 'Copiado'")

	# Código vacío -> "Preparando código…" y Copiar desactivado
	fake.fake_room_code = ""
	fake.fake_internet = "checking"
	fake.session_changed.emit()
	await tree.process_frame
	_check.call(panel._code_label.text == "Preparando código…" and panel._copy_btn.disabled,
		"HOST: código vacío muestra 'Preparando código…' y desactiva Copiar")
	_check.call(panel._net_status_lbl.text == "Preparando la entrada por internet…", "HOST: internet_status 'checking'")

	fake.fake_internet = "lan"
	fake.session_changed.emit()
	await tree.process_frame
	_check.call(panel._net_status_lbl.text.contains("UDP 24849") and panel._code_label.text == "Sin red", "HOST: internet_status 'lan' dice el puerto de verdad")
	_check_layout(panel, "HOST (solo red local)")

	# --- Estado CLIENT (2 miembros + 2 plazas libres, internet lan, con error visible) ---
	fake.state = Net.State.CLIENT
	fake.fake_room_code = "GLORP-LAN-42"
	fake.fake_internet = "lan"
	fake.fake_members = _four_long_members(false).slice(0, 2)
	fake.session_changed.emit()
	fake.session_failed.emit("El anfitrión no respondió a tiempo.")
	await tree.process_frame
	await tree.process_frame
	_check_layout(panel, "CLIENT (2 plazas + 2 libres + error)")

	_check.call(panel._leave_btn.text == "Salir de la sala", "CLIENT: el botón dice 'Salir de la sala'")
	_check.call(not panel._code_box.visible, "CLIENT: el código lo reparte el anfitrión")
	_check.call((panel._slot_cards[2]["empty"] as Control).visible and (panel._slot_cards[3]["empty"] as Control).visible,
		"CLIENT: las plazas vacías muestran 'Libre'")
	_check.call(not (panel._slot_cards[0]["kick"] as Button).visible and not (panel._slot_cards[1]["kick"] as Button).visible,
		"CLIENT: el invitado nunca ve botones de Expulsar")
	_check.call(panel._error_bar.visible and panel._error_label.text == "El anfitrión no respondió a tiempo.",
		"session_failed con panel abierto muestra el motivo dentro del panel")

	# Al cerrar llama a stop_discovery y session_failed pasa a toast_message
	fake.calls.clear()
	panel.close_panel()
	_check.call(_has_call(fake.calls, "stop_discovery"), "RoomPanel: llama a stop_discovery() al cerrar")
	var toasts: Array[String] = []
	var on_toast: Callable = func(txt: String, _col: Color) -> void: toasts.append(txt)
	EventBus.toast_message.connect(on_toast)
	fake.session_failed.emit("Conexión perdida con la sala.")
	EventBus.toast_message.disconnect(on_toast)
	_check.call(toasts.has("Conexión perdida con la sala."), "session_failed con panel cerrado emite toast_message")

	panel.set_net(null)
	hud.free()
	fake.free()
	await tree.process_frame


func _test_typing_blocks_shortcuts(tree: SceneTree) -> void:
	var gs: Node = tree.root.get_node("GameState")
	var sound: Node = tree.root.get_node("SoundManager")
	var was_muted: bool = bool(sound.get("muted"))
	gs.call("start_new_run", 777)

	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	tree.root.add_child(world)
	await tree.process_frame
	await tree.process_frame

	var hud: HUD = world.get("_hud") as HUD
	var player: Player = world.get_player()
	var panel: RoomPanel = hud.room_panel
	var start_pos: Vector2 = player.global_position
	var hp_pots_before: int = (gs.get("inventory").get_item(0) as ItemInstance).quantity

	EventBus.room_requested.emit()
	await tree.process_frame
	await tree.process_frame
	_check.call(panel.visible and not tree.paused, "Escritura: RoomPanel abierto sin pausar el juego")

	# Probar escribir "ictm1e" en ambos campos de texto
	for field: LineEdit in [panel._create_name_edit, panel._join_code_edit]:
		field.text = ""
		field.grab_focus()
		await tree.process_frame
		for pair: Array in [
			[KEY_I, 105], [KEY_C, 99], [KEY_T, 116], [KEY_M, 109], [KEY_1, 49], [KEY_E, 101],
			[KEY_W, 119], [KEY_A, 97], [KEY_S, 115], [KEY_D, 100],
		]:
			_key(tree, pair[0] as Key, int(pair[1]))
		await tree.process_frame
		await tree.physics_frame
		_check.call(field.text == "ictm1ewasd", "Escritura en %s recibe 'ictm1ewasd' (got '%s')" % [field.name, field.text])
		_check.call(panel.visible and not hud.inventory_panel.visible and not hud.character_panel.visible and not hud.skill_tree_panel.visible and not hud.minimap_overlay.visible,
			"Escritura en %s no abre inventario/personaje/habilidades/mapa" % field.name)
		_check.call(bool(sound.get("muted")) == was_muted, "Escritura en %s no silencia el sonido (M)" % field.name)
		_check.call(not tree.paused, "Escritura en %s no pausa el juego" % field.name)

	var hp_pots_after: int = (gs.get("inventory").get_item(0) as ItemInstance).quantity
	_check.call(hp_pots_after == hp_pots_before, "Escritura: pulsar 1 no bebe pociones del cinturón")
	_check.call(player.global_position.distance_to(start_pos) < 0.5, "Escritura: WASD no mueve al jugador")

	world.queue_free()
	await tree.process_frame


func _check_layout(panel: RoomPanel, label: String) -> void:
	var screen := Rect2(0.0, 0.0, 640.0, 360.0)
	var pr := Rect2(panel.position, panel.size)
	_check.call(screen.encloses(pr), "%s: cabe en 640x360 (%s)" % [label, str(pr)])
	_check.call(pr.end.y <= HUD.PANEL_BOTTOM + 1.0, "%s: no tapa la consola inferior (end.y=%.1f)" % [label, pr.end.y])
	var overlap: String = _find_sibling_overlap(panel)
	_check.call(overlap == "", "%s: sin controles solapados (%s)" % [label, overlap])


## Comprueba recursivamente que ningún par de hijos visibles de un BoxContainer se solapen
## ni se salgan del rectángulo de su contenedor (salvo hijos dentro de ScrollContainer).
func _find_sibling_overlap(root: Control) -> String:
	var panel_rect: Rect2 = root.get_global_rect().grow(1.0)
	var queue: Array[Node] = [root]
	while not queue.is_empty():
		var cur: Node = queue.pop_front() as Node
		if cur is ScrollContainer:
			# Comprobamos los hijos dentro de la lista por separado (pueden desplazarse)
			continue
		if cur is BoxContainer:
			var rects: Array[Rect2] = []
			var names: Array[String] = []
			for ch: Node in cur.get_children():
				if ch is Control and (ch as Control).is_visible_in_tree():
					var r: Rect2 = (ch as Control).get_global_rect()
					if r.size.x <= 0.5 or r.size.y <= 0.5:
						continue
					if not panel_rect.encloses(r):
						return "%s se sale del panel (%s vs %s)" % [ch.name, str(r), str(panel_rect)]
					for i: int in range(rects.size()):
						var inter: Rect2 = rects[i].intersection(r)
						if inter.size.x > 1.0 and inter.size.y > 1.0:
							return "%s solapa con %s (%s)" % [names[i], ch.name, str(inter)]
					rects.append(r)
					names.append(ch.name)
		for ch: Node in cur.get_children():
			if ch is Control and (ch as Control).is_visible_in_tree():
				queue.append(ch)
	return ""


func _four_long_members(me_is_host: bool) -> Array[Dictionary]:
	return [
		{
			"id": 1, "name": "WWWWWWWWWWWWWWWW", "level": 42,
			"appearance": {"skin": 1, "hair": 2, "headgear": 8, "outfit": 7, "outfit_color": 0},
			"hp": 1.0, "down": false, "is_host": true, "is_me": me_is_host, "ping": 0,
		},
		{
			"id": 2, "name": "ArchimagaPetrich", "level": 37,
			"appearance": {"skin": 2, "hair": 3, "headgear": 3, "outfit": 1, "outfit_color": 3},
			"hp": 0.8, "down": false, "is_host": false, "is_me": not me_is_host, "ping": 38,
		},
		{
			"id": 3, "name": "IngenieroGlorp99", "level": 29,
			"appearance": {"skin": 5, "hair": 4, "headgear": 5, "outfit": 6, "outfit_color": 2},
			"hp": 0.5, "down": false, "is_host": false, "is_me": false, "ping": 114,
		},
		{
			"id": 4, "name": "SombraSilenciosa", "level": 18,
			"appearance": {"skin": 6, "hair": 0, "headgear": 7, "outfit": 4, "outfit_color": 4},
			"hp": 0.0, "down": true, "is_host": false, "is_me": false, "ping": 215,
		},
	]


func _node_texts(node: Node) -> Array[String]:
	var out: Array[String] = []
	if (node is Label or node is Button) and (node as Control).is_visible_in_tree():
		out.append(String(node.get("text")))
	for c: Node in node.get_children():
		out.append_array(_node_texts(c))
	return out


func _has_call(calls: Array[Dictionary], fn_name: String) -> bool:
	for c: Dictionary in calls:
		if str(c.get("fn", "")) == fn_name:
			return true
	return false


func _last_call(calls: Array[Dictionary]) -> Dictionary:
	return calls[calls.size() - 1] if not calls.is_empty() else {}


func _press(tree: SceneTree, action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	tree.root.push_input(ev)


func _key(tree: SceneTree, key: Key, unicode: int = 0) -> void:
	var ev := InputEventKey.new()
	ev.keycode = key
	ev.physical_keycode = key
	ev.unicode = unicode
	ev.pressed = true
	tree.root.push_input(ev)
	ev.pressed = false
	tree.root.push_input(ev)
