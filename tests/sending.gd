extends "res://../tests/show.gd"
## Guest decisions on the board. Hold the host response through a real UI
## frame, then reject the choice and make sure all input paths recover.
var failures=0
var checks=0

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		printerr("FAIL ",label)
		failures+=1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	app=Game.instantiate()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	var commands={"permit":"build","block":"list","buy":"buy","owner":"rig","upgrade":"upgrade","rent":"challenge","start":"roll"}
	for key in commands:
		setup("sending"+key)
		await process_frame
		await process_frame
		var room=app.room
		var s=room.state
		var i=s.actor
		var cmd=commands[key]
		check(room.submissions.get(i,{}).get("command")==cmd,"sent "+key)
		check(room.waiting(i) and i not in room.still_choosing(),"lock "+key)
		check(not app.ui.cards.any(func(c):return c.id.begins_with("act_") or c.id.begins_with("property")),"disable buttons "+key)
		app.activate("act_roll")
		app.activate("property+")
		for k in [KEY_D,KEY_S,KEY_SPACE]:
			var e=InputEventKey.new()
			e.keycode=k
			e.physical_keycode=k
			e.pressed=true
			app._input(e)
			e.pressed=false
			app._input(e)
		check(room.submissions.get(i,{}).get("command")==cmd and app.first and app.project_index==0,"no duplicate or change "+key)
		room._client_packet(["decision",room.game_number,i,s.epoch-1,room.REFUSED])
		check(room.waiting(i),"ignore another receipt "+key)
		room._client_packet(["decision",room.game_number,i,s.epoch,room.REFUSED])
		await process_frame
		await process_frame
		check(not room.waiting(i) and i in room.still_choosing(),"restore "+key)
		check(app.ui.cards.any(func(c):return c.id=="act_"+("pass" if cmd=="list" else cmd)),"button available again "+key)
		if key=="permit":
			app.activate("property+")
			check(app.project_index==1 and app.ui.cards.any(func(c):return c.id=="property+"),"permit selection reopens")
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	if not failures:print("PASS sending / ",checks," checks")
	quit(int(failures>0))
