extends SceneTree
## Match-level audit. Every minigame uses the shipping 60 Hz simulation.
## Record decision caps and auction windows independently of bot timing.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Match=preload("res://core/match.gd")
const Auction=preload("res://core/auction.gd")
var stress=false
var rounds=C.ROUNDS

func _initialize() -> void:
	var repeats=4
	var args=OS.get_cmdline_user_args()
	if not args.is_empty():
		repeats=clampi(int(args[0]),1,200)
	var size=int(args[1]) if args.size()>1 else 0
	var first=int(args[2]) if args.size()>2 else 7331
	stress="stress" in args
	for arg in args:
		if arg.begins_with("rounds="):rounds=int(arg.trim_prefix("rounds="))
	assert(C.rounds_valid(rounds))
	print("SEASON,seats,duo,seed,seconds,duels,queued,events,roof,mine,ride,rig,cut,matched,markets,mean_net,spread,rolls,choices,main_orders,prop_orders,fixed_seconds,action_seconds,permits,fast_rolls,fast_ms,paired_finishes,auctions,sold,commission,short_choices,choice_ms,fixed_ms,notices,motion_ms,brief_ms,result_ms,play_ms")
	for seats in ([size] if size>0 else range(C.MIN_PLAYERS,C.MAX_PLAYERS+1)):
		for duo in [false,true]:
			if not C.allowed(seats,duo):
				continue
			for run in repeats:
				audit(seats,duo,first+run)
	quit()

func audit(seats: int,duo: bool,rng_seed: int) -> void:
	var m=Match.new()
	m.start(seats,duo,rounds,rng_seed)
	var s=m.s
	var simulated=range(seats) if stress else []
	var seconds=0.0
	var prev=0
	var modes=[0,0,0]
	var queue=0
	var events=0
	var rig=0
	var last=-1
	var matched=0
	var decision_seconds=0.0
	var board=[0,0,0,0,0]
	var sold=0
	var commission=0
	var short_choices=0
	var choice_time=C.DECISION_SECONDS
	var stages={"move":0,"brief":0,"live":0,"result":0,"notice":0}
	var notices=0
	var permits=0
	var fast=0
	var paired=0
	var phase=""
	var limit=4000+rounds*(seats*3+5)*C.DECISION_SECONDS
	while s.phase!="finish" and seconds<limit:
		var dt=C.TICK
		if stages.has(s.phase):
			stages[s.phase]+=1
		if s.phase!=phase:
			if s.phase=="hammer" and s.sale.winner>=0:
				sold+=1
				commission+=s.sale.commission
			if s.phase=="notice":
				notices+=1
		var k=0 if s.phase=="roll" else 1 if s.phase in ["buy","rent","upgrade","owner"] else 2 if s.phase=="bet" else 3 if s.phase=="market" else 4 if s.phase=="sale" else -1
		if k>=0:
			decision_seconds+=dt
			if phase!=s.phase:
				board[k]+=1
				if k==0 and not s.projects.is_empty(): permits+=1
				if k==0 and s.duration<C.DECISION_SECONDS: fast+=1
				if k==1 and s.duration<C.DECISION_SECONDS:
					short_choices+=1
					choice_time=s.duration
		phase=s.phase
		var prior=s.epoch
		if stress and s.timer<=dt+0.000001:
			last_word(m,s)
		if s.epoch==prior:
			m.tick(dt,simulated,{})
		seconds+=dt
		if s.epoch==prev:
			continue
		prev=s.epoch
		if s.phase=="result":
			assert(s.contest.game!=last)
			last=s.contest.game
			modes[last]+=1
			if s.contest.rig>=0:
				rig+=1
			if s.contest.finale:
				queue+=s.overflow.size()
				if s.contest.game==2 and s.contest.sides.front().size()==2: paired+=1
			if not s.settlement.pool.voided:
				matched+=1
		if s.phase=="notice" and s.notice_key=="card":
			events+=1
		for wallet in s.accounts:
			assert(wallet.cash>=0 and wallet.debt>=0)
		assert(s.round<=2 or s.duels>0)
	assert(s.phase=="finish" and s.duels<=rounds and s.played==s.duels+rounds)
	var places=B.standing(s)
	var worth=0
	for place in places:
		worth+=place.worth
	print("SEASON,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d" % [seats,int(duo),
		rng_seed,roundi(seconds),s.duels,queue,events,modes[0],modes[1],modes[2],
		rig,s.duels-rig,matched,s.played,worth/places.size(),places[0].worth-places[-1].worth,
		board[0],board[1],board[2],board[3],roundi(seconds-decision_seconds),roundi(decision_seconds),permits,fast,roundi(C.AUTO_ROLL_SECONDS*1000),paired,
		board[4],sold,commission,short_choices,roundi(choice_time*1000),roundi(1000*(seconds-decision_seconds)),
		notices,roundi(stages.move*C.TICK*1000),roundi(stages.brief*C.TICK*1000),
		roundi(stages.result*C.TICK*1000),roundi(stages.live*C.TICK*1000)])

# Exercise the upper tail separately. Wait to the last tick, build and buy
# aggressively, always contest rent, submit a bid when possible. Make no
# attempt to finish an arena early. This is a stress test, not a bound.
func last_word(m,s: Dictionary) -> void:
	match s.phase:
		"roll":
			if not s.projects.is_empty(): assert(m.decide(s.actor,s.epoch,"build",s.projects.front()))
		"rent":assert(m.decide(s.actor,s.epoch,"challenge"))
		"owner":assert(m.decide(s.actor,s.epoch,"rig"))
		"upgrade":assert(m.decide(s.actor,s.epoch,"upgrade"))
		"buy":
			var cmd="list" if Auction.can_list(s,s.seats[s.turn].pos) else "buy"
			assert(m.decide(s.actor,s.epoch,cmd))
		"sale":
			for seat in s.sale.bidders: assert(m.decide(seat,s.epoch,"bid",0,s.sale.reserve))
