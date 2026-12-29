extends SceneTree
## Objective variants use the original sport's controls, rounds and netcode.
const Game=preload("res://core/match.gd")
const C=Game.C
const Arena=Game.Arena
const Roof=Arena.Roof
const Mine=Arena.Mine
const Road=Arena.Ride
const Wire=preload("res://network/wire.gd")
const Checkpoint=preload("res://core/checkpoint.gd")
const Press=preload("res://core/press.gd")
const IDLE={"dir":Vector2.ZERO,"a":false,"b":false}
var passed=0
var failed=0

func check(ok: bool,message: String) -> void:
	if ok:passed+=1
	else:
		if failed<12:printerr("FAIL ",message)
		failed+=1

func _initialize() -> void:
	ring()
	seams()
	gates()
	special_perks()
	for game in C.TITLES.size():
		rotation(game)
		for variant in 4:
			for rigged in [true,false]:duel(game,variant,rigged)
		for duo in [false,true]:
			for hazard in [false,true]:
				simulate(game,duo,hazard)
	if failed==0:print("PASS objectives / ",passed," checks")
	quit(1 if failed else 0)

func rotation(game: int) -> void:
	var m=Game.new()
	m.start(8,false,C.ROUNDS,105921)
	for visit in 5:
		m._finale(game)
		var s=m.s
		check(s.phase=="bet" and s.contest.special==(visit%4>=2) and s.contest.twist==(visit%2!=0),"announce exact win condition before betting")
		Game.B.settle(s,0,[],0)
		m._prepare(game,[[0],[1]],false,1,-1,[],0,0)
		check(not s.contest.twist and not s.contest.special,"old contracts without a course start on ordinary rules")
		Game.B.settle(s,0,[],0)

func simulate(game: int,duo: bool,hazard: bool) -> void:
	var m=Game.new()
	m.start(8,duo,C.ROUNDS,83521,[],game,hazard,C.NORMAL,true)
	var a=m.s.arena
	check(a.special and a.twist==hazard,"practice loads selected objective")
	var initial=a.duplicate(true)
	var predicted=[]
	predicted.resize(8)
	predicted.fill(0)
	for step in roundi(C.DURATION[game]/C.TICK):
		var done=Arena.step(a,{},C.TICK)
		if game==0:
			check(Roof.zone(a).length()+Roof.ZONE_RADIUS<=a.radius,"whole zone on the shrinking roof")
			if (step+1)%roundi(Roof.ZONE_PERIOD/C.TICK)==0:
				for i in 8:
					if Roof.inside(a,a.actors[i]):predicted[i]+=1
		if step%90==8:
			var copy=initial.duplicate(true)
			var encoded=var_to_bytes(Wire.pack(a))
			check(Wire.unpack(copy,bytes_to_var(encoded)),"recreate from a single packet")
			check(Arena.standings(copy).rank==Arena.standings(a).rank,"replay ranks")
			for i in 8:
				check(copy.actors[i].score==a.actors[i].score,"replay points")
				if game==2:
					var idx=copy.actors[i].side
					check(copy.cars[idx].stamps==a.cars[idx].stamps and copy.cars[idx].next_gate==a.cars[idx].next_gate,"gate progress round trip")
				if game==1:check(copy.actors[i].gold==a.actors[i].gold,"gold round trip")
		if done:break
	check(a.t>=30 and a.t<=C.DURATION[game],"play within time budget")
	if game==2:
		var stats=Arena.standings(a)
		for car in a.cars:
			check(car.stamps<=car.next_gate and car.stamps>0,"route progress")
			check(stats.points[car.side]==car.stamps,"count one delivery per vehicle")
	if game==1:
		for i in 8:
			var f=a.actors[i]
			check(f.gold>=f.score and f.gold<=Mine.depth(a)+Mine.depth(a)/2*Mine.SEAM_BONUS+Mine.EXIT_BONUS,"gold bounded")
		for k in m.s.contest.sides.size():
			var sum=0
			for seat in m.s.contest.sides[k]:sum+=a.actors[seat].gold
			check(Arena.standings(a).points[k]==sum,"team gold total")
	if game==0:
		for i in 8:check(predicted[i]==a.actors[i].score,"only time in the ring scores")
		check(predicted.max()>8,"bots chase ring")
		if duo:
			for k in 4:check(Arena.standings(a).points[k]==predicted[k*2]+predicted[k*2+1],"team scores combined")

func ring() -> void:
	var m=Game.new()
	m.start(2,false,12,51488,[],0,false,C.NORMAL,true)
	var a=m.s.arena
	var f=a.actors[0]
	f.p=Vector2.ZERO
	check(Roof.zone(a)==Vector2.ZERO and Roof.inside(a,f),"shared center at kickoff")
	f.out=0.8
	check(not Roof.inside(a,f),"falling players do not score")
	f.out=0.0
	var hold={0:IDLE,1:IDLE}
	for n in 60:Arena.step(a,hold,C.TICK)
	check(f.score==2 and a.actors[1].score==0,"two awards in one second")
	a.actors[1].p=Vector2(1.9,0.0)
	f.face=Vector2.RIGHT
	Roof._resolve_attacks(a,[0])
	check(f.hits==1 and f.score==2,"shove displaces without adding hit points")

func seams() -> void:
	var m=Game.new()
	for hazard in [true,false]:
		m.start(2,false,C.ROUNDS,48723,[],1,hazard,C.NORMAL,true)
		var a=m.s.arena
		for row in Mine.depth(a):
			var target=Mine.seam(a,row)
			check(target<0 or a.rows[3*row+target] in [2,3,4,5,6],"only mark solid rock")
		var lane=Mine.seam(a,1)
		check(lane>=0,"first gold in row two")
		for i in 2:
			var miner=a.actors[i]
			miner.rock=1
			miner.z=2
			miner.x=lane
			miner.lane=lane
			miner.hp=[1,1,1]
		Arena.step(a,{0:{"dir":Vector2.ZERO,"a":true,"b":false},1:{"dir":Vector2.ZERO,"a":false,"b":true}},C.TICK)
		check(a.actors[0].gold==Mine.ROW_GOLD+Mine.SEAM_BONUS,"pick earns seam bonus")
		check(a.actors[1].gold==Mine.ROW_GOLD,"blast sacrifices gold")
		check(a.actors[0].shine>0 and a.actors[1].shine==0,"only pick claims star")
		var end=a.actors[1]
		end.z=Mine.depth(a)+0.999
		end.score=Mine.depth(a)
		check(Arena.step(a,{0:IDLE,1:IDLE},C.TICK),"first to exit stops the race")
		check(end.gold==Mine.ROW_GOLD+Mine.EXIT_BONUS,"exit bonus exact")
		a.actors[0].gold=end.gold+1
		check(Arena.standings(a).winners==[0],"gold outranks exit time")
		a.actors[0].gold=end.gold
		check(Arena.standings(a).winners.size()==2,"shared gold win")

func gates() -> void:
	var m=Game.new()
	m.start(8,false,C.ROUNDS,22421,[],2,false,C.NORMAL,true)
	var a=m.s.arena
	check(a.pads.is_empty(),"only scored gates give automatic boost")
	for car in a.cars:
		for j in range(Road.GATES_PER_LAP*3):
			var lane=Road.gate_lane(a,j)
			var angle=Road.gate_angle(j)
			var hit=j%3!=1
			var offset=lane if hit else -lane
			var from=Road.point(angle-0.027,offset)
			car.theta=angle+0.029
			car.p=Road.point(car.theta,offset)
			var before=car.stamps
			Road.cross_gate(a,car,from)
			var expected=before+int(hit)
			check(car.next_gate==j+1 and car.stamps==expected,"forward gate or miss")
			check((car.gate_flash>0)==hit,"feedback matches result")
			var rollback=car.p
			car.theta=angle-0.18
			car.p=Road.point(car.theta,lane)
			Road.cross_gate(a,car,rollback)
			car.theta=angle+0.09
			car.p=Road.point(car.theta,lane)
			Road.cross_gate(a,car,from)
			check(car.next_gate==j+1 and car.stamps==expected,"cannot farm or undo a miss")
	for car in a.cars:
		car.stamps=4
		car.dist=5.114
	a.cars[2].dist=5.115
	check(Arena.standings(a).winners==[2],"distance breaks delivery tie")
	a.cars[0].stamps=5
	a.cars[0].dist=1.0
	check(Arena.standings(a).winners==[0],"an extra gate beats a longer drive")
	a.cars[1].stamps=5
	a.cars[1].dist=1.0003
	check(Arena.standings(a).winners.size()==2,"shared finish on equal gate and displayed distance")

func duel(game: int,variant: int,rigged: bool) -> void:
	var m=Game.new()
	m.start(8,false,12,751194)
	var s=m.s
	# The only sport different from both neighbouring finales is game.
	m.last_finale=(game+1)%3
	m.finales=[(game+2)%3]
	m.duel_counts[game]=variant
	s.number=s.round_order.find(7)
	m._turn()
	s.seats[7].pos=1
	s.lots[1].owner=4
	m._contract(4,1,56,false)
	m._challenge()
	check(s.contract.game==game and s.contract.course==variant,"owner sees exact course before choosing")
	check(m.decide(4,s.epoch,"rig" if rigged else "cut"),"accept landlord choice")
	var c=s.contest
	check(not c.finale and c.twist==(variant%2==1) and c.special==(variant>=2),"repeat duel follows its own schedule")
	check(c.proxy==(-1 if rigged else 4) and c.rig==(4 if rigged else -1),"only the playing landlord gets a perk")
	check(Checkpoint.snapshot(s),"room rejoin during wager")
	check(m.venues.is_empty(),"no finale course consumed by a duel")
	for i in 8:
		m.decide(i,s.epoch,"bet",0 if i==7 else 1,C.MIN_STAKE)
	m._brief()
	var a=s.arena
	var initial=a.duplicate(true)
	check(a.duration==C.DUEL_SECONDS[game],"all duel courses stay short")
	if game==0:
		check(a.actors[4].chute==(rigged and variant<2),"no parachute in the ring")
		check(a.actors[4].get("sponsor",false)==(rigged and variant>=2),"ring bonus for playing owner only")
	if game==1:
		var speed=0 if not rigged else (C.RIG_VAULT_START if variant==1 else C.RIG_MINE_START)
		check(Mine.depth(a)==C.DUEL_DEPTH and a.actors[4].z==speed and a.actors[4].score==speed,"short mine head starts")
		check(a.actors[4].gold==(C.RIG_START_GOLD if rigged and variant>=2 else 0),"skipped gold")
		check(a.actors[4].blasts==Mine.START_BLASTS+(C.RIG_VAULT_BLASTS if variant==1 and rigged else 0),"vault supply")
	if game==2 and variant>=2:
		check(a.cars[1].next_gate==0 and a.cars[1].stamps==(C.RIG_GATE_CREDIT if rigged else 0),"start credit skips no gate")
		var broken=a.duplicate(true)
		broken.cars[1].stamps+=1
		check(not Wire.unpack(initial,Wire.pack(broken)),"cannot draw spare credits")
	m._stage("live",a.duration)
	var called=0
	for frame in range(2300):
		if Press.eligible(s,0):
			check(m.decide(0,s.epoch,"call",1,s.desk.window),"bystander can call the variant")
			called+=1
		m.tick(C.TICK,[],{})
		if s.phase!="live":break
		if frame%53==0:
			var fresh=initial.duplicate(true)
			check(Wire.unpack(fresh,bytes_to_var(var_to_bytes(Wire.pack(a)))),"new guest can start with this frame")
			check(Arena.standings(fresh).points==Arena.standings(a).points,"guest score agrees on the short course")
			check(Checkpoint.snapshot(s),"room rejoin during alternate duel")
	check(called>0 and s.phase=="result" and s.settlement.deals.size()==1,"complete alternate duel")
	check(Checkpoint._contest(s),"restore alternate results")
	var broken=s.duplicate(true)
	broken.contract.course=(variant+1)%4
	check(not Checkpoint._contest(broken),"changed contract rejected")
	check(s.settlement.pool.hosts.is_empty()==rigged,"only take-the-cut receives house payment")

func special_perks() -> void:
	var a=Arena.make({"game":0,"roster":[0,1],"sides":[[0],[1]],"rig":1,"seed":765,"special":true,"finale":false})
	var period=roundi(Roof.ZONE_PERIOD/C.TICK)
	for k in period*(C.RIG_RING_TICKS+2):
		a.actors[0].p=Roof.zone(a)+Vector2.RIGHT
		a.actors[1].p=Roof.zone(a)+Vector2.LEFT
		Roof.step(a,{0:IDLE,1:IDLE},C.TICK)
		var scores=(k+1)/period
		check(a.actors[0].score==scores,"challenger receives one point per ring interval")
		check(a.actors[1].score==scores+mini(scores,C.RIG_RING_TICKS),"double scoring stops after the advertised intervals")
	for game in [1,2]:
		var s={"contest":{"game":game,"sides":[[0],[1]],"special":true},"arena":{"actors":{0:{"gold":12,"side":0},1:{"gold":33,"side":1}},
			"cars":[{"stamps":1},{"stamps":3}]},"desk":{"phase":"watch","base":[1,2]}}
		check(Press.gains(s)==([11,31] if game==1 else [0,1]),"spectator calls follow the course objective")
