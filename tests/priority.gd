extends SceneTree
## Study of capped deferrals. Every policy starts from the same seeds.
## Ranks use an independent generator. No changes to the real game.
const Match=preload("res://core/match.gd")
const C=preload("res://core/config.gd")
var rng=RandomNumberGenerator.new()

class Trial:
	extends "res://core/match.gd"
	var seen=[]
	var limit=0
	var rotate=false
	var openings=0
	var waited=0
	var swaps=0
	var turns=0

	func agent(owner: int) -> int:
		if rotate and s.duo and owner in seen and (owner^1) not in seen:return owner^1
		return owner

	func possible(start: int) -> bool:
		var stop=mini(s.seats.size(),start+limit+1)
		for k in range(s.number+1,stop):
			var who=s.round_order[k]
			for distance in range(1,C.DIE+1):
				var owner=s.lots[(s.seats[who].pos+distance)%C.SPACES].owner
				if owner>=0 and not B.same(s,owner,who) and agent(owner) not in seen:return true
		return false

	func _contract(owner: int,lot: int,amount: int,sponsored: bool) -> void:
		super._contract(owner,lot,amount,sponsored)
		if s.spotlight or sponsored:return
		var rep=agent(owner)
		if rep in seen and (not s.overflow.is_empty() or possible(s.number)):
			s.contract.featured=false
		else:s.contract.owner=rep

	func _advance() -> void:
		if not s.spotlight and not s.overflow.is_empty():
			var first=s.round_order.find(s.overflow.front().guest)
			if not possible(first):
				turns+=s.number-first
				s.contract=s.overflow.pop_front()
				s.contract.featured=true
				super._challenge()
				return
		super._advance()

	func _challenge() -> void:
		if not s.spotlight:
			if not s.contract.featured:
				if s.overflow.is_empty():waited+=1
				s.overflow.append(s.contract.duplicate())
				_news("Pending","Pending","duel")
				return
			elif not s.overflow.is_empty():
				swaps+=1
				turns+=s.number-s.round_order.find(s.overflow.front().guest)
		super._challenge()

	func _duel(rigged: bool) -> void:
		if s.contract.owner not in seen:seen.append(s.contract.owner)
		openings+=1
		super._duel(rigged)

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var n=int(args[0]) if args.size() else 16
	var count=int(args[1]) if args.size()>1 else 8
	print("TRIAL,seats,duo,games,rotate,limit,openings,missed,waits,swaps,turns")
	for duo in [false,true]:
		for limit in [-1,0,1,2,3,4,7]:
			if limit==0 and not duo:continue
			if limit>=count:continue
			var row=[0,0,0,0,0]
			for k in n:
				var m=run(count,duo,291000+k,limit)
				row[0]+=m.openings
				row[1]+=count-m.seen.size()
				row[2]+=m.waited
				row[3]+=m.swaps
				row[4]+=m.turns
			print("TRIAL,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d"%([count,int(duo),n,int(duo and limit>=0),maxi(0,limit)]+row))
	quit()

func run(n: int,duo: bool,key: int,limit: int):
	rng.seed=key*83+1
	var m=Trial.new()
	m.limit=maxi(0,limit)
	m.rotate=duo and limit>=0
	m.start(n,duo,C.ROUNDS,key)
	var s=m.s
	while s.phase!="finish":
		if s.phase!="brief":
			m.tick(maxf(C.TICK,s.timer),[],{})
			continue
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
		m._resolve()
	return m
