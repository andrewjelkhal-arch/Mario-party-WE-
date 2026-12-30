extends RefCounted
## Optional --verify-local switch for exported builds. It exercises only
## offline scenes and never opens a socket or writes user preferences.
const C=preload("res://core/config.gd")
var failure=""
var visited={}

func run(app) -> void:
	app.set_physics_process(false)
	app.set_process_input(false)
	if DisplayServer.get_name()!="headless":
		var art=preload("res://view/table_art.gd")
		var shapes=art.read()
		if shapes.is_empty() or not art.Pieces.cache.has("BullionBay"):
			failure="Prepared board geometry missing in release."
		else:print("Prepared meshes / ",shapes.size())
	await draw(app)
	if app.ui.cards.is_empty() or app.page!="home":
		failure="Title did not render."
	app.activate("local")
	app.activate("locals+")
	app.activate("count+")
	app.activate("count+")
	app.activate("duo")
	app.activate("length4")
	app.activate("connect")
	await draw(app)
	if app.page!="lobby" or app.room.seats.size()!=2:
		failure="Room setup failed."
	if failure.is_empty():
		app.room.launch(1108)
		app.goto("match")
		var last=-1
		var frames=0
		while app.page=="match" and frames<70000:
			var s=app.room.state
			if s.epoch!=last:
				last=s.epoch
				await draw(app)
				if s.phase=="finish":
					break
				if s.phase=="live":
					visited[s.contest.game]=true
				if s.phase in app.PRIMARY and s.actor in app.room.seats:
					app.activate("act_"+app.PRIMARY[s.phase])
				elif s.phase in ["bet","market"]:
					for i in app.room.seats:
						app.activate("order%d_4"%i)
			app._physics_process(C.TICK if s.phase=="live" else 0.2)
			frames+=1
			if frames%240==0:
				await draw(app)
		if app.room.state.get("phase")!="finish" or visited.size()!=3:
			failure="A contest or the finish screen could not be loaded."
		elif app.room.state.winner<0 or not app.room.state.bets.is_empty():
			failure="End-of-match settlement failed."
		else:
			if "--verify-movie" in OS.get_cmdline_user_args() and not OS.has_feature("web"):
				await movie(app)
			app.activate("again")
			await draw(app)
			if app.page!="lobby":
				failure="Could not return to lobby."
	if failure=="":
		print("PASS release / title, two local seats, Duos, all three contests, settlement, rematch")
	else:
		printerr("FAIL release / ",failure)
	app.shutdown(0 if failure.is_empty() else 1)

func draw(app) -> void:
	await app.get_tree().process_frame
	await app.get_tree().process_frame

# Optional native smoke test. This invokes the same signed application that
# will open when a player chooses Export AVI. Remove only our own new file.
func movie(app) -> void:
	if app.reel.collection.is_empty():
		failure="The release did not record a highlight."
		return
	app.activate("moments")
	await draw(app)
	if app.modal!="reel":
		failure="Could not open highlight."
		return
	app.activate("export_clip")
	var start=Time.get_ticks_msec()
	while app.exporter.pid>=0 and Time.get_ticks_msec()-start<90000:
		await app.get_tree().process_frame
	var path=app.exporter.last_video
	if path=="" or app.exporter.pid>=0 or not FileAccess.file_exists(path):
		failure="Highlight export did not finish. "+app.message
	else:
		var file=FileAccess.open(path,FileAccess.READ)
		var header=file.get_buffer(12)
		if file.get_length()<102400 or header.slice(0,4).get_string_from_ascii()!="RIFF" or header.slice(8,12).get_string_from_ascii()!="AVI ":
			failure="Incomplete movie header."
		else:
			print("PASS release movie / ",file.get_length()," bytes")
		file.close()
		if DirAccess.remove_absolute(path)!=OK:
			failure="Could not clean up the temporary movie."
	app._close_reel()
