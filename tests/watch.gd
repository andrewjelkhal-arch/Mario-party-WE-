extends "res://../tests/show.gd"
## Real 60 Hz versus up to four successive ticks per screen frame. Compare
## the final bill, sim, RNG and complete automatically selected replay data.
const Strip=preload("res://ui/duel_strip.gd")
const Press=preload("res://core/press.gd")
var errors=0
var checks=0
var real=0
var fast=0
var clips=0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool,label: String) -> void:
	checks+=1
	if ok:return
	if errors<10:printerr("FAIL ",label)
	errors+=1

func prepare(game: int,course: int,temp: bool,local_count: int=1) -> void:
	app.room.stop()
	app.goto("home")
	app.devices=[-2,-1].slice(0,local_count)
	app.locals=local_count
	app.count=4
	app.room.open(4,local_count,false,4,-1)
	app.room.launch(23226+103*game+course)
	var m=app.room.game
	var s=m.s
	s.number=s.round_order.find(2)
	m._turn()
	m._contract(0 if temp else 3,-1,C.OPENING_RENT,true)
	m._challenge()
	s.contract.game=game
	s.contract.course=course
	m._duel(not temp)
	for i in 4:
		var who=0 if i==2 or i==1 else 1
		m.decide(i,s.epoch,"bet",who,30)
	m._brief()
	m._stage("live",s.arena.duration)
	app.goto("match")

func ticket(id: String) -> void:
	var pos=Vector2(-1,-1)
	for card in app.ui.cards:
		if card.id==id:
			pos=card.rect.get_center()
			check(card.rect.size.y>=80 and card.rect.size.x>=80,"large enough on a phone "+id)
	check(pos.x>0 and app.ui.point_id(pos)==id,"visible and clickable "+id)
	var touch=InputEventScreenTouch.new()
	touch.position=pos
	touch.pressed=true
	app._input(touch)
	touch.pressed=false
	app._input(touch)

func draw() -> void:
	await process_frame
	await process_frame

func controls() -> void:
	for available in [false,true]:
		var body=Strip.solo(available)
		check(Strip.FOOT.encloses(body) and not body.grow(8).intersects(Strip.TOUCH_REACT),"reactions stay separate")
		if available:check(Strip.FOOT.encloses(Strip.SPEED) and not Strip.SPEED.intersects(body.grow(8)),"dedicated speed control")
		for side in 2:check(body.encloses(Strip.choice(body,side)),"call side "+str(side))
	prepare(0,0,false,2)
	check(not app.can_fast_duel(),"two watching people are ineligible")
	app.activate("watch_speed")
	check(not app.fast_duel,"cannot force")
	prepare(1,0,true)
	var s=app.room.state
	check(app.can_fast_duel() and not app.fast_duel,"no surprise acceleration")
	for who in [0,1]:
		app.room.mode="host" if who==0 else "client"
		check(not app.can_fast_duel(),"network games use fixed time")
	app.room.mode="couch"
	s.contest.proxy=-1
	check(not app.can_fast_duel(),"active landlord")
	s.contest.proxy=0
	s.contest.finale=true
	check(not app.can_fast_duel(),"no finals")
	s.contest.finale=false
	app.prefs.dig_toggle=true
	var key=InputEventKey.new()
	key.keycode=KEY_SPACE
	key.physical_keycode=KEY_SPACE
	key.pressed=true
	app._input(key)
	key.pressed=false
	app._input(key)
	check(app.fast_duel and app.pad.digging.is_empty(),"action toggles speed without a dig")
	app.show_menu("pause")
	app.show_menu("")
	check(not app.fast_duel,"resume at normal speed")
	app.devices=[0]
	var event=InputEventJoypadButton.new()
	event.device=0
	event.button_index=app.pad.button_for(app.pad.A)
	event.pressed=true
	app._input(event)
	event.pressed=false
	app._input(event)
	check(app.fast_duel,"gamepad action")
	app.activate("watch_speed")
	app.devices=[-2]
	app.surface.select_mode(2)
	await draw()
	ticket("watch_speed")
	check(app.fast_duel,"activate by touch")
	for t in 49:app._physics_process(C.TICK)
	check(Press.eligible(s,0) and app._watching_call(),"slow for a call")
	await draw()
	for target in ["call_0_0_0","call_0_1_0","pause","mark_play","cheer","watch_speed"]:
		var found=false
		for card in app.ui.cards:
			if card.id!=target:continue
			found=true
			check(card.rect.size.y>=80 and app.ui.ALL.encloses(card.rect),"large enough "+target)
			for other in app.ui.cards:
				if other.id!=target:check(not other.rect.intersects(card.rect.grow(3)),target+" clear of "+other.id)
		check(found,"present "+target)
	ticket("call_0_0_0")
	check(not app._watching_call() and app.fast_duel,"speed resumes after pick")
	ticket("watch_speed")
	check(not app.fast_duel,"stop by touch")
	app.surface.select_mode(0)

func complete(speed: bool,mode: int,game: int,course: int) -> Array:
	prepare(game,course,mode==1)
	var s=app.room.state
	if speed:app.activate("watch_speed")
	var frames=0
	var active={}
	while s.phase=="live" and frames<4000:
		if Press.eligible(s,0):
			var window=s.desk.window
			active[window]=active.get(window,0)+1
			if window==1 and active[window]==5:app._call_side(0,game%2)
		var guarded=app._watching_call()
		var before=app.room.ticks
		app._physics_process(C.TICK)
		if speed and guarded:check(app.room.ticks==before+1,"unanswered call or result gets a full tick")
		frames+=1
	check(active.get(0,0)>=floori(C.CALL_PICK/C.TICK)-1,"whole first call offered")
	check(s.phase=="result" and s.timer==s.duration and not app.fast_duel,"preserve full result")
	check(app.session.book.get("fast_bots",false)==speed,"mark speed change in local report")
	check(not app.reel.collection.is_empty(),"automatic highlights")
	var data=[]
	for clip in app.reel.collection:
		data.append(clip.data)
		clips+=clip.data.size()
	if speed:fast+=frames
	else:real+=frames
	return [var_to_bytes(s),app.room.game.rng.state,var_to_bytes(data),app.room.ticks,frames]

func run() -> void:
	app=Game.instantiate()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	await controls()
	for game in C.TITLES.size():
		for course in 4:
			for mode in 2:
				var plain=complete(false,mode,game,course)
				var quick=complete(true,mode,game,course)
				for k in 4:check(plain[k]==quick[k],"match "+str([game,course,mode,k]))
				check(quick[-1]*2<plain[-1],"watch in less than half the time")
			await process_frame
	await app.prepare_exit()
	app.queue_free()
	await draw()
	print(("FAIL" if errors else "PASS")," watch / ",checks," checks / ",clips," replay frames / ",real," → ",fast," displayed ticks")
	quit(int(errors>0))
