extends SceneTree
## Separate seating effects from individual play. The normal rule engine
## handles the board, bot decisions, tickets, fees, contested rent and prizes.
## Replace only arena outcomes with independent, exchangeable finishes.
## Not a pacing test. Decisions run at their deadline. Never writes a report.
const C=preload("res://core/config.gd")
const Match=preload("res://core/match.gd")
const B=preload("res://core/bank.gd")
const BASE=108357
var rng=RandomNumberGenerator.new()
var by_draw=false

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var n=clampi(int(args[0]),1,25000) if args.size()>0 else 200
	var seats=clampi(int(args[1]),2,8) if args.size()>1 else 8
	var pairs="duo" in args
	by_draw="draw" in args
	assert(C.allowed(seats,pairs))
	var rounds=C.QUICK if "quick" in args else C.ROUNDS
	var first=int(args[3]) if args.size()>3 else BASE
	var results=[]
	for j in (seats/2 if pairs else seats):
		results.append({"seat":j,"wins":0.0,"net":0,"squares":0,"lots":0,"income":0,"lease":0,"opening":0,"rent":0,"buy":0})
	for k in n: trial(results,seats,pairs,rounds,first+k)
	print("SEAT,players,duos,rounds,seed,games,wallet,win_rate,mean_net,se_net,properties,income,first_owner,first_buy,first_rent,first_lease")
	for r in results:
		var mean_net=float(r.net)/n
		var se=sqrt(maxf(0.0,(float(r.squares)/n-mean_net*mean_net)/n))
		print("SEAT,%d,%d,%d,%d,%d,%d,%.4f,%.2f,%.2f,%.3f,%.2f,%.3f,%.3f,%.3f,%.3f"%[seats,int(pairs),rounds,first,n,r.seat+1,
			r.wins/n,mean_net,se,float(r.lots)/n,float(r.income)/n,float(r.opening)/n,float(r.buy)/n,float(r.rent)/n,float(r.lease)/n])
	quit()

func trial(totals: Array,count: int,pairs: bool,rounds: int,token: int) -> void:
	rng.seed=token*31+11
	var m=Match.new()
	m.start(count,pairs,rounds,token)
	var s=m.s
	var results=totals.duplicate()
	if by_draw:
		for k in results.size():results[s.seats[s.priority[k]].team]=totals[k]
	while s.phase!="finish":
		if s.phase=="brief":
			# A random permutation preserves the same agreed chance for
			# each wallet, even when racing in temporary crews.
			var scores=range(1,s.contest.sides.size()+1)
			for k in range(scores.size()-1,0,-1):
				var j=rng.randi_range(0,k)
				var prior=scores[k]
				scores[k]=scores[j]
				scores[j]=prior
			for i in s.contest.roster:
				var f=s.arena.actors[i]
				f.score=scores[f.side]
				if s.arena.game==1:
					f.z=float(f.score)
					f.gold=f.score
				elif s.arena.game==2:s.arena.cars[f.side].dist=f.score
			m._resolve()
			continue
		if s.round==1:
			var team=s.seats[s.turn].team
			if s.phase=="buy":results[team].buy+=1
			if s.phase=="rent":results[team].rent+=1
			if s.phase=="result" and s.contest.finale:
				for index in results.size():
					results[index].opening+=B.portfolio(s,B.holder(s,index)).size()
		if s.phase=="owner" and s.contract.sponsored:results[s.seats[s.contract.guest].team].lease+=1
		m.tick(maxf(C.TICK,s.timer),[],{})
	for row in B.standing(s):
		var r=results[s.seats[row.seat].team]
		r.net+=row.worth
		r.squares+=row.worth*row.worth
		r.lots+=B.portfolio(s,row.seat).size()
		if row.rank==1:r.wins+=(2.0 if pairs else 1.0)/s.champions.size()
	for seat in s.seats:results[seat.team].income+=seat.rent+seat.fees
