extends SceneTree
## Loopback socket test with independent ENet endpoints, no public server.
const Room=preload("res://network/room.gd")
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
var host=Room.new()
var a=Room.new()
var b=Room.new()
var invite=""
var passed=0
var failed=0

func check(ok: bool,description: String) -> void:
	if ok:
		passed+=1
	else:
		failed+=1
		printerr("FAIL ",description, "   ",a.status," ",a.error, " / ", b.status," ",b.error)

func spin(frames: int=15,dt: float=C.TICK) -> void:
	for _i in frames:
		host.tick(dt)
		a.tick(dt,{2:{"dir":Vector2.LEFT,"a":true,"b":false}})
		b.tick(dt)
		OS.delay_usec(800)

func _initialize() -> void:
	var port=randi_range(35000,58000)
	if not host.open(8,2,false,C.QUICK,-1,true,port):
		printerr("FAIL could not host")
		quit(1)
		return
	invite="127.0.0.1:"+str(port)+"#"+host.pin
	var direct=Room.local_routes(["10.0.0.1","172.15.1.1","172.31.1.2","192.168.1.9",
		"::1","10.0.0.1","999.3.3.3","172.32.0.1","203.0.113.12"])
	check(direct==["192.168.1.9","10.0.0.1","172.31.1.2"],"show only distinct private addresses")
	check(Room.local_routes(["::1","127.0.0.1"])==["127.0.0.1"],"offline fallback")
	var routes=host.addresses
	host.addresses=[host.address,"192.168.35.5" if host.address!="192.168.35.5" else "10.0.0.65"]
	var original=host.invite
	var credential=host.pin
	check(host.next_route() and host.invite!=original and host.pin==credential,"select the right network, retain key")
	check(a.join(invite,2),"local guests dial")
	spin(50)
	if not a.connected or a.seats.is_empty():
		printerr("FAIL join ",a.error)
		quit(1)
		return
	check(a.seats==[2,3],"two remote seats")
	check(host.next_route() and host.invite==original and not a.next_route(),"host can wrap invitations, guests cannot")
	host.addresses=routes
	spin()
	check(a.connected and a.seats==[2,3],"invite route does not disturb connected players")
	var bad_key = "00000000" if host.pin!="00000000" else "12345678"
	b.join("127.0.0.1:"+str(port)+"#"+bad_key,1)
	spin(36)
	check(not b.connected and b.error.contains("key"),"reject incorrect key")
	check(b.join(invite,4),"second client tries four")
	spin(45)
	check(b.connected and b.seats==[4,5,6,7],"eight peer-owned seats")
	check(host.participants().size()==8,"all human roster")
	check(a.confirm_ready(true),"ready two seats")
	spin()
	check(a.ready_here() and not b.ready_here() and host.unconfirmed()==[4,5,6,7],"ENet confirms only the sending device")
	check(a.confirm_ready(false),"withdraw two seats")
	spin()
	check(not a.ready_here() and host.unconfirmed().size()==6,"ready toggle reversible")
	a.face(2,3)
	spin()
	check(b.lobby.players[2].face==3 and host.lobby.players[3].face==2,"cast swap replicates")
	a.face(2,5)
	spin()
	check(host.lobby.players[2].face==3,"cannot steal someone else's cast member")
	var version=host.lobby_version
	check(not a.swap_seats(0,2,a.lobby_version),"guests cannot edit teams")
	check(host.swap_seats(0,3,version) and not host.swap_seats(3,0,version),"stale layout ignored")
	spin()
	check(host.seats==[3,1] and a.seats==[2,0] and b.seats==[4,5,6,7],"preserve each control binding")
	check(a.lobby.players[0].face==2 and b.lobby.players[3].face==0,"avatars stay with controllers")
	a.peer.close()
	spin(12)
	spin(120)
	check(a.connected and a.seats==[2,0],"restore controller order after a lobby reconnect")
	check(host.swap_seats(3,0,host.lobby_version),"undo change")
	spin(18)
	check(a.seats==[2,3] and host.seats==[0,1],"both clients receive return move")
	host.launch(222)
	check(not host.swap_seats(0,1,host.lobby_version),"seat edits end at launch")
	spin(10)
	check(a.state.phase=="roll" and b.state.phase=="roll","all peers load")
	check(a.react(2,1) and not a.react(2,0),"per-seat rate limit")
	check(not a.react(3,999) and not a.react(4,1),"phrase and identity checked locally")
	a._send(1,["cheer",1,4,1])
	a._send(1,["cheer",1,3,40])
	spin()
	check(host.table.bubbles.keys()==[2] and b.table.bubbles[2].code==1,"host accepts owned reactions only")
	b.table.mute(2)
	check(not b.table.bubbles.has(2),"muting is immediate")
	b.table.block(b.lobby.players,2)
	check(b.table.blocked.has(3) and not b.table.blocked.has(4),"block a connection")
	a.react(3,3)
	spin()
	check(host.table.bubbles.has(3) and not b.table.bubbles.has(3),"block leaves other screens untouched")
	check(b.report(2) and not b.report(2) and not b.report(1) and not b.report(5),"one host report per target")
	spin()
	check(host.table.reports.has(2) and a.table.reports.is_empty(),"reports are private to the host")
	var opener=host.state.actor
	var source=host if opener in host.seats else a if opener in a.seats else b
	var impersonator=b if source==a else a
	impersonator._send(1,["choice",1,opener,host.state.epoch,"roll",0,0])
	spin()
	check(host.state.phase=="roll","host rejects spoofed seat")
	check(source.choose(opener,host.state.epoch,"roll"),"selected opener acts")
	spin()
	check(a.state.die==host.state.die and b.state.phase=="move","authoritative dice replicated")
	var guard=0
	# Simulate unattended turns up to the target seat, including the case
	# where it opened this round and has to wait for the next one.
	var budget=ceili((C.MAX_PLAYERS*6*C.DECISION_SECONDS+240)/0.18)
	while guard<budget and (host.state.actor!=2 or host.state.phase!="roll"):
		spin(1,0.18)
		guard+=1
	if guard>=budget:
		printerr("FAIL guest turn ",host.state.phase," round ",host.state.round)
		quit(1)
		return
	spin(4)
	check(a.choose(2,a.state.epoch,"roll"),"client roll")
	spin()
	check(host.state.phase=="move","client action applied")
	# Force a real market, then remove a peer while its wager is in escrow.
	host.game._prepare(0,[[0],[1]],false,1,-1,[],0,0)
	host.game._contract(1,1,50,false)
	host.state.contract.guest=0
	host.state.contract.game=0
	host.state.contract.bounty=false
	host._full_state()
	spin()
	a.choose(2,a.state.epoch,"bet",0,30)
	b.choose(4,b.state.epoch,"bet",1,100)
	spin()
	check(B.bet_of(host.state,2).get("amount")==30,"remote stake")
	# A lossy clock can overtake a reliable escrow snapshot on the wire.
	var fixture=Room.new()
	fixture.connected=true
	fixture._client_packet(["match",1,1,host.state.duplicate(true)])
	var newer=host.state.duplicate(true)
	B.stake(newer,newer.contest.sides,5,1,60)
	fixture._client_packet(["frame",1,newer.epoch,4,4.25,[]])
	fixture._client_packet(["match",1,2,newer])
	check(B.bet_of(fixture.state,5).get("amount")==60 and fixture.state.timer==4.25,"clock cannot swallow a late bet or rewind")
	fixture._client_packet(["match",1,1,host.state.duplicate(true)])
	check(B.bet_of(fixture.state,5).get("amount")==60,"ignore older reliable state")
	for bad in [NAN,INF,-0.1,newer.duration+1]:
		fixture._client_packet(["frame",1,newer.epoch,5,bad,[]])
		check(fixture.last_frame==4 and fixture.state.timer==4.25,"invalid clock cannot claim a frame")
	for issue in [{"epoch":0},{"epoch":"x"},{"duration":NAN},{"timer":-1.0},{"seats":[]},{"phase":"bad"},{"contest":{}}]:
		var candidate=newer.duplicate(true)
		candidate.merge(issue,true)
		fixture._client_packet(["match",1,8,candidate])
		check(fixture.last_snapshot==2 and fixture.state==newer,"bad snapshot discarded before replacing escrow")
	fixture._client_packet(["match",1,9,{}])
	check(fixture.last_snapshot==2 and fixture.state==newer,"empty snapshot discarded")
	var before=B.account(host.state,2).cash
	var key=a.token
	a.peer.disconnect_peer(1)
	spin(200)
	check(a.connected and a.token==key and a.seats==[2,3],"seat claimed on reconnect")
	check(host.lobby.players[2].online and B.account(a.state,2).cash==before,"escrow survives rejoin")
	check(B.bet_of(a.state,2).get("amount")==30,"bet still locked")
	B.settle(host.state,1,[],0)
	host.game._prepare(1,host.game._groups(1),true,-1,-1,[],0,0)
	host.game._brief()
	host.game._stage("live",C.DURATION[1])
	host._full_state()
	spin(60)
	check(host.state.arena.actors[2].lane==0,"remote real-time input validated")
	check(a.state.arena.t>0.5 and b.state.arena.t>0.5,"frames replicate")
	check(a.state.arena.t<=host.state.arena.t,"client never authors outcome")
	check(a.received_bytes>0 and host.sent_bytes>0,"packets measured")
	B.settle(host.state,0,[],0)
	host.game._prepare(0,[[0],[1]],false,-1,1,[1],10,0)
	host.game._brief()
	host.game._stage("live",C.DURATION[0])
	host._full_state()
	spin(173)
	check(a.state.desk.get("phase")=="open" and b.state.desk.get("phase")=="open","press box reaches all peers")
	a.choose(2,a.state.epoch,"call",0,0)
	b.choose(6,b.state.epoch,"call",1,0)
	spin(21)
	check(a.state.desk.picks.size()==2 and b.state.desk.picks==host.state.desk.picks,"spectator votes replicated")
	check(not host.choose(0,host.state.epoch,"call",0,0),"duelist cannot pick")
	spin(48,0.23)
	check(b.state.desk.phase=="reveal" and host.state.desk==b.state.desk,"press box result agrees")
	var old=host.pin
	var remote_group=host.lobby.players[4].group
	var removed_token=b.token
	check(not host.remove_guest(0,1) and not host.remove_guest(4,remote_group+1),"host and stale groups are protected")
	check(host.remove_guest(4,remote_group),"host removes one peer and its four seats")
	spin(34)
	check(host.pin!=old and b.error.contains("removed") and not host.credentials.has(removed_token),"removed guest loses credentials")
	check(host.participants().size()==4,"freed seats now controlled by bots")
	b.join(invite,1)
	spin(40)
	check(not b.connected and b.error.contains("key"),"removed invitation no longer works")
	a.peer.disconnect_peer(1)
	spin(200)
	check(a.connected and a.seats==[2,3],"unrelated reconnect still works after rotation")
	a.peer.disconnect_peer(1)
	for frame in 25:
		host.tick(C.TICK)
		OS.delay_usec(800)
	check(not host.lobby.players[2].online,"remote temporarily away")
	host.game._stage("finish",0)
	check(host.rematch(),"host returns to lobby during guest outage")
	spin(150)
	check(a.connected and a.state.is_empty() and a.seats==[2,3] and a.lobby.players[2].online,"resuming after rematch gets the current lobby")
	host.launch(445)
	spin(25)
	check(a.game_number==host.game_number and a.state.phase=="roll","new game starts after a lobby rejoin")
	host.stop()
	spin(20)
	check(not a.connected and a.mode=="off" and "host closed" in a.error,"host ends the client session without retrying")
	check(host.open(4,1,false,C.QUICK,-1,true,port),"rehost immediately on same port")
	check(b.join("127.0.0.1:"+str(port)+"#"+host.pin,2),"join to test explicit departure")
	spin(35)
	var retiring=b.token
	check(b.connected and not retiring.is_empty(),"guest online before leaving")
	b.stop()
	spin(20)
	check(not host.credentials.has(retiring) and host.lobby.players[1].group==0 and host.lobby.players[2].group==0,"intentional exit releases both seats immediately")
	host.stop()
	spin(50)
	check(host.closing.is_empty() and a.closing.is_empty() and b.closing.is_empty(),"all retiring peers released")
	print("Loopback checks ",passed," passed, ",failed," failed. Sent ",host.sent_bytes," B.")
	if not failed:
		print("PASS network")
	quit(int(failed>0))
