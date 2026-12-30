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
	temp_tickets()
	tickets()
	profit_award()
	house_display()
	remote_tickets()
	accounting()
	tied_tables()
	dead_heats()
	receipts()
	report_wait()
	participation()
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
		check(not orders.click(room,0,4) and wallet.cash==150,"repeat cannot confirm smaller partner budget")
		check(orders.click(room,0,4,true) and wallet.cash==135,"confirmed new amount")
		check(B.settle(s,0,[],0).voided and wallet.cash==180,"both refunded")
	wallet.cash=0
	room.game._prepare(0,sides,true,-1,-1,[],0,0)
	orders.reset(s,room.seats)
	check(not room.choose(0,s.epoch,"bet",0,10),"authority checks loan permission")
	check(orders.act(room,0,4) and wallet.debt==0,"first press borrows nothing")
	check(orders.act(room,0,3) and not orders.approved.has(0),"edited terms revoke confirmation")
	check(not orders.click(room,0,4,true) and wallet.debt==0,"obsolete credit button ignored")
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
	check(not orders.click(room,1,4,true),"old approval cannot submit a forecast")
	check(orders.select(s,1,1) and orders.act(room,1,4),"forecast card selection")
	check(not orders.act(room,0,4) and wallet.cash==0 and orders.act(room,0,5),"cannot spend same chips twice")
	room.stop()

func temp_tickets() -> void:
	var check_state=preload("res://core/checkpoint.gd")
	var saves=preload("res://core/saves.gd")
	var judge=preload("res://../tests/judged.gd")
	for n in [2,3,4,8]:
		for pair in [false,true]:
			if not C.allowed(n,pair):continue
			for rig in [false,true]:
				for game in 3:
					for winner in 2:
						var room=Room.new()
						var owner=2 if pair else 1
						room.open(n,1,pair,C.QUICK,-1)
						room.assign_couch([owner])
						room.launch(7134+game)
						var m=room.game
						var s=room.state
						s.number=s.round_order.find(0)
						m._turn()
						B.buy(s,owner,3)
						s.seats[0].pos=3
						m._land()
						check(m.decide(0,s.epoch,"challenge"),"challenge ordinary deed")
						check(s.phase=="owner" and s.actor==owner,"landlord gets the choice")
						s.contract.game=game
						check(room.choose(owner,s.epoch,"rig" if rig else "cut"),"choose role")
						var before=B.worth(s,owner)
						var order=Orders.new()
						order.reset(s,[owner,0])
						var able=not rig and n>=3
						check(order.picks[owner]==1 and order.can_change(s,owner)==able,"start on temp, only idle landlord with outside bettors can switch")
						check(not order.can_change(s,0) and not m.decide(0,s.epoch,"bet",1,30),"tenant cannot back opponent")
						check(order.select(s,owner,0)==able,"select the tenant")
						if not able:
							check(not room.choose(owner,s.epoch,"bet",0,30),"active or two-seat owner cannot switch")
						check(order.act(room,owner,4),"submit ticket")
						var pick=0 if able else 1
						var ticket=B.bet_of(s,owner)
						check(ticket.pick==pick and not ticket.private and not ticket.loan,"house uses normal balance")
						check(B.worth(s,owner)==before and check_state.snapshot(s),"funded ticket can reconnect")
						var priv={}
						for field in saves.PRIVATE_FIELDS:priv[field]=m.get(field)
						check(check_state.board(s,priv),"funded ticket can save")
						var altered=s.duplicate(true)
						altered.bets[0].pick=0
						altered.contest.proxy=-1
						altered.contest.rig=owner
						check(not check_state.snapshot(altered),"competing landlord cannot hold a tenant ticket")
						var mismatch=s.duplicate(true)
						mismatch.contest.hosts=[0]
						check(not check_state.snapshot(mismatch),"tenant cannot receive the house share")
						var opposite=0 if not able else (1 if pair else 2)
						check(m.decide(opposite,s.epoch,"bet",1-pick,30),"match both sides")
						for i in n:
							if B.bet_of(s,i).is_empty():m.decide(i,s.epoch,"bet",-1,0)
						var quote=B.quote(s,owner,pick,30)
						check(not quote.is_empty() and not quote.voided,"wager has live value")
						m._brief()
						check(check_state.snapshot(s),"ticket in countdown")
						judge.finish(s,[2,1] if winner==0 else [1,2])
						m._resolve()
						var bill=s.receipts.front()
						var row=bill.rows[owner]
						check(check_state.snapshot(s),"settled ticket survives return")
						check(row[B.Entry.PICK]==pick and row[B.Entry.BET]==(quote.profit if winner==pick else -30),"quote matches award")
						check(row[B.Entry.HOUSE]==(0 if rig else C.HOST_GUARANTEE),"house cut credited once")
						check(row[B.Entry.NET]==B.worth(s,owner)-before,"net counts stake, rent and house once")
						check(s.seats[owner].wins==int(rig and winner==1),"no proxy wins attributed to player")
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

func dead_heats() -> void:
	var m=preload("res://core/match.gd").new()
	for game in 3:
		for duo in [false,true]:
			m.start(8,duo,4,9867)
			var s=m.s
			var sides=[[0,1],[2,3],[4,5],[6,7]] if duo else [[0],[1],[2],[3],[4],[5],[6],[7]]
			var a=sides[0][0]
			var b=sides[1][0]
			var d=sides[2][0]
			var start=B.account(s,a).cash
			s.overflow=[{"guest":b,"owner":a,"amount":77,"bounty":true}]
			m._prepare(game,sides,true,-1,-1,[d],15,1)
			check(B.stake(s,sides,a,0,20) and B.stake(s,sides,b,1,30),"opposing positions")
			m._brief()
			var arena=s.arena
			for i in [a,b]:
				if game==0:arena.actors[i].score=100
				if game==1:
					arena.actors[i].z=40.0
					arena.actors[i].score=39
					arena.actors[i].hits=i
				if game==2:arena.cars[arena.actors[i].side].dist=3.875
			m._resolve()
			var r=s.settlement
			var prize=(C.FIRST_PRIZE+C.SECOND_PRIZE)/2
			check(r.tie and r.stats.rank[2]==3,"tie shares place, third remains third")
			check(r.prizes=={a:prize,b:prize},"equal prizes and no repeated Duo payments")
			check(r.pool.voided and r.pool.fee==0 and B.account(s,d).cash==start,"no cut on a dead heat")
			check(r.deals[0].tie and r.deals[0].amount==77 and r.deals[0].bounty==0,"dead heat pays normal rent")
			check(B.account(s,a).cash==start+prize+77 and B.account(s,b).cash==start+prize-77,"cash conserved on returned bets")
		m.start(4,false,4,782)
		var s=m.s
		s.contract={"guest":1,"owner":0,"amount":80,"game":game,"lot":2,"cut":10,"bounty":true}
		m._duel(false)
		var sides=s.contest.sides
		B.account(s,2).cash=0
		check(B.stake(s,sides,2,0,20,true) and B.stake(s,sides,3,1,30),"credit staked")
		m._brief()
		m._resolve()
		check(s.settlement.tie and B.account(s,2).cash==0 and B.account(s,2).debt==0,"dead heat voids borrowed funds")
		check(B.account(s,0).cash==C.START_CASH+80+C.HOST_GUARANTEE,"temp guarantee still paid")
		check(s.seats[0].wins==0 and s.seats[0].kos==0,"proxy cannot earn personal awards")

func receipts() -> void:
	var m=preload("res://core/match.gd").new()
	for duo in [false,true]:
		m.start(8,duo,4,6141)
		var s=m.s
		for n in 40:
			var duel=n%2==0
			s.turn=0
			var sides=[[0],[2]] if duel else m._groups(0)
			var before=[]
			for group in s.accounts.size():
				var acc=s.accounts[group]
				acc.cash=0 if group==2 and n%3 else 1300
				acc.debt=0
				before.append(B.worth(s,B.holder(s,group)))
			s.contract={"guest":0,"owner":2,"amount":65,"game":0,"lot":9,"cut":10,"bounty":true}
			s.overflow=[] if duel else [s.contract.duplicate(),{"guest":7,"owner":2,"amount":167,"lot":3,"bounty":true}]
			if duel:m._duel(n%4==0)
			else:m._prepare(0,sides,true,-1,-1,[0,2,2],20,0)
			for i in 8:
				s.seats[i].slush=C.BETRAYAL_BUDGET
				var pick=B.side_of(sides,i)
				if pick<0:pick=1 if i==1 else 0
				var limit=B.ceiling(s,sides,i,pick)
				var paid=mini(70,limit)
				if paid>=C.MIN_STAKE:
					check(B.stake(s,sides,i,pick,paid,B.borrowing(s,sides,i,pick)),"receipt stake")
			m._brief()
			if n%5:
				s.arena.actors[2 if n%3 else 0].score=27
			m._resolve()
			check(s.receipts.size()==mini(n+1,B.RECEIPT_LIMIT),"bounded receipt history")
			var rows=s.receipts[0].rows
			var wallets=B.impacts(s,s.receipts[0],[7,2,3,0])
			check(wallets.keys()==([3,1,0] if duo else [7,2,3,0]),"one local result per wallet in device order")
			for group in s.accounts.size():
				var member=B.holder(s,group)
				var got=rows[member][B.Entry.NET]
				if duo: got+=rows[member+1][B.Entry.NET]
				check(got==B.worth(s,member)-before[group],"receipt equals wealth change for wallet %d"%group)
				if group in wallets:
					check(wallets[group]==got,"personal outcome includes every contribution and interest once")
			check(B.pending(s).is_empty(),"no stale claims after settlement")

func report_wait() -> void:
	var room=Room.new()
	room.open(4,3,false,12,-1)
	room.launch(981)
	var s=room.state
	room.game._prepare(0,[[0],[1]],false,1,-1,[],0,0)
	room.game._brief()
	room.game._stage("live",C.DUEL_SECONDS[0])
	var report=preload("res://core/report.gd").new()
	report.clock_override=0.0
	report.observe(room,true)
	check(report.gap[2]==0 and report.gap[0]<0,"spectator is waiting")
	s.desk={"phase":"open","window":0,"picks":{}}
	report.clock_override=3.0
	report.observe(room,true)
	check(report.gap[2]<0 and report.best==3.0,"free call closes a gap in the same phase")
	s.desk.picks[2]=1
	report.clock_override=4.0
	report.observe(room,true)
	check(report.gap[2]==4,"locking the free call starts the wait for the next opening")
	s.desk.phase="watch"
	report.clock_override=8.0
	report.observe(room,true)
	room.game._stage("finish",0.0)
	report.clock_override=30.0
	report.observe(room,true)
	check(report.book.longest_gap_s==26 and report.book.round_times==[30.0],"count each opportunity without duplicating time")
	room.stop()

class Mailbox extends Room:
	var queue=[]
	func _transmit(_id: int,data: PackedByteArray,_realtime: bool) -> void:
		if mode=="host":
			data=data.slice(4).decompress(data.decode_u32(0),FileAccess.COMPRESSION_ZSTD)
		queue.append(bytes_to_var(data))

func remote_tickets() -> void:
	var host=Mailbox.new()
	var guest=Mailbox.new()
	var orders=Orders.new()
	host.open(4,2,true,C.QUICK,-1)
	host.launch(284)
	host.mode="host"
	host.owners[16]=2
	for i in [2,3]:
		host.lobby.players[i].online=true
		host.lobby.players[i].slot=i-2
		host.lobby.players[i].group=2
	guest.mode="client"
	guest.seat_count=2
	guest._client_packet(["welcome",2,[2,3],"test"])
	guest._client_packet(["lobby",host.lobby.duplicate(true),1])
	var wallet=B.account(host.state,2)
	wallet.cash=180
	host.game._prepare(0,[[0,1],[2,3]],true,-1,-1,[],0,0)
	host._full_state()
	guest._client_packet(host.queue.pop_front())
	var epoch=guest.state.epoch
	orders.reset(guest.state,guest.seats)
	check(orders.act(guest,2,4) and orders.act(guest,3,4),"both submit from the unchanged device view")
	check(orders.locked(2) and orders.locked(3),"lock is per seat")
	check(not guest.choose(2,epoch,"bet",0,0) and not orders.act(guest,2,5) and guest.queue.size()==2,"duplicate clicks blocked")
	for j in 2:host._host_packet(16,guest.queue.pop_front())
	check(wallet.cash==150 and host.state.bets.size()==1,"only one order fits")
	check(host.queue.size()==3,"public state and two private decisions")
	guest._client_packet(host.queue.pop_front())
	for i in [2,3]:orders.refresh(guest.state,i)
	check(orders.chosen(guest.state,2) and orders.amounts[3]==30 and orders.locked(3),"retain submitted amount during delay")
	guest._client_packet(host.queue.pop_front())
	check(not guest.waiting(2) and guest.waiting(3),"first reply cannot clear second order")
	guest._client_packet(["decision",guest.game_number,3,epoch-1,Room.REFUSED])
	check(orders.locked(3) and guest.table.notice=="","ignore an older rejection")
	guest._client_packet(host.queue.pop_front())
	check(not orders.locked(3) and guest.table.notice.contains("P4"),"clear just the refused ticket with feedback")
	orders.refresh(guest.state,3)
	check(orders.amounts[3]==15 and orders.review.has(3),"revised terms")
	check(orders.act(guest,3,4) and guest.queue.is_empty(),"review cannot send a resized wager")
	check(orders.act(guest,3,4) and guest.queue.size()==1,"confirmed at 15")
	host._host_packet(16,guest.queue.pop_front())
	check(wallet.cash==135 and B.bet_of(host.state,3).amount==15,"confirmed wager debited exactly once")
	while not host.queue.is_empty():guest._client_packet(host.queue.pop_front())
	check(not orders.locked(3) and orders.chosen(guest.state,3),"authoritative result")
	B.settle(host.state,0,[],0)
	host.game._civic(16)
	host._full_state()
	guest._client_packet(host.queue.pop_front())
	orders.reset(guest.state,guest.seats)
	check(orders.act(guest,2,4),"forecast sent")
	var late=guest.queue.pop_front()
	host.game._news("Market closed","Forecast finished.")
	host._full_state()
	host._host_packet(16,late)
	while not host.queue.is_empty():guest._client_packet(host.queue.pop_front())
	check(guest.table.notice.contains("Time ran out") and not guest.waiting(2),"late ticket identifies a closed window")
	check(guest.choose(2,guest.state.epoch,"pass"),"pending link test")
	var receipt=guest.submissions[2]
	guest._client_packet(["welcome",2,[2,3],"test"])
	check(not receipt.sending and guest.submissions.is_empty(),"rejoining clears local uncertainty")
	guest.stop()
	host.stop()

func profit_award() -> void:
	# A ten-chip winning ticket on the loan costs more in interest than
	# the bonus in a small pool. It must not win Biggest Bet Profit.
	for rival in [10,20,30,100]:
		var s=B.book(4,false)
		B.account(s,0).cash=0
		s.contest={"hosts":[2],"sides":[[0],[1]],"cut":10}
		B.open_market(s)
		B.stake(s,s.contest.sides,0,0,10,true)
		B.stake(s,s.contest.sides,1,1,rival)
		var preview=B.quote(s,0,0,10)
		B.settle(s,0,[2],10,C.HOST_GUARANTEE)
		check(B.worth(s,0)==preview.after_interest,"loan net matches the final bill")
		check(preview.risk==30,"maximum risk includes interest")
		check(s.seats[0].big_win==maxi(0,preview.after_interest),"profit award must subtract interest, rival "+str(rival))

func house_display() -> void:
	for c in [
		{"hosts":[],"cut":0,"proxy":-1},
		{"hosts":[4],"cut":10,"proxy":4},
		{"hosts":[0],"cut":30,"proxy":0},
		{"hosts":[3,3,1],"cut":25,"proxy":-1}]:
		for a in [0,10,11,80,290,310]:
			for b in [0,10,79,220,290,400]:
				for d in [0,11,19,250]:
					var values=[a,b,d]
					var total=a+b+d
					for winner in 3:
						var s=B.book(6,false)
						s.contest=c.duplicate()
						s.contest.sides=[[0],[1],[2]]
						B.open_market(s)
						for j in 3:
							B.account(s,j).cash=C.START_CASH*2
							B.stake(s,s.contest.sides,j,j,values[j])
						var backed=values[winner]
						var expected=0
						if not c.hosts.is_empty() and backed and total>backed:
							expected=floori(float(total-backed)*c.cut/100)
						var projected=B.house_now(s,winner)
						var result=B.settle(s,winner,c.hosts,c.cut,B.guarantee(c))
						check(result.fee==expected,"losing stakes only")
						if c.proxy>=0:expected=maxi(C.HOST_GUARANTEE,expected)
						var paid=0
						for value in result.hosts.values():paid+=value
						check(paid==expected and projected==paid,"visible total includes city guarantee and all hosts")

func participation() -> void:
	var Report=preload("res://core/report.gd")
	var room=Room.new()
	room.open(4,3,false,4,-1)
	room.launch(21)
	var report=Report.new()
	report.clock_override=0.0
	report.observe(room,true)
	var s=room.state
	var epoch=0
	check(room.choose(s.actor,s.epoch,"roll"),"automatic roll accepted")
	check(room.participation.totals().responded==0,"an automatic roll never proves participation")
	for who in [1,1,2,3]:
		s.turn=0
		s.spotlight=false
		room.game._contract(who,1,40,true)
		room.game._challenge()
		room._full_state()
		room._full_state()
		report.observe(room,true)
		check(not room.choose(0,s.epoch,"cut"),"another player cannot answer")
		check(not room.choose(who,s.epoch,"pass"),"a refusal does not count")
		if who==1:
			var previous=s.epoch
			check(room.choose(who,s.epoch,"cut" if epoch==0 else "rig"),"accepted at the authority")
			check(not room.choose(who,previous,"rig"),"no double counting")
		else:
			room.tick(s.duration+0.01)
		epoch+=1
		check(s.phase=="bet","each contract settles")
		room.game._brief()
		room.game._stage("live",s.arena.duration)
		room._full_state()
		report.observe(room,true)
		if epoch==1:check(room.participation.totals().played==1,"proxy is not a player")
		room.game._resolve()
		room._full_state()
		report.observe(room,true)
	room.game._stage("finish",0.0)
	report.observe(room,true)
	var p=report.book.participation
	check(p=={"responded":1,"offered":2,"decided":1,"played":2,"offers":3,"cut":1,"rig":1},"count people, timeouts and temp appearances independently "+str(p))
	check(Report.participation(p,report.book)==p,"valid anonymous subset")
	for field in p:
		for value in [null,23,-1,1.0,"1"]:
			var invalid=p.duplicate()
			invalid[field]=value
			check(Report.participation(invalid,report.book).is_empty(),"reject "+field)
	var extra=p.duplicate()
	extra.who=1
	check(Report.participation(extra,report.book)==p,"drop unknown fields at the boundary")
	room.launch(55)
	check(room.participation.totals().offered==0 and room.participation.totals().responded==0,"fresh rematch")
	room.stop()
