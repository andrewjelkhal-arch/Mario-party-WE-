extends SceneTree
## Public input to wallet receipts, including simultaneous Duo choices.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Room=preload("res://network/room.gd")
const Orders=preload("res://ui/orders.gd")
var passed=0
var failed=0

func check(ok: bool,what: String) -> void:
	if ok:
		passed+=1
	else:
		printerr("FAIL ",what)
		failed+=1

func _initialize() -> void:
	tickets()
	accounting()
	tied_tables()
	if failed==0: print("PASS terms / ",passed," checks")
	quit(1 if failed else 0)

func tickets() -> void:
	var room=Room.new()
	room.open(4,2,true,4,-1)
	room.launch(284)
	var s=room.state
	var orders=Orders.new()
	var sides=[[0,1],[2,3]]
	var wallet=B.account(s,0)
	for redraw in [false,true]:
		wallet.cash=180
		room.game._prepare(0,sides,true,-1,-1,[],0,0)
		orders.reset(s,room.seats)
		check(orders.act(room,1,4),"first partner bets")
		check(wallet.cash==150,"partner locks 30")
		if redraw: orders.refresh(s,0)
		check(orders.act(room,0,4),"review revised ticket")
		check(B.bet_of(s,0).is_empty() and orders.amounts[0]==15,"no silent bet resize")
		check(orders.act(room,0,4) and wallet.cash==135,"confirmed new amount")
		check(B.settle(s,0,[],0).voided and wallet.cash==180,"both refunded")
	wallet.cash=0
	room.game._prepare(0,sides,true,-1,-1,[],0,0)
	orders.reset(s,room.seats)
	check(not room.choose(0,s.epoch,"bet",0,10),"authority checks loan permission")
	check(orders.act(room,0,4) and wallet.debt==0,"first press borrows nothing")
	check(orders.act(room,0,3) and not orders.approved.has(0),"edited terms revoke confirmation")
	check(orders.act(room,0,4) and wallet.debt==0,"review after edit")
	check(orders.act(room,0,4) and wallet.debt==B.debt_due(),"explicit credit")
	check(not room.choose(1,s.epoch,"borrow",0,10),"stale request cannot borrow twice")
	check(orders.act(room,1,4) and B.bet_of(s,1).is_empty(),"review second partner after shared credit")
	check(orders.act(room,1,4) and B.bet_of(s,1).amount==15 and not B.bet_of(s,1).loan,"remaining 15")
	check(B.settle(s,0,[],0).voided and wallet.debt==0 and wallet.cash==0,"void joint credit once")
	var duel=[[0],[2]]
	room.game._prepare(1,duel,false,0,-1,[],0,0)
	orders.reset(s,room.seats)
	check(orders.act(room,1,1) and orders.act(room,1,4),"betrayal pocket")
	check(B.bet_of(s,1).private and not B.bet_of(s,1).loan and wallet.debt==0,"private fund is never credit")
	B.settle(s,0,[],0)
	room.game._civic(16)
	wallet.cash=C.PROP_COST
	orders.reset(s,room.seats)
	check(orders.select(s,1,1) and orders.act(room,1,4),"forecast card selection")
	check(not orders.act(room,0,4) and wallet.cash==0 and orders.act(room,0,5),"cannot spend same chips twice")
	room.stop()

func accounting() -> void:
	var rng=RandomNumberGenerator.new()
	rng.seed=429300
	for cycle in 256:
		var s=B.book(8,cycle%2==0)
		var sides=[[0],[2]]
		for a in s.accounts:
			a.cash=rng.randi_range(0,360) if cycle%3 else rng.randi_range(0,45)
		var before=0
		for a in s.accounts: before+=a.cash
		for player in s.seats: before+=player.slush
		s.contest={"sides":sides,"hosts":[2,2,7],"cut":rng.randi_range(0,40)}
		B.open_market(s)
		for i in s.seats.size():
			var pick=int(i==2) if i in [0,2] else rng.randi_range(0,1)
			var cap=B.ceiling(s,sides,i,pick)
			if cap>=C.MIN_STAKE:
				var value=rng.randi_range(C.MIN_STAKE,cap)
				check(B.stake(s,sides,i,pick,value,B.borrowing(s,sides,i,pick)),"allowed stake")
			else:
				check(B.stake(s,sides,i,-1,0),"pass")
		var win=rng.randi_range(0,1)
		var quotes={}
		for t in s.bets:
			if t.amount>0 and t.pick==win: quotes[t.seat]=B.quote(s,t.seat,win,t.amount)
		var floor_fee=C.HOST_GUARANTEE if cycle%3==1 else 0
		var res=B.settle(s,win,s.contest.hosts,s.contest.cut,floor_fee)
		var after=0
		for a in s.accounts:
			check(a.cash>=0 and a.debt>=0,"nonnegative balances")
			after+=a.cash-a.debt+a.interest
		for player in s.seats: after+=player.slush
		check(after==before+maxi(0,floor_fee-res.fee),"conservation including credit and fee top-ups")
		for i in quotes:
			check(quotes[i].profit==res.net[i] and quotes[i].voided==res.voided,"settled quote")

func tied_tables() -> void:
	for pair in [true,false]:
		var room=Room.new()
		room.open(8,1,pair,4,-1)
		room.launch(73631)
		var m=room.game
		var s=room.state
		check(B.sole_leader(s)<0,"no leader at kickoff")
		s.turn=2
		m._contract(0,-1,65,true)
		check(not s.contract.bounty,"no free bounty at kickoff")
		var sampled={}
		for run in 160:
			var pick=m._targets()
			check(not B.same(s,pick[0],pick[1]),"two distinct wallets for a tie")
			sampled[pick[0]]=true
		check(sampled.size()==s.accounts.size(),"event can pick any of the tied wallets")
		B.credit(s,0,1)
		m._contract(1 if pair else 0,-1,65,true)
		check(s.contract.bounty,"bounty includes both members of leading team")
		B.credit(s,2,1)
		var rows=B.standing(s)
		check(rows[0].rank==1 and rows[1].rank==1 and rows[2].rank==3,"competition rank")
		s.round=s.rounds
		s.contest={"finale":true}
		m._after_game()
		check(s.phase=="finish" and s.champions==([0,1,2,3] if pair else [0,2]),"all tied winners celebrated")
		room.stop()
