extends SceneTree
## Export a real moment from each practice game and verify the .avi header.
## Only the files created here are moved, into an explicit scratch directory.
const Game=preload("res://main.tscn")
const C=preload("res://core/config.gd")
var failures=0
func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	var args=OS.get_cmdline_user_args()
	if args.is_empty() or not args[0].is_absolute_path() or not DirAccess.dir_exists_absolute(args[0]):
		printerr("Pass an existing absolute output folder")
		quit(1)
		return
	var app=Game.instantiate()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	app.set_process_input(false)
	for i in 3:
		var target=args[0].path_join("test-" + str(i) + ".avi")
		if FileAccess.file_exists(target):
			printerr("Test export already exists at "+target)
			failures+=1
			continue
		app.room.open(8,2,i>0,12,i,false)
		if "variants" in args:
			app.room.lobby.special=true
			app.room.lobby.twist=true
			app.reel.tempo=i
		app.room.launch(7777)
		app.goto("match")
		var m=app.room.game
		while m.s.phase!="finish":
			m.tick(C.TICK if m.s.phase=="live" else 0.12,[],{})
			app._sync()
		app.activate("moments")
		await process_frame
		await process_frame
		app.exporter.last_video=""
		app.activate("export_clip")
		var start_ms=Time.get_ticks_msec()
		while app.exporter.pid>=0 and Time.get_ticks_msec()-start_ms<90000:
			await process_frame
		var path=app.exporter.last_video
		if path=="" or app.exporter.pid>=0 or not FileAccess.file_exists(path):
			printerr("Failed to write ",i," / ",app.message)
			failures+=1
			break
		var file=FileAccess.open(path,FileAccess.READ)
		var size=file.get_length()
		var header=file.get_buffer(4).get_string_from_ascii()
		file.close()
		if header!="RIFF" or size<102400 or DirAccess.rename_absolute(path,target)!=OK:
			printerr("Invalid or missing AVI")
			failures+=1
		print(C.TITLES[i]," / ",size," bytes / ",target)
		app._close_reel()
		app._close()
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	if failures==0:
		print("PASS movie export")
	quit(int(failures>0))
