extends SceneTree
## Exercise the same single-origin HTTP upgrade as the browser. Optional.
const Room=preload("res://network/room.gd")
const C=preload("res://core/config.gd")
var one=Room.new()
var two=Room.new()

func wait_for(test: Callable) -> bool:
	for frame in 400:
		one.tick(C.TICK)
		two.tick(C.TICK)
		if test.call(): return true
		if one.error!="" or two.error!="": return false
		OS.delay_usec(2500)
	return false

func _initialize() -> void:
	var args=OS.get_cmdline_user_args()
	if args.size()!=1 or not args[0].begins_with("http://127.0.0.1:"):
		printerr("Pass the local playtest origin.")
		quit(1)
		return
	var ok=one.web(args[0],"",1,[4,true,4,-1])
	ok=ok and wait_for(func(): return one.manages() and one.invite!="" and not one.lobby.is_empty())
	if ok:
		ok=two.join(one.invite,2) and wait_for(func():return two.connected and two.seats==[1,2] and one.participants().size()==3)
	if ok:
		one.launch()
		ok=wait_for(func():return one.state.get("phase")=="roll" and two.state.get("phase")=="roll")
	if ok:
		var driver=one if one.state.actor==0 else two
		driver.choose(one.state.actor,one.state.epoch,"roll")
		ok=wait_for(func():return two.state.phase=="move" and one.state.die==two.state.die)
	if ok:
		one.stop()
		ok=wait_for(func():return two.error.contains("closed"))
	if not ok: printerr("Gateway test failed. ",one.error," / ",two.error)
	else: print("PASS gateway / create, share, join, launch, roll, close")
	one.stop()
	two.stop()
	quit(int(not ok))
