extends "res://../tests/app.gd"
## Two people can share a screen. An owner must see both offers and be
## the only seat able to take one, even on a transition or a second tap.

func target(id: String) -> Rect2:
	for card in app.ui.cards:
		if card.id==id:return card.rect
	return Rect2()

func contact(pos: Vector2) -> void:
	var e=InputEventScreenTouch.new()
	e.position=pos
	e.index=1
	e.pressed=true
	app._input(e)
	e.pressed=false
	app._input(e)

func load_rent(humans: int=2,duo: bool=false,owner: int=0,guest: int=1):
	app.locals=humans
	app.devices=[-2,-1].slice(0,humans)
	expect(app.room.open(8,humans,duo,C.ROUNDS,-1),"open")
	app.room.launch(93312)
	var s=app.room.state
	s.turn=guest
	s.number=s.round_order.find(guest)
	s.seats[guest].pos=1
	B.buy(s,owner,1)
	app.room.game._land()
	expect(s.phase=="rent","rent first")
	app.goto("match")
	return s

func exchange() -> void:
	var s=load_rent()
	await draw()
	var pos=target("act_challenge").get_center()
	mouse("act_challenge")
	await draw()
	expect(s.phase=="owner" and s.actor==0 and app.house_view,"couch handoff")
	expect(target("act_rig").has_point(pos),"test the actual overlap")
	contact(pos)
	expect(s.phase=="owner","second tap must not answer for the landlord")
	expect(not app.inspection.in_board,"no hidden board input")
	tap(KEY_RIGHT)
	tap(KEY_ENTER)
	expect(s.phase=="owner" and app.first,"wrong keyboard cannot choose")
	mouse("cheer")
	await draw()
	expect(app.reaction_tray and app.ui.tray_bounds.has_area(),"reaction tray")
	for id in ["act_cut","act_rig"]:
		expect(not target(id).intersects(app.ui.tray_bounds),"tray clear of "+id)
	var gap=Vector2(882,190)
	expect(app.ui.point_id(gap)==app.ui.TRAY_SPACE,"opaque tray gap")
	contact(gap)
	expect(s.phase=="owner" and app.reaction_tray,"inert touch")
	mouse("from")
	await draw()
	mouse("react0")
	await draw()
	expect(app.room.table.bubbles.has(1) and not app.reaction_tray,"reaction from second player")
	mouse("cheer")
	await draw()
	expect(app.ui.point_id(Vector2(782,190))==app.ui.TRAY_SPACE,"cooldown stays opaque")
	tap(KEY_ESCAPE)
	await draw()
	expect(app.modal=="" and not app.reaction_tray,"escape closes only the tray")
	tap(KEY_D)
	expect(not app.first,"right selects the perk")
	tap(KEY_A)
	expect(app.first,"left restores commission")
	contact(target("act_cut").get_center())
	await draw()
	expect(s.phase=="bet" and s.contest.proxy==0 and s.contest.rig==-1,"new location still commits")
	expect(not app.house_view and not app.stage.rivals.decision and app.stage.rivals.seats==[1,0],"cast turns into duel matchup")
	expect(app.stage.rivals.cast[1].hat!=null and app.stage.rivals.cast[0].hat==null,"hat moves to temp slot")
	var order=target("order0_4")
	expect(order.has_area(),"new market")
	if order.has_area():
		# Trigger the other possible collision deterministically, including
		# rendering on slow machines where a frame might take >320 ms.
		app.recent_press={"epoch":s.epoch-1,"pos":order.get_center(),"at":Time.get_ticks_msec(),"tick":app.room.ticks}
		contact(order.get_center())
		expect(B.bet_of(s,0).is_empty(),"no accidental ticket on entry")
		app.recent_press.at-=500
		contact(order.get_center())
		expect(not B.bet_of(s,0).is_empty(),"deliberate ticket after handoff")

func ownership() -> void:
	var s=load_rent(1,true,1,2)
	var m=app.room.game
	m._challenge()
	await draw()
	expect(s.actor==0 and app.house_view and s.contract.has("representative"),"solo Duo co-owner can decide")
	tap(KEY_D)
	tap(KEY_SPACE)
	await draw()
	expect(s.phase=="bet" and s.contest.rig==0 and s.contest.proxy<0,"keyboard takes perk for team")
	s=load_rent(1,false,0,1)
	m=app.room.game
	m._challenge()
	await draw()
	app.room.submissions[0]={"epoch":s.epoch,"command":"rig","sending":true}
	await draw()
	expect(not target("act_cut").has_area() and not target("act_rig").has_area(),"pending commitment")
	app.room.submissions.clear()
	s=load_rent(1,false,1,0)
	m=app.room.game
	s.contract.featured=true
	m._challenge()
	await draw()
	expect(not app.house_view and app.inspection.in_board and not target("act_cut").has_area(),"compact bot")
	app.room.lobby.players[1].group=2
	app.room.lobby.players[1].online=true
	m._stage("owner",C.DECISION_SECONDS,1)
	await draw()
	expect(app.house_view and not target("act_cut").has_area() and not target("act_rig").has_area(),"guest view only")
	tap(KEY_F)
	contact(Vector2(231,480))
	expect(s.phase=="owner","observers cannot commit")

func cards() -> void:
	var s=load_rent(1,false,0,7)
	var m=app.room.game
	m._challenge()
	s.contract.bounty=true
	for face in 8:
		app.prefs.motion=face%2==0
		app.prefs.large=face%2==1
		app.prefs.contrast=app.prefs.large
		app.surface.select_mode(face%3)
		for game in 3:
			for layout in 4:
				s.seats[0].face=face
				s.seats[0].name=C.CAST[face]
				s.seats[7].face=(face+1)%8
				s.seats[7].name=C.CAST[s.seats[7].face]
				s.contract.game=game
				s.contract.course=layout
				s.contract.amount=368
				s.contract.cut=C.HOUSE_LIMIT
				s.contract.sponsored=layout%2==0
				s.contract.lot=-1 if s.contract.sponsored else 31
				m._stage("owner",C.DECISION_SECONDS,0)
				await draw()
				var pair=app.stage.rivals
				expect(app.house_view and pair and pair.decision and pair.seats==[0,0] and pair.epoch==s.epoch,"preview epoch")
				expect(pair.cast[0].face_id==face and pair.cast[0].hat!=null and pair.cast[1].hat==null,"temp left, landlord right")
				expect(target("act_cut").size.y>300 and target("act_rig").size.y>300,"full cards clickable")
				if app.prefs.motion:
					var before=pair.cast[0].global_transform
					pair.update_cast(s,app.t+3.3,true)
					expect(before.is_equal_approx(pair.cast[0].global_transform),"reduced motion")
	tap(KEY_F)
	await draw()
	expect(s.phase=="bet" and s.contest.rig==0 and s.contest.cut==0,"direct secondary takes perk")

func start() -> void:
	app=Game.new()
	app.test_mode=true
	app.ui.measure=measure
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	await draw()
	await exchange()
	await ownership()
	await cards()
	expect(labels>1200 and too_wide.is_empty() and too_small.is_empty(),"legible "+str(too_wide)+" "+str(too_small))
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	print("Landlord ",passed," passed / ",failed," failed / ",labels," labels")
	if not failed:print("PASS house")
	quit(int(failed>0))
