extends SceneTree
## Browser service test over actual WebSocket connections. Shared host
## process, isolated lobby, credentials, money and actions for each table.
const Hub=preload("res://network/hub.gd")
const Room=preload("res://network/room.gd")
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const TabReceipt=preload("res://network/browser_seat.gd")

class MemoryTab:
	var data=""
	var origin=""
	func keepSeat(value: String) -> void:data=value
	func restoreSeat() -> String:return data
	func forgetSeat() -> void:data=""

class LateGuest extends Room:
	var missed=0
	func _client_packet(p: Array) -> void:
		if p[0]=="match" and p[3].get("phase")=="finish" and missed==0:
			missed+=1
			return
		super._client_packet(p)

var hub=Hub.new()
var boss=Room.new()
var friend=Room.new()
var spectator=LateGuest.new()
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
	boss.local_seconds=60
	other.local_seconds=0
	check(boss.web(origin,"",2,[8,true,4,-1,2]),"create")
	check(other.web(origin,"",1,[3,false,12,2,C.NORMAL,2]),"create second")
	step(90)
	if not boss.connected or not other.connected:
		check(false,"WebSocket connection")
		shutdown()
		return
	check(boss.lobby.clock==60 and other.lobby.clock==30,"creation uses organizer timer and no-limit defaults to 30 online")
	check(boss.manages() and not boss.authority() and boss.seats==[0,1],"organizer has controls, server retains authority")
	check(other.manages() and boss.invite!=other.invite and hub.rooms.size()==2,"isolated lobbies")
	check(other.lobby.special and not other.lobby.twist,"open directly on special practice course")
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
	var tab=MemoryTab.new()
	tab.origin=origin
	var receipt=TabReceipt.new()
	receipt.remember(tab,spectator,[-1,-2],C.TICK)
	var record=JSON.parse_string(tab.data)
	check(TabReceipt.inputs(record)==[-1,-2] and record.size()==4 and not "pin" in tab.data,"only the return credential, assigned pads, social settings and protocol")
	var bad=record.duplicate(true)
	bad.pads=[-1,-1]
	check(TabReceipt.inputs(bad).is_empty(),"reject duplicate inputs")
	bad.pads=[-2,"invalid"]
	check(TabReceipt.inputs(bad).is_empty(),"reject malformed input data")
	friend._send(1,["swap",0,friend.lobby_version,1,3])
	step(22)
	check(boss.seats==[0,1],"only a host can move another player")
	check(boss.lobby.skill==2 and spectator.lobby.skill==2,"bot difficulty shared")
	check(friend.lobby.clock==60 and spectator.lobby.clock==60,"all devices receive the same timer")
	var proposal=Room.Options.current(boss.lobby)
	for bad_time in [0,1,-1,30.0,61,"60",null]:
		var invalid=proposal.duplicate()
		invalid.clock=bad_time
		check(not boss.apply_options(boss.lobby_version,invalid),"no invalid or unlimited online clocks")
		var raw=Room.new()
		check(not raw.open_hosted(["create",C.PROTOCOL,2,1,false,12,-1,C.NORMAL,0,bad_time],Callable()),"host validates create before room allocation")
		boss._send(1,["options",0,boss.lobby_version,invalid])
	step(22)
	check(hub._lookup(boss.pin,"").lobby.clock==60,"authority rejects invalid settings")
	proposal.clock=15
	proposal.count=6
	check(not boss.apply_options(boss.lobby_version,proposal),"cannot eject a guest by shrinking a room")
	proposal.count=8
	proposal.practice=2
	proposal.twist=true
	proposal.special=true
	proposal.skill=0
	proposal.rounds=12
	check(not friend.apply_options(friend.lobby_version,proposal),"guests cannot change the game")
	friend._send(1,["options",0,friend.lobby_version,proposal])
	step(18)
	check(boss.lobby.practice==-1 and boss.lobby.skill==2 and boss.lobby.clock==60,"authority validates organizer status")
	var original=Room.Options.current(boss.lobby)
	check(boss.apply_options(boss.lobby_version,proposal),"host can select a practice course in place")
	step(22)
	check(friend.lobby.clock==15 and spectator.lobby.clock==15,"changed timer reaches both guests")
	check(friend.lobby.practice==2 and friend.lobby.twist and spectator.lobby.special and spectator.lobby.skill==0,"course, rules and bot level reach every device")
	check(boss.apply_options(boss.lobby_version,original),"change back to a board without losing the group")
	step(22)
	check(boss.unconfirmed()==[2,3,4,5,6,7] and not boss.confirm_ready(true),"ready count excludes host")
	var previous_layout=friend.lobby.layout
	check(friend.confirm_ready(true) and spectator.confirm_ready(true),"two devices may confirm simultaneously")
	step(25)
	check(friend.ready_here() and spectator.ready_here() and boss.unconfirmed().is_empty(),"one action per screen")
	boss._send(1,["launch",0,boss.lobby_version-1])
	step(20)
	check(boss.state.is_empty() and not boss.table.notice.is_empty(),"stale start cannot skip a change")
	check(boss.swap_seats(1,3,boss.lobby_version),"organizer requests a team swap")
	step(22)
	check(friend.seats==[2,1,4,5] and boss.seats==[0,3],"swap device seats in a full hosted room")
	friend._send(1,["ready",0,previous_layout,true])
	step(20)
	check(not friend.ready_here() and boss.unconfirmed()==[1,2,4,5,6,7],"moves clear obsolete confirmations")
	check(boss.table.reports.has(1) and not boss.table.reports.has(3),"flag follows its player")
	check(spectator.table.blocked.has(1) and not spectator.table.blocked.has(3),"group block survives a seat swap")
	check(spectator.table.muted.has(1) and spectator.table.sent.has(1),"individual mute and report stay on target")
	# Repeat the transition from a saved tab, with a seat swap mid-reload.
	receipt.loading=true
	receipt.marks=record.marks
	spectator.table.muted.clear()
	spectator.table.blocked.clear()
	spectator.table.sent.clear()
	receipt.remember(tab,spectator,[-1,-2],C.TICK)
	check(spectator.table.muted.has(1) and spectator.table.blocked.has(1) and spectator.table.sent.has(1),"moderation returns to the same player after reload")
	check(spectator.table.blocked.size()==4 and not spectator.table.blocked.has(3),"never block the new occupant of the same chair")
	receipt.clear(tab)
	check(tab.data.is_empty() and not receipt.loading,"leaving clears the short-lived tab credential")
	check(boss.swap_seats(1,3,boss.lobby_version),"put partners back together")
	step(20)
	check(friend.seats==[2,3,4,5] and boss.table.reports.has(3),"revert assignments")
	friend.confirm_ready(true)
	spectator.confirm_ready(true)
	step(18)
	check(boss.unconfirmed().is_empty(),"roster confirmed")
	boss.launch()
	step()
	if boss.state.get("phase")!="roll":
		check(false,"launch")
		shutdown()
		return
	check(boss.state.duration==60 and friend.state.duration==60 and spectator.state.duration==60,"organizer controls the actual game clock")
	check(friend.state.round_order==boss.state.round_order and other.state.is_empty(),"independent simulations")
	var opener=boss.state.actor
	var input=boss if opener in boss.seats else friend if opener in friend.seats else spectator
	check(input.choose(opener,boss.state.epoch,"roll"),"selected player submits input")
	step(22)
	check(friend.state.die==boss.state.die and boss.state.phase=="move","roll replicates")
	var room=hub._lookup(boss.pin,"")
	room.game._prepare(0,[[0],[2]],false,2,-1,[],0,0)
	room.game._contract(2,1,80,false)
	room.state.contract.guest=0
	room.state.contract.game=0
	room.state.contract.bounty=false
	room._full_state()
	step(15)
	boss.choose(0,boss.state.epoch,"bet",0,60)
	friend.choose(2,friend.state.epoch,"bet",1,100)
	step(20)
	check(spectator.state.duration==60 and boss.state.duration==60,"betting uses the room timer")
	check(B.bet_of(spectator.state,2).get("amount")==100,"live escrow")
	var secret=boss.token
	boss.peer.close()
	step(75)
	check(boss.connected and boss.manages() and boss.token==secret and boss.seats==[0,1],"reconnect organizer")
	check(boss.table.reports.has(3) and B.bet_of(boss.state,0).get("amount")==60,"preserve moderation and stake")
	# A reload may arrive before a silent socket has signaled its loss.
	var reload=Room.new()
	check(not reload.resume_web(origin,"invalid",2),"an invalid return cannot enter as a new guest")
	all.append(reload)
	check(reload.resume_web(origin,secret,1),"request with stale seat count")
	step(25)
	check(not reload.connected and not reload.error.is_empty() and boss.connected,"a wrong seat count never takes over")
	receipt.remember(tab,boss,[-2,-1],C.TICK)
	check(TabReceipt.new().recall(tab,reload)==[-2,-1],"same-tab rejoin with the original devices")
	step(62)
	check(boss.connected and not reload.connected and reload.token==secret and reload.waiting_for_link,"do not steal from a responsive tab")
	var old_id=room.owners.find_key(1)
	var old=boss
	all.erase(old)
	step(333)
	check(reload.connected and reload.manages() and reload.seats==[0,1] and reload.pin==old.pin,"a silent organizer link can be replaced")
	check(room.owners.size()==3 and not room.owners.has(old_id),"only one connection per returning group")
	if not reload.connected or reload.state.get("phase")!="bet":
		check(false,"rejoin before bets close")
		old.stop()
		shutdown()
		return
	check(reload.state.duration==60 and reload.lobby.clock==60 and reload.state.timer<59,"reloading does not reset the timer")
	check(B.bet_of(reload.state,0).get("amount")==60 and reload.table.reports.has(3),"suspended tab recovers private report and identical stake")
	room._on_lost(old_id)
	room._host_packet(old_id,["leave"])
	check(room.lobby.players[0].online and room.credentials.has(secret),"late closure cannot vacate restored seats")
	old.tick(C.TICK)
	old.stop()
	boss=reload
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
	room.game._prepare(1,room.game._groups(1),true,-1,-1,[],0,0)
	room.game._brief()
	room.game._stage("live",C.DURATION[1])
	room._full_state()
	step(58)
	check(room.state.arena.actors[0].lane==0 and spectator.state.arena.t>0.4,"input reaches server and motion reaches the guests")
	room.state.round=room.state.rounds
	room.game._resolve()
	room.game._after_game()
	room._full_state()
	step(Room.HEARTBEAT_FRAMES*2+12)
	check(spectator.missed==1 and spectator.state==room.state and boss.state==room.state,"one guest missed the finish and recovered over the actual link")
	check(boss.download_book.get("human_seats")==8 and spectator.download_book.is_empty(),"only organizer gets the service's private report")
	var report=preload("res://core/report.gd")
	var source=room.host_report.book.duplicate(true)
	var valid=report.receive(source,boss.state)
	check(valid==source and not valid.is_empty(),"every approved metric travels")
	source["invite"]="test-only"
	source["name"]="sample"
	check(report.receive(source,boss.state)==valid,"ignore unknown fields")
	for key in valid.keys():
		var candidate=valid.duplicate(true)
		candidate[key]=null
		check(report.receive(candidate,boss.state).is_empty(),"reject invalid report field "+key)
	for row in [["rounds",1],["day","0000-01-zz"],["code","name.json"],["human_finish",9],
			["sold",7],["correct",9999],["fast_bots",true],["extra_time",true],
			["phase_times",{"lobby":5.0}],["games",[1,0,-1]],["round_times",[]]]:
		var candidate=valid.duplicate(true)
		candidate[row[0]]=row[1]
		check(report.receive(candidate,boss.state).is_empty(),"inconsistent "+row[0])
	if not valid.is_empty():
		var incomplete=valid.duplicate(true)
		incomplete.round_times[0]=NAN
		boss._client_packet(["book",boss.game_number,incomplete])
		check(boss.download_book==valid,"bad update preserves prior valid report")
		valid.phase_times.clear()
		valid.games[0]=999
		check(not source.phase_times.is_empty() and source.games[0]!=999,"report vectors belong to the organizer")
	check(boss.rematch(),"return to lobby")
	step()
	check(spectator.state.is_empty() and boss.state.is_empty() and boss.manages(),"all players return")
	boss.stop()
	step(100)
	check(not spectator.connected and hub.rooms.size()==1 and other.connected,"close only the departing host's lobby")
	other.launch()
	step()
	check(other.state.get("phase")=="brief" and other.state.arena.special,"practice match on remaining service")
	var last=hub._lookup(other.pin,"")
	for request in ["same","switch","lobby"]:
		last.game._resolve()
		last.game._after_game()
		last._full_state()
		step(16)
		check(other.rematch(request),"make a practice request")
		step(22)
		if request=="lobby":check(other.state.is_empty() and other.connected,"return from practice without closing room")
		else:check(other.state.phase=="brief" and other.state.arena.twist==(request=="switch"),"selected practice layout")
	shutdown()

func shutdown() -> void:
	for c in all:
		c.stop()
	hub.close()
	print("Hosted checks ",passed," passed, ",failed," failed.")
	if not failed:
		print("PASS hosted")
	quit(int(failed>0))
