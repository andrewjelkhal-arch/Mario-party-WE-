extends SceneTree
## Objective variants use the original sport's controls, rounds and netcode.
const Game=preload("res://core/match.gd")
const C=Game.C
const Arena=Game.Arena
const Roof=Arena.Roof
const Mine=Arena.Mine
const Road=Arena.Ride
const Wire=preload("res://network/wire.gd")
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
	for game in [0]:
		rotation(game)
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
		check(not s.contest.twist and not s.contest.special,"keep rent duels on regular rules")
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
			for i in 8:check(copy.actors[i].score==a.actors[i].score,"replay points")
		if done:break
	check(a.t>=30 and a.t<=C.DURATION[game],"play within time budget")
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
