extends RefCounted
## Opt-in desktop regression run. The editor and the distributed native app
## use the identical path. No test credentials, UI commands or launch
## controls are exposed to the browser. Every socket is loopback only.
const C=preload("res://core/config.gd")
class LocalHost:
	extends "res://network/room.gd"
	func _bind(p: MultiplayerPeer) -> void:
		if p is ENetMultiplayerPeer:p.set_bind_ip("127.0.0.1")
		super._bind(p)

var app
var good=0
var problem=""

func wait_until(fn: Callable,seconds: float) -> bool:
	var limit=Time.get_ticks_msec()+int(seconds*1000)
	while not fn.call() and Time.get_ticks_msec()<limit and problem.is_empty():
		await app.get_tree().create_timer(0.05).timeout
	return fn.call()

func has(id: String) -> bool:
	return app.ui.cards.any(func(card):return card.id==id)

func check(ok: bool,what: String) -> bool:
	if ok:good+=1
	elif problem.is_empty():problem=what
	return ok

func run(view) -> void:
	app=view
	app.set_process_input(false)
	var key=OS.get_environment("PARTY_CHECK_KEY")
	if not app.test_mode or OS.has_feature("web") or key.length()!=8 or not key.is_valid_hex_number(false):
		printerr("FAIL desktop host / use the local browser verification runner")
		app.shutdown(1)
		return
	OS.unset_environment("PARTY_CHECK_KEY")
	app.room=LocalHost.new()
	await exercise(app.room,key)
	await app.prepare_exit()
	if problem.is_empty():printerr("PASS desktop host / ",good," checks")
	else:printerr("FAIL desktop host / ",problem)
	app.get_tree().quit(int(not problem.is_empty()))

func exercise(host,key: String) -> void:
	await app.get_tree().process_frame
	if not check(host.open(4,1,false,C.QUICK,-1,true,0),"loopback room"):return
	host.address="127.0.0.1"
	host.addresses=[host.address]
	host.pin=key
	host.invite=host.address+":"+str(host.port)+"#"+key
	app.goto("lobby","share")
	await app.get_tree().process_frame
	await app.get_tree().process_frame
	if not check(has("share") and has("copy"),"both app and browser invitations"):return
	app.activate("share")
	check(app.modal=="sharing" and not host.web_link,"opt in before opening")
	app.activate("open_link")
	if not check(await wait_until(func():return host.web_link and host.web_link.started and host.web_link.picture and has("copy_link"),12),"open local private link with QR"):return
	var link=host.web_link
	app.activate("end_link")
	check(app.modal=="stop_link","stop confirms before removing players")
	app.back()
	check(app.modal=="sharing" and host.web_link,"cancel keeps room")
	app.back()
	check(app.modal=="" and app.ui.focus=="share","back to lobby")
	if not check(link.origin.begins_with("http://127.0.0.1:") and link.invite(host)==link.origin+"/#"+key,"loopback invitation"):return
	# The short-lived key is known to the parent test process. It never
	# needs to be printed to the game log or placed on the command line.
	# In a release template stdout may be block-buffered on a pipe.
	# Keep progress on the same unbuffered channel as test failures.
	printerr("INVITATION ",link.origin)
	if not check(await wait_until(func():return host.participants().size()==2 and host.unconfirmed().is_empty(),100),"guest confirmed"):return
	app.activate("launch")
	if not check(await wait_until(func():return app.page=="match" and host.state.get("phase")=="roll",5),"launch"):return
	printerr("BOTH PLAYING")
	var phase=host.state.epoch
	var joined=host.owners.keys().front()
	if not check(await wait_until(func():return not host.owners.has(joined) and host.participants().size()==2 and host.state.epoch>phase,60),"match reload"):return
	printerr("BOTH REJOINED")
	check(await wait_until(func():return host.participants().size()==1,40),"closed guest")
