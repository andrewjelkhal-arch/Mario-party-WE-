extends SceneTree
## Reference model for own-side markets. An equal-chance side must break
## even over every possible winner before fees, no matter its stake.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Check=preload("res://core/checkpoint.gd")
const Turns=preload("res://core/match.gd")
var passed=0
var failed=0

func check(ok: bool,label: String) -> void:
	if ok:passed+=1
	else:
		if failed<10:printerr("FAIL ",label)
		failed+=1

func _initialize() -> void:
	var draws=RandomNumberGenerator.new()
	draws.seed=2782307
	var books=0
	for n in range(2,9):
		for paired in [false,true]:
			if paired and not C.allowed(n,true):continue
			for j in 32:
				var sizes=[]
				for i in n:
					sizes.append(0 if draws.randf()<0.18 else draws.randi_range(10,215))
				sides(n,paired,sizes,0)
				sides(n,paired,sizes,draws.randi_range(10,30))
				books+=2
	examples()
	loan()
	rules()
	print(("PASS" if not failed else "FAIL")," matching / ",passed," checks / ",books," books / all winning sides, voids, paired shares, credit, live and archived bills")
	quit(int(failed>0))

func sides(n: int,paired: bool,sizes: Array,tax: int) -> void:
	var groups=[]
	var funds=[]
	var mean=[]
	var hosts=[1,1,0] if tax>0 else []
	for i in range(0,n,2 if paired else 1):
		groups.append([i,i+1] if paired else [i])
		funds.append(sizes[i]+sizes[i+1] if paired else sizes[i])
		mean.append(0)
	var book=B.book(n,paired)
	book.contest={"matched":true,"sides":groups,"cut":tax,"hosts":hosts,"finale":true}
	B.open_market(book)
	for i in n:check(B.stake(book,groups,i,B.side_of(groups,i),sizes[i]),"accept ticket")
	for win in range(-1,groups.size()):
		var s=book.duplicate(true)
		var payment=0
		for k in groups.size():
			if k!=win and win>=0:payment+=mini(funds[k],funds[win])
		var fee=payment*tax/100
		var quotes={}
		if win>=0:
			for i in groups[win]:
				if sizes[i]>0:quotes[i]=B.quote(s,i,win,sizes[i]).profit
			check(B.house_now(s,win)==fee,"house based on actual risk")
		var reversed=s.bets.duplicate()
		reversed.reverse()
		var forward=B.pool(s.bets,win,hosts,tax,true)
		check(forward==B.pool(reversed,win,hosts,tax,true),"ticket arrival order")
		var paid=B.settle(s,win,hosts,tax)
		check(paid.voided==(payment==0) and paid.fee==fee,"no fee on returned chips")
		var paid_out=0
		for value in paid.hosts.values():paid_out+=value
		check(paid_out==fee,"host split")
		for k in groups.size():
			var net=0
			var shared=0
			for i in groups[k]:
				var got=paid.net[i]
				shared+=paid.hosts.get(i,0)
				net+=got
				check(got>=-sizes[i] and (sizes[i]>0 or got==0),"never lose beyond stake")
				if i in quotes:check(got==quotes[i],"quote equals net profit")
				if k!=win and win>=0 and funds[k]:
					var ideal=float(sizes[i])*mini(funds[k],funds[win])/funds[k]
					check(absf(-float(got)-ideal)<1.0,"refund by proportion")
			var loss=0 if win<0 else mini(funds[k],funds[win])
			check(net==(payment-fee if k==win else -loss),"side liability")
			var opening=C.PAIR_CASH if paired else C.START_CASH
			check(s.accounts[k].cash==opening+net+shared and s.accounts[k].wagers==net,"wallet and chart")
			mean[k]+=net
	if tax==0:
		for total in mean:check(total==0,"no minimum-stake advantage against equally likely rivals")

func examples() -> void:
	var tickets=[{"seat":0,"pick":0,"amount":10},{"seat":1,"pick":1,"amount":100},{"seat":2,"pick":2,"amount":50}]
	var open=B.pool(tickets,0,[0],10)
	check(open.bonus[0]==135 and open.refunds.is_empty() and open.fee==15,"traditional pool has underdog payouts")
	var even=B.pool(tickets,0,[0],10,true)
	check(even.bonus[0]==18 and even.refunds=={1:90,2:40} and even.fee==2,"only 20 matched, 130 returned")
	var combined=B.pool(tickets,1,[0],10,true)
	check(combined.bonus[1]==54 and combined.refunds.is_empty(),"large winner collects both smaller risks")

func loan() -> void:
	for win in [-1,0,1]:
		var s=B.book(2,false)
		s.contest={"matched":true,"sides":[[0],[1]],"hosts":[1],"cut":10,"proxy":1}
		s.accounts[0].cash=0
		B.open_market(s)
		check(B.stake(s,s.contest.sides,0,0,25,true),"legal credit")
		check(B.stake(s,s.contest.sides,1,1,10),"rival ticket")
		var res=B.settle(s,win,[1],10,C.HOST_GUARANTEE)
		if win<0:
			check(s.accounts[0].cash==0 and s.accounts[0].debt==0,"void credit")
		elif win==0:check(B.worth(s,0)==9-20 and res.net[0]==9,"credit winner")
		else:check(B.worth(s,0)==-10-20 and res.net[0]==-10,"no interest on top of original fee")
		check(res.hosts[1]==C.HOST_GUARANTEE,"house floor stays independent")

func rules() -> void:
	for n in [2,4,8]:
		for finale in [true,false]:
			for legacy in [true,false]:
				var m=Turns.new()
				m.start(n,false,C.ROUNDS,119)
				var s=m.s
				if finale:
					s.number=n
					s.turn=s.round_order.back()
					m._finale(0)
				else:
					s.number=s.round_order.find(0)
					m._turn()
					m._contract(1,-1,C.OPENING_RENT,true)
					m._challenge()
					m._duel(false)
				check(s.contest.matched==(finale or n==2),"only own-side markets")
				if legacy:s.contest.erase("matched")
				else:
					var bad=s.duplicate(true)
					bad.contest.matched=not s.contest.matched
					check(not Check.snapshot(bad),"reject inconsistent market type")
				for i in n:
					var pick=i if finale else mini(i,1)
					m.decide(i,s.epoch,"bet",pick,10 if i==0 else 100)
				m._brief()
				var ratings=range(s.contest.sides.size(),0,-1)
				preload("res://../tests/judged.gd").finish(s,ratings)
				m._resolve()
				check(Check.snapshot(s),"matched or legacy result snapshot")
				var value=-10 if not legacy and (finale or n==2) else -100
				check(s.settlement.pool.net[1]==value,"liability follows offered terms")
				var receipt=s.receipts.front()
				check(receipt.rows[1][B.Entry.BET]==value and receipt.rows[1][B.Entry.STAKE]==100,"slip separates risk and settlement")
				var past=B.Bills.unpack(B.Bills.pack(receipt),n)
				check(past.rows==receipt.rows,"archived ticket matches")
				var amount=90 if value==-10 else 0
				check(B.returned(past)==(n-1)*amount and B.returned(past,1)==amount,"unmatched chip disclosure")
