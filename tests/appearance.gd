extends SceneTree
## Replay a fixed list of challenges. No prediction about how players
## would respond to the new rule. Compare opportunities and timing only.
class Original:
	extends "res://core/match.gd"

	func _wait_limit() -> int:return 0
	func _represent(owner: int,_handled: Array) -> int:return owner

const C=preload("res://core/config.gd")
var rng=RandomNumberGenerator.new()
var raw=[]
var counts=[]
var counters=[]
const VARIANTS=["first","debut","new_wallet","pair_rotation","shortlist"]

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var n=int(args[0]) if args.size() else 64
	print("TRIAL,seats,duo,games,selection,opportunities,misses,missed_wallets,deferred,reassigned,remaining_turns")
	for count in [8,6,4,2]:
		for duo in [false,true]:
			if not C.allowed(count,duo):continue
			counts=[]
			for k in VARIANTS.size():
				counts.append({"open":0,"miss":0,"wallet":0,"wait":0,"change":0,"time":0})
			for k in n:
				read_table(count,duo,291000+k)
				for mode in VARIANTS.size():
					if not duo and mode in [2,3]:continue
					apply(count,duo,mode)
			for mode in VARIANTS.size():
				if not duo and mode in [2,3]:continue
				var entry=counts[mode]
				print("TRIAL,%d,%d,%d,%s,%d,%d,%d,%d,%d,%d"%[count,int(duo),n,VARIANTS[mode],entry.open,entry.miss,entry.wallet,entry.wait,entry.change,entry.time])
	quit()

func apply(count: int,duo: bool,mode: int) -> void:
	var tally=counts[mode]
	var hosted=[]
	var wallets=[]
	for row in raw:
		if row.is_empty():continue
		tally.open+=1
		var original=row.front()[0]
		var pick=original
		if mode==3 and pick in hosted and (pick^1) not in hosted:pick=pick^1
		if mode and (pick in hosted if mode!=2 else (pick/2) in wallets) and hosted.size()<count:
			var remaining=count-row.front()[1]-1
			if remaining>0 and (mode!=4 or remaining<=count/2):
				tally.wait+=1
				tally.time+=remaining
				for block in row:
					var next=block[0]
					if mode==3 and next in hosted and (next^1) not in hosted:next=next^1
					if (next not in hosted if mode!=2 else (next/2) not in wallets):
						pick=next
						break
		if pick!=original:tally.change+=1
		if pick not in hosted:hosted.append(pick)
		var key=pick/2 if duo else pick
		if key not in wallets:wallets.append(key)
	tally.miss+=count-hosted.size()
	tally.wallet+=(count/2 if duo else count)-wallets.size()

func read_table(n: int,duo: bool,key: int) -> void:
	rng.seed=key*83+1
	var m=Original.new()
	m.start(n,duo,C.ROUNDS,key)
	var s=m.s
	raw=[]
	for k in C.ROUNDS:raw.append([])
	while s.phase!="finish":
		var row=raw[s.round-1]
		if s.phase=="owner":row.append([s.contract.owner,s.number])
		if s.phase!="brief":
			m.tick(maxf(C.TICK,s.timer),[],{})
			continue
		if s.contest.finale:
			for bill in s.overflow:row.append([bill.owner,s.round_order.find(bill.guest)])
		var order=range(1,s.contest.sides.size()+1)
		for k in range(order.size()-1,0,-1):
			var j=rng.randi_range(0,k)
			var tmp=order[k]
			order[k]=order[j]
			order[j]=tmp
		for i in s.contest.roster:
			var f=s.arena.actors[i]
			f.score=order[f.side]
			if s.arena.game==1:
				f.z=float(f.score)
				f.gold=f.score
			elif s.arena.game==2:s.arena.cars[f.side].dist=f.score
		m._resolve()
