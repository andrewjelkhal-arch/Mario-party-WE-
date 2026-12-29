extends SceneTree
## Match-level audit. Every minigame uses the shipping 60 Hz simulation.
## Board time advances in tenths to keep a full season economical.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Match=preload("res://core/match.gd")

func _initialize() -> void:
	var repeats=4
	var args=OS.get_cmdline_user_args()
	if not args.is_empty():
		repeats=clampi(int(args[0]),1,200)
	print("SEASON,seats,duo,seed,seconds,duels,queued,events,roof,mine,ride,rig,cut,matched,markets,mean_net,spread,rolls,choices,main_orders,prop_orders,fixed_seconds,action_seconds,permits,fast_rolls,fast_ms,paired_finishes")
	for seats in [2,4,8]:
		for duo in [false,true]:
			if not C.allowed(seats,duo):
				continue
			for run in repeats:
				audit(seats,duo,7331+run)
	quit()

func audit(seats: int,duo: bool,rng_seed: int) -> void:
	var m=Match.new()
	m.start(seats,duo,C.ROUNDS,rng_seed)
	var s=m.s
	var seconds=0.0
	var prev=0
	var modes=[0,0,0]
	var queue=0
	var events=0
	var rig=0
	var last=-1
	var matched=0
	var decision_seconds=0.0
	var board=[0,0,0,0]
	var permits=0
	var fast=0
	var paired=0
	var phase=""
	while s.phase!="finish" and seconds<4000:
		var dt=C.TICK if s.phase=="live" else 0.1
		var k=0 if s.phase=="roll" else 1 if s.phase in ["buy","rent","upgrade","owner"] else 2 if s.phase=="bet" else 3 if s.phase=="market" else -1
		if k>=0:
			decision_seconds+=dt
			if phase!=s.phase:
				board[k]+=1
				if k==0 and not s.projects.is_empty(): permits+=1
				if k==0 and s.duration<C.ROLL_SECONDS: fast+=1
		phase=s.phase
		m.tick(dt,[],{})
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
	assert(s.phase=="finish" and s.duels<=C.ROUNDS and s.played==s.duels+C.ROUNDS)
	var places=B.standing(s)
	var worth=0
	for place in places:
		worth+=place.worth
	print("SEASON,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d,%d" % [seats,int(duo),
		rng_seed,roundi(seconds),s.duels,queue,events,modes[0],modes[1],modes[2],
		rig,s.duels-rig,matched,s.played,worth/places.size(),places[0].worth-places[-1].worth,
		board[0],board[1],board[2],board[3],roundi(seconds-decision_seconds),roundi(decision_seconds),permits,fast,roundi(C.FAST_ROLL_SECONDS*1000),paired])
