extends SceneTree
## Compare when a human-controlled seat would first get the house choice.
## Every action is scripted. No human involvement or skill is inferred.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")

class Trial:
	extends "res://core/match.gd"

	var policy=0
	var members=[]
	var seen={}
	var participated={}
	var fees=0
	var first=0
	var watched=0
	var last_cpu=-1
	var longest=0
	var run=0
	var plays=0
	var picks=0
	var no_choice=[]
	var no_input=[]
	var leases=0
	var queued=0
	var duration=0.0

	# With no specialized mixed handling, the original draw, wait and
	# challenge rules all apply. Keep starting order identical.
	func _mixed() -> bool:
		return policy==1 and super._mixed()

	# Uniform scripted actions. Permit player bets on a shared wallet
	# while preserving the real bot's hands-off rule with human partners.
	func _pick(i: int,_bot: bool) -> void:
		if s.phase in ["bet","market"] and i in members and s.duo and (i^1) in members:
			seated=members.duplicate()
			seated.erase(i^1)
			super._pick(i,true)
			seated=members
		else:super._pick(i,true)

	func _challenge() -> void:
		var held=s.contract.get("waiting",false)
		if held:queued+=1
		super._challenge()

	func _duel(rigged: bool) -> void:
		var i=s.contract.owner
		var guest=s.contract.guest
		if i in members and not seen.has(i):seen[i]=s.round
		if i in members and not rigged:fees+=1
		if s.contract.sponsored:leases+=1
		for seat in [i,guest]:
			if seat in members and not participated.has(seat):participated[seat]=s.round
		if guest not in members and i not in members:
			watched+=1
			if last_cpu==s.round-1:run+=1
			else:run=1
			longest=maxi(longest,run)
			last_cpu=s.round
		for who in members:
			if who not in [i,guest] or (policy==1 and not rigged and i==who and s.seats.size()>2):
				no_choice.erase(who)
				picks+=1
			elif who==guest or rigged:
				no_input.erase(who)
				plays+=1
		if s.duels==0 and (guest in members or i in members):first+=1
		super._duel(rigged)

	func play(count: int,pair: bool,rounds: int,seats: Array,seed_value: int,idx: int) -> Array:
		policy=idx
		members=seats
		no_choice=members.duplicate()
		no_input=members.duplicate()
		start(count,pair,rounds,seed_value,[],-1,false,C.NORMAL,false,seats)
		var rig=RandomNumberGenerator.new()
		rig.seed=seed_value*1223+3
		var judge=RandomNumberGenerator.new()
		judge.seed=seed_value*83+1
		while s.phase!="finish":
			if s.phase=="sale":
				for i in s.sale.bidders:
					decide(i,s.epoch,"bid",0,Auction.bot_price(s,i,rng))
			if s.phase!="brief":
				duration+=s.timer
				tick(maxf(C.TICK,s.timer),seats,{})
				continue
			duration+=s.timer+C.COUNTDOWN+s.arena.duration
			var ranks=range(1,s.contest.sides.size()+1)
			for k in range(ranks.size()-1,0,-1):
				var j=judge.randi_range(0,k)
				var tmp=ranks[k]
				ranks[k]=ranks[j]
				ranks[j]=tmp
			if not s.contest.finale and s.contest.rig>=0 and ranks[0]>ranks[1] and rig.randf()<0.32:
				ranks.reverse()
			preload("res://../tests/judged.gd").finish(s,ranks)
			_resolve()
			if s.settlement.winner!=ranks.find(ranks.max()) or s.settlement.tie:
				printerr("FAIL inconsistent outcome ",s.contest.game," ",s.settlement.winner," ",ranks)
				return []
		var missed=seats.size()-seen.size()
		var early=seen.values().filter(func(r):return r<=2).size()
		var wins=0.0
		for i in s.champions:
			if i in members:wins+=1.0/s.champions.size()
		return [s.duels,missed,seats.size()-participated.size(),early,first,watched,leases,queued,fees,wins,roundi(duration),plays,no_input.size(),picks,no_choice.size(),longest]

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var count=int(args[0]) if args.size()>0 else 15
	var mode=int(args[1]) if args.size()>1 else 0
	var settings=[
		[4,0,4,[0]],
		[4,0,12,[0]],
		[4,0,12,[0,1]],
		[8,0,12,[0]],
		[8,0,12,[0,1,2,3]],
		[8,1,12,[0,2,4,6]],
		[8,1,12,[0,1,2,3]],
		[2,0,4,[0]],
		[2,0,12,[0]],
		[3,0,4,[0]],
		[4,1,4,[0]],
		[4,1,4,[0,2]],
		[4,0,4,[0,1]],
		[6,0,4,[0,1]],
		[8,0,4,[0]],
		[8,0,4,[0,1,2,3]],
		[8,1,12,[0]],
		[8,1,12,[0,1,2,3,4,5]],
		[8,0,12,[0,1,2,3,4,5,6]]]
	print("MIX,policy,seats,duo,rounds,mask,matches,duels,missed,neither,early,first,spectating,leased,holds,cuts,wins,seconds,plays,inactive,picks,nopicks,streak,seed")
	if args.size()>2:
		var filtered=[]
		for pos in args[2].split(","):filtered.append(settings[int(pos)])
		settings=filtered
	for row in settings:
		var spec=row[3]
		var mask=0
		for i in spec:mask|=1<<i
		var first=int(args[3]) if args.size()>3 else 711006
		var total=[0,0,0,0,0,0,0,0,0,0.0,0,0,0,0,0,0]
		for j in count:
			var m=Trial.new()
			var result=m.play(row[0],bool(row[1]),row[2],spec,first+j,mode)
			if result.is_empty():
				quit(1)
				return
			for t in total.size()-1:total[t]+=result[t]
			total[-1]=maxi(total[-1],result[-1])
		var line=[mode,row[0],row[1],row[2],mask,count]+total+[first]
		print("MIX,",",".join(line.map(func(n):return str(n))))
	quit()
