extends SceneTree
## Which rule blocks a first turn as the house? Keep the landing logic
## live, replace sport rankings with an independent fixed-seed shuffle.
const C=preload("res://core/config.gd")
const Judge=preload("res://../tests/judged.gd")
var rng=RandomNumberGenerator.new()

class Trial:
	extends "res://core/match.gd"
	var seen={}
	var landed={}
	var challenged={}
	var waited=0
	var turns=0
	var replaced=0
	var longest=0
	var plan="current"
	var sites=0
	var switched=0
	var traffic=0
	var rent_duels=0
	var missing=0
	var paying=0
	var waiting_turn=-1
	var new_lots=0

	# Compare one rule at a time. "Current" uses real game code for
	# both choices. "Before" uses the old two-turn rule and vacancy.
	func _wait_limit() -> int:
		if plan=="current":return super._wait_limit()
		if plan in ["prior_order","capped"] and s.round>=4:
			return s.seats.size()-1 if s.rounds-s.round<4 else mini(s.seats.size()-1,4)
		if plan=="open":return s.seats.size()-1
		if plan=="four":return mini(4,s.seats.size()-1)
		if plan=="late" and s.rounds-s.round<4:return s.seats.size()-1
		return 2 if s.seats.size()>=6 else 0

	func _turn() -> void:
		super._turn()
		if s.round not in C.PERMIT_ROUNDS:return
		var prior=B.projects(s,s.turn,true,true)
		if plan=="before":s.projects=prior
		if s.projects!=prior:
			switched+=1
			if s.projects.size()>prior.size():new_lots+=1

	func _contract(owner: int,lot: int,amount: int,sponsored: bool) -> void:
		super._contract(owner,lot,amount,sponsored)
		if sponsored:return
		landed[owner]=true
		if s.duo:landed[owner^1]=true

	func _record() -> void:
		if waiting_turn>=0:
			var lag=s.number-waiting_turn
			turns+=lag
			longest=maxi(longest,lag)
			waiting_turn=-1

	func _advance() -> void:
		var held=waiting(s)
		super._advance()
		if held and s.phase=="owner":_record()

	func _challenge() -> void:
		if s.contract.get("waiting",false):
			waited+=1
			waiting_turn=s.number
		if waiting(s) and s.contract.featured:
			replaced+=1
			_record()
		var i=s.contract.owner
		challenged[i]=true
		if s.duo:challenged[i^1]=true
		super._challenge()

	func _duel(rigged: bool) -> void:
		seen[s.contract.owner]=true
		rent_duels+=1
		super._duel(rigged)

func run(n: int,duo: bool,key: int,policy: String):
	rng.seed=key*83+1
	var m=Trial.new()
	m.plan=policy
	m.start(n,duo,C.ROUNDS,key)
	if policy=="prior_order":m.balanced_turns=false
	var s=m.s
	while s.phase!="finish":
		if s.phase!="brief":
			if s.phase=="roll" and not s.projects.is_empty() and s.lots[s.projects[0]].owner==-1:
				m.sites+=1
				m.traffic+=m.B.nearby(s,s.projects[0],s.turn)
			m.tick(maxf(C.TICK,s.timer),[],{})
			continue
		var scores=range(1,s.contest.sides.size()+1)
		for k in range(scores.size()-1,0,-1):
			var j=rng.randi_range(0,k)
			var tmp=scores[k]
			scores[k]=scores[j]
			scores[j]=tmp
		Judge.finish(s,scores)
		m._resolve()
	for i in n:
		if i in m.seen:continue
		if i not in m.landed:m.missing+=1
		elif i not in m.challenged:m.paying+=1
	return m

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var n=int(args[0]) if args.size() else 12
	var count=int(args[1]) if args.size()>1 else 8
	var first=int(args[2]) if args.size()>2 else 291000
	var options=args.slice(3) if args.size()>3 else ["before","traffic","four","late","open","current"]
	print("STUDY,seats,duo,first,games,policy,misses,unvisited,unchallenged,overflow,openings,waits,replaced,turns,longest,vacant,traffic,switched,extras")
	var singles="singles" in options
	options.erase("singles")
	for duo in [false] if singles else [false,true]:
		for id in options:
			var row=[0,0,0,0,0,0,0,0,0,0,0,0,0]
			for k in n:
				var m=run(count,duo,first+k,id)
				var lost=count-m.seen.size()
				var nums=[lost,m.missing,m.paying,lost-m.missing-m.paying,m.rent_duels,m.waited,m.replaced,m.turns,0,m.sites,m.traffic,m.switched,m.new_lots]
				for j in nums.size():row[j]+=nums[j]
				row[8]=maxi(row[8],m.longest)
			print("STUDY,"+",".join([count,int(duo),first,n,id]+row))
	quit()
