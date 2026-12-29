extends SceneTree
## Input edge cases and simultaneous events. No changes to player hardware.
const C=preload("res://core/config.gd")
const Arena=preload("res://arenas/contest.gd")
const Mine=Arena.Mine
const Roof=Arena.Roof
const Ride=Arena.Ride
const Wire=preload("res://network/wire.gd")
const IDLE={"dir":Vector2.ZERO,"a":false,"b":false}
const PRESS={"dir":Vector2.ZERO,"a":true,"b":false}
const ALT={"dir":Vector2.ZERO,"a":false,"b":true}
var passed=0
var failed=0

func check(ok: bool,what: String) -> void:
	if ok: passed+=1
	else:
		printerr("FAIL ",what)
		failed+=1

func _initialize() -> void:
	miners()
	if failed==0: print("PASS actions / ",passed," checks")
	quit(1 if failed else 0)

func miners() -> void:
	for side in [[0,1],[1,0]]:
		var s=Mine.make([0,1,2,3],[side,[2,3]],-1,2523)
		s.rows[4]=7
		for i in 4:
			var a=s.actors[i]
			a.z=2.0
			a.rock=1
			a.hp=[1,1,1]
			a.blasts=0
		var copy=s.duplicate(true)
		Mine.step(s,{0:PRESS,1:ALT,2:IDLE,3:IDLE},C.TICK)
		check(s.actors[0].blasts==1 and s.actors[1].blasts==1 and s.actors[1].supply>0,"partner receives dynamite after the frame")
		check(s.actors[2].blasts==0 and s.actors[3].blasts==0,"no supplies for rivals")
		check(s.actors[1].rock==1 and s.actors[1].hp[1]==1,"same frame cannot spend supply")
		check(Wire.unpack(copy,Wire.pack(s)) and copy.actors[1].blasts==1 and copy.actors[1].supply>0,"replay and guests see supply")
		Mine.step(s,{0:IDLE,1:IDLE,2:PRESS,3:PRESS},C.TICK)
		check(s.actors[2].blasts==2 and s.actors[3].blasts==2,"simultaneous shared supplies")
	var mine=Mine.make([0,1],[[0],[1]],-1,674)
	mine.rows[4]=6
	mine.rows[7]=4
	var f=mine.actors[0]
	f.z=1.76
	f.score=1
	f.blasts=Mine.RELOAD
	Mine.step(mine,{0:ALT,1:IDLE},C.TICK)
	check(f.armed>0,"early press buffered")
	for k in 16: Mine.step(mine,{0:IDLE,1:IDLE},C.TICK)
	check(f.score==2 and f.blasts==Mine.RELOAD-1,"press lands at wall")
	for k in 90: Mine.step(mine,{0:ALT,1:IDLE},C.TICK)
	check(f.score==3 and f.blasts==Mine.RELOAD-2,"hold does not consume further explosives")
	for k in 2: Mine.step(mine,{0:IDLE,1:IDLE},C.TICK)
	f.blasts=1
	f.rock=6
	f.z=7.0
	f.hp=[2,2,2]
	f.pick=0.28
	mine.rows[19]=2
	Mine.step(mine,{0:ALT,1:IDLE},C.TICK)
	for k in 19: Mine.step(mine,{0:IDLE,1:IDLE},C.TICK)
	check(f.score==7 and f.blasts==0,"blast buffered through pick recovery")
