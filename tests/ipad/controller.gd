extends RefCounted
## Only copied into the disposable simulator integration project.
const C=preload("res://core/config.gd")

func start_practice(app,game: int,id: int) -> bool:
	if app.room.mode!="off":app._close()
	if app.devices!=[id] or not app.room.open(4,1,game==2,4,game):return false
	app.room.launch(45)
	app.goto("match")
	for tick in 900:
		app._physics_process(C.TICK)
		if app.room.state.phase=="live":
			return app.device(0)==id and not app._playing_pointer()
	return false

func run(app) -> void:
	app.test_mode=true
	app.set_physics_process(false)
	app.prefs.dig_toggle=false
	print("iPad fixture. Tablet ",app.tablet," / Simulator ",OS.has_feature("ipad_sim")," / scale ",app.get_window().scaling_3d_scale)
	app.activate("settings")
	app.activate("bindings")
	app.activate("test_pad")
	var probe=app.pad_test
	var id=-1
	for frame in 5:await app.get_tree().process_frame
	print("Baseline ",Input.get_connected_joypads())
	for step in 32:
		var out=FileAccess.open("user://controller-step",FileAccess.WRITE)
		out.store_string(str(step))
		out.close()
		var start=Time.get_ticks_msec()
		var ok=false
		while not ok and Time.get_ticks_msec()-start<90000:
			await app.get_tree().process_frame
			match step:
				0:
					for device in Input.get_connected_joypads():
						if Input.get_joy_name(device).contains("Touch Controller"):id=device
					ok=id>=0
					if ok:
						for device in Input.get_connected_joypads():
							print("DEVICE ",device," ",Input.get_joy_name(device)," ",Input.is_joy_known(device)," ",Input.get_joy_info(device))
				1:ok=probe.axes.get(id,Vector2.ZERO).x>.6
				2:ok=probe.axes.get(id,Vector2.ONE).length()<.1
				23:ok=app.page=="setup" and app.devices==[id] and app.pointer_mode()==app.Surface.KEYS
				24:ok=not Input.is_joy_button_pressed(id,JOY_BUTTON_A)
				25,27,29:
					var sample=app.pad.move(id,false)
					ok=sample.a and sample.dir.x>.7
				26,28,30:ok=not Input.is_joy_button_pressed(id,JOY_BUTTON_A) and app.pad.axis(id).length()<.15
				31:ok=app.modal=="pause" and app.pointer_mode()==app.Surface.TOUCH and id not in Input.get_connected_joypads()
				_:
					var button=[JOY_BUTTON_A,JOY_BUTTON_B,JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN][(step-3)>>1]
					ok=probe.held.get(id,{}).get(button,null)==(step%2==1)
		if not ok:
			printerr("FAIL iPad controller step ",step," pads ",Input.get_connected_joypads()," ",probe.tested," ",app.page," ",app.devices)
			return
		if step in [1,3,5]:
			var reading=app.pad.move(id,false)
			if (step==1 and reading.dir.x<.7) or (step==3 and not reading.a) or (step==5 and not reading.b):
				printerr("FAIL iPad live input sampling ",step)
				return
		if step in [24,26,28]:
			if not start_practice(app,(step-24)>>1,id):
				printerr("FAIL iPad live contest setup ",step)
				return
		if step in [25,27,29]:
			var game=(step-25)>>1
			for tick in (86 if game==1 else 7):app._physics_process(C.TICK)
			var arena=app.room.state.arena
			var performed=false
			match game:
				0:performed=arena.actors[0].cd>0
				1:performed=arena.actors[0].lane>0 and arena.actors[0].hits>0
				2:performed=arena.cars[0].cd>0
			if not performed:
				printerr("FAIL iPad live contest action ",game)
				return
			print("PASS iPad live action ",["shove","lane change and dig","turbo"][game])
		print("PASS input ",step," device ",id)
		if step==22:
			if not probe.complete() or app.modal!="pad_test":
				printerr("FAIL controller check")
				return
			print("READY iPad controller")
			await app.get_tree().create_timer(1).timeout
			app.activate("test_done")
			app.back()
			app.back()
			await app.get_tree().process_frame
			await app.get_tree().process_frame
	print("PASS iPad controller, menus and touch fallback. Remaining ",Input.get_connected_joypads())
