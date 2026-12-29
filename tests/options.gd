extends SceneTree
## Exhaustive occupancy constraints. Reconfiguring a private room must not
## change controller order, even for a device waiting to reconnect.
const Room=preload("res://network/room.gd")
const C=preload("res://core/config.gd")
const Options=Room.Options
var pass_count=0
var failures=0

func check(ok: bool, label: String) -> void:
	if ok:pass_count+=1
	else:
		failures+=1
		printerr("FAIL ",label)

func _initialize() -> void:
	for local in range(1,C.MAX_LOCAL+1):
		for size in range(maxi(local,C.MIN_PLAYERS),C.MAX_PLAYERS+1):
			for paired in [false,true]:
				adjust_room(local,size,paired)
	reserved()
	for count in [1,2]:
		var room=Room.new()
		room.open(4,count,false,4,2)
		room.launch(5029)
		check(not room.start_practice(),"cannot skip practice on launch key")
		room.tick(C.PRACTICE_SKIP_AFTER+C.TICK)
		check(room.start_practice()==(count==1),"only a single-device solo player can skip practice")
		check(not room.start_practice(),"never skip another player's instructions or bypass the countdown")
		room.stop()
	print("Lobby checks ",pass_count," passed • ",failures," failures")
	if not failures:print("PASS options")
	quit(1 if failures else 0)

func adjust_room(local: int,size: int,paired: bool) -> void:
	var r=Room.new()
	r.open(C.MAX_PLAYERS,local,false,C.QUICK,-1)
	for k in local: r.swap_seats(k,C.MAX_PLAYERS-1-k,r.lobby_version)
	var p=Options.current(r.lobby)
	p.duo=paired
	p.count=size
	var allowed=C.allowed(size,paired)
	check(r.apply_options(r.lobby_version,p)==allowed,"only legal sizes")
	if not allowed:
		r.stop()
		return
	for change in ["arena1","alternate","bots+","seats+","single","pairs","board","rounds15"]:
		p=Options.current(r.lobby)
		Options.edit(p,r.lobby,change)
		check(r.apply_options(r.lobby_version,p),"apply "+change)
		for k in local:
			var seat=r.lobby.players[r.seats[k]]
			check(seat.slot==k and seat.face==k and seat.group==1,"my avatar and controller stay together")
		var faces={}
		for row in r.lobby.players:faces[row.face]=1
		check(faces.size()==r.lobby.count,"distinct faces")
	check(r.lobby.practice==-1 and not r.lobby.twist and r.lobby.duo and r.lobby.rounds==15,"board always clears alternate course")
	var prev=r.lobby.duplicate(true)
	for key in Options.FIELDS:
		p=Options.current(prev)
		p[key]=null
		check(not r.apply_options(r.lobby_version,p) and r.lobby==prev,"reject incomplete or malformed options")
	r.launch(805)
	check(r.state.seats.size()==r.lobby.count and r.state.duo and r.state.rounds==15,"match honors host rules")
	check(not r.apply_options(r.lobby_version,Options.current(prev)),"seat edits end at launch")
	r.stop()

func reserved() -> void:
	var r=Room.new()
	r.open(8,2,false,12,-1)
	r.mode="host"
	var row=r.lobby.players[7]
	row.group=2
	row.slot=0
	row.stamp=5
	row.online=false
	r.table.blocked[7]=true
	r.table.reports[7]=[3]
	var latest=Options.current(r.lobby)
	latest.count=2
	check(not r.apply_options(r.lobby_version,latest),"keep an offline guest's reserve")
	latest.count=3
	check(r.apply_options(r.lobby_version,latest),"remove only empty seats")
	check(r.lobby.players[2].face==7 and not r.lobby.players[2].online and r.lobby.players[2].slot==0,"pending seat moved intact")
	check(r.table.blocked.has(2) and r.table.reports.has(2),"safety follows moved guest")
	check(not r.apply_options(r.lobby_version-1,latest),"refuse edits to stale arrangements")
	r.stop()
