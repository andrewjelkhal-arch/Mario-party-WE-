extends SceneTree
## End-to-end interaction with the game scene. Only the clock and input are
## external, no debug choice helpers and no direct edits to the match.
# A synthetic button event alone does not add a device to the OS inventory.
# Install an actual seat in that inventory for the controller-only join.
class Game:
	extends "res://main.gd"
	var connected_pad=false
	func available_devices() -> Array:
		return [-2,-1,0] if connected_pad else [-2,-1]
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
var app
var passed=0
var failed=0
var visited={}
var modes={}
var frames=0
var last_epoch=-1
var plays=0
var present=0
var captures=""
var tick_div=120
var labels=0
var too_wide={}
var too_small={}

func measure(label: String,size_px: int,width: float,box: float) -> void:
	labels+=1
	if width>box:
		too_wide[label]=[size_px,width,box]
	if size_px<15 and label!="$":too_small[label]=[size_px,width,box]

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("capture="):
			captures=arg.trim_prefix("capture=")
		if arg.begins_with("step="):
			tick_div=maxi(1,int(arg.trim_prefix("step=")))
	call_deferred("start")

func expect(ok: bool,why: String) -> void:
	if not ok:
		failed+=1
		printerr("FAIL ",why," / ",app.page," ",app.modal," ",app.room.state.get("phase","")," ",app.ui.focus)
	else:
		passed+=1

func draw() -> void:
	await process_frame
	await process_frame
	present+=1
	audit_nav()
	if captures!="":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(captures+"/%05d.png"%present)

func mouse(id: String) -> void:
	for card in app.ui.cards:
		if card.id!=id:
			continue
		var pos=card.rect.get_center()
		expect(app.ui.point_id(pos)==id,"unobstructed target "+id)
		var e=InputEventMouseButton.new()
		e.position=pos
		e.button_index=MOUSE_BUTTON_LEFT
		e.pressed=true
		app._input(e)
		e.pressed=false
		app._input(e)
		return
	expect(false,"missing button "+id)

func key(value: int,press: bool=true) -> void:
	var e=InputEventKey.new()
	e.keycode=value
	e.physical_keycode=value
	e.pressed=press
	app._input(e)

func tap(value: int) -> void:
	key(value)
	key(value,false)

func stick(pad_id: int,button: int) -> void:
	var e=InputEventJoypadButton.new()
	e.device=pad_id
	e.button_index=button
	e.pressed=true
	app._input(e)
	e.pressed=false
	app._input(e)

var checked_layouts={}
var total_buttons=0
func audit_nav() -> void:
	if app.modal=="" and (app.page=="lobby" or not app.in_menu()):return
	var ui=app.ui
	var cards=ui.cards
	if cards.size()<2:return
	var stamp=hash(cards)
	if checked_layouts.has(stamp):return
	checked_layouts[stamp]=true
	total_buttons+=cards.size()
	var focus=ui.focus
	var pointer=ui.use_mouse
	var edges={}
	var ids=cards.map(func(x):return x.id)
	var label=app.page+"/"+app.modal
	expect(focus in ids,"valid focus in "+label)
	for id in ids:
		var links=[]
		for dir in app.Pad.DIRS:
			ui.focus=id
			ui.nav(dir)
			if ui.focus not in links:links.append(ui.focus)
		edges[id]=links
	var misses={}
	for start in ids:
		var found=[start]
		var pos=0
		while pos<found.size():
			for nxt in edges[found[pos]]:
				if nxt not in found:found.append(nxt)
			pos+=1
		for id in ids:
			if id not in found and not misses.has(id):misses[id]=start
	expect(misses.is_empty(),"every control reachable by direction "+str(misses))
	ui.focus=focus
	ui.use_mouse=pointer

func validate_menu() -> void:
	var ids=[]
	for card in app.ui.cards:
		expect(Rect2(0,0,1600,900).encloses(card.rect),"visible target "+card.id)
		expect(card.id not in ids,"unique target "+card.id)
		ids.append(card.id)
		expect(app.ui.point_id(card.rect.get_center())==card.id,"not covered "+card.id)
	visited[app.page+"/"+app.modal]=true

func spectator_controls() -> void:
	var strip=preload("res://ui/duel_strip.gd")
	for active in 3:
		for watching in range(1,C.MAX_LOCAL-active+1):
			var area=strip.calls(active,watching)
			var reserved=[area]
			if active==0:reserved.append(strip.REACT)
			for j in active:reserved.append(strip.controls(active,j))
			for panel in reserved:
				expect(strip.FOOT.encloses(panel),"spectator and athlete controls stay off the track")
				for other in reserved:
					if panel!=other:
						expect(not panel.grow(2).intersects(other.grow(2)),"room between live panels")
			var previous=Rect2()
			for j in watching:
				var card=strip.ticket(area,watching,j)
				expect(area.encloses(card) and not card.grow(4).intersects(previous),"distinct watcher tickets")
				previous=card
				var a=strip.option(card,0)
				var b=strip.option(card,1)
				expect(not a.grow(2).intersects(b.grow(2)),"opposite picks never overlap")
				for button in [a,b]:
					expect(card.encloses(button.grow(3)) and button.size.x>=125 and button.size.y>=40,"minimum target size")

func start() -> void:
	seed(725144)
	spectator_controls()
	app=Game.new()
	app.test_mode=true
	app.ui.measure=measure
	root.add_child(app)
	app.set_physics_process(false)
	# All gestures for this test go through _input below, independent
	# of the current location of the user's physical pointer.
	app.set_process_input(false)
	await draw()
	expect(app.page=="home","title")
	expect(app.ui.cards.any(func(card):return card.id=="learn"),"guided duel appears without saved games")
	validate_menu()
	stick(0,JOY_BUTTON_DPAD_DOWN)
	expect(app.ui.focus=="host","directional nav")
	stick(0,JOY_BUTTON_DPAD_UP)
	expect(app.ui.focus=="local","go back up")
	mouse("guide")
	await draw()
	validate_menu()
	for number in [3,1,2,0]:
		mouse("chapter"+str(number))
		await draw()
		expect(app.guide_page==number,"direct guide tab")
		validate_menu()
	for j in app.CHAPTERS.size():
		tap(KEY_ENTER)
		await draw()
	expect(app.page=="home","guide completed with keyboard")
	mouse("settings")
	await draw()
	validate_menu()
	mouse("bindings")
	await draw()
	validate_menu()
	mouse("map04")
	await draw()
	validate_menu()
	tap(KEY_ENTER)
	expect(app.listen_key=="map04" and app.editing.label(-2,4)=="Space","cannot take second keyboard input")
	tap(KEY_G)
	await draw()
	expect(app.listen_key=="" and app.editing.label(-2,4)=="G","new primary prompt")
	mouse("zone+")
	mouse("pad_sides")
	mouse("pad_vibe")
	expect(app.editing.vibration==1 and app.pad.vibration==0,"vibration is opt-in")
	mouse("pad_vibe")
	mouse("save_keys")
	await draw()
	expect(app.modal=="" and app.page=="settings" and app.pad.deadzone==27 and app.pad.flipped and app.pad.vibration==2,"commit controller changes")
	expect(app.pad.label(-2,4)=="G" and app.pad.label(1,4)=="B","active labels reflect new actions")
	mouse("bindings")
	await draw()
	mouse("map10")
	await draw()
	tap(KEY_ESCAPE)
	expect(app.modal=="bindings" and app.listen_key=="","cancel just one assignment")
	await draw()
	mouse("restore_keys")
	mouse("cancel")
	await draw()
	expect(app.pad.label(-2,4)=="G" and app.pad.vibration==2,"discarded edits do not affect a saved map")
	mouse("bindings")
	await draw()
	mouse("restore_keys")
	mouse("save_keys")
	await draw()
	expect(app.pad.label(-2,4)=="Space" and not app.pad.flipped and app.pad.deadzone==22 and app.pad.vibration==0,"original controls restored")
	mouse("music-")
	await draw()
	expect(app.prefs.music==56,"volume")
	mouse("access")
	await draw()
	validate_menu()
	for pref in ["contrast","large","dig_toggle"]:
		mouse("set_"+pref)
		await draw()
		expect(app.prefs[pref],"enable "+pref)
	var old=ConfigFile.new()
	expect(app._saved_clock(old)==30 and app.prefs.decision_seconds==30,"default decision time")
	old.set_value("user","extra_time",true)
	expect(app._saved_clock(old)==60,"preserve longer reading time")
	old.set_value("user","untimed",true)
	expect(app._saved_clock(old)==0,"preserve local no limit")
	for value in [15,30,60,0,-1,100,"15"]:
		old.set_value("user","decision_seconds",value)
		expect(app._saved_clock(old)==(value if value in [15,30,60,0] else 30),"load timer safely")
	mouse("set_decision_seconds")
	await draw()
	expect(app.room.local_seconds==60 and app.ui.large and app.ui.contrast,"accessibility updates immediately")
	mouse("set_decision_seconds")
	await draw()
	expect(app.room.untimed,"local play can wait for a decision")
	mouse("back")
	await draw()
	expect(app.page=="settings" and app.modal=="" and app.ui.focus=="access","keyboard focus after accessibility")
	mouse("access")
	await draw()
	for pref in ["contrast","large","dig_toggle"]:
		mouse("set_"+pref)
		await draw()
	for seconds in [15,30]:
		mouse("set_decision_seconds")
		await draw()
		expect(app.room.local_seconds==seconds,"restore default local time")
	tap(KEY_ESCAPE)
	await draw()
	mouse("voice-")
	await draw()
	expect(app.prefs.voice==60,"announcer level")
	mouse("set_subtitles")
	await draw()
	expect(app.prefs.subtitles,"announcer text")
	mouse("set_motion")
	await draw()
	expect(app.prefs.motion,"reduced motion")
	mouse("set_motion")
	if "readability" in OS.get_cmdline_user_args():
		mouse("access")
		await draw()
		mouse("set_contrast")
		mouse("set_large")
		await draw()
		tap(KEY_ESCAPE)
		await draw()
	tap(KEY_ESCAPE)
	await draw()
	mouse("join")
	await draw()
	validate_menu()
	app.join_code="https://"+"w".repeat(105)+".test/#A1C54312"
	await draw()
	mouse("show_invite")
	await draw()
	mouse("clear")
	await draw()
	for ch in "127.0.0.1:26142#ABCDE123":
		var e=InputEventKey.new()
		e.unicode=ch.unicode_at(0)
		e.pressed=true
		app._input(e)
	expect(app.join_code=="127.0.0.1:26142#ABCDE123","join field")
	await draw()
	await keypad()
	tap(KEY_SPACE)
	await draw()
	expect(app.page=="setup","open local with Space")
	validate_menu()
	mouse("skill-")
	await draw()
	expect(app.skill==0,"choose casual bots")
	mouse("skill+")
	await draw()
	expect(app.skill==C.NORMAL,"restore regular bots")
	for setting in ["60 sec","No limit","15 sec","30 sec"]:
		mouse("set_decision_seconds")
		await draw()
		expect(app.ui.decision_style()==setting,"cycle local decision windows")
		for seats in range(C.MIN_PLAYERS,C.MAX_PLAYERS+1):
			for n in C.ROUND_OPTIONS:
				var estimate=C.planning_time(seats,n)
				var bounds=C.PLAN_MINUTES[n][seats-C.MIN_PLAYERS]
				expect(estimate=="Active play ~%d–%d min"%bounds,"match planning range")
				expect((app.ui.match_time(seats,n,false)==estimate)==(setting in ["No limit","30 sec"]),"online clocks fall back to 30 for unlimited")
				var local=app.ui.match_time(seats,n,true)
				expect((local==estimate)==(setting=="30 sec"),"custom decision clocks suppress standard estimate")
				var note=app.ui.length_tip(seats,n,true)
				expect(not note.is_empty() and (setting!="No limit" or not note.contains("Fast rolls")),"valid planning hint")
	mouse("locals+")
	await draw()
	expect(app.locals==2 and app.devices==[-2,-1],"shared keyboard")
	if app.device_limit()==2:expect(app.ui.focus=="locals-","at the keyboard limit, keep focus on the same field")
	var original_focus=app.ui.focus
	stick(0,JOY_BUTTON_RIGHT_SHOULDER)
	expect(app.ui.focus!=original_focus,"next control on shoulder")
	stick(0,JOY_BUTTON_LEFT_SHOULDER)
	expect(app.ui.focus==original_focus,"previous control on shoulder")
	for j in app.ui.cards.size():tap(KEY_TAB)
	expect(app.ui.focus==original_focus,"Tab cycles the setup screen")
	mouse("device0+")
	expect(app.devices[0]==-1 and app.devices[1]==-2,"swap keyboard assignments")
	await draw()
	mouse("device0-")
	mouse("duo")
	await draw()
	mouse("count+")
	await draw()
	expect(app.count==6 and app.duo,"even size for pairs")
	mouse("length4")
	mouse("connect")
	await draw()
	validate_menu()
	expect(app.page=="lobby" and app.room.lobby.count==6,"open lobby")
	mouse("rules")
	await draw()
	validate_menu()
	for seconds in [60,0,15,30]:
		mouse("rule_clock")
		await draw()
		expect(app.proposal.clock==seconds and app.room.lobby.clock==30,"preview clocks without changing the active lobby")
	mouse("rule_arena1")
	await draw()
	mouse("rule_alternate")
	await draw()
	validate_menu()
	mouse("rule_seats+")
	await draw()
	mouse("apply_rules")
	await draw()
	expect(app.room.lobby.count==8 and app.practice==1 and app.room.lobby.twist,"switch to a practice course in place")
	mouse("rules")
	await draw()
	mouse("rule_board")
	mouse("rule_seats-")
	await draw()
	mouse("apply_rules")
	await draw()
	expect(app.room.lobby.count==6 and app.practice==-1 and app.rounds==4 and app.room.lobby.duo,"switch back to full board")
	tap(KEY_S)
	expect(app.ui.focus=="arrange","keyboard reaches seating")
	tap(KEY_S)
	expect(app.ui.focus=="controls","keyboard reaches controller assignments")
	tap(KEY_SPACE)
	await draw()
	validate_menu()
	expect(app.modal=="controls","lobby controls open")
	mouse("bindings")
	await draw()
	tap(KEY_ESCAPE)
	await draw()
	expect(app.modal=="controls" and app.ui.focus=="bindings","key map returns to input assignment")
	mouse("device0+")
	expect(app.devices==[-1,-2],"lobby switch without moving people")
	mouse("device0-")
	mouse("resume")
	await draw()
	expect(app.modal=="" and app.devices==[-2,-1] and app.ui.focus=="controls","close room inputs")
	tap(KEY_RIGHT)
	await draw()
	expect(app.room.lobby.players[1].face==2,"second player's cast")
	mouse("hero1-")
	await draw()
	expect(app.room.lobby.players[1].face==1,"swap back")
	mouse("arrange")
	await draw()
	validate_menu()
	mouse("slot1")
	await draw()
	mouse("slot4")
	await draw()
	expect(app.room.seats==[0,4] and app.device(4)==-1,"local players on opposing teams")
	expect(app.room.lobby.players[4].face==1,"moved with avatar")
	mouse("slot4")
	await draw()
	mouse("slot1")
	await draw()
	tap(KEY_ESCAPE)
	await draw()
	expect(app.room.seats==[0,1] and app.modal=="","put original team back")
	mouse("launch")
	await draw()
	expect(app.page=="match" and app.room.state.phase=="roll","real match")
	validate_menu()
	mouse("speed")
	await draw()
	var original=app.room.state.timer
	app._physics_process(C.TICK)
	expect(app.prefs.fast_cpu and is_equal_approx(app.room.state.timer,original-C.TICK),"fast bots never accelerate my turn")
	mouse("cheer")
	await draw()
	validate_menu()
	mouse("from")
	await draw()
	mouse("react1")
	expect(app.room.table.bubbles.has(1) and app.room.table.bubbles[1].code==1,"P2 emote")
	tap(KEY_3)
	expect(app.room.table.bubbles.has(0) and app.room.table.bubbles[0].code==2,"P1 quick reaction")
	expect(app.room.state.phase=="roll","social input does not roll")
	await draw()
	var lens=app.inspection
	var gathering=app.stage.occupants[0]
	expect(gathering.size()==app.room.state.seats.size(),"all players arrive at Payday")
	var faces=app.stage.players.filter(func(p):return p.figure.visible)
	expect(faces.size()==1 and gathering.front()==app.room.state.turn,"one clear opener on the stack")
	var bystander=posmod(app.room.state.turn+2,app.room.state.seats.size())
	var card=app.ui.cards.filter(func(c):return c.id=="sheet"+str(bystander)).front()
	var over=InputEventMouseMotion.new()
	over.position=card.rect.get_center()
	over.relative=Vector2(7,2)
	app._input(over)
	await draw()
	expect(app.stage.occupants[0].front()==bystander and app.stage.pointing==bystander,"point to reveal a stacked pawn")
	tap(KEY_TAB)
	await draw()
	tap(KEY_TAB)
	await draw()
	expect(app.stage.occupants[0].front()==app.room.state.turn and app.stage.pointing<0,"parked cursor never picks a wallet after returning")
	app._input(over)
	await draw()
	expect(app.stage.pointing==bystander,"fresh pointer gesture takes control again")
	app._viewport_resized()
	await draw()
	expect(app.stage.pointing<0 and lens.hover<0,"resize releases the old hover")
	app._input(over)
	await draw()
	for k in C.SPACES:
		var center=app.stage.projected(app.stage.points[k]+Vector3.UP*0.62)
		expect(lens.pick(app.stage,center)==k,"project lot "+str(k))
		if k%4:
			expect(lens.pick(app.stage,center+Vector2(0,16))==k,"price tag points to its own lot "+str(k))
	tap(KEY_BRACKETRIGHT)
	await draw()
	expect(lens.pinned==1 and app.stage.pointing<0,"keyboard inspection takes over from pointer")
	stick(0,JOY_BUTTON_LEFT_SHOULDER)
	await draw()
	expect(lens.pinned==0,"gamepad inspect previous lot")
	tap(KEY_ESCAPE)
	expect(lens.pinned==-1 and app.modal=="","clear the pin")
	tap(KEY_ENTER if app.room.state.actor==0 else KEY_SPACE)
	expect(app.room.state.phase=="roll","other keyboard cannot roll for me")
	tap(KEY_TAB)
	await draw()
	validate_menu()
	mouse("sheet2")
	await draw()
	expect(app.sheet==2,"inspect another portfolio")
	tap(KEY_TAB)
	await draw()
	mouse("pause")
	await draw()
	validate_menu()
	var remaining=app.room.state.timer
	app._physics_process(3.7)
	expect(app.room.state.timer==remaining,"offline pause freezes timer")
	mouse("speed")
	expect(not app.prefs.fast_cpu,"can change bot speed from pause")
	await draw()
	mouse("controls")
	await draw()
	validate_menu()
	mouse("device1-")
	expect(app.device(1)==-2 and app.device(0)==-1,"local bindings swap during a pause")
	app._physics_process(2.0)
	expect(app.room.state.timer==remaining,"changing devices cannot spend time locally")
	mouse("resume")
	await draw()
	mouse("resume")
	await draw()
	app.devices[1]=17
	app._joy_changed(17,false)
	await draw()
	validate_menu()
	expect(app.modal=="controls" and app.ui.focus=="device1+","disconnected couch controller requests a replacement")
	mouse("device1+")
	expect(app.devices==[-1,-2],"disconnected device replaced without evicting a keyboard")
	mouse("device1+")
	expect(app.devices==[-2,-1],"restore both devices with no roster changes")
	tap(KEY_ESCAPE)
	await draw()
	expect(app.modal=="pause","safe return from disconnected couch pad")
	mouse("settings")
	await draw()
	await check_quality()
	tap(KEY_ESCAPE)
	await draw()
	expect(app.modal=="pause","return to pause")
	mouse("settings")
	await draw()
	mouse("set_auto_roll")
	tap(KEY_ESCAPE)
	await draw()
	mouse("resume")
	await draw()
	expect(app.modal=="" and app.prefs.auto_roll,"resume with auto roll")
	app._physics_process(0.91)
	expect(app.room.state.phase=="roll","auto roll waits a second")
	app._physics_process(0.10)
	expect(app.room.state.phase=="move","auto roll uses the regular choice")
	app._setting("set_auto_roll")
	await draw()
	mouse("speed")
	await run_match()
	expect(app.session.book.get("fast_bots",false),"report marks fast bot turns")
	app._setting("set_fast_cpu")
	if app.room.state.get("phase")!="finish":
		await finish()
		return
	expect(app.room.state.played>=5,"finales and duel")
	expect(app.room.state.winner==B.standing(app.room.state).front().seat,"top wallet wins")
	for name_text in ["buy","bet","brief","countdown","live","result","finish","owner","handoff"]:
		expect(visited.has(name_text),"visited "+name_text)
	validate_menu()
	expect(app.reel.collection.size()>=3,"one highlight for each sport")
	expect(app.reel.collection.front().manual,"manual bookmark appears first")
	for clip in app.reel.collection:
		expect(clip.end-clip.start<app.reel.LENGTH+0.15,"bounded playback")
		expect(clip.data.size()<190,"bounded storage")
		expect(not clip.info.has("accounts") and not clip.info.has("lobby"),"no account or room info in replay")
	var final_book=app.room.state.duplicate(true)
	mouse("ledger")
	await draw()
	validate_menu()
	expect(app.book_view=="ledger" and app.ledger_page==0,"latest entries from closing bell")
	mouse("transaction0")
	await draw()
	validate_menu()
	expect(app.book_view=="receipts" and app.receipt_index==0,"open the closing receipt directly from the ledger")
	var rent_slip=-1
	for i in B.Bills.count(final_book):
		if not B.Bills.get_bill(final_book,i).claims.is_empty():
			rent_slip=i
			break
	expect(rent_slip>=0,"real game posted rent details")
	for i in rent_slip:
		mouse("previous_bill")
		await draw()
	if rent_slip>=0:
		expect(app.receipt_index==rent_slip,"browse to first rent bill")
		mouse("bill_items")
		await draw()
		validate_menu()
		expect(app.rent_items,"open claim details")
		tap(KEY_ESCAPE)
		await draw()
		expect(not app.rent_items and app.receipt_index==rent_slip,"return to the same receipt")
	tap(KEY_ESCAPE)
	await draw()
	expect(app.book_view=="ledger" and app.ui.focus=="transaction0","return to same highlighted line")
	for i in final_book.accounts.size():
		var seat=B.holder(final_book,i)
		mouse("account"+str(seat))
		await draw()
		expect(app.sheet==seat and app.ledger_page==0,"ledger follows the chosen wallet")
		var postings=app.Ledger.statement(final_book,i)
		var end=(postings.size()-1)/app.UI.STATEMENT_ROWS
		if end>0:
			mouse("oldest")
			await draw()
			expect(app.ledger_page==end,"jump to the opening")
			mouse("ledger-")
			await draw()
			expect(app.ledger_page==end-1,"newer entries")
			mouse("ledger+")
			await draw()
			mouse("latest")
			await draw()
			expect(app.ledger_page==0,"return to latest entries")
	mouse("balances")
	await draw()
	validate_menu()
	mouse("ledger")
	await draw()
	expect(app.room.state==final_book,"transaction history is read-only")
	mouse("resume")
	await draw()
	mouse("trend")
	await draw()
	validate_menu()
	expect(app.history_round==C.QUICK and app.history_view,"history opens on latest closed round")
	mouse("round-")
	await draw()
	mouse("account2")
	mouse("delta")
	await draw()
	expect(app.history_round==C.QUICK-1 and app.sheet==2 and app.history_single,"compare a round on the other wallet")
	expect(app.room.state==final_book,"round review cannot change the match")
	mouse("balances")
	await draw()
	expect(not app.history_view and app.sheet==2,"portfolio retains selection")
	tap(KEY_ESCAPE)
	await draw()
	mouse("summary")
	await draw()
	validate_menu()
	var report=app.session
	expect(report.book.duels==app.room.state.duels,"counts duels")
	expect(report.book.cut+report.book.rig==report.book.duels,"every landlord choice accounted for")
	expect(report.book.games.reduce(func(acc,n):return acc+n,0)==app.room.state.played,"counts all games")
	expect(report.book.human_seats==2 and report.book.automated,"automated sessions cannot pose as real")
	expect(report.book.round_times.size()==4,"round times")
	var scratch=OS.get_user_data_dir()+"/test-reports"
	expect(report.write(scratch),"export report")
	if report.path!="":
		var raw=FileAccess.get_file_as_string(report.path)
		var parsed=JSON.parse_string(raw)
		expect(parsed is Dictionary and parsed.schema==report.SCHEMA,"valid session JSON")
		expect(not "Hampton" in raw and not "pin" in raw and not "token" in raw,"anonymous stats")
		DirAccess.remove_absolute(report.path)
	tap(KEY_ESCAPE)
	await draw()
	var previous_win=app.audio.last_sound.get("victory")
	mouse("moments")
	await draw()
	for i in app.reel.collection.size():
		expect(app.modal=="reel","read-only playback")
		validate_menu()
		mouse("pause_cut")
		await draw()
		expect(app.reel.paused,"pause replay")
		await check_seek()
		mouse("pause_cut")
		for j in 15:
			app._project(1.0/30.0)
		if app.reel.clip.game!=1:
			mouse("lens")
		mouse("next_cut")
		await draw()
	tap(KEY_ESCAPE)
	await draw()
	expect(app.modal=="" and app.room.state==final_book,"replays cannot change settlement")
	expect(app.audio.last_sound.get("victory")==previous_win and app.audio.selected==0,"returning to the standings does not repeat the fanfare")
	mouse("again")
	await draw()
	expect(app.page=="lobby","rematch lobby")
	expect(app.reel.collection.is_empty(),"new room clears clips")
	tap(KEY_ESCAPE)
	await draw()
	tap(KEY_ESCAPE)
	await draw()
	expect(app.page=="home","leave lobby and setup")
	expect(app.reports.size()==1 and app.reports.front()==report,"reports survive leaving a room")
	mouse("recent_reports")
	await draw()
	validate_menu()
	expect(app.modal=="summary" and app.report_view()==report and app.ui.focus=="save_stats","reopen after file removed")
	tap(KEY_ESCAPE)
	await draw()
	expect(app.ui.focus=="recent_reports" and app.modal=="","back to previous reports")
	var count_before=app.last_clips.size()
	expect(count_before>=3,"retain settled clips after leaving")
	mouse("previous_match")
	await draw()
	validate_menu()
	expect(app.modal=="reel" and app.room.mode=="off","open previous match without a room")
	mouse("next_cut")
	await draw()
	expect(app.reel.selected==1,"previous match can play a different clip")
	tap(KEY_ESCAPE)
	await draw()
	expect(app.page=="home" and app.ui.focus=="previous_match" and app.reel.collection.is_empty(),"return to title")
	await walkthrough()
	await drills()
	expect(app.last_clips.size()==count_before,"tutorial never erases the last game")
	for k in 3:
		mouse("arcade")
		await draw()
		validate_menu()
		for n in 4:
			var option="course%d%d"%[k,n]
			app.ui.focus=option
			app.ui.use_mouse=false
			await draw()
			mouse(option)
			await draw()
			expect(app.practice==k and app.course_choice==n and app.page=="setup","direct access "+option)
			mouse("course+")
			await draw()
			expect(app.course_choice==(n+1)%4,"step all practice variants")
			mouse("course-")
			await draw()
			if n==3:
				mouse("connect")
				await draw()
				expect(app.room.lobby.twist and app.room.lobby.special,"course carried into the room")
				tap(KEY_ESCAPE)
				await draw()
			tap(KEY_ESCAPE)
			await draw()
			expect(app.page=="arcade" and app.ui.focus==option,"return to selected course")
		mouse("game"+str(k))
		await draw()
		expect(app.course_choice==0,"poster starts standard course")
		validate_menu()
		mouse("practice_online")
		await draw()
		expect(app.online and app.practice==k,"practice can open a private lobby")
		mouse("practice_local")
		await draw()
		expect(not app.online and app.practice==k,"local practice remains selectable")
		mouse("connect")
		await draw()
		mouse("launch")
		await draw()
		expect(app.room.state.get("practice")==k,"practice id "+str(k))
		if k==0 and app.room.seats.size()==1:
			expect(not app.room.start_practice(),"launch cannot accidentally dismiss briefing")
			app._physics_process(C.PRACTICE_SKIP_AFTER+0.02)
			await draw()
			mouse("practice_ready")
			expect(app.room.state.phase=="countdown","solo can start early")
		await run_match()
		expect(app.room.state.get("winner",-1)>=0,"practice winner")
		expect(not app.session.closed and app.session.book.is_empty(),"no practice reports")
		if k==0:
			mouse("again")
			await draw()
			expect(app.room.state.phase=="brief" and not app.room.state.arena.twist,"repeat practice on same course")
			await run_match()
		mouse("switch_course")
		await draw()
		expect(app.room.state.phase=="brief","instant replay practice")
		expect(app.room.state.arena.twist,"new rules on rematch")
		await run_match()
		expect(app.room.state.phase=="finish","alternate game plays to finish")
		mouse("switch_course")
		await draw()
		for hazard in [false,true]:
			expect(app.room.state.arena.twist==hazard and app.room.state.arena.special,"new scoring objective with selected hazards")
			await run_match()
			expect(app.room.state.phase=="finish","new objective plays to finish")
			mouse("switch_course")
			await draw()
		expect(not app.room.state.arena.twist and not app.room.state.arena.special,"return to normal rules")
		if k==2:
			# Do not lose an explicitly bookmarked run on an early exit.
			for phase in ["brief","countdown"]:
				expect(app.room.state.phase==phase,"correct lead-in "+phase)
				app._physics_process(app.room.state.timer+C.TICK)
			for step in 95:app._physics_process(C.TICK)
			tap(KEY_F8)
			expect(app.reel.marked.size()==1,"bookmark before exit")
		tap(KEY_ESCAPE)
		await draw()
		mouse("leave")
		await draw()
		validate_menu()
		mouse("return_title")
		await draw()
		expect(app.page=="home","exit practice")
		if k==2:
			mouse("previous_match")
			await draw()
			expect(app.reel.clip.info.summary.get("unfinished",false),"unfinished recording has no verdict")
			app._seek(app.reel.clip.end)
			await draw()
			tap(KEY_ESCAPE)
			await draw()
			expect(app.page=="home","return from a partial clip")
	expect(modes.size()==3,"all games and views loaded")
	expect(visited.has("tap_miner"),"tap-to-dig scenario ran")
	expect(app.reports.size()==1,"lessons and practices never replace reports")
	await report_pages(report)
	await finish()

func report_pages(fixture) -> void:
	# Exercise paging with anonymous copies of the completed test report.
	var prior=app.session
	for i in 7:
		app.session=preload("res://core/report.gd").new()
		app.session.book=fixture.book.duplicate(true)
		app.session.book.code="%016x"%i
		app.session.closed=true
		app._keep_report()
		app._keep_report()
		app._keep_report()
	app.session=prior
	await draw()
	expect(app.reports.size()==fixture.ARCHIVE_LIMIT,"bounded report history")
	mouse("recent_reports")
	await draw()
	validate_menu()
	for i in [6,5,4,3,2,6]:
		expect(app.report_view().book.code=="%016x"%i,"newest first, then wrap")
		mouse("report+")
		await draw()
	mouse("report-")
	await draw()
	expect(app.report_view().book.code=="%016x"%6,"reverse")
	mouse("resume")
	await draw()
	expect(app.modal=="" and app.ui.focus=="recent_reports","reports return to title")

func check_swing(feed) -> void:
	# All split-screen variants use the same camera-space half plane.
	# Sweep the full arc of the swing and several phases of the idle bob.
	var plane=Vector3(0,1,-feed.PICK_SLOPE)
	var highest=-INF
	var nearest=-INF
	for i in 53:
		for j in 13:
			feed._swing_pick(j*0.317,i/52.0)
			var pose=feed.tool.transform
			for point in feed.tool_bounds:
				var projected=pose*point
				highest=maxf(highest,plane.dot(projected))
				nearest=maxf(nearest,projected.z)
	expect(feed.tool_bounds.size()>=8 and highest<=0.0001,"pick never obscures a lane cost")
	expect(nearest < -feed.camera.near,"entire swing stays beyond the near clip plane")

func check_quality() -> void:
	var world=app.stage
	var state=var_to_bytes(app.room.state)
	var scene=app.scene
	var book=app.parked
	for low in [true,false]:
		mouse("set_low")
		mouse("set_motion")
		await draw()
		expect(app.stage==world and app.parked==book,"retain every scene on a graphics change")
		expect(world.reduced==low and app.stage_low==low,"graphics and motion switch immediately")
		if book!=null:expect(book.high!=low and app.parked_low==low and book.lamps[0].shadow_enabled!=low,"cached board quality")
		if scene!=3:
			expect(world.get_node("KeyLight").shadow_enabled!=low,"main shadow setting")
		else:
			for feed in world.feeds.values():
				expect(feed.get_viewport().get_parent().stretch_shrink==(2 if low else 1),"mine resolution changes in place")
				expect(feed.reduced==low,"motion for each split-screen camera")
		if scene==1:
			expect(world.high!=low,"board quality")
			if world.rivals!=null:
				expect(world.rivals.size.x==(576 if low else 864),"wagering portrait resolution")
		elif scene==4:
			expect((world.treads==null)==low,"tire marks follow graphics quality")
		if low:
			app.budget.scaled=true
			app._viewport_resized()
			await draw()
			if scene==3:
				for feed in world.feeds.values():
					var lens=feed.get_viewport()
					expect(is_equal_approx(lens.scaling_3d_scale,app.budget.scale_for(lens.size.y)),"separate camera scale in the mine")
			elif scene>0:
				expect(is_equal_approx(root.scaling_3d_scale,app.budget.scale_for(minf(root.size.y,root.size.x*9.0/16.0))),"adaptive 3D scale")
		else:
			expect(not app.budget.scaled and is_equal_approx(root.scaling_3d_scale,1.0),"quality restores native resolution")
			if scene==3:
				for feed in world.feeds.values():
					expect(is_equal_approx(feed.get_viewport().scaling_3d_scale,1.0),"restore every camera")
		expect(var_to_bytes(app.room.state)==state,"graphics do not change the paused match")

func run_match() -> void:
	last_epoch=-1
	var city=0
	var returned=false
	var elapsed=0.0
	var paced=false
	while not app.room.state.is_empty() and elapsed<1350.0:
		var s=app.room.state
		if s.epoch!=last_epoch:
			last_epoch=s.epoch
			await draw()
			validate_menu()
			visited[s.phase]=true
			if app.scene==1:
				if city==0: city=app.stage.get_instance_id()
				if app.room.state.played>0:
					returned=true
					expect(city==app.stage.get_instance_id() and app.stage.camera.current,"same city and active camera")
			if s.phase=="finish":
				expect(app.parked==null,"finish releases the city")
				expect(s.practice>=0 or returned,"restored the city at least once")
				break
			if s.phase=="live":
				expect((s.practice>=0 and app.parked==null) or (s.practice<0 and app.parked and not app.parked.is_inside_tree()),"run only the contest world")
				if s.contest.game==1 and s.contest.finale and s.practice<0 and not visited.has("handoff"):
					visited.handoff=true
					var raw=var_to_bytes(s)
					tap(KEY_ESCAPE)
					await draw()
					mouse("controls")
					await draw()
					for team in [[0],[0,1]]:
						mouse("lineup")
						await draw()
						validate_menu()
						mouse("take1")
						await draw()
						expect(app.room.seats!=team,"no changes on preview")
						mouse("apply_lineup")
						await draw()
						expect(app.modal=="controls" and app.room.seats==team,"pass P2 to/from a bot during live play")
						expect(app.stage.feeds.size()==team.size(),"rebuild split-screen on handoff")
					tap(KEY_ESCAPE)
					await draw()
					tap(KEY_ESCAPE)
					await draw()
					expect(app.modal=="" and var_to_bytes(s)==raw,"handing off never changes the race")
					expect(app.session.book.get("lineup_changes",0)==2,"count both handoffs in playtest")
					expect(app.session.book.human_min==1 and app.session.book.seat_interruptions==0,"handoff is not a network interruption")
				if s.contest.game==1 and not modes.has(1):
					check_swing(app.stage.feeds.values()[0])
				if not modes.has(s.contest.game):
					tap(KEY_ESCAPE)
					await draw()
					mouse("settings")
					await draw()
					await check_quality()
					mouse("access")
					await draw()
					validate_menu()
					tap(KEY_ESCAPE)
					await draw()
					expect(app.modal=="settings","pause settings stay open after accessibility")
					tap(KEY_ESCAPE)
					await draw()
					tap(KEY_ESCAPE)
					await draw()
					expect(app.modal=="","leave settings during a live game")
				if s.contest.game==1 and s.practice==1 and not s.contest.twist:
					app.prefs.dig_toggle=true
					tap(KEY_SPACE)
					for n in 8:expect(app.pad.move(-2,true).a,"tap sustains mining")
					tap(KEY_SPACE)
					expect(not app.pad.move(-2,true).a,"next tap stops immediately")
					tap(KEY_SPACE)
					tap(KEY_ESCAPE)
					expect(not app.pad.move(-2,true).a,"pause interrupts mining")
					tap(KEY_ESCAPE)
					app.prefs.dig_toggle=false
					visited.tap_miner=true
				modes[s.contest.game]=true
				expect(app.stage!=null and app.scene==s.contest.game+2,"correct 3D scene")
				key(KEY_SPACE)
				key(KEY_D)
				key(KEY_ENTER)
				key(KEY_LEFT)
			elif s.phase=="result":
				for which in [KEY_SPACE,KEY_D,KEY_ENTER,KEY_LEFT]:
					key(which,false)
			elif s.phase=="bet" or s.phase=="market":
				if s.phase=="bet" and not s.contest.finale and not visited.has("portraits"):
					visited.portraits=true
					tap(KEY_ESCAPE)
					await draw()
					mouse("settings")
					await draw()
					await check_quality()
					tap(KEY_ESCAPE)
					await draw()
					tap(KEY_ESCAPE)
					await draw()
				tap(KEY_UP)
				tap(KEY_S)
				for i in [1,0]:
					var eligible=not app.orders.values(s,i).is_empty()
					tap(KEY_ENTER if i==1 else KEY_SPACE)
					if eligible:
						expect(app.orders.chosen(s,i),"valid wager locked")
				await draw()
			elif s.phase in app.PRIMARY and s.actor in app.room.seats:
				var epoch=s.epoch
				if s.phase=="roll" and not s.projects.is_empty():
					var options=s.projects.duplicate()
					app.prefs.auto_roll=true
					app._physics_process(C.AUTO_ROLL_SECONDS+0.1)
					app.prefs.auto_roll=false
					expect(s.epoch==epoch,"auto roll preserves permit decision")
					if options.size()>1:
						tap(KEY_D if s.actor==0 else KEY_RIGHT)
						expect(app.project_index==1,"keyboard cycles lots")
						mouse("property-")
						expect(app.project_index==0,"click returns to most exposed lot")
					tap(KEY_F if s.actor==0 else KEY_SLASH)
					expect(s.built==options[0] and s.phase=="move","permit key builds then rolls")
				elif s.actor==0:
					if s.phase=="owner":
						mouse("act_rig")
					else:
						mouse("act_"+app.PRIMARY[s.phase])
				else:
					tap(KEY_ENTER)
				expect(app.room.state.epoch>epoch,"local keyboard or mouse chose "+s.phase)
		s=app.room.state
		var dt=C.TICK if s.phase=="live" else 0.10
		if s.phase=="live" and s.arena.t>=5.0 and s.arena.t<5.0+C.TICK and s.practice<0 and s.played==0:
			tap(KEY_F8)
			expect(app.reel.marked.size()==1,"bookmark a live moment")
		var test_speed=not paced and app.prefs.fast_cpu and s.phase=="move" and s.turn not in app.room.seats and s.timer>dt*3
		var before=s.timer if test_speed else 0.0
		app._physics_process(dt)
		if test_speed:
			paced=true
			expect(is_equal_approx(s.timer,before-2*dt),"twice as fast on a bot move")
		frames+=1
		elapsed+=dt
		if frames%tick_div==0:
			await draw()
		if failed>12:
			break
	expect(elapsed<1350.0,"terminates")
	expect(paced or not app.prefs.fast_cpu or app.room.state.practice>=0,"observed bot speed in a real local game")
	print("Session ",plays," • ",roundi(elapsed),"s • ",app.room.state.get("played",0)," games")
	plays+=1

func finish() -> void:
	expect(labels>20000 and too_wide.is_empty(),"labels fit their allocated widths")
	expect(too_small.is_empty(),"labels stay at 15 design pixels or larger")
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	print("Label counts ",labels," • overflow ",too_wide.size()," • under 15px ",too_small.size())
	if not too_wide.is_empty():print("Wide ",too_wide)
	if not too_small.is_empty():print("Small ",too_small)
	print("Navigation ",checked_layouts.size()," layouts / ",total_buttons," controls")
	print("UI checks ",passed," passed, ",failed," failed, ",frames," input steps • ",present," rendered states")
	if not failed:
		print("PASS app")
	quit(int(failed>0))

func walkthrough() -> void:
	mouse("guide")
	await draw()
	for route in ["pay","challenge","rig","cut"]:
		mouse("learn")
		await draw()
		var s=app.room.state
		expect(s.get("lesson",false) and app.room.mode=="couch","lesson is local only")
		var seen=-1
		for step in 6450:
			if s.phase=="finish":break
			if s.epoch!=seen:
				seen=s.epoch
				await draw()
				validate_menu()
				if route=="challenge" and s.phase in ["roll","bet","brief"]:
					tap(KEY_ESCAPE)
					await draw()
					mouse("guide")
					await draw()
					expect(app.modal=="guide" and app.guide_page==["roll","bet","brief"].find(s.phase),"contextual guide chapter")
					tap(KEY_ESCAPE)
					await draw()
					tap(KEY_ESCAPE)
					await draw()
					expect(app.modal=="" and s.epoch==seen,"exit guide without spending a turn")
				if s.actor==0 and s.phase in app.PRIMARY:
					var action={"roll":"roll","buy":"pass" if route in ["pay","challenge"] else "buy",
						"owner":route,"rent":route}[s.phase]
					app._physics_process(24.0)
					expect(s.epoch==seen,"no lesson decision deadline")
					mouse("act_"+action)
				elif s.phase=="bet":
					app._physics_process(21.0)
					expect(s.bets.size()==3 and s.phase=="bet","no tutorial wager timeout")
					mouse("order0_4")
				elif s.phase=="brief":
					app._physics_process(18.0)
					expect(s.phase=="brief","read instructions without timer")
					mouse("lesson_ready")
			app._physics_process(C.TICK)
		await draw()
		validate_menu()
		expect(s.phase=="finish" and not s.market_open,"lesson settles "+route)
		expect(s.lesson_paid==(route=="pay") and s.played==int(route!="pay"),"lesson outcome")
		expect(s.lesson_role==("landlord" if route in ["rig","cut"] else "challenger"),"chosen role")
		expect(not app.session.closed,"lessons stay out of the scorecard")
	for role in ["challenger","landlord"]:
		mouse("other_lesson")
		await draw()
		var state=app.room.state
		var owner=0 if role=="landlord" else 1
		expect(state.lesson_role==role and state.phase==("owner" if role=="landlord" else "rent") and state.actor==0,"skip directly to other role")
		expect(state.lots[2].owner==owner and B.worth(state,0)==C.START_CASH and state.contract.owner==owner,"opening deed and finances preserved")
		if owner==0:mouse("act_cut")
		else:mouse("act_pay")
		for step in 5300:
			if state.phase=="finish":break
			if state.phase=="bet":app.activate("order0_4")
			if state.phase=="brief":app.activate("lesson_ready")
			app._physics_process(C.TICK)
		await draw()
		expect(state.phase=="finish","alternate lesson finishes "+role)
	mouse("exit")
	await draw()
	expect(app.page=="home" and app.locals==2,"restore original seat setup")

func choose_on_pad(target: String) -> void:
	for step in app.ui.cards.size():
		if app.ui.focus==target:
			stick(0,JOY_BUTTON_A)
			return
		stick(0,JOY_BUTTON_RIGHT_SHOULDER)
	expect(false,"missing controller action")

func keypad() -> void:
	var previous=app.join_code
	app.back()
	await draw()
	expect(app.page=="home" and app.join_code.is_empty(),"discard the invite on leaving Join")
	mouse("join")
	await draw()
	app.join_code=previous
	choose_on_pad("keypad")
	await draw()
	validate_menu()
	choose_on_pad("key_clear")
	stick(0,JOY_BUTTON_B)
	await draw()
	expect(app.join_code==previous and app.modal=="","cancel keeps original entry")
	choose_on_pad("show_invite")
	await draw()
	expect(app.join_masked,"hide the entered invite")
	app.prefs.hide_key=true
	await draw()
	expect(not app.ui.cards.any(func(card):return card.id=="show_invite"),"streamer mode removes reveal action")
	app.activate("show_invite")
	expect(app.join_masked,"cannot reveal in streamer mode")
	app.prefs.hide_key=false
	await draw()
	# Enter on the highlighted Clear action must not initiate a connection.
	for k in app.ui.cards.size():
		if app.ui.focus=="clear":break
		stick(0,JOY_BUTTON_LEFT_SHOULDER)
	tap(KEY_ENTER)
	expect(app.page=="join" and app.join_code.is_empty(),"clear keyboard focus")
	await draw()
	var host=preload("res://network/room.gd").new()
	var port=39000+OS.get_process_id()%14000
	for offset in 8:
		if host.open(4,1,false,C.QUICK,-1,true,port+offset):break
	expect(host.connected,"create private test room")
	if not host.connected:
		app._close()
		await draw()
		return
	app.connected_pad=true
	choose_on_pad("keypad")
	await draw()
	choose_on_pad("key_3")
	stick(0,JOY_BUTTON_X)
	expect(app.keypad.draft.is_empty(),"controller delete")
	stick(0,JOY_BUTTON_START)
	expect(app.modal=="keypad","partial key cannot be used")
	var invite="127.0.0.1:"+str(host.port)+"#"+host.pin
	for ch in invite:choose_on_pad("key_"+ch)
	await draw()
	validate_menu()
	expect(app.keypad.ready() and app.keypad.draft==invite,"controller assembles a direct address")
	expect(not app.keypad.preview(true).contains(host.pin),"hidden in private preview")
	stick(0,JOY_BUTTON_START)
	await draw()
	expect(app.join_masked and app.ui.focus=="connect" and app.page=="join" and app.join_code==invite,"check seats before joining")
	stick(0,JOY_BUTTON_A)
	for step in 180:
		host.tick(C.TICK)
		app._physics_process(C.TICK)
		if app.page=="lobby":break
		OS.delay_usec(700)
	expect(app.room.connected and app.page=="lobby" and app.room.seats==[1],"controller-only loopback")
	expect(app.join_code.is_empty() and app.keypad.draft.is_empty(),"no old link in the guest lobby")
	expect(app.devices==[0] and app.device(1)==0,"joining pad owns its guest seat")
	app._close()
	app.connected_pad=false
	app._joy_changed(0,false)
	host.stop()
	await draw()

func check_seek() -> void:
	var clip=app.reel.clip
	var mid=(clip.start+clip.end)*0.5
	mouse("seek_cut")
	await draw()
	expect(absf(app.reel.playhead-mid)<0.01 and app.reel.paused and not app.reel.dragging,"point on timeline")
	tap(KEY_BRACKETLEFT)
	expect(absf(app.reel.playhead-mid+0.25)<0.01,"keyboard seek")
	app.ui.focus="seek_cut"
	stick(0,JOY_BUTTON_DPAD_RIGHT)
	expect(absf(app.reel.playhead-mid)<0.01,"controller seek")
	stick(0,JOY_BUTTON_A)
	expect(absf(app.reel.playhead-clip.moment.moment_at)<0.01,"jump to highlight")
	app._seek(clip.start)
	await draw()
	var a=app.reel.state.arena
	expect(app.audio.last_event==a.event.get("t",-1.0),"skip old impact audio on seek")
	match a.game:
		0:
			for i in a.actors:
				var p=app.stage.actors[i].root.position
				expect(Vector2(p.x,p.z).distance_to(a.actors[i].p)<0.001,"place brawler at selected instant")
			expect(app.stage.effects.cloud.visible_instance_count==0,"clear old roof debris")
		1:
			for i in app.stage.feeds:
				var tunnel=app.stage.feeds[i]
				expect(tunnel.damp_z==a.actors[i].z and tunnel.damp_x==a.actors[i].x,"match tunnel camera to row")
				expect(app.audio.previous[i]==a.actors[i].hits,"skip past dig sounds")
				expect(tunnel.dust.cloud.visible_instance_count==0,"clear old dust")
		2:
			for i in a.cars.size():
				var p=app.stage.cars[i].root.position
				expect(Vector2(p.x,p.z).distance_to(a.cars[i].p)<0.001,"place driver at selected instant")
			expect(not app.stage.treads or app.stage.treads.active==0,"clear old tire marks")
	for k in 3:
		mouse("tempo_cut")
		await draw()
		expect(app.reel.tempo==(k+1)%3,"replay speed selection")

func drills() -> void:
	var seats=app.devices.duplicate()
	var number=app.locals
	var inputs=app.pad.bindings[0]
	tap(inputs[0])
	mouse("arcade")
	await draw()
	for game in 3:
		mouse("drill"+str(game))
		await draw()
		expect(app.room.training() and app.room.seats==[0] and app.locals==1 and not app.can_save(),"single-player lesson")
		if not app.room.training():return
		var s=app.room.state
		var d=s.drill
		for part in 3:
			validate_menu()
			expect(app.ui.focus=="drill_go" and app.in_menu(),"next lesson focus")
			if game==0 and part==0:
				mouse("drill_go")
				await draw()
				tap(KEY_ESCAPE)
				await draw()
				mouse("drill_retry")
				await draw()
				expect(app.modal=="" and app.room.training(),"restart from pause")
				key(inputs[4])
				for k in 42:app._physics_process(C.TICK)
				key(inputs[4],false)
				expect(d.release and s.arena.t==0,"ignore a menu press held through the transition")
				for k in 8:app._physics_process(C.TICK)
				key(inputs[0])
				for k in 215:app._physics_process(C.TICK)
				key(inputs[0],false)
				await draw()
				expect(d.state=="miss","failed attempt explains what to change")
			tap(inputs[4])
			app._physics_process(C.TICK)
			await draw()
			expect(s.phase=="live" and d.part==part,"drill responds to menu confirm")
			tap(KEY_F8)
			tap(KEY_TAB)
			expect(app.modal=="" and app.reel.current.is_empty(),"no table or bookmarks during drills")
			for step in 201:
				if s.phase!="live":break
				if game==0:
					if part==1:
						if step==74:tap(inputs[5])
					else:
						if step==0:key(inputs[1])
						if step==24:
							key(inputs[1],false)
							tap(inputs[4])
				elif game==1:
					if step==0:key(inputs[1 if part==2 else 0])
					if step==11:key(inputs[5 if part==1 else 4])
				else:
					if step==0:
						key(inputs[1])
						if part!=1:key(inputs[4])
					if part==1 and step==36:tap(inputs[5])
				app._physics_process(C.TICK)
				if step in [14,40,75]:await draw()
			for code in inputs:key(code,false)
			await draw()
			expect(d.state in ["pass","done"] and d.earned==part+1,"playable lesson "+str(game)+"."+str(part)+" / "+str(d))
			if d.state not in ["pass","done"]:return
		expect(app.ui.focus=="drill_play","offer the real round")
		if game==2:
			tap(inputs[4])
			await draw()
			expect(app.page=="match" and not app.room.training() and app.room.state.contest.game==2 and app.room.state.duo,"start the standard team race")
			for k in 60:app._physics_process(C.TICK)
			await draw()
			mouse("practice_ready")
			await draw()
			expect(app.room.state.phase=="countdown","play opens regular practice")
			tap(KEY_ESCAPE)
			await draw()
			mouse("leave")
			await draw()
			mouse("return_title")
			await draw()
			expect(app.page=="home" and app.devices==seats and app.locals==number,"return after practice with original devices")
			return
		mouse("drill_again")
		await draw()
		expect(app.room.state.drill.earned==0 and app.in_menu(),"replay from the start")
		mouse("drill_back")
		await draw()
		expect(app.page=="arcade" and app.ui.focus=="drill"+str(game) and app.devices==seats and app.locals==number,"practice restores all devices")
	tap(KEY_ESCAPE)
	await draw()
