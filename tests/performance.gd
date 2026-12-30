extends SceneTree
## Real frames on the active GPU. Run once for each quality profile with vsync
## disabled. Wall time includes simulation, drawing and engine overhead.
const Game=preload("res://main.tscn")
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const WARMUP=60
const SAMPLES=240
var app
var low="low" in OS.get_cmdline_user_args()

func _initialize():
	call_deferred("start")

func prepare(scene: int,local: int,night: bool):
	app.room.stop()
	app.goto("home")
	app.message_time=0.0
	app.locals=local
	app.devices=[-2,-1,0,1].slice(0,local)
	app.count=8
	app.duo=scene==2 and night
	app.practice=scene
	app.room.open(8,local,app.duo,12,scene,false)
	app.room.lobby.twist=night
	app.room.launch(7777)
	var m=app.room.game
	var s=m.s
	if scene==-1:
		for j in 8:
			s.seats[j].pos=j*4
			for k in [1,2,3]:
				B.buy(s,j,j*4+k)
				for level in 3: B.upgrade(s,j,j*4+k,true)
		s.round=12 if night else 2
	else:
		m._stage("live",s.arena.duration)
	app.goto("match")
	return m

func capture(label: String,scene: int,local: int,night: bool):
	var start_us=Time.get_ticks_usec()
	var m=prepare(scene,local,night)
	var built=(Time.get_ticks_usec()-start_us)/1000.0
	var elapsed=[]
	var draws=[]
	var first=0.0
	var old=start_us
	for j in WARMUP+SAMPLES:
		m.tick(C.TICK,range(8) if scene<0 else [],{})
		app._process(C.TICK)
		await process_frame
		var now=Time.get_ticks_usec()
		if j==1:
			first=(now-start_us)/1000.0
		if j>=WARMUP:
			elapsed.append((now-old)/1000.0)
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		old=now
	elapsed.sort()
	draws.sort()
	var mean_ms=elapsed.reduce(func(a,b):return a+b,0.0)/SAMPLES
	print("PERF,%s,%s,%d,%.2f,%.2f,%d,%.2f,%.2f,%.2f,%.2f,%.1f" % [
		label,"performance" if low else "quality",local,built,first,int(draws[SAMPLES/2]),
		elapsed[SAMPLES/2],elapsed[ceili(SAMPLES*0.95)-1],elapsed[ceili(SAMPLES*0.99)-1],elapsed[-1],1000/mean_ms])

func back_to_city():
	# Measure the return separately from buying or starting a fresh match.
	var trials=[]
	var first=0
	var saved=0
	for scene in range(9):
		var m=prepare(-1,2,false)
		first=app.stage.get_instance_id()
		m._finale(scene%3)
		m._brief()
		app._process(C.TICK)
		await process_frame
		await process_frame
		m._stage("live",m.s.arena.duration)
		while m.s.phase=="live":
			m.tick(C.TICK,[],{})
		m._after_game()
		var time=Time.get_ticks_usec()
		app._process(C.TICK)
		trials.append((Time.get_ticks_usec()-time)/1000.0)
		if first==app.stage.get_instance_id(): saved+=1
		await process_frame
		await process_frame
	trials.sort()
	print("RETURN cached ",saved," / ",trials.size()," • median ",snappedf(trials[4],0.01)," ms / max ",snappedf(trials[-1],0.01)," ms")

func visit(label: String,scene: int):
	var began=Time.get_ticks_usec()
	var game=prepare(scene,1,false)
	var built=(Time.get_ticks_usec()-began)/1000.0
	for j in 2:
		game.tick(C.TICK,[],{})
		app._process(C.TICK)
		await process_frame
	var first=(Time.get_ticks_usec()-began)/1000.0
	print("VISIT,%s,%s,%.2f,%.2f"%[label,C.TITLES[scene],built,first])
	for j in WARMUP:
		game.tick(C.TICK,[],{})
		app._process(C.TICK)
		await process_frame

func first_visits() -> bool:
	# Both arms have the same board models. The control forgets the
	# prepared mine and car models, so it has to generate them during play.
	var label="source" if "source" in OS.get_cmdline_user_args() else "prepared"
	var shapes=preload("res://view/rigid_mesh.gd").cache
	if not (shapes.has("gallery_9") and shapes.has("cash-truck") and shapes.has("barrel"+C.INK[0])):
		printerr("Missing prepared models")
		return false
	if label=="source":
		var info=load(preload("res://view/table_art.gd").FILE)
		for k in info.get_meta("arenas",[]):shapes.erase(k)
		if shapes.has("gallery_9") or shapes.has("cash-truck") or not shapes.has("BullionBay"):
			printerr("Geometry comparison could not isolate the arena meshes.")
			return false
	print("VISIT,method,scene,build_ms,first_two_ms")
	await visit(label,1)
	await visit(label,2)
	return true

func start():
	app=Game.instantiate()
	app.test_mode=true
	app.prefs.low=low
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	app.set_process(false)
	app.ui.use_mouse=false
	if "cold" in OS.get_cmdline_user_args():
		preload("res://view/rigid_mesh.gd").cache.clear()
	for i in 42:
		if "cold" not in OS.get_cmdline_user_args():app._prepare_cast()
		app._process(C.TICK)
		await process_frame
	print("GPU ",RenderingServer.get_video_adapter_name()," / ",root.size," • v-sync ",DisplayServer.window_get_vsync_mode())
	if "visits" in OS.get_cmdline_user_args():
		var ok=await first_visits()
		await app.prepare_exit()
		app.queue_free()
		await process_frame
		quit(0 if ok else 1)
		return
	print("PERF,scene,profile,local,build_ms,first_two_ms,median_draws,median_ms,p95_ms,p99_ms,max_ms,fps")
	await capture("day",-1,2,false)
	await capture("night",-1,2,true)
	await capture("rooftop",0,2,false)
	await capture("crane",0,4,true)
	await capture("excavation",1,1,false)
	await capture("vault",1,2,true)
	await capture("vault",1,4,true)
	await capture("speedway",2,1,false)
	await capture("traffic",2,4,true)
	await back_to_city()
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	print("PASS renderer")
	quit()
