extends SceneTree
## Touch-first seats and the in-game controller checker. Deliberately
## non-contiguous device numbers simulate controllers reconnecting.
const Surface=preload("res://surface.gd")
class Desk:
	extends "res://main.gd"
	var present=[-2,-1]
	func available_devices() -> Array:
		return present.duplicate()

var app
var passed=0
var failed=0
var unreadable={}

func check(ok: bool,note: String) -> void:
	if ok:passed+=1
	else:
		printerr("FAIL ",note," ",app.page," / ",app.modal," / ",app.ui.focus," / ",app.devices)
		failed+=1

func press(dev: int,button: int=JOY_BUTTON_A) -> void:
	var e=InputEventJoypadButton.new()
	e.device=dev
	e.button_index=button
	e.pressed=true
	app._input(e)
	e.pressed=false
	app._input(e)

func tilt(dev: int,value: float) -> void:
	var e=InputEventJoypadMotion.new()
	e.device=dev
	e.axis=JOY_AXIS_LEFT_X
	e.axis_value=value
	app._input(e)

func change(dev: int,connected: bool) -> void:
	if connected:app.present.append(dev)
	else:app.present.erase(dev)
	app._joy_changed(dev,connected)

func draw() -> void:
	await process_frame
	await process_frame

func measure(value: String,size_px: int,width: float,limit: float) -> void:
	if app.modal=="pad_test" and (width>limit+1 or size_px<15):
		unreadable[value]=[size_px,width,limit]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app=Desk.new()
	app.tablet=true
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	await draw()
	app.ui.measure=measure
	check(app.pointer_mode()==Surface.TOUCH and app.prefs.low,"native iPad defaults")
	for card in app.ui.cards:check(card.id!="quit","no desktop quit")
	app.activate("settings")
	await draw()
	for card in app.ui.cards:check(card.id!="set_fullscreen","no desktop fullscreen")
	app.activate("bindings")
	app.editing.flipped=true
	app.editing.deadzone=37
	app.activate("test_pad")
	await draw()
	var probe=app.pad_test
	check(app.modal=="pad_test" and probe.current<0 and not probe.complete(),"empty controller test")
	app.pad_blocked=true
	await draw()
	check(app.ui.cards.size()==1 and app.ui.cards.front().id=="test_done","touch always exits")
	app.pad_blocked=false
	change(3,true)
	change(7,true)
	await draw()
	check(probe.devices==[3,7],"connected after opening")
	tilt(7,.02)
	check(probe.current==3,"drift cannot change active controller")
	tilt(7,.8)
	press(7)
	press(3,JOY_BUTTON_B)
	check(not probe.complete(),"different controllers cannot pass together")
	press(7,JOY_BUTTON_B)
	check(probe.current==7 and probe.complete(),"stick and both main buttons")
	check(app.devices==[-2] and app.modal=="pad_test","does not reassign or confirm")
	for button in probe.BUTTONS:
		press(3,button)
		check(probe.lit(button) and probe.current==3,"shows "+str(button))
	check(probe.complete(),"D-pad and main buttons")
	await draw()
	check(unreadable.is_empty(),"controller text "+str(unreadable))
	change(3,false)
	check(probe.current==7 and not probe.complete(),"connection change clears stale input")
	press(7,JOY_BUTTON_START)
	check(app.modal=="bindings" and app.ui.focus=="test_pad" and probe.current<0,"Menu closes diagnostics")
	check(app.editing.flipped and app.editing.deadzone==37 and not app.pad.flipped,"uncommitted bindings survive")
	app.activate("test_pad")
	app.activate("test_done")
	check(app.modal=="bindings","tap Done")
	app.back()
	app.back()
	await draw()
	press(7)
	await draw()
	check(app.page=="setup" and app.devices==[7] and app.pointer_mode()==Surface.KEYS,"A starts with active pad")
	press(7)
	await draw()
	check(app.page=="lobby" and app.device(0)==7,"single controller lobby")
	press(7)
	await draw()
	check(app.page=="match" and app.room.state.get("phase")=="roll","controller launch")
	change(7,false)
	check(app.modal=="pause" and app.pointer_mode()==Surface.TOUCH and app.devices==[-2],"touch recovery on loss")
	change(11,true)
	press(11,JOY_BUTTON_START)
	check(app.devices==[11] and app.pointer_mode()==Surface.KEYS and app.modal=="pause","Menu reclaims without resuming")
	app.back()
	await draw()
	check(app.room.state.get("phase")=="roll","reconnecting never rolls dice")
	change(11,false)
	app.back()
	await draw()
	change(3,true)
	press(3,JOY_BUTTON_START)
	check(app.devices==[3] and app.modal=="" and app.room.state.phase=="roll","swap during game")
	press(3)
	check(app.room.state.phase=="move","new pad rolls")
	change(3,false)
	app._close()
	app.activate("local")
	await draw()
	check(app.pointer_mode()==Surface.TOUCH,"touch setup")
	change(11,true)
	change(7,true)
	change(3,true)
	change(12,true)
	press(11,JOY_BUTTON_START)
	check(app.devices==[11] and app.locals==1 and app.page=="setup","Menu takes first seat")
	press(11,JOY_BUTTON_START)
	check(app.devices==[11] and app.locals==1,"no duplicate")
	for id in [7,3,12]:press(id,JOY_BUTTON_START)
	check(app.devices==[11,7,3,12] and app.locals==4,"four controllers")
	app.activate("connect")
	await draw()
	press(11,JOY_BUTTON_START)
	await draw()
	change(7,false)
	check(app.devices==[11,7,3,12] and app.modal=="controls" and app.pointer_mode()==Surface.KEYS,"shared game preserves unrelated seats")
	app._close()
	await app.prepare_exit()
	app.queue_free()
	await draw()
	print("PASS tablet " if not failed else "FAIL tablet ",passed," checks")
	quit(int(failed>0))
