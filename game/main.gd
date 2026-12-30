extends Node
## Application shell. The authoritative match has no dependency on rendering.
const C=preload("res://core/config.gd")
const Press=preload("res://core/press.gd")
const B=preload("res://core/bank.gd")
const Ledger=preload("res://core/ledger.gd")
const Room=preload("res://network/room.gd")
const Pad=preload("res://controls.gd")
const Mix=preload("res://mix.gd")
const Auction=preload("res://core/auction.gd")
const Orders=preload("res://ui/orders.gd")
const UI=preload("res://ui/display.gd")
const SCENES=[preload("res://view/vault.gd"),preload("res://view/board.gd"),
	preload("res://view/roof.gd"),preload("res://view/cave.gd"),preload("res://view/track.gd")]
const PRIMARY={"roll":"roll","buy":"buy","upgrade":"upgrade","rent":"challenge","owner":"cut"}
const SECONDARY={"buy":"pass","upgrade":"pass","rent":"pay","owner":"rig"}
const CONFIG="user://preferences.cfg"
var prefs={"music":61,"fx":80,"voice":65,"subtitles":false,"motion":false,"low":false,"hide_key":false,"fullscreen":false,
	"auto_roll":false,"reactions":true,"fast_cpu":false,"contrast":false,"large":false,
	"decision_seconds":C.DECISION_SECONDS,"dig_toggle":false}
var thumbs=[
	preload("res://assets/previews/0.png"),
	preload("res://assets/previews/1.png"),
	preload("res://assets/previews/2.png"),
	preload("res://assets/previews/3.png"),
	preload("res://assets/previews/4.png"),
	preload("res://assets/previews/5.png"),
	preload("res://assets/previews/6.png"),
	preload("res://assets/previews/7.png"),
	preload("res://assets/previews/8.png"),
	preload("res://assets/previews/9.png"),
	preload("res://assets/previews/10.png"),
	preload("res://assets/previews/11.png"),
	preload("res://assets/previews/12.png")
]
var room=Room.new()
var saves=preload("res://core/saves.gd").new()
var save_target=""
var restore_pending=false
var resumed=false
var session=preload("res://core/report.gd").new()
var reports=[]
var report_index=0
var reel=preload("res://replay/highlights.gd").new()
# One finished game's public, in-memory cuts. Starting another round or
# being sent back to the lobby must not take away the chance to export.
var last_clips=[]
var library=preload("res://replay/library.gd").new()
var movie_mode=false
var web_clip=preload("res://replay/web.gd").new()
var exporter=preload("res://replay/export.gd").new()
var predictor=preload("res://network/presentation.gd").new()
const Surface=preload("res://surface.gd")
var surface=Surface.new()
var last_touch=false
var hover_point=Surface.NONE
var pad=Pad.new()
var pad_test=preload("res://ui/pad_test.gd").new()
var pad_blocked=false
var tablet=OS.has_feature("ios")
var feedback=preload("res://feedback.gd").new()
var keypad=preload("res://ui/keypad.gd").new()
var editing=Pad.new()
var binding_origin=""
var listen_key=""
var binding_tip=""
var orders=Orders.new()
var lineup=preload("res://ui/lineup.gd").new()
var inspection=preload("res://ui/inspection.gd").new()
var audio=Mix.new()
var ui=UI.new()
var page="home"
var modal=""
var origin=""
const CHAPTERS=["Board","Betting","Minigames","Controls"]
var guide_page=0
var count=4
var duo=false
var rounds=C.ROUNDS
var skill=C.NORMAL
var locals=1
var devices=[-2]
var online=false
var practice=-1
var course_choice=0
var from_invite=false
var join_code="":
	set(value):
		from_invite=false
		join_code=value
		if value.is_empty():join_masked=false
var join_masked=false
var showing=0
var selected_player=-1
var arrange_version=-1
var proposal={}
var latest_device=-2
# A solo player can go from the title to their first roll with one input.
# Direct seat changes and couch groups take precedence over that convenience.
var seats_chosen=false
var previous_seats={}
var practice_book=preload("res://core/practice_book.gd").new()
var trial=preload("res://core/trial.gd").new()
var trial_choice=0
var quick_input=-2
var sheet=0
var medal_page=-1
var finish_time=0.0
var book_view=""
var receipt_index=0
var ledger_page=0
var deed_page=0
var ledger_link=""
var rent_items=false
var history_view=false
var history_round=0
var history_single=false
var first=true
var project_index=0
var message=""
var message_time=0.0
var t=0.0
var stage=null
var stage_low=false
var budget=preload("res://view/budget.gd").new()
var cast_frame=0
# Hide the city during a contest. Detaching also removes its camera, lights
# and environment. The cache never crosses a match or a graphics change.
var parked=null
var parked_low=false
var scene=-1
var shown_game=-1
var shown_epoch=-1
var automatic_sent=false
var fast_duel=false
var reaction_tray=false
var house_view=false
var recent_press={}
var reaction_from=-1
var subject=0
var confirming_group=0
var confirming_version=-1
var test_mode=false
var hub=null
var browser=null
const Link=preload("res://network/local_link.gd")
var can_share=false
var guest_only=false
var tab_seat=preload("res://network/browser_seat.gd").new()
var launching_room=false

func _ready() -> void:
	var args=OS.get_cmdline_user_args()
	if "--party-service" in args and DisplayServer.get_name()=="headless" and not OS.has_feature("web"):
		set_process_input(false)
		set_process(false)
		hub=preload("res://network/hub.gd").new()
		var index=args.find("--party-service")+1
		if index>=args.size() or hub.listen(int(args[index]))!=OK:
			printerr("Could not open the local WebSocket service.")
			get_tree().quit(1)
		else:
			print("Private party service ready")
		return
	if DisplayServer.get_name()!="headless":
		if preload("res://view/table_art.gd").prepare():
			cast_frame=4+C.MAX_PLAYERS*4
		else:
			push_warning("Using live geometry. Regenerate first_table.res with npm run build:models.")
	var check_link="--verify-link" in args and not OS.has_feature("web")
	var verify="--verify-local" in args
	movie_mode=not tablet and exporter.is_movie()
	test_mode=test_mode or verify or check_link or movie_mode
	if tablet:
		surface.detected=true
		prefs.low=true
	if OS.has_feature("web"):
		browser=JavaScriptBridge.get_interface("Party")
		if browser:
			surface.detected=bool(browser.touch)
			pad_blocked=bool(browser.padBlocked)
			guest_only=bool(browser.guestOnly)
		prefs.low=true
	can_share=not tablet and Link.installed()
	get_window().size_changed.connect(_viewport_resized)
	if not test_mode:
		_load_prefs()
		if not OS.has_feature("web") or OS.is_userfs_persistent():
			saves.setup()
			practice_book.setup()
			library.shelf.setup()
		if browser: prefs.fullscreen=false
		_window()
	room.local_seconds=prefs.decision_seconds
	Input.joy_connection_changed.connect(_joy_changed)
	add_child(audio)
	audio.settings(prefs)
	if not movie_mode:
		audio.song(0)
	var layer=CanvasLayer.new()
	layer.layer=12
	add_child(layer)
	layer.add_child(ui)
	ui.attach(self)
	ui.focus="join" if guest_only else "continue" if not saves.slots.is_empty() else "local"
	if not saves.damage.is_empty():
		toast("A save was damaged. Only verified matches are available.")
	elif not library.shelf.broken.is_empty():
		toast("Could not open a kept replay. Its file was left alone.")
	get_tree().auto_accept_quit=false
	var initial_code=str(browser.takeKey()) if browser else ""
	if not initial_code.is_empty():
		open_invitation(initial_code)
	elif browser and not test_mode:
		var saved=tab_seat.recall(browser,room)
		if not saved.is_empty():
			devices=saved
			locals=devices.size()
			online=true
			goto("waiting")
	if movie_mode:
		set_process_input(false)
		set_physics_process(false)
		var data=exporter.load_pass()
		if data.is_empty():
			printerr("Invalid highlight cache.")
			get_tree().quit(1)
			return
		for key in ["music","fx","motion"]:
			prefs[key]=data[key]
		audio.settings(prefs)
		audio.export_time=0.0
		reel.collection=[data.clip]
		reel.wide=data.wide
		reel.tempo=data.get("tempo",0)
		_watch(0)
		if reel.selected<0:
			get_tree().quit(1)
		return
	if check_link:
		await preload("res://link_probe.gd").new().run(self)
	elif verify:
		var suite=preload("res://diagnostics.gd").new()
		await suite.run(self)

func _load_prefs() -> void:
	var file=ConfigFile.new()
	if file.load(CONFIG)!=OK:
		return
	pad.load_map(file.get_value("inputs","map",{}))
	var chosen=file.get_value("inputs","surface",-1)
	if chosen is int:surface.select_mode(chosen)
	for k in prefs:
		if k=="decision_seconds":
			prefs.decision_seconds=_saved_clock(file)
			continue
		var val=file.get_value("user",k,prefs[k])
		if typeof(val)==typeof(prefs[k]):
			prefs[k]=val if val is bool else clampi(val,0,100)

# Keep an explicit accessibility choice when upgrading older installations.
func _saved_clock(file: ConfigFile) -> int:
	if not file.has_section_key("user","decision_seconds"):
		if file.get_value("user","untimed",false)==true:return 0
		if file.get_value("user","extra_time",false)==true:return C.DECISION_TIMES.back()
	var seconds=file.get_value("user","decision_seconds",C.DECISION_SECONDS)
	return seconds if seconds is int and (seconds==0 or seconds in C.DECISION_TIMES) else C.DECISION_SECONDS

func _save() -> void:
	if test_mode:
		return
	var file=ConfigFile.new()
	for k in prefs:
		file.set_value("user",k,prefs[k])
	file.set_value("inputs","map",pad.save_map())
	file.set_value("inputs","surface",surface.chosen)
	if file.save(CONFIG)!=OK:
		toast("Settings changed for this session. Check storage to keep them.")

func _window() -> void:
	if tablet or DisplayServer.get_name()=="headless" or test_mode:
		return
	get_window().min_size=Vector2i(800,450)
	var fullscreen=get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	if prefs.fullscreen!=fullscreen:
		get_window().mode=Window.MODE_FULLSCREEN if prefs.fullscreen else Window.MODE_WINDOWED

func unsaved_work() -> bool:
	for report in reports:
		if report.path.is_empty() or not FileAccess.file_exists(report.path):return true
	for clip in last_clips:
		if clip.manual and not library.shelf.has(clip):return true
	return false

func _notification(what: int) -> void:
	if not is_node_ready() or hub or closing_app:
		return
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		if movie_mode:
			shutdown(1)
			return
		if modal=="reel":
			_close_reel()
		if page in ["lobby","match"] or unsaved_work():
			listen_key=""
			show_menu("quit")
		else:
			shutdown()
	elif what==NOTIFICATION_WM_MOUSE_EXIT:
		_park_pointer()
		if surface.mode()==Surface.MOUSE:surface.clear()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_park_pointer()
		surface.clear()
		reel.dragging=false
		feedback.stop()
		pad.release()
		if modal=="pad_test":pad_test.reset(available_devices(),pad_test.current)
		listen_key=""
		if page=="match" and modal=="" and room.mode=="couch" and not test_mode and room.state.phase!="finish":
			show_menu("pause")

var closing_app=false

func prepare_exit() -> void:
	web_clip.clear()
	feedback.stop()
	closing_app=true
	set_process_input(false)
	set_physics_process(false)
	set_process(false)
	room.stop()
	var started=Time.get_ticks_msec()
	await audio.drain()
	if not room.closing.is_empty():
		# The normal physics loop is disabled during application shutdown.
		var delay=Link.CLOSE_GRACE-0.001*(Time.get_ticks_msec()-started)
		if delay>0.0:await get_tree().create_timer(delay).timeout
		room.flush_closing(2.0)

func shutdown(code: int=0) -> void:
	if closing_app:return
	await prepare_exit()
	get_tree().quit(code)

func _exit_tree() -> void:
	feedback.stop()
	_discard_city()
	if hub:
		hub.close()
		hub=null
		audio.free()
		ui.free()
	room.stop()
	if is_instance_valid(ui):
		ui.app=null

func _joy_changed(id: int,connected: bool) -> void:
	feedback.stop()
	if modal=="pad_test":pad_test.reset(available_devices(),pad_test.current)
	if connected:
		toast(pad.title(id,true)+" connected")
	elif id in devices:
		pad.release()
		if latest_device==id:latest_device=-2
		# A tablet without a keyboard must remain playable after Bluetooth loss.
		# Do not reshuffle a shared screen or take another player's controller.
		if surface.detected and locals==1 and devices.size()==1 and surface.mode()!=Surface.MOUSE:
			devices=[-2]
			seats_chosen=false
			surface.select_mode(-1)
			if page=="match" and modal=="" and room.mode=="couch" and room.state.get("phase")!="finish":
				show_menu("pause")
			toast("Controller disconnected. Touch is ready. Press Menu to use a pad.")
			return
		if page in ["lobby","match","waiting"] and room.mode in ["client","host"]:
			for free in available_devices():
				if free not in devices:
					var slot=devices.find(id)
					devices[slot]=free
					var name_text="P%d"%(1+room.seats[slot]) if slot<room.seats.size() else "Seat %d"%(1+slot)
					toast("%s disconnected. %s now uses %s."%[pad.title(id,true),name_text,pad.title(free,true)])
					return
		if page=="match" and modal=="" and room.mode=="couch" and room.state.get("phase")!="finish":
			show_menu("pause")
			show_menu("controls","device%d+"%devices.find(id))
		elif page=="lobby" and modal=="":
			show_menu("controls","device%d+"%devices.find(id))
		if page not in ["lobby","match","waiting"]:
			_update_seats()
		toast(pad.title(id,true)+" disconnected. Reconnect or choose another input under Controls.")

func pointer_mode() -> int:
	var alone=room.seats.size()==1 if page in ["lobby","match"] else locals==1
	if not alone:return Surface.KEYS
	# A tap on a gamepad player's menu should not bring the virtual stick back.
	if surface.chosen<0 and devices.size()==1 and devices.front()>=0:return Surface.KEYS
	return surface.mode()

func _take_touch_seat(dev: int) -> bool:
	if dev<0 or locals!=1 or pointer_mode()!=Surface.TOUCH or dev not in available_devices():return false
	if page not in ["home","setup","join","lobby","match"] or modal not in ["","controls","pause"]:return false
	if page=="match" and room.seats.size()!=1:return false
	surface.detected=true
	surface.select_mode(-1)
	devices=[dev]
	latest_device=dev
	seats_chosen=true
	pad.release()
	_park_pointer()
	ui.use_mouse=false
	toast(pad.title(dev,true)+" connected to your seat.")
	return true

func player_input(i: int,short_name: bool=false) -> String:
	var mode=pointer_mode()
	if mode==Surface.TOUCH:return "Touch" if short_name else "Touch    /    Tap a choice"
	if mode==Surface.MOUSE:return "Mouse" if short_name else "Mouse    /    Click a choice"
	return device_name(device(i),short_name)

func device_name(which: int,short_name: bool=false) -> String:
	return pad.title(which,short_name)

func available_devices() -> Array:
	return Pad.available()

func device_limit() -> int:
	return mini(C.MAX_LOCAL,available_devices().size())

func device(i: int) -> int:
	var idx=room.seats.find(i)
	return devices[idx] if idx>=0 and idx<devices.size() else -2

func _menu_confirm(dev: int,id: String) -> void:
	if id=="quick":
		_offer_quick(dev)
		return
	var starting=page=="home" and id in ["local","host","join"]
	starting=starting or (page=="arcade" and (id.begins_with("game") or (id.begins_with("course") and id.length()==8)))
	starting=starting or (page in ["setup","join"] and id=="connect")
	var opening=page=="lobby" and id in ["launch","ready"]
	if modal=="" and (starting or opening):
		if dev not in available_devices():return
		if not seats_chosen and locals==1 and (pointer_mode()==Surface.KEYS or (dev>=0 and surface.chosen<0)):
			devices=[dev]
		elif opening and dev>=0 and dev not in devices:
			toast("Choose %s under Controls before starting."%pad.title(dev,true))
			_focus("controls")
			return
	activate(id)

func _join_pad(dev: int) -> void:
	if dev not in available_devices() or dev in devices:return
	if pointer_mode()!=Surface.KEYS:
		toast("Switch to Keys & pads to share this screen.")
		return
	if locals>=device_limit() or (page!="join" and locals>=count):
		toast("All local seats are taken. Change a seat to use "+pad.title(dev,true)+".")
		return
	devices.append(dev)
	locals=devices.size()
	seats_chosen=true
	latest_device=dev
	pad.clear()
	toast("%s joined as Seat %d."%[pad.title(dev,true),locals])

func _update_seats() -> void:
	var limit=device_limit() if page=="join" else mini(count,device_limit())
	locals=clampi(locals,1,limit)
	var available=available_devices()
	# A disconnect must not slide the second player into the first seat.
	devices.resize(locals)
	for j in locals:
		if devices[j] in available:continue
		for d in available:
			if d not in devices:
				devices[j]=d
				break

func _apply_lineup() -> void:
	if modal!="lineup" or not room.couch_handoffs() or not lineup.valid(available_devices()):return
	var change=room.seats!=lineup.players
	if not room.assign_couch(lineup.players):return
	devices=lineup.devices.duplicate()
	seats_chosen=true
	locals=devices.size()
	pad.release()
	if change and not room.state.is_empty():
		first=true
		project_index=0
		reaction_from=-1
		orders.reassign(room.state,room.seats)
		session.handoff(room)
		if scene==3:_world(scene,true)
		elif scene==4:stage.local=room.seats
		_checkpoint(true)
	_sync()
	back()

func _switch_device(index: int,step: int) -> void:
	surface.clear()
	if index<0 or index>=devices.size():
		return
	var all=available_devices()
	seats_chosen=true
	var old=devices[index]
	if old not in all:
		# Prefer any unused replacement. Never strand another local seat
		# just because a replacement pad was assigned a different ID.
		var free=all.filter(func(d):return d not in devices)
		if free.is_empty():
			toast("Connect a controller to replace the missing input.")
			return
		devices[index]=free.front() if step>0 else free.back()
		pad.clear()
		return
	var target=all[posmod(all.find(old)+step,all.size())]
	var prev=devices.find(target)
	if prev>=0:
		devices[prev]=old
	devices[index]=target
	pad.clear()

func toast(txt: String) -> void:
	message=txt
	message_time=3.8

# A stationary pointer may have been over a control on the previous
# screen. Only a real gesture can inspect something on the new one.
# Never dismiss an explicit pin when leaving hover.
func _park_pointer():
	hover_point=Surface.NONE
	ui.hover=""
	inspection.hover=-1

func _focus(key: String) -> void:
	_park_pointer()
	ui.focus=key
	ui.cards.clear()
	ui.queue_redraw()

func goto(next: String,focus: String="") -> void:
	recent_press.clear()
	surface.clear()
	web_clip.clear()
	_discard_city()
	predictor.reset()
	inspection.reset()
	if modal=="reel":
		library.close(reel)
		audio.booth.replay=false
		_world(-1)
	if page=="match" and not reel.tutorial:
		reel.interrupt()
		if not reel.personal.is_empty():last_clips=reel.collection.duplicate()
	if next!="match":trial.begin(-1)
	reel.reset()
	session=preload("res://core/report.gd").new()
	page=next
	if page!="join":from_invite=false
	if browser: browser.canPaste=page=="join"
	if next not in ["join","waiting"]:
		join_code=""
		keypad.close()
	listen_key=""
	binding_origin=""
	reaction_tray=false
	modal=""
	origin=""
	_focus(focus)
	if next=="home":
		seats_chosen=false
		resumed=false
		if focus=="":
			ui.focus="join" if guest_only else "continue" if not saves.slots.is_empty() else "local"
	elif next=="lobby":
		resumed=false
		if not room.seats.is_empty():
			showing=room.seats.front()
		ui.focus="launch" if room.manages() else "ready"
	elif next=="match":
		shown_game=-1
		shown_epoch=-1
	elif next=="guide":
		guide_page=0
		ui.focus="next"
	if next in ["setup","join"]:
		_update_seats()
	_sync()

func report_view():
	if page=="home" and report_index>=0 and report_index<reports.size():
		return reports[report_index]
	return session

func _report_focus() -> String:
	var copy=report_view()
	if not copy.path.is_empty() and not FileAccess.file_exists(copy.path):copy.path=""
	return "open_stats" if copy.path!="" else "save_stats"

func _keep_report() -> void:
	if not session.closed or session.book.is_empty() or (not reports.is_empty() and reports.front()==session):return
	for prior in reports:
		if prior.book.code==session.book.code:return
	reports.push_front(session)
	if reports.size()>session.ARCHIVE_LIMIT:reports.pop_back()

func show_menu(which: String,focus: String="") -> void:
	fast_duel=false
	surface.clear()
	if which in ["guide","settings","leave","quit","details","players","controls"] and which!=modal:
		origin=modal
	if which in ["pause","leave","quit"] and page=="match" and modal!=which:
		_checkpoint(true)
	modal=which
	if modal!="":feedback.stop()
	if browser:browser.canPaste=page=="join" and modal==""
	if room.mode=="couch":
		session.watch_pause(modal!="")
		if restore_pending and modal=="":
			restore_pending=false
			saves.suppressed=false
			_checkpoint(true)
	if which=="summary":
		focus=_report_focus()
	reaction_tray=false
	if which=="players":
		subject=0
		for i in room.lobby.count:
			if room.table.reports.has(i):
				subject=i
				break
			if i not in room.seats and room.lobby.players[i].group!=0:
				subject=i
		focus="player"+str(subject)
	if which=="remove":
		focus="resume"
		confirming_group=room.lobby.players[subject].group
		confirming_version=room.lobby_version
	if which=="guide":
		var phase=room.state.get("phase")
		guide_page=2 if phase in ["brief","countdown","live"] else 1 if phase in ["sale","bet","owner","market"] else 0
	if which=="details":
		book_view=""
		ledger_link=""
		rent_items=false
		history_view=false
		sheet=room.seats.front()
		deed_page=0
	if focus=="" and which=="" and room.training() and room.state.phase=="brief":focus=drill_focus()
	if focus=="":
		focus={"pause":"resume","guide":"next","leave":"resume","quit":"resume","details":"resume","settings":"back"}.get(which,"")
	_focus(focus)
	pad.clear()

func open_invitation(key: String) -> void:
	join_code=key
	join_masked=true
	from_invite=key.length()==8 and key.is_valid_hex_number(false)
	online=true
	goto("join","connect")

func compact_invite() -> bool:
	return page=="join" and from_invite and join_masked and pointer_mode()==Surface.TOUCH

func _join() -> void:
	var ok=false
	launching_room=page!="join"
	var course=course_choice if practice>=0 else 0
	if browser and online:
		if not launching_room:
			var parts=join_code.strip_edges().split("#")
			if parts.size()>1 and parts[0].trim_suffix("/")!=browser.origin:
				toast("Open the link from your host or enter a key for this server.")
				return
			ok=room.web(browser.origin,parts[-1],locals)
		else:
			ok=room.web(browser.origin,"",locals,[count,duo,rounds,practice,skill,course])
	elif page=="join":
		ok=room.join(join_code,locals)
	else:
		ok=room.open(count,locals,duo,rounds,practice,online,C.NET_PORT,skill,course)
	if not ok:
		toast(room.error)
		room.error=""
		return
	goto("waiting" if room.mode=="client" else "lobby")

func _close(next: String="home") -> void:
	tab_seat.clear(browser)
	room.stop()
	restore_pending=false
	saves.suppressed=false
	resumed=false
	if not previous_seats.is_empty():
		devices=previous_seats.devices
		locals=previous_seats.locals
		previous_seats={}
	join_code=""
	online=false
	practice=-1
	goto(next)

func _poll_room() -> void:
	if not room.error.is_empty():
		var reason=room.error
		room.error=""
		var restoring=tab_seat.loading
		tab_seat.clear(browser)
		if online and page=="waiting" and not restoring:
			goto("setup" if launching_room else "join","connect")
		else:
			goto("home")
		toast(reason)
		return
	if room.mode=="off":
		return
	if modal=="stop_link" and not room.web_link:show_menu("sharing","open_link")
	if room.table.notice!="":
		toast(room.table.notice)
		room.table.notice=""
	if page in ["lobby","waiting"] and not room.state.is_empty() and not room.lobby.is_empty():
		goto("match")
	elif page in ["waiting","match"] and not room.lobby.is_empty() and room.state.is_empty():
		goto("lobby")

func _discard_city() -> void:
	if parked!=null:
		parked.free()
		parked=null

func _world(target: int,rebuild: bool=false) -> void:
	if scene==target and not rebuild:
		return
	if target<=0 or parked_low!=prefs.low:
		_discard_city()
	if stage!=null:
		if scene==1 and target>=2 and page=="match" and modal!="reel" and prefs.low==stage_low:
			_discard_city()
			remove_child(stage)
			parked=stage
			parked_low=stage_low
		else:
			stage.free()
		stage=null
	scene=target
	budget.reset()
	if scene<0:
		if budget.scaled:budget.apply(get_window(),scene,stage)
		return
	stage_low=prefs.low
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if prefs.low else Viewport.MSAA_2X
	if scene==1 and parked!=null:
		stage=parked
		parked=null
		add_child(stage)
		stage.camera.current=true
		if budget.scaled:budget.apply(get_window(),scene,stage)
		stage.reduced=prefs.motion
		stage.refresh(room.state,t,0.0)
		return
	stage=SCENES[scene].new()
	add_child(stage)
	stage.reduced=prefs.motion
	var review=modal=="reel"
	if scene in [2,3]:stage.replay=review
	if scene==3:
		stage.local=reel.lens_seats() if review else room.seats
		stage.low=prefs.low
	if scene==4:
		stage.local=[] if review else room.seats
	stage.build(reel.state if review else room.state,not prefs.low)
	if budget.scaled:budget.apply(get_window(),scene,stage)

func _sync(returning: bool=false) -> void:
	var s=room.state
	if page!="match" or s.is_empty():
		house_view=false
		if page=="lobby" and not room.lobby.is_empty() and not room.seats.is_empty():
			if room.manages():
				count=room.lobby.count
				duo=room.lobby.duo
				skill=room.lobby.skill
				rounds=room.lobby.rounds
				practice=room.lobby.practice
				course_choice=int(room.lobby.twist)+2*int(room.lobby.special)
			subject=clampi(subject,0,room.lobby.count-1)
			if showing not in room.seats:
				showing=room.seats.front()
			_world(0)
			stage.show_cast([room.lobby.players[showing].face],false)
		else:
			_world(-1)
		if shown_epoch!=-1 or audio.selected!=0:
			audio.cue({})
		shown_epoch=-1
		return
	var trial_result=trial.id>=0 and s.phase in ["result","finish"]
	if room.training():
		practice_book.advance_drill(s.practice,s.drill.earned)
	elif trial.id>=0:
		trial.advance(s.arena)
		if trial_result:practice_book.finish(trial)
	if not resumed:
		session.observe(room,test_mode)
	_checkpoint()
	if room.manages() and not room.download_book.is_empty() and not session.closed:
		session.book=room.download_book
		session.closed=true
	_keep_report()
	if not room.training() and (not reel.current.is_empty() or s.phase in ["live","result"]):
		reel.record(s,room.game_number,room.seats)
	if shown_game==room.game_number and shown_epoch==s.epoch:
		return
	shown_game=room.game_number
	shown_epoch=s.epoch
	# A full call for human landlords, a compact board update for the
	# bot that answers in under a second. Keep that framing until reply.
	house_view=s.phase=="owner" and (s.actor in room.seats or (not room.lobby.is_empty() and s.actor in room.participants()))
	fast_duel=false
	surface.start_phase(s.phase,s.epoch)
	automatic_sent=false
	reaction_tray=false
	pad.clear()
	if s.phase=="live" and _playing_pointer() and surface.pressed(0):_press_dig()
	audio.cue(s,trial_result or (returning and s.phase=="finish"),room.seats)
	if trial_result and not returning:
		if s.phase=="result":audio.play("crystal" if trial.grade()>0 else "tap",0.54)
		elif trial.grade()>0:audio.play("victory",0.66)
	first=true
	project_index=0
	orders.reset(s,room.seats)
	if s.phase=="finish":
		if trial.id<0 and not s.get("lesson",false) and not reel.collection.is_empty():
			last_clips=reel.collection.duplicate()
		medal_page=-1
		finish_time=t
		show_menu("","lesson_party" if s.get("lesson",false) else "again" if room.manages() else "exit")
		_world(0)
		if trial.id>=0:stage.show_cast([s.seats[0].face],trial.grade()>0)
		else:stage.show_cast(s.champions.map(func(i):return s.seats[i].face),true)
	elif s.phase in ["brief","countdown","live","result"]:
		_world(2+s.contest.game,room.training() and s.phase=="live")
	else:
		_world(1)
	inspection.phase(s,t,scene==1 and not house_view and s.phase not in ["bet","market","sale","hammer"])
	if modal=="" and s.phase!="finish":
		_focus(drill_focus() if room.training() and s.phase=="brief" else "")
	if s.phase in ["live","bet","market","sale","roll","buy","rent","owner","upgrade"] and modal=="details" and room.mode!="couch":
		show_menu("")

func can_save() -> bool:
	return page=="match" and not saves.folder.is_empty() and saves.eligible(room) and room.state.phase!="finish"

func _checkpoint(force: bool=false) -> void:
	if page!="match" or saves.folder.is_empty():return
	var had_error=not saves.failure.is_empty()
	if not saves.observe(room,devices,force) and not had_error:
		toast(saves.failure)

func load_local(id: String) -> void:
	if page!="saves" or id not in saves.slots:return
	var assigned=saves.restore(id,room,available_devices())
	if assigned.is_empty():
		if saves.has_entries():_focus(saves.initial_focus())
		else:goto("home","local")
		toast("Could not open that match. The other slot is unchanged.")
		return
	online=false
	practice=-1
	resumed=true
	devices=assigned
	locals=devices.size()
	count=room.lobby.count
	rounds=room.lobby.rounds
	duo=room.lobby.duo
	skill=room.lobby.skill
	# Loading a bookmark does not replace the automatic slot until the
	# player actually resumes. The first frame is always paused.
	saves.suppressed=true
	restore_pending=true
	goto("match")
	show_menu("pause","resume")
	if not saves.covered.is_empty() or not saves.replaced.is_empty():
		var note=[]
		for seat in saves.replaced:note.append("P%d now uses %s"%[seat+1,device_name(device(seat),true)])
		for seat in saves.covered:note.append("Bot covering P%d"%(seat+1))
		show_menu("controls","lineup")
		toast("   •   ".join(note))
	else:
		toast("Match restored. Check Controls before resuming.")

func can_speed_up() -> bool:
	var s=room.state
	return room.mode=="couch" and s.get("practice")==-1 and not s.get("lesson",false) and s.seats.size()>room.seats.size()

# Only the spectator at a one-person couch table can advance a live
# duel. A call they have not answered keeps all five seconds.
func can_fast_duel() -> bool:
	return page=="match" and modal=="" and room.mode=="couch" and room.seats.size()==1 \
		and room.state.get("phase")=="live" and can_speed_up() and Press.watches(room.state,room.seats.front())

func _watching_call() -> bool:
	var s=room.state
	if Press.eligible(s,room.seats.front()):return true
	return s.desk.get("phase")=="reveal" and s.desk.picks.has(room.seats.front())

func _bot_turn() -> bool:
	if not prefs.fast_cpu or not can_speed_up():return false
	var s=room.state
	if s.actor<0 or s.actor in room.seats:return false
	# Keep time for headlines, human landlords and bills involving a local seat.
	if s.phase=="notice":
		return s.duration<C.LONG_NOTICE and s.notice_key!="card" and s.contract.get("owner",-1) not in room.seats
	return s.phase in ["roll","move","buy","rent","upgrade","owner"]

func _physics_process(dt: float) -> void:
	if hub:
		hub.tick(dt)
		return
	if movie_mode or room.mode=="off" or (modal!="" and room.mode=="couch"):
		if not room.closing.is_empty(): room.flush_closing(dt)
		return
	var moves={}
	if not room.state.is_empty() and room.state.phase=="live" and modal=="":
		var toggle=prefs.dig_toggle and room.state.contest.game==1
		if not room.connected:
			pad.digging.clear()
			surface.clear()
		for i in room.seats:
			moves[i]=pad.move(device(i),toggle)
			if _playing_pointer():
				var a=room.state.arena.actors[i]
				var game=room.state.contest.game
				var target=Surface.NONE
				if game!=1 and pointer_mode()==Surface.MOUSE and stage:
					target=stage.anchor(i if game==0 else a.side)
				surface.combine(moves[i],game==1,a.get("lane",-1),target,toggle)
	if prefs.auto_roll and not automatic_sent and modal=="" and room.state.get("phase")=="roll" and not room.state.get("lesson",false):
		var s=room.state
		# A short online roll is already automatic on the authority.
		var send_roll=room.mode!="client" or (s.duration>C.AUTO_ROLL_SECONDS and room.choice_left(s)>0.0)
		if send_roll and s.projects.is_empty() and s.actor in room.seats and s.duration-s.timer+dt>=C.AUTO_ROLL_SECONDS:
			automatic_sent=room.choose(s.actor,s.epoch,"roll")
	if fast_duel and not can_fast_duel():fast_duel=false
	var extra=1 if _bot_turn() else C.WATCH_SPEED-1 if fast_duel and not _watching_call() else 0
	var prior=room.state.get("epoch",-1)
	if trial.id>=0:trial.note_input(moves)
	room.tick(dt,moves)
	# Advance the same fixed simulation, recording between substeps. Stop
	# *before* spending a tick of a new phase, result or unanswered call.
	for k in extra:
		if room.state.get("epoch")!=prior:break
		if fast_duel:
			if not can_fast_duel() or _watching_call():break
			reel.record(room.state,room.game_number,room.seats)
		room.tick(dt,moves)
		if not resumed and not session.book.is_empty():session.book.fast_bots=true
	_poll_room()
	if browser and not test_mode: tab_seat.remember(browser,room,devices,dt)
	_sync()
	if pad.vibration and room.connected and modal=="" and room.state.get("phase")=="live" \
			and not test_mode and not browser and get_window().has_focus():
		feedback.frame(room.state,room.seats,devices,Input.get_connected_joypads(),pad.vibration)
	else:
		feedback.stop()
	if room.mode=="client" and room.connected:
		predictor.advance(room.state,room.seats,moves,room.ticks,room.acknowledged)
	elif predictor.epoch!=-1:
		predictor.reset()

func _prepare_cast() -> void:
	# Prepare at most one character when idle on a menu. The game can
	# always start immediately, including a quick join or a saved match.
	if cast_frame>=4+C.MAX_PLAYERS*4 or page not in ["home","setup","lobby"]:return
	cast_frame+=1
	if cast_frame<=4 or cast_frame%4:return
	var who=(cast_frame-8)/4
	var actor=preload("res://view/actor.gd")
	if not actor.MeshPart.cache.has("face%d"%who):
		var figure=actor.new()
		figure.build(who)
		figure.free()

func _process(delta: float) -> void:
	if not test_mode:
		_prepare_cast()
		if browser and page=="join" and modal=="":
			var code=str(browser.takePaste()).strip_edges().left(160)
			if not code.is_empty():
				join_code=code
				join_masked=true
				_focus("connect")
		# Exit through the browser or the desktop window controls too.
		if page=="settings" or modal=="settings":
			prefs.fullscreen=get_window().mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	message_time=maxf(0.0,message_time-delta)
	if not movie_mode and exporter.pid>=0:
		var note=exporter.poll()
		if note!="":
			if modal=="reel" or page!="match" or room.state.get("phase")=="finish":
				toast(note)
	if modal=="reel":
		_project(delta)
		return
	audio.paused=modal!=""
	audio.hold_voice=audio.paused and room.mode=="couch"
	var dt=0.0 if audio.hold_voice else delta
	t+=dt
	_sync()
	if stage!=null:
		stage.reduced=prefs.motion
		var current=predictor.preview if not predictor.preview.is_empty() and room.state.get("phase")=="live" else room.state
		if scene==1:
			stage.fit_touch(pointer_mode()==Surface.TOUCH)
			stage.local_seats=room.seats
			stage.presenter=house_view
			stage.trim.inspect=inspection.visible_lot(current.phase,t,ui.use_mouse)
			stage.trim.project=project_index
			var card=ui.hover if ui.use_mouse else ui.focus
			stage.pointing=int(card.trim_prefix("sheet")) if card.begins_with("sheet") and modal=="" and inspection.in_board else -1
		stage.refresh(current,t,dt)
		if browser and not test_mode and prefs.low and scene>0 and not budget.scaled:
			if modal!="" or not get_window().has_focus():budget.reset()
			elif budget.observe(delta):budget.apply(get_window(),scene,stage)
	if not room.state.is_empty() and modal=="":
		if not room.waits_for_players():audio.game(room.state,room.still_choosing() if room.state.phase in room.CHOICES else room.seats,room.choice_left(room.state))
	ui.t=t
	ui.step=dt
	ui.update_title(dt)
	ui.queue_redraw()
	if ui.use_mouse and not last_touch:
		ui.hover=ui.point_id(hover_point)
		if inspection.in_board and modal=="":
			inspection.aim(stage,hover_point if ui.hover=="" else Surface.NONE,t)
		var pointing=ui.hover not in ["",ui.TRAY_SPACE] or (inspection.hover>=0 and modal=="")
		var cursor=Input.CURSOR_POINTING_HAND if pointing else Input.CURSOR_ARROW
		if Input.get_current_cursor_shape()!=cursor:
			Input.set_default_cursor_shape(cursor)

func _swap_cast(i: int,dir: int) -> void:
	if i not in room.seats:
		return
	showing=i
	var face=room.lobby.players[i].face
	for k in range(1,C.MAX_PLAYERS):
		var target=posmod(face+k*dir,C.MAX_PLAYERS)
		var occupied=false
		for player in room.lobby.players:
			if player.group!=0 and player.group!=room.group and player.face==target:
				occupied=true
		if not occupied:
			room.face(i,target)
			return
	toast("Each executive is already taken.")

func _share(id: String) -> void:
	var link=room.web_link
	match id:
		"share":
			if modal=="":show_menu("sharing","copy_link" if link else "open_link")
		"open_link":
			if modal!="sharing" or link:return
			var proposed=Link.new()
			if proposed.start(room):_focus("copy_link")
			else:toast(proposed.status)
		"copy_link":
			if modal=="sharing" and link and link.started:
				DisplayServer.clipboard_set(link.invite(room))
				toast("Link copied for this computer only." if room.address=="127.0.0.1" else "Link copied. Share it privately on this network.")
		"end_link":
			if modal=="sharing" and link:show_menu("stop_link","back")
		"confirm_stop":
			if modal=="stop_link" and link:
				link.close(room)
				show_menu("","share")
				toast("Sharing stopped. Copy a fresh invite for new players.")
	audio.play("tap")

func _copy() -> void:
	if room.manages() and room.invite!="":
		if browser:
			if not browser.copy(room.invite):
				toast("Use the eight-character key shown in your lobby.")
				return
		else:
			DisplayServer.clipboard_set(room.invite)
		var local=room.address.begins_with("http://127.0.0.1:") or room.address=="127.0.0.1"
		toast("Invite copied. This room is only reachable from this computer." if local else "Invite copied. Send it privately to friends.")

func _paste() -> void:
	if browser:
		browser.ask()
		return
	var code=DisplayServer.clipboard_get().strip_edges().left(160)
	if not code.is_empty():
		join_code=code
		join_masked=true
		_focus("connect")
	else:
		toast("No invitation on the clipboard.")

func back() -> void:
	if modal=="details" and book_view=="receipts" and (rent_items or ledger_link!=""):
		if rent_items:
			rent_items=false
			_focus("bill_items")
		else:
			book_view="ledger"
			_focus(ledger_link)
			ledger_link=""
		return
	if modal=="summary" and page=="home":
		show_menu("","recent_reports")
		return
	if modal=="access":
		modal="" if page=="settings" else "settings"
		_focus("access")
		pad.release()
		return
	if modal=="keypad":
		keypad.close()
		show_menu("","keypad")
		return
	if modal=="pad_test":
		pad_test.reset([])
		show_menu("bindings","test_pad")
		pad.release()
		return
	if modal=="bindings":
		if listen_key!="":
			_focus(listen_key)
			listen_key=""
			binding_tip=""
		else:
			modal=binding_origin
			binding_origin=""
			_focus("bindings")
			pad.release()
		return
	if modal=="save_confirm":
		var target=save_target
		save_target=""
		if target=="new_match":
			show_menu("","launch")
		elif target=="quick":
			show_menu("","quick")
		elif target=="manual_write":
			show_menu("pause","bookmark")
		else:
			show_menu("",target if target.begins_with("delete_") else "read_"+target)
		return
	if modal=="lineup":
		modal="controls"
		_focus("lineup")
		return
	if modal=="controls":
		var next=origin
		origin=""
		show_menu(next,"controls")
		return
	if modal=="start_anyway":
		show_menu("","launch")
		return
	if modal=="sharing":
		show_menu("","share")
		return
	if modal=="stop_link":
		show_menu("sharing","copy_link" if room.web_link else "open_link")
		return
	if modal=="rules":
		proposal={}
		show_menu("","rules")
		return
	if modal=="seating":
		selected_player=-1
		show_menu("","arrange")
		return
	if reaction_tray:
		reaction_tray=false
		return
	if modal=="remove":
		modal="players"
		_focus("player"+str(subject))
		return
	if modal=="reel":
		if not library.panel.is_empty():library.resume(self)
		else:_close_reel()
		return
	if modal!="":
		var prev=origin
		origin=""
		show_menu("" if modal=="pause" else prev)
		if page=="match" and room.state.phase=="finish" and modal=="":
			_focus("lesson_party" if room.state.get("lesson",false) else "again" if room.manages() else "exit")
		return
	match page:
		"home":
			if browser or tablet: goto("guide")
			else: show_menu("quit")
		"saves":goto("home","continue" if not saves.slots.is_empty() else "local")
		"challenges":goto("arcade","challenges")
		"arcade","guide","settings","join":goto("home","arcade" if page=="arcade" else "local")
		"setup":
			if practice>=0:goto("arcade","course%d%d"%[practice,course_choice])
			else:goto("home","host" if online else "local")
		"waiting":
			if tab_seat.loading: _close()
			else:
				room.stop()
				goto("setup" if launching_room else "join","connect")
		"lobby":
			if room.mode!="couch":
				show_menu("leave")
			else:
				room.stop()
				goto("setup","connect")
		"match":
			if trial.id>=0 and room.state.phase=="finish":
				_leave_trial()
			elif room.training() and room.state.phase=="brief":
				_drill_exit()
			elif room.state.phase=="finish" and room.mode=="couch":
				_close("arcade" if room.lobby.practice>=0 else "home")
			else:
				show_menu("pause")

func _viewport_resized() -> void:
	_park_pointer()
	surface.clear()
	reel.dragging=false
	budget.reset()
	if budget.scaled and not closing_app:
		budget.apply(get_window(),scene,stage)

func _graphics() -> void:
	budget.reset()
	if budget.scaled:
		budget.scaled=false
		budget.apply(get_window(),scene,stage)
	var lighting=preload("res://view/light.gd")
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if prefs.low else Viewport.MSAA_2X
	if stage!=null:
		stage_low=prefs.low
		lighting.set_quality(stage,not prefs.low)
	if parked!=null:
		parked_low=prefs.low
		lighting.set_quality(parked,not prefs.low)

func _setting(key: String) -> void:
	var last=key.right(1)
	if last in ["-","+"]:
		var name_key=key.left(-1)
		prefs[name_key]=clampi(prefs[name_key]+(5 if last=="+" else -5),0,100)
	else:
		var name_key=key.trim_prefix("set_")
		if name_key=="decision_seconds":
			if page in ["lobby","match"] and room.mode!="couch":return
			var local=not (page=="setup" and online)
			var current=prefs.decision_seconds if local else C.online_clock(prefs.decision_seconds)
			prefs.decision_seconds=C.next_clock(current,local)
			room.local_seconds=prefs.decision_seconds
		else:
			prefs[name_key]=not prefs[name_key]
		if name_key=="fullscreen":
			_window()
		elif name_key=="low":
			_graphics()
	audio.settings(prefs)
	_save()

# Selection is local. Only the separate Build or Buy & roll command
# submits a lot to the host. Looking at any other deed keeps this choice.
func _select_permit(index: int) -> void:
	project_index=index
	inspection.pinned=-1
	inspection.hover=-1
	inspection.dismissed=room.state.projects[index]

func _inspect(pos: Vector2) -> void:
	if not inspection.toggle(stage,pos):return
	var s=room.state
	if inspection.pinned>=0 and s.get("phase")=="roll" and s.actor in room.seats and not room.waiting(s.actor):
		var next=s.projects.find(inspection.pinned)
		if next>=0 and next!=project_index:
			_select_permit(next)
	audio.play("tap")

func _respond(which: String) -> void:
	var s=room.state
	if s.is_empty() or not PRIMARY.has(s.phase) or s.actor not in room.seats:
		return
	var option=0
	if which=="pass" and s.phase=="buy" and Auction.can_list(s,s.seats[s.turn].pos):
		which="list"
	if which=="build":
		if s.phase!="roll" or project_index>=s.projects.size():return
		option=s.projects[project_index]
	if room.choose(s.actor,s.epoch,which,option):
		audio.play("select")
		_sync()

func _offer_quick(dev: int) -> void:
	if page!="home" or modal!="":return
	quick_input=dev
	if saves.slots.has("auto"):
		save_target="quick"
		show_menu("save_confirm","resume")
	else:
		_start_quick()

func _start_quick() -> void:
	if page!="home":return
	if not room.open(C.QUICK_TABLE,1,false,C.QUICK,-1,false,C.NET_PORT,skill):
		show_menu("","quick")
		toast(room.error)
		return
	previous_seats={"devices":devices.duplicate(),"locals":locals}
	devices=[quick_input if quick_input in available_devices() else -2]
	locals=1
	online=false
	practice=-1
	audio.play("select")
	room.launch()
	goto("match")

func _start_trial(k: int) -> void:
	if not room.launch_trial(k):
		toast(room.error if room.error!="" else "Couldn’t start this challenge.")
		return
	if previous_seats.is_empty():
		previous_seats={"devices":devices.duplicate(),"locals":locals}
		devices=[latest_device if latest_device in available_devices() else -2]
	locals=1
	online=false
	trial_choice=k
	trial.begin(k)
	_world(-1)
	audio.play("select")
	goto("match")

func _leave_trial() -> void:
	trial_choice=trial.id
	_close("challenges")
	_focus("trial_slot"+str(trial_choice%4))

func _select_trial(id: String) -> void:
	if page=="challenges" and modal=="":
		if id=="trial_start":
			_start_trial(trial_choice)
		elif id in ["trial_tab0","trial_tab1","trial_tab2"]:
			trial_choice=int(id[-1])*4+trial_choice%4
			_focus(id)
			audio.play("tap")
		elif id in ["trial_slot0","trial_slot1","trial_slot2","trial_slot3"]:
			trial_choice=(trial_choice/4)*4+int(id[-1])
			_focus("trial_start")
			audio.play("tap")
	elif page=="match" and trial.id>=0:
		var done=room.state.get("phase")=="finish" and modal==""
		if (done or modal=="pause") and id=="trial_back":_leave_trial()
		elif done and id=="trial_next":_start_trial((trial.id+1)%trial.COUNT)
		elif (done and id=="again") or (modal=="pause" and id=="trial_retry"):_start_trial(trial.id)

func drill_focus() -> String:
	return "drill_play" if room.state.drill.state=="done" else "drill_go"

func _drill_exit() -> void:
	var course=room.state.practice
	_close("arcade")
	_focus("drill"+str(course))

func _train(index: int) -> void:
	if page!="arcade" or modal!="":return
	if not room.launch_drill(index,practice_book.drills[index]%3):return
	previous_seats={"devices":devices.duplicate(),"locals":locals}
	devices=[latest_device if latest_device in available_devices() else -2]
	locals=1
	online=false
	goto("match","drill_go")

func _exercise(id: String) -> void:
	if not room.training():return
	var game_id=room.state.practice
	match id:
		"drill_back":_drill_exit()
		"drill_play":
			if room.state.drill.state!="done":return
			if room.open(4 if game_id==2 else 2,1,game_id==2,C.ROUNDS,game_id,false,C.NET_PORT,skill):
				room.launch()
				_world(-1)
				goto("match")
		"drill_again":
			if room.launch_drill(game_id):
				_world(-1)
				goto("match","drill_go")
		"drill_go","drill_retry":
			if room.exercise(id=="drill_retry"):
				modal=""
				origin=""
				surface.clear()
				_sync()

func activate(id: String) -> void:
	if id.is_empty():
		return
	if modal=="reel" and library.action(self,id):
		audio.play("select" if id=="keep_cut" and library.panel.is_empty() else "tap")
		return
	if id=="challenges" and page=="arcade" and modal=="":
		goto("challenges","trial_start")
		audio.play("tap")
		return
	if id.begins_with("trial_") or (id=="again" and trial.id>=0):
		_select_trial(id)
		return
	if id in ["drill0","drill1","drill2"]:
		_train(int(id[-1]))
		return
	if id.begins_with("drill_"):
		_exercise(id)
		return
	if id=="style" and (modal=="controls" or (modal=="" and page in ["setup","join"])):
		surface.select_mode((pointer_mode()+1)%Surface.STYLES.size())
		pad.clear()
		_save()
		audio.play("tap")
		return
	if id=="watch_speed":
		if can_fast_duel():
			fast_duel=not fast_duel
			audio.play("tap")
		return
	if id=="mark_play":
		if page=="match" and modal=="" and room.state.get("phase")=="live" and room.seats.size()==1:
			_mark_play(device(room.seats.front()))
		return
	if page=="join" and id=="keypad" and modal=="":
		keypad.open(join_code,browser!=null)
		show_menu("keypad","key_1")
		return
	if modal=="keypad":
		if id=="use_invite":
			if not keypad.ready():return
			join_code=keypad.draft
			join_masked=true
			keypad.close()
			show_menu("","connect")
		elif id=="cancel":back()
		elif id.begins_with("key_"):keypad.edit(id.trim_prefix("key_"))
		audio.play("tap")
		return
	var step=1 if id.ends_with("+") else -1
	if id=="lineup" and modal=="controls" and room.couch_handoffs():
		lineup.edit(room.seats,devices)
		show_menu("lineup","apply_lineup" if lineup.valid(available_devices()) else "resume")
		return
	if modal=="lineup":
		if id=="apply_lineup":_apply_lineup()
		elif id.begins_with("take"):
			lineup.toggle(int(id.trim_prefix("take")),available_devices())
			audio.play("tap")
		elif id=="resume":back()
		return
	if id=="access" and (modal=="settings" or (page=="settings" and modal=="")):
		show_menu("access","set_contrast")
		return
	if id=="bindings" and (modal in ["settings","controls"] or (modal=="" and page in ["settings","setup","join"])):
		binding_origin=modal
		editing.load_map(pad.save_map())
		binding_tip=""
		listen_key=""
		show_menu("bindings","map04")
		return
	if modal=="pad_test":
		if id in ["test_done","cancel","back"]:back()
		return
	if modal=="bindings":
		if id=="test_pad":
			pad_test.reset(available_devices(),latest_device)
			pad.release()
			show_menu("pad_test","test_done")
		elif id.begins_with("map"):
			listen_key=id
			binding_tip=""
			_focus("cancel")
		elif id=="pad_sides":editing.flipped=not editing.flipped
		elif id=="pad_vibe":editing.vibration=(editing.vibration+1)%Pad.VIBRATION.size()
		elif id in ["zone+","zone-"]:
			editing.zone(step)
			if editing.deadzone in [Pad.ZONES.front(),Pad.ZONES.back()]:
				_focus("zone-" if step>0 else "zone+")
		elif id=="restore_keys":editing.reset()
		elif id=="save_keys":
			if pad.load_map(editing.save_map()):
				_save()
				back()
		elif id in ["back","cancel"]:back()
		audio.play("tap")
		return
	if page=="lobby" and room.manages():
		if can_share and Link.eligible(room) and id in ["share","open_link","copy_link","end_link","confirm_stop"]:
			_share(id)
			return
		if id=="rules" and modal=="":
			proposal=room.Options.current(room.lobby)
			show_menu("rules","rule_board" if proposal.practice<0 else "rule_arena"+str(proposal.practice))
			return
		if modal=="rules" and id.begins_with("rule_"):
			room.Options.edit(proposal,room.lobby,id.trim_prefix("rule_"),room.mode=="couch")
			if id=="rule_seats-" and proposal.count<=room.Options.minimum(room.lobby,proposal.duo):_focus("rule_seats+")
			if id=="rule_seats+" and proposal.count>=C.MAX_PLAYERS:_focus("rule_seats-")
			audio.play("tap")
			return
		if id=="apply_rules" and modal=="rules":
			if room.apply_options(room.lobby_version,proposal):
				if room.mode=="couch" and prefs.decision_seconds!=room.local_seconds:
					prefs.decision_seconds=room.local_seconds
					_save()
				proposal={}
				show_menu("","launch")
				_sync()
			else:toast("Check the room size. No occupied seats can be removed.")
			return
		if id=="arrange":
			selected_player=-1
			show_menu("seating","slot"+str(room.seats.front()))
			return
		if modal=="seating" and id.begins_with("slot"):
			var dest=int(id.trim_prefix("slot"))
			if selected_player==dest:
				selected_player=-1
			elif selected_player<0 or arrange_version!=room.lobby_version:
				selected_player=dest
				arrange_version=room.lobby_version
			else:
				if room.swap_seats(selected_player,dest,arrange_version):
					audio.play("select",0.51)
				selected_player=-1
			return
	if id.begins_with("react") and reaction_tray:
		_cheer(reaction_from,int(id.right(1)))
		return
	if id.begins_with("player") and id!="players" and modal=="players":
		subject=int(id.trim_prefix("player"))
		return
	if id.begins_with("call_"):
		var parts=id.split("_")
		if parts.size()==4 and room.state.get("phase")=="live" and room.state.desk.get("window")==int(parts[3]):
			_call_side(int(parts[1]),int(parts[2]))
		return
	if id in ["property-","property+"]:
		var s=room.state
		if s.get("phase")=="roll" and s.actor in room.seats and not room.waiting(s.actor) and s.projects.size()>1:
			_select_permit(posmod(project_index+step,s.projects.size()))
			audio.play("tap")
		return
	if id.begins_with("act_"):
		_respond(id.trim_prefix("act_"))
		return
	if id.begins_with("predict") and room.state.get("phase") in ["bet","market"] and room.seats.size()==1:
		var i=room.seats.front()
		var pick=int(id.trim_prefix("predict"))
		if orders.select(room.state,i,pick):
			audio.play("tap")
		return
	if id.begins_with("confirm_order"):
		if orders.click(room,int(id.trim_prefix("confirm_order")),4,true):
			audio.play("select")
		return
	if id.begins_with("order"):
		var data=id.trim_prefix("order").split("_")
		if room.state.get("phase","") in ["market","bet","sale"] and orders.click(room,int(data[0]),int(data[1])):
			audio.play("select" if int(data[1]) in [4,5] else "tap")
		return
	match id:
		"continue":
			if page=="home" and saves.has_entries():
				goto("saves",saves.initial_focus())
		"read_auto","read_manual":
			if page=="saves":
				var slot=id.trim_prefix("read_")
				if slot=="manual" and saves.slots.has("auto"):
					save_target=slot
					show_menu("save_confirm","resume")
				else: load_local(slot)
		"delete_auto","delete_manual":
			if page=="saves":
				save_target=id
				show_menu("save_confirm","resume")
		"bookmark":
			if can_save():
				save_target="manual_write"
				show_menu("save_confirm","resume")
		"save_approve":
			if modal!="save_confirm": return
			var target=save_target
			save_target=""
			if target=="quick":
				_start_quick()
			elif target=="new_match" and page=="lobby" and room.mode=="couch":
				room.launch()
				if not room.state.is_empty(): goto("match")
			elif target=="manual_write":
				var success=saves.save("manual",room,devices)
				show_menu("pause","bookmark")
				toast("Manual save updated." if success else saves.failure)
			elif target.begins_with("delete_"):
				var success=saves.erase(target.trim_prefix("delete_"))
				if not saves.has_entries():
					goto("home","local")
				else:
					show_menu("",saves.initial_focus())
				toast("Saved match removed." if success else saves.failure)
			else: load_local(target)
		"quick":
			_offer_quick(devices.front())
			return
		"local","host","join":
			if guest_only and id=="host":return
			practice=-1
			online=id!="local"
			goto("join" if id=="join" else "setup","paste" if id=="join" else "connect")
		"learn","other_lesson":
			if page not in ["home","arcade","guide"] and not room.state.get("lesson",false):
				return
			var role=""
			if id=="other_lesson":
				if not room.state.get("lesson",false) or room.state.phase!="finish":return
				role="challenger" if room.state.lesson_role=="landlord" else "landlord"
			if previous_seats.is_empty():
				previous_seats={"devices":devices.duplicate(),"locals":locals}
			var wanted=latest_device
			devices=[wanted if wanted in available_devices() else -2]
			locals=1
			online=false
			if room.launch_lesson(role):
				goto("match")
		"practice_ready":
			if room.start_practice(): _sync()
		"lesson_ready":
			if room.state.get("lesson",false) and room.choose(0,room.state.epoch,"ready"):
				_sync()
		"lesson_party":_close("setup"); _focus("connect")
		"guide","settings":
			if modal!="":
				show_menu(id)
			else:
				goto(id,"music+" if id=="settings" else "next")
		"next":
			if guide_page>=CHAPTERS.size()-1:
				back()
			else:
				guide_page+=1
		"prev":guide_page=maxi(0,guide_page-1)
		"chapter0","chapter1","chapter2","chapter3":
			guide_page=int(id.right(1))
			_focus("next")
		"arcade":goto("arcade","game0")
		"course-","course+":course_choice=posmod(course_choice+step,4)
		"practice_local","practice_online":online=id=="practice_online" and not guest_only
		"skill-","skill+":skill=posmod(skill+step,C.DIFFICULTY.size())
		"ffa","duo":
			duo=id=="duo"
			if duo:
				count=maxi(C.MIN_DUO,count+count%2)
		"count-","count+":
			count=clampi(count+(2 if duo else 1)*step,C.MIN_DUO if duo else C.MIN_PLAYERS,C.MAX_PLAYERS)
			_update_seats()
		"locals-","locals+":
			seats_chosen=true
			locals+=step
			_update_seats()
		"connect":_join()
		"ready":
			if page=="lobby" and modal=="": room.confirm_ready(not room.ready_here())
		"start_now":
			if page=="lobby" and modal=="start_anyway" and room.manages():
				show_menu("","launch")
				if confirming_version!=room.lobby_version and not room.unconfirmed().is_empty():
					toast("The roster changed. Check the current seats and start again.")
					return
				room.launch()
				if not room.state.is_empty(): goto("match")
		"launch":
			if room.manages() and page=="lobby" and modal=="":
				if not room.unconfirmed().is_empty():
					confirming_version=room.lobby_version
					show_menu("start_anyway","resume")
					return
				if room.mode=="couch" and room.lobby.practice<0 and saves.slots.has("auto"):
					save_target="new_match"
					show_menu("save_confirm","resume")
					return
				room.launch()
				if not room.state.is_empty(): goto("match")
		"web_export":
			if modal!="reel" or not browser or web_clip.busy:return
			if web_clip.ready:
				if browser.downloadClip():toast("Download requested.")
				return
			_watch(reel.selected)
			if not web_clip.arm():toast("This browser cannot record a replay.")
			else:reel.paused=true
			return
		"export_clip":
			if browser or tablet:return
			var fail=exporter.begin(reel,prefs)
			if fail!="":
				toast(fail)
			else:
				toast("Writing the clip in a separate window. It will close when ready.")
		"open_clips":
			if not exporter.show_folder():
				toast("Highlights folder at "+exporter.directory())
		"recent_reports":
			if page!="home" or reports.is_empty():return
			report_index=0
			show_menu("summary")
		"report-","report+":
			if modal!="summary" or page!="home" or reports.is_empty():return
			report_index=posmod(report_index+step,reports.size())
			_report_focus()
			_focus(id)
		"summary":
			if session.closed:show_menu("summary")
		"save_stats":
			var copy=report_view()
			if tablet and copy.closed:
				DisplayServer.clipboard_set(JSON.stringify(copy.book,"  ")+"\n")
				toast("Copied report. Paste it into a text file to save it.")
			elif browser and copy.closed:
				JavaScriptBridge.download_buffer((JSON.stringify(copy.book,"  ")+"\n").to_utf8_buffer(),copy.filename(),"application/json")
				toast("Report download requested.")
			elif copy.write():
				_focus("open_stats")
				toast("Report saved on this device.")
			else:
				toast("Could not write the report. Check disk space.")
		"open_stats":
			var path=report_view().path
			if path!="" and OS.shell_open(path.get_base_dir())!=OK:
				toast(path.get_base_dir())
		"medals":
			if medal_page<0: medal_page=0 if prefs.motion else floori((t-finish_time)/5.5)
			medal_page+=1
		"previous_match":
			if page=="home" and modal=="" and library.count(last_clips)>0:
				reel.collection=last_clips.duplicate()
				_watch(0)
		"moments":_watch(0)
		"prev_cut","next_cut":_watch(reel.selected+(1 if id=="next_cut" else -1))
		"replay_cut":_watch(reel.selected,true)
		"pause_cut":reel.paused=not reel.paused
		"tempo_cut":
			web_clip.clear()
			reel.tempo=(reel.tempo+1)%reel.SPEED_LABELS.size()
		"seek_cut":_seek(reel.clip.moment.moment_at)
		"lens":
			web_clip.clear()
			reel.wide=not reel.wide
		"again","switch_course","practice_lobby":
			var choice="lobby"
			if room.lobby.practice>=0 and id!="practice_lobby": choice="switch" if id=="switch_course" else "same"
			if room.rematch(choice):
				_poll_room()
				_sync()
		"exit":
			if room.mode=="couch":
				_close("arcade" if room.lobby.practice>=0 else "home")
			else:
				show_menu("leave")
		"return_title":_close()
		"players":show_menu("players")
		"mute":room.table.mute(subject)
		"block":room.table.block(room.lobby.players,subject)
		"report":room.report(subject)
		"remove":show_menu("remove")
		"remove_now":
			if modal!="remove": return
			back()
			if confirming_version==room.lobby_version and room.remove_guest(subject,confirming_group):
				toast("Device removed. The private invite has changed.")
			else:
				toast("The roster changed. Check the current seats.")
		"cheer":
			reaction_tray=not reaction_tray
			if reaction_from not in room.seats:
				reaction_from=room.seats.front()
		"from":
			reaction_from=room.seats[(room.seats.find(reaction_from)+1)%room.seats.size()]
		"controls":
			if page in ["lobby","match"] and not room.seats.is_empty():
				show_menu("controls","device0+")
		"details":show_menu("details")
		"receipts","claims","ledger":
			if page!="match":return
			if id=="receipts" and room.state.get("receipts",[]).is_empty():return
			if id=="claims" and B.pending(room.state).is_empty():return
			if id=="ledger" and room.state.get("ledger",[]).is_empty():return
			if modal!="details":show_menu("details")
			history_view=false
			book_view=id
			ledger_link=""
			rent_items=false
			receipt_index=0
			ledger_page=0
			_focus("account"+str(B.holder(room.state,room.state.seats[sheet].team)) if id=="ledger" else "balances")
		"deeds-","deeds+":
			if modal!="details" or book_view!="" or history_view:return
			var size=B.portfolio(room.state,sheet).size()
			var last=maxi(0,(size-1)/UI.DEED_ROWS)
			deed_page=clampi(deed_page+step,0,last)
			if deed_page in [0,last]:_focus("deeds+" if deed_page==0 else "deeds-")
		"ledger-","ledger+","oldest","latest":
			if modal!="details" or book_view!="ledger":return
			var rows=Ledger.statement(room.state,room.state.seats[sheet].team)
			var last=maxi(0,(rows.size()-1)/UI.STATEMENT_ROWS)
			ledger_page=0 if id=="latest" else last if id=="oldest" else clampi(ledger_page+step,0,last)
			if ledger_page in [0,last]:_focus("ledger+" if ledger_page==0 else "ledger-")
		"bill_items":
			if modal!="details" or book_view!="receipts":return
			rent_items=not rent_items
			_focus(id)
		"previous_bill","next_bill":
			if book_view=="receipts":
				var total=B.Bills.count(room.state)
				rent_items=false
				receipt_index=clampi(receipt_index+(1 if id=="previous_bill" else -1),0,total-1)
				if receipt_index in [0,total-1]:_focus("previous_bill" if receipt_index==0 else "next_bill")
		"trend":
			if room.state.is_empty() or room.state.accounts[0].history.size()<2:return
			if modal!="details":show_menu("details")
			book_view=""
			history_view=true
			history_single=false
			history_round=room.state.accounts[0].history.size()-1
			_focus("account"+str(B.holder(room.state,room.state.seats[sheet].team)))
		"balances":
			history_view=false
			_focus(book_view if book_view!="" else "trend")
			book_view=""
			ledger_link=""
			rent_items=false
		"round-","round+":
			history_round=clampi(history_round+step,1,room.state.accounts[0].history.size()-1)
			if history_round==1 or history_round==room.state.accounts[0].history.size()-1:
				_focus("round+" if history_round==1 else "round-")
		"whole","delta":
			history_single=id=="delta"
		"speed":
			if can_speed_up():
				_setting("set_fast_cpu")
				toast("Bot board turns run twice as fast. Your timers stay the same." if prefs.fast_cpu else "Bot turns back to normal speed.")
		"pause":show_menu("pause")
		"back","cancel","resume":back()
		"quit","leave":show_menu(id)
		"end_app":shutdown()
		"edit_invite":
			from_invite=false
			_focus("connect")
		"clear":join_code=""; _focus("type")
		"show_invite":
			if page=="join" and not prefs.hide_key and not join_code.is_empty():
				join_masked=not join_masked
		"route":
			if page=="lobby" and room.next_route():
				toast("Network changed for new invites. Copy again to share.")
		"copy":_copy()
		"paste":_paste()
		"type":_focus("type")
		_:
			if page=="arcade" and (id.begins_with("game") or id.begins_with("course")):
				practice=int(id[-2] if id.begins_with("course") else id[-1])
				course_choice=int(id[-1]) if id.begins_with("course") else 0
				online=false
				if practice==2:
					duo=true
					count=maxi(C.MIN_DUO,count+count%2)
				goto("setup","connect")
			elif id.begins_with("length"):
				rounds=int(id.trim_prefix("length"))
			elif id.begins_with("device"):
				_switch_device(int(id[6]),step)
			elif id.begins_with("cast") or id.begins_with("hero"):
				_swap_cast(int(id[4]),step)
			elif id.begins_with("view"):
				showing=int(id[4])
			elif id.begins_with("transaction") and modal=="details" and book_view=="ledger":
				var which=int(id.trim_prefix("transaction"))
				if which<0 or which>=B.Bills.count(room.state):return
				receipt_index=which
				book_view="receipts"
				ledger_link=id
				rent_items=false
				_focus("resume")
			elif id.begins_with("account") and modal=="details":
				sheet=int(id.trim_prefix("account"))
				ledger_page=0
				deed_page=0
			elif id.begins_with("sheet"):
				if modal!="details":
					show_menu("details")
				sheet=int(id[5])
				deed_page=0
			elif id.begins_with("set_") or id.begins_with("music") or id.begins_with("fx") or id.begins_with("voice"):
				_setting(id)
	audio.play("select" if id in ["launch","connect","local","host","again","join"] else "tap")

func in_menu() -> bool:
	return modal!="" or page!="match" or room.state.get("phase")=="finish" or (room.training() and room.state.get("phase")=="brief")

func _mark_play(device_id: int) -> void:
	if room.training():return
	var idx=devices.find(device_id)
	var seat=room.seats[idx] if idx>=0 and idx<room.seats.size() else -1
	if not room.connected:
		toast("Wait for the connection to return.")
	elif reel.mark(seat):
		var focus=reel.marked.back().i
		toast("Bookmarked   /   P%d   %s"%[focus+1,room.state.seats[focus].name])
	else:
		toast("Play already marked.")
	message_time=1.25

func _key_input(e: InputEventKey) -> bool:
	if not e.pressed:
		return false
	if e.keycode==KEY_ESCAPE and not e.echo:
		if modal=="bindings":
			back()
			return true
		if modal=="" and inspection.pinned>=0:
			_park_pointer()
			inspection.pinned=-1
			return true
		back()
		return true
	if modal=="reel" and library.panel.is_empty() and e.keycode in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
		_seek(reel.playhead+(0.25 if e.keycode==KEY_BRACKETRIGHT else -0.25))
		return true
	if e.keycode in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT] and inspection.in_board and modal=="":
		_park_pointer()
		ui.use_mouse=false
		inspection.cycle(room.state,1 if e.keycode==KEY_BRACKETRIGHT else -1)
		return true
	if page=="match" and modal=="" and prefs.reactions and not e.echo:
		for k in 2:
			var code=room.table.KEYS[k].find(e.keycode)
			if code>=0:
				var idx=devices.find(-2+k)
				if idx<0 and k==0: idx=0
				if idx>=0 and idx<room.seats.size(): _cheer(room.seats[idx],code)
				return true
	if e.keycode==KEY_F8 and page=="match" and modal=="" and room.state.get("phase")=="live" and not e.echo:
		var keyboard=latest_device if latest_device<0 and latest_device in devices else -2 if -2 in devices else -1
		_mark_play(keyboard)
		return true
	if e.keycode==KEY_F11 and not e.echo and not tablet:
		_setting("set_fullscreen")
		return true
	if modal=="keypad":
		if e.keycode==KEY_BACKSPACE:
			activate("key_delete")
			return true
		if e.keycode==KEY_DELETE:
			activate("key_clear")
			return true
		if e.unicode>=33 and e.unicode<127:
			var ch=String.chr(e.unicode).to_upper()
			if ch in keypad.DIGITS+".:#":
				activate("key_"+ch)
				return true
	if page=="join" and modal=="":
		if e.keycode==KEY_V and (e.ctrl_pressed or e.meta_pressed):
			_paste()
			return true
		if e.keycode==KEY_BACKSPACE:
			join_code=join_code.left(-1)
			return true
		if ui.focus not in ["type","paste","connect","clear",""]:return false
		if e.keycode in [KEY_ENTER,KEY_KP_ENTER] and ui.focus in ["type","connect"] and not join_code.is_empty() and not e.echo:
			activate("connect")
			return true
		if e.unicode>=33 and e.unicode<127 and not e.meta_pressed and not e.ctrl_pressed:
			join_code=(join_code+String.chr(e.unicode)).left(160)
			if ui.focus in ["type","paste"]:
				ui.focus="connect"
			return true
	if e.keycode==KEY_TAB and not e.echo:
		if modal=="details":
			back()
		elif page=="match" and modal=="" and room.state.get("phase")!="finish" and not room.training() and trial.id<0:
			show_menu("details")
		elif in_menu():
			ui.cycle(-1 if e.shift_pressed else 1)
			audio.play("tap")
		return true
	return false

func _capture_binding(e: InputEvent) -> bool:
	if modal!="bindings" or listen_key.is_empty():return false
	if e is InputEventKey:
		if e.pressed and not e.echo:
			var key=Pad.key_of(e)
			if key==KEY_ESCAPE:
				back()
			elif e.ctrl_pressed or e.alt_pressed or e.meta_pressed:
				binding_tip="Use a single key without modifiers."
			else:
				binding_tip=editing.assign(int(listen_key[3]),int(listen_key[4]),key)
				if binding_tip=="":
					_focus(listen_key)
					listen_key=""
					audio.play("select")
		return true
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_START,pad.button_for(Pad.B)]:
			back()
		return true
	return false

func _playing_pointer() -> bool:
	if page!="match" or modal!="" or not room.connected or not room.pending_seats.is_empty():return false
	if room.seats.size()!=1 or pointer_mode()==Surface.KEYS:return false
	var s=room.state
	if s.get("phase") not in ["live","countdown"]:return false
	var i=room.seats.front()
	return i in s.contest.roster and i!=s.contest.proxy

func _centers() -> Array:
	if room.state.contest.game!=1 or not stage:return []
	var i=room.seats.front()
	if not stage.feeds.has(i):return []
	var box=stage.areas[i]
	return stage.feeds[i].cross.map(func(c):return box.position.x+c.x*box.size.x)

func _press_dig() -> void:
	if room.state.phase=="live" and prefs.dig_toggle and room.state.contest.game==1:
		var dev=device(room.seats.front())
		pad.digging[dev]=not pad.digging.get(dev,false)

func _screen(e: InputEvent) -> void:
	var id=e.index
	var pos=e.position
	var down=e is InputEventScreenTouch and e.pressed and not e.canceled
	if down:
		surface.detected=true
		_park_pointer()
		pos=ui.touch_position(pos)
	if _playing_pointer() and pointer_mode()==Surface.TOUCH and surface.gui!=id:
		if e is InputEventScreenDrag:
			surface.drag(id,pos,_centers())
			return
		if not down:
			surface.lift(id,e.canceled)
			return
		if ui.point_id(pos)=="":
			if surface.touch(id,pos,room.state.contest.game==1,_centers()):_press_dig()
			return
	# A single contact owns the UI until release. A steering thumb cannot
	# drag the replay bar or activate another button as a menu opens.
	if down and surface.gui==-1:surface.gui=id
	if surface.gui!=id:return
	if e is InputEventScreenTouch:
		if not down:surface.gui=-1
		var click=InputEventMouseButton.new()
		click.position=pos
		click.button_index=MOUSE_BUTTON_LEFT
		click.pressed=down
		_input(click)
	elif reel.dragging:
		var motion=InputEventMouseMotion.new()
		motion.position=pos
		motion.button_mask=MOUSE_BUTTON_MASK_LEFT
		_input(motion)

func _mouse_play(e: InputEvent) -> bool:
	if e is InputEventMouseMotion:
		var over=ui.point_id(e.position)!=""
		surface.point(Surface.NONE if over else e.position,room.state.contest.game==1,_centers())
		return false
	if e.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:return false
	var action=0 if e.button_index==MOUSE_BUTTON_LEFT else 1
	if e.pressed and ui.point_id(e.position)!="":
		surface.pointer=Surface.NONE
		return action==1
	if e.pressed:surface.point(e.position,room.state.contest.game==1,_centers())
	if surface.click(action,e.pressed):_press_dig()
	return true

# A second tap can arrive after the tenant has handed their seat to the
# landlord, or after an owner has opened the market. Ignore only a repeat
# on top of the previous commitment. Steppers and other targets stay live.
func _repeat_press(id: String,pos: Vector2) -> bool:
	if page!="match" or modal!="" or room.state.is_empty():return false
	var act=id.begins_with("act_")
	var market=id.begins_with("order") or id.begins_with("confirm_order") or id.begins_with("predict")
	if not act and not market:return false
	var now=Time.get_ticks_msec()
	var epoch=room.state.epoch
	if not recent_press.is_empty() and recent_press.epoch!=epoch and now-recent_press.at<=320 and room.ticks-recent_press.tick<20 and pos.distance_squared_to(recent_press.pos)<=28*28:
		return true
	if act:recent_press={"epoch":epoch,"pos":pos,"at":now,"tick":room.ticks}
	return false

func _input(e: InputEvent) -> void:
	if web_clip.busy:
		if (e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE and not e.echo) or \
				(e is InputEventJoypadButton and e.pressed and e.button_index in [pad.button_for(Pad.B),JOY_BUTTON_START]):
			web_clip.clear()
			reel.paused=true
			_focus("web_export")
			toast("Export cancelled.")
		return
	if browser and page=="join" and browser.editing:return
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		_screen(e)
		last_touch=true
		return
	if modal=="pad_test" and (e is InputEventJoypadButton or e is InputEventJoypadMotion):
		if e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START:
			back()
		else:
			pad_test.event(e,editing.deadzone)
		return
	if _capture_binding(e):return
	if e is InputEventMouseMotion or e is InputEventMouseButton:
		last_touch=false
		if (e is InputEventMouseMotion and e.relative.length()>0.4) or (e is InputEventMouseButton and e.pressed):
			hover_point=e.position
		if _playing_pointer() and pointer_mode()==Surface.MOUSE and _mouse_play(e):return
	if modal=="reel" and library.panel.is_empty():
		if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
			reel.dragging=e.pressed and reel.TIMELINE.has_point(e.position)
			if reel.dragging:
				ui.focus="seek_cut"
				ui.use_mouse=true
				_seek(reel.time_at(e.position.x))
				return
		if e is InputEventMouseMotion and reel.dragging:
			reel.dragging=bool(e.button_mask&MOUSE_BUTTON_MASK_LEFT)
			if reel.dragging:
				_seek(reel.time_at(e.position.x))
				return
	if e is InputEventMouseMotion:
		if e.relative.length()>0.4:
			ui.use_mouse=true
			var h=ui.point_id(e.position)
			if h not in ["",ui.TRAY_SPACE] and h!=ui.hover:
				audio.play("tap",0.24,1.37,0.09)
			ui.hover=h
		return
	if e is InputEventMouseButton and e.pressed:
		ui.use_mouse=true
		if e.button_index==MOUSE_BUTTON_LEFT:
			var selected=ui.point_id(e.position)
			if selected==ui.TRAY_SPACE or _repeat_press(selected,e.position):return
			if selected=="" and modal=="" and inspection.in_board:
				_inspect(e.position)
				return
			ui.focus=selected
			activate(selected)
		elif e.button_index==MOUSE_BUTTON_RIGHT:
			back()
		return
	if e is InputEventKey and _key_input(e):
		return
	if modal=="keypad" and e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_X,JOY_BUTTON_START]:
		activate("key_delete" if e.button_index==JOY_BUTTON_X else "use_invite")
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER] and in_menu():
		ui.cycle(-1 if e.button_index==JOY_BUTTON_LEFT_SHOULDER else 1)
		audio.play("tap")
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_X and modal=="" and page=="match":
		var idx=devices.find(e.device)
		if idx>=0 and idx<room.seats.size():
			var dir=pad.sample(e.device).dir
			var code=0 if dir.length()<0.4 or dir.y< -0.5 else 1 if dir.x>0.5 else 2 if dir.y>0.5 else 3
			_cheer(room.seats[idx],code)
		return
	if e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y and modal=="" and room.state.get("phase")=="live":
		_mark_play(e.device)
		return
	if e is InputEventJoypadButton and e.pressed and modal=="" and inspection.in_board and e.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_Y]:
		_park_pointer()
		ui.use_mouse=false
		if e.button_index==JOY_BUTTON_Y:
			inspection.pinned=-1
		else:
			inspection.cycle(room.state,1 if e.button_index==JOY_BUTTON_RIGHT_SHOULDER else -1)
		return
	if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_START and e.pressed:
		# First press claims a touch seat only. Never spend, launch or roll
		# as a side effect of connecting a controller.
		if _take_touch_seat(e.device):return
		if page in ["setup","join"] and modal=="":
			_join_pad(e.device)
		elif page=="lobby" and modal=="":
			_menu_confirm(e.device,"launch" if room.manages() else "ready")
		elif page=="match" or modal!="":
			back()
		return
	var pressed=pad.event(e)
	if pressed.is_empty():
		return
	var dev=pressed[0]
	latest_device=dev
	var action=pressed[1]
	var idx=devices.find(dev)
	var i=room.seats[idx] if idx>=0 and idx<room.seats.size() else -1
	if not in_menu():
		if i<0:
			return
		ui.use_mouse=false
		var s=room.state
		if s.phase=="brief" and s.get("lesson",false) and action==Pad.A:
			activate("lesson_ready")
		elif s.phase=="brief" and action==Pad.A and room.practice_skip():
			activate("practice_ready")
		elif action==Pad.A and can_fast_duel():
			activate("watch_speed")
		elif s.phase=="live" and action==Pad.A and prefs.dig_toggle and s.contest.game==1:
			if room.connected and i!=s.contest.proxy and i in s.contest.roster:
				pad.digging[dev]=not pad.digging.get(dev,false)
		elif s.phase=="live" and action in [Pad.L,Pad.R]:
			_call_side(i,action)
		elif s.phase in ["market","bet","sale"]:
			if orders.act(room,i,action):
				audio.play("select" if action>=Pad.A else "tap")
		elif i==s.actor and PRIMARY.has(s.phase) and not room.waiting(i):
			if s.phase=="roll" and not s.projects.is_empty():
				if action in [Pad.L,Pad.R]:
					activate("property-" if action==Pad.L else "property+")
				elif action<Pad.A:
					first=action==Pad.U
				else:
					_respond("roll" if action==Pad.A and first else "build")
				return
			if action<Pad.A:
				first=action in [Pad.L,Pad.U] or s.phase=="roll"
			elif action==Pad.A and first:
				_respond(PRIMARY[s.phase])
			elif SECONDARY.has(s.phase):
				_respond(SECONDARY[s.phase])
		return
	if page=="lobby" and modal=="" and action<Pad.A:
		ui.use_mouse=false
		if action in [Pad.L,Pad.R]:
			if i>=0: _swap_cast(i,1 if action==Pad.R else -1)
		else:
			# Keep personal cast changes on left/right. Vertical movement
			# must reach the host tools even when no mouse is available.
			var choices=["launch","ready","arrange","controls","rules","players","route","copy","share","back"].filter(
				func(id):return ui.cards.any(func(card):return card.id==id))
			if not choices.is_empty():
				var from=choices.find(ui.focus)
				var dest=0 if from<0 else posmod(from+(1 if action==Pad.D else -1),choices.size())
				ui.focus=choices[dest]
		audio.play("tap")
		return
	if modal=="reel" and ui.focus=="seek_cut" and action in [Pad.L,Pad.R]:
		_seek(reel.playhead+(0.25 if action==Pad.R else -0.25),false)
		return
	if action<Pad.A:
		ui.nav(Pad.DIRS[action])
		audio.play("tap",0.37,1.13)
	elif action==Pad.A:
		ui.use_mouse=false
		if ui.cards.any(func(card):return card.id==ui.focus):
			_menu_confirm(dev,ui.focus)
		elif not ui.cards.is_empty():
			ui.focus=ui.cards.front().id
	elif action==Pad.B:
		back()

func _seek(at: float,return_to_play: bool=true) -> void:
	if modal!="reel" or not library.panel.is_empty() or not reel.seek(at):return
	var a=reel.state.arena
	audio.rewind(a)
	stage.rewind(a)
	if return_to_play:ui.focus="replay_cut" if reel.playhead==reel.clip.end else "pause_cut"
	_project(0.0)

func _watch(index: int,keep_export: bool=false) -> void:
	if not movie_mode and page!="home" and (page!="match" or room.state.get("phase")!="finish"):
		return
	if not movie_mode and modal!="reel":library.begin(reel)
	if not reel.play(index):
		if modal!="reel":library.close(reel)
		return
	if not keep_export:web_clip.clear()
	if browser:web_clip.prepare(browser)
	modal="reel"
	message_time=0.0
	_focus("pause_cut")
	pad.clear()
	audio.booth.clear()
	audio.booth.replay=true
	audio.cue(reel.state)
	_world(-1)
	_world(reel.clip.game+2)

func _close_reel() -> void:
	web_clip.clear()
	library.close(reel)
	reel.stop()
	audio.booth.replay=false
	modal=""
	shown_epoch=-1
	_world(-1)
	_sync(true)
	if page=="home":
		reel.reset()
		_focus("previous_match" if library.count(last_clips)>0 else "join" if guest_only else "continue" if not saves.slots.is_empty() else "local")
	elif page=="match" and room.state.get("phase")=="finish":
		_focus("moments")

func _project(delta: float) -> void:
	if web_clip.busy:
		if web_clip.warmup>0:
			if not web_clip.start():
				_focus("web_export")
				toast("Could not start. Activate the tab and try again.")
			elif web_clip.warmup==0:
				reel.paused=false
		else:
			var progress=clampf((reel.playhead-reel.clip.start)/(reel.clip.end-reel.clip.start),0.0,1.0)
			var note=web_clip.update(progress)
			if not note.is_empty():
				reel.paused=true
				_focus("web_export")
				toast(note)
	var dt=0.0 if reel.paused else minf(delta,0.25 if web_clip.busy else 0.1)
	var speed=reel.speed()
	var ended=reel.advance(dt)
	if movie_mode:
		audio.export_time+=delta
		if reel.hold>0.59:
			audio.gain_music*=0.88
			audio.gain_sfx*=0.89
	if ended:
		reel.paused=true
		if web_clip.busy:web_clip.finish()
		if ui.focus=="pause_cut":
			ui.focus="replay_cut"
		if movie_mode:
			exporter.success()
			audio.quiet()
			set_process(false)
			get_tree().quit()
			return
	audio.paused=reel.paused
	audio.hold_voice=false
	var s=reel.state
	stage.reduced=prefs.motion
	stage.refresh(s,s.arena.t,dt*speed)
	reel.direct(stage,dt)
	if not reel.paused:
		audio.game(s,reel.lens_seats())
	ui.t=s.arena.t
	ui.step=dt
	ui.queue_redraw()
	if ui.use_mouse and not movie_mode:
		ui.hover=ui.point_id(hover_point)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if ui.hover!="" else Input.CURSOR_ARROW)

func _cheer(i: int,code: int) -> void:
	if room.training():return
	if not prefs.reactions or not (inspection.in_board or house_view or room.state.get("phase")=="live"):
		return
	if room.react(i,code):
		if reaction_tray:_park_pointer()
		reaction_from=i
		reaction_tray=false
		audio.play("tap",0.44,1.26)

func _call_side(i: int,side: int) -> void:
	var s=room.state
	if i in room.seats and Press.eligible(s,i) and room.choose(i,s.epoch,"call",side,s.desk.window):
		audio.play("select",0.52)
