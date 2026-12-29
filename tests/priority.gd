extends SceneTree
## Study of capped deferrals. Every policy starts from the same seeds.
## Ranks use an independent generator. Exercise the game's actual
## challenge logic. Only the cap and co-owner rotation vary.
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

	func _wait_limit() -> int:return limit

	func _represent(owner: int,handled: Array) -> int:
		return super._represent(owner,handled) if rotate else owner

	func _advance() -> void:
		var first=s.round_order.find(s.overflow.front().guest) if waiting(s) else -1
		super._advance()
		if first>=0 and s.phase=="owner":turns+=s.number-first

	func _challenge() -> void:
		if s.contract.get("waiting",false):waited+=1
		if waiting(s) and s.contract.featured:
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
