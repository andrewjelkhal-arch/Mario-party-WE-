extends "res://../tests/app.gd"
## Use a fresh directory and full input routing. No writes to real keeps.
const SetList=preload("res://../tests/replay_set.gd")
const Shelf=preload("res://replay/shelf.gd")
var folder="user://test-browser-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
var absolute=ProjectSettings.globalize_path(folder)
var store
var clips=[]

func target(id: String) -> Rect2:
	for card in app.ui.cards:
		if card.id==id:return card.rect
	return Rect2()

func contact(id: String) -> void:
	var r=target(id)
	expect(r.has_area(),"touch "+id)
	if r.has_area():finger(r.get_center())

func finger(point: Vector2) -> void:
	var e=InputEventScreenTouch.new()
	e.position=point
	e.index=0
	e.pressed=true
	app._input(e)
	e.pressed=false
	app._input(e)

func browse() -> void:
	var drive=app.reel
	expect(not target("previous_match").has_area(),"empty home")
	app.last_clips=[clips[2]]
	expect(app.unsaved_work(),"unsaved manual bookmark")
	app._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await draw()
	expect(app.modal=="quit" and app.ui.focus=="resume","window close warns before losing bookmark")
	tap(KEY_ESCAPE)
	app.last_clips=[clips[0]]
	await draw()
	mouse("previous_match")
	await draw()
	expect(not target("keep_cut").has_area(),"unavailable storage hides keep")
	tap(KEY_ESCAPE)
	await draw()
	store.setup(folder)
	mouse("previous_match")
	await draw()
	mouse("pause_cut")
	await draw()
	var stamp=drive.playhead
	contact("keep_cut")
	await draw()
	expect(store.has(drive.clip) and app.library.count(app.last_clips)==1,"kept once")
	contact("keep_cut")
	await draw()
	expect(app.library.panel=="remove" and app.ui.focus=="stay_cut","safe default")
	var clear=target("remove_cut")
	validate_menu()
	finger(drive.TIMELINE.get_center())
	tap(KEY_BRACKETRIGHT)
	await draw()
	expect(drive.playhead==stamp and app.library.panel=="remove","block hidden controls")
	tap(KEY_ESCAPE)
	await draw()
	expect(store.has(drive.clip) and drive.paused and drive.playhead==stamp,"cancel")
	mouse("keep_cut")
	await draw()
	contact("remove_cut")
	await draw()
	expect(clear.has_area() and store.entries.is_empty() and drive.collection.size()==1,"still recent")
	expect(app.modal=="reel" and app.library.panel.is_empty() and drive.paused,"remains paused")
	mouse("keep_cut")
	await draw()
	mouse("resume")
	await draw()
	expect(app.ui.focus=="previous_match" and app.modal=="","back home")
	app.last_clips=[]
	store.setup(folder)
	await draw()
	mouse("previous_match")
	await draw()
	expect(drive.collection.size()==1 and drive.clip.data==clips[0].data,"fresh session")
	tap(KEY_TAB)
	mouse("browse_cut")
	await draw()
	validate_menu()
	expect(app.library.panel=="browse" and drive.paused,"browse stops playback")
	mouse("play_cut0")
	await draw()
	expect(app.library.panel.is_empty() and not drive.paused,"return to exact play")
	mouse("keep_cut")
	await draw()
	mouse("remove_cut")
	await draw()
	expect(app.modal=="" and app.ui.focus=="local" and not target("previous_match").has_area(),"last removal returns home")

func dense() -> void:
	app.prefs.large=true
	app.prefs.contrast=true
	for n in range(1,17):
		if n>8:expect(store.keep(clips[n-1]),"additional keep")
		app.last_clips=clips.slice(0,mini(n,8))
		await draw()
		mouse("previous_match")
		await draw()
		mouse("browse_cut")
		await draw()
		expect(app.library.panel=="browse" and app.ui.cards.size()==n+1,"all "+str(n))
		validate_menu()
		for k in n:
			app.ui.focus="play_cut"+str(k)
			app.ui.use_mouse=false
			await draw()
		if n==16:break
		tap(KEY_ESCAPE)
		await draw()
		tap(KEY_ESCAPE)
		await draw()
	expect(store.entries.size()==8,"capacity")
	app._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	await draw()
	expect(app.modal=="quit" and not app.library.active and app.last_clips.size()==8,"window close unwinds without mixing libraries")
	tap(KEY_ESCAPE)
	await draw()
	mouse("previous_match")
	await draw()
	mouse("browse_cut")
	await draw()
	contact("play_cut15")
	await draw()
	expect(app.reel.selected==15 and store.has(app.reel.clip),"direct to last saved")
	mouse("next_cut")
	await draw()
	expect(app.reel.selected==0 and not store.has(app.reel.clip),"wrap")
	mouse("keep_cut")
	await draw()
	expect(app.library.panel=="browse" and app.message.contains("full"),"direct to management on full")
	mouse("play_cut8")
	await draw()
	mouse("keep_cut")
	await draw()
	mouse("remove_cut")
	await draw()
	expect(app.reel.selected==8 and app.reel.collection.size()==15 and store.entries.size()==7,"advance after removal")
	mouse("browse_cut")
	await draw()
	contact("play_cut0")
	await draw()
	mouse("keep_cut")
	await draw()
	expect(store.entries.size()==8 and app.library.count(app.last_clips)==15,"new keep with no duplicate")
	mouse("resume")
	await draw()
	expect(app.last_clips.size()==8 and app.reel.collection.is_empty(),"home source untouched")
	app.prefs.large=false
	app.prefs.contrast=false

func during_game() -> void:
	var room=app.room
	app.last_clips=[]
	expect(room.open(4,1,false,C.ROUNDS,2),"practice")
	room.launch(2002)
	var m=room.game
	var s=room.state
	app.goto("match")
	m._stage("live",s.arena.duration)
	while s.phase=="live":
		m.tick(C.TICK,[],{})
		app._sync()
	m._after_game()
	app._sync()
	var source=app.reel.collection
	var book=var_to_bytes(s)
	await draw()
	mouse("moments")
	await draw()
	expect(app.reel.collection.size()==source.size()+store.entries.size(),"play earlier save from results")
	mouse("prev_cut")
	await draw()
	expect(store.has(app.reel.clip),"choose older replay")
	mouse("resume")
	await draw()
	expect(is_same(app.reel.collection,source) and app.last_clips.size()==source.size(),"only this match on exit")
	expect(var_to_bytes(s)==book,"settlement unchanged")
	mouse("moments")
	await draw()
	mouse("browse_cut")
	await draw()
	room.stop()
	app.goto("home")
	await draw()
	expect(not app.library.active and app.library.panel=="" and not app.audio.booth.replay,"room closed during review")
	expect(app.last_clips.size()==source.size(),"room closure preserves recent")

func start() -> void:
	clips=SetList.plays(0,16)
	app=Game.new()
	app.test_mode=true
	app.ui.measure=measure
	root.add_child(app)
	store=app.library.shelf
	app.set_physics_process(false)
	app.set_process_input(false)
	await draw()
	await browse()
	await dense()
	await during_game()
	expect(too_wide.is_empty() and too_small.is_empty(),"legible "+str(too_wide)+" "+str(too_small))
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	if DirAccess.dir_exists_absolute(absolute):
		for path in DirAccess.get_files_at(store.folder):
			if path.begins_with("replay-"):DirAccess.remove_absolute(store.folder.path_join(path))
		DirAccess.remove_absolute(store.folder)
		DirAccess.remove_absolute(absolute)
	print("Player ",passed," passed / ",failed," failed / ",labels," labels / ",total_buttons," controls")
	if not failed:print("PASS replay browser")
	quit(int(failed>0))
