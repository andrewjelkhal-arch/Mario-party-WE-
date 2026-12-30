extends SceneTree
## Real files in an isolated test directory. The player's saves stay untouched.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
const Saves=preload("res://core/saves.gd")
const Room=preload("res://network/room.gd")
var folder="user://test-saves-"+str(OS.get_process_id())+"-"+str(Time.get_ticks_usec())
var absolute=ProjectSettings.globalize_path(folder)
var passed=0
var failed=0
var loads=0

func check(ok: bool,what: String) -> bool:
	if ok:passed+=1
	else:
		if failed<9:printerr("FAIL ",what)
		failed+=1
	return ok

func _initialize() -> void:
	if DirAccess.make_dir_recursive_absolute(absolute)!=OK:
		quit(1)
		return
	integrity()
	archived()
	permits()
	wait_restore()
	paired_order()
	held_claim()
	for game in C.TITLES.size():
		for course in 4: arena_checkpoint(game,course)
	for duo in [false,true]:
		for locals in [1,2,4]:
			roundtrip(duo,locals)
	credit()
	missing_inputs()
	sealed_offers()
	call_deferred("through_menu")

func cleanup() -> void:
	for file in DirAccess.get_files_at(folder):
		if file.begins_with("bullion-") and file.ends_with(".sav"):
			DirAccess.remove_absolute(absolute.path_join(file))
	DirAccess.remove_absolute(absolute)
	if failed==0:print("PASS saves / ",passed," checks / ",loads," deterministic restores")
	else:printerr("Saves failed ",failed)
	quit(1 if failed else 0)

func integrity() -> void:
	var store=Saves.new()
	store.setup(folder)
	var room=Room.new()
	room.open(4,1,false,4,-1)
	room.launch(141)
	var dev=[-2]
	check(store.observe(room,dev) and store.slots.has("auto"),"first automatic save")
	check(store.save("manual",room,dev),"independent manual save")
	room.game._roll()
	check(store.observe(room,dev) and store.serials.auto==2,"next transition")
	var broken=FileAccess.open(store._path("auto",2),FileAccess.WRITE)
	broken.store_8(0)
	broken.close()
	var after=Saves.new()
	after.setup(folder)
	check(after.serials.auto==1 and after.damage.has("auto"),"fall back through torn write")
	check(after.slots.get("manual",{}).get("phase")=="roll","manual unaffected")
	check(after.save("auto",room,dev) and not after.damage.has("auto"),"repair next generation")
	var record=after.read("auto")
	if not record.is_empty():
		var cases=[
			func(r):r.state.seats[0].pos=C.SPACES,
			func(r):r.state.lots[0].owner=2,
			func(r):r.state.accounts[0].erase("cash"),
			func(r):r.state.priority[1]=r.state.priority[0],
			func(r):r.state.round_order.clear(),
			func(r):r.paired_draw=1,
			func(r):r.state.receipts=[{"rows":[]}],
			func(r):r.private.decisive_at.erase(0),
			func(r):r.private.deck=[-1],
			func(r):r.state.duration=INF,
			func(r):r.state.epoch=-1,
			func(r):r.devices.append(-2);r.locals.append(1)
		]
		for i in cases.size():
			var copy=record.duplicate(true)
			cases[i].call(copy)
			check(not Saves._valid(copy),"catch broken nested field %d"%i)
		# A valid digest is insufficient if a generation contains unusable
		# game data (for example a structurally incompatible update).
		var unreadable=record.duplicate(true)
		unreadable.state.accounts[0].history=[]
		var bytes=var_to_bytes(unreadable)
		var damaged=FileAccess.open(after._path("auto",2),FileAccess.WRITE)
		damaged.store_buffer(Saves._hash(bytes))
		damaged.store_buffer(bytes)
		damaged.close()
		var fallback=after.read("auto")
		check(fallback.get("serial")==1 and after.damage.has("auto"),"recover previous generation for malformed account")
		check(after.save("auto",room,dev) and not after.damage.has("auto"),"repair malformed generation")
		record.state.lots[0].owner=12
		check(not after._write("auto",record),"invalid owner refused")
		record.format=91
		check(not Saves._valid(record),"version rejected")
	check(after.erase("auto") and after.read("auto").is_empty(),"clear auto including backup")
	room.mode="host"
	check(not after.save("manual",room,dev),"network host never saved")
	room.mode="client"
	check(not after.save("manual",room,dev),"network client never saved")
	room.mode="couch"
	room.launch_lesson()
	check(not after.save("manual",room,dev),"lesson never saved")
	room.open(4,1,false,4,2)
	room.launch(345)
	check(not after.save("manual",room,dev),"practice never saved")
	room.stop()

func paired_order() -> void:
	var room=Room.new()
	var store=Saves.new()
	store.setup(folder)
	room.open(8,1,false,12,-1)
	room.launch(188366)
	var dev=[-2]
	var match_number=room.state.priority.duplicate()
	check(room.game.balanced_turns,"fresh match uses current draw")
	check(store.save("manual",room,dev),"save turn policy")
	var entry=store.read("manual")
	entry.erase("paired_draw")
	var legacy=Room.new()
	check(store._write("auto",entry),"earlier save format")
	check(store.restore("auto",legacy,dev)==dev and not legacy.game.balanced_turns,"preserve old draw")
	var expected=[]
	for k in 12:
		room.state.round=k+1
		legacy.state.round=k+1
		room.game._round()
		legacy.game._round()
		check(legacy.state.turn==match_number[C.FULL_OPENERS[k%8]],"original rotation "+str(k))
		expected.append(room.state.round_order.duplicate())
	room.stop()
	legacy.stop()
	check(store.restore("manual",room,dev)==dev and room.game.balanced_turns,"restore current rotation")
	for k in 12:
		room.state.round=k+1
		room.game._round()
		check(room.state.round_order==expected[k],"exact round after resume "+str(k))
	room.stop()

func held_claim() -> void:
	var room=Room.new()
	var store=Saves.new()
	store.setup(folder)
	room.open(8,4,false,12,-1)
	room.assign_couch([0,1,4,5])
	room.launch(20484)
	preload("res://../tests/held.gd").prepare(room.game)
	room.choose(0,room.state.epoch,"challenge")
	if check(store.save("manual",room,[-2,-1,6,7]),"save dispute on hold"):
		room.stop()
		check(store.restore("manual",room,[-2,-1,6,7])==[-2,-1,6,7],"keep all four inputs")
		room.tick(room.state.timer)
		check(room.state.phase=="roll" and room.game.waiting(room.state),"first-time player still in range")
		room.stop()
		check(store.restore("manual",room,[-2,-1,6])==[-2,-1,6],"restore with missing input")
		check(room.game.seated==[0,1,4],"restore uses real seats immediately")
		room.tick(room.state.timer)
		check(room.state.phase=="owner" and room.state.actor==4,"never wait on the missing player")
	room.stop()

func wait_restore() -> void:
	var room=Room.new()
	var store=Saves.new()
	store.setup(folder)
	room.local_seconds=0
	room.open(4,1,false,12,-1)
	room.launch(7765)
	room.tick(900.0)
	check(room.state.phase=="roll" and room.state.timer<=C.TICK*1.01,"wait on a manual decision")
	check(store.save("manual",room,[-2]),"save untimed")
	room.stop()
	check(store.restore("manual",room,[-2])==[-2],"untimed results survive")
	room.tick(120.0)
	check(room.state.phase=="roll" and room.waits_for_players(),"still untimed after restore")
	room.stop()
	room.local_seconds=60
	check(store.restore("manual",room,[-2])==[-2],"timed local load")
	check(room.state.timer==room.state.duration and room.state.timer==60,"restart a timed window on restore")
	room.tick(2.0)
	check(room.state.phase=="roll","enough time to make a choice")
	room.stop()

func permits() -> void:
	var room=Room.new()
	var store=Saves.new()
	store.setup(folder)
	room.open(8,1,false,12,-1)
	room.launch(7765)
	var s=room.state
	for j in [5,6]:B.buy(s,0,j)
	s.round=C.PERMIT_ROUNDS.front()
	room.game._turn()
	if check(s.projects.front()==7 and store.save("manual",room,[-2]),"save an expansion choice"):
		var entry=store.read("manual")
		check(entry.state.projects==s.projects,"all permit options preserved")
		entry.state.projects=B.projects(s,0,false)
		check(entry.state.projects.size()==2 and Saves._valid(entry),"earlier floor-only choice still works")
		entry.state.projects.append(10)
		check(not Saves._valid(entry),"reject foreign permit choices")
	room.stop()

func arena_checkpoint(game: int,course: int) -> void:
	var room=Room.new()
	var store=Saves.new()
	store.setup(folder)
	room.open(8,1,true,12,-1)
	room.launch(636+game*100+course)
	var s=room.state
	room.game.venues[game]=course
	room.game._finale(game)
	for i in 8:room.game.decide(i,s.epoch,"bet",i/2,C.MIN_STAKE)
	room.game._brief()
	room.game._stage("live",s.arena.duration)
	for i in 795:room.game.tick(C.TICK,[],{})
	var label="%s course %d"%[C.TITLES[game],course]
	if not check(s.phase=="live" and store.save("manual",room,[-1]),"midgame "+label):return
	var record=store.read("manual")
	var invalid=record.duplicate(true)
	invalid.state.bets[0].pick=9999
	check(not Saves._valid(invalid),"impossible bet "+label)
	invalid=record.duplicate(true)
	invalid.state.contest.sides[0][0]=1
	check(not Saves._valid(invalid),"impossible roster "+label)
	invalid=record.duplicate(true)
	invalid.state.arena.actors.erase(0)
	check(not Saves._valid(invalid),"missing contestant "+label)
	invalid=record.duplicate(true)
	match game:
		0:invalid.state.arena.actors[0].p.x=INF
		1:invalid.state.arena.actors[0].rock=555
		2:invalid.state.arena.cars[0].gunner=7
	check(not Saves._valid(invalid),"impossible physics state "+label)
	var copy=Room.new()
	if not check(store.restore("manual",copy,[-1])==[-1],"resume "+label):return
	loads+=1
	for i in 3000:
		room.game.tick(C.TICK,[],{})
		copy.game.tick(C.TICK,[],{})
		if s.phase=="result":break
	check(s.phase=="result" and s==copy.state and copy.game.rng.state==room.game.rng.state,"identical finish "+label)
	check(store.save("manual",room,[-1]),"settled "+label)
	room.stop()
	copy.stop()

func restore(store,room,devices: Array) -> bool:
	var backup=Room.new()
	if not check(store.save("auto",room,devices),"write "+room.state.phase):return false
	var actual=store.restore("auto",backup,devices)
	if not check(actual==devices,"restore "+room.state.phase):return false
	loads+=1
	check(room.lobby==backup.lobby and room.seats==backup.seats,"roster, identities and controller order")
	check(room.game.rng.state==backup.game.rng.state,"random stream preserved")
	for key in Saves.PRIVATE_FIELDS:
		check(backup.game.get(key)==room.game.get(key),"private "+key)
	if not check(room.state==backup.state,"round trip "+room.state.phase):return false
	room.stop()
	return true

func roundtrip(duo: bool,locals: int) -> void:
	var anchor=Room.new()
	var live=Room.new()
	var store=Saves.new()
	store.setup(folder)
	var inputs=[-1,-2,2,0].slice(0,locals)
	var stages={}
	for room in [anchor,live]:
		room.open(8,locals,duo,4,-1,false,C.NET_PORT,locals%3)
		room.swap_seats(0,6,room.lobby_version)
		room.face(6,5)
		room.launch(771+locals+int(duo))
	var last=-1
	var clock=0
	while live.state.phase!="finish" and clock<120000:
		var s=live.state
		var dt=C.TICK if s.phase=="live" else 0.125
		var key=s.phase
		if s.phase=="live":
			key+=str(s.arena.game)+("_late" if s.arena.t>22 else "_early")
		if s.epoch!=last or clock%300==0:
			last=s.epoch
			if not check(anchor.state==live.state,"exact simulation at "+key):break
			if not stages.has(key):
				stages[key]=true
				if not restore(store,live,inputs):break
				var replacement=store.restore("auto",live,inputs)
				if not check(replacement==inputs,"replacement match open"):break
		anchor.game.tick(dt,[],{})
		live.game.tick(dt,[],{})
		clock+=1
	check(live.state.get("phase")=="finish" and live.state==anchor.state,"all closing accounts and awards")
	check(store.observe(live,inputs) and not store.slots.has("auto"),"finished match retired")
	live.stop()
	anchor.stop()

func missing_inputs() -> void:
	var store=Saves.new()
	store.setup(folder)
	var room=Room.new()
	room.open(6,4,false,8,-1)
	room.launch(920)
	check(room.assign_couch([5,2,0,4]),"fixture with non-sequential devices")
	check(store.save("manual",room,[5,-2,9,-1]),"preserve two keyboards and two pads")
	room.stop()
	check(store.restore("manual",room,[-2,-1])==[-2,-1],"retain available keyboards")
	check(room.seats==[2,4] and store.covered==[5,0],"only missing pads become bots")
	room.stop()
	check(store.restore("manual",room,[-2,-1,3])==[3,-2,-1],"spare controller assigned")
	check(room.seats==[5,2,4] and store.covered==[0] and store.replaced==[5],"replacement reported")
	room.stop()
	check(store.restore("manual",room,[-2,-1,5,9])==[5,-2,9,-1],"hardware restored")
	check(room.seats==[5,2,0,4] and store.replaced.is_empty() and store.covered.is_empty(),"all seats available")
	room.stop()
	store.erase("manual")

func credit() -> void:
	var room=Room.new()
	room.open(4,3,true,4,-1)
	room.launch(1)
	var s=room.state
	B.account(s,0).cash=0
	room.game._prepare(0,[[0,1],[2,3]],true,-1,-1,[0],15,1)
	check(B.stake(s,s.contest.sides,0,0,20,true),"outstanding credit")
	var store=Saves.new()
	store.setup(folder)
	check(store.save("manual",room,[-2,-1,0]),"keep loan")
	room.stop()
	check(store.restore("manual",room,[-2,-1])==[-2,-1],"fallback to available controls")
	if not room.state.is_empty():
		check(room.seats==[0,1] and not room.lobby.players[2].online,"bot covers missing device")
		check(B.account(room.state,0).debt==B.debt_due() and room.state.bets.size()==1,"credit once")
		B.settle(room.state,-1,[],0)
		check(B.account(room.state,0).debt==0 and B.account(room.state,0).cash==0,"void restores after load")
	room.stop()

func sealed_offers() -> void:
	var room=Room.new()
	room.open(8,2,true,12,-1)
	room.launch(417)
	room.state.number=room.state.round_order.find(4)
	room.game._turn()
	room.state.seats[4].pos=1
	room.game.seated=[0,1]
	room.game._land()
	room.game.decide(4,room.state.epoch,"list")
	check(room.choose(0,room.state.epoch,"bid",0,180),"offer sent")
	var store=Saves.new()
	store.setup(folder)
	check(store.save("manual",room,[-2,-1]),"save during auction")
	room.stop()
	check(store.restore("manual",room,[-2,-1])==[-2,-1],"load during auction")
	check(room.game.sealed=={0:180} and room.state.sale.bids=={},"price private before reveal")
	room.game.tick(C.DECISION_SECONDS,range(8),{})
	check(room.state.phase=="hammer" and room.state.sale.price==180 and room.state.lots[1].owner==0,"offer honored on return")
	room.stop()

func through_menu() -> void:
	var app=preload("res://main.tscn").instantiate()
	app.test_mode=true
	root.add_child(app)
	app.set_physics_process(false)
	app.saves.setup(folder)
	await process_frame
	await process_frame
	app.activate("local")
	app.activate("connect")
	app.activate("launch")
	app._poll_room()
	app._sync()
	if not check(app.page=="match" and app.saves.slots.has("auto"),"app tracks automatic state"):
		cleanup()
		return
	var earlier=app.room.state.duplicate(true)
	app.show_menu("pause")
	await process_frame
	await process_frame
	var save_button=app.ui.cards.filter(func(card):return card.id=="bookmark")
	check(save_button.size()==1,"manual slot visible in pause menu")
	if save_button.size()==1:
		var finger=InputEventScreenTouch.new()
		finger.position=save_button.front().rect.get_center()
		finger.pressed=true
		app._input(finger)
		finger.pressed=false
		app._input(finger)
	check(app.modal=="save_confirm" and app.save_target=="manual_write","Save a copy reaches the manual slot, separate from a highlight")
	app.activate("save_approve")
	app.back()
	app.room.game._roll()
	app._sync()
	app.show_menu("pause")
	app.activate("leave")
	app.activate("return_title")
	app.activate("continue")
	check(app.page=="saves" and app.saves.slots.auto.phase=="move","automatic saved on leave")
	app.activate("read_manual")
	check(app.modal=="save_confirm","opening a different match warns about auto")
	app.activate("save_approve")
	check(app.room.state==earlier and app.modal=="pause" and app.saves.slots.auto.phase=="move","manual opens paused, automatic stays intact")
	app.activate("resume")
	check(app.saves.slots.auto.phase=="roll" and not app.session.closed and app.session.book=={},"resumed game excluded from uninterrupted sessions")
	app._close()
	app.activate("local")
	app.activate("connect")
	app.activate("launch")
	check(app.modal=="save_confirm" and app.room.state.is_empty(),"protect previous auto")
	app.back()
	check(app.modal=="" and app.page=="lobby" and app.saves.slots.has("auto"),"cancel preserves save")
	app._close()
	app.activate("continue")
	for id in ["manual","auto"]:
		app.activate("delete_"+id)
		app.activate("save_approve")
	check(app.saves.slots.is_empty() and app.page=="home","deleting last save opens title")
	for copy in 2:
		var invalid=FileAccess.open(app.saves._path("auto",copy),FileAccess.WRITE)
		invalid.store_8(0)
		invalid.close()
	app.saves.read("auto")
	app.activate("continue")
	check(app.saves.damage.has("auto") and app.page=="saves" and app.ui.focus=="back","unreadable slot defaults to back")
	app.activate("delete_auto")
	app.back()
	check(app.modal=="" and app.ui.focus=="delete_auto" and app.saves.damage.has("auto"),"cancel without deleting")
	app.activate("delete_auto")
	app.activate("save_approve")
	check(app.page=="home" and not app.saves.has_entries(),"clear unreadable generations on request")
	await process_frame
	await process_frame
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	cleanup()

func archived() -> void:
	for duo in [true,false]:
		var room=Room.new()
		var store=Saves.new()
		store.setup(folder)
		room.open(8,1,duo,C.MAX_ROUNDS,-1)
		room.launch(802)
		var s=room.state
		var last={}
		for tick in 1500:
			if s.phase=="finish":break
			if s.phase=="live":
				for frame in 15:room.game.tick(C.TICK,[],{})
				room.game._resolve()
			elif s.phase=="result" and s.round==C.MAX_ROUNDS and s.contest.finale:
				last=s.duplicate(true)
				break
			else:room.game.tick(s.timer,[],{})
		if check(not last.is_empty() and not s.archive.is_empty(),"complete 15-round archive"):
			var first=B.Bills.get_bill(s,B.Bills.count(s)-1)
			var original=s.duplicate(true)
			var old_size=B.Bills.count(s)
			if restore(store,room,[-2]):
				var restored=Room.new()
				check(store.restore("auto",restored,[-2])==[-2],"recover deep history")
				check(restored.state==original and B.Bills.count(restored.state)==old_size,"retain the last result")
				check(B.Bills.get_bill(restored.state,old_size-1)==first and first.round==1,"read the opening round")
				restored.stop()
		room.stop()
