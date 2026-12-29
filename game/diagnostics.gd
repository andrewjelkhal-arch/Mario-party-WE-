extends RefCounted
## Optional --verify-local switch for exported builds. It exercises only
## offline scenes and never opens a socket or writes user preferences.
const C=preload("res://core/config.gd")
var failure=""
var visited={}

func run(app) -> void:
	app.set_physics_process(false)
	app.set_process_input(false)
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
