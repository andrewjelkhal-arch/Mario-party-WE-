extends "res://core/match.gd"
## Local lessons. The coach arranges a situation and grades the outcome.
## Only Arena.step changes positions, tools, timers, hits and scores.
const Mine=Arena.Mine
const Roof=Arena.Roof
const Ride=Arena.Ride
const COUNT=3
const STILL={"dir":Vector2.ZERO,"a":false,"b":false}
const CHARGE=1.18
const HOLD=0.57
const LIMIT=[9.0,12.0,7.0]
var elapsed=0.0
var feedback=0.0
var timing=-1.0
var verdict=""
var moved=false

func teach(which: int,progress: int=0) -> void:
	var pairs=which==2
	start(4 if pairs else 2,pairs,C.ROUNDS,125704,[],which)
	var first=clampi(progress,0,COUNT-1)
	s.drill={"part":first,"state":"intro","reason":"","earned":first,"tries":0,"release":false,"fresh":true}
	_reset()

func _reset() -> void:
	var part=s.drill.part
	s.contest.twist=s.practice==1 and part==1
	s.contest.special=s.practice==1 and part==2
	s.arena=Arena.make(s.contest)
	match s.practice:
		0:_roof(s.arena,part)
		1:_mine(s.arena,part)
		2:_cars(s.arena,part)
	elapsed=0.0
	timing=-1.0
	feedback=0.0
	verdict=""
	moved=false

func _roof(a: Dictionary,part: int):
	var p=a.actors[0]
	var rival=a.actors[1]
	p.p=Vector2([-2.65,-1.16,1.69][part],0)
	rival.p=Vector2([2.12,1.16,6.31][part],0)
	p.face=Vector2.RIGHT
	rival.face=Vector2.LEFT

func _mine(a: Dictionary,part: int):
	var row=[1,Mine.GATES[0],3][part]
	var player=a.actors[0]
	player.rock=row
	player.score=row
	player.z=float(row+1)
	if part==1:
		# Approach the opening in the center, with a lock to either side.
		# Switching tracks before reaching the gate is part of this drill.
		if Mine.opening(a,row)!=1:a.t=Mine.GATE_TIME+0.01
		player.rock=-1
		player.z-=0.51
	else:
		var values=[1,5,6] if part==0 else [2,4,3]
		for k in 3:a.rows[row*3+k]=values[k]
		if part==2:
			a.seams[row]=2
			player.gold=row
			var wave=posmod(2*(1-a.seed),3)
			a.t=wave*Mine.QUAKE_INTERVAL+Mine.QUAKE_INTERVAL-Mine.ALERT+0.01
			a.alarm=1
	for k in 3:
		player.hp[k]=(0 if k==Mine.opening(a,row) else Mine.DOOR) if part==1 else Mine.hp_for(a.rows[row*3+k])

func _cars(a: Dictionary,part: int):
	a.props.clear()
	a.pads.clear()
	if part==0:a.props.append({"p":Ride.point(0.545),"cd":0.0})
	if part==2:
		a.swap=true
		a.t=a.duration*0.5+0.01
	for idx in 2:
		var car=a.cars[idx]
		var start=0.0 if idx==0 else [PI,0.394,0.515][part]
		car.safe=0.0
		car.p=Ride.point(start)
		car.start=start
		car.theta=start
		car.f=Ride.tangent(start)
		car.turret=car.f
		if part==2:
			car.driver=car.crew[1]
			car.gunner=car.crew[0]
		for i in car.crew:a.actors[i].p=car.p

func run_step() -> bool:
	if s.phase!="brief":return false
	var d=s.drill
	if d.state=="done":return false
	if d.state=="pass":
		d.part+=1
		d.tries=0
	_reset()
	d.tries+=1
	d.state="active"
	d.fresh=true
	d.reason=""
	_stage("live",s.arena.duration)
	return true

func repeat_step() -> bool:
	if s.phase!="live" and s.drill.state not in ["pass","done"]:return false
	if s.drill.state in ["pass","done"]:s.drill.earned-=1
	s.drill.state="miss"
	_stage("brief",C.BRIEF_SECONDS)
	return run_step()

func _grade_roof(a: Dictionary):
	var player=a.actors[0]
	var other=a.actors[1]
	if player.falls>0:return "Stop before the rim. You can attack from a few steps away."
	match s.drill.part:
		0:
			if player.hits>0:return "pass"
		1:
			if player.parries>0:return "pass"
			if player.damage>0 or elapsed>CHARGE+Roof.WINDUP+0.15:
				if moved:return "Hold still so the attack reaches your guard."
				if timing<0:return "Counter when the gold arc appears."
				if timing<CHARGE:return "That guard ended early. Wait for the gold arc."
				return "Counter as soon as the arc appears."
		2:
			if player.kos>0:return "pass"
			if other.falls>0:return "Land the shove yourself to earn the knockout."
	if elapsed>=LIMIT[0]:return "Move right until you’re close, then shove toward the edge."
	return ""

func _grade_mine(a: Dictionary):
	var player=a.actors[0]
	match s.drill.part:
		0:
			if player.score>=2:
				return "pass" if player.dust_at.x==0 else "The left block takes one hit. Move before digging."
		1:
			if player.score>Mine.GATES[0]:
				return "pass" if player.boom>0 else "You found the open door. This time blast a red lock."
		2:
			if player.stun>0:return "Leave the center before the cave-in."
			if player.score>=4:
				if player.shine>0:return "pass"
				if player.boom>0:return "Blasting loses the star. Dig the gold block by hand."
				return "The star is on the right. Choose that lane before digging."
	if elapsed>=LIMIT[1]:return "Pick a lane and use the indicated tool."
	return ""

func _grade_cars(a: Dictionary):
	var car=a.cars[0]
	match s.drill.part:
		0:
			if car.stun>0:return "The crate stopped you. Turbo before you reach it."
			if a.props[0].cd>0:
				return "pass" if car.boost>0 and car.wave<=0 else "This time use Turbo to smash through the crate."
			if elapsed>2.5:return "Aim right at the crate as soon as you start."
		1:
			if car.hits>0:return "pass"
			if car.pcd>0:return "Get within one car length, then pulse."
		2:
			if car.hits>0 and car.wave<=0:return "pass"
			if car.wave>0:return "Use the gun this time. Point at the other car and fire."
	if elapsed>=LIMIT[2]:return "Use the move while the other car is in front of you."
	return ""

func tick(dt: float,_humans: Array,moves: Dictionary) -> void:
	if s.phase!="live":return
	var d=s.drill
	if d.state!="active":
		feedback-=dt
		if feedback>0:return
		d.state="pass" if verdict=="pass" else "miss"
		if verdict=="pass":
			d.earned+=1
			if d.earned==COUNT:d.state="done"
		else:d.reason=verdict
		_stage("brief",C.BRIEF_SECONDS)
		return
	var input=moves.get(0,STILL)
	if d.release:
		if input.a or input.b:return
		d.release=false
	if d.fresh:
		if s.practice!=0 or d.part!=1:
			if not input.a and not input.b and input.dir.length_squared()<0.09:return
		d.fresh=false
	if input.b and timing<0:timing=elapsed
	if input.dir.length_squared()>0.1:moved=true
	var plans={0:input,1:STILL}
	if s.practice==2:plans.merge({2:STILL,3:STILL})
	if s.practice==0 and d.part==1 and elapsed>=CHARGE and elapsed<CHARGE+dt:
		plans[1]={"dir":Vector2.ZERO,"a":true,"b":false}
	Arena.step(s.arena,plans,dt)
	elapsed+=dt
	s.timer=maxf(0,s.duration-s.arena.t)
	match s.practice:
		0:verdict=_grade_roof(s.arena)
		1:verdict=_grade_mine(s.arena)
		2:verdict=_grade_cars(s.arena)
	if not verdict.is_empty():
		d.state="hit" if verdict=="pass" else "replay"
		feedback=HOLD
