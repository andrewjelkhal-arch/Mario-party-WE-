extends SceneTree
## A desktop authority with both transports. Constrain the fixture to this
## machine, even on a workstation attached to a private network.
const Room=preload("res://network/room.gd")
const Link=preload("res://network/local_link.gd")
const C=preload("res://core/config.gd")
class Host:
	extends "res://network/room.gd"
	func _bind(p: MultiplayerPeer) -> void:
		if p is ENetMultiplayerPeer:p.set_bind_ip("127.0.0.1")
		super._bind(p)

var host=Host.new()
var native=Room.new()
var web=Room.new()
var extra=Room.new()
var link=Link.new()
var failed=0
var good=0

func check(ok: bool,what: String) -> bool:
	if ok:good+=1
	else:
		failed+=1
		printerr("FAIL ",what," • ",link.status," • ",web.error)
	return ok

func advance(n: int=12,pause: int=2) -> void:
	for j in n:
		host.tick(C.TICK)
		for room in [native,web,extra]:room.tick(C.TICK)
		OS.delay_msec(pause)

func ready() -> bool:
	for j in 480:
		advance(1,5)
		if not host.web_link:return false
		if link.started and link.picture:return true
	return false

func run() -> void:
	if not check(host.open(8,2,true,C.QUICK,-1,true,39713),"desktop host"):return
	host.addresses=["127.0.0.1"]
	host.address=host.addresses.front()
	host._rotate_key()
	if not check(Link.installed() and link.start(host),"start helper"):return
	if not check(ready(),"web bundle loaded"):return
	print("Private link ready, QR width ",link.picture.get_width())
	check(link.origin.begins_with("http://127.0.0.1:"),"single loopback listener")
	check(not host.next_route(),"cannot change the URL while active")
	check(native.join(host.invite,2),"join with ENet")
	advance(30)
	if not check(native.connected and native.seats==[2,3],"native guest online"):return
	check(web.join(link.invite(host),2),"connect with WebSocket")
	advance(90)
	if not check(web.connected and web.seats==[4,5],"browser guest online"):return
	check(host.owners.size()==2 and host.owners.find_key(native.group)>1 and host.owners.find_key(web.group)<0,"separate transports")
	check(extra.web(link.origin,"",1,[4,false,C.QUICK,-1]),"attempt new room")
	advance(60)
	check(not extra.connected and link.bus.rooms.is_empty(),"join existing only")
	extra.stop()
	check(host.swap_seats(3,4,host.lobby_version),"move cross-device players")
	advance(20)
	check(web.seats==[3,5] and native.seats==[2,4],"controllers stay with devices")
	var key=host.pin
	var pid=link.process.pid
	link.close(host)
	advance(60)
	check(host.web_link==null and not web.connected and host.pin!=key,"close browser seats and change invite")
	check(web.mode=="off","guests receive explicit closure")
	check(native.connected and host.participants()==[0,1,2,4],"native group unaffected")
	check(host.owners.size()==1 and link.guests(host).is_empty(),"no web reservations remain")

	check(not OS.is_process_running(pid),"stop companion on manual close")
	web.stop()
	advance(15)
	if not check(link.start(host) and ready(),"enable again"):return
	if not check(web.join(link.invite(host),2),"fresh browser invitation"):return
	advance(50)
	check(web.connected and web.seats==[3,5],"rejoin missing seats in device order")
	check(extra.join(link.invite(host),2),"fourth group")
	advance(50)
	check(extra.connected and extra.seats==[6,7],"full table")
	var previous=host.pin
	var first_qr=link.picture
	check(host.remove_guest(6,extra.group),"host removes one browser")
	advance(30)
	check(not extra.connected and host.pin!=previous and link.picture!=first_qr,"rotate link and QR after removal")
	check(extra.web(link.origin,previous,2),"try stale invite")
	advance(50)
	check(not extra.connected and host.owners.size()==2,"old key no longer works")
	extra.stop()
	check(extra.join(link.invite(host),2),"new link")
	advance(35)
	for r in [extra,web,native]:check(r.confirm_ready(true),"ready")
	advance(20)
	if not check(host.unconfirmed().is_empty(),"all devices ready"):return
	host.launch(5843)
	var dropped=false
	var restored=false
	var posted=false
	var hold=0
	var total=0
	var phases={}
	var receipt=web.token
	# This test intentionally leaves almost every human decision unanswered.
	# Allow four choices per seat and the round-wide markets and games.
	var budget=ceili(host.state.rounds*(180.0+(4*host.state.seats.size()+3)*host.state.duration)/C.TICK)
	check(host.state.duration==C.DECISION_SECONDS,"shared game starts with the default decision timer")
	while total<budget and host.state.get("phase")!="finish":
		var s=host.state
		total+=1
		phases[s.phase]=true
		if s.phase=="bet" and not posted and web.state.get("epoch")==s.epoch:
			var who=web.seats.front()
			var side=preload("res://core/bank.gd").side_of(s.contest.sides,who)
			if side<0:side=0
			posted=web.choose(who,s.epoch,"bet",side,30)
		if s.phase=="live" and s.duration-s.timer>1.0 and not dropped:
			dropped=true
			web.peer.close()
		if dropped and not restored:
			hold+=1
			restored=hold>10 and web.connected and web.token==receipt and web.seats==[3,5] and web.state.get("epoch")==s.epoch and host.participants().size()==8
		advance(1,0)
		OS.delay_usec(200)
	advance(36)
	check(dropped and restored and hold<300,"return during live contest in under 5 seconds")
	check(posted and host.state.phase=="finish" and "owner" in phases,"complete board with submitted ticket and duel")
	for r in [web,native,extra]:
		check(r.connected and r.state.get("phase")=="finish","final state reached")
		check(r.state.get("champions")==host.state.get("champions") and r.state.get("accounts")==host.state.get("accounts"),"same winners and ledger")
	check(host.rematch("lobby"),"back to lobby")
	advance(30)
	for r in [web,native,extra]:check(r.connected and r.state.is_empty() and not r.ready_here(),"rematch reset")
	pid=link.process.pid
	host.stop()
	advance(70)
	check(not OS.is_process_running(pid) and not link.started,"no companion after leaving the table")
	check(web.mode=="off" and extra.mode=="off" and native.mode=="off","all guests receive closure without reconnect")
	print("Mixed table ",total," steps / reconnect ",hold," steps")

func _initialize() -> void:
	run()
	for room in [web,extra,native,host]:room.stop()
	advance(100)
	if not failed:print("PASS share / ",good," checks")
	quit(int(failed>0))
