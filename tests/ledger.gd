extends SceneTree
## Run a second set of books using just the compact statements. Purchases,
## fees, personal stakes and transferred deeds must reconcile to real books
## after every settlement. Use short arenas here. Full 60 Hz matches and
## reconnects are covered separately by fulltable.gd and snapshots.gd.
const Model=preload("res://core/match.gd")
const Room=preload("res://network/room.gd")
const C=Model.C
const B=Model.B
const L=Model.Ledger
const F=L.Field
const K=L.Kind
const Checkpoint=preload("res://core/checkpoint.gd")
const Bills=B.Bills
var checks=0
var failures=0
var most=0
var bytes=0
var kinds={}
var events={}
var sessions=0
var archived=0

func check(ok: bool,why: String) -> void:
	checks+=1
	if not ok:
		if failures<15:printerr("FAIL ",why)
		failures+=1

func apply_line(s: Dictionary,books: PackedInt32Array,line: PackedInt32Array) -> void:
	kinds[line[F.KIND]]=true
	if line[F.KIND]==K.EVENT:events[line[F.TAG]]=true
	for j in s.accounts.size():
		var amount=L.change(line,j)
		var total=books[j*3]+books[j*3+1]-books[j*3+2]+amount.net
		books[j*3]+=amount.cash
		books[j*3+1]+=amount.assets
		books[j*3+2]+=amount.debt
		check(total==books[j*3]+books[j*3+1]-books[j*3+2],"total change")
		check(not amount.net or L.involves(s,line,j),"affected wallet is searchable")
		if line[F.KIND] in [K.BUY,K.BUILD]:check(amount.cash==-amount.assets and amount.net==0,"purchase at cost")
		if line[F.KIND] in [K.FINALE,K.DUEL]:
			var rows=s.receipts[0].rows
			var idx=B.holder(s,j)
			var net=rows[idx][B.Entry.NET]
			if s.duo:net+=rows[idx+1][B.Entry.NET]
			check(amount.net==net,"settled receipts include the original stake")

func run_game(count: int,duo: bool,key: int) -> void:
	var model=Model.new()
	model.start(count,duo,C.MAX_ROUNDS,key)
	var s=model.s
	var books=L.capture(s)
	var originals=[]
	var cursor=0
	var turns=0
	while s.phase!="finish" and turns<1800:
		turns+=1
		if s.phase=="live":
			for tick in range(15+key%41):model.tick(C.TICK,[],{})
			if s.phase=="live":model._resolve()
		else:model.tick(s.timer,[],{})
		while cursor<s.ledger.size():
			apply_line(s,books,s.ledger[cursor])
			cursor+=1
		if not s.has("opening"):
			check(books==L.capture(s),"balances "+str([key,turns,s.phase]))
		if s.phase=="result":
			originals.push_front(s.receipts[0].duplicate(true))
			check(Bills.count(s)==originals.size(),"one bill per settled contest")
		if s.phase in ["result","finish"]:
			check(L.valid(s) and Checkpoint._receipts(s),"valid entire statement")
			bytes=maxi(bytes,var_to_bytes(["match",17,turns,s]).size())
		if s.phase=="result" and s.contest.finale:
			for j in s.accounts.size():
				var worth=books[j*3]+books[j*3+1]-books[j*3+2]
				check(worth==s.accounts[j].history[s.round][0],"reconcile at closing bell")
	check(s.phase=="finish" and s.round==C.MAX_ROUNDS,"complete game")
	check(s.ledger==bytes_to_var(var_to_bytes(s.ledger)) and s.ledger.size()<=L.LIMIT,"journal persists")
	for j in originals.size():
		var bill=Bills.get_bill(s,j)
		check(bill==originals[j],"unchanged historical slip")
		check(Bills.find(s,bill.round,bill.finale)==j,"ledger to receipt link")
		if j>=Bills.RECENT:archived+=1
	if not s.archive.is_empty():
		var a=s.archive.front()
		for cut in [0,1,11,a.size()-1]:
			s.archive[0]=a.slice(0,cut)
			check(not Checkpoint._receipts(s),"no partial claims")
		for k in [Bills.Head.GAME,Bills.Head.SIDES,Bills.Head.WINNERS,Bills.Head.CLAIMS,Bills.Head.size()]:
			var broken=a.duplicate()
			broken[k]=2147483647
			s.archive[0]=broken
			check(not Checkpoint._receipts(s),"reject out of range archived fields")
		s.archive[0]=a
		check(Checkpoint._receipts(s),"restore intact archive")
	most=maxi(most,s.ledger.size())
	sessions+=1

func forecasts() -> void:
	var m=Model.new()
	m.start(4,true,4,104)
	var s=m.s
	s.accounts[0].debt=C.PROP_COST
	m._civic(16)
	var before=B.worth(s,0)
	for i in 4:
		check(m.decide(i,s.epoch,"prop",i%2),"opposing predictions")
		check(B.worth(s,0)==before,"outstanding side bets stay in net worth")
	m._market_result()
	var line=L.latest(s)
	check(line[F.KIND]==K.FORECAST and line[F.TAG]==s.market.dice.reduce(func(a,b):return a+b),"posted dice total")
	var diff=L.change(line,0)
	check(diff.net==0 and diff.cash==diff.debt and diff.debt==-C.PROP_COST,"money automatically paid toward debt")
	check(B.worth(s,0)==before,"forecast settles once")
	m._civic(16)
	s.erase("opening")
	m._market_result()
	check(L.latest(s).is_empty(),"legacy market with no opening skipped")
	m._civic(8)
	check(L.latest(s)[F.KIND]==K.TAX and L.valid(s),"continue after a legacy market")

func special() -> void:
	for event in C.EVENTS.size():
		for option in 2:
			var m=Model.new()
			m.start(6,true,4,783+event)
			var s=m.s
			s.accounts[0].cash+=400
			s.accounts[1].cash-=400
			if option==1:
				s.lots[1].owner=3
				s.lots[31].owner=1
				if B.portfolio(s,s.turn).is_empty():s.lots[17].owner=s.turn
			var books=L.capture(s)
			m.deck=[event]
			m._event()
			var line=L.latest(s)
			check(line[F.KIND]==K.EVENT and line[F.TAG]==event,"correct card")
			apply_line(s,books,line)
			check(books==L.capture(s) and L.valid(s),"all event outcomes")
			if event==5 and option:
				check(line[F.LOT]==31 and line[F.SECOND]==1 and s.lots[31].owner==3,"both deed directions")
			if event==7 and option:
				check(line[F.LOT]>=0,"identify the upgraded property")

func damaged_book() -> void:
	var m=Model.new()
	m.start(8,false,12,1351426)
	var s=m.s
	m._civic(8)
	var line=s.ledger[0]
	check(L.valid(s) and L.latest(s)==line,"tax posted")
	for index in line.size():
		if index in [F.TAG,F.size()+1,F.size()+2,F.size()+3]:continue
		var broken=line.duplicate()
		broken[index]=2147483647
		s.ledger[0]=broken
		check(not L.valid(s),"invalid field "+str(index))
	s.ledger[0]=line+line.slice(F.size())
	check(not L.valid(s),"no repeated wallets")
	s.ledger[0]=line
	for bad in [null,[],PackedInt32Array([2]),PackedInt32Array([-1,-1,-1])]:
		s.opening=bad
		check(not L.valid(s),"damaged opening snapshot")
	s.erase("opening")
	s.erase("ledger")
	check(L.valid(s) and L.latest(s).is_empty(),"older checkpoint")

func _initialize() -> void:
	for count in [2,3,4,5,6,7,8]:
		for duo in [false,true]:
			if C.allowed(count,duo):
				for k in 2:run_game(count,duo,18774+count*812+k*1040)
	forecasts()
	special()
	damaged_book()
	check(bytes<Room.MAX_DOWN,"full statements fit on the wire")
	check(kinds.size()==K.size() and events.size()==C.EVENTS.size(),"all transaction types")
	if failures==0:print("PASS ledger / ",checks," checks / ",sessions," full schedules / ",archived," archived receipts / ",most," postings max / ",bytes," B largest result")
	quit(int(failures>0))
