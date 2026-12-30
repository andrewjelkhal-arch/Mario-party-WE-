extends RefCounted
## Optional, private browser playtests. One process serves multiple independent
## tables. Bind only to loopback, behind the same-origin web launcher.
const Room=preload("res://network/room.gd")
const C=preload("res://core/config.gd")
const MAX_ROOMS=12
const MAX_CONNECTIONS=MAX_ROOMS*C.MAX_PLAYERS+4
const SILENCE=18.0
const SOFT_LIMIT=32768
const MAX_UP_PER_SEC=100
var socket: WebSocketMultiplayerPeer
var rooms=[]
var routes={}
var active={}
var retiring={}
var idle={}
var budgets={}
# A desktop host can attach this listener to its existing table. Use
# negative IDs in that room so WebSocket and ENet IDs can never collide.
# The attached authority already ticks once per frame in the desktop app.
var desktop: WeakRef

func _route(id: int):
	if not routes.has(id):return null
	return desktop.get_ref() if desktop else routes[id]

func _source(id: int) -> int:
	return -id if desktop else id

func listen(port: int) -> Error:
	if port<1024 or port>65535 or socket:
		return ERR_INVALID_PARAMETER
	socket=WebSocketMultiplayerPeer.new()
	socket.peer_connected.connect(_incoming)
	socket.peer_disconnected.connect(_lost)
	socket.inbound_buffer_size=64*1024
	socket.outbound_buffer_size=512*1024
	var error=socket.create_server(port,"127.0.0.1")
	if error!=OK:
		socket=null
	return error

# Keep a closing notice in flight, without routing any more input.
func detach() -> WebSocketMultiplayerPeer:
	var previous=socket
	previous.peer_connected.disconnect(_incoming)
	previous.peer_disconnected.disconnect(_lost)
	socket=null
	close()
	return previous

func close() -> void:
	if socket:
		for room in rooms:
			room.stop()
		socket.close()
		socket=null
	rooms.clear()
	routes.clear()
	active.clear()
	retiring.clear()
	idle.clear()
	budgets.clear()

func _incoming(id: int) -> void:
	if id<=1 or active.size()>=MAX_CONNECTIONS:
		socket.disconnect_peer(id)
		return
	active[id]=true
	budgets[id]=float(MAX_UP_PER_SEC)
	idle[id]=0.0

func _lost(id: int) -> void:
	var room=_route(id)
	routes.erase(id)
	active.erase(id)
	idle.erase(id)
	retiring.erase(id)
	budgets.erase(id)
	if room: room._on_lost(_source(id))

func _retire(id: int) -> void:
	if active.has(id) and not retiring.has(id):
		# Allow the explanation to drain before disconnecting.
		retiring[id]=0.35

func _deliver(id: int,packet: PackedByteArray,fast: bool) -> void:
	if not active.has(id) or retiring.has(id):
		return
	var link=socket.get_peer(id)
	if not link or link.get_ready_state()!=WebSocketPeer.STATE_OPEN:
		return
	if fast and link.get_current_outbound_buffered_amount()>SOFT_LIMIT:
		# Dropping an intermediate frame is preferable to queuing old motion.
		return
	socket.set_target_peer(id)
	if socket.put_packet(packet)!=OK and not fast:
		_retire(id)

func _refuse(id: int,reason: String) -> void:
	var codec=Room.new()
	codec.mode="host"
	_deliver(id,codec._encode(["error",reason]),false)
	_retire(id)

func _lookup(key: String,secret: String):
	for room in rooms:
		if secret!="" and room.credentials.has(secret):
			return room
		if secret=="" and room.pin==key:
			return room
	return null

func _dispatch(id: int,msg: Array) -> void:
	if routes.has(id):
		var current=_route(id)
		if not current:
			_retire(id)
			return
		current._host_packet(_source(id),msg)
		if not current.owners.has(_source(id)):
			_retire(id)
		return
	if msg.size()<2 or not msg[1] is int or msg[1]!=C.PROTOCOL:
		_refuse(id,"Everyone needs the same version of the game.")
		return
	var room
	if desktop:
		room=desktop.get_ref()
		if not room or msg[0]!="hello" or msg.size()!=5 or not msg[2] is String or not msg[3] is int or not msg[4] is String:
			_refuse(id,"Join this game with the link from the host.")
			return
		room._admit(_source(id),msg)
	elif msg[0]=="create":
		if rooms.size()>=MAX_ROOMS:
			_refuse(id,"This playtest is full. Try again later.")
			return
		if msg.size() not in [8,9,10] or (msg.size()>=9 and not msg[8] is int) \
				or not msg[7] is int or not msg[2] is int or not msg[3] is int or not msg[4] is bool or not msg[5] is int or not msg[6] is int:
			_refuse(id,"Invalid room settings.")
			return
		room=Room.new()
		if not room.open_hosted(msg,_deliver):
			_refuse(id,room.error)
			return
		while _lookup(room.pin,""):
			room._rotate_key()
		rooms.append(room)
		room._admit(id,["hello",C.PROTOCOL,room.pin,msg[3],""],true)
	elif msg[0]=="hello" and msg.size()==5 and msg[2] is String and msg[3] is int and msg[4] is String:
		room=_lookup(msg[2],msg[4])
		if not room:
			_refuse(id,"That room has closed or the key is incorrect.")
			return
		room._admit(id,msg)
	else:
		_refuse(id,"Open a room or enter a private invitation.")
		return
	if room.owners.has(_source(id)):
		routes[id]=true if desktop else room
	else:
		_retire(id)

func tick(dt: float) -> void:
	if not socket: return
	socket.poll()
	for id in active.keys():
		idle[id]+=dt
		budgets[id]=minf(MAX_UP_PER_SEC,budgets[id]+dt*MAX_UP_PER_SEC)
		if retiring.has(id):
			retiring[id]-=dt
		if idle[id]>(SILENCE if routes.has(id) else Room.HELLO_TIMEOUT) or retiring.get(id,1.0)<=0:
			_lost(id)
			socket.disconnect_peer(id)
	var packets=0
	while socket.get_available_packet_count()>0 and packets<MAX_CONNECTIONS*4:
		packets+=1
		var id=socket.get_packet_peer()
		var data=socket.get_packet()
		if not active.has(id) or retiring.has(id):
			continue
		budgets[id]-=1.0
		if budgets[id]<0 or data.size()<4 or data.size()>Room.MAX_UP:
			_retire(id)
			continue
		var msg=bytes_to_var(data)
		if not msg is Array or msg.is_empty() or not msg[0] is String:
			_retire(id)
			continue
		idle[id]=0.0
		_dispatch(id,msg)
	for room in rooms.duplicate():
		room.tick(dt)
		var owned=false
		for player in room.lobby.players:
			if player.group==1:
				owned=true
				break
		if not owned:
			room.stop()
			rooms.erase(room)
	# Remove kicked and explicitly departed connections. No room lookup is
	# permitted on that same socket after a peer leaves.
	for id in routes:
		var current=_route(id)
		if not current or not current.owners.has(_source(id)):
			_retire(id)
