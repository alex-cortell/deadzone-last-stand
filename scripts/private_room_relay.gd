extends Node
## Forwards ENet datagrams without interpreting game traffic. Each guest has a
## distinct loopback socket, so ENet still owns connection state and timeouts.

const PUBLIC_PORT := 19090
const LAN_PORT := 19091
const MAX_SESSIONS := 16
const PACKETS_PER_PEER := 64
const IDLE_TIMEOUT_MS := 45000

var listener := UDPServer.new()
var allowed: PackedStringArray
var local_network_only := false
var upstream_port: int
var sessions: Array[Dictionary] = []


static func is_tailnet_ipv4(address: String) -> bool:
	if not address.is_valid_ip_address():
		return false
	var octets := address.split(".")
	if octets.size() != 4 or octets[0] != "100":
		return false
	var network := int(octets[1])
	return network >= 64 and network <= 127


static func is_lan_ipv4(address: String) -> bool:
	if not address.is_valid_ip_address():
		return false
	var octets := address.split(".")
	if octets.size() != 4:
		return false
	var first := int(octets[0])
	var second := int(octets[1])
	return first == 10 or (first == 172 and second >= 16 and second <= 31) or (first == 192 and second == 168)


func start_lan(address: String, local_port: int) -> Error:
	if not is_lan_ipv4(address) or not IP.get_local_addresses().has(address):
		return ERR_INVALID_PARAMETER
	local_network_only = true
	upstream_port = local_port
	listener.max_pending_connections = MAX_SESSIONS
	return listener.listen(LAN_PORT, address)


func start_private(address: String, guests: PackedStringArray, local_port: int) -> Error:
	if not is_tailnet_ipv4(address) or not IP.get_local_addresses().has(address):
		return ERR_INVALID_PARAMETER
	for guest in guests:
		if not is_tailnet_ipv4(guest) or guest == address:
			return ERR_INVALID_PARAMETER
	return listen(address, guests, PUBLIC_PORT, local_port)


func listen(address: String, guests: PackedStringArray, room_port: int, local_port: int) -> Error:
	if guests.is_empty() or guests.size() > MAX_SESSIONS:
		return ERR_INVALID_PARAMETER
	local_network_only = false
	upstream_port = local_port
	allowed = guests
	listener.max_pending_connections = MAX_SESSIONS
	return listener.listen(room_port, address)


func _process(_delta: float) -> void:
	if not listener.is_listening():
		return
	listener.poll()
	var now := Time.get_ticks_msec()
	for pending in MAX_SESSIONS:
		if not listener.is_connection_available():
			break
		var guest := listener.take_connection()
		if guest.get_available_packet_count() == 0:
			guest.close()
			continue
		var initial := guest.get_packet()
		var guest_ip := guest.get_packet_ip()
		var accepted := is_lan_ipv4(guest_ip) if local_network_only else allowed.has(guest_ip)
		if guest.get_packet_error() != OK or not accepted or sessions.size() >= MAX_SESSIONS:
			guest.close()
			continue
		var upstream := PacketPeerUDP.new()
		if upstream.connect_to_host("127.0.0.1", upstream_port) != OK:
			guest.close()
			continue
		upstream.put_packet(initial)
		sessions.append({"guest": guest, "upstream": upstream, "last_active": now})
	for index in range(sessions.size() - 1, -1, -1):
		var session := sessions[index]
		if now - int(session.last_active) > IDLE_TIMEOUT_MS:
			session.guest.close()
			session.upstream.close()
			sessions.remove_at(index)
			continue
		if _forward(session.guest, session.upstream):
			session.last_active = now
		_forward(session.upstream, session.guest)


func _forward(source: PacketPeerUDP, destination: PacketPeerUDP) -> bool:
	var received := false
	for packet_index in mini(source.get_available_packet_count(), PACKETS_PER_PEER):
		var packet := source.get_packet()
		if source.get_packet_error() == OK:
			destination.put_packet(packet)
			received = true
	return received


func _exit_tree() -> void:
	for session in sessions:
		session.guest.close()
		session.upstream.close()
	sessions.clear()
	listener.stop()
