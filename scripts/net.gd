extends Node
## Two phones on one Wi-Fi: each plays one character (the host Kaya, the other Lira) and runs the whole game.
## The network is a remote controller: a phone sends its button presses (with where its character stands) and
## its character's position; the other phone presses the same buttons for that character. What could drift
## apart is the host's word: which room is loaded, the crates, the King's phase and health.
## main.gd makes one when the menu's "two phones" is used; the node is /root/Main/Net on both.

const PORT := 24565              ## the game
const BEACON_PORT := 24566       ## the host calls out here so the other phone finds it by itself
const HELLO := "DEVPERI1"
const SEND_EVERY := 0.05         ## seconds between position updates
const WORLD_EVERY := 0.2         ## ...and between the host's crates and King
const SNAP := 2.0                ## metres off: jump there instead of gliding

signal changed                   ## the status text or the connection changed

var main: Node
var status := ""                 ## a Settings text key, for the menu
var linked := false              ## the other phone is here
var hosting := false
var _beacon: PacketPeerUDP
var _send_left := 0.0
var _world_left := 0.0
var _beacon_left := 0.0
var _target := {}                ## the other character's last known [position, yaw, view_yaw, spirit position]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("net")
	multiplayer.peer_connected.connect(_on_peer)
	multiplayer.peer_disconnected.connect(_on_peer_gone)
	multiplayer.connected_to_server.connect(func() -> void: _on_peer(1))
	multiplayer.connection_failed.connect(func() -> void: stop("net_failed"))
	multiplayer.server_disconnected.connect(func() -> void: _on_peer_gone(1))


func host() -> bool:
	stop()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, 1) != OK:
		_say("net_failed")
		return false
	multiplayer.multiplayer_peer = peer
	hosting = true
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)
	_say("net_waiting")
	return true


## Looks for a host on this Wi-Fi; `address` skips the search (tests).
func join(address := "") -> void:
	stop()
	_say("net_searching")
	if address != "":
		_connect(address)
		return
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)   # on Android this lets the Wi-Fi hand us broadcasts
	if _beacon.bind(BEACON_PORT) != OK:
		stop("net_failed")


func _connect(address: String) -> void:
	_close_beacon()
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(address, PORT) != OK:
		stop("net_failed")
		return
	multiplayer.multiplayer_peer = peer


func stop(why := "") -> void:
	_close_beacon()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	linked = false
	hosting = false
	_target = {}
	_say(why)


## This phone's Wi-Fi address (192.168.x.x first), for the host to show: the friend types it when the search finds nothing.
static func local_ip() -> String:
	var best := ""
	for a: String in IP.get_local_addresses():
		if a.count(".") != 3 or a.begins_with("127.") or a.begins_with("169.254."):
			continue
		if a.begins_with("192.168."):
			return a
		if best == "" and (a.begins_with("10.") or a.begins_with("172.")):
			best = a
	return best


## What the friend typed: a whole address (192.168.1.23), or only its last number (23), which gets this phone's
## own start (192.168.1.). "" when it is neither.
static func address_of(text: String) -> String:
	text = text.strip_edges().replace(",", ".")
	if text.is_valid_ip_address() and text.count(".") == 3:
		return text
	var mine := local_ip()
	if text.is_valid_int() and int(text) in range(1, 255) and mine != "":
		return mine.substr(0, mine.rfind(".") + 1) + text
	return ""


func client() -> bool:
	return linked and not hosting


func _say(key: String) -> void:
	status = key
	changed.emit()


func _close_beacon() -> void:
	if _beacon:
		_beacon.close()
		_beacon = null


func _on_peer(_id: int) -> void:
	_close_beacon()
	linked = true
	main.touch.release_all()
	main.touch.device = 0 if hosting else 1
	_say("net_linked_host" if hosting else "net_linked_guest")
	if main.room:
		if hosting:
			main.restart_room()   # both start the room together
		main.show_focus()


func _on_peer_gone(_id: int) -> void:
	var was_host := hosting
	if was_host:
		linked = false
		_target = {}
		_say("net_waiting")
		_beacon = PacketPeerUDP.new()
		_beacon.set_broadcast_enabled(true)
		if main.room:
			main.show_focus()
			main.show_card(Settings.t("net_lost_host"), 8.0)
	else:
		stop("net_lost")
		main.to_main_menu()


func _process(delta: float) -> void:
	_listen(delta)
	if not linked or not main.room or main.cinematic:
		return
	_send_left -= delta
	if _send_left <= 0.0:
		_send_left = SEND_EVERY
		_move.rpc(_state(_mine()))
	_world_left -= delta
	if hosting and _world_left <= 0.0:
		_world_left = WORLD_EVERY
		_world.rpc(_crates(), _demon_state())
	_follow(delta)


func _listen(delta: float) -> void:
	if not _beacon:
		return
	if hosting:
		_beacon_left -= delta
		if _beacon_left <= 0.0:
			_beacon_left = 1.0
			# (some routers and hotspots drop the all-ones broadcast: this network's own broadcast address too)
			var mine := local_ip()
			for dest: String in ["255.255.255.255", mine.substr(0, mine.rfind(".") + 1) + "255" if mine != "" else ""]:
				if dest != "":
					_beacon.set_dest_address(dest, BEACON_PORT)
					_beacon.put_packet(HELLO.to_utf8_buffer())
	elif _beacon.get_available_packet_count() > 0:
		if _beacon.get_packet().get_string_from_utf8() == HELLO:
			_connect(_beacon.get_packet_ip())


func _mine() -> Node3D:
	return main.room.get_node("Kaya" if hosting else "Lira")


func _theirs() -> Node3D:
	return main.room.get_node("Lira" if hosting else "Kaya")


func _state(p: Node3D) -> Array:
	var spirit: Variant = p.get("spirit")
	return [main.room_index, p.global_position, p.rotation.y, p.view_yaw,
			spirit.global_position if spirit != null and spirit.visible else null]


## The other character glides to where their phone says they are.
func _follow(delta: float) -> void:
	if _target.is_empty():
		return
	var p := _theirs()
	p.view_yaw = _target.view
	if p.carrier != null or p.launched or p.dead:
		return
	var off: float = p.global_position.distance_to(_target.at)
	p.global_position = _target.at if off > SNAP else p.global_position.lerp(_target.at, minf(delta * 12.0, 1.0))
	p.rotation.y = lerp_angle(p.rotation.y, _target.yaw, minf(delta * 12.0, 1.0))
	var spirit: Variant = p.get("spirit")
	if spirit != null and spirit.visible and _target.spirit != null:
		spirit.global_position = spirit.global_position.lerp(_target.spirit, minf(delta * 12.0, 1.0))


@rpc("any_peer", "unreliable_ordered")
func _move(s: Array) -> void:
	if main.room and s[0] == main.room_index:
		_target = {"at": s[1], "yaw": s[2], "view": s[3], "spirit": s[4]}


# ------------------------------------------------------------------ buttons

## touch.gd: this phone's button or stick axis changed.
func send_input(is_axis: bool, id: int, value: float) -> void:
	if linked and main.room:
		_input_from.rpc(_state(_mine()), is_axis, id, value)


@rpc("any_peer", "reliable")
func _input_from(s: Array, is_axis: bool, id: int, value: float) -> void:
	if not main.room:
		return
	_move(s)
	var p := _theirs()
	if not _target.is_empty() and p.carrier == null:
		p.global_position = _target.at   # where they pressed from: lifting and pulling depend on it
		p.rotation.y = _target.yaw
		p.view_yaw = _target.view
	var device := 1 if hosting else 0
	if is_axis:
		var m := InputEventJoypadMotion.new()
		m.device = device
		m.axis = id as JoyAxis
		m.axis_value = value
		Input.parse_input_event(m)
	else:
		var b := InputEventJoypadButton.new()
		b.device = device
		b.button_index = id as JoyButton
		b.pressed = value > 0.5
		Input.parse_input_event(b)


# ------------------------------------------------------------------ deaths, pause, rooms

## player.gd: this phone's own character died.
func sync_death() -> void:
	if linked:
		_die.rpc()


@rpc("any_peer", "reliable")
func _die() -> void:
	if main.room:
		_theirs().die(true)


func sync_pause(on: bool) -> void:
	if linked:
		_pause.rpc(on)


@rpc("any_peer", "reliable")
func _pause(on: bool) -> void:
	if not main.room or main.cinematic or on == get_tree().paused:
		return
	if on:
		main.toggle_pause(true)
	else:
		main.resume(true)


## main.gd (host): a room was loaded, or the intro started.
func sync_room() -> void:
	if linked and hosting:
		_load.rpc(main.room_index, main.pages, main.piece_order, main.story_choice)


func sync_intro() -> void:
	if linked and hosting:
		_intro.rpc()


@rpc("authority", "reliable")
func _load(index: int, pages: Array, order: Array, choice: String) -> void:
	_target = {}
	for n in main.get_children():
		if n.has_method("_finish") and n.scene_file_path.ends_with("intro.tscn"):
			n.queue_free()
	main.pages.assign(pages)
	main.piece_order.assign(order)
	main.story_choice = choice
	main.follow_host(index)


@rpc("authority", "reliable")
func _intro() -> void:
	main.play_intro(true)


# ------------------------------------------------------------------ the host's word on crates and the King

func _crates() -> Dictionary:
	var out := {}
	for c: Node3D in get_tree().get_nodes_in_group("liftable"):
		if main.room.is_ancestor_of(c):
			out[main.room.get_path_to(c)] = c.global_position
	return out


func _demon_state() -> Array:
	var d: Node = main.room.get_node_or_null("Demon")
	return [] if d == null else [d.phase, d.hp, d.global_position]


@rpc("authority", "unreliable_ordered")
func _world(crates: Dictionary, demon_state: Array) -> void:
	if not main.room:
		return
	var held: Node3D = main.room.get_node("Kaya").held
	for path: NodePath in crates:
		var c := main.room.get_node_or_null(path) as Node3D
		if c and c != held and c.global_position.distance_to(crates[path]) > 0.3:
			c.global_position = c.global_position.lerp(crates[path], 0.5)
	var d: Node = main.room.get_node_or_null("Demon")
	if d == null or demon_state.is_empty():
		return
	if demon_state[0] != d.phase and demon_state[0] != d.Phase.DONE:
		d._begin(demon_state[0])
	if d.hp != demon_state[1]:
		d.hp = demon_state[1]
		d.hp_changed.emit(d.hp, d.FURY_HP)
	if d.global_position.distance_to(demon_state[2]) > 1.5:
		d.global_position = demon_state[2]
