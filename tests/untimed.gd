extends SceneTree
## Hold real local decisions long past timeout, complete each match and
## verify that automated seats, network tables and sports keep moving.
const C=preload("res://core/config.gd")
const Room=preload("res://network/room.gd")
const Report=preload("res://core/report.gd")
const Auction=preload("res://core/auction.gd")
var passed=0
var failed=0
var seen={}
var live_seconds=0

func check(ok: bool,detail: String) -> void:
	if ok:passed+=1
	else:
		printerr("FAIL ",detail)
		failed+=1

func _initialize() -> void:
	for count in [1,2,4]:
		for duo in [false,true]:
			simulate(count,duo)
	for phase in ["roll","buy","upgrade","rent","owner","market","sale","bet","brief"]:
		check(seen.has(phase),"human decision "+phase)
	check(live_seconds>200,"sports were actually played")
	special()
	print("PASS untimed " if not failed else "FAIL untimed ",passed," checks / ",seen," / ",live_seconds,"s of arena time")
	quit(int(failed>0))

func special() -> void:
	var room=Room.new()
	room.local_seconds=0
	room.open(8,1,false,C.QUICK,-1)
	room.mode="host"
	room.launch(734)
	var start=room.state.epoch
	check(not room.waits_for_players(),"host ignores local setting")
	room.tick(C.DECISION_SECONDS+0.1)
	check(room.state.epoch>start,"online timer expires")
	room.stop()
	room.open(4,2,false,C.QUICK,-1)
	room.launch(126)
	start=room.state.epoch
	room.tick(900.0)
	room.local_seconds=C.DECISION_SECONDS
	check(room.state.epoch==start and room.state.timer==room.state.duration,"fresh clock when disabling")
	room.tick(room.state.duration+0.1)
	check(room.state.epoch!=start,"timer active again")
	room.stop()
	room.local_seconds=0
	room.launch_lesson()
	check(not room.waits_for_players(),"guided duel keeps its own timing")
	room.stop()
	for game in 3:
		room.launch_drill(game)
		check(not room.waits_for_players(),"drills keep their own timing")
		room.stop()
		room.open(4,2,false,C.QUICK,game)
		room.launch(101)
		check(room.waits_for_players() and not room.start_practice(),"launch press cannot skip the briefing")
		room.tick(60.0)
		check(room.start_practice(),"couch group ready")
		room.tick(C.COUNTDOWN)
		check(room.state.phase=="live" and room.state.timer==C.DURATION[game],"full arena clock")
		room.stop()

func simulate(local: int,duo: bool) -> void:
	var r=Room.new()
	r.local_seconds=0
	r.open(8,local,duo,8,-1)
	r.launch(18811+int(duo)*210+local)
	var s=r.state
	var report=Report.new()
	report.observe(r,true)
	check(report.book.extra_time,"timing gate excludes this run")
	for turn in 3500:
		if s.phase=="finish":break
		var epoch=s.epoch
		if s.phase=="live":
			check(not r.waits_for_players(),"arena never held")
			var before=s.timer
			r.tick(C.TICK)
			check(s.epoch!=epoch or is_equal_approx(s.timer,before-C.TICK),"unchanged first tick")
			for frame in ceili(before/C.TICK)+10:
				if s.epoch!=epoch:break
				r.tick(C.TICK)
			check(s.epoch!=epoch,"arena resolves normally")
			live_seconds+=roundi(before)
			continue
		if not r.waits_for_players():
			r.tick(s.duration+1.0)
			check(s.epoch!=epoch,"timed phase completes "+s.phase)
			continue
		var phase=s.phase
		seen[phase]=seen.get(phase,0)+1
		for t in [5.0,55.0,120.0]:
			r.tick(t)
			if s.epoch!=epoch:break
		if s.epoch!=epoch:
			check(false,"early timeout "+phase)
			break
		check(s.timer>0.0 and s.timer<=C.TICK*1.01,"still waiting for "+phase)
		match phase:
			"brief":check(r.start_practice(),"start after reading the rules")
			"bet","sale","market":
				var members=s.sale.bidders if phase=="sale" else range(s.seats.size())
				var pending=r.seats.filter(func(i):return i in members)
				check(r.snapshot_count()==members.size()-pending.size(),"bots finish independently "+phase)
				for seat in pending:
					if phase=="sale":check(r.choose(seat,epoch,"bid",0,0),"pass auction")
					else:r.game._pick(seat,false)
					r.tick(C.TICK)
					if seat!=pending.back():check(s.epoch==epoch,"wait for every local participant")
			"buy":
				var lot=s.seats[s.actor].pos
				if (not seen.has("sale") or s.round%2==0) and Auction.can_list(s,lot):
					check(r.choose(s.actor,epoch,"list"),"list deed")
				elif not r.choose(s.actor,epoch,"buy"):r.choose(s.actor,epoch,"pass")
			"rent":check(r.choose(s.actor,epoch,"challenge"),"challenge rent")
			_:r.game._pick(s.actor,false)
		if s.epoch==epoch:
			check(false,"stuck after "+phase)
			break
	check(s.phase=="finish","completed board game")
	r.stop()
