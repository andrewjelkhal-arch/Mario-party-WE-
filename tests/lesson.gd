extends SceneTree
## Compare every legal guided wager to an actual duel receipt. Check
## repeat previews and locked orders, including a pass and a dead heat.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Lesson=preload("res://core/lesson.gd")
const Orders=preload("res://ui/orders.gd")
var checked=0
var errors=0
var finish_count=0

func check(ok: bool,what: String) -> void:
	checked+=1
	if not ok:
		errors+=1
		if errors<10:printerr("FAIL ",what)

func table(route: String):
	var game=Lesson.new()
	game.teach("challenger" if route=="challenge" else "landlord")
	var s=game.s
	check(game.decide(0,s.epoch,route),"choice "+route)
	for j in 6:
		if s.phase=="bet":break
		game.tick(C.DECISION_SECONDS,[0],{})
	check(s.phase=="bet" and s.bets.size()==3 and s.market_open,"market ready")
	return game

func settle(route: String,pick: int,value: int,winner: int) -> void:
	var game=table(route)
	var s=game.s
	var before=s.duplicate(true)
	var random_state=game.rng.state
	var preview=game.forecast(pick,value)
	check(preview.size()==3,"two results and tie")
	if preview.is_empty():return
	check(preview==game.forecast(pick,value),"repeat preview")
	check(s==before and game.rng.state==random_state,"preview left table and dice untouched")
	var line=preview[winner]
	check(line.winner==winner,"row order")
	check(line.rent+line.bet+line.cut==line.total,"column sum")
	check(game.decide(0,s.epoch,"bet",pick,value),"lock precisely that stake")
	check(game.forecast(0,C.START_CASH)==preview,"committed stake wins over draft")
	game.tick(C.DECISION_SECONDS,[0],{})
	check(s.phase=="brief" and game.forecast(pick,value).is_empty(),"close betting")
	for k in 2:
		var i=s.contest.sides[k][0]
		s.arena.actors[i].score=int(winner==k)
	game._resolve()
	var result=s.settlement
	var deal=result.deals[0]
	check(result.tie==(winner==-1) and (result.tie or result.winner==winner),"requested result")
	check(line.bet==result.pool.net[0],"bet")
	check(line.rent==deal.amount*(1 if deal.owner==0 else -1),"rent")
	check(line.cut==result.pool.hosts.get(0,0),"house")
	check(line.total==B.worth(s,0)-C.START_CASH,"net change")
	finish_count+=1

func _initialize() -> void:
	for route in ["challenge","rig","cut"]:
		var g=table(route)
		var s=g.s
		var orders=Orders.new()
		orders.reset(s,[0])
		check(g.forecast(0,C.START_CASH).is_empty(),"reject overdraw")
		for winner in [-1,0,1]:
			settle(route,-1,0,winner)
		var previous=[]
		for side in 2:
			if not B.can_back(s,s.contest.sides,0,side):continue
			orders.picks[0]=side
			for stake in orders.values(s,0):
				var rows=g.forecast(side,stake)
				check(rows!=previous,"new ticket recalculates the table")
				previous=rows
				for winner in [-1,0,1]:settle(route,side,stake,winner)
	print("PASS lesson" if not errors else "FAIL lesson"," / ",checked," checks / ",finish_count," guided receipts")
	quit(int(errors!=0))
