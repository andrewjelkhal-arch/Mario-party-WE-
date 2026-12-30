extends RefCounted
## The transport owns peer identity. The match owns all gameplay state.
## A peer can bring several couch seats over ENet or the private Web service.
const C=preload("res://core/config.gd")
const Match=preload("res://core/match.gd")
const Wire=preload("res://network/wire.gd")
const Checkpoint=preload("res://core/checkpoint.gd")
const Options=preload("res://network/options.gd")
const HELLO_TIMEOUT = 8.0
const RECONNECT_WINDOW = 40.0
const STALE_LINK = 4.0
const HEARTBEAT_FRAMES = 90
const REPAIR_GRACE_FRAMES = 20
const MAX_UP = 1536
const MAX_DOWN = 65536
const PACE = 1.0/C.NET_HZ

const Table=preload("res://network/table.gd")
var table=Table.new()
var peer
# The service runs an independent instance of this authority per party.
# It multiplexes only transport, never money or seating.
var deliver=Callable()
# Optional browser guests at a native ENet table. Kept separate from
# deliver, which is the all-browser service with a remote organizer.
var web_link
var endpoint=""
var opening=[]
var idle_seconds=0.0
var closing=[]
const Report=preload("res://core/report.gd")
var participation=Report.Participation.new()
var host_report=null
var download_book={}
var mode = "off" # off / couch / host / client
var lobby: Dictionary = {}
var seats: Array = []
var pending_seats=[]
var state: Dictionary = {}
var game = null
var solo_trial=false
# Saved preference for local play and newly created rooms. A guest's
# preference never overrides the organizer or an already running match.
var local_seconds: int=C.DECISION_SECONDS:
	set(value):
		if value!=0 and value not in C.DECISION_TIMES:return
		if value!=0 and waits_for_players():
			# Re-enabling a clock should give the player time to act.
			if state.phase in CHOICES:state.duration=float(value)
			state.timer=state.duration
		local_seconds=value
		if mode=="couch":
			if not lobby.is_empty():lobby.clock=value
			if game and not state.get("lesson",false) and not training():
				game.decision_seconds=value
var untimed: bool:
	get:return local_seconds==0
var status = ""
var error = ""
var invite = ""
var address = ""
var addresses=[]
var pin = ""
var port = C.NET_PORT
var serial = 0
var lobby_version = 0
var game_number = 0
var connected = false
var seat_count = 1
var next_repair={}
var group = 1
var token = ""
var rtt = 0
var choice_clock = INF
const CHOICES = C.DECISION_PHASES
var retry_in = 0.0
var waiting_for_link=false
var reconnect_age = 0.0
var handshake = 0.0
var sent_hello = false
var last_epoch = -1
var last_snapshot = -1
var last_frame = -1
var acknowledged = -1
var outgoing = 0.0
var ticks = 0
var sent_bytes = 0
var received_bytes = 0
var owners = {}
var credentials = {}
var deadlines = {}
var sequence = {}
var input_stream=preload("res://network/input_stream.gd").new()
var last_updates = {}
var sent_reliable = 0
# A pending receipt belongs to one local seat and one decision window.
# The ticket UI also holds that receipt until the authority replies.
var submissions={}
const ACCEPTED=0
const CLOSED=1
const REFUSED=2

func _clear_submissions() -> void:
	for request in submissions.values():request.sending=false
	submissions.clear()

func waiting(i: int) -> bool:
	return submissions.has(i) and submissions[i].epoch==state.get("epoch")

func still_choosing() -> Array:
	if submissions.is_empty():return seats
	return seats.filter(func(i):return not waiting(i))

func _receive_decision(i: int, epoch: int, result: int) -> void:
	if i not in seats or not submissions.has(i) or submissions[i].epoch!=epoch:return
	var pending=submissions[i]
	pending.sending=false
	submissions.erase(i)
	# The server rolls once on timeout. A crossed "roll" packet gives
	# the player the same result. A permit purchase is a separate choice.
	if result==ACCEPTED or (result==CLOSED and pending.command=="roll"):return
	var subject="P%d   •   "%(i+1)
	if result==CLOSED:
		table.notice=subject+"Time ran out before your choice arrived."
	elif pending.command in ["bet","borrow","prop"]:
		table.notice=subject+"No stake placed. Check the wallet and try again."
	elif pending.command=="bid":
		table.notice=subject+"Bid declined. Check your limit."
	else:
		table.notice=subject+"That choice is no longer available."

func _dispose_peer() -> void:
	if peer:
		peer.close()
		peer = null

# Immediate ENet close discards a queued reliable message on the other
# device. Let explicit exits arrive before disconnection so a guest can
# surrender seats promptly and a closed room doesn't trigger rejoin.
func _finish_native() -> void:
	if not peer is ENetMultiplayerPeer or peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:return
	var destinations=owners.keys().filter(func(id):return id>1) if mode=="host" else [1]
	if destinations.is_empty():return
	peer.peer_disconnected.disconnect(_on_lost)
	peer.peer_connected.disconnect(_on_peer)
	peer.refuse_new_connections=true
	peer.host.flush()
	for id in destinations:
		var remote=peer.get_peer(id)
		if remote and remote.get_state()==ENetPacketPeer.STATE_CONNECTED:
			remote.peer_disconnect_later()
	closing.append([peer,0.75,port if mode=="host" else 0])
	peer=null

func stop() -> void:
	solo_trial=false
	if mode=="client" and connected:
		_send(1,["leave"])
		if peer is WebSocketMultiplayerPeer:
			# Keep the link alive for the organizer's leave to arrive before
			# the socket closes. A true drop instead reserves seats for rejoin.
			peer.peer_disconnected.disconnect(_on_lost)
			peer.peer_connected.disconnect(_on_peer)
			closing.append([peer,1.5])
			peer=null
		_finish_native()
	if mode=="host":
		_broadcast(["closed"])
		if web_link:web_link.close(self,true)
		_finish_native()
	_dispose_peer()
	_clear_submissions()
	mode="off"
	deliver=Callable()
	host_report=null
	participation=Report.Participation.new()
	download_book={}
	endpoint=""
	opening=[]
	group=1
	idle_seconds=0.0
	table=Table.new()
	lobby={}
	seats=[]
	pending_seats=[]
	game=null
	state={}
	status=""
	connected=false
	token=""
	pin=""
	invite=""
	address=""
	addresses=[]
	owners.clear()
	sequence.clear()
	credentials.clear()
	deadlines.clear()
	input_stream.reset()
	last_updates.clear()
	next_repair.clear()
	_reset_clocks()
	serial+=1

func _reset_clocks() -> void:
	last_epoch=-1
	last_frame=-1
	acknowledged=-1
	last_snapshot=-1
	sent_reliable=0
	sent_hello=false
	retry_in=0
	waiting_for_link=false
	reconnect_age=0
	handshake=0
	ticks=0
	outgoing=0
	game_number=0
	rtt=0
	choice_clock=INF

func _fail(why: String) -> bool:
	stop()
	error=why
	return false

func authority() -> bool:
	return mode=="couch" or mode=="host"

## Organizers may open and close matches but cannot run the simulation.
func manages() -> bool:
	return authority() or (mode=="client" and endpoint!="" and group==1 and connected)

func _bind(p: MultiplayerPeer) -> void:
	peer=p
	peer.peer_connected.connect(_on_peer)
	peer.peer_disconnected.connect(_on_lost)

func open(count: int, locals: int, duo: bool, rounds: int, practice: int, online: bool=false, listen_port: int=C.NET_PORT, skill: int=C.NORMAL, course: int=0) -> bool:
	stop()
	error=""
	if not C.allowed(count,duo) or not C.rounds_valid(rounds) or locals<1 or locals>mini(count,C.MAX_LOCAL):
		return _fail("Check room size and pairs.")
	if practice < -1 or practice >= C.TITLES.size():
		return _fail("Unknown game.")
	if course<0 or course>3 or (course!=0 and practice<0):
		return _fail("Unknown practice course.")
	if skill<0 or skill>=C.DIFFICULTY.size():
		return _fail("Unknown bot difficulty.")
	mode="host" if online else "couch"
	port=listen_port
	group=1
	if online:
		# A fast rehost takes priority over an old listener's last flush.
		for k in range(closing.size()-1,-1,-1):
			var item=closing[k]
			if item.size()>2 and item[2] is int and item[2]==port:
				item[0].close()
				closing.remove_at(k)
		_bind(ENetMultiplayerPeer.new())
		if peer.create_server(port,C.MAX_PLAYERS+3,3)!=OK:
			return _fail("Could not open UDP port %d. Close any other host." % port)
		addresses=local_routes(IP.get_local_addresses())
		address=addresses.front()
		_rotate_key()
	lobby={"clock":C.online_clock(local_seconds) if online else local_seconds,"layout":0,"twist":course%2==1,"special":course>=2,"count":count,"duo":duo,"rounds":rounds,"practice":practice,"players":[],"skill":skill}
	for i in count:
		lobby.players.append({"face":i,"ready":false,"group":1 if i<locals else 0,"online":i<locals,"slot":i if i<locals else -1,"stamp":1 if i<locals else 0})
	seats=range(locals)
	seat_count=locals
	lobby_version+=1
	serial+=1
	connected=true
	return true

static func local_routes(interfaces: PackedStringArray) -> Array:
	var preferred=[]
	var others=[]
	for ip in interfaces:
		if ip.contains(":") or not ip.is_valid_ip_address() or ip in preferred or ip in others:
			continue
		if ip.begins_with("192.168."):
			preferred.append(ip)
		elif ip.begins_with("10.") or (ip.begins_with("172.") and int(ip.get_slice(".",1)) in range(16,32)):
			others.append(ip)
	var routes=preferred+others
	return ["127.0.0.1"] if routes.is_empty() else routes

# ENet already listens on the host's interfaces. This changes only the
# address in the organizer's invitation. Connected seats are untouched.
func next_route() -> bool:
	if mode!="host" or web_link or deliver.is_valid() or addresses.size()<2 or not state.is_empty():
		return false
	address=addresses[(addresses.find(address)+1)%addresses.size()]
	invite=address+":"+str(port)+"#"+pin
	return true

func open_hosted(options: Array,send: Callable) -> bool:
	var seconds=options[9] if options.size()==10 else C.DECISION_SECONDS
	if not seconds is int or seconds not in C.DECISION_TIMES:
		error="Choose a valid decision timer."
		return false
	if not open(options[2],options[3],options[4],options[5],options[6],false,C.NET_PORT,options[7],options[8] if options.size()>=9 else 0):
		return false
	lobby.clock=seconds
	for i in seats:
		lobby.players[i].group=0
		lobby.players[i].slot=-1
		lobby.players[i].stamp=0
		lobby.players[i].online=false
	seats=[]
	seat_count=0
	deliver=send
	host_report=preload("res://core/report.gd").new()
	mode="host"
	_rotate_key()
	return true

## origin is the deployment's own HTTP(S) origin. The key stays out of
## request paths and is sent only in the first game message.
func resume_web(origin: String, secret: String, locals: int) -> bool:
	if secret.length()!=48 or not secret.is_valid_hex_number(false):
		error="That rejoin link has expired."
		return false
	return web(origin,"",locals,[],secret)

func web(origin: String, key: String, locals: int, options: Array=[], secret: String="") -> bool:
	stop()
	error=""
	if locals<1 or locals>C.MAX_LOCAL:
		return _fail("Choose one to four local seats.")
	if not origin.begins_with("http://") and not origin.begins_with("https://"):
		return _fail("Open the private playtest link to connect.")
	address=origin.trim_suffix("/")
	var domain=address.get_slice("://",1)
	if domain=="" or domain.contains("/") or domain.contains("#") or domain.contains("?") or domain.contains("@"):
		return _fail("Please check the playtest address.")
	endpoint=("wss://" if address.begins_with("https://") else "ws://")+domain+"/room"
	pin=key.strip_edges().to_upper()
	if not secret.is_empty():
		token=secret
		status="Rejoining your private room…"
	elif options.is_empty():
		if pin.length()!=8 or not pin.is_valid_hex_number(false):
			return _fail("Enter the eight-character key from your host.")
		status="Joining a private party…"
	else:
		if options.size() not in [4,5,6]:
			return _fail("Check the room settings.")
		opening=["create",C.PROTOCOL,options[0],locals,options[1],options[2],options[3],options[4] if options.size()>4 else C.NORMAL]
		var course=options[5] if options.size()==6 else 0
		var seconds=C.online_clock(local_seconds)
		# Keep the original create packet for the default setting.
		if course!=0 or seconds!=C.DECISION_SECONDS:opening.append(course)
		if seconds!=C.DECISION_SECONDS:opening.append(seconds)
		status="Opening your private room…"
	mode="client"
	seat_count=locals
	if not _dial():
		return _fail("Room service unavailable. Local play is still available.")
	return true

func join(code: String, locals: int) -> bool:
	stop()
	error=""
	if locals<1 or locals>C.MAX_LOCAL:
		return _fail("Choose one to four local seats.")
	var parts=code.strip_edges().split("#")
	if parts.size()!=2 or parts[1].length()!=8 or not parts[1].is_valid_hex_number(false):
		return _fail("Paste the host address and the eight-character room key.")
	if parts[0].begins_with("https://") or parts[0].begins_with("http://"):
		return web(parts[0],parts[1],locals)
	var host=parts[0].split(":")
	pin=parts[1].to_upper()
	address=host[0].strip_edges()
	port=C.NET_PORT if host.size()==1 else int(host[1])
	if address.is_empty() or address.contains(" ") or host.size()>2 or (host.size()==2 and not host[1].is_valid_int()) or port<1 or port>65535:
		return _fail("Check the address and port.")
	mode="client"
	seat_count=locals
	status="Contacting host…"
	if not _dial():
		return _fail("Could not reach that room. Check the invitation.")
	return true

func _dial() -> bool:
	_dispose_peer()
	sent_hello=false
	handshake=0
	idle_seconds=0.0
	if endpoint!="":
		_bind(WebSocketMultiplayerPeer.new())
		peer.inbound_buffer_size=512*1024
		peer.outbound_buffer_size=128*1024
		return peer.create_client(endpoint)==OK
	_bind(ENetMultiplayerPeer.new())
	return peer.create_client(address,port,3)==OK

func _encode(message: Array) -> PackedByteArray:
	var data=var_to_bytes(message)
	if mode!="host":
		return data
	var packet=PackedByteArray()
	packet.resize(4)
	packet.encode_u32(0,data.size())
	packet.append_array(data.compress(FileAccess.COMPRESSION_ZSTD))
	return packet

func _transmit(id: int,data: PackedByteArray,realtime: bool) -> void:
	if id<0:
		if web_link:
			web_link.bus._deliver(-id,data,realtime)
			sent_bytes+=data.size()
		return
	if deliver.is_valid():
		deliver.call(id,data,realtime)
		sent_bytes+=data.size()
		return
	if not peer or peer.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTED:
		return
	if endpoint!="":
		peer.set_target_peer(1)
		if peer.put_packet(data)==OK:
			sent_bytes+=data.size()
		return
	# Disconnects can tear down ENet channels one poll before the high-level
	# peer changes status. Never enqueue a final input on a closed channel.
	var link=peer.get_peer(id)
	if not link or link.get_state()!=ENetPacketPeer.STATE_CONNECTED:
		return
	peer.set_target_peer(id)
	peer.transfer_channel=1 if realtime else 0
	peer.transfer_mode=MultiplayerPeer.TRANSFER_MODE_UNRELIABLE if realtime else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	if peer.put_packet(data)==OK:
		sent_bytes+=data.size()

func _send(id: int, message: Array, realtime: bool=false) -> void:
	_transmit(id,_encode(message),realtime)

func _broadcast(message: Array, realtime: bool=false) -> void:
	if owners.is_empty():
		return
	var data=_encode(message)
	for id in owners:
		_transmit(id,data,realtime)

func _on_peer(id: int) -> void:
	if mode=="host":
		deadlines[id]=HELLO_TIMEOUT

func _on_lost(id: int) -> void:
	if mode=="host":
		deadlines.erase(id)
		if not owners.has(id):
			return
		var who=owners[id]
		owners.erase(id)
		sequence.erase(id)
		last_updates.erase(id)
		next_repair.erase(id)
		for i in lobby.count:
			if lobby.players[i].group==who:
				lobby.players[i].online=false
				lobby.players[i].ready=false
				input_stream.release(i)
		for key in credentials:
			if credentials[key].group==who:
				credentials[key].wait=RECONNECT_WINDOW
		_lobby_changed()
	elif mode=="client" and id==1:
		connected=false

func _release(who: int) -> void:
	for i in lobby.count:
		var seat=lobby.players[i]
		if seat.group==who:
			table.forget(i)
			seat.group=0
			seat.stamp=0
			seat.ready=false
			seat.slot=-1
			seat.online=false
	for key in credentials.keys():
		if credentials[key].group==who:
			credentials.erase(key)
	_lobby_changed()

func _lobby_changed() -> void:
	if game and not state.is_empty() and authority():
		if mode=="host":game.seated=participants()
		participation.opportunity(state,participants())
	lobby_version+=1
	serial+=1
	if mode=="host":
		if host_report and not state.is_empty():host_report.attendance(self)
		_broadcast(["lobby",lobby,lobby_version])

func _reject(id: int,why: String) -> void:
	_send(id,["error",why])
	deadlines[id]=1.0

func _admit(id: int,p: Array,creating: bool=false) -> void:
	if owners.has(id) or p.size()!=5 or not p[1] is int or not p[2] is String or not p[3] is int or not p[4] is String:
		return
	if p[1]!=C.PROTOCOL:
		_reject(id,"Both players need the same game version.")
		return
	# Other admitted guests retain their private random rejoin
	# credentials if the host rotates the invitation.
	if p[4]=="" and p[2]!=pin:
		_reject(id,"Incorrect room key.")
		return
	var requested: int=p[3]
	var secret: String=p[4]
	var chosen=[]
	var who=0
	if secret!="":
		if not credentials.has(secret):
			_reject(id,"The old seat is no longer available.")
			return
		who=credentials[secret].group
		chosen=_for_device(lobby,who)
		if chosen.is_empty() or chosen.size()!=requested:
			_reject(id,"Rejoin with the original number of local players.")
			return
		var previous=owners.find_key(who)
		if previous!=null:
			# A stalled socket may survive longer than the client's timeout.
			# Protect a responsive connection. Only the same private credential
			# can move a silent device, including all of its couch seats.
			if (ticks-last_updates.get(previous,ticks))*C.TICK<STALE_LINK:
				_send(id,["occupied"])
				deadlines[id]=0.42
				return
			owners.erase(previous)
			sequence.erase(previous)
			last_updates.erase(previous)
			next_repair.erase(previous)
			for i in chosen:
				input_stream.release(i)
			_reject(previous,"Your seat resumed on another connection.")
		credentials[secret].wait=-1.0
	else:
		if not state.is_empty():
			_reject(id,"This match is already running.")
			return
		if requested<1 or requested>C.MAX_LOCAL:
			_reject(id,"Invalid seat count.")
			return
		for i in lobby.count:
			if lobby.players[i].group==0:
				chosen.append(i)
			if chosen.size()==requested:
				break
		if chosen.size()!=requested:
			_reject(id,"Not enough free seats in that room.")
			return
		who=1 if creating else 2
		var busy=lobby.players.map(func(row):return row.group)
		while busy.has(who):
			who+=1
		secret=Crypto.new().generate_random_bytes(24).hex_encode()
		credentials[secret]={"group":who,"wait":-1.0}
	for slot in chosen.size():
		var seat=chosen[slot]
		if p[4]=="":lobby.players[seat].stamp=lobby_version+1
		lobby.players[seat].slot=slot
		lobby.players[seat].group=who
		lobby.players[seat].online=true
		lobby.players[seat].ready=false
	credentials[secret].via_link=id<0
	owners[id]=who
	deadlines.erase(id)
	sequence[id]=-1
	last_updates[id]=ticks
	_send(id,["welcome",who,chosen,secret])
	_lobby_changed()
	if deliver.is_valid() and who==1:
		_send(id,["admin",pin,table.reports.keys()])
	if not state.is_empty():
		_send(id,["match",game_number,ticks,state])
		if who==1 and host_report and host_report.closed:
			_send(id,["book",game_number,host_report.book])
	else:
		# A resuming player may have missed a trip back to the lobby.
		_send(id,["reset",game_number])

func _owns(id: int, idx: int) -> bool:
	return idx>=0 and idx<lobby.count and owners.get(id,-1)==lobby.players[idx].group

# A sound clock alone does not prove that the guest received its board.
# Compare phase and response counts on the existing keepalive. A missed
# scoreboard has no subsequent phase transition to repair it automatically.
func _progress() -> int:
	if state.is_empty():return 0
	if state.phase!="live" or state.desk.is_empty():return snapshot_count()
	var d=state.desk
	var stage=["open","watch","reveal","done"].find(d.phase)
	return ((d.window+1)*4+stage)*(C.MAX_PLAYERS+1)+d.picks.size()

func _heartbeat() -> Array:
	var version=lobby_version if not lobby.is_empty() and pending_seats.is_empty() else -1
	var need_report=manages() and state.get("phase")=="finish" and state.practice<0 and download_book.is_empty()
	return ["ping",Time.get_ticks_msec(),game_number,version,state.get("epoch",-1),_progress(),need_report]

func _repair(id: int,p: Array) -> void:
	if p.size()!=7 or not p[6] is bool or ticks<next_repair.get(id,0):return
	for k in range(2,6):
		if not p[k] is int:return
	var stale_match=p[2]!=game_number
	var restore_roster=stale_match or p[3]!=lobby_version
	var restore_board=stale_match or p[4]!=state.get("epoch",-1) or p[5]!=_progress()
	var report=owners.get(id)==1 and host_report and host_report.closed and state.get("phase")=="finish"
	if not restore_roster and not restore_board and not (report and p[6]):return
	# A reliable message may just be in transit. Allow its normal round
	# trip first, then bound refresh cost to one unicast per heartbeat.
	if ticks-sent_reliable<REPAIR_GRACE_FRAMES:return
	next_repair[id]=ticks+HEARTBEAT_FRAMES
	if stale_match or (state.is_empty() and restore_board):_send(id,["reset",game_number])
	if restore_roster:_send(id,["lobby",lobby,lobby_version])
	if not state.is_empty() and (restore_roster or restore_board):_send(id,["match",game_number,ticks,state])
	if report and (restore_board or p[6]):_send(id,["book",game_number,host_report.book])

func _host_packet(id: int,p: Array) -> void:
	if p[0]=="hello":
		_admit(id,p)
		return
	if not owners.has(id):
		return
	last_updates[id]=ticks
	match p[0]:
		"ping":
			if p.size()==7 and p[1] is int:
				if id<0 or deliver.is_valid():_send(id,["pong",p[1]])
				_repair(id,p)
		"ready":
			if p.size()==4 and p[1]==game_number and p[2]==lobby.layout and p[3] is bool and state.is_empty() and owners[id]>1:
				var changed=false
				for seat in lobby.players:
					if seat.group==owners[id] and seat.ready!=p[3]:
						seat.ready=p[3]
						changed=true
				if changed:_lobby_changed()
		"launch","rematch","remove","swap","options":
			if not deliver.is_valid() or owners[id]!=1 or p.size()<2 or not p[1] is int or game_number!=p[1]:
				return
			if p[0]=="launch" and state.is_empty() and p.size()==3:
				if p[2]==lobby_version: launch()
				else: _send(id,["roster_changed"])
			elif p[0]=="rematch" and state.get("phase")=="finish" and p.size()==3 and p[2] is String:
				rematch(p[2])
			elif p[0]=="options" and p.size()==4 and p[2] is int and p[3] is Dictionary:
				if not apply_options(p[2],p[3]): _send(id,["roster_changed"])
			elif p[0]=="swap" and p.size()==5 and p[2] is int and p[3] is int and p[4] is int:
				swap_seats(p[3],p[4],p[2])
			elif p[0]=="remove" and p.size()==5 and p[2] is int and p[3] is int and p[4] is int and p[2]==lobby_version:
				if remove_guest(p[3],p[4]):
					_send(id,["admin",pin,table.reports.keys()])
		"leave":
			var who=owners[id]
			_on_lost(id)
			_release(who)
			if peer and id>1: peer.disconnect_peer(id)
		"face":
			if p.size()==4 and p[1] is int and p[2] is int and p[3] is int and _owns(id,p[1]) and lobby.players[p[1]].slot==p[3]:
				_face(p[1],p[2])
		"cheer":
			if p.size()==4 and p[1]==game_number and p[2] is int and p[3] is int and _owns(id,p[2]):
				_publish(p[2],p[3])
		"flag":
			if p.size()==4 and p[1] is int and p[2] is int and p[3] is int and lobby_version==p[3] and _owns(id,p[1]):
				if table.flag(lobby.players,p[1],p[2]) and deliver.is_valid():
					for host_id in owners:
						if owners[host_id]==1:
							_send(host_id,["flagged",p[2]])
		"choice":
			if game and p.size()==7 and p[1] is int and p[1]==game_number and p[2] is int and _owns(id,p[2]) and p[3] is int and p[4] is String and p[5] is int and p[6] is int:
				var verdict=CLOSED if p[3]!=state.epoch else REFUSED
				if game.decide(p[2],p[3],p[4],p[5],p[6]):
					participation.accepted(p[2],p[3],p[4])
					verdict=ACCEPTED
					if p[4]=="call": _crowd()
					else: _full_state()
				# Same ordered channel as the updated board or call. Never
				# broadcast a private offer or the reason it was rejected.
				_send(id,["decision",game_number,p[2],p[3],verdict])
		"keys":
			if not game or p.size()!=5 or not p[1] is int or not p[2] is int or p[1]!=game_number or p[2]!=state.epoch or state.phase!="live" or not p[3] is int or not p[4] is Array:
				return
			if sequence[id]>=p[3] or p[4].size()>C.MAX_LOCAL:
				return
			if input_stream.receive(_for_device(lobby,owners[id]),p[4],p[3]):
				sequence[id]=p[3]

func _client_packet(p: Array) -> void:
	idle_seconds=0.0
	match p[0]:
		"pong":
			if p.size()==2 and p[1] is int:
				rtt=clampi(Time.get_ticks_msec()-p[1],0,9999)
		"book":
			if manages() and p.size()==3 and p[1]==game_number and state.get("phase")=="finish" and p[2] is Dictionary:
				var report=preload("res://core/report.gd").receive(p[2],state)
				if not report.is_empty():download_book=report
		"admin":
			if manages() and p.size()==3 and p[1] is String and p[2] is Array:
				pin=p[1]
				invite=address+"/#"+pin
				table.reports.clear()
				for i in p[2]:
					if i is int: table.reports[i]=[]
		"flagged":
			if manages() and p.size()==2 and p[1] is int and p[1]>=0 and p[1]<lobby.get("count",0):
				table.reports[p[1]]=[]
				table.notice="A guest flagged P%d. See Players in the room menu."%(p[1]+1)
		"decision":
			if connected and p.size()==5 and p[1]==game_number and p[2] is int and p[3] is int and p[4] in [ACCEPTED,CLOSED,REFUSED]:
				_receive_decision(p[2],p[3],p[4])
		"welcome":
			if p.size()!=4 or not p[1] is int or not p[2] is Array or not p[3] is String:
				return
			if p[1]<1 or p[1]>C.MAX_PLAYERS or p[2].size()!=seat_count or not Checkpoint._distinct(p[2],C.MAX_PLAYERS):return
			_clear_submissions()
			input_stream.reset()
			group=p[1]
			# Keep the old roster intact if this arrives one frame before
			# a different table after a missed rematch.
			pending_seats=p[2]
			token=p[3]
			connected=true
			opening=[]
			waiting_for_link=false
			reconnect_age=0
			status=""
			last_snapshot=-1
			last_frame=-1
			serial+=1
		"roster_changed":
			table.notice="The roster changed. Check the current seats and try again."
		"occupied":
			# Keep the credential for a retry even if the previous socket
			# hasn't disconnected yet. Never turn this into a fresh join.
			if not connected and not token.is_empty():
				waiting_for_link=true
				retry_in=0.45
		"error":
			if p.size()==2: _fail(str(p[1]).left(120))
		"closed":
			_fail("The host closed the room.")
		"cheer":
			if connected and not lobby.is_empty() and p.size()==4 and p[1]==game_number and p[2] is int and p[3] is int and p[2]>=0 and p[2]<lobby.count:
				table.accept(p[2],p[3],ticks)
		"lobby":
			if connected and p.size()==3 and p[1] is Dictionary and p[2] is int:
				if not lobby.is_empty() and p[2]<lobby_version:return
				if not Options.roster(p[1]):return
				var assigned=_for_device(p[1],group)
				if assigned.is_empty() or assigned.size()!=seat_count:return
				if not pending_seats.is_empty() and assigned!=pending_seats:return
				if not state.is_empty() and (seats!=assigned or not Options.matches(p[1],state)):
					if pending_seats.is_empty():return
					state={}
					download_book={}
					table.clear()
					acknowledged=-1
				pending_seats=[]
				if not lobby.is_empty():
					table.realign(lobby.players,p[1].players)
				seats=assigned
				lobby=p[1]
				lobby_version=p[2]
				serial+=1
		"reset":
			if not connected or p.size()!=2 or not p[1] is int or p[1]<game_number:
				return
			_clear_submissions()
			state={}
			download_book={}
			table.clear()
			acknowledged=-1
			game_number=p[1]
			serial+=1
		"match":
			if not connected or p.size()!=4 or not p[1] is int or not p[2] is int or not p[3] is Dictionary:
				return
			if p[1]<game_number or p[2]<last_snapshot or not Checkpoint.snapshot(p[3]):
				return
			if not pending_seats.is_empty() or (not lobby.is_empty() and not Options.matches(lobby,p[3])):return
			if p[1]==game_number and not state.is_empty() and p[3].epoch<state.epoch:
				return
			var same_stage=game_number==p[1] and not state.is_empty() and state.epoch==p[3].epoch
			if same_stage and (state.phase!=p[3].phase or state.contest!=p[3].contest or state.duration!=p[3].duration):return
			if game_number!=p[1]:
				_clear_submissions()
				download_book={}
				table.clear()
			game_number=p[1]
			last_snapshot=p[2]
			# Fast frames travel on a different channel. They carry the clock
			# and live motion, never the bets, wallet, loans or side market.
			# Apply a delayed authoritative change without rewinding play.
			if same_stage and p[2]<last_frame:
				p[3].timer=state.timer
				if state.phase=="live":
					p[3].arena=state.arena
			if not same_stage:
				input_stream.reset()
				acknowledged=-1
			state=p[3]
			_update_clock(not same_stage)
			serial+=1
		"crowd":
			if connected and p.size()==4 and state.get("phase")=="live" and p[1]==game_number and p[2]==state.epoch and p[3] is Dictionary and Checkpoint.desk(p[3],state.seats.size()):
				state.desk=p[3]
		"frame":
			if connected and not state.is_empty() and p.size() in [6,7] and p[1]==game_number and p[2]==state.epoch and p[3] is int and p[3]>maxi(last_frame,last_snapshot):
				if not p[4] is float or not is_finite(p[4]) or p[4]<0.0 or p[4]>state.duration or not p[5] is Array:
					return
				if state.phase=="live" and not Wire.unpack(state.arena,p[5]):
					return
				if p.size()==7 and p[6] is PackedInt64Array and group>=0 and group<p[6].size():
					acknowledged=clampi(p[6][group],-1,ticks)
				last_frame=p[3]
				state.timer=p[4]
				_update_clock(false)

# A client sees the server's clock one trip late and its choice needs a
# second trip to get there. Only adjust what we show and sound. Keep the
# authority's timer, animations and acceptance of last-moment input intact.
func _update_clock(new_phase: bool) -> void:
	if new_phase:choice_clock=INF
	if state.phase not in CHOICES:return
	var budget=maxf(0.0,state.timer-minf(C.MAX_CLOCK_ALLOWANCE,rtt*0.001))
	# A packet burst or a shorter ping must not count the last second twice.
	choice_clock=minf(choice_clock,0.0 if budget<0.0005 else budget)

func choice_left(s: Dictionary) -> float:
	if mode!="client" or s.phase not in CHOICES:return s.timer
	return minf(choice_clock,s.timer)

func _read_packets() -> void:
	peer.poll()
	var budget=96
	while peer and peer.get_available_packet_count()>0 and budget>0:
		budget-=1
		var id=peer.get_packet_peer()
		var packet=peer.get_packet()
		received_bytes+=packet.size()
		if mode=="client":
			if id!=1 or packet.size()<=4 or packet.size()>MAX_DOWN:
				continue
			var length=packet.decode_u32(0)
			if length<=0 or length>MAX_DOWN:
				continue
			packet=packet.slice(4).decompress(length,FileAccess.COMPRESSION_ZSTD)
		elif packet.size()>MAX_UP or packet.size()<4:
			continue
		var msg=bytes_to_var(packet)
		if not msg is Array or msg.is_empty() or not msg[0] is String:
			continue
		if mode=="host":
			_host_packet(id,msg)
		else:
			_client_packet(msg)

func _keep_alive(dt: float) -> void:
	if mode=="host":
		for id in deadlines.keys():
			deadlines[id]-=dt
			if deadlines[id]<0:
				deadlines.erase(id)
				if peer and id>1: peer.disconnect_peer(id)
		for key in credentials.keys():
			var entry=credentials[key]
			if entry.wait<0:
				continue
			entry.wait-=dt
			if entry.wait<=0:
				_release(entry.group)
		return
	if mode!="client":
		return
	var link=peer.get_connection_status()
	if connected and link==MultiplayerPeer.CONNECTION_CONNECTED:
		if ticks%HEARTBEAT_FRAMES==0:
			_send(1,_heartbeat())
		if endpoint!="":
			idle_seconds+=dt
			if idle_seconds>HELLO_TIMEOUT:
				connected=false
				_dial()
			return
		if ticks%60==0:
			var remote=peer.get_peer(1)
			if remote:
				rtt=roundi(remote.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
		return
	connected=false
	handshake+=dt
	if link==MultiplayerPeer.CONNECTION_CONNECTED and not sent_hello:
		_send(1,opening if not opening.is_empty() else ["hello",C.PROTOCOL,pin,seat_count,token])
		sent_hello=true
	if token!="":
		status="Waiting for your previous connection…" if waiting_for_link else "Rejoining your private room…"
		reconnect_age+=dt
		if reconnect_age>=RECONNECT_WINDOW:
			_fail("This seat is still in use on the original device." if waiting_for_link else "Connection lost. The host did not respond in time.")
			return
		if link==MultiplayerPeer.CONNECTION_DISCONNECTED or handshake>HELLO_TIMEOUT:
			retry_in-=dt
			if retry_in<=0:
				_dial()
				retry_in=1.0
	elif handshake>=HELLO_TIMEOUT or link==MultiplayerPeer.CONNECTION_DISCONNECTED:
		_fail("No answer. Check the invitation and UDP reachability." if endpoint=="" else "Room service unavailable. Check the playtest link or try local play.")

static func _for_device(info: Dictionary,who: int) -> Array:
	if not info.get("players") is Array or info.players.size()>C.MAX_PLAYERS:
		return []
	var indices=[]
	var slots=[]
	for i in info.players.size():
		var p=info.players[i]
		if not p is Dictionary or not p.get("slot") is int or not p.get("group") is int:
			return []
		if p.group==who:
			if p.slot<0 or p.slot>=C.MAX_LOCAL or p.slot in slots:
				return []
			slots.append(p.slot)
			indices.append(i)
	indices.sort_custom(func(a,b):return info.players[a].slot<info.players[b].slot)
	return indices

func couch_handoffs() -> bool:
	if solo_trial or training():return false
	return mode=="couch" and not lobby.is_empty() and state.get("phase")!="finish" and not state.get("lesson",false)

func assign_couch(people: Array) -> bool:
	if not couch_handoffs() or people.is_empty() or people.size()>C.MAX_LOCAL:return false
	for i in people:
		if not i is int or i<0 or i>=lobby.count or people.count(i)!=1:return false
	if seats==people:return true
	for i in lobby.count:
		var slot=people.find(i)
		var player=lobby.players[i]
		if player.online!=(slot>=0):table.forget(i)
		player.group=1 if slot>=0 else 0
		player.slot=slot
		player.online=slot>=0
		player.stamp=player.group
	seats=people.duplicate()
	seat_count=seats.size()
	if game:game.seated=seats.duplicate()
	_lobby_changed()
	return true

func _reset_ready() -> void:
	if mode=="couch":return
	lobby.layout+=1
	for row in lobby.players: row.ready=false

func unconfirmed() -> Array:
	if lobby.is_empty() or not state.is_empty():return []
	var guests=[]
	for i in lobby.count:
		var row=lobby.players[i]
		if row.group>1 and (not row.online or not row.ready):guests.append(i)
	return guests

func ready_here() -> bool:
	return connected and not seats.is_empty() and not lobby.is_empty() and lobby.players[seats.front()].ready

func confirm_ready(value: bool) -> bool:
	if mode!="client" or group<=1 or not connected or lobby.is_empty() or not state.is_empty():return false
	_send(1,["ready",game_number,lobby.layout,value])
	return true

func apply_options(version: int,proposal: Dictionary) -> bool:
	if not manages() or not state.is_empty() or lobby.is_empty() or version!=lobby_version:return false
	if not Options.valid(lobby,proposal):return false
	if mode!="couch" and proposal.get("clock",C.DECISION_SECONDS)==0:return false
	if proposal==Options.current(lobby):return true
	if mode=="client":
		_send(1,["options",game_number,version,proposal])
		return true
	var before=lobby.players.duplicate()
	Options.replace(lobby,proposal)
	if mode=="couch":local_seconds=lobby.clock
	_reset_ready()
	table.realign(before,lobby.players)
	if not deliver.is_valid():
		seats=_for_device(lobby,group)
	_lobby_changed()
	if deliver.is_valid():
		for id in owners:
			if owners[id]==1:_send(id,["admin",pin,table.reports.keys()])
	return true

func swap_seats(a: int,b: int,version: int) -> bool:
	if not manages() or not state.is_empty() or lobby.is_empty() or version!=lobby_version:
		return false
	if a<0 or b<0 or a==b or a>=lobby.count or b>=lobby.count:
		return false
	if mode=="client":
		_send(1,["swap",game_number,version,a,b])
		return true
	var before=lobby.players.duplicate()
	lobby.players[a]=before[b]
	lobby.players[b]=before[a]
	_reset_ready()
	table.realign(before,lobby.players)
	if not deliver.is_valid():
		seats=_for_device(lobby,group)
	_lobby_changed()
	return true

func _face(i: int,face: int) -> bool:
	if not state.is_empty() or face<0 or face>=C.MAX_PLAYERS:
		return false
	var old=lobby.players[i].face
	for player in lobby.players:
		if player.face==face:
			if player.group!=0 and player.group!=lobby.players[i].group:
				return false
			player.face=old
			break
	lobby.players[i].face=face
	_lobby_changed()
	return true

func face(i: int, choice: int) -> void:
	if i not in seats:
		return
	if authority():
		_face(i,choice)
	elif connected:
		_send(1,["face",i,choice,lobby.players[i].slot])

func rematch(choice: String="lobby") -> bool:
	if choice not in ["lobby","same","switch"] or lobby.is_empty():return false
	if choice!="lobby" and (lobby.practice<0 or state.get("phase")!="finish"):return false
	if manages() and mode=="client" and state.get("phase")=="finish":
		_send(1,["rematch",game_number,choice])
		return true
	if not authority() or lobby.is_empty() or (not state.is_empty() and state.phase!="finish"):
		return false
	if choice!="lobby":
		if choice=="switch":
			if lobby.twist:lobby.special=not lobby.special
			lobby.twist=not lobby.twist
			_lobby_changed()
		launch()
		return true
	game=null
	state={}
	input_stream.reset()
	if mode=="host":
		_broadcast(["reset",game_number])
	_reset_ready()
	_lobby_changed()
	return true

const Drill=preload("res://core/drill.gd")

func training() -> bool:
	return mode=="couch" and game is Drill

func launch_trial(k: int) -> bool:
	if mode not in ["off","couch"] or k<0 or k>=C.TRIAL_SEEDS.size():return false
	if not open(C.TRIAL_SEATS[k],1,k==C.TRIAL_CREW,C.ROUNDS,k/4,false,C.NET_PORT,C.NORMAL,k%4):return false
	solo_trial=true
	launch(C.TRIAL_SEEDS[k])
	return not state.is_empty()

func launch_drill(which: int,progress: int=0) -> bool:
	if mode not in ["off","couch"] or which not in [0,1,2]:return false
	if not open(4 if which==2 else 2,1,which==2,C.ROUNDS,which):return false
	game_number+=1
	game=Drill.new()
	game.teach(which,progress)
	state=game.s
	_full_state()
	return true

func exercise(retry: bool=false) -> bool:
	if not training():return false
	if not (game.repeat_step() if retry else game.run_step()):return false
	state.drill.release=true
	_full_state()
	return true

func waits_for_players() -> bool:
	if mode!="couch" or not untimed or state.is_empty() or state.get("lesson",false) or training():return false
	match state.phase:
		"roll","buy","upgrade","rent","owner":return state.actor in seats
		"sale":return state.sale.bidders.any(func(i):return i in seats)
		"market","bet","brief":return true
	return false

func practice_skip() -> bool:
	if mode!="couch" or state.get("phase")!="brief" or training() or state.get("lesson",false):return false
	if state.duration-state.timer<C.PRACTICE_SKIP_AFTER:return false
	return waits_for_players() or (seats.size()==1 and state.get("practice",-1)>=0)

func start_practice() -> bool:
	if not practice_skip():return false
	game._stage("countdown",C.COUNTDOWN)
	_full_state()
	return true

func launch_lesson(role: String="") -> bool:
	if not open(4,1,false,C.ROUNDS,-1,false):
		return false
	game_number+=1
	game=preload("res://core/lesson.gd").new()
	game.teach(role)
	state=game.s
	_full_state()
	return true

func launch(seed_value: int = -1) -> void:
	if manages() and mode=="client" and state.is_empty():
		_send(1,["launch",game_number,lobby_version])
		return
	if not authority() or lobby.is_empty() or (not state.is_empty() and state.phase!="finish"):
		return
	if seed_value==-1:
		seed_value=randi()
	game_number+=1
	participation=Report.Participation.new()
	table.clear()
	game=Match.new()
	game.decision_seconds=local_seconds if mode=="couch" else C.online_clock(lobby.get("clock",C.DECISION_SECONDS))
	game.start(lobby.count,lobby.duo,lobby.rounds,seed_value,lobby.players.map(func(row):return row.face),lobby.practice,lobby.twist,lobby.skill,lobby.special,participants())
	state=game.s
	last_epoch=-1
	_full_state()

func _full_state() -> void:
	if state.get("phase") in ["owner","live"]:participation.opportunity(state,participants())
	if mode=="host":
		_broadcast(["match",game_number,ticks,state])
		if host_report:
			host_report.observe(self)
			if host_report.closed and state.phase=="finish":
				for id in owners:
					if owners[id]==1:
						_send(id,["book",game_number,host_report.book])
	if last_epoch!=state.epoch:
		input_stream.reset()
	last_epoch=state.epoch
	serial+=1
	sent_reliable=ticks

func choose(i: int,epoch: int,command: String,option: int=0,amount: int=0) -> bool:
	if i not in seats or state.is_empty() or not connected or not pending_seats.is_empty():
		return false
	if authority():
		var accepted=game.decide(i,epoch,command,option,amount)
		if accepted:
			participation.accepted(i,epoch,command)
			if command=="call": _crowd()
			else: _full_state()
		return accepted
	if epoch!=state.epoch or waiting(i):return false
	submissions[i]={"epoch":epoch,"command":command,"sending":true}
	_send(1,["choice",game_number,i,epoch,command,option,amount])
	return true

func participants() -> Array:
	var active=[]
	for i in lobby.count:
		if lobby.players[i].online:
			active.append(i)
	return active

func flush_closing(dt: float) -> void:
	for i in range(closing.size()-1,-1,-1):
		var pending=closing[i]
		pending[1]-=dt
		var socket=pending[0]
		if socket.get_connection_status()!=MultiplayerPeer.CONNECTION_DISCONNECTED:
			socket.poll()
		if socket.get_connection_status()==MultiplayerPeer.CONNECTION_DISCONNECTED or pending[1]<=0.0:
			socket.close()
			if pending.size()>2 and pending[2] is FileAccess:pending[2].close()
			closing.remove_at(i)

func tick(dt: float,moves: Dictionary={}) -> void:
	if not closing.is_empty():
		flush_closing(dt)
	ticks+=1
	if web_link:web_link.tick(self,dt)
	if peer:
		if peer.get_connection_status()!=MultiplayerPeer.CONNECTION_DISCONNECTED:
			_read_packets()
		_keep_alive(dt)
	elif deliver.is_valid():
		_keep_alive(dt)
	if state.is_empty() or not connected or not pending_seats.is_empty():
		return
	outgoing+=dt
	if mode=="client":
		state.timer=maxf(0,state.timer-dt)
		_update_clock(false)
		if state.phase=="live":
			var inputs=input_stream.collect(seats,moves,ticks)
			if input_stream.immediate or outgoing>=C.INPUT_INTERVAL:
				_send(1,["keys",game_number,state.epoch,ticks,inputs],true)
				outgoing=0.0
		return
	if state.phase=="finish":
		return
	var all_moves={}
	for i in seats:
		if moves.has(i):
			all_moves[i]=moves[i]
	input_stream.consume(all_moves,dt)
	var before=snapshot_count()
	var desk=state.desk.get("phase")
	var elapsed=dt
	if waits_for_players():
		# Let bots decide and all-answered ballots close normally. Only
		# the timeout itself is held. Arenas still receive every tick.
		var floor_time=minf(C.TICK,state.duration)
		state.timer=maxf(floor_time,state.timer)
		elapsed=minf(dt,maxf(0.0,state.timer-floor_time))
	game.tick(elapsed,participants(),all_moves)
	if state.phase=="live" and desk!=state.desk.get("phase"):
		_crowd()
	if state.epoch!=last_epoch or before!=snapshot_count():
		_full_state()
	elif mode=="host" and not owners.is_empty():
		if state.phase=="live":
			if outgoing<PACE:return
			var receipts=PackedInt64Array()
			receipts.resize(C.MAX_PLAYERS+1)
			receipts.fill(-1)
			for id in owners:
				receipts[owners[id]]=sequence.get(id,-1)
			_broadcast(["frame",game_number,state.epoch,ticks,state.timer,Wire.pack(state.arena),receipts],true)
		# Sampling this modulo only at the 20 Hz motion cadence can skip
		# every single board pulse, depending on the last phase boundary.
		elif ticks%C.CLOCK_TICKS==0:
			_broadcast(["frame",game_number,state.epoch,ticks,state.timer,[]],true)
		outgoing=0.0

func _crowd() -> void:
	if mode=="host":
		if host_report:host_report.observe(self)
		_broadcast(["crowd",game_number,state.epoch,state.desk])

func snapshot_count() -> int:
	if state.phase=="sale": return state.sale.ready.size()
	if state.phase=="market":
		return state.market.picks.size()
	return state.bets.size()

func _rotate_key() -> void:
	pin=Crypto.new().generate_random_bytes(4).hex_encode().to_upper()
	invite=address+":"+str(port)+"#"+pin

func _publish(i: int,code: int) -> bool:
	if state.is_empty() or not lobby.players[i].online or not table.accept(i,code,ticks):
		return false
	if mode=="host":
		_broadcast(["cheer",game_number,i,code])
	return true

func react(i: int,code: int) -> bool:
	if not connected or state.is_empty() or i not in seats or not table.allowed(i,code,ticks):
		return false
	if authority():
		return _publish(i,code)
	if table.accept(i,code,ticks):
		_send(1,["cheer",game_number,i,code])
		return true
	return false

func report(i: int) -> bool:
	if mode!="client" or not connected or i<0 or i>=lobby.count or i in seats:
		return false
	if lobby.players[i].group<=1 or table.sent.has(i):
		return false
	_send(1,["flag",seats[0],i,lobby_version])
	table.sent[i]=true
	return true

func remove_guest(i: int,expected_group: int) -> bool:
	if not manages() or mode=="couch" or i<0 or i>=lobby.count:
		return false
	var who=lobby.players[i].group
	if who<=1 or who!=expected_group:
		return false
	if mode=="client":
		_send(1,["remove",game_number,lobby_version,i,who])
		return true
	# Replace the entire connection, including any split-screen seats.
	_rotate_key()
	for id in owners.keys():
		if owners[id]==who:
			_on_lost(id)
			_reject(id,"The host removed this connection.")
	_release(who)
	return true
