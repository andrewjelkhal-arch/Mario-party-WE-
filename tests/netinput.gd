extends SceneTree
## Recreate two players on one machine. Exercise actual key snapshots and
## authority steps, with loss patterns that are rare on a loopback socket.
const Room=preload("res://network/room.gd")
const Stream=preload("res://network/input_stream.gd")
const C=preload("res://core/config.gd")
const Mine=preload("res://arenas/mine.gd")
const IDLE={"dir":Vector2.ZERO,"a":false,"b":false}
const SHOOT={"dir":Vector2.RIGHT,"a":true,"b":false}
const BLAST={"dir":Vector2.LEFT,"a":false,"b":true}
const CONTROLLED=[3,2]
var passed=0
var failed=0
var host=Room.new()
var guest=Stream.new()

func check(ok: bool,what: String) -> void:
	if ok: passed+=1
	else:
		failed+=1
		printerr("FAIL ",what)

func _initialize() -> void:
	check(host.open(4,2,false,C.QUICK,1),"open")
	for j in 2:
		var p=host.lobby.players[CONTROLLED[j]]
		p.group=2
		p.online=true
		p.slot=j
	host.owners[101]=2
	host.sequence[101]=-1
	host.launch(71)
	host.game._stage("live",host.state.arena.duration)
	host._full_state()
	loss()
	expiry()
	packet_order()
	single_spend()
	if failed==0:print("PASS guest input / ",passed," checks")
	quit(1 if failed else 0)

func packet(tick: int, moves: Dictionary) -> Array:
	return ["keys",host.game_number,host.state.epoch,tick,guest.collect(CONTROLLED,moves,tick)]

func consume() -> Dictionary:
	var result={}
	host.input_stream.consume(result,C.TICK)
	return result

func loss() -> void:
	for skip in 5:
		guest.reset()
		host.input_stream.reset()
		var start=skip*50+1
		var sent=0
		var hits=0
		var blasts=0
		for age in 20:
			var tick=start+age
			var m={2:SHOOT,3:BLAST} if age<4 else {2:IDLE,3:IDLE}
			var frame=packet(tick,m)
			if age in [0,4]:check(guest.immediate,"press and release expedite a packet")
			if guest.immediate or age%2==0:
				sent+=1
				if sent>skip:
					host._host_packet(101,frame)
			var input=consume()
			if input.has(2):
				hits+=int(input[2].a)
				blasts+=int(input[3].tap_b)
				check(not input[3].a and not input[2].b,"local seats stay separate")
		check(hits>=1 and blasts==1,"recover quick action once after %d consecutive drops"%skip)
	host._host_packet(101,packet(251,{2:IDLE,3:BLAST}))
	host._host_packet(101,packet(252,{2:IDLE,3:IDLE}))
	var burst=consume()
	check(burst[3].b and burst[3].tap_b and burst[3].dir==Vector2.ZERO,"coalesced press survives a release, motion stops")
	check(not consume()[3].b,"burst consumed once")
	packet(253,{3:BLAST})
	host._host_packet(101,packet(275,{3:IDLE}))
	check(not consume()[3].b,"expired unconfirmed press never returned")

func expiry() -> void:
	host._host_packet(101,packet(300,{2:SHOOT,3:BLAST}))
	check(consume()[2].dir==Vector2.RIGHT,"motion")
	host._host_packet(101,packet(301,{}))
	check(guest.immediate and consume().is_empty(),"opening a menu stops both seats on receipt")
	host._host_packet(101,packet(302,{2:SHOOT,3:BLAST}))
	check(consume()[3].tap_b,"fresh activation on return")
	for j in 24:consume()
	check(consume().is_empty(),"stale controls neutral")
	host._host_packet(101,packet(350,{2:SHOOT,3:BLAST}))
	var hold=consume()
	check(hold[3].b and not hold[3].tap_b,"returning hold not a second tap")

func packet_order() -> void:
	var older=packet(360,{3:BLAST})
	var newer=packet(361,{2:IDLE,3:IDLE})
	host._host_packet(101,newer)
	host._host_packet(101,older)
	check(not consume()[3].b and host.sequence[101]==361,"stale sample ignored")
	var next=packet(362,{2:SHOOT,3:BLAST})
	for k in [1,2]:
		var stale=next.duplicate(true)
		stale[k]-=1
		host._host_packet(101,stale)
		check(host.sequence[101]==361,"prior game and prior phase ignored")
	for change in [[0,0],[0,3],[1,Vector2(INF,0)],[1,Vector2(NAN,0)],[2,1],[3,{}],[4,99999],[5,-1]]:
		var bad=next.duplicate(true)
		bad[4][1][change[0]]=change[1]
		host._host_packet(101,bad)
		check(host.sequence[101]==361 and not consume()[3].b,"invalid second row cannot acknowledge or change first")
	host._host_packet(101,next)
	check(consume()[3].tap_b,"corrected sample on same tick accepted")
	host._host_packet(101,next)
	check(not consume()[3].tap_b,"repeat suppressed")
	host._host_packet(101,packet(363,{2:SHOOT,3:IDLE}))
	host._host_packet(101,packet(364,{2:SHOOT,3:BLAST}))
	check(consume()[3].tap_b,"a re-press counts even if release arrives in same tick")

func single_spend() -> void:
	var a=host.state.arena
	var miner=a.actors[3]
	var powder=Mine.START_BLASTS
	miner.z=2.0
	miner.rock=1
	miner.hp=[4,4,4]
	miner.blasts=powder
	for j in range(3,24):a.rows[j]=4
	# Two full deadlines without a key update, then reconnect the same hold.
	var fire={"dir":Vector2.ZERO,"a":false,"b":true}
	host._host_packet(101,packet(365,{3:IDLE}))
	host._host_packet(101,packet(366,{3:fire}))
	for step in 90:
		if step>44:host._host_packet(101,packet(366+step,{3:fire}))
		host.tick(C.TICK)
	check(miner.rock==2 and miner.blasts==powder-1,"one held press spends once, including after timeout")
	packet(460,{3:IDLE}) # lost release
	host._host_packet(101,packet(461,{3:fire}))
	host.tick(C.TICK)
	check(miner.rock==-1 and miner.blasts==powder-2,"intentional re-press after lost release works")
	host.game._stage("result",1.0)
	host._full_state()
	check(consume().is_empty(),"stage clears input")
