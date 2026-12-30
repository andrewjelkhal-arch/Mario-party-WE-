extends SceneTree
## Standby is a place in this round's queue, never an extra board turn.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const MatchGame=preload("res://core/match.gd")
const Held=preload("res://../tests/held.gd")
const Check=preload("res://core/checkpoint.gd")
var checks=0
var errors=0
var layouts=0

func check(ok: bool,what: String) -> bool:
	checks+=1
	if not ok:
		errors+=1
		if errors<13:printerr("FAIL ",what)
	return ok

func _initialize() -> void:
	for count in range(2,C.MAX_PLAYERS+1):
		for rounds in [C.QUICK,8,12,15]:
			for level in range(1,rounds+1):
				for mixed in [false,true]:
					var cap=C.standby(count,level,rounds,mixed)
					var wanted=2 if count>=6 or mixed else 0
					if count>=4 and rounds>=8 and level>=4:
						wanted=count-1 if rounds-level<4 else mini(count-1,4)
					check(cap==wanted,"standby bound")
	for round_num in [3,4,8,9,12]:
		for start in [0,1,3,6]:
			for lag in range(1,8-start):
				for challenge in [false,true]:
					queue(round_num,start,lag,challenge)
	legacy()
	for count in range(4,9):
		for duo in [false,true]:
			if not C.allowed(count,duo):continue
			for seed_value in 150:first_site(count,duo,seed_value*213+count)
	late_offer()
	if errors==0:print("PASS debuts / ",checks," checks / ",layouts," first offers")
	else:printerr("Debut checks ",checks," failures ",errors)
	quit(int(errors>0))

func queue(round_num: int,start: int,lag: int,challenge: bool) -> void:
	var m=MatchGame.new()
	m.start(8,false,12,22828)
	Held.prepare(m)
	var s=m.s
	s.round=round_num
	s.number=start
	s.turn=start
	for seat in s.seats:seat.pos=20
	# Keep the newcomer and tenant distinct even on the last two turns.
	var newcomer=5 if 5!=start+lag else 6
	s.lots[13].owner=newcomer
	s.seats[start+lag].pos=8
	s.seats[start].pos=1
	var rng=m.rng.state
	m._contract(4,1,B.rent(s,1),false)
	var cap=C.standby(8,round_num,12,false)
	var remaining=mini(7-start,cap)
	var offer=lag<=cap
	check(m.rng.state==rng,"hold checks no dice")
	check(s.contract.get("waiting",false)==offer,"only a reachable first host reserves the slot")
	if not offer:return
	check(m.hold_turns(s,s.contract)==remaining,"upper bound before accepting")
	m._challenge()
	if not check(m.waiting(s) and Check.snapshot(s),"save held offer"):return
	for broken in [start,8,-1,1.0,"a"]:
		var invalid=s.duplicate(true)
		invalid.overflow[0].through=broken
		check(not Check.snapshot(invalid),"invalid deadline")
	for j in range(1,lag+1):
		m._advance()
		if not check(s.phase=="roll" and s.number==start+j,"one ordinary turn"):return
		check(m.hold_turns(s,s.overflow[0])==remaining-j+1,"count current intervening turn")
		check(Check.snapshot(s),"new roll during hold")
	if challenge:
		s.seats[start+lag].pos=13
		m._land()
		check(s.contract.featured,"first time goes first")
		m._challenge()
		check(s.actor==newcomer and not m.waiting(s) and not s.overflow[0].has("through"),"only displaced claim goes to finale")
	else:
		m._advance()
		check(s.phase=="owner" and s.actor==4 and s.contract.guest==start,"release as soon as last reachable slot is past")
		check(s.overflow.is_empty() and not s.contract.has("through"),"no duplicate contract")
	check(Check.snapshot(s),"complete offer")
	m._duel(false)
	Held.finish(m)
	check(s.duels==2 and Check.snapshot(s),"one featured duel per round")

func legacy() -> void:
	var m=MatchGame.new()
	m.start(8,false,12,991)
	Held.prepare(m)
	var s=m.s
	s.round=12
	m._land()
	m._challenge()
	s.overflow[0].erase("through")
	s.seats[7].pos=8
	check(Check.snapshot(s) and m.hold_turns(s,s.overflow[0])==2,"version before long holds")
	m._advance()
	m._advance()
	m._advance()
	check(s.actor==4 and s.phase=="owner" and s.number==2,"old promise kept")

func first_site(n: int,duo: bool,key: int) -> void:
	var m=MatchGame.new()
	m.start(n,duo,12,key,[],-1,false,C.NORMAL,false,[0])
	var s=m.s
	var draw=RandomNumberGenerator.new()
	draw.seed=key
	s.round=C.PERMIT_ROUNDS[0]
	for seat in s.seats:seat.pos=draw.randi_range(0,C.SPACES-1)
	B.account(s,0).cash=draw.randi_range(130,350)
	var wanted=-1
	var closest=-1
	var best=-1
	for distance in range(1,C.SPACES+1):
		var j=(s.seats[0].pos+distance)%C.SPACES
		if j%4==0:continue
		if draw.randf()<0.31:
			s.lots[j].owner=n-1
			continue
		if C.space(j).cost>B.account(s,0).cash:continue
		if closest<0:closest=j
		var count=0
		for k in range(2 if duo else 1,n):
			for roll in range(1,C.DIE+1):
				if (s.seats[k].pos+roll)%C.SPACES==j:count+=1
		if count>best:
			wanted=j
			best=count
	m._turn()
	var old=B.projects(s,0,true,true)
	check(s.projects==([] if wanted<0 else [wanted]),"greatest accessible foot traffic at normal price")
	check(old==([] if closest<0 else [closest]),"former suggestion")
	check(Check.snapshot(s),"verified current offer")
	s.projects=old
	check(Check.snapshot(s),"verified older offer")
	if wanted>=0 and wanted!=closest:
		check(not m.decide(0,s.epoch,"build",wanted),"no silent substitution")
		var price=B.account(s,0).cash
		check(m.decide(0,s.epoch,"build",closest) and B.account(s,0).cash==price-C.space(closest).cost,"old offer can be bought")
	layouts+=1

func late_offer() -> void:
	for duo in [true,false]:
		var m=MatchGame.new()
		m.start(8,duo,12,123,[],-1,false,C.NORMAL,false,[0])
		var s=m.s
		s.round=C.TRAFFIC_PERMIT_FROM
		s.lots[1].owner=0
		s.lots[2].owner=2
		for k in 8:s.seats[k].pos=9+k
		m._turn()
		var offer=s.projects.front()
		check(s.lots[offer].owner<0 and s.projects.size()==2 and 1 in s.projects,"busy vacancy alongside floor")
		check(B.nearby(s,offer,0)>=C.BUSY_APPROACH and Check.snapshot(s),"rivals in range")
		var old=B.projects(s,0,true,true)
		check(old==[1],"earlier rules keep this floor")
		s.archive=[PackedInt32Array()]
		check(not Check.snapshot(s),"validate receipts before reading past landlords")
		s.archive=[]
		s.receipts=[{"finale":false,"rig":0}]
		check((B.projects(s,0).size()==2)==duo,"unserved co-owner")
		s.receipts.append({"finale":false,"proxy":1})
		check(B.projects(s,0)==[1],"served wallet keeps its upgrades")
		s.receipts=[]
		s.lots[1].level=C.MAX_LEVEL
		check(B.projects(s,0).is_empty(),"no new timer for a full tower")
