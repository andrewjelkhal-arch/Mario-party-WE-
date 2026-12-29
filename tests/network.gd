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
	check(a.join(invite,2),"local guests dial")
	spin(50)
	if not a.connected or a.seats.is_empty():
		printerr("FAIL join ",a.error)
		quit(1)
		return
	check(a.seats==[2,3],"two remote seats")
	var bad_key = "00000000" if host.pin!="00000000" else "12345678"
	b.join("127.0.0.1:"+str(port)+"#"+bad_key,1)
	spin(36)
	check(not b.connected and b.error.contains("key"),"reject incorrect key")
	check(b.join(invite,4),"second client tries four")
	spin(45)
	check(b.connected and b.seats==[4,5,6,7],"eight peer-owned seats")
	check(host.participants().size()==8,"all human roster")
	a.face(2,3)
	spin()
	check(b.lobby.players[2].face==3 and host.lobby.players[3].face==2,"cast swap replicates")
	a.face(2,5)
	spin()
	check(host.lobby.players[2].face==3,"cannot steal someone else's cast member")
	host.launch(222)
	spin(10)
	check(a.state.phase=="roll" and b.state.phase=="roll","all peers load")
	a._send(1,["choice",1,0,host.state.epoch,"roll",0,0])
	spin()
	check(host.state.phase=="roll","host rejects spoofed seat")
	check(host.choose(0,host.state.epoch,"roll"),"host acts")
	spin()
	check(a.state.die==host.state.die and b.state.phase=="move","authoritative dice replicated")
	var guard=0
	while guard<1000 and (host.state.actor!=2 or host.state.phase!="roll"):
		spin(1,0.18)
		guard+=1
	if guard>=1000:
		printerr("FAIL guest turn")
		quit(1)
		return
	spin(4)
	check(a.choose(2,a.state.epoch,"roll"),"client roll")
	spin()
	check(host.state.phase=="move","client action applied")
	# Force a real market, then remove a peer while its wager is in escrow.
	host.game._prepare(0,[[0],[1]],false,-1,-1,[],0,0)
	host.game.s.contract={"guest":0,"owner":1,"amount":50,"bounty":false}
	host._full_state()
	spin()
	a.choose(2,a.state.epoch,"bet",0,30)
	b.choose(4,b.state.epoch,"bet",1,100)
	spin()
	check(B.bet_of(host.state,2).get("amount")==30,"remote stake")
	var before=B.account(host.state,2).cash
	var key=a.token
	a.peer.disconnect_peer(1)
	spin(200)
	check(a.connected and a.token==key and a.seats==[2,3],"seat claimed on reconnect")
	check(host.lobby.players[2].online and B.account(a.state,2).cash==before,"escrow survives rejoin")
	check(B.bet_of(a.state,2).get("amount")==30,"bet still locked")
	B.settle(host.state,1,[],0)
	host.game._prepare(1,[[2],[3]],true,-1,-1,[],0,0)
	host.game._brief()
	host.game._stage("live",C.DURATION[1])
	host._full_state()
	spin(60)
	check(host.state.arena.actors[2].lane==0,"remote real-time input validated")
	check(a.state.arena.t>0.5 and b.state.arena.t>0.5,"frames replicate")
	check(a.state.arena.t<=host.state.arena.t,"client never authors outcome")
	check(a.received_bytes>0 and host.sent_bytes>0,"packets measured")
	b.stop()
	spin(24)
	check(host.participants().size()==4,"leaving frees seats to bots")
	host.stop()
	spin(20)
	check(not a.connected,"host shutdown returns client")
	print("Loopback checks ",passed," passed, ",failed," failed. Sent ",host.sent_bytes," B.")
	if not failed:
		print("PASS network")
	quit(int(failed>0))
