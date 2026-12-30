extends SceneTree
## Run one opening per process. Measure elapsed time,
## including simulation, scene creation, drawing and waiting for a frame.
const Game=preload("res://main.tscn")
const C=preload("res://core/config.gd")
const Rig=preload("res://view/rigid_mesh.gd")
var app
func _initialize():call_deferred("run")
func run():
	var calls=OS.get_cmdline_user_args()
	var frames=80 if calls.is_empty() else clampi(int(calls[0]),4,300)
	var raw="source" in calls
	app=Game.instantiate()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	app.set_process(false)
	app.ui.use_mouse=false
	if raw:
		# Recreate the old per-character warm-up on a new process.
		Rig.cache.clear()
		app.cast_frame=0
	elif not Rig.cache.has("BullionBay"):
		printerr("First-match models were not loaded.")
		quit(1)
		return
	var steps=[]
	for i in frames+2:
		var before=Time.get_ticks_usec()
		if i>=2:app._prepare_cast()
		app._process(C.TICK)
		await process_frame
		if i>=2:steps.append((Time.get_ticks_usec()-before)/1000.0)
	var start=Time.get_ticks_usec()
	app.count=8
	app.locals=1
	app.room.open(8,1,false,12,-1,false)
	app.room.launch(7777)
	app.goto("match")
	var build=(Time.get_ticks_usec()-start)/1000.0
	for k in 2:
		app._process(C.TICK)
		await process_frame
	var ready=(Time.get_ticks_usec()-start)/1000.0
	steps.sort()
	print("LOAD,method,frames,menu_median_ms,menu_p95_ms,menu_max_ms,build_ms,first_two_ms")
	print("LOAD,%s,%d,%.2f,%.2f,%.2f,%.2f,%.2f"%["source" if raw else "prepared",frames,
		steps[frames/2],steps[frames*95/100],steps.back(),build,ready])
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	quit()
