extends SceneTree
const C = preload("res://core/config.gd")
const B = preload("res://core/bank.gd")
var passed = 0
var failed = 0

func verify(ok: bool, why: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		printerr("FAIL ",why)

func _initialize() -> void:
	test_economy()
	test_payday()
	test_permits()
	test_land_office()
	test_tempo()
	test_clocks()
	test_twists()
	test_markets()
	test_games()
	test_rig_and_personalities()
	test_press_box()
	test_matches()
	if failed == 0:
		print("PASS ",passed," checks")
	else:
		printerr(failed," failures")
	quit(1 if failed else 0)

func test_economy() -> void:
	var lots = 0
	for j in C.SPACES:
		if C.space(j).type == "lot":
			lots += 1
	verify(lots == 24,"24 leasable lots")
	var s = B.book(4,true)
	verify(B.account(s,0).cash == C.PAIR_CASH,"starting bankroll")
	verify(not B.buy(s,0,8),"cannot buy a corner")
	for i in [1,2,3]:
		verify(B.buy(s,i%2,i),"joint portfolio")
		verify(not B.buy(s,2,i),"cannot steal")
	verify(B.set_owned(s,1),"set includes partner")
	verify(B.rent(s,1)==C.space(1).rent*2,"set doubles rent")
	for k in C.MAX_LEVEL:
		verify(B.upgrade(s,1,1),"can upgrade jointly")
		verify(not B.upgrade(s,2,1),"rival cannot upgrade")
	verify(not B.upgrade(s,1,1),"level cap")
	verify(B.cut(s,1)<=C.HOUSE_LIMIT,"house cap")
	verify(B.worth(s,1)==C.PAIR_CASH,"capital retained in property")
	verify(B.transfer(s,1,0,45)==0,"partner transfer no-op")
	verify(B.transfer(s,2,1,999999)==C.PAIR_CASH,"insufficient cash clipped")
	verify(B.account(s,3).cash==0,"joint spend")
	verify(not B.buy(s,3,7),"no overdraft")

func test_markets() -> void:
	var s = B.book(5,false)
	var sides = [[0],[1]]
	B.open_market(s)
	verify(not B.stake(s,sides,0,1,10),"cannot back an opponent in own game")
	verify(not B.stake(s,sides,2,1,376),"cap 25%")
	verify(not B.stake(s,sides,2,0,9),"stake too small")
	verify(not B.stake(s,sides,2,-1,-1),"invalid input")
	verify(B.stake(s,sides,2,0,50),"50 in escrow")
	verify(not B.stake(s,sides,2,0,20),"cannot double place")
	verify(B.stake(s,sides,3,0,100),"100 in escrow")
	verify(B.stake(s,sides,1,1,100),"own side")
	verify(B.worth(s,2)==C.START_CASH,"escrow is an asset")
	s.contest={"sides":sides,"cut":10,"hosts":[4]}
	var before=var_to_bytes(s)
	var quote=B.quote(s,2,0,50)
	verify(quote.profit==30 and quote.fee==10 and not quote.voided,"correct locked quote")
	verify(B.quote(s,4,0,100).profit==36,"dilution from unconfirmed pick")
	verify(var_to_bytes(s)==before,"quotes do not change wallets or escrow")
	var result = B.settle(s,0,[4],10)
	verify(result.net[2]==quote.profit and result.tickets.size()==3,"settlement honors closed quotes")
	verify(result.fee==10 and result.net[2]==30 and result.net[3]==60,"proportional winnings")
	verify(result.hosts[4]==10,"fee delivered")
	verify(B.settle(s,0,[4],10).is_empty(),"cannot settle twice")
	var total = 0
	for a in s.accounts:
		total += a.cash
	verify(total == C.START_CASH*5,"conservation")
	B.open_market(s)
	B.stake(s,sides,2,0,300)
	B.stake(s,sides,3,1,10)
	verify(B.settle(s,0,[4],30).net[2]==7,"correct bet never loses principal")
	B.open_market(s)
	B.stake(s,sides,2,0,100)
	verify(B.quote(s,3,0,10).voided,"unmatched quote is a refund")
	verify(B.settle(s,1,[4],20).voided,"no winner refund")
	B.account(s,2).cash = 0
	B.open_market(s)
	verify(not B.stake(s,sides,2,0,20) and B.account(s,2).debt==0,"cash bets cannot open a loan")
	verify(not B.stake(s,sides,3,0,20,true),"borrowing unavailable when funded")
	verify(not B.stake(s,sides,2,0,0,true),"no debt on pass")
	verify(B.stake(s,sides,2,0,20,true),"optional loan")
	verify(B.account(s,2).debt==120,"interest accrual")
	verify(B.settle(s,0,[4],20).voided,"one-sided refund")
	verify(B.account(s,2).debt==0 and B.account(s,2).cash==0,"loan reversal")
	B.open_market(s)
	B.stake(s,sides,2,0,20,true)
	B.stake(s,sides,0,0,20)
	B.stake(s,sides,1,1,10)
	var borrowed=B.quote(s,2,0,20)
	verify(borrowed.interest==20 and borrowed.after_interest==borrowed.profit-20,"credit quote shows net interest")
	B.settle(s,1,[],0)
	verify(B.account(s,2).cash==80 and B.worth(s,2)==-40,"loan counted in net worth")
	B.credit(s,2,140)
	verify(B.account(s,2).debt==0 and B.account(s,2).cash==100,"loan repaid first")
	var duo = B.book(4,true)
	B.open_market(duo)
	sides = [[0],[2]]
	verify(B.stake(duo,sides,1,1,20),"partner betrayal")
	verify(B.account(duo,0).cash==C.PAIR_CASH and duo.seats[1].slush==10,"uses own allowance")
	B.stake(duo,sides,0,0,50)
	B.settle(duo,1,[],0)
	verify(duo.seats[1].slush==30,"pocket principal restored")
	B.open_market(duo)
	sides = [[0,1],[2,3]]
	verify(B.stake(duo,sides,0,0,500),"pair stake")
	verify(not B.stake(duo,sides,1,0,100),"pair cap atomic")
	for amount in 120:
		var parts = B.split(amount,{3:10,0:11,1:7})
		verify(parts[3]+parts[0]+parts[1]==amount,"rounding")

const Arena = preload("res://arenas/contest.gd")

func test_games() -> void:
	for game in 3:
		for count in [2,4,8]:
			var roster = range(count)
			var sides = []
			for i in roster:
				if count == 4:
					if i%2 == 0:
						sides.append([i,i+1])
				else:
					sides.append([i])
			var descriptor={"game":game,"roster":roster,"sides":sides,"rig":0,"seed":4251}
			var a = Arena.make(descriptor)
			var b = Arena.make(descriptor)
			var done = false
			for tick in 3200:
				done = Arena.step(a,{},C.TICK)
				Arena.step(b,{},C.TICK)
				if done:
					break
			verify(done,"game ends on timer or finish")
			var standings = Arena.standings(a)
			verify(standings == Arena.standings(b),"bots repeat from seed")
			verify(standings.order.size()==count and standings.sides.size()==sides.size(),"everyone ranked")
			match game:
				0:
					var hits = 0
					for x in a.actors.values():
						hits += x.hits
						verify(x.p.is_finite(),"finite collisions")
					verify(hits>0,"brawlers land hits")
				1:
					verify(a.cleared,"bots find gem")
				2:
					for car in a.cars:
						verify(car.dist>1.0,"AI finishes a lap")
						verify(car.driver==car.crew[-1],"crew swaps")

const Match = preload("res://core/match.gd")

func test_matches() -> void:
	var m=Match.new()
	m.start(4,false,C.ROUNDS,2708)
	var e=m.s.epoch
	var current=m.s.turn
	verify(not m.decide((current+1)%4,e,"roll"),"out-of-turn roll")
	verify(not m.decide(current,e,"buy"),"cannot bypass roll")
	verify(m.decide(current,e,"roll"),"actor can roll")
	verify(not m.decide(current,e,"roll"),"stale epoch rejected")
	for count in [2,3,4,5,6,7,8]:
		var duo=count==4 or count==6
		var everyone_idle=range(count) if count==2 else []
		m.start(count,duo,C.QUICK,90+count)
		var elapsed=0.0
		var seen={}
		var games=[]
		var last_epoch=0
		while elapsed < 2000 and m.s.phase!="finish":
			var dt=C.TICK if m.s.phase=="live" else 0.20
			m.tick(dt,everyone_idle,{})
			elapsed+=dt
			if m.s.epoch!=last_epoch:
				seen[m.s.phase]=true
				last_epoch=m.s.epoch
				if m.s.phase=="brief":
					games.append(m.s.contest.game)
				for wallet in m.s.accounts:
					verify(wallet.cash>=0 and wallet.debt>=0,"nonnegative account")
				if m.s.round>2:
					verify(m.s.duels>0,"opening duel guaranteed")
		verify(m.s.phase=="finish","four rounds finish even with empty inputs")
		verify(not m.s.market_open and m.s.bets.is_empty(),"settled on finish")
		verify(m.s.round==C.QUICK,"round cap")
		verify(m.s.winner==B.standing(m.s)[0].seat,"net worth trophy")
		for idx in m.s.accounts.size():
			var ledger=m.s.accounts[idx].history
			verify(ledger.size()==C.QUICK+1,"one account statement per round")
			verify(ledger.back()[0]==B.worth(m.s,B.holder(m.s,idx)),"statement reconciles with standings")
			for entry in ledger:
				var final=ledger.front()[0]
				for k in range(1,entry.size()): final+=entry[k]
				verify(entry[0]==final,"net worth movement balances")
		verify(seen.has("owner") and seen.has("bet") and seen.has("result"),"loop coverage")
		verify(m.s.duels<=C.QUICK,"one rent fight per round")
		for k in range(1,games.size()):
			verify(games[k]!=games[k-1],"different consecutive modes")
		print("Seats ",count,"   pairs ",duo,"   seconds ",roundi(elapsed),"   games ",games)
	for game in 3:
		m.start(4,true,C.ROUNDS,9032,[],game)
		for _k in 5000:
			m.tick(C.TICK,[],{})
			if m.s.phase=="finish":
				break
		verify(m.s.phase=="finish" and m.s.played==1,"practice ends")
		verify(m.s.winner in m.s.finalists,"practice winner")
		verify(B.worth(m.s,0)==C.PAIR_CASH,"no payouts in practice")

func test_rig_and_personalities() -> void:
	for game in 3:
		for k in 12:
			var standard={"game":game,"roster":[1,5],"sides":[[1],[5]],"rig":-1,"seed":12000+k*813}
			var reversed={"game":game,"roster":[5,1],"sides":[[5],[1]],"rig":1,"seed":standard.seed}
			var first=Arena.make(standard)
			var other=Arena.make(reversed)
			match game:
				0:
					verify(first.actors[1].skill==other.actors[1].skill,"brawler style independent of side")
					verify(other.actors[1].chute and not other.actors[5].chute,"only landlord has a parachute")
					other.actors[1].p=Vector2.RIGHT*(Arena.Roof.RADIUS+1)
					var idle={"dir":Vector2.ZERO,"a":false,"b":false}
					Arena.step(other,{1:idle,5:idle},C.TICK)
					verify(other.actors[1].rescue>0.0 and not other.actors[1].chute,"only one rescue")
					for _frame in 70:Arena.step(other,{1:idle,5:idle},C.TICK)
					verify(other.actors[1].wave>0.0,"landing wave")
				1:
					verify(first.actors[1].pace==other.actors[1].pace,"miner style independent of side")
					verify(first.rows==other.rows,"same underground layout")
					verify(other.actors[1].z==C.RIG_MINE_START and other.actors[5].z==0.0,"exclusive express shaft")
				2:
					verify(first.cars[0].personality==other.cars[1].personality,"driver style independent of grid")
					verify(other.cars[1].rig and not other.cars[0].rig,"exclusive engine")
					var idle={"dir":Vector2.RIGHT,"a":false,"b":false}
					for _frame in 11:Arena.step(other,{1:idle,5:idle},C.TICK)
					verify(other.cars[1].v.length()>other.cars[0].v.length(),"upgraded motor accelerates faster")

func test_press_box() -> void:
	for sport in 3:
		var m=preload("res://core/match.gd").new()
		m.start(4,false,4,7787)
		m._prepare(sport,[[2],[3]],false,-1,3,[3],10,0)
		m._brief()
		m._stage("live",m.s.arena.duration)
		var s=m.s
		var start=var_to_bytes(s.accounts)
		verify(not m.decide(0,s.epoch,"call",0,0),"no early guesses")
		for k in 156:
			m.tick(C.TICK,[],{})
		verify(s.desk.get("phase")=="open","crowd prompt opened")
		verify(not m.decide(2,s.epoch,"call",0,0),"active rival cannot vote")
		verify(not m.decide(0,s.epoch,"call",2,0),"no invalid side")
		verify(not m.decide(0,s.epoch,"call",0,1),"no future pick")
		verify(not m.decide(0,s.epoch-1,"call",0,0),"no stale pick")
		var snapshot=var_to_bytes(s.arena)
		var rand_before=m.rng.state
		verify(m.decide(3,s.epoch,"call",1,0),"owner sitting out can guess")
		verify(m.decide(0,s.epoch,"call",0,0),"spectator calls")
		verify(m.decide(1,s.epoch,"call",1,0),"opposite call")
		verify(not m.decide(1,s.epoch,"call",0,0),"cannot change answer")
		verify(m.rng.state==rand_before and snapshot==var_to_bytes(s.arena),"spectator input leaves gameplay unchanged")
		var tracker=preload("res://core/press.gd")
		verify(tracker.gains(s).is_empty(),"no partial points before calls close")
		for k in 300:m.tick(C.TICK,[],{})
		verify(s.desk.phase=="watch" and tracker.gains(s).size()==2,"live spectator progress")
		for k in 390:m.tick(C.TICK,[],{})
		verify(s.desk.phase=="reveal","showing outcome")
		var settled=tracker.gains(s).duplicate()
		verify(settled.size()==2 and settled==s.desk.gains,"both gains visible")
		for k in 10:m.tick(C.TICK,[],{})
		verify(tracker.gains(s)==settled,"call receipt freezes on settlement")
		var score=0 if s.desk.winner<0 else 1
		verify(s.seats[0].correct+s.seats[1].correct==score,"draws and correct calls")
		verify(start==var_to_bytes(s.accounts),"no chip effect")
		for k in 268:
			m.tick(C.TICK,[],{})
		verify(not m.decide(1,s.epoch,"call",1,0),"old window remains locked")
		verify(m.decide(1,s.epoch,"call",0,1),"next window accepts a fresh choice")
		verify(s.duration==C.DUEL_SECONDS[sport],"duel uses sprint duration")
		verify(s.duration>C.CALL_TIMES.back()+C.CALL_PICK+C.CALL_LENGTH,"last crowd call resolves before the final horn")
		if sport==1:
			var runner=s.arena.actors[2]
			var depth=Arena.Mine.depth(s.arena)
			verify(depth==C.DUEL_DEPTH and depth<Arena.Mine.ROWS,"a shorter mine has a closer gem")
			runner.z=depth+0.99
			runner.rock=-1
			runner.stun=0.0
			verify(Arena.step(s.arena,{},C.TICK) and runner.score==depth and runner.finish>0.0,"sprint mine reaches the actual gem")
		var full=Arena.make({"game":sport,"finale":true,"roster":[1,3],"sides":[[1],[3]],"rig":-1,"seed":3})
		verify(full.duration==C.DURATION[sport] and full.duration>C.DUEL_SECONDS[sport],"two-person finales keep the full course")
		if sport==1:verify(Arena.Mine.depth(full)==Arena.Mine.ROWS,"complete finale mine")

func test_permits() -> void:
	var m=Match.new()
	m.start(4,true,C.ROUNDS,484,[],-1,false,C.NORMAL,false,[0])
	var s=m.s
	for j in [1,2,3]: verify(B.buy(s,j%2,j),"permits from a joint portfolio")
	verify(not m.decide(0,s.epoch,"build",1),"cannot spend a permit early")
	s.round=C.PERMIT_ROUNDS[0]
	s.seats[2].pos=C.SPACES-1
	s.seats[3].pos=2
	m._turn()
	verify(s.projects==[3,1,2] and B.nearby(s,3)==2,"busier lot suggested first")
	var money=B.account(s,0).cash
	var net=B.worth(s,0)
	var rent=B.next_rent(s,1)
	var epoch=s.epoch
	verify(not m.decide(0,epoch,"build",8) and not m.decide(1,epoch,"build",1),"permit rejects wrong property and seat")
	verify(m.decide(0,epoch,"build",1),"build on partner's block")
	verify(s.phase=="move" and s.built==1 and s.die>0,"one operation to build and roll")
	verify(B.rent(s,1)==rent and B.account(s,1).cash==money-C.UPGRADE_COST[0] and B.worth(s,0)==net,"permit converts cash to equity and applies set multiplier")
	verify(not m.decide(0,epoch,"build",1),"cannot charge a second time")
	s.number=s.round_order.find(1)
	m._turn()
	verify(s.turn==1 and s.projects.is_empty(),"one offer per wallet in duos")
	s.number=0
	m._turn()
	m.tick(C.DECISION_SECONDS+1,[0],{})
	verify(s.phase=="move" and s.built<0,"idle timeout rolls without spending")
	B.account(s,0).cash=C.UPGRADE_COST[0]-1
	m._turn()
	verify(s.projects.is_empty(),"broke players roll freely")
	B.account(s,0).cash=1000
	s.lots[1].level=C.MAX_LEVEL
	m._turn()
	verify(s.projects==[3,2] and not m.decide(0,s.epoch,"build",1),"a full tower can't grow again")

func test_land_office() -> void:
	var m=Match.new()
	m.start(8,false,C.ROUNDS,814,[],-1,false,C.NORMAL,false,[0])
	var s=m.s
	s.round=C.PERMIT_ROUNDS.front()
	s.seats[0].pos=29
	B.buy(s,1,30)
	B.buy(s,1,31)
	m._turn()
	verify(s.projects==[1],"first-deed permit wraps, skips owned lots and civic stops")
	var cost=C.space(1).cost
	B.account(s,0).cash=cost-1
	m._turn()
	verify(s.projects.is_empty(),"no installment purchase with insufficient cash")
	B.account(s,0).cash=cost
	m._turn()
	verify(not m.decide(0,s.epoch,"build",2),"no unlisted purchase")
	verify(m.decide(0,s.epoch,"build",1) and B.account(s,0).cash==0 and s.built==1 and s.lots[1].level==0,"full price on first deed")
	B.account(s,0).cash=1100
	B.buy(s,2,2)
	m._turn()
	verify(s.projects==[1],"cannot expand into a rival's district")
	B.buy(s,0,5)
	B.buy(s,0,7)
	m._turn()
	verify(s.projects.front()==6,"set completion leads active permit choices")
	var preview=B.offer(s,0,6)
	var venue=B.venue(s,6,0)
	var net=B.worth(s,0)
	verify(preview.complete and preview.owned==3 and preview.left==1100-3*C.space(6).cost,"project linked costs")
	verify(m.decide(0,s.epoch,"build",6) and B.worth(s,0)==net,"voluntary purchase preserves equity")
	verify(B.venue(s)==venue and venue.district==1 and venue.owners==[0,0,0],"forecast of the round venue at purchase")
	verify(B.rent(s,6)==preview.rent and B.cut(s,6)==preview.cut,"new set bonus and fee match preview")
	for duo in [true,false]:
		for j in C.SPACES:
			if j%4==0:continue
			var book=B.book(8,duo)
			book.round=1+j%C.ROUNDS
			var holder=1 if duo else 0
			var base=j-j%4
			for rival in [2,5]:
				var lot=(base+rival*4)%C.SPACES+1
				B.buy(book,rival,lot)
				for k in j%3:B.upgrade(book,rival,lot,true)
			for k in range(base+1,base+4):
				if k!=j:B.buy(book,holder,k)
			for k in range(-1,C.MAX_LEVEL):
				var earlier=book.duplicate(true)
				var plan=B.offer(book,0,j)
				var next=B.venue(book,j,0)
				verify(book==earlier,"reading the offer spends nothing")
				verify(B.buy(book,0,j) if k<0 else B.upgrade(book,0,j),"execute exact offer")
				verify(plan.level==k+1 and plan.rent==B.rent(book,j) and plan.cut==B.cut(book,j),"all advertised prices paid")
				verify(plan.left==B.account(book,0).cash and B.venue(book)==next,"host and money are accurate in every district")
			verify(B.rent(book,j)==(C.space(j).rent+C.LEVEL_RENT.back())*C.SET_MULTIPLIER,"full tower pays double rent")
			verify(B.cut(book,j)==C.HOUSE_LIMIT,"full set capped at the maximum fee")

func test_clocks() -> void:
	var r=preload("res://network/room.gd").new()
	var report=preload("res://core/report.gd").new()
	verify(r.local_seconds==30,"30 seconds on a fresh install")
	verify(C.next_clock(30,false)==60 and C.next_clock(60,false)==15 and C.next_clock(15,false)==30,"online choices are always timed")
	verify(C.next_clock(60,true)==0 and C.next_clock(0,true)==15,"no limit is available locally")
	r.local_seconds=60
	verify(r.open(8,2,false,12,-1),"accessible table")
	r.launch(951)
	var m=r.game
	var s=r.state
	var window=C.LONG_READING_SCALE
	verify(s.actor in r.seats and s.timer==60,"long first decision")
	report.observe(r,true)
	verify(report.book.extra_time,"long decisions reported")
	for seconds in C.DECISION_TIMES:
		r.local_seconds=seconds
		for who in [0,4]:
			for phase in ["roll","buy","upgrade","owner","rent","market","sale","bet"]:
				m._choice(phase,who)
				verify(s.timer==s.duration and s.timer==seconds,"exact timer for "+phase)
			for phase in ["brief","live","notice","move","countdown","result"]:
				m._stage(phase,6.0,who)
				var longer=phase=="brief" and seconds==60
				verify(s.timer==s.duration and s.timer==(6.0*window if longer else 6.0),"only long briefings scale "+phase)
	m._choice("roll",0)
	r.local_seconds=C.DECISION_SECONDS
	verify(s.timer==60,"changing a preference keeps the current clock")
	m._choice("roll",0)
	verify(s.timer==30,"next decision uses new setting")
	r.stop()
	for game in 3:
		r.local_seconds=60
		r.open(4,1,false,12,game)
		r.launch(754)
		verify(r.state.phase=="brief" and r.state.duration==C.BRIEF_SECONDS*window,"more reading time")
		r.game.tick(C.BRIEF_SECONDS*window,r.seats,{})
		verify(r.state.duration==C.COUNTDOWN,"normal countdown")
		r.game.tick(C.COUNTDOWN,r.seats,{})
		verify(r.state.duration==C.DURATION[game],"normal play duration")
		r.stop()
	r.open(4,1,false,12,-1)
	r.mode="host"
	var proposal=r.Options.current(r.lobby)
	proposal.clock=0
	verify(not r.apply_options(r.lobby_version,proposal),"online rooms reject unlimited clocks")
	proposal.clock=15
	verify(r.apply_options(r.lobby_version,proposal),"host can change the room's decision budget")
	r.launch(128)
	verify(r.game.decision_seconds==15 and r.state.timer==15,"host uses the room preference")
	r.local_seconds=30
	verify(r.game.decision_seconds==15,"no change during online play")
	r.stop()

func test_tempo() -> void:
	var m=Match.new()
	for n in range(C.MIN_PLAYERS,C.MAX_PLAYERS+1):
		m.start(n,false,C.ROUNDS,7742)
		verify(m.s.duration==30,"everyone gets a full first roll")
		m.s.round=2
		m._round()
		verify(m.s.duration==30,"no one-second rolls in later rounds")
		m.tick(29.5,range(n),{})
		verify(m.s.phase=="roll" and is_equal_approx(m.s.timer,0.5),"a player still has time near the deadline")
		m.tick(0.51,range(n),{})
		verify(m.s.phase=="move","automatic roll when time runs out")
		m.s.round=C.PERMIT_ROUNDS.front()
		m._round()
		verify(B.buy(m.s,m.s.turn,1),"permit fixture")
		m._turn()
		verify(m.s.duration==C.DECISION_SECONDS and not m.s.projects.is_empty(),"permit gets full time")
		m.start(n,false,C.ROUNDS,7742)
		for k in 2:
			m._prepare(0,[[1],[2]],false,2,-1,[],0,0)
			m._brief()
			verify(m.s.duration==C.BRIEF_SECONDS,"duels cannot shorten a new player's briefing")
			B.settle(m.s,0,[],0)
		m._finale(0)
		m._brief()
		verify(m.s.duration==C.BRIEF_SECONDS,"first finale gives full instructions")
		B.settle(m.s,0,[],0)
		m._finale(0)
		m._brief()
		verify(m.s.duration==C.BRIEF_SECONDS and m.s.arena.twist,"new hazards receive full briefing")
		B.settle(m.s,0,[],0)
		m._finale(0)
		m._brief()
		verify(m.s.duration==C.BRIEF_SECONDS and m.s.arena.special and not m.s.arena.twist,"new objectives get full instructions")
		B.settle(m.s,0,[],0)
		m._finale(0)
		m._brief()
		verify(m.s.duration==C.BRIEF_SECONDS and m.s.arena.special and m.s.arena.twist,"combined rules get full instructions")
		B.settle(m.s,0,[],0)
		m._finale(0)
		m._brief()
		verify(m.s.duration==(C.REPEAT_BRIEF_SECONDS if n>=C.LARGE_TABLE else C.BRIEF_SECONDS),"shorten only familiar large-table instructions")
		B.settle(m.s,0,[],0)
		m.s.round=3
		m._news("Test","Routine")
		verify(m.s.duration==(C.FAST_NOTICE_SECONDS if n>=C.LARGE_TABLE else C.NOTICE_SECONDS),"compact large-table receipts")
		m._news("Test","Headline","card","advance",true)
		verify(m.s.duration==C.LONG_NOTICE,"headlines keep their full duration")
		m.s.spotlight=true
		m._contract((m.s.turn+1)%n,1,38,false)
		m._challenge()
		var queued=C.FULL_CLAIM_SECONDS if n==8 else C.FAST_NOTICE_SECONDS if n>=C.LARGE_TABLE else C.NOTICE_SECONDS
		verify(m.s.phase=="notice" and m.s.duration==queued and m.s.overflow.size()==1,"shorten repeat notice, preserve rent claim")
		m.s.built=-1
		m._roll()
		verify(is_equal_approx(m.s.duration,C.motion_length(m.s.die)*(C.FULL_MOTION_SCALE if n==8 else 1.0)),"later full table animation")
		m.s.built=1
		m._roll()
		verify(is_equal_approx(m.s.duration,C.motion_length(m.s.die)),"show permit purchase at ordinary speed")
	m.start(8,false,C.ROUNDS,719)
	for n in [1,2,3,4,5]:
		m.s.round=n
		m._finale(2)
		m._brief()
		verify(m.s.duration==(C.REPEAT_BRIEF_SECONDS if m.venues[2]==5 else C.BRIEF_SECONDS),"switching to shared driving gets a full brief")
		B.settle(m.s,0,[],0)

func test_twists() -> void:
	var m=Match.new()
	m.start(4,true,C.ROUNDS,778)
	m._finale(1)
	verify(not m.s.contest.twist,"first finale uses original rules")
	B.settle(m.s,0,[],0)
	m._finale(1)
	verify(m.s.contest.twist,"next visit announces variation before bets")
	B.settle(m.s,0,[],0)
	m._prepare(1,[[0],[2]],false,2,-1,[],0,4)
	verify(not m.s.contest.twist,"dedicated rent duels always keep regular rules")
	for k in 3:
		m.start(8,false,C.ROUNDS,4560,[],k,true)
		var a=m.s.arena
		verify(a.twist,"alternate practice arena")
		var copy=a.duplicate(true)
		for step in 3400:
			var stop=Arena.step(a,{},C.TICK)
			Arena.step(copy,{},C.TICK)
			if stop: break
		verify(a==copy,"replayable alternate rules "+str(k))
		verify(a.t>=30 and a.t<=C.DURATION[k]+C.TICK,"alternate timing")
		if k==1:verify(a.cleared,"gate navigation")
		if k==2:
			var vans=a.props.filter(func(o):return o.has("offset"))
			verify(vans.size()==3,"three cash vans")
			for van in vans: verify(van.p.is_finite(),"moving van finite")
	m.start(2,false,C.ROUNDS,710,[],0,true)
	var roof=m.s.arena
	roof.t=Arena.Roof.SWEEP-Arena.Roof.PASS_TIME/2-0.32
	roof.actors[0].p=Vector2.ZERO
	roof.actors[1].p=Vector2.ZERO
	roof.actors[1].guard=0.21
	var swipe=Arena.Roof.swing(roof)
	verify(swipe.moving and swipe.p.length()<0.001,"arc reaches painted center")
	Arena.Roof._collision(roof,swipe)
	verify(roof.actors[0].stun>0 and roof.actors[1].stun==0,"counter shields safe impact")
	m.start(2,false,C.ROUNDS,710,[],1,true)
	var dig=m.s.arena
	var row=Arena.Mine.GATES[0]
	var miner=dig.actors[0]
	miner.rock=row
	miner.z=row+1
	var open=Arena.Mine.opening(dig,row)
	miner.lane=(open+1)%3
	miner.x=float(miner.lane)
	var moves={0:{"dir":Vector2.ZERO,"a":true,"b":false}}
	Arena.step(dig,moves,C.TICK)
	verify(miner.rock==row,"pick cannot open steel door")
	moves[0].b=true
	Arena.step(dig,moves,C.TICK)
	verify(miner.rock<0 and miner.blasts==Arena.Mine.START_BLASTS-1,"explosive shortcut")

func test_payday() -> void:
	var seen={}
	for seed_value in range(1,128):
		var m=preload("res://core/match.gd").new()
		m.start(8,false,C.ROUNDS,seed_value)
		var s=m.s
		# Pick a seed, then replay the first throw from an origin where
		# each die face would land on the Payday space exactly.
		m._roll()
		var die=s.die
		if seen.has(die):continue
		seen[die]=true
		m.start(8,false,C.ROUNDS,seed_value)
		s=m.s
		var mover=s.turn
		s.seats[mover].pos=C.SPACES-die
		var before=B.account(s,mover).cash
		m._roll()
		verify(s.passed and s.die==die and s.seats[mover].pos==s.from,"roll does not move the board prematurely")
		m.tick(s.duration-0.01,[mover],{})
		verify(s.phase=="move" and B.account(s,mover).cash==before,"no early animation spoiler")
		m.tick(0.02,[mover],{})
		verify(s.seats[mover].pos==0 and B.account(s,mover).cash==before+C.PAYDAY,"land and credit together")
		m.tick(0.02,[mover],{})
		verify(B.account(s,mover).cash==before+C.PAYDAY,"never double-credit a landing")
		if seen.size()==C.DIE:break
	verify(seen.size()==C.DIE,"every face tested")
