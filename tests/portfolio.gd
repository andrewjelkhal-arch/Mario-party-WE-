extends SceneTree
## Whole-season account audit. The output reveals how often properties
## actually grow, what gets paid and how strongly early leads persist.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Match=preload("res://core/match.gd")

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var repeats=clampi(int(args[0]),1,400) if not args.is_empty() else 4
	print("BOOK,seats,duo,seed,owned,improved,floors,tallest,sets,funded_teams,improving_teams,spent,fees,rent,bonuses,winner_games,leading_at_half,won,prior_lead,largest_deficit,opportunities,matched,overflows,first_deeds,expansions,set_completions,floor_permits,cash_poor,spread,half_won,leader_hold,champion_set")
	for seats in [2,4,8]:
		for duo in [false,true]:
			if C.allowed(seats,duo):
				for run in repeats:
					audit(seats,duo,143294+run)
	quit()

func audit(seats: int,duo: bool,initial: int) -> void:
	var play=Match.new()
	play.start(seats,duo,C.ROUNDS,initial)
	var s=play.s
	var epoch=-1
	var opening={}
	var gap={}
	var bonus=0
	var offered=0
	var leaders=[]
	var matched=0
	var queued=0
	var baseline="baseline" in OS.get_cmdline_user_args()
	var floors_only="floors" in OS.get_cmdline_user_args()
	var permits=[0,0,0,0]
	var half=-1
	for tick in 100000:
		if s.epoch!=epoch:
			epoch=s.epoch
			if s.phase=="roll":
				if baseline:s.projects.clear()
				elif floors_only:s.projects=B.projects(s,s.turn,false)
			if s.phase=="move" and s.built>=0:
				if s.lots[s.built].level>0:permits[3]+=1
				elif B.portfolio(s,s.turn).size()==1:permits[0]+=1
				elif B.set_owned(s,s.built):permits[2]+=1
				else:permits[1]+=1
			if s.phase=="upgrade" or (s.phase=="roll" and not s.projects.is_empty()):
				offered+=1
			if s.phase=="result":
				for chip in s.settlement.prizes.values():
					bonus+=chip
				if not s.settlement.pool.voided:
					matched+=1
				if s.contest.finale:
					queued+=s.overflow.size()
					var places=B.standing(s)
					leaders.append(places.front().seat)
					if s.round==C.ROUNDS/2:
						opening=places.front()
						half=B.sole_leader(s)
					for place in places:
						gap[place.seat]=maxi(gap.get(place.seat,0),places.front().worth-place.worth)
			if s.phase=="finish":break
		play.tick(C.TICK if s.phase=="live" else 0.1,[],{})
	assert(s.phase=="finish")
	var owned=0
	var improved=0
	var floors=0
	var tallest=0
	var sets=0
	var champion_set=false
	var spent=0
	var fees=0
	var rent=0
	var funded={}
	var growing={}
	for j in s.lots.size():
		var lot=s.lots[j]
		if lot.owner<0:continue
		owned+=1
		var team=s.seats[lot.owner].team
		funded[team]=true
		if lot.level>0:
			improved+=1
			growing[team]=true
		floors+=lot.level
		tallest=maxi(lot.level,tallest)
		if j%4==1 and B.set_owned(s,j):
			sets+=1
			if lot.owner in s.champions:champion_set=true
		spent+=B.value(s,j)
	for player in s.seats:
		rent+=player.rent
		fees+=player.fees
	var final=B.standing(s)
	var poor=s.accounts.filter(func(w):return w.cash<C.BOT_BUILD_RESERVE).size()
	print("BOOK,",",".join([seats,int(duo),initial,owned,improved,floors,tallest,sets,funded.size(),growing.size(),spent,fees,rent,bonus,s.seats[s.winner].wins,
		opening.seat,s.winner,leaders.count(s.winner)-1,gap.get(s.winner,0),offered,matched,queued,permits[0],permits[1],permits[2],permits[3],
		poor,final.front().worth-final.back().worth,int(half in s.champions),int(half>=0),int(champion_set)].map(func(x):return str(x))))
