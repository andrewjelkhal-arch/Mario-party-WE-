extends SceneTree
const Verdict=preload("res://ui/verdict.gd")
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
	var hud=preload("res://ui/contest.gd")
	check(hud._race_laps(-0.0002)=="0.00 laps","no negative zero at starting line")
	check(hud._race_laps(1.0001)=="1.00 lap","lap grammar")
	check(hud._race_laps(0.9998)=="1.00 lap","clock label uses displayed precision")
	var miner_test={"z":33.0,"finish":-1.0,"score":32}
	check(Verdict.mine_score(miner_test)=="Row 33 • 32 clear","uncleared wall at depth marker")
	miner_test.z=33.0012
	check(Verdict.mine_score(miner_test)=="Row 33.001 • 32 clear","thousandth of a row remains visible")
	miner_test.finish=32.4503
	check(Verdict.mine_score(miner_test)=="Gem in 32.45 s","completed runs show a time")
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
				var info=model.s.contest.duplicate(true)
				var hazard=[["wind","safe"],["unsafe","lock"],["crate","van"]][game][variant%2]
				var tips=hud.cues(info)
				check(tips.size()==3 and tips[1][0]==hazard,"brief each course hazard")
				var goal=hud.brief_goal(info,duo)
				var objectives=[["points","ring"],["gem","gold"],["bell","gates"]]
				check(objectives[game][1 if info.special else 0] in goal.to_lower(),"brief the active scoring rule")
				if game==2:check((tips[2][0]=="swap")==(info.sides.front().size()>1),"only crews swap")
				info.sides=[[0],[1]]
				info.rig=1
				tips=hud.cues(info)
				check(tips[1][0]==hazard and tips[2]==["rig",C.perk(game,info.twist,info.special,true)],"owner perk keeps hazard visible")
				if game==1 and info.special:check("Star" in tips[0][1] and "Gem" in tips[0][1],"retain both pay dirt bonuses")
				model._stage("live",model.s.arena.duration)
				for tick in 386:model.tick(C.TICK,[],{})
				model._resolve()
				var s=model.s
				check(not Verdict.reason(s).is_empty(),"explain every outcome")
				for side in s.settlement.stats.sides:
					var row=Summary._practice_stats(s,side)
					var contest=s.settlement.stats
					var special=s.arena.special
					match game:
						0:check(str(contest.points[side])==row[2],"fighters score together")
						1:
							var miner=contest.order.filter(func(i):return i in s.contest.sides[side]).front()
							if special:
								check(row[2]==str(contest.points[side]),"gold total")
							else:
								var shown=roundi(row[2].trim_prefix("Row ").to_float()*1000)
								check(row[2].begins_with("Row ") and shown==Match.Arena.Mine.depth_milli(s.arena.actors[miner]),"best depth")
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
	check(s.settlement.stats.winners==[0] and Summary._practice_stats(s,0)==[0,5,"Row 5"],"displayed depth and wall count select the same partner")
	check(Verdict.reason(s).contains("5 walls to 4"),"explain same-depth win")
	for mode in [0,1,2]:
		for special in [true,false]:
			var event=Match.new()
			event.start(4,true,12,284391,[],mode,false,C.NORMAL,special)
			var world=event.s
			var a=world.arena
			for i in 4:
				var person=a.actors[i]
				if mode==1:
					person.z=[33.0,40.0,29.0,39.0][i]
					person.score=mini(int(person.z),39)
					person.gold=[40,47,57,38][i]
					if i==1:person.finish=36.67
			if mode==2:
				for i in 2:a.cars[i].dist=[3.0,3.00067][i]
			event._resolve()
			var line=Verdict.reason(world)
			match mode:
				0:check(line.contains("Equal scores"),"shared knockout and ring finish")
				1:
					if special:
						check(line.contains(world.seats[1].name) and line.contains("+8") and line.contains("by 8 gold") and world.settlement.winner==1,"the team that ends Pay Dirt can still lose")
					else:check(line.contains("36.67") and world.settlement.winner==0,"gem crossing ends the race")
				2:
					check(line.contains("0.001 of a lap") and line.contains("Equal gates")==special,"explain gate tiebreak by distance")
	if not problems:print("PASS recap / ",checked," checks")
	quit(int(problems>0))
