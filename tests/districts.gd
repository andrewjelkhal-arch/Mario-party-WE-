extends SceneTree
## Did a complete district actually collect rent or a host fee?
## Guest and fee terms are locked at landing even if a lot later changes hands.
const C=preload("res://core/config.gd")
const Judge=preload("res://../tests/judged.gd")
const B=preload("res://core/bank.gd")
var chance=RandomNumberGenerator.new()

class Study:
	extends "res://core/match.gd"
	var held={}
	var made=0
	var visits=0
	var collected=0
	var rent_total=0
	var rent_over=0
	var hosted=0
	var fee_total=0
	var fee_over=0

	func _contract(owner: int,lot: int,amount: int,sponsored: bool) -> void:
		super._contract(owner,lot,amount,sponsored)
		held.erase(s.turn)
		if lot>=0 and B.set_owned(s,lot):
			held[s.turn]=s.round
			visits+=1

	func _rent_paid(who: int,paid: int,base: int,scale: int) -> void:
		if held.get(who)!=s.round or paid<=0:return
		collected+=1
		rent_total+=paid
		rent_over+=maxi(0,paid-base/C.SET_MULTIPLIER*scale)

	func _pay() -> void:
		var deal=s.contract
		var before=s.seats[deal.owner].rent
		super._pay()
		_rent_paid(deal.guest,s.seats[deal.owner].rent-before,deal.amount,1)

	func _resolve() -> void:
		super._resolve()
		var c=s.contest
		var result=s.settlement
		for d in result.deals:_rent_paid(d.guest,d.amount,d.base,1 if d.tie else C.CHALLENGE_MULT)
		if c.hosts.is_empty():return
		if c.finale:
			if not B.set_owned(s,c.district*4+1):return
		elif held.get(s.contract.guest)!=s.round:return
		hosted+=1
		var bill=result.pool
		var actual=0
		for pay in bill.hosts.values():actual+=pay
		fee_total+=actual
		var ordinary=B.pool(bill.tickets,-1 if result.tie else result.winner,c.hosts,c.cut-C.SET_CUT,c.matched)
		fee_over+=maxi(0,actual-maxi(ordinary.fee,B.guarantee(c)))

func trial(seats: int,duo: bool,key: int):
	chance.seed=key*71+3
	var play=Study.new()
	play.start(seats,duo,C.ROUNDS,key)
	var s=play.s
	var entries=0
	while s.phase!="finish":
		if play.made==0 and entries!=s.ledger.size():
			entries=s.ledger.size()
			for district in C.DISTRICTS.size():
				if B.set_owned(s,district*4+1):
					play.made=s.round
					break
		if s.phase!="brief":
			play.tick(maxf(C.TICK,s.timer),[],{})
			continue
		var scores=range(1,s.contest.sides.size()+1)
		for k in range(scores.size()-1,0,-1):
			var j=chance.randi_range(0,k)
			var tmp=scores[k]
			scores[k]=scores[j]
			scores[j]=tmp
		Judge.finish(s,scores)
		play._resolve()
	return play

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var count=int(args[0]) if args.size() else 10
	var first=int(args[1]) if args.size()>1 else 603812
	var sizes=args[2].split(",") if args.size()>2 else ["2","4","6","8"]
	print("SETS,seats,duo,games,seed,formed,round_total,visited,paid_rent,paid_fee,earned,more_rent,more_fee,any_extra,visits,collections,rent,rent_over,hosted,fees,fee_over")
	for size in sizes:
		var seats=int(size)
		for duo in [false,true]:
			if not C.allowed(seats,duo):continue
			var totals=[]
			for game in count:
				var m=trial(seats,duo,first+game)
				if (m.made==0 and (m.visits>0 or m.hosted>0)) or m.visits<m.collected or m.fee_total<m.fee_over or m.rent_total<m.rent_over:
					printerr("FAIL district measurement ",first+game)
					quit(1)
					return
				var row=[m.made>0,m.made,m.visits>0,m.collected>0,m.fee_total>0,m.rent_total+m.fee_total>0,
					m.rent_over>0,m.fee_over>0,m.rent_over+m.fee_over>0,m.visits,m.collected,m.rent_total,m.rent_over,
					m.hosted,m.fee_total,m.fee_over]
				if totals.is_empty():
					totals.resize(row.size())
					totals.fill(0)
				for j in row.size():totals[j]+=int(row[j])
			print("SETS,",",".join(([seats,int(duo),count,first]+totals).map(func(k):return str(k))))
	quit()
