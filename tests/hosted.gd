extends SceneTree
## Browser service test over actual WebSocket connections. Shared host
## process, isolated lobby, credentials, money and actions for each table.
const Hub=preload("res://network/hub.gd")
const Room=preload("res://network/room.gd")
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
var hub=Hub.new()
var boss=Room.new()
var friend=Room.new()
var spectator=Room.new()
var other=Room.new()
var all=[boss,friend,spectator,other]
var passed=0
var failed=0

func check(ok: bool,label: String) -> void:
	if ok:
		passed+=1
	else:
		failed+=1
		printerr("FAIL ",label," ",boss.error," / ",friend.error," / ",spectator.error," / ",other.error)

func step(n: int=32) -> void:
	for tick in n:
		hub.tick(C.TICK)
		for c in all:
			c.tick(C.TICK,{0:{"dir":Vector2.LEFT,"a":true,"b":false}})
		OS.delay_usec(1150)

func _initialize() -> void:
	var port=randi_range(32000,56000)
	var origin="http://127.0.0.1:"+str(port)
	check(hub.listen(port)==OK,"listen on loopback")
	check(boss.web(origin,"",2,[8,true,4,-1,2]),"create")
	check(other.web(origin,"",1,[3,false,12,2]),"create second")
	step(90)
	if not boss.connected or not other.connected:
		check(false,"WebSocket connection")
		shutdown()
		return
	check(boss.manages() and not boss.authority() and boss.seats==[0,1],"organizer has controls, server retains authority")
	check(other.manages() and boss.invite!=other.invite and hub.rooms.size()==2,"isolated lobbies")
	check(boss.invite.begins_with(origin+"/#") and boss.pin.length()==8,"private invitation")
	check(not friend.web(origin,"not-a-key",1),"requires key")
	check(friend.join(boss.invite,4),"follow link")
	step(50)
	check(friend.seats==[2,3,4,5] and not friend.manages() and friend.invite=="","remote split screen seats")
	check(spectator.web(origin,boss.pin,2),"join by short key")
	step(45)
	check(boss.participants().size()==8 and other.participants()==[0],"private room membership")
	check(spectator.report(3),"report guest")
	friend._send(1,["launch",0])
	friend._send(1,["remove",0,friend.lobby_version,0,1])
	step(24)
	check(boss.state.is_empty() and boss.participants().size()==8,"only organizer can start or remove")
	check(boss.table.reports.has(3) and other.table.reports.is_empty() and friend.table.reports.is_empty(),"flag seen only by host")
	spectator.table.block(spectator.lobby.players,3)
	spectator.table.mute(3)
	friend._send(1,["swap",0,friend.lobby_version,1,3])
	step(22)
	check(boss.seats==[0,1],"only a host can move another player")
	check(boss.lobby.skill==2 and spectator.lobby.skill==2,"bot difficulty shared")
	check(boss.swap_seats(1,3,boss.lobby_version),"organizer requests a team swap")
	step(22)
	check(friend.seats==[2,1,4,5] and boss.seats==[0,3],"swap device seats in a full hosted room")
	check(boss.table.reports.has(1) and not boss.table.reports.has(3),"flag follows its player")
	check(spectator.table.blocked.has(1) and not spectator.table.blocked.has(3),"group block survives a seat swap")
	check(spectator.table.muted.has(1) and spectator.table.sent.has(1),"individual mute and report stay on target")
	check(boss.swap_seats(1,3,boss.lobby_version),"put partners back together")
	step(20)
	check(friend.seats==[2,3,4,5] and boss.table.reports.has(3),"revert assignments")
	boss.launch()
	step()
	if boss.state.get("phase")!="roll":
		check(false,"launch")
		shutdown()
		return
	check(friend.state.round_order==boss.state.round_order and other.state.is_empty(),"independent simulations")
	check(boss.choose(0,boss.state.epoch,"roll"),"organizer submits input")
	step(22)
	check(friend.state.die==boss.state.die and boss.state.phase=="move","roll replicates")
	var room=hub._lookup(boss.pin,"")
	room.game._prepare(0,[[0],[2]],false,-1,-1,[],0,0)
	room.game.s.contract={"guest":0,"owner":2,"amount":80,"bounty":false}
	room._full_state()
	step(15)
	boss.choose(0,boss.state.epoch,"bet",0,60)
	friend.choose(2,friend.state.epoch,"bet",1,100)
	step(20)
	check(B.bet_of(spectator.state,2).get("amount")==100,"live escrow")
	var secret=boss.token
	boss.peer.close()
	step(150)
	check(boss.connected and boss.manages() and boss.token==secret and boss.seats==[0,1],"reconnect organizer")
	check(boss.table.reports.has(3) and B.bet_of(boss.state,0).get("amount")==60,"preserve moderation and stake")
	var prior=boss.pin
	var saved=friend.token
	check(boss.remove_guest(3,boss.lobby.players[3].group),"organizer removal")
	step(50)
	check(boss.pin!=prior and friend.error.contains("removed") and not room.credentials.has(saved),"removed group loses access")
	spectator.peer.close()
	step(120)
	check(spectator.connected and spectator.seats==[6,7],"unaffected guest can reconnect with original credential")
	friend.web(origin,prior,1)
	step(60)
	check(not friend.connected and friend.error.contains("incorrect"),"expired room key")
	B.settle(room.state,0,[],0)
	room.game._prepare(1,[[0],[6]],true,-1,-1,[],0,0)
	room.game._brief()
	room.game._stage("live",C.DURATION[1])
	room._full_state()
	step(58)
	check(room.state.arena.actors[0].lane==0 and spectator.state.arena.t>0.4,"input reaches server and motion reaches the guests")
	room.game._stage("finish",0)
	room._full_state()
	step()
	check(boss.download_book.get("human_seats")==8 and spectator.download_book.is_empty(),"only organizer gets the service's private report")
	check(boss.rematch(),"return to lobby")
	step()
	check(spectator.state.is_empty() and boss.state.is_empty() and boss.manages(),"all players return")
	boss.stop()
	step(100)
	check(not spectator.connected and hub.rooms.size()==1 and other.connected,"close only the departing host's lobby")
	other.launch()
	step()
	check(other.state.get("phase")=="brief","practice match on remaining service")
	shutdown()

func shutdown() -> void:
	for c in all:
		c.stop()
	hub.close()
	print("Hosted checks ",passed," passed, ",failed," failed.")
	if not failed:
		print("PASS hosted")
	quit(int(failed>0))
