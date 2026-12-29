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
	final_dash()
	margins()
	fighters()
	rooftop_order()
	starting_marks()
	parachute()
	racers()
	handoff()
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
	for fill in range(Mine.RELOAD+1):
		var s=Mine.make([0,1],[[0,1]],-1,6829)
		var f=s.actors[0]
		f.blasts=fill
		f.rock=4
		f.hp=[3,1,4]
		f.z=5.0
		s.rows[13]=7
		s.actors[1].blasts=0
		Mine.step(s,{0:PRESS,1:IDLE},C.TICK)
		check(f.blasts==mini(fill+1,Mine.RELOAD) and (f.crate>0)==(fill<Mine.RELOAD),"announce only dynamite that fit")
		check(s.actors[1].supply>0 and s.actors[1].blasts==1,"a full bag still sends spare powder")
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

# Move the fall across both sides of every possible last-row finish tick.
# Compare the preview, including its guest packet, to the actual physics.
func final_dash():
	for depth in [Mine.ROWS,31]:
		var mine=Mine.make([0],[[0]],-1,1)
		mine.rows.resize(depth*3)
		mine.actors[0].score=depth-Mine.FINAL_ROWS-1
		check(not Mine.closing(mine),"don't ring before the last four rows")
		mine.actors[0].score+=1
		check(Mine.closing(mine),"warn other tunnels")
		mine.actors[0].score=depth
		for tick in range(1,ceili(1.0/(Mine.SPEED*C.TICK))+1):
			for offset in [-1,0,1,2]:
				var frame=tick+offset
				if frame<1:continue
				var run=mine.duplicate(true)
				run.actors[0].z=depth+1.0-(tick-0.5)*C.TICK*Mine.SPEED
				run.t=Mine.QUAKE_INTERVAL-(frame-0.5)*C.TICK
				run.alarm=1
				var guest=mine.duplicate(true)
				var warned=Mine.threatened(run,run.actors[0])
				check(Wire.unpack(guest,Wire.pack(run)) and Mine.threatened(guest,guest.actors[0])==warned,"guest final warning")
				for j in tick:
					Mine.step(run,{0:IDLE},C.TICK)
					if run.actors[0].stun>0:break
				check(warned==(not run.cleared) and warned==(frame<=tick),"final dash tick %d offset %d"%[tick,offset])

func margins() -> void:
	var Pace=preload("res://ui/mine_pace.gd")
	var s=Mine.make([0,1,2,3],[[0,1],[2,3]],-1,7)
	s.special=true
	for i in 4:
		var a=s.actors[i]
		a.z=[8.5422,11.001,12.201,7.0][i]
		a.score=int(a.z)
		a.gold=[16,14,19,8][i]
	var race=Pace.read(s,Arena.standings(s))
	check(race.first==2 and race.by_side[0].first==1,"first to the gem can differ from the highest gold total")
	check(race.by_side[0].label=="3 gold ahead" and race.by_side[1].label=="3 gold back","compare team sums")
	s.special=false
	race=Pace.read(s,Arena.standings(s))
	check(race.by_side[1].label=="1.2 ahead" and race.by_side[0].label=="1.2 back","compare fastest teammates")
	s.actors[1].z=s.actors[2].z
	s.actors[1].score=s.actors[2].score-1
	race=Pace.read(s,Arena.standings(s))
	check(race.by_side[0].label=="<0.1 back","equal positions can have different clear counts")
	s.actors[1].score+=1
	race=Pace.read(s,Arena.standings(s))
	check(race.by_side[0].label=="Tied" and race.by_side[1].lead==0,"dead heat")
	s=Mine.make([0,1,2,3],[[0],[1],[2],[3]],-1,7)
	for i in 4:s.actors[i].z=[10.0,4.825,7.32,5.44][i]
	race=Pace.read(s,Arena.standings(s))
	check(race.by_side[0].label=="2.7 ahead" and race.by_side[3].label=="4.6 back","lead compares runner-up, chaser compares leader")

func parachute() -> void:
	# Start both ways round. A one-tick guard must be judged on the
	# impact frame, independent of the order the two seats were added.
	var drop=ceili(Roof.RETURN_TIME/C.TICK)
	for pair in [[0,1],[1,0]]:
		for frame in [1,drop-18,drop,drop+1]:
			var world=Roof.make(pair,[[0],[1]],1,208)
			var guard=world.actors[0]
			var owner=world.actors[1]
			guard.p=Vector2.LEFT*3.6
			owner.p=Vector2.RIGHT*(Roof.RADIUS+0.5)
			for k in drop+2:
				Roof.step(world,{0:ALT if k==frame else IDLE,1:IDLE},C.TICK)
			var braced=frame>1 and frame<=drop
			check(world.event.type=="wave","one return impact")
			check((guard.parries==1)==braced and (world.event.blocked==0)==braced,"block matches impact frame")
			check(owner.score==(0 if braced else Roof.HIT),"no shove points on a block")
			check((guard.stun<=0)==braced and guard.damage==int(not braced),"block prevents stun and damage")
			var copy=world.duplicate(true)
			check(Wire.unpack(copy,Wire.pack(world)) and copy.event==world.event,"replicate blocked wave")

func fighters() -> void:
	for pair in [[0,1],[1,0]]:
		var world=Roof.make(pair,[[0],[1]],-1,546)
		var x=world.actors[0]
		var y=world.actors[1]
		x.p=Vector2.LEFT
		y.p=Vector2.RIGHT
		x.face=Vector2.RIGHT
		y.face=Vector2.LEFT
		x.hits=21
		var idle=world.duplicate(true)
		Roof._resolve_attacks(world,pair)
		check(x.score==Roof.HIT and y.score==Roof.HIT,"simultaneous shoves trade")
		check(x.v== -y.v and x.v.x<0,"scoring more does not make a player lighter")
		var early=idle.duplicate(true)
		early.actors[1].charge=0.03
		early.actors[0].charge=0.01
		for k in 3:Roof.step(early,{0:IDLE,1:IDLE},C.TICK)
		check(early.actors[1].stun>0 and early.actors[1].charge==0 and early.actors[0].score==Roof.HIT and early.actors[1].score==0,"earlier shove interrupts opponent")
		var guard=idle.duplicate(true)
		guard.actors[0].charge=0.01
		guard.actors[1].gcd=0.0
		Roof.step(guard,{0:PRESS,1:ALT},C.TICK)
		check(guard.actors[1].parries==1 and guard.actors[0].v.x<0,"parry on contact")
		for active in [true,false]:
			guard=idle.duplicate(true)
			guard.actors[0].charge=0.01
			guard.actors[1].safe=Roof.RESPAWN_SHIELD
			Roof.step(guard,{0:IDLE,1:ALT if active else IDLE},C.TICK)
			check(guard.actors[1].damage==0 and guard.actors[1].safe>0,"protection absorbs contact")
			check(guard.actors[1].parries==int(active) and guard.actors[0].damage==int(active),"deliberate counter during protection")
			guard=idle.duplicate(true)
			guard.actors[1].safe=Roof.RESPAWN_SHIELD
			guard.actors[1].guard=0.25 if active else 0.0
			Roof._return_wave(guard,0,pair)
			check(guard.actors[1].parries==int(active) and guard.actors[1].damage==0,"active guard still credited against wave")
		guard=idle.duplicate(true)
		guard.actors[1].gcd=0.065
		guard.actors[0].cd=0.074
		Roof.step(guard,{0:PRESS,1:ALT},C.TICK)
		for k in 6:Roof.step(guard,{0:IDLE,1:IDLE},C.TICK)
		check(guard.actors[1].guard>0 and guard.actors[0].charge>0,"buffer near cooldown")
		var miss=idle.duplicate(true)
		miss.actors[0].face=Vector2.LEFT
		Roof._resolve_attacks(miss,[0])
		check(miss.actors[1].damage==0,"no hits behind attacker")
		miss.actors[0].p=Vector2.LEFT*Roof.RADIUS
		miss.actors[0].damage=6
		miss.actors[0].v=Vector2.LEFT*14
		Roof.step(miss,{0:IDLE,1:IDLE},C.TICK)
		check(miss.actors[0].out>0 and miss.actors[0].damage==0,"fall resets knockback")
		var three=Roof.make([0,1,2],[[0],[1],[2]],-1,9)
		for i in 2:
			three.actors[i].face=Vector2.RIGHT
			three.actors[i].p=Vector2.LEFT*(2.9-i*1.3)
		three.actors[2].p=Vector2.ZERO
		Roof._resolve_attacks(three,pair)
		check(three.actors[2].hit_by==1 and three.actors[2].damage==1,"nearest attacker gets one credit")

	var multi=Roof.make([0,1,2,3],[[0],[1],[2],[3]],-1,17)
	for i in 3:
		var f=multi.actors[i]
		f.p=Vector2.LEFT.rotated(i)*10.0
		f.hit_by=3
		f.recent=1.0 if i!=1 else 0.0
	var restored=multi.duplicate(true)
	Roof.step(multi,{0:IDLE,1:IDLE,2:IDLE,3:IDLE},C.TICK)
	check(multi.actors[3].kos==2 and multi.actors[3].score==Roof.KO*2 and multi.actors[1].score==-Roof.FALL,"multi knockouts and unassisted fall")
	check(Wire.unpack(restored,Wire.pack(multi)),"shared frame with three falls")
	for i in 3:
		check(restored.actors[i].out>0 and restored.actors[i].hit_by==(-1 if i==1 else 3),"retain only valid credit for each fall")
		multi.actors[i].out=0.01
	Roof.step(multi,{0:IDLE,1:IDLE,2:IDLE,3:IDLE},C.TICK)
	for i in 3:check(multi.actors[i].out==0 and multi.actors[i].hit_by==-1,"clear credit on return")

func rooftop_order() -> void:
	# Reversing insertion order must not change anyone's inputs, collisions
	# or the winner. To repeat the larger audit, pass 96 after --.
	var args=OS.get_cmdline_user_args()
	var count=clampi(int(args[0]),1,500) if args.size()>0 else 1
	var rng=RandomNumberGenerator.new()
	rng.seed=19890514
	for layout in 4:
		for k in count:
			var owner=rng.randi_range(0,7)
			var guest=(owner+rng.randi_range(1,7))%8
			var seed_value=rng.randi()
			for rig in [-1,owner]:
				same_fight({"finale":false,"game":0,"roster":[guest,owner],"sides":[[guest],[owner]],
					"rig":rig,"seed":seed_value,"twist":layout%2==1,"special":layout>=2})
		same_fight({"finale":true,"game":0,"roster":range(8),"sides":[[0,1],[2,3],[4,5],[6,7]],
			"rig":-1,"seed":19890514+layout,"twist":layout%2==1,"special":layout>=2})
	# A fighter with a fast reaction cannot see a button that was first
	# pressed this tick. Compare the stored bot input with and without it.
	var changed=false
	for time in 60:
		var s=Roof.make([0,1],[[0],[1]],-1,318)
		s.t=float(time)/60.0
		s.actors[0].p=Vector2.LEFT
		s.actors[1].p=Vector2.RIGHT
		var b=s.duplicate(true)
		Roof.step(s,{0:PRESS},C.TICK)
		Roof.step(b,{0:IDLE},C.TICK)
		if s.actors[1].plan!=b.actors[1].plan:changed=true
	check(not changed,"no same-tick reaction to a human attack")

func starting_marks() -> void:
	for count in range(2,C.MAX_PLAYERS+1):
		var roster=range(count)
		var sides=roster.map(func(i):return [i])
		var positions={}
		for rotation in count:
			var seed_value=(rotation<<16)+37
			var ordinary=Roof.make(roster,sides,-1,seed_value)
			var rigged=Roof.make(roster,sides,1,seed_value)
			for i in count:
				var f=ordinary.actors[i]
				check(f.p==rigged.actors[i].p and f.face==-f.p.normalized(),"no extra advantage from spawn selection")
				check(is_equal_approx(f.p.length(),5.3),"equal travel to center")
			var start=ordinary.actors[1].p.rotated(-float(seed_value%10)*0.05)
			var mark=posmod(roundi((start.angle()-PI)*count/TAU),count)
			positions[mark]=1
		check(positions.size()==count,"every starting mark available to a fixed seat")

func same_fight(setup: Dictionary) -> void:
	var a=Arena.make(setup)
	var b=a.duplicate(true)
	var order=a.actors.keys()
	order.reverse()
	b.actors.clear()
	for i in order:b.actors[i]=a.actors[i].duplicate(true)
	var done=false
	while not done:
		done=Arena.step(a,{},C.TICK)
		Arena.step(b,{},C.TICK)
	check(Arena.standings(a)==Arena.standings(b),"same result when reordered")
	check(a.event==b.event,"same last impact when reordered")
	for i in order:check(a.actors[i]==b.actors[i],"same state when reordered")

func racers() -> void:
	for side in [[0,1],[1,0]]:
		var race=Ride.make([0,1],[[side[0]],[side[1]]],-1,970)
		for c in race.cars:
			c.safe=0.0
			c.gcd=1.0
		var base=race.duplicate(true)
		Ride.step(race,{0:ALT,1:ALT},C.TICK)
		check(race.cars[0].wave>0 and race.cars[1].wave>0,"simultaneous shields")
		check(race.cars[0].stun==0 and race.cars[1].stun==0,"simultaneous pulses cancel")
		race=base.duplicate(true)
		race.cars[0].pcd=0.08
		Ride.step(race,{side[0]:ALT,side[1]:IDLE},C.TICK)
		for i in 6:Ride.step(race,{0:IDLE,1:IDLE},C.TICK)
		check(race.cars[0].hits==1 and race.cars[1].stun>0,"tap buffered through pulse cooldown")
		race=base.duplicate(true)
		race.shots=[{"p":race.cars[0].p,"v":Vector2.ZERO,"side":1,"life":0.55}]
		Ride.step(race,{side[0]:ALT,side[1]:IDLE},C.TICK)
		check(race.cars[0].stun==0 and race.shots.is_empty(),"wave absorbs incoming fire")
	var race=Ride.make([0,1,2,3],[[0,1],[2,3]],-1,888)
	race.shots=[{"p":Vector2.ZERO,"v":Vector2.RIGHT,"side":1,"life":0.63}]
	race.props=[]
	var c=race.cars[0]
	var target=race.cars[1]
	target.p=c.p+Vector2(4,0.3)
	target.v=Vector2.DOWN*4.0
	target.safe=0.0
	var manual=Ride.steer_gun(race,c,Vector2.RIGHT)
	check(manual.y>0.1 and manual.is_normalized(),"manual shot leads moving rival")
	check(Ride.steer_gun(race,c,Vector2.LEFT)==Vector2.LEFT,"manual gun never turns backwards")
	var move={"dir":Vector2.RIGHT,"a":true,"b":false}
	Ride.step(race,{0:IDLE,1:move,2:IDLE,3:IDLE},C.TICK)
	check(race.shots.size()==1 and race.shots[0].side==0,"pit absorbs incoming shot")
	check(c.gcd==Ride.MANUAL_DELAY and c.gcd<Ride.ASSIST_DELAY,"manual aim reward")
	check(Ride.sight(race,c)<7.6,"gunner sight tracks nearest collision")
	race.t=race.duration*0.5-0.01
	c.cd=0.0
	Ride.step(race,{0:IDLE,1:PRESS,2:IDLE,3:IDLE},C.TICK)
	check(c.driver==1 and c.gunner==0 and c.boost>0,"new driver active exactly at swap")

func handoff() -> void:
	# A gunner holding fire while aiming behind the car. The other gunner
	# presses the button for the first time on the actual switch frame.
	var aim={"dir":Vector2.LEFT,"a":true,"b":false}
	var guide={"dir":Vector2.LEFT,"a":true,"b":true}
	var steer={"dir":Vector2.DOWN,"a":true,"b":false}
	var crew={0:IDLE,1:aim,2:IDLE,3:IDLE}
	var race=Ride.make(crew.keys(),[[0,1],[2,3]],-1,887)
	race.props=[]
	race.pads=[]
	race.t=race.duration*0.5-2*C.TICK
	Ride.step(race,crew,C.TICK)
	var a=race.cars[0]
	var b=race.cars[1]
	var idle=race.duplicate(true)
	check(not race.swap and a.hold_fire and a.hold_aim==Vector2.LEFT,"sample aimed hold")
	crew[1]=guide
	crew[3]=PRESS
	Ride.step(race,crew,C.TICK)
	check(race.swap and a.driver==1 and a.gunner==0 and b.driver==3,"switch on scheduled physics frame")
	check(a.boost==0 and a.cd==0 and a.turbo_key==0 and a.wave>0,"inherited fire cannot burn turbo or silence pulse")
	check(b.boost>0 and b.cd>0,"new press at switch respected")
	check(crew[1]==guide and guide.dir==Vector2.LEFT and guide.a,"unmodified sampled input")
	for i in 6:Ride.step(race,crew,C.TICK)
	check(a.f.dot(Ride.tangent(a.theta))>0.98,"old aim follows road")
	var spun=race.duplicate(true)
	var frame=Wire.pack(race)
	check(Wire.unpack(idle,frame) and idle.cars[0].hold_fire and idle.cars[0].driver==1,"handoff in sparse packet")
	for k in ceili(Ride.HANDOFF_GRACE/C.TICK):
		Ride.step(spun,crew,C.TICK)
	check(spun.cars[0].f.dot(a.f)<0.95 and spun.cars[0].hold_aim==Vector2.ZERO,"aim filter expires on time")
	var last=a.f
	crew[1]=steer
	Ride.step(race,crew,C.TICK)
	check(a.f.dot(Vector2.DOWN)>last.dot(Vector2.DOWN) and a.hold_aim==Vector2.ZERO,"new steering wins immediately")
	check(a.boost==0 and a.hold_fire,"fire still held")
	crew[1]=IDLE
	Ride.step(race,crew,C.TICK)
	check(not a.get("hold_fire",false) and a.boost==0,"release is neutral")
	check(Wire.unpack(idle,Wire.pack(race)) and not idle.cars[0].has("hold_fire"),"new datagram clears released input")
	crew[1]=PRESS
	Ride.step(race,crew,C.TICK)
	check(a.boost>0 and a.cd>0,"next press launches turbo")
	var bot=spun.cars[0]
	bot.plan={"a":true,"dir":Vector2.RIGHT,"b":false}
	bot.think_at=99999
	crew.erase(1)
	Ride.step(spun,crew,C.TICK)
	check(not bot.has("hold_fire") and bot.boost>0,"bot takeover independent of disconnected controls")
