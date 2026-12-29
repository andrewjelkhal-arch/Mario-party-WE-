extends SceneTree
## Exercise pointer focus, screen roles and the actual 60 Hz contests.
const Surface=preload("res://surface.gd")
const Game=preload("res://main.tscn")
const C=preload("res://core/config.gd")
var passed=0
var failed=0
var app
func check(ok: bool,note: String) -> void:
	if ok:passed+=1
	else:
		printerr("FAIL ",note)
		failed+=1

func _initialize() -> void:
	call_deferred("run")

func contact(id: int,pos: Vector2,down: bool=true,cancelled: bool=false) -> void:
	var e=InputEventScreenTouch.new()
	e.index=id
	e.position=pos
	e.pressed=down
	e.canceled=cancelled
	app._input(e)

func drag(id: int,pos: Vector2) -> void:
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=pos
	app._input(e)

func mouse(pos: Vector2,key: int=0,down: bool=true) -> void:
	if key==0:
		var e=InputEventMouseMotion.new()
		e.position=pos
		e.relative=Vector2.ONE
		app._input(e)
	else:
		var e=InputEventMouseButton.new()
		e.position=pos
		e.button_index=key
		e.pressed=down
		app._input(e)

func draw() -> void:
	await process_frame
	await process_frame

func button(id: String) -> Vector2:
	for card in app.ui.cards:
		if card.id==id:return card.rect.get_center()
	check(false,"button "+id)
	return Vector2.ZERO

func tap(id: String) -> void:
	var p=button(id)
	contact(2,p)
	contact(2,p,false)
	await draw()

func sample(s,mine=false,current=1,target=Surface.NONE,toggle=false) -> Dictionary:
	var move={"dir":Vector2.ZERO,"a":false,"b":false}
	s.combine(move,mine,current,target,toggle)
	return move

func independent() -> void:
	var f=Surface.new()
	check(f.mode()==Surface.KEYS,"no pointer input by default")
	f.detected=true
	check(f.mode()==Surface.TOUCH,"real touch activates")
	f.select_mode(Surface.KEYS)
	check(f.mode()==Surface.KEYS,"override")
	f.select_mode(1234)
	check(f.mode()==Surface.TOUCH,"ignore damaged preference")
	for j in 360:
		var dir=Vector2.RIGHT.rotated(deg_to_rad(j))
		f.touch(222,f.PAD,false,[])
		f.drag(222,f.PAD+dir*95,[])
		check(sample(f).dir.distance_to(dir)<0.0001,"stick angle "+str(j))
		f.lift(222)
		check(sample(f).dir.is_zero_approx(),"release")
	f.touch(0,Vector2(120,145),false,[])
	f.drag(0,Vector2(116,150),[])
	check(sample(f).dir.is_zero_approx(),"small motion dead zone")
	f.touch(7,Surface.KEYS_AT[0],false,[])
	f.touch(9,Surface.KEYS_AT[1],false,[])
	f.lift(7)
	f.lift(9,true)
	for j in 12:
		var m=sample(f)
		check(m.a==(j<Surface.PULSE) and not m.b,"sticky and cancel")
	f.clear()
	f.touch(30,Vector2(1100,470),true,[400,800,1100])
	f.lift(30)
	check(sample(f,true).dir.x==1,"tap projected stone")
	check(sample(f,true,2).dir.is_zero_approx() and f.lane==-1,"relax at target")
	f.select_mode(f.MOUSE)
	f.point(Vector2(875,350),false,[])
	check(sample(f,false,0,Vector2(875,350)).dir==Vector2.ZERO,"dead zone")
	check(sample(f,false,0,Vector2(700,350)).dir.x==1,"follow pointer")
	check(sample(f,false,0,Vector2(700,350)).dir.length()<=1,"direction bound")
	f.clear()
	check(sample(f,false,0,Vector2(700,350)).dir==Vector2.ZERO,"leave window clears pointer")

func step(n: int=1) -> void:
	for tick in n:app._physics_process(C.TICK)

func practice(game: int,locals: int=1) -> void:
	app._close()
	app.locals=locals
	app.devices=[-2,-1].slice(0,locals)
	app.surface.select_mode(Surface.TOUCH)
	app.prefs.dig_toggle=false
	check(app.room.open(4,locals,game==2,4,game),"open local")
	app.room.launch(45)
	app.goto("match")
	var s=app.room.state
	for n in 600:
		if s.phase=="countdown":break
		step()
	await draw()
	check(s.phase=="countdown","countdown")
	check(app._playing_pointer()==(locals==1),"only one local")
	if locals==1:
		if game==1:contact(1,Vector2(100,761))
		else:contact(1,Surface.PAD+Vector2.RIGHT*80)
	for n in 300:
		if s.phase=="live":break
		step()
	check(s.phase=="live","start")
	step()
	await draw()

func run() -> void:
	independent()
	app=Game.instantiate()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	await draw()
	await tap("local")
	check(app.page=="setup" and app.pointer_mode()==Surface.TOUCH,"tap through title")
	await tap("style")
	check(app.pointer_mode()==Surface.KEYS,"cycle to keys")
	await tap("style")
	check(app.pointer_mode()==Surface.MOUSE,"choose mouse")
	await tap("style")
	check(app.pointer_mode()==Surface.TOUCH,"cycle to touch")
	var near=button("count-")-Vector2(36,0)
	var was=app.count
	contact(12,near)
	contact(12,near,false)
	await draw()
	check(app.count==was-1,"expanded tiny arrow")
	var ui=app.ui
	ui.cards=[{"id":"order0_4","rect":Rect2(500,250,60,38)},{"id":"order0_5","rect":Rect2(571,250,60,38)}]
	var gap=Vector2(565,273)
	check(ui.point_id(ui.touch_position(gap))=="","no expanded confirmation")
	ui.cards[0].knob=true
	ui.cards[1].knob=true
	check(ui.point_id(ui.touch_position(gap))=="","ambiguous tap is inert")
	check(ui.point_id(ui.touch_position(Vector2(556,277)))=="order0_4","visible hit wins")
	await practice(0)
	var f=app.surface
	check(f.stick==1 and f.axis.x>0.98,"carry steering through countdown")
	drag(1,Surface.PAD+Vector2.UP*95)
	contact(3,Surface.KEYS_AT[0])
	contact(4,Surface.KEYS_AT[1])
	step(8)
	check(f.axis.y< -0.95 and f.pressed(0) and f.pressed(1),"three live contacts")
	contact(3,Surface.NONE,false)
	step(6)
	check(f.pressed(1) and not f.pressed(0),"independent release")
	await tap("mark_play")
	check(not app.reel.marked.is_empty() and f.stick==1,"mark while steering")
	await tap("pause")
	check(app.modal=="pause" and f.stick==-1 and not f.pressed(1),"menu cancels")
	drag(1,Vector2(110,700))
	check(f.stick==-1,"stale drag ignored")
	await tap("resume")
	contact(5,Surface.KEYS_AT[1])
	app._viewport_resized()
	check(not f.pressed(1),"orientation change clears")
	await practice(1)
	var miner=app.room.state.arena.actors[0]
	check(miner.lane==0,"left lane at GO")
	drag(1,Vector2(388,761))
	contact(1,Surface.NONE,false)
	contact(0,Surface.KEYS_AT[0])
	step(86)
	check(miner.lane==2,"precise three-lane drag")
	check(miner.hits>0,"dig while switching lanes")
	contact(0,Surface.NONE,false)
	app.prefs.dig_toggle=true
	contact(0,Surface.KEYS_AT[0])
	contact(0,Surface.NONE,false)
	check(app.pad.digging.get(-2,false),"toggle on")
	step(8)
	contact(0,Surface.KEYS_AT[0])
	contact(0,Surface.NONE,false)
	check(not app.pad.digging.get(-2,false),"toggle off")
	f.select_mode(f.MOUSE)
	mouse(Vector2(300,520),MOUSE_BUTTON_LEFT)
	check(app.pad.digging.get(-2,false),"left click toggle")
	mouse(Vector2(300,520),MOUSE_BUTTON_LEFT,false)
	mouse(Vector2(298,520),MOUSE_BUTTON_RIGHT)
	check(app.modal=="" and f.pressed(1),"right click is a blast")
	step(29)
	check(miner.lane==0,"pointed at nearest rock")
	mouse(Vector2(298,520),MOUSE_BUTTON_RIGHT,false)
	await practice(2)
	var s=app.room.state
	check(ui._scheme(s,0)==["Drive","Turbo","Pulse"],"driver has turbo")
	contact(6,Surface.KEYS_AT[0])
	step(7)
	check(s.arena.cars[0].cd>0,"turbo from screen")
	contact(6,Surface.NONE,false)
	step(ceil(s.arena.duration*30))
	await draw()
	check(ui._scheme(s,0)==["Aim","Fire","Pulse"],"gunner has fire")
	f.select_mode(f.MOUSE)
	var a=app.stage.anchor(0)
	mouse(a+Vector2(120,0))
	check(sample(f,false,0,a).dir.x>0.98,"aim across circuit")
	mouse(a+Vector2(90,0),MOUSE_BUTTON_RIGHT)
	step()
	check(app.modal=="" and s.arena.cars[0].pcd>0,"right-click pulse")
	app._notification(app.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not f.pressed(1) and f.pointer==Surface.NONE,"blur clears held actions")
	await practice(0,2)
	contact(0,Surface.PAD)
	contact(1,Surface.KEYS_AT[0])
	check(f.stick==-1 and not f.pressed(0),"multi-seat keyboard unaffected")
	for touch in [true,false]:
		for sport in 3:await drills(sport,touch)
	app.shutdown(1 if failed else 0)
	if not failed:print("PASS surface / ",passed," checks")

func drills(sport: int,touch: bool):
	app._close("arcade")
	app.surface.select_mode(Surface.TOUCH if touch else Surface.MOUSE)
	app.prefs.dig_toggle=touch
	await draw()
	await tap("drill"+str(sport))
	if not app.room.training():
		check(false,"enter training from practice")
		return
	var s=app.room.state
	for part in 3:
		await tap("drill_go")
		check(s.phase=="live" and app.pointer_mode()==(Surface.TOUCH if touch else Surface.MOUSE),"mapped pointer")
		step(3)
		check(not s.drill.release,"selection released")
		var target=Vector2(370 if part<2 else 1240,410) if sport==1 else app.stage.anchor(0)+Vector2(314,0)
		var engage=0
		if sport==0:engage=71 if part==1 else 24
		if sport==1:engage=12
		if sport==2 and part==1:engage=36
		if not (sport==0 and part==1):
			if touch:
				if sport==1:contact(10,target)
				else:
					contact(10,Surface.PAD)
					drag(10,Surface.PAD+Vector2.RIGHT*105)
			else:mouse(target)
		step(engage)
		var action=int(part==1)
		if touch:
			contact(11,Surface.KEYS_AT[action])
			step(8)
			contact(11,Surface.NONE,false)
			contact(10,Surface.NONE,false)
		else:
			var button_index=MOUSE_BUTTON_RIGHT if action else MOUSE_BUTTON_LEFT
			mouse(target,button_index)
			step(67)
			mouse(target,button_index,false)
		step(188)
		await draw()
		check(s.drill.earned==part+1,"pointer %s %d.%d  %s"%["touch" if touch else "mouse",sport,part,s.drill])
		if s.drill.earned!=part+1:return
