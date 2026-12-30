extends SceneTree
## Full, reliable guest updates. Check immutable fields, state transitions,
## optional practice states and atomic handling of interrupted restores.
const Checkpoint=preload("res://core/checkpoint.gd")
const Room=preload("res://network/room.gd")
const Match=preload("res://core/match.gd")
const C=preload("res://core/config.gd")
var ok=0
var failures=0
var copies=0
var rejected=0
var seen={}
var examples={}

func check(good: bool,why: String) -> bool:
	if good:ok+=1
	else:
		if failures<12:printerr("FAIL ",why)
		failures+=1
	return good

func session(count: int,duo: bool,seed_value: int,game: int=-1,course: int=0) -> void:
	var m=Match.new()
	m.start(count,duo,C.QUICK,seed_value,[],game,course%2==1,C.NORMAL,course>=2)
	var s=m.s
	var guest=Room.new()
	guest.connected=true
	guest.mode="client"
	var last=-1
	var steps=0
	while steps<100000:
		steps+=1
		if s.number<0 or s.number>s.seats.size():
			check(false,"turn cursor in range")
			break
		if last!=s.epoch or s.phase=="live" and steps%300==0:
			last=s.epoch
			var snapshot=bytes_to_var(var_to_bytes(s))
			var name=s.phase
			if game>=0:name="practice "+name
			elif s.phase=="notice":name+=" "+s.notice_key
			guest._client_packet(["match",1,steps,snapshot])
			if not check(guest.last_snapshot==steps and guest.state==s,"restore "+name+" / "+str([seed_value,count,duo,game,course,s.round,s.epoch])):break
			copies+=1
			seen[name]=seen.get(name,0)+1
			if not examples.has(name):examples[name]=snapshot
			if s.phase=="live" and not s.desk.is_empty():examples["desk"]=snapshot
			if s.phase=="result" and not s.settlement.deals.is_empty():examples["claim"]=snapshot
			if s.phase=="result" and not s.settlement.pool.get("tickets",[]).is_empty():examples["tickets"]=snapshot
			if s.phase=="finish":break
		m.tick(C.TICK if s.phase=="live" else 0.25,[],{})
	check(s.phase=="finish","session finished "+str(seed_value))
	guest.stop()

func corrupt(type: String,damage: Array) -> void:
	if not check(examples.has(type),"no "+type+" example"):return
	var previous=examples[type]
	var guest=Room.new()
	guest.mode="client"
	guest.connected=true
	guest._client_packet(["match",4,100,previous.duplicate(true)])
	check(guest.last_snapshot==100,"established "+type)
	var version=guest.serial
	for k in damage.size():
		var item=previous.duplicate(true)
		damage[k].call(item)
		check(not Checkpoint.snapshot(item),"missing "+type+" field "+str(k))
		guest._client_packet(["match",4,101,item])
		check(guest.last_snapshot==100 and guest.serial==version and guest.state==previous,"keep "+type+" "+str(k))
		rejected+=1
	guest._client_packet(["match",4,102,previous.duplicate(true)])
	check(guest.last_snapshot==102,"recover "+type)
	guest.stop()

func transitions() -> void:
	var small=Room.new()
	var large=Room.new()
	var guest=Room.new()
	guest.mode="client"
	small.open(2,1,false,4,-1)
	small.launch(20)
	large.open(8,1,false,4,-1)
	large.swap_seats(0,7,large.lobby_version)
	large.launch(88)
	for bad in [[],[0,0],[-1],[8],["0"]]:
		guest._client_packet(["welcome",1,bad,"temporary"])
		check(not guest.connected,"invalid assignment")
	guest._client_packet(["welcome",1,[0],"temporary"])
	guest._client_packet(["lobby",small.lobby.duplicate(true),2])
	guest._client_packet(["match",1,400,small.state.duplicate(true)])
	check(guest.seats==[0] and guest.state==small.state,"small roster received")
	guest._client_packet(["match",1,401,large.state])
	check(guest.last_snapshot==400 and guest.state==small.state,"other roster rejected")
	var changed=small.state.duplicate(true)
	changed.duration+=1
	guest._client_packet(["match",1,401,changed])
	check(guest.last_snapshot==400 and guest.state==small.state,"same phase cannot change duration")
	guest._client_packet(["welcome",1,[7],"temporary"])
	check(guest.seats==[0] and guest.state==small.state,"new assignment waits for roster")
	for edit in [
		func(l):l.players[1].erase("ready"),
		func(l):l.players[0].face=l.players[4].face,
		func(l):l.players[4].slot=22,
		func(l):l.players[7].face=-1,
		func(l):l.players.pop_back(),
		func(l):l.erase("skill"),
		func(l):l.layout=-1,
		func(l):l.practice=100
	]:
		var bad=large.lobby.duplicate(true)
		edit.call(bad)
		guest._client_packet(["lobby",bad,3])
		check(guest.seats==[0] and guest.lobby.count==2 and guest.state==small.state,"no partial roster")
	guest._client_packet(["lobby",large.lobby.duplicate(true),3])
	check(guest.seats==[7] and guest.state.is_empty() and guest.lobby.count==8,"safe transition to new roster")
	guest._client_packet(["match",2,501,large.state.duplicate(true)])
	check(guest.state==large.state and guest.seats==[7],"join in progress")
	guest._client_packet(["lobby",small.lobby,1])
	check(guest.lobby.count==8 and guest.seats==[7],"ignore late roster")
	for client in [small,large,guest]:client.stop()

class Mailbox extends Room:
	var queue=[]
	func _send(id: int,message: Array,_realtime: bool=false) -> void:
		queue.append([id,bytes_to_var(var_to_bytes(message))])

func _flush(host: Mailbox,client: Room,note: String) -> void:
	for row in host.queue:
		check(row[0]==91,"only the affected guest receives "+note)
		client._client_packet(row[1])
	host.queue.clear()

func refresh() -> void:
	var host=Mailbox.new()
	var guest=Room.new()
	var final:Dictionary=examples.finish
	var count=final.seats.size()
	host.open(count,1,final.duo,C.QUICK,-1)
	host.launch(771)
	host.mode="host"
	host.owners={91:1,92:2}
	host.ticks=100
	guest.mode="client"
	guest._client_packet(["welcome",1,[0],"temporary"])
	# The roster and the opening snapshot never arrived.
	host._host_packet(91,guest._heartbeat())
	check(host.queue.size()==3,"missed start includes reset, roster and board")
	_flush(host,guest,"missed start")
	check(guest.seats==[0] and guest.state==host.state,"admitted on next heartbeat")
	host.ticks+=Room.HEARTBEAT_FRAMES
	host._host_packet(91,guest._heartbeat())
	check(host.queue.is_empty(),"healthy guest stays quiet")
	host.game._finale(0)
	guest._client_packet(["match",host.game_number,host.ticks,host.state.duplicate(true)])
	host.game.decide(0,host.state.epoch,"bet",0,C.MIN_STAKE)
	var book=host.state.duplicate(true)
	host.sent_reliable=host.ticks
	host._host_packet(91,guest._heartbeat())
	check(host.queue.is_empty(),"normal packet still in transit")
	host.ticks+=Room.HEARTBEAT_FRAMES
	host._host_packet(91,guest._heartbeat())
	host._host_packet(91,guest._heartbeat())
	check(host.queue.size()==1,"one missing ticket, one reply even on a duplicate ping")
	_flush(host,guest,"missed wager")
	check(guest.state==book and host.state==book,"restore escrow without resubmitting")
	host.ticks+=Room.HEARTBEAT_FRAMES
	host.state=final.duplicate(true)
	host._host_packet(91,guest._heartbeat())
	_flush(host,guest,"missed finish")
	check(guest.state==final and host.state==final,"deliver last scoreboard with no following phase")
	host.ticks+=Room.HEARTBEAT_FRAMES
	host.state={}
	host._host_packet(91,guest._heartbeat())
	_flush(host,guest,"missed lobby")
	check(guest.state.is_empty() and guest.seats==[0],"missed reset returns to this room")
	host.ticks+=Room.HEARTBEAT_FRAMES
	host._host_packet(91,["ping",3,0,0,-1,0,"true"])
	host._host_packet(92,["ping",3,0,0,"wrong",0,true])
	host._host_packet(93,["ping",3,0,0,0,0,false])
	check(host.queue.is_empty(),"only admitted devices with valid progress get a reply")
	host.mode="couch"
	host.stop()
	guest.stop()

func _initialize() -> void:
	handoff()
	transitions()
	for size in range(2,9):
		session(size,false,46723+size)
		if size>=4 and size%2==0:session(size,true,763715+size)
	for g in 3:
		for course in 4:
			session(4,false,512654+g*4+course,g,course)
			session(8,true,552654+g*4+course,g,course)
	print("Reliable guest updates / ",seen)
	corrupt("roll",[
		func(s):s.lots[0].owner=1,
		func(s):s.built=32,
		func(s):s.projects=[32],
		func(s):s.round_order.clear(),
		func(s):s.seats[0].pos=-1,
		func(s):s.seats[0].name="?",
		func(s):s.accounts[1].history.clear(),
		func(s):s.accounts[0].history.append(s.accounts[0].history.front()),
		func(s):s.lots[3].level=-1,
		func(s):s.priority[1]=s.priority[0],
		func(s):s.seats[0].erase("wins")])
	corrupt("notice cash",[func(s):s.notice_key="oops",func(s):s.title={}])
	corrupt("notice duel",[func(s):s.contract.clear(),func(s):s.contract.guest=99])
	corrupt("sale",[func(s):s.sale.bids[0]=180,func(s):s.sale.bidders=[],func(s):s.sale.lot=0])
	corrupt("hammer",[func(s):s.sale.bids.clear(),func(s):s.sale.price+=1])
	corrupt("market",[func(s):s.market.dice=[6],func(s):s.market.picks[45]=1])
	corrupt("notice market",[func(s):s.market.dice.pop_back(),
		func(s):s.market.high=not s.market.high,
		func(s):s.market.picks[0]=int(not s.market.high) if 0 in s.market.won else int(s.market.high),
		func(s):s.market.won=[] if not s.market.won.is_empty() else [0]])
	corrupt("bet",[func(s):s.contest.sides.clear(),func(s):s.bets.append({"seat":0,"private":false,"amount":10})])
	corrupt("owner",[func(s):s.contract.owner=-1,func(s):s.contract.game=3])
	corrupt("desk",[func(s):s.desk.until=NAN,func(s):s.desk.picks[-1]=1])
	corrupt("live",[func(s):s.arena.t=INF,func(s):s.arena.actors.clear()])
	corrupt("result",[
		func(s):s.receipts.clear(),
		func(s):s.ledger[0]=PackedInt32Array([1,2]),
		func(s):s.ledger[-1][Match.Ledger.Field.KIND]=987,
		func(s):s.ledger[-1][Match.Ledger.Field.CHANGES]=-1,
		func(s):s.receipts[0].rows[0][1]+=100,
		func(s):s.receipts[0].rows[0][-1]-=200,
		func(s):s.settlement.stats.rank.clear(),
		func(s):s.settlement.pool.net[200]=0,
		func(s):s.settlement.prizes[99]=5,
		func(s):s.settlement.pool.total+=1,
		func(s):s.settlement.tie=not s.settlement.tie])
	corrupt("tickets",[func(s):s.settlement.pool.tickets[0].seat=-1])
	corrupt("claim",[func(s):s.settlement.deals[0].owner=111,func(s):s.settlement.deals[0].amount+=1,
		func(s):s.receipts[0].claims[0]=99,func(s):s.receipts[0].claims[5]+=17])
	corrupt("finish",[func(s):s.champions.clear(),func(s):s.winner=9,func(s):s.receipts[0].winners.clear(),
		func(s):s.archive[0]=s.archive[0].slice(0,5),func(s):s.archive[0][Match.B.Bills.Head.WINNERS]=65])
	corrupt("practice finish",[func(s):s.settlement.stats.clear(),func(s):s.contest.game=4])
	if examples.has("finish"):refresh()
	if not failures:print("PASS snapshots / ",copies," copies / ",rejected," incomplete updates / ",ok," checks")
	quit(1 if failures else 0)

# Skip packets around the actual half-way frame, then rejoin with only a
# full public ticket. Control labels, gun sights and boost all use these
# assignments. A reliable update that arrives late must not swap them back.
func handoff() -> void:
	var Wire=preload("res://network/wire.gd")
	var Presenter=preload("res://network/presentation.gd")
	var key={"dir":Vector2.LEFT,"a":true,"b":false}
	for course in 4:
		var m=Match.new()
		m.start(4,true,C.QUICK,56531,[],2,course%2==1,C.NORMAL,course>=2)
		var s=m.s
		m._stage("live",s.arena.duration)
		var base=bytes_to_var(var_to_bytes(s))
		var count=roundi(s.duration/(C.TICK*2))
		var guest=Room.new()
		guest.mode="client"
		guest.connected=true
		guest._client_packet(["match",3,1,base])
		var moves={1:key,3:key}
		for k in count-1:m.tick(C.TICK,range(4),moves)
		var prior=bytes_to_var(var_to_bytes(s))
		check(not s.arena.swap and Checkpoint.snapshot(s),"before automatic handoff")
		m.tick(C.TICK,range(4),moves)
		check(s.arena.swap and Checkpoint.snapshot(s),"scheduled automatic handoff")
		var full=bytes_to_var(var_to_bytes(s))
		guest._client_packet(["frame",3,s.epoch,count,s.timer,Wire.pack(s.arena)])
		guest._client_packet(["match",3,count-1,prior])
		var rejoin=Room.new()
		rejoin.mode="client"
		rejoin.connected=true
		rejoin._client_packet(["match",3,count,full])
		for client in [guest,rejoin]:
			if not check(client.state.get("phase")=="live","resume in race"):continue
			var presenter=Presenter.new()
			presenter.advance(client.state,range(4),moves,count+1,count)
			for a in [client.state.arena,presenter.preview.arena]:
				check(a.swap and is_equal_approx(a.t,s.arena.t),"no rewind on late full ticket")
				for i in 2:
					var c=a.cars[i]
					check(c.driver==2*i+1 and c.gunner==2*i and c.get("hold_fire",false),"crew roles and held trigger restored")
					if a==client.state.arena:
						check(c.turret.is_equal_approx(s.arena.cars[i].turret) and c.hold_aim==s.arena.cars[i].hold_aim,"aim and hold direction match")
					check(c.boost==0 or s.arena.cars[i].boost>0,"no predicted free turbo")
			client.stop()
		if course==3:examples["crew"]=full.duplicate(true)
	corrupt("crew",[
		func(s):s.arena.swap=false,
		func(s):s.arena.cars[0].driver=0,
		func(s):s.arena.cars[1].gunner=3,
		func(s):s.arena.cars[0].hold_aim=null,
		func(s):s.arena.cars[1].hold_aim=Vector2(2,0),
		func(s):s.arena.cars[0].hold_fire="yes",
		func(s):s.arena.cars[0].erase("hold_fire")])
