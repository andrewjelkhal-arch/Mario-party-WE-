extends "res://../tests/share.gd"
## Paired with tests/link.cjs. This fixture never binds to an external
## interface. Only the child test pipe receives the ephemeral invitation.
const Game=preload("res://main.tscn")
var app

func _initialize() -> void:
	call_deferred("desktop")

func wait_until(fn: Callable,seconds: float) -> bool:
	var limit=Time.get_ticks_msec()+int(seconds*1000)
	while not fn.call() and Time.get_ticks_msec()<limit:
		await create_timer(0.05).timeout
	return fn.call()

func has(id: String) -> bool:
	return app.ui.cards.any(func(card):return card.id==id)

func desktop() -> void:
	app=Game.instantiate()
	app.test_mode=true
	app.room=host
	root.add_child(app)
	app.set_process_input(false)
	await process_frame
	if not host.open(4,1,false,C.QUICK,-1,true,39714):
		quit(1)
		return
	host.address="127.0.0.1"
	host.addresses=[host.address]
	host._rotate_key()
	app.goto("lobby","share")
	await process_frame
	await process_frame
	check(has("share") and has("copy"),"both app and browser invitations")
	app.activate("share")
	check(app.modal=="sharing" and not host.web_link,"opt in before opening")
	app.activate("open_link")
	if not await wait_until(func():return host.web_link and host.web_link.started and has("copy_link"),12):
		printerr("FAIL cannot open local private link")
		await end_room()
		return
	link=host.web_link
	app.activate("end_link")
	check(app.modal=="stop_link","stop asks before removing players")
	app.back()
	check(app.modal=="sharing" and host.web_link,"cancel keeps room")
	app.back()
	check(app.modal=="" and app.ui.focus=="share","back to lobby")
	print("INVITATION ",link.invite(host))
	if not await wait_until(func():return host.participants().size()==2 and host.unconfirmed().is_empty(),100):
		printerr("FAIL no guest confirmed")
		failed+=1
		await end_room()
		return
	app.activate("launch")
	if not await wait_until(func():return app.page=="match" and host.state.get("phase")=="roll",5):
		printerr("FAIL cannot launch")
		failed+=1
		await end_room()
		return
	print("BOTH PLAYING")
	var phase=host.state.epoch
	var joined=host.owners.keys().front()
	check(await wait_until(func():return not host.owners.has(joined) and host.participants().size()==2 and host.state.epoch>phase,60),"match reload")
	print("BOTH REJOINED")
	check(await wait_until(func():return host.participants().size()==1,40),"closed guest")
	await end_room()

func end_room() -> void:
	await app.prepare_exit()
	app.queue_free()
	await process_frame
	if not failed:print("PASS desktop host / ",good," checks")
	quit(int(failed>0))
