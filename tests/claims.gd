extends SceneTree
## Every actual group of rent claims is settled twice with identical
## cash, wagers, prizes and finishing order. Only claim insertion changes.
const C=preload("res://core/config.gd")
const Match=preload("res://core/match.gd")
const B=preload("res://core/bank.gd")
const FIRST=291000
var rng=RandomNumberGenerator.new()
var stats={}
var failures=0

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var n=int(args[0]) if args.size() else 6
	for duo in [false,true]:
		if args.size()>1 and int(args[1])!=int(duo):continue
		stats={"seeds":n,"hosted":0,"multiple":0,"bills":0,"short":0,"order":0,"shift":0,"top":0,"first":-1,"missed":0,"neither":0}
		for k in n:season(duo,FIRST+k)
		print("Duo ",int(duo)," ",stats)
	shortfalls()
	if not failures:print("PASS claims")
	quit(int(failures>0))

func season(duo: bool,key: int) -> void:
	rng.seed=key*83+1
	var m=Match.new()
	m.start(8,duo,12,key)
	var s=m.s
	var hosted=[]
	var owners=[]
	while s.phase!="finish":
		if s.phase=="owner":
			if s.contract.owner not in hosted:hosted.append(s.contract.owner)
			stats.hosted+=1
		if s.phase!="brief":
			m.tick(maxf(C.TICK,s.timer),[],{})
			continue
		# Exchangeable rankings as in the seat order study.
		var scores=range(1,s.contest.sides.size()+1)
		for k in range(scores.size()-1,0,-1):
			var j=rng.randi_range(0,k)
			var tmp=scores[k]
			scores[k]=scores[j]
			scores[j]=tmp
		for i in s.contest.roster:
			var f=s.arena.actors[i]
			f.score=scores[f.side]
			if s.arena.game==1:
				f.z=float(f.score)
				f.gold=f.score
			elif s.arena.game==2:s.arena.cars[f.side].dist=f.score
		var flip
		if s.contest.finale:
			for d in s.overflow:
				stats.bills+=1
				if d.owner not in owners:owners.append(d.owner)
			if s.overflow.size()>=2:
				stats.multiple+=1
				flip=Match.new()
				flip.s=s.duplicate(true)
				flip.s.overflow.reverse()
				flip._resolve()
		m._resolve()
		if s.contest.finale:
			for d in s.settlement.deals:
				if not d.saved and d.amount<(d.base if d.tie else d.base*C.CHALLENGE_MULT):
					stats.short+=1
		if flip:
			var difference=0
			for k in s.accounts.size():
				var member=B.holder(s,k)
				difference=maxi(difference,absi(B.worth(s,member)-B.worth(flip.s,member)))
			if difference or s.seats!=flip.s.seats or s.accounts!=flip.s.accounts:
				stats.order+=1
				if stats.first<0:stats.first=key
				if B.champions(s)!=B.champions(flip.s):stats.top+=1
				stats.shift=maxi(stats.shift,difference)
				failures+=1
	for i in s.seats.size():
		if i not in hosted:
			stats.missed+=1
			if i not in owners:stats.neither+=1

func shortfalls() -> void:
	# Preset the wallets and arena scores, then use the actual finale
	# settlement, including team ranks, prize eligibility and receipts.
	for reverse in [false,true]:
		check_case(reverse,false,[0,1,2,3,4,5,6,7],[150,0,0],[[0,1,60],[1,2,50]],{0:120,1:100},[30,20,100])
		check_case(reverse,true,[0,1,2,3],[101,0],[[0,2,80],[1,4,40]],{0:67,1:34},[0,67])
		check_case(reverse,false,[0,0,2,3,4,5,6,7],[100,0],[[0,1,50],[1,0,50]],{0:50,1:0},[50,50])
		check_case(reverse,true,[1,0,2,3],[0,0],[[0,2,80,true],[1,4,100]],{0:0,1:C.BOUNTY},[0,0])
		check_case(reverse,false,[0,1,2,3,4,5,6,7],[150,0,0],[[0,1,60],[1,2,50]],{0:120,1:40},[30,0,40],80)

func check_case(reverse: bool,duo: bool,scores: Array,money: Array,bills: Array,expected: Dictionary,remaining: Array,debt: int=0) -> void:
	var m=Match.new()
	m.start(8,duo,C.QUICK,71008)
	var s=m.s
	for t in money.size():s.accounts[t].cash=money[t]
	s.accounts[1].debt=debt
	for b in bills:
		s.overflow.append({"guest":b[0],"owner":b[1],"amount":b[2],"bounty":b.size()>3,"lot":1})
	if reverse:s.overflow.reverse()
	m._finale(0)
	for i in 8:m.decide(i,s.epoch,"bet",-1,0)
	m._brief()
	for i in 8:s.arena.actors[i].score=scores[s.seats[i].team]
	m._resolve()
	var paid={}
	for j in s.overflow.size():
		var actual=s.settlement.deals[j]
		if actual.guest!=s.overflow[j].guest:
			failures+=1
			printerr("FAIL bill order")
		paid[actual.guest]=actual.amount
	var now=s.accounts.slice(0,money.size()).map(func(a):return a.cash)
	if paid!=expected or now!=remaining:
		failures+=1
		printerr("FAIL ",bills," / reversed ",reverse," got ",paid," / ",now," expected ",expected," / ",remaining)
