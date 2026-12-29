extends SceneTree
const Summary=preload("res://ui/recap.gd")
const Match=preload("res://core/match.gd")
const B=Match.B
const C=Match.C
var problems=0
var checked=0

func check(ok: bool,label: String) -> void:
	checked+=1
	if not ok:
		problems+=1
		printerr("FAIL ",label)

func _initialize() -> void:
	for duo in [false,true]:
		var table=B.book(8 if duo else 4,duo)
		var changing=[[1700,1350,1610,1870],[1890,1550,1775,1890],[1640,1900,1920,1919],[1720,1680,2100,1805]]
		for row in changing:
			for j in row.size():table.accounts[j].cash=row[j]
			B.close_round(table)
		var story=Summary.lead_changes(table,B.standing(table))
		check(story.trail==[-260,-115,1,295] and story.held==3 and not story.shared,"comeback over the strongest other wallet")
		table.accounts[0].cash=2100
		B.close_round(table)
		story=Summary.lead_changes(table,B.standing(table))
		check(story.trail==[170,0,1,295,0] and story.shared,"shared finish shows gap between two leaders")
		for game in 3:
			for variant in 4:
				var model=Match.new()
				model.start(8,duo,12,438252,[],game,variant%2==1,C.NORMAL,variant>=2)
				model._stage("live",model.s.arena.duration)
				for tick in 386:model.tick(C.TICK,[],{})
				model._resolve()
				var s=model.s
				for side in s.settlement.stats.sides:
					var row=Summary._practice_stats(s,side)
					var contest=s.settlement.stats
					var special=s.arena.special
					match game:
						0:check(str(contest.points[side])==row[2],"fighters score together")
						1:
							var miner=contest.order.filter(func(i):return i in s.contest.sides[side]).front()
							var summary=str(contest.points[side]) if special else "%.3f"%(Match.Arena.Mine.depth_milli(s.arena.actors[miner])*0.001)
							check(row[2]==summary,"gold total or best depth")
						2:
							var distance=Match.Arena.Ride.distance_units(s.arena.cars[side])
							check(roundi(float(row[1 if special else 2])*1000)==distance,"thousandths of a lap")
							if special:check(int(row[2])==contest.points[side],"gates are primary")
	var race=Match.new()
	race.start(4,true,12,73411,[],1)
	var s=race.s
	for i in s.arena.actors:
		var miner=s.arena.actors[i]
		miner.z=[5.0,4.99971,5.0,3.0][i]
		miner.score=[4,5,4,3][i]
	race._resolve()
	check(s.settlement.stats.winners==[0] and Summary._practice_stats(s,0)==[0,5,"5.000"],"displayed depth and wall count select the same partner")
	if not problems:print("PASS recap / ",checked," checks")
	quit(int(problems>0))
