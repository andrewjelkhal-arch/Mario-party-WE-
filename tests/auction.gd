extends SceneTree
## Price secrecy, clock defaults, priority and shared wallets.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const M=preload("res://core/match.gd")
const A=preload("res://core/auction.gd")
const Room=preload("res://network/room.gd")
const Orders=preload("res://ui/orders.gd")
var passed=0
var failed=0

func verify(ok: bool,what: String) -> void:
	if ok:passed+=1
	else:
		if failed<6:printerr("FAIL ",what)
		failed+=1

func presets() -> void:
	var room=Room.new()
	room.open(6,3,false,4,-1)
	room.launch(721)
	var ui=Orders.new()
	var s=room.state
	s.number=s.round_order.find(0)
	room.game._turn()
	s.seats[0].pos=3
	room.game._land()
	room.choose(0,s.epoch,"list")
	for j in C.SPACES:
		if j%4==0:continue
		s.sale.lot=j
		s.sale.reserve=A.reserve(j)
		B.account(s,1).cash=C.START_CASH
		var high=A.limit(s,1,j)
		for cash in range(s.sale.reserve,high+C.SALE_STEP):
			B.account(s,1).cash=cash
			ui.reset(s,room.seats)
			var offers=ui.levels(s,1)
			var low=A.reserve(j)
			var cap=A.limit(s,1,j)
			var legal_value=C.space(j).cost/C.SALE_STEP*C.SALE_STEP
			verify(offers.front()==low and offers.back()==cap and offers.size()<=3,"includes actual range")
			if low<legal_value and legal_value<cap:verify(offers[1]==legal_value,"safe appraisal")
			for k in offers.size():
				verify(offers[k]%C.SALE_STEP==0 and offers[k]<=cash,"exact affordable steps")
				verify(k==0 or offers[k]>offers[k-1],"no duplicate price buttons")
				verify(ui.click(room,1,ui.FIRST_BID_PRESET+k)==(k!=0) and ui.amounts[1]==offers[k],"editing only")
			verify(not ui.act(room,1,ui.FIRST_BID_PRESET+offers.size()),"out of range edit")
			verify(not ui.act(room,1,1) and not ui.act(room,1,2),"at the cap")
			for k in range(offers.size()-2,-1,-1):
				verify(ui.act(room,1,3) and ui.amounts[1]==offers[k],"previous level")
			for k in range(1,offers.size()):
				verify(ui.act(room,1,2) and ui.amounts[1]==offers[k],"next level")
			verify(s.sale.ready.is_empty() and room.game.sealed.is_empty() and B.account(s,1).cash==cash,"nothing submitted")
	room.stop()

func _initialize() -> void:
	presets()
	var m=M.new()
	for duo in [false,true]:
		m.start(4 if duo else 2,duo,C.QUICK,123)
		verify(not A.can_list(m.s,1),"two wallets use buy/pass")
		for n in 80:
			m.start(8,duo,C.ROUNDS,n+1)
			var s=m.s
			var lot=4*(n%8)+1+n%3
			s.turn=7
			s.seats[7].pos=lot
			var price=A.reserve(lot)+2*C.SALE_STEP
			var poor=1 if n%2 else 3
			var humans=[0,1,3,4,6,7]
			m.seated=humans
			B.account(s,poor).cash=price
			m._land()
			verify(m.decide(7,s.epoch,"list") and s.phase=="sale","open sale")
			verify(s.sale.bidders.size()==s.accounts.size()-1,"one offer per wallet")
			if duo:
				verify(3 in s.sale.bidders and 2 not in s.sale.bidders and 4 in s.sale.bidders,"human has priority over bot partner")
				verify(not m.decide(2,s.epoch,"bid",0,price),"inactive partner cannot bid")
			var favorite=s.sale.bidders[0]
			verify(B.same(s,favorite,poor),"lower worth wins a tie")
			verify(not m.decide(7,s.epoch,"bid",0,price),"cannot bid on own listing")
			for p in [-1,1,price-1,price+C.SALE_STEP,2000000000]:
				verify(not m.decide(favorite,s.epoch,"bid",0,p),"invalid price rejected")
			verify(not m.decide(favorite,s.epoch-1,"bid",0,price),"stale epoch")
			var buyers=s.sale.bidders.duplicate()
			if n%3:buyers.reverse()
			var worth={}
			for i in buyers:
				worth[i]=B.worth(s,i)
				verify(m.decide(i,s.epoch,"bid",0,price),"submit exact price")
				verify(not m.decide(i,s.epoch,"bid",0,0),"no second attempt")
				verify(B.worth(s,i)==worth[i] and s.sale.bids=={},"no charge or public price before sale")
			var epoch=s.epoch
			var speaker=B.worth(s,7)
			m.tick(C.MIN_MARKET_WINDOW,humans,{})
			verify(s.phase=="hammer" and s.lots[lot].owner==favorite,"arrival order does not determine a tied sale")
			verify(m.sealed.is_empty() and s.sale.bids.size()==buyers.size(),"all revealed together")
			verify(B.worth(s,7)-speaker==price*C.SALE_LISTING/100,"exact commission")
			verify(B.account(s,favorite).cash==0 and B.worth(s,favorite)==C.space(lot).cost,"net equity after sale")
			for i in buyers:
				if i!=favorite:verify(B.worth(s,i)==worth[i],"losing wallets untouched")
			verify(not m.decide(favorite,epoch,"bid",0,price) and not A.settle(s,m.sealed),"no replayed sale")
			verify(not A.can_list(s,2),"cooldown")
	m.start(8,false,C.ROUNDS,7123,[],-1,false,C.NORMAL,false,[0])
	m.s.seats[0].pos=2
	B.account(m.s,0).cash=9
	m._land()
	verify(m.s.phase=="sale","player short on funds can sell")
	m.tick(C.DECISION_SECONDS,range(8),{})
	verify(m.s.phase=="hammer" and m.s.sale.winner<0 and m.s.lots[2].owner==-1,"idle people pass")
	verify(B.account(m.s,0).cash==9,"unsold listing pays nothing")
	var room=Room.new()
	room.open(6,3,false,4,-1)
	room.launch(721)
	room.state.number=room.state.round_order.find(0)
	room.game._turn()
	room.state.seats[0].pos=3
	room.game._land()
	room.choose(0,room.state.epoch,"list")
	var ui=Orders.new()
	var s=room.state
	ui.reset(s,room.seats)
	verify(not ui.act(room,0,4) and ui.act(room,1,1),"bidder adjusts, seller watches")
	verify(ui.act(room,1,4) and ui.act(room,2,5),"submit or pass")
	verify(room.game.sealed[1]==s.sale.reserve+C.SALE_STEP and room.game.sealed[2]==0,"stored amounts")
	verify(room.snapshot_count()==2 and not ui.act(room,1,4),"ack count and locked order")
	room.stop()
	if failed==0:print("PASS auctions / ",passed," checks")
	quit(1 if failed else 0)
