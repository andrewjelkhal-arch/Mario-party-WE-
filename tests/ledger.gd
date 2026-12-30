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
const Bulletin=preload("res://ui/bulletin.gd")
const Inspection=preload("res://ui/inspection.gd")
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
	if line[F.KIND] not in [K.AUCTION,K.FORECAST,K.ROLL_OFF,K.DUEL,K.FINALE]:
		var view=Inspection.new()
		view._routes(s,line,0.0)
		for j in s.accounts.size():
			var receipts=0
			for arc in view.flights:
				if arc.src==j:receipts-=arc.value
				if arc.dst==j:receipts+=arc.value
			var impact=L.change(line,j)
			check(receipts==impact.cash-impact.debt,"coin paths reconcile to paid amounts")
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
	# Existing format-2 saves kept eight plain receipts with no breakdown.
	var legacy=s.duplicate(true)
	legacy.erase("archive")
	legacy.erase("ledger")
	legacy.receipts=originals.slice(0,Bills.LEGACY_RECENT)
	for slip in legacy.receipts:slip.erase("claims")
	check(Checkpoint._receipts(legacy),"open an older statement")
	Bills.append(legacy,originals[0])
	check(Bills.count(legacy)==Bills.LEGACY_RECENT+1 and Checkpoint._receipts(legacy),"preserve older totals after compaction")
	most=maxi(most,s.ledger.size())
	sessions+=1

func forecasts() -> void:
	var m=Model.new()
	m.start(4,true,4,104)
	var s=m.s
	m._civic(16)
	check(s.market.has("rival"),"first visit compares two pairs")
	m._market_result()
	s.accounts[0].debt=C.PROP_COST
	m._civic(16)
	check(not s.market.has("rival"),"second visit uses the classic forecast")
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
	check(Bulletin.local_market(s,[0,1])=={"label":"Team net","value":0},"opposing predictions cancel")
	m._civic(16)
	for i in 4:m.decide(i,s.epoch,"prop",0 if i<2 else -1)
	m._market_result()
	var change=0 if m.DiceMarket.outcome(s.market.dice)==m.DiceMarket.TIE else (C.PROP_PAY if not s.market.high else 0)-C.PROP_COST
	for locals in [[0],[1],[0,1],[0,1,2,3]]:
		check(Bulletin.local_market(s,locals).value==change*2,"include both partners exactly once")
	check(Bulletin.local_market(s,[2,3]).is_empty(),"no local tickets")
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

func crossed_payday() -> void:
	var model=Model.new()
	model.start(6,true,4,127788)
	var s=model.s
	s.turn=1
	s.from=31
	s.die=5
	s.passed=true
	s.accounts[0].debt=C.LOAN
	model.deck=[1]
	var lens=Inspection.new()
	lens.phase(s,0.0,true)
	model._arrive()
	lens.phase(s,2.1,true)
	check(lens.flights.size()==2 and lens.transfers.size()==1,"two payments, one label")
	var d=lens.transfers[0]
	check(d.j==0 and d.money==C.PAYDAY-C.EVENT_EXPENSE-C.LOAN and d.debt==-C.LOAN,"cash and loan both accounted for")
	check(lens.flights[0].src==0 and lens.flights[0].value==C.EVENT_EXPENSE,"the city receives expenses")
	check(lens.flights[1].dst==0 and lens.flights[1].site==0 and lens.flights[1].value==C.PAYDAY,"Payday reaches the same wallet")
	lens.phase(s,2.8,false)
	check(lens.last.is_empty() and lens.owed.is_empty() and lens.flights.is_empty() and lens.transfers.is_empty(),"clear during a different activity")
	lens.phase(s,3.1,true)
	check(lens.flights.is_empty(),"do not replay past transactions on reconnect")

func damaged_book() -> void:
	var m=Model.new()
	m.start(8,false,12,1351426)
	var s=m.s
	m._civic(8)
	var line=s.ledger[0]
	check(L.valid(s) and L.latest(s)==line,"tax posted")
	for index in line.size():
		if index==F.TAG or index>=F.size():continue
		var broken=line.duplicate()
		broken[index]=2147483647
		s.ledger[0]=broken
		check(not L.valid(s),"invalid field "+str(index))
	s.ledger[0]=line+line.slice(F.size())
	check(not L.valid(s),"one amount per marked field")
	var wrong_wallet=line.duplicate()
	wrong_wallet[F.WALLETS]=1<<(1 if line[F.WALLETS]==1 else 0)
	s.ledger[0]=wrong_wallet
	check(not L.valid(s),"changed amounts require the right wallet")
	s.ledger[0]=line
	for bad in [null,[],PackedInt32Array([2]),PackedInt32Array([-1,-1,-1])]:
		s.opening=bad
		check(not L.valid(s),"damaged opening snapshot")
	s.erase("opening")
	s.erase("ledger")
	check(L.valid(s) and L.latest(s).is_empty(),"older checkpoint")

func pressure() -> void:
	var peak=0
	for game in 3:
		var m=Model.new()
		m.start(8,false,15,8787)
		var s=m.s
		for r in range(1,16):
			s.round=r
			s.number=0
			m._round()
			s.built=-1
			for j in 8:
				s.seats[j].pos=18
				s.accounts[j].cash=2100
			for i in C.SPACES:
				if i%4!=0:
					s.lots[i].owner=i/4
					s.lots[i].level=C.MAX_LEVEL
			for duel in [true,false]:
				if duel:
					m._contract(7,29,160,false)
					s.contract.guest=1
					s.contract.game=game
					m._duel(false)
				else:
					s.number=8
					for k in 7:
						s.overflow.append({"owner":7,"guest":k,"lot":29,"amount":160,"featured":false,"cut":30,"bounty":true,"sponsored":false})
					m._finale(game)
				for i in 8:
					var side=B.side_of(s.contest.sides,i)
					if side<0:side=0
					var limit=B.ceiling(s,s.contest.sides,i,side)
					m.decide(i,s.epoch,"bet",side,mini(100,limit))
				m._brief()
				m._stage("live",s.arena.duration)
				for k in 160:m.tick(C.TICK,[],{})
				if s.phase=="live":m._resolve()
		# Synthetic load, not a playable schedule. Use 30 results and 120
		# claims, 66 eight-wallet entries, 84 two-wallet entries and 40
		# single-wallet entries. Stress the prop and purchase mix together.
		if game==2:
			s.arena.shots.clear()
			for j in Room.Wire.SHOT_CAP:
				s.arena.shots.append({"p":Vector2(0,j),"v":Vector2.RIGHT,"side":j%s.contest.sides.size(),"life":0.279})
		s.ledger.clear()
		for k in 190:
			var prior=L.capture(s)
			for i in (8 if k<66 else 2 if k<150 else 1):
				prior[i*3]-=37
				if k>=150:prior[i*3+1]+=37
			L.post(s,prior,L.Kind.EVENT,0,-1,-1,-1,6)
		for k in 6:s.log.push_front("Market closed late. Here is a long headline about a transaction, a property, a duel and a special course.")
		s.log.resize(6)
		s.epoch+=1
		check(Bills.count(s)==Bills.MAX_ENTRIES and L.valid(s) and Checkpoint._receipts(s),"longest test schedule")
		var message=["match",16,114541,s]
		var room=Room.new()
		room.mode="host"
		var packet=room._encode(message)
		var raw=var_to_bytes(message)
		peak=maxi(peak,raw.size())
		check(packet.size()<Room.MAX_DOWN and raw.size()<Room.MAX_DOWN,"expanded and compressed snapshots fit")
		check(packet.slice(4).decompress(packet.decode_u32(0),FileAccess.COMPRESSION_ZSTD)==raw,"same raw record")
		room.mode="off"
	print("Synthetic peak with full history and arena payload ",peak," / ",Room.MAX_DOWN," B")

func _initialize() -> void:
	pressure()
	for count in [2,3,4,5,6,7,8]:
		for duo in [false,true]:
			if C.allowed(count,duo):
				for k in 2:run_game(count,duo,18774+count*812+k*1040)
	forecasts()
	crossed_payday()
	special()
	damaged_book()
	check(bytes<Room.MAX_DOWN,"full statements fit on the wire")
	check(kinds.size()==K.size() and events.size()==C.EVENTS.size(),"all transaction types")
	if failures==0:print("PASS ledger / ",checks," checks / ",sessions," full schedules / ",archived," archived receipts / ",most," postings max / ",bytes," B largest result")
	quit(int(failures>0))
