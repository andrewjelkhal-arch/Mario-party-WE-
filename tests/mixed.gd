extends SceneTree
## Dedicated duels, short holds and sponsored matches with CPUs present.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Check=preload("res://core/checkpoint.gd")
const Turns=preload("res://core/match.gd")
const Held=preload("res://../tests/held.gd")
var passed=0
var errors=0

func check(ok: bool,label: String) -> void:
	if ok:passed+=1
	else:
		if errors<8:printerr("FAIL ",label)
		errors+=1

func _initialize() -> void:
	for n in range(2,C.MAX_PLAYERS+1):
		for duo in [false,true]:
			if not C.allowed(n,duo):continue
			for mask in range(1,(1<<n)-1):
				var people=range(n).filter(func(i):return (mask&(1<<i))!=0)
				city(n,duo,mask,people)
	for duo in [false,true]:
		for key in 32:
			tenant(duo,key)
	for take in [true,false]:pending(take)
	book()
	print(("PASS" if not errors else "FAIL")," mixed / ",passed," checks / all mixed seating arrangements, held claims, guest consent, city hosts and rotation")
	quit(int(errors>0))

func last_roll(m,round_no: int) -> void:
	var s=m.s
	s.round=round_no
	m._round()
	s.number=s.seats.size()-1
	m._turn()
	m._advance()

func city(n: int,duo: bool,mask: int,people: Array) -> void:
	var m=Turns.new()
	m.start(n,duo,C.ROUNDS,401+n+mask,[],-1,false,C.NORMAL,false,people)
	var s=m.s
	last_roll(m,1)
	check(s.phase=="bet" and s.contest.finale,"first round optional")
	Held.finish(m)
	last_roll(m,C.GUARANTEE_ROUND)
	var d=s.contract
	var cpus=range(n).filter(func(i):return i not in people and (not duo or (i^1) not in people))
	check(s.phase=="notice" and d.sponsored and d.featured and d.guest==s.actor and d.amount==C.OPENING_RENT,"opening city")
	check(d.guest in people and not B.same(s,d.guest,d.owner) and Check.snapshot(s),"first duel involves human")
	check(d.owner in (people if cpus.is_empty() else cpus),"opener selects a rival")
	m.tick(s.duration,people,{})
	check(s.phase=="owner" and s.actor==d.owner and Check.snapshot(s),"lease becomes a real duel")
	m._duel(false)
	Held.finish(m)
	m._after_game()
	check(s.phase=="bet" and s.contest.finale,"only one dedicated duel")
	Held.finish(m)
	for r in range(C.GUARANTEE_ROUND+1,C.GUARANTEE_ROUND+people.size()+2):
		var previously=B.Bills.served(s)
		last_roll(m,r)
		if cpus.is_empty() or people.all(func(i):return i in previously):
			check(s.phase=="bet" and s.contest.finale,"no duplicate award and no extra claim on human cash")
			break
		d=s.contract
		check(s.phase=="notice" and d.sponsored and Check.snapshot(s),"debut sponsor")
		check(d.owner in people and d.owner not in previously and d.guest in cpus,"one new host, CPU-only tenant")
		check(d.amount==(C.OPENING_RENT if n==2 else C.space(1).rent),"opening valuation")
		m.tick(s.duration,people,{})
		check(s.phase=="owner" and s.actor==d.owner,"human receives the offer")
		check(m.decide(s.actor,s.epoch,"cut" if r%2 else "rig"),"either house choice")
		Held.finish(m)
		check(d.owner in B.Bills.served(s),"debut recorded")
		m._after_game()
		Held.finish(m)

func tenant(duo: bool,key: int) -> void:
	for person in [false,true]:
		var people=[1,2] if person else [1]
		var m=Turns.new()
		m.start(4,duo,C.ROUNDS,9000+key,[],-1,false,C.NORMAL,false,people)
		var s=m.s
		s.number=s.round_order.find(2)
		m._turn()
		s.seats[s.turn].pos=1
		s.lots[1].owner=0 if duo else 1
		m._land()
		check(s.phase=="rent" and s.contract.featured,"tenant opportunity")
		if person and key%2:check(m.decide(2,s.epoch,"pay"),"can choose to pay")
		else:m.tick(s.timer,people,{})
		if person:
			check(s.phase=="notice" and s.notice_key=="cash","choice and timeout preserved")
		else:
			check(s.phase=="owner" and s.actor==1 and Check.snapshot(s),"bot challenges first human representative")

func pending(take: bool) -> void:
	var people=[1,5]
	var m=Turns.new()
	m.start(6,false,C.ROUNDS,335,[],-1,false,C.NORMAL,false,people)
	var s=m.s
	s.round_order=range(6)
	m._turn()
	s.lots[1].owner=4
	s.lots[13].owner=5
	s.seats[2].pos=10
	for i in 2:
		s.seats[i].pos=1
		m._land()
		check(not s.contract.featured and s.contract.get("waiting",false)==bool(i),"early CPU claim then human standby")
		m._challenge()
		check(Check.snapshot(s),"accept a reservation behind a CPU claim")
		if i==1:
			check(m.held_index(s)==1,"right guest reserved")
			var bad=s.duplicate(true)
			bad.overflow[0].waiting=true
			check(not Check.snapshot(bad),"reject two reservations")
			if not take:s.lots[13].owner=-1
		m.tick(s.timer,people,{})
	if take:
		s.seats[2].pos=13
		m._land()
		m.tick(s.timer,people,{})
		check(s.phase=="owner" and s.actor==5 and not m.waiting(s),"bot delivers priority challenge")
		check(s.overflow.size()==2 and s.overflow[0].guest==0 and s.overflow[1].guest==1,"landing order stays intact")
	else:
		check(s.phase=="owner" and s.actor==4 and s.contract.guest==1,"release only the held challenger")
		check(s.overflow.size()==1 and s.overflow.front().guest==0,"earlier claim retained")
	check(Check.snapshot(s),"valid contract after reservation")

func book() -> void:
	var m=Turns.new()
	m.start(4,false,C.ROUNDS,55,[],-1,false,C.NORMAL,false,[0])
	var s=m.s
	for r in range(1,5):
		s.round=r
		m._round()
		s.number=s.round_order.find(1)
		m._turn()
		s.seats[1].pos=1
		s.lots[1].owner=0 if r==1 else 2
		m._land()
		check(s.contract.featured==(r!=3),"no consecutive bot-only booking")
		m._challenge()
		if r!=3:
			m._duel(false)
			Held.finish(m)
		s.number=4
		s.turn=s.round_order.back()
		m._finale(0)
		Held.finish(m)
