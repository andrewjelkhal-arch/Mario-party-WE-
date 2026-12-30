extends SceneTree
## Every mask marks rounds that have both a rent duel and a finale.
## Keep the old and new course policies on identical sport orders. One
## independently seeded order per mask, no claims about player frequency.
const Match=preload("res://core/match.gd")
const C=Match.C
const Bills=Match.B.Bills
const Rotation=Match.Rotation
const LENGTHS=[4,8,12,15]
var failures=0
var checks=0
var tally={}
var schedules=0

func check(ok: bool,what: String):
	checks+=1
	if ok:return
	if failures<8:printerr("FAIL ",what)
	failures+=1

func _initialize():
	var full="all" in OS.get_cmdline_user_args()
	var runs=1<<C.MAX_ROUNDS if full else 1<<9
	var per_mode=2
	for end in LENGTHS:
		tally[end]=[]
		for _n in per_mode:
			tally[end].append({"episodes":0,"distinct":0,"comparisons":0,"repeats":0,"same_goal":0,"advanced":0,"finale_goals":0,"fast_repeat":0,"all_crew":0})
	for i in runs:
		var mask=i if full else ((i*27689)^0x54ab)&32767
		if mask&3==0:continue
		schedule(mask)
	print("ORDER,rounds,policy,schedules,contests,distinct,comparisons,exact_repeats,same_goal,advanced,advanced_finales,first_four_repeats,crew_goals")
	for end in LENGTHS:
		for mode in per_mode:
			var row=tally[end][mode]
			print("ORDER,",end,",",["before","current"][mode],",",schedules,",",",".join(row.values().map(func(n):return str(n))))
			if mode==0:continue
			check(row.repeats==0,"different course on each return")
			if end==4:check(row.episodes==row.distinct,"all short appearances unique")
			if end>=8:check(row.finale_goals==3*schedules,"every sport offers its second objective")
			if end>=12:
				check(row.distinct==12*schedules,"all four courses per sport")
				check(row.all_crew==schedules,"both racing objectives played with and without a partner")
	var legacy={"practice":-1,"receipts":[],"archive":[]}
	check(Rotation.course(legacy,0,true,3)==3,"old partial history")
	if not failures:print("PASS course order / ",schedules," schedules / ",checks," checks")
	quit(int(failures>0))

func schedule(mask: int):
	var m=Match.new()
	m.rng.seed=29127+mask
	var s={"practice":-1,"receipts":[],"archive":[]}
	schedules+=1
	var tables=[]
	for _mode in 2:
		var by_game=[]
		for _sport in 3:
			by_game.append({"finales":[],"duels":[],"all":[],"crew":[],"seen":{},"repeats":0,"same":0,"first":0,"advanced":0,"f_seen":0})
		tables.append(by_game)
	var total=0
	for round_no in range(1,C.MAX_ROUNDS+1):
		for finale in [false,true]:
			if not finale and not (mask&(1<<(round_no-1))):continue
			var sport=m._choose_game(finale)
			total+=1
			for mode in 2:
				var game=tables[mode][sport]
				var role=game.finales if finale else game.duels
				var id=role.size()%4 if mode==0 else Rotation.course(s,sport,finale,role.size())
				if mode==1:
					if game.all.is_empty():check(id==0,"standard introduction")
					if finale:
						if role.size()<4:check(id not in role,"four distinct finales")
						if role.size()==1:check(id/2!=role.front()/2,"switch objective at second finale")
				if sport==2 and finale:
					var crew=C.SHARED_RACES[role.size()%4] if mode==0 else Rotation.share_cars(s,role.size(),id)
					var kind=id/2+2*int(crew)
					if kind not in game.crew:game.crew.append(kind)
				if not game.all.is_empty():
					game.repeats+=int(game.all.back()==id)
					game.same+=int(game.all.back()/2==id/2)
				if game.all.size()<4 and game.seen.has(id):game.first+=1
				game.all.append(id)
				game.seen[id]=true
				role.append(id)
				if id>=2:
					game.advanced=1
					if finale:game.f_seen=1
				if mode==1:
					# Store both the latest dictionary and the compact archive.
					Bills.append(s,{"round":round_no,"game":sport,"finale":finale,"course":id,"proxy":-1,"rig":-1,"total":0,"fee":0,"voided":true,"sides":[[0],[1]],"winners":[0],"rows":[]})
		if round_no in LENGTHS:
			for mode in 2:
				var row=tally[round_no][mode]
				row.episodes+=total
				row.comparisons+=total-3
				for game in tables[mode]:
					row.distinct+=game.seen.size()
					row.repeats+=game.repeats
					row.same_goal+=game.same
					row.advanced+=game.advanced
					row.finale_goals+=game.f_seen
					row.fast_repeat+=game.first
					row.all_crew+=int(game.crew.size()==4)
