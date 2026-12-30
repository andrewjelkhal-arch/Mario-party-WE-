extends SceneTree
## Deterministic screen inspection with no debug endpoints in the shipped game.
const Game=preload("res://main.tscn")
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Match=preload("res://core/match.gd")
var args=OS.get_cmdline_user_args()
var app
var count=8
var locals=1
var duo=false
var game_id=-1

func _initialize():
	call_deferred("paint")

func setup(mode: String):
	app.room.stop()
	app.goto("home")
	# Scripted seats for inspecting four-way layouts even without USB pads.
	app.locals=locals
	app.devices=[-2,-1,0,1].slice(0,locals)
	app.count=count
	app.duo=duo
	app.practice=-1
	app.online=false
	app.message_time=0.0
	for key in ["contrast","large","dig_toggle"]:app.prefs[key]=mode.begins_with("easy")
	mode=mode.trim_prefix("easy")
	app.prefs.decision_seconds=0 if mode.begins_with("untimed") else 60 if app.prefs.large else C.DECISION_SECONDS
	app.room.local_seconds=app.prefs.decision_seconds
	mode=mode.trim_prefix("untimed")
	app.surface.select_mode(2 if mode.begins_with("touch") else 1 if mode.begins_with("mouse") else 0)
	mode=mode.trim_prefix("touch").trim_prefix("mouse")
	if mode.begins_with("remap"):
		mode=mode.trim_prefix("remap")
		app.pad.bindings[0]=[KEY_PAGEUP,KEY_PAGEDOWN,KEY_A,KEY_D,KEY_HOME,KEY_SPACE]
		app.pad.bindings[1]=[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_ENTER,KEY_INSERT]
	else:app.pad.reset()
	var consent=mode=="consent"
	if consent:mode="debt_offer"
	var tray=mode.begins_with("tray")
	mode=mode.trim_prefix("tray")
	var sending=mode.begins_with("sending")
	mode=mode.trim_prefix("sending")
	var wanted=-1
	if mode.begins_with("event"):
		wanted=int(mode.trim_prefix("event"))
		mode="card_event"
	var cast=[]
	if mode.begins_with("pair"):
		cast=[int(mode[4]),int(mode[5])]
		mode="duel"
	app.saves.damage={}
	if mode in ["continue","saves","replace","recovered","damaged"]:
		app.saves.slots={"auto":{"when":"2026-12-29 09:15","round":9,"rounds":12,"count":8,"locals":1,"duo":false,"phase":"live","skill":1,"game":2},
			"manual":{"when":"2026-12-28 15:20","round":3,"rounds":8,"count":6,"locals":4,"duo":true,"phase":"roll","skill":2,"game":-1}}
		if mode in ["recovered","damaged"]:
			app.saves.slots.erase("manual")
			if mode=="damaged":app.saves.slots.clear()
			app.saves.damage={"auto":true,"manual":true}
		app.ui.focus="continue"
		if mode!="continue":app.activate("continue")
		if mode=="replace":app.activate("read_manual")
		return
	app.saves.slots={}
	if mode in ["archive","home_full"]:
		if mode=="home_full":app.reports=[{},{}]
		app.last_clips=[{},{},{}]
		app.ui.focus="previous_match"
		return
	if mode=="access":
		app.goto("settings")
		app.activate("access")
		return
	if mode in ["kept","racks","racks8","racks4","racks1","unkeep","remember"]:
		var n={"racks":16,"racks8":8,"racks4":4,"racks1":1}.get(mode,3)
		var clips=preload("res://../tests/replay_set.gd").plays(0,n)
		var shelf=app.library.shelf
		shelf.folder="fixture"
		shelf.entries=[]
		var start=mini(8,n/2) if mode.begins_with("racks") else 0
		if mode!="remember":
			for clip in clips.slice(start):shelf.entries.append({"clip":clip})
		app.last_clips=clips.slice(0,mini(8,n))
		app.activate("previous_match")
		if mode.begins_with("racks"):app.activate("browse_cut")
		elif mode=="unkeep":app.activate("keep_cut")
		else:app._seek(app.reel.clip.moment.moment_at)
		return
	if mode=="quick":
		app.activate("quick")
		return
	if mode=="studying":
		mode="brief"
	if mode=="home" or mode=="parked":
		app.prefs.motion=mode=="parked"
		app.ui.opening_age=0.0
		return
	if mode.begins_with("trial"):
		var k=clampi(int(args[6]) if args.size()>6 else 0,0,11)
		app.goto("arcade","game0")
		app.practice_book.drills=[1,3,0]
		app.practice_book.scores.fill(-1)
		if mode=="trialarcade":return
		if mode=="trialresume":
			app.activate("drill0")
			return
		app.activate("challenges")
		app.trial_choice=k
		if mode=="trialempty":return
		for j in 12:
			if j%4!=3:app.practice_book.scores[j]=C.TRIAL_TARGETS[j][j%4]
		if mode=="trialmenu":return
		app.activate("trial_start")
		var state=app.room.state
		var target=mode.trim_prefix("trial")
		if target=="pause":
			app.show_menu("pause")
			return
		var live_ticks=0
		var max_frames=int(args[7]) if args.size()>7 else 390
		var controls={}
		var step=[6,6,6,8,6,6,6,6,6,6,6,11][k]
		var idle=target=="idle"
		if idle:target="finish"
		for _frame in 5400:
			if state.phase=="finish":break
			if state.phase==target and ((target=="live" and live_ticks>=max_frames) or (target=="brief" and app.room.practice_skip()) or target not in ["brief","live"]):break
			if state.phase=="live":
				if live_ticks%step==0 and not idle:controls[0]=preload("res://../tests/trial_paths.gd").skilled(state.arena,k,live_ticks)
				live_ticks+=1
				app.trial.note_input(controls)
			elif app.room.practice_skip():app.activate("practice_ready")
			app.room.tick(C.TICK,controls)
			app._sync()
		return
	if mode.begins_with("drill"):
		app.goto("arcade")
		app.activate("drill"+str(game_id))
		var s=app.room.state
		var d=s.drill
		var part=int(mode[5]) if mode.length()>5 else 0
		d.part=part
		d.earned=part
		if mode.begins_with("drill"+str(part)):
			app.activate("drill_go")
			d.release=false
			var frame=int(args[7]) if args.size()>7 else 0
			for t in frame:
				var dir=Vector2.RIGHT if part==1 and game_id==2 else Vector2.ZERO
				app.room.tick(C.TICK,{0:{"dir":dir,"a":false,"b":false}})
			if mode.ends_with("pause"):app.show_menu("pause")
			if mode.ends_with("clear"):
				d.earned+=1
				d.state="done" if d.earned==app.room.game.COUNT else "pass"
				app.room.game._stage("brief",C.BRIEF_SECONDS)
			if mode.ends_with("miss"):
				d.state="miss"
				d.reason="Try your counter a little later. Wait for the gold arc."
				app.room.game._stage("brief",C.BRIEF_SECONDS)
		app._sync()
		return
	if mode.begins_with("lesson"):
		app.activate("learn")
		var data=app.room.state
		var target=mode.trim_prefix("lesson")
		for k in 5700:
			if data.phase==target or data.phase=="finish":
				break
			if data.actor==0 and data.phase in app.PRIMARY:
				var cmd=app.PRIMARY[data.phase]
				if data.phase=="owner" and game_id==0: cmd="rig"
				if data.phase=="buy" and game_id==1: cmd="pass"
				app._respond(cmd)
			elif data.phase=="bet":
				app.activate("order0_4")
			elif data.phase=="brief":
				app.activate("lesson_ready")
			app._physics_process(C.TICK)
		return
	if mode in ["reference","betguide","gameguide"]:
		app.goto("guide")
		app.guide_page={"reference":3,"betguide":1,"gameguide":2}[mode]
		return
	if mode in ["keys","bind"]:
		app.goto("settings")
		app.activate("bindings")
		if mode=="bind":app.activate("map05")
		return
	if mode in ["keypad","keyhidden","keyweb"]:
		app.goto("join","paste")
		app.activate("keypad")
		app.keypad.browser=mode=="keyweb"
		app.keypad.draft="A1F7" if mode=="keyweb" else "192.168.0.23#A1F7903C"
		app.prefs.hide_key=mode=="keyhidden"
		return
	if mode=="invited":
		app.guest_only=true
		app.open_invitation("ABCD1234")
		return
	if mode.begins_with("plan"):
		app.rounds=int(mode.trim_prefix("plan"))
		app.goto("setup")
		return
	if mode in ["settings","guide","setup","arcade","join"]:
		app.goto(mode)
		return
	if mode.begins_with("solo"):
		app.practice=game_id
		app.course_choice=int(mode.trim_prefix("solo")) if mode!="solo" else 0
		app.goto("setup")
		return
	var duel_mode=mode.contains("house_")
	app.room.open(count,locals,duo,12,-1 if duel_mode else game_id,false)
	app.goto("lobby")
	if mode.begins_with("star") and mode.length()==5 and mode[4] in "01234567":
		app.room._face(0,int(mode[4]))
		app._sync()
		return
	if mode.begins_with("length"):
		app.activate("rules")
		app.activate("rule_rounds"+mode.trim_prefix("length"))
		return
	if mode=="rules" or mode=="multirules":
		app.activate("rules")
		if mode=="multirules":
			app.activate("rule_arena2")
			app.activate("rule_combined")
		return
	if mode in ["controls","lineup"]:
		app.activate("controls")
		if mode=="lineup":app.activate("lineup")
		return
	if mode=="seating":
		app.activate("arrange")
		app.activate("slot1")
		return
	if mode in ["lobby","courselobby"]:
		app.room.lobby.twist=mode=="courselobby"
		app.room.lobby.special=mode=="courselobby"
		return
	if mode=="guest-course":
		app.room.lobby.twist=true
		app.room.lobby.special=true
		mode="guest-ready"
	if mode in ["private-ready","start-check","guest-ready"]:
		app.room.mode="host"
		app.room.endpoint="ws://127.0.0.1/room"
		app.room.pin="ABCD1234"
		for j in range(locals,count-1):
			var row=app.room.lobby.players[j]
			row.group=j+2
			row.slot=0
			row.online=j!=count-2
			row.ready=row.online and j%2==1
		if mode=="start-check": app.activate("launch")
		if mode=="guest-ready":
			app.room.mode="client"
			app.room.group=3
			app.room.lobby.players[0].group=3
			app.room.lobby.players[1].group=1
			app.room.rtt=42
			app.ui.focus="ready"
		return
	if mode in ["routes","private","loopback","sharing","masked","showlink","unshare"]:
		app.can_share=true
		app.room.mode="host"
		app.room.addresses=["192.168.100.111","10.100.0.5"] if mode!="loopback" else ["127.0.0.1"]
		app.room.address=app.room.addresses[0]
		app.room.pin="ABCD1234"
		app.room.invite=app.room.address+":26142#"+app.room.pin
		app.prefs.hide_key=mode in ["private","masked"]
		if mode in ["sharing","masked","showlink","unshare"]:
			if mode!="sharing":
				var demo=app.Link.new()
				demo.previous=app.room.pin
				demo.started=true
				demo.origin="http://192.168.100.111:42886"
				app.room.web_link=demo
				if mode=="showlink" and FileAccess.file_exists("res://../build/qr-sample.json"):
					demo.serial=1
					demo._handle(app.room,FileAccess.get_file_as_string("res://../build/qr-sample.json"))
			app.activate("share")
			if mode=="unshare":app.activate("end_link")
		return
	if mode.begins_with("new"):
		app.room.lobby.special=true
		mode=mode.trim_prefix("new")
	if mode.begins_with("alt"):
		app.room.lobby.twist=true
		mode=mode.trim_prefix("alt")
	app.room.launch(7777)
	var m=app.room.game
	var s=m.s
	var final_hold=mode.begins_with("late_")
	mode=mode.trim_prefix("late_")
	if mode in ["first_offer","hold","waiting","waitbook","priority","given","handoff","acting"]:
		m.seated=range(count)
		preload("res://../tests/held.gd").prepare(m)
		if final_hold:
			s.round=11
			s.seats[7].pos=9
			m._land()
		if mode not in ["first_offer","handoff"]:
			m.decide(s.actor,s.epoch,"challenge")
		if mode in ["waiting","waitbook","priority","given"]:
			m.tick(s.duration,m.seated,{})
			if mode=="priority":
				s.seats[s.turn].pos=13
				m._land()
			if mode=="given":
				s.lots[13].owner=4
				m._advance()
		app.goto("match")
		if mode=="waitbook":app.activate("claims")
		return
	if not cast.is_empty():
		var unused=range(8).filter(func(i):return i not in cast)
		for i in count:
			var face=cast[0] if i==2 else (cast[1] if i==0 else unused.pop_front())
			s.seats[i].face=face
			s.seats[i].name=C.CAST[face]
	if mode in ["summary","trend","reports","shelf","finalboard","ledger","wallet","early_book"]:
		app.goto("match")
		var seconds=0.0
		app.session.id=-1
		while true:
			app.session.clock_override=seconds
			app.session.observe(app.room,true)
			if s.phase=="finish":
				break
			var dt=C.TICK if s.phase=="live" else 0.1
			m.tick(dt,[],{})
			seconds+=dt
		app._sync()
		if mode=="finalboard":return
		if mode=="summary":app.show_menu("summary")
		elif mode in ["ledger","wallet","early_book"]:
			app.show_menu("details")
			if mode!="wallet":app.activate("ledger")
			if mode=="early_book":app.activate("oldest")
		elif mode in ["reports","shelf"]:
			app.room.stop()
			app.goto("home","recent_reports")
			if mode=="reports":app.activate("recent_reports")
		else:app.activate("trend")
		return
	if duel_mode:
		mode=mode.trim_prefix("house_")
		s.turn=count-1
		s.seats[s.turn].pos=1
		B.buy(s,0,1)
		m._land()
		m._challenge()
		s.contract.game=game_id
		s.contract.course=int(app.room.lobby.twist)+int(app.room.lobby.special)*2
		if mode!="owner":m._duel(true)
		if mode not in ["owner","bet"]:
			for i in count:m._pick(i,true)
			m._brief()
	if game_id<0:
		if mode!="start":
			for i in count:
				s.seats[i].pos=[27,3,7,10,14,18,21,24][i]
				B.buy(s,i,i*4+1)
				B.buy(s,i,i*4+2)
				for j in (i%4):
					B.upgrade(s,i,i*4+1,true)
			s.round=5
		match mode:
			"tie","draw":
				s.round=s.rounds
				s.contest={"finale":true}
				for who in s.accounts.size():
					var i=B.holder(s,who)
					s.accounts[who].cash+=3600-B.worth(s,i)
					if mode=="draw" and who>1: s.accounts[who].cash-=400+who
				m._after_game()
			"set_permit","first_deed","block","block_notice","two_notice","many_notice","tower_notice","deed_rolled","host_site":
				s.round=C.PERMIT_ROUNDS.front()
				s.lots[3].owner=-1
				s.seats[0].pos=3
				if mode=="first_deed":
					s.lots[1].owner=-1
					s.lots[2].owner=-1
					s.seats[0].pos=31
				if mode=="host_site":
					for lot in s.lots:lot.level=0
				m._turn()
				if mode in ["block","block_notice","two_notice","many_notice","tower_notice"]:
					if mode=="block_notice":s.seats[1].pos=4
					if mode=="tower_notice":
						s.seats[0].pos=1
						s.lots[1].level=2
					if mode in ["two_notice","many_notice"]:
						for i in range(1,2 if mode=="two_notice" else count):s.seats[i].pos=3
					m._land()
					if mode!="block":
						m.decide(0,s.epoch,"upgrade" if mode=="tower_notice" else "buy")
						s.timer-=0.46
				if mode=="deed_rolled":
					m.decide(0,s.epoch,"build",s.projects[0])
					s.timer-=0.5
			"traffic":
				s.round=C.TRAFFIC_PERMIT_FROM
				s.lots[3].owner=1
				for i in range(1,6):s.seats[i].pos=20
				m._turn()
			"permit","built":
				s.round=C.PERMIT_ROUNDS[0]
				B.buy(s,0,3)
				s.seats[1].pos=31
				m._turn()
				if mode=="built":
					m.decide(0,s.epoch,"build",s.projects[0])
					s.timer-=0.5
			"buy","rent","upgrade","owner":
				if mode=="upgrade":
					s.seats[0].pos=1
				if mode=="rent":
					s.seats[0].pos=13
				if mode=="owner":
					s.turn=2
					s.seats[2].pos=1
				m._land()
				if mode=="owner":
					m._challenge()
			"gather","visitors","crowds","locate","duet","gathering":
				for i in count:
					s.seats[i].pos=[16,16,16,8,8,8,25,25][i] if mode=="crowds" else 25 if mode=="visitors" else 0
					if mode=="duet":s.seats[i].pos=[14,14,4,4,10,10,25,25][i]
					if mode=="locate":s.seats[i].pos=[3,14,14,14,14,14,17,17][i]
				if mode=="gathering":
					m._roll()
					s.timer-=C.MOVE_START+0.03
			"dense":
				for i in count:
					for j in range(i*4+1,i*4+4):
						s.lots[j].owner=i
						s.lots[j].level=C.MAX_LEVEL
				s.seats[0].pos=17
				s.round=12
			"lease","city_debut","lease_owner":
				s.round=C.GUARANTEE_ROUND if mode=="lease" else C.GUARANTEE_ROUND+1
				s.duels=int(mode!="lease")
				s.number=s.seats.size()-1
				m._turn()
				m._advance()
				if mode=="lease_owner":m.tick(s.timer,m.seated,{})
			"queued":
				s.spotlight=true
				s.seats[0].pos=13
				m._land()
				m._challenge()
			"news":m._event()
			"card_event","scuttled","sold_permit","bill_debt","paid_event","inspect_event":
				s.turn=0
				s.seats[0].pos=4
				if mode in ["scuttled","sold_permit"]:
					for lot in s.lots:lot.owner=-1
					wanted=5 if mode=="scuttled" else 7
				if mode in ["bill_debt","inspect_event"]:
					s.accounts[0].cash=0
					s.accounts[0].debt=105
					wanted=2
				if mode=="paid_event":
					s.from=31
					s.die=5
					s.passed=true
					wanted=1
				app.inspection.phase(s,2.93,true)
				m.deck=[wanted]
				if mode=="paid_event":m._arrive()
				else:m._event()
				s.timer-=0.88
			"split_forecast","missed_forecast","market_skip","first_toss","still_market","book_market","payday","relief","home_turf":
				s.turn=0
				s.seats[0].pos=16
				if mode=="payday":
					s.from=31
					s.die=1
					s.passed=true
					m._arrive()
				elif mode=="relief":
					s.seats[0].pos=24
					m._land()
				elif mode=="home_turf":
					s.seats[0].pos=1
					s.lots[1].level=C.MAX_LEVEL
					m._land()
				else:
					m._land()
					s.market.erase("rival")
					for j in count:m.decide(j,s.epoch,"prop",j%2 if mode in ["split_forecast","still_market","first_toss","book_market"] else 1 if mode=="missed_forecast" else -1)
					if s.phase=="market":m._market_result()
				s.timer-=0.28 if mode in ["first_toss","still_market"] else 0.85
				app.prefs.motion=mode=="still_market"
			"move":
				m._roll()
				s.timer-=C.MOVE_START*0.82
			"market":
				m._civic(16)
				s.market.erase("rival")
			"rolloff","rollwin","rolltie","rollrival","rolltoss","rollbook","rollpass","rollmax","rollledger":
				s.turn=0
				s.seats[0].pos=16
				m._land()
				for i in count:
					if mode in ["rolloff","rollmax"] and i<locals:continue
					m.decide(i,s.epoch,"prop",-1 if mode=="rollpass" else 0 if mode=="rollmax" else i%2)
				if mode not in ["rolloff","rollmax"]:
					s.market.dice=[4,6,5,4] if mode=="rollwin" else [1,6,2,5] if mode in ["rolltie","rollledger"] else [3,5,6,6]
					m._close_forecast()
					s.timer-=0.24 if mode=="rolltoss" else 1.02
			"housewin","debt_offer","funded","book","cutfloor","betrayal":
				if mode=="book":
					m._finale(0)
				else:
					s.turn=mini(2,count-1)
					s.seats[s.turn].pos=1
					m._land()
					m._challenge()
					m._duel(false)
					if mode=="debt_offer":B.account(s,0).cash=5
					if mode=="betrayal":s.seats[1].slush=0
				for seat in count:
					if seat<locals or mode=="cutfloor":continue
					var choice=B.side_of(s.contest.sides,seat)
					if choice<0:choice=seat%2
					var money=mini(B.ceiling(s,s.contest.sides,seat,choice),[100,10,250,60,40,120,50,200][seat])
					m.decide(seat,s.epoch,"bet",choice,money)
				if mode=="funded":m.decide(0,s.epoch,"bet",1,150)
			"duel","bet","brief","countdown","live","result","finish","cut_end","rig_end","short_cash","dodge":
				if mode in ["duel","cut_end","rig_end","short_cash","dodge"]:
					s.turn=2
					s.seats[2].pos=1
					m._land()
					m._challenge()
					m._duel(mode!="cut_end")
					if mode=="short_cash": B.account(s,2).cash=10
				else:
					m._finale()
				if mode not in ["bet","duel"]:
					for i in count:
						m._pick(i,true)
					m._brief()
					if mode in ["rig_end","cut_end","dodge","short_cash"]:
						m._stage("live",s.arena.duration)
						if mode=="dodge":
							s.contract.bounty=true
						if mode in ["dodge","short_cash","rig_end"]:
							# Only the winner is staged. Actual settlement code produces the receipt.
							var victor=2 if mode=="dodge" else 0
							var winner=s.arena.actors[victor]
							winner.score=207 if s.arena.game==0 else 38
							if s.arena.game==1: winner.z=38
							if s.arena.game==2: s.arena.cars[winner.side].dist=5.1
							m._resolve()
						else:
							while s.phase=="live":m.tick(C.TICK,[],{})
						s.timer-=1.6
				else:
					for i in range(locals,count):
						m._pick(i,true)
			"sale","hammer","selling":
				s.turn=0 if mode=="selling" else count-1
				s.seats[s.turn].pos=3
				m.seated=app.room.seats
				m._land()
				m.decide(s.turn,s.epoch,"list")
				for i in s.sale.bidders:
					if i>=locals or mode=="hammer": m.decide(i,s.epoch,"bid",0,140+i*10)
				if mode=="hammer":m._hammer()
				s.timer-=1
			"refunds","refund_bill":
				m._finale(0)
				for i in count:
					m.decide(i,s.epoch,"bet",B.side_of(s.contest.sides,i),10 if i==0 else 100)
				m._brief()
				for i in count:s.arena.actors[i].score=(count-i)*10
				m._resolve()
			"claims","closing_bets","bill","rent_items":
				for i in range(1,count):
					if B.same(s,0,i): continue
					s.overflow.append({"guest":i,"owner":0,"lot":1,"amount":76+i*9,"bounty":i%2==0})
				if mode!="claims":
					m._finale(0)
					for i in range(locals if mode=="closing_bets" else 0,count):m._pick(i,true)
				if mode in ["bill","rent_items"]:
					m._brief()
					for i in count: s.arena.actors[i].score=(count-i)*10
					m._resolve()
			"stalemate","level":
				if mode=="stalemate":
					s.turn=2
					s.seats[2].pos=1
					m._land()
					m._challenge()
					m._duel(false)
				else:
					m._finale(1)
				for i in count: m._pick(i,true)
				m._brief()
				m._resolve()
				s.timer-=1.1
			"notice":m._civic(8)
	if mode in ["calls","fast_call","fast_run","call_result","mixed","both_call","progress_call","cheer_call"]:
		var left=count-2 if mode in ["calls","call_result","fast_call","fast_run"] else 0
		var right=1 if mode=="both_call" else count-1
		m._prepare(game_id,[[left],[right]],false,right,-1,[],0,1)
		if mode in ["fast_call","fast_run"]:s.practice=-1
		m._stage("live",s.arena.duration)
		for k in (840 if mode=="call_result" else 614 if mode in ["progress_call","fast_run"] else 244):
			m.tick(C.TICK,[],{})
			if k==201:
				for j in locals:
					if mode=="call_result" or j==1: m.decide(j,s.epoch,"call",j%2,0)
		app.goto("match")
		if mode in ["fast_call","fast_run"]:app.activate("watch_speed")
		if mode=="cheer_call":
			for k in 3:app.room.table.bubbles[k]={"code":k,"start":app.room.ticks-k}
		return
	if mode in ["reel","shot","cutend","farshot"]:
		m._stage("live",s.arena.duration)
		app.goto("match")
		while s.phase=="live":
			m.tick(C.TICK,[],{})
			app._sync()
		m._after_game()
		app._sync()
		app._watch(0)
		app.reel.wide=mode=="farshot"
		var at=app.reel.clip.moment.moment_at+(-0.207 if mode=="reel" else 0.143)
		if mode=="cutend":at=app.reel.clip.end
		app._seek(at)
		if mode!="cutend":
			app.reel.paused=false
			app.reel.hold=0.0
		else:app.ui.focus="replay_cut"
		return
	if mode=="charge" or mode.begins_with("impact"):
		m._stage("live",s.arena.duration)
		s.arena.t=6.61
		s.timer-=s.arena.t
		var first=s.arena.actors[0]
		first.p=Vector2(-1.7,0)
		first.face=Vector2.RIGHT
		first.charge=0.13
		first.cd=0.785
		s.arena.actors[1].p=Vector2(0.83,-0.6)
		if count>=4: s.arena.actors[2].out=1.0
		if mode.begins_with("impact"):
			var n=int(mode.trim_prefix("impact"))
			for j in n:m.tick(C.TICK,range(count),{})
	if mode in ["gem","seams","lode","breakout","rockfall","dash","arrival"]:
		m._stage("live",s.arena.duration)
		for k in 315:m.tick(C.TICK,[],{})
		for user in locals:
			var avatar=s.arena.actors[user]
			avatar.z=39.83
			if mode=="seams":avatar.z=[6.0,15.0,30.0,38.0][user]
			if mode=="lode":avatar.z=[38.25,38.53,38.76,38.99][user]
			if mode=="breakout":avatar.z=[39.02,39.13,39.26,39.40][user]
			if mode=="dash":avatar.z=[39.51,39.68,39.83,39.96][user]
			if mode=="rockfall":
				s.arena.t=6.32
				avatar.z=[39.32,39.49,39.52,39.96][user]
			if mode=="arrival":avatar.z=39.98
			if mode not in ["gem","seams"]:
				avatar.lane=[2,0,1,2][user]
				avatar.x=float(avatar.lane)
				avatar.boom=0.0
				avatar.last_hit=-1.0
			avatar.score=floori(avatar.z)
			avatar.rock=-1
			avatar.hp=[0,0,0]
	if mode=="gate":
		s.contest.twist=true
		s.arena.twist=true
		preload("res://arenas/mine.gd").alternate(s.arena)
		m._stage("live",s.arena.duration)
		for k in 315:m.tick(C.TICK,[],{})
		for user in locals:
			var avatar=s.arena.actors[user]
			avatar.z=6
			avatar.rock=5
			avatar.hp=[8,8,8]
			avatar.hp[preload("res://arenas/mine.gd").opening(s.arena,5)]=0
	if mode in ["air","impact","braced"]:
		m._prepare(0,[[0],[1]],false,1,-1,[],0,1)
		m._brief()
		m._stage("live",s.arena.duration)
		s.arena.t=10.0
		s.arena.actors[1].p=Vector2.RIGHT*9.0
		s.arena.actors[0].p=Vector2.LEFT*3.4
		var idle={"dir":Vector2.ZERO,"a":false,"b":false}
		for k in (25 if mode=="air" else 57 if mode=="impact" else 75):
			m.tick(C.TICK,[0,1],{0:{"dir":Vector2.ZERO,"a":false,"b":k==55 and mode=="braced"},1:idle})
	if mode in ["shields","knockouts"]:
		m._stage("live",s.arena.duration)
		s.arena.t=6.5
		s.timer=s.arena.duration-6.5
		for j in count:
			var f=s.arena.actors[j]
			f.p=Vector2((j%4-1.5)*2.87,(-1 if j>=4 else 1)*1.83)
			f.face=Vector2.DOWN.rotated(j%3*0.63-0.63)
			if mode=="shields":
				if j%4==0:f.safe=0.73
				if j%4==1:f.guard=0.33
				if j%4==3:
					f.cd=m.Arena.Roof.SWING-0.085
					f.charge=m.Arena.Roof.WINDUP-0.085
			elif j in [0,3,6]:
				f.out=0.23+j*0.16
				f.p=Vector2.LEFT.rotated(j*0.7)*10
				f.hit_by=-1 if j==3 else (j+1)%count
	if mode in ["countdown","live","result","finish"]:
		m._stage("countdown",C.COUNTDOWN)
		if mode!="countdown":
			m._stage("live",s.arena.duration)
			var live_frames=int(args[7]) if args.size()>7 else 300
			for k in (live_frames if mode=="live" else 3600):
				if s.phase!="live":
					break
				m.tick(C.TICK,[],{})
			if mode=="finish":
				s.round=s.rounds
				m._after_game()
	if args.size()>6: s.round=int(args[6])
	app.goto("match")
	if sending:
		app.room.mode="client"
		app.room.rtt=230
		app._respond({"permit":"build","block":"pass","buy":"buy","owner":"rig","upgrade":"upgrade","rent":"challenge","start":"roll"}[mode])
	if mode=="rollbook":app.inspection.pinned=16
	if mode=="rollledger":
		app.show_menu("details")
		app.activate("ledger")
	if mode=="react" or tray:
		app.activate("cheer")
	elif mode=="cheers":
		app._cheer(0,2)
		app._cheer(1,3)
		app.room.ticks=20
	elif mode=="players":
		# No sockets or personal data in presentation test scenes.
		for j in range(locals,count):
			app.room.lobby.players[j].group=2+(j-locals)/2
			app.room.lobby.players[j].online=true
		app.room.mode="host"
		app.room.table.reports[4]=[2]
		app.show_menu("players")
	elif mode=="book_market":
		app.inspection.pinned=16
	elif mode=="inspect_event":
		app.inspection.pinned=14
	elif mode=="inspect":
		app.inspection.pinned=15
	elif mode=="transfer":
		app.t=2.92
		s.turn=0
		s.seats[0].pos=13
		m._land()
		m._pay()
		app._sync()
	elif mode=="closing":
		app.t=2.92
		s.turn=7
		s.seats[7].pos=31
		m._land()
		m.decide(7,s.epoch,"buy")
		app._sync()
	if mode in ["gather","visitors"]:
		app._sync()
		app.inspection.pinned=s.seats[0].pos
	elif mode=="locate":
		app.ui.use_mouse=false
		app.ui.focus="sheet4"
	if mode=="betrayal":app.orders.select(s,1,0)
	if consent:app.orders.act(app.room,0,4)
	if mode in ["bill","rent_items","refund_bill"]:app.activate("receipts")
	if mode=="rent_items":app.activate("bill_items")
	if mode=="claims":app.activate("claims")
	if mode in ["pause","details","leave"]:
		app.show_menu(mode)
	elif mode in ["rich","tail","three_lots"]:
		for j in C.SPACES:
			if j%4==0 or (mode=="three_lots" and j>=4):continue
			s.lots[j].owner=0 if not duo else j%2
			s.lots[j].level=j/4%(C.MAX_LEVEL+1)
		app.show_menu("details")
		if mode=="tail":
			app.activate("deeds+")
			app.activate("deeds+")

func paint():
	app=Game.instantiate()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	if args.size()>2: locals=int(args[2])
	if args.size()>3: count=int(args[3])
	if args.size()>4: duo=bool(int(args[4]))
	if args.size()>5: game_id=int(args[5])
	var modes=args[1].split(",")
	for mode in modes:
		setup(mode)
		if mode.ends_with("studying") and app.room.state.get("phase")=="brief":app.room.tick(4.0)
		if args.size()>8:
			app.audio.booth.subtitles=true
			app.audio.booth.last=-100.0
			app.audio.booth.say(args[8],0.0,0.0)
		app.t=3.41
		for k in 14:
			await process_frame
		await RenderingServer.frame_post_draw
		var path=args[0].replace(".png","-"+mode+".png") if modes.size()>1 else args[0]
		if root.get_texture().get_image().save_png(path)!=OK:
			quit(1)
			return
		print(mode," • ",app.room.state.get("phase","")," • draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," • ",path)
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	quit()
