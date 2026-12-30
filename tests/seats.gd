extends SceneTree
## The menu and match receive real Godot events. Only the physical
## inventory of pads is simulated. Devices need not be contiguous.
class Desk:
	extends "res://main.gd"
	var present=[-2,-1,3,7,11,12,13]
	func available_devices() -> Array:
		return present.duplicate()

var app
var passed=0
var failed=0

func check(ok: bool,note: String) -> void:
	if ok:passed+=1
	else:
		printerr("FAIL ",note," ",app.page," / ",app.ui.focus," ",app.devices)
		failed+=1

func press(dev: int,button: int=JOY_BUTTON_A) -> void:
	var e
	if dev<0:
		e=InputEventKey.new()
		e.keycode=KEY_ENTER if dev==-1 else KEY_SPACE
		e.physical_keycode=e.keycode
	else:
		e=InputEventJoypadButton.new()
		e.device=dev
		e.button_index=button
	e.pressed=true
	app._input(e)
	e.pressed=false
	app._input(e)

func draw() -> void:
	await process_frame
	await process_frame

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app=Desk.new()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	for device in [3,-1,-2,7]:
		await draw()
		var spin=app.ui.emblem
		check(is_instance_valid(spin),"die on the menu")
		for card in app.ui.cards:
			check(card.rect.size.y>=72 and card.rect.size.x>=80,"title hit area "+card.id)
			for other in app.ui.cards:
				if card.id<other.id:check(not card.rect.intersects(other.rect),"title gap "+card.id+"/"+other.id)
		press(device)
		await draw()
		check(not is_instance_valid(spin),"release the menu viewport")
		check(app.page=="setup" and app.devices==[device],"start with one input")
		press(device)
		await draw()
		check(app.page=="lobby" and app.device(0)==device,"same cast controller")
		press(device,JOY_BUTTON_START if device==7 else JOY_BUTTON_A)
		await draw()
		check(app.page=="match" and app.room.state.get("phase")=="roll","launch")
		press(3 if device!=3 else -1)
		check(app.room.state.phase=="roll","different input cannot roll")
		press(device)
		check(app.room.state.phase=="move","same device can roll")
		app._close()
	await draw()
	app.activate("local")
	await draw()
	press(3)
	await draw()
	check(app.page=="lobby" and app.devices==[3],"mouse setup to controller")
	press(7,JOY_BUTTON_START)
	check(app.page=="match" and app.devices==[7],"start on another pad with no manual assignment")
	app._close()
	app.activate("local")
	app.activate("device0+")
	await draw()
	check(app.devices==[11],"manual solo choice")
	press(3,JOY_BUTTON_START)
	press(3,JOY_BUTTON_START)
	check(app.devices==[11,3] and app.locals==2,"press Start once per device")
	press(7,JOY_BUTTON_START)
	press(12,JOY_BUTTON_START)
	press(13,JOY_BUTTON_START)
	check(app.devices==[11,3,7,12] and app.locals==4,"four-player limit")
	app.activate("connect")
	await draw()
	press(13,JOY_BUTTON_START)
	check(app.page=="lobby" and app.ui.focus=="controls","unassigned pad cannot launch")
	await draw()
	press(7,JOY_BUTTON_START)
	check(app.page=="match" and app.devices==[11,3,7,12],"start keeps all four couch assignments")
	app._close()
	app.activate("join")
	for i in 3:app.activate("locals-")
	app.activate("device0+")
	check(app.devices==[12],"manual change overrides automatic selection")
	press(7,JOY_BUTTON_START)
	check(app.devices==[12,7],"join screen can register another controller")
	app.activate("locals-")
	app._close()
	app.activate("local")
	app.activate("device0+")
	await draw()
	app.ui.focus="connect"
	press(-1)
	await draw()
	check(app.devices==[13] and app.page=="lobby","keyboard confirms manual solo controller")
	press(7)
	check(app.page=="lobby" and app.ui.focus=="controls","unassigned A also blocked")
	press(13,JOY_BUTTON_START)
	check(app.page=="match" and app.device(0)==13,"manual pad launches game")
	app._close()
	app.surface.select_mode(app.Surface.MOUSE)
	await draw()
	press(7)
	press(3,JOY_BUTTON_START)
	check(app.devices==[13] and app.pointer_mode()==app.Surface.MOUSE,"keep deliberate mouse mode")
	app._close()
	app.surface.select_mode(app.Surface.KEYS)
	app.activate("arcade")
	await draw()
	app.ui.focus="course13"
	press(3)
	check(app.page=="setup" and app.practice==1 and app.course_choice==3 and app.devices==[3],"practice follows initiating pad")
	app._close()
	app.activate("local")
	app.count=2
	press(7,JOY_BUTTON_START)
	press(11,JOY_BUTTON_START)
	check(app.devices==[3,7],"table size limit")
	app.present.erase(3)
	app._joy_changed(3,false)
	check(app.devices==[-2,7],"detach keeps the other player in the same seat")
	app._close()
	await draw()
	var previous=app.devices.duplicate()
	press(7,JOY_BUTTON_DPAD_RIGHT)
	check(app.ui.focus=="quick","right from Play Local selects the shortcut")
	press(7)
	await draw()
	check(app.page=="match" and app.devices==[7] and app.room.seats==[0],"instant solo launch")
	check(app.room.state.get("rounds")==4 and app.room.state.get("seats",[]).size()==4,"short table")
	press(7)
	check(app.room.state.get("phase")=="move","instant opening roll")
	app._close()
	check(app.locals==2 and app.devices==previous and app.count==2,"instant play preserves party setup")
	app.saves.slots.auto={"round":5,"rounds":12}
	app.saves.slots.manual={"round":8,"rounds":8}
	app.activate("quick")
	await draw()
	check(app.modal=="save_confirm" and app.ui.focus=="resume" and app.room.mode=="off","shortcut protects an existing save")
	press(-2)
	await draw()
	check(app.page=="home" and app.ui.focus=="quick" and app.devices==previous,"cancel goes back to Quick Match")
	press(-1)
	await draw()
	press(-1,JOY_BUTTON_A)
	check(app.page=="home" and app.devices==previous,"opening twice never bypasses the warning")
	await draw()
	press(-1)
	await draw()
	press(7,JOY_BUTTON_DPAD_RIGHT)
	press(7)
	check(app.page=="match" and app.devices==[-1],"consent keeps initiating controller")
	check(app.saves.slots.manual.round==8,"manual copy remains available")
	app._close()
	await app.prepare_exit()
	app.queue_free()
	await draw()
	print("PASS seats " if not failed else "FAIL seats ",passed," checks")
	quit(int(failed>0))
