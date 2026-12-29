extends SceneTree
## Whole-season account audit. The output reveals how often properties
## actually grow, what gets paid and how strongly early leads persist.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Match=preload("res://core/match.gd")

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	var repeats=clampi(int(args[0]),1,400) if not args.is_empty() else 4
	print("BOOK,seats,duo,seed,owned,improved,floors,tallest,sets,funded_teams,improving_teams,spent,fees,rent,bonuses,winner_games,leading_at_half,won,prior_lead,largest_deficit,opportunities,matched,overflows")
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
	for tick in 100000:
		if s.epoch!=epoch:
			epoch=s.epoch
			if s.phase=="roll" and baseline: s.projects.clear()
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
		if j%4==1 and B.set_owned(s,j):sets+=1
		spent+=B.value(s,j)
	for player in s.seats:
		rent+=player.rent
		fees+=player.fees
	print("BOOK,",",".join([seats,int(duo),initial,owned,improved,floors,tallest,sets,funded.size(),growing.size(),spent,fees,rent,bonus,s.seats[s.winner].wins,
		opening.seat,s.winner,leaders.count(s.winner)-1,gap.get(s.winner,0),offered,matched,queued].map(func(x):return str(x))))
