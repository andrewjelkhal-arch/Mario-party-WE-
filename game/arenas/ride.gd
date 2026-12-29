extends RefCounted
## Armored car circuit. A direction always means a screen direction.
## Paired crews rotate driver and gunner at halfway. Automatic aiming keeps a
## solo car viable. Distance is the unwrapped angle, never a requested lap.
const C = preload("res://core/config.gd")
const AXIS = Vector2(12.0,6.05)
const HALF_ROAD = 2.68
const PHOTO_GAP = 0.06
const MAX_SPEED = 10.5
const TURN_RATE = 5.65
const TURBO_CD = 4.4
const TURBO_TIME = 1.08
const FIRE_RATE = 0.5
const MANUAL_DELAY = FIRE_RATE*0.74
const ASSIST_DELAY = FIRE_RATE*0.97
const AUTO_DELAY = FIRE_RATE*1.22
const SHOT_SPEED = 25.0
const SHOT_LIFE = 0.63
const SHOT_LEAD = 0.83
const PULSE_RADIUS = 3.1
const PULSE_WINDOW = 0.48
const KEY_BUFFER = 0.125
const HANDOFF_GRACE = 0.38
const AIM_CHANGE_DOT = 0.94
const PIT = Vector2(8.52,2.72)
const AIM_REACH = 9.4
const MIN_AIM_DOT = 0.906
const PULSE_CD = 3.5
const TIRE = 0.66
const BARRIER = 0.7
const GATES_PER_LAP=4
const GATE_LANE=1.24
const GATE_HALF=1.14
const GATE_COAST=0.49
const GATE_FLASH=0.76
# Separate the lap tiebreak from gate points. A race lasts at most 42 s
# and a lap covers more than 40 m even along the inside edge.
const LAP_WEIGHT=1000
const GATE_WEIGHT=100*LAP_WEIGHT

static func gate_angle(index: int) -> float:
	return (float(index)+0.5)*TAU/GATES_PER_LAP

static func gate_lane(s: Dictionary,index: int) -> float:
	return GATE_LANE if posmod(index+s.seed,2) else -GATE_LANE

static func cross_gate(s: Dictionary,car: Dictionary,old: Vector2) -> void:
	# Move on after every crossing, including a miss. Backing up never
	# rewinds this car's progress. Other cars have independent gates.
	var angle=gate_angle(car.next_gate)
	if car.theta<angle:return
	var center=point(angle)
	var aim=tangent(angle)
	var delta=car.p-old
	var alignment=delta.dot(aim)
	var u=clampf((center-old).dot(aim)/alignment,0.0,1.0) if alignment>0.0001 else 1.0
	var offset=(old.lerp(car.p,u)-center).dot(normal(angle))
	var lane=gate_lane(s,car.next_gate)
	car.next_gate+=1
	car.gate_flash=-GATE_FLASH
	if absf(offset-lane)<=GATE_HALF:
		car.stamps+=1
		car.gate_flash=GATE_FLASH
		car.boost=maxf(car.boost,GATE_COAST)

static func distance_units(car: Dictionary) -> int:
	return roundi(car.dist*LAP_WEIGHT)

static func mark(car: Dictionary) -> int:
	return car.get("stamps",0)*GATE_WEIGHT+distance_units(car)

static func point(t: float, lane: float=0.0) -> Vector2:
	var radial = Vector2(sin(t),cos(t))
	return radial*AXIS + normal(t)*lane

static func normal(t: float) -> Vector2:
	return Vector2(sin(t)/AXIS.x,cos(t)/AXIS.y).normalized()

static func tangent(t: float) -> Vector2:
	return Vector2(cos(t)*AXIS.x,-sin(t)*AXIS.y).normalized()

# Refine the closest angle so car position and lap progress agree in corners.
static func nearest(p: Vector2, previous: float) -> float:
	var t = previous
	for k in 3:
		var d = Vector2(cos(t),-sin(t))*AXIS
		t += clampf((p-point(t)).dot(d)/d.length_squared(),-0.30,0.30)
	return t

static func make(_roster: Array, sides: Array, rig: int, seed_value: int) -> Dictionary:
	var actors = {}
	var cars = []
	var props = []
	var boosters = []
	for j in 12:
		var t = (j+0.43)*TAU/12
		var lane = [1.62,-1.45,0.0][(seed_value+j*7)%3]
		if j%3 == 1:
			boosters.append(point(t,lane))
		elif j!=0 and j!=11:
			props.append({"p":point(t,lane), "cd":0.0})
	# Drivers share the start line in a staggered grid. Each car tracks distance
	# from its own grid box instead of awarding those at the front a head start.
	for k in sides.size():
		var side = sides[k]
		# Assign a different front row each heat. A house or the first
		# controller must not always receive the inside line.
		var slot=posmod(k+(seed_value>>12),sides.size())
		var start = -floori(slot/3.0)*0.158
		var lane = (slot%3-1)*1.7
		if sides.size()==2:
			lane = (slot-0.5)*2.4
		cars.append({"p":point(start,lane),"f":tangent(start),"v":Vector2.ZERO,
			"turret":tangent(start),"start":start,"theta":start,"dist":0.0,
			"stamps":0,"next_gate":0,"gate_flash":0.0,
			"crew":side,"driver":side[0],"gunner":side[-1],"hits":0,"stun":0.0,
			"safe":1.1, "turbo_key":0.0,"wave_key":0.0,"fire_key":0.0, "cd":0.0, "gcd":0.0,"pcd":0.0, "wave":0.0,
			"rig":rig in side,"boost":0.0,"pad":0.0,"crash":0.0,"side":k,
			"line":C.bot_style(seed_value+47,side[0],256)*TAU/256.0,
			"launch":C.bot_style(seed_value+197,side[0],24)/30.0,
			"personality":C.bot_style(seed_value,side[0],13)})
		for seat in side:
			actors[seat]={"side":k,"score":0,"p":point(start,lane)}
	return {"game":2,"t":0.0,"duration":C.DURATION[2],"cars":cars,"actors":actors,
		"props":props,"pads":boosters,"shots":[],"seed":seed_value,"event":{},"swap":false}

static func _drive_ai(s: Dictionary, a: Dictionary) -> Dictionary:
	var level=s.get("difficulty",C.NORMAL)
	var frame=roundi(s.t/C.TICK)
	if frame<a.get("think_at",0):
		return a.plan
	a.think_at=frame+C.DRIVING_REACTION[level]+(a.personality%3)-1
	var drift=sin(s.t*1.57+a.line)
	var lane = [1.52,1.13,0.58][level]*drift+[0.18,-0.34,-0.93][level]
	var ahead = a.theta+[0.49,0.39,0.31][level]
	if s.get("special",false):
		var gap=gate_angle(a.next_gate)-a.theta
		var prep=1.0-smoothstep(0.21,1.03,gap)
		lane=lerpf(lane,gate_lane(s,a.next_gate)+[1.94,1.28,1.11][level]*drift,prep)
		ahead=a.theta+[0.42,0.31,0.23][level]
	var target = point(ahead,lane)
	var dir = a.p.direction_to(target)
	var pulse=false
	if level>0 and a.pcd<=0:
		for rival in s.cars:
			if rival.side!=a.side and rival.safe<=0 and rival.p.distance_to(a.p)<[0,2.45,3.02][level]:
				pulse=true
				break
	var period=[6.35,5.32,4.46][level]
	# A bot may hesitate at the start. The second grid slot must not
	# systematically wait almost an entire cooldown to use its first boost.
	a.plan={"dir":dir,"a":s.t>=a.launch and fmod(s.t-a.launch,period)<0.32,"b":pulse}
	return a.plan

static func _aim(s: Dictionary, a: Dictionary) -> Vector2:
	var closest = 7.75
	var shot: Vector2 = a.f
	for block in s.props:
		if block.cd>0:
			continue
		var diff: Vector2 = block.p-a.p
		if diff.normalized().dot(a.f)>0.84 and diff.length()<closest:
			shot = diff.normalized()
			closest=diff.length()
	for b in s.cars:
		if b.side == a.side or b.safe>0 or b.wave>0:
			continue
		var delta: Vector2 = b.p-a.p
		if delta.length()<closest and delta.normalized().dot(a.f)>-0.7:
			shot=(delta+b.v*delta.length()/SHOT_SPEED).normalized()
			closest=delta.length()
	return shot

static func _damage(s: Dictionary, a: Dictionary, attacker: int) -> void:
	if a.safe>0 or a.wave>0:
		return
	a.v *= 0.3
	a.stun = 0.36
	a.safe = 1.8
	a.crash = 0.4
	a.boost = 0.0
	a.turbo_key=0.0
	a.wave_key=0.0
	a.fire_key=0.0
	if attacker>=0:
		s.cars[attacker].hits += 1
	s.event = {"t":s.t,"type":"crash","i":a.driver,"j":attacker,"p":a.p}

static func inside_pit(pos: Vector2) -> bool:
	return (pos/PIT).length_squared()<1.0

# The same aim arc accommodates an eight-way keyboard or an analog stick.
# A manually directed turret leads a moving target, never snaps behind aim.
static func steer_gun(s: Dictionary, c: Dictionary, direction: Vector2) -> Vector2:
	var chosen=direction.normalized()
	var best=INF
	for group in [s.props,s.cars]:
		for target in group:
			var rival=target.has("crew")
			if rival:
				if target.side==c.side or target.safe>0 or target.wave>0: continue
			elif target.cd>0:
				continue
			var d: Vector2=target.p-c.p
			var distance=d.length()
			if distance>AIM_REACH or distance<0.01 or inside_pit(c.p+d*0.5):continue
			var alignment=d.normalized().dot(direction)
			if alignment<MIN_AIM_DOT:continue
			var cost=distance+(1.0-alignment)*29.0
			if cost>=best: continue
			var lead=d
			if rival:
				for k in 2:
					lead=d+target.v*(maxf(0.0,lead.length()-SHOT_LEAD)/SHOT_SPEED)
			var aim=lead.normalized()
			if aim.dot(direction)<0.79:continue
			best=cost
			chosen=aim
	return chosen

# Local gunner sight. Respect the pit and the projectile's flight time.
static func sight(s: Dictionary, c: Dictionary) -> float:
	var distance=1.5
	while distance<7.6:
		var p=c.p+c.turret*distance
		if inside_pit(p):return distance
		for target in s.props:
			if target.cd<=0 and target.p.distance_to(p)<BARRIER: return distance
		for target in s.cars:
			if target.side==c.side or target.safe>0:continue
			var predicted=target.p+target.v*((distance-SHOT_LEAD)/SHOT_SPEED)
			if predicted.distance_to(p)<TIRE:return distance
		distance+=0.35
	return distance

# Publish all pulses before resolving their impacts. Equal-frame pulses
# shield both crews. No crew loses a button press to its array position.
static func _pulses(s: Dictionary, pulsing: Array) -> void:
	for c in s.cars:
		if c.wave>0 or c.safe>0: continue
		var best=PULSE_RADIUS
		var owner=-1
		for other in pulsing:
			var dist=c.p.distance_to(other.p)
			if dist<best:
				best=dist
				owner=other.side
		if owner>=0:
			_damage(s,c,owner)
	for c in pulsing:
		for obstacle in s.props:
			if c.p.distance_to(obstacle.p)<PULSE_RADIUS:
				obstacle.cd=4.2

# Paired cars use the same physical button for sustained fire and turbo.
# Remember the gunner's last sample, including through a stun. A genuinely
# new press or direction on the handoff tick must work immediately.
static func handoff(s: Dictionary,c: Dictionary,moves: Dictionary,drive: Dictionary,gun: Dictionary) -> Dictionary:
	if c.crew.size()==1:return drive
	var age=s.t-s.duration*0.5
	if not s.swap:
		if age>=-KEY_BUFFER and not gun.is_empty():
			c.hold_fire=gun.a
			c.hold_aim=gun.dir.normalized() if gun.dir.length_squared()>0.1 else Vector2.ZERO
		elif c.has("hold_fire"):
			c.erase("hold_fire")
			c.erase("hold_aim")
		return drive
	if not c.has("hold_fire"):return drive
	var human=moves.has(c.driver)
	c.hold_fire=c.hold_fire and human and drive.a
	# An unchanged backwards aim should not throw the car into a U-turn.
	# Moving the stick (or pointing the other way) takes over at once.
	var guiding=human and age<HANDOFF_GRACE and drive.dir.length_squared()>0.1 and drive.dir.normalized().dot(c.hold_aim)>AIM_CHANGE_DOT
	if not guiding:
		c.hold_aim=Vector2.ZERO
		if not c.hold_fire:
			c.erase("hold_fire")
			c.erase("hold_aim")
			return drive
	return {"a":drive.a and not c.hold_fire,"b":drive.b,"dir":tangent(c.theta) if guiding else drive.dir}

static func step(s: Dictionary, moves: Dictionary, dt: float) -> void:
	s.t += dt
	s.swap = s.t+0.000001>=s.duration*0.5
	if s.get("twist",false): traffic(s)
	for prop in s.props:
		prop.cd = maxf(0,prop.cd-dt)
	for c in s.cars:
		if c.crew.size()>1 and s.swap and c.driver!=c.crew[1]:
			c.driver = c.crew[1]
			c.gunner = c.crew[0]
			c.fire_key=0.0
			c.turbo_key=0.0
		for key in ["stun","safe","cd","gcd","pcd","wave","boost","pad","crash","turbo_key","wave_key","fire_key"]:
			c[key] = maxf(0.0,c[key]-dt)
	var previous=[]
	var driving=[]
	var pulsing=[]
	for c in s.cars:
		if s.get("special",false):
			previous.append(c.p)
			c.gate_flash=move_toward(c.gate_flash,0,dt)
		var drive = moves[c.driver] if moves.has(c.driver) else _drive_ai(s,c)
		var gun = moves.get(c.gunner,{})
		drive=handoff(s,c,moves,drive,gun)
		driving.append(drive)
		var auto = gun.is_empty() or c.gunner==c.driver
		var manual = not auto and gun.dir.length_squared()>0.1
		var aim = steer_gun(s,c,gun.dir.normalized()) if manual else _aim(s,c)
		if aim.length_squared()>0.0:
			c.turret = aim
		if c.stun>0:continue
		if drive.a: c.turbo_key=KEY_BUFFER
		if (not auto and gun.b) or drive.b: c.wave_key=KEY_BUFFER
		if auto or gun.a: c.fire_key=KEY_BUFFER
		if c.turbo_key>0 and c.cd <= 0:
			c.turbo_key=0.0
			c.cd = TURBO_CD
			c.boost = TURBO_TIME
		if c.wave_key>0 and c.pcd<=0:
			c.wave_key=0.0
			c.pcd = PULSE_CD
			pulsing.append(c)
		if c.fire_key>0 and c.gcd<=0:
			c.fire_key=0.0
			s.shots.append({"p":c.p+c.turret*SHOT_LEAD,"v":c.turret*SHOT_SPEED,
				"side":c.side,"life":SHOT_LIFE})
			c.gcd = AUTO_DELAY if auto else (MANUAL_DELAY if manual else ASSIST_DELAY)
	if not pulsing.is_empty():
		for c in pulsing: c.wave=PULSE_WINDOW
		_pulses(s,pulsing)
	for idx in s.cars.size():
		var c=s.cars[idx]
		var drive=driving[idx]
		if c.stun <= 0:
			var active = drive.dir.length_squared()>0.1
			var wanted: Vector2 = drive.dir.normalized() if active else tangent(c.theta)
			c.f = c.f.rotated(clampf(c.f.angle_to(wanted),-dt*TURN_RATE,dt*TURN_RATE))
			var speed = MAX_SPEED*(1.65 if c.boost>0 else 1.0)
			if c.rig and not s.get("special",false):
				speed *= 1.0+C.RIG_SPEED_PERCENT*0.01
			if not active:
				speed *= 0.58
			if not moves.has(c.driver):
				var level=s.get("difficulty",C.NORMAL)
				speed *= C.DRIVER_BASE[level]+C.DRIVER_SPREAD[level]*c.personality
			c.v = c.v.lerp(c.f*speed,dt*8.6)
		c.p += c.v*dt
		for pad in s.pads:
			if c.p.distance_to(pad)<1.24 and c.pad<=0:
				c.boost = maxf(c.boost,0.65)
				c.pad = 1.15
	# Test impacts against a common set of crates. Destroying a crate and
	# hitting a fellow driver on the same frame are independent.
	for obstacle in s.props:
		if obstacle.cd>0: continue
		for c in s.cars:
			if c.p.distance_to(obstacle.p)<TIRE+BARRIER:
				obstacle.cd = 3.6
				if c.boost<=0:
					_damage(s,c,-1)
	for i in s.cars.size():
		var a = s.cars[i]
		for j in range(i+1,s.cars.size()):
			var b = s.cars[j]
			var delta: Vector2 = b.p-a.p
			if delta.length() >= TIRE*2:
				continue
			var push = delta.normalized()*(TIRE*2-delta.length())*0.5
			a.p -= push
			b.p += push
			a.v -= push*4.0
			b.v += push*4.0
		a.theta = nearest(a.p,a.theta)
		var center = point(a.theta)
		var side = normal(a.theta)
		var offset = (a.p-center).dot(side)
		var limit = HALF_ROAD-0.26
		if absf(offset)>limit:
			a.p = center+side*signf(offset)*limit
			a.v -= side*side.dot(a.v)*1.1
		a.dist = (a.theta-a.start)/TAU
		if s.get("special",false):cross_gate(s,a,previous[i])
		for seat in a.crew:
			s.actors[seat].score = a.stamps if s.get("special",false) else floori(a.dist*100)
			s.actors[seat].p = a.p
	for k in range(s.shots.size()-1,-1,-1):
		var shot = s.shots[k]
		shot.p += shot.v*dt
		shot.life -= dt
		if inside_pit(shot.p):
			s.shots.remove_at(k)
			continue
		for prop in s.props:
			if prop.cd<=0 and shot.p.distance_to(prop.p)<BARRIER+0.24:
				prop.cd=4.0
				shot.life=0.0
				s.event={"type":"smash","t":s.t,"p":prop.p,"i":s.cars[shot.side].gunner}
				break
		if shot.life>0.0:
			for c in s.cars:
				if c.side!=shot.side and (c.wave>0 or c.safe<=0) and shot.p.distance_to(c.p)<TIRE+0.34:
					_damage(s,c,shot.side)
					shot.life=0.0
					break
		if shot.life<=0:
			s.shots.remove_at(k)

static func ranking(s: Dictionary) -> Array:
	var order = s.actors.keys()
	order.sort_custom(func(i,j):
		var a = s.cars[s.actors[i].side]
		var b = s.cars[s.actors[j].side]
		if a.stamps!=b.stamps:return a.stamps>b.stamps
		if distance_units(a)!=distance_units(b):
			return distance_units(a)>distance_units(b)
		return i<j)
	return order

const VAN_RATE=0.60
const VAN_LANE=1.39

static func alternate(s: Dictionary) -> void:
	var slot=0
	for k in range(0,s.props.size(),2):
		var prop=s.props[k]
		prop.offset=1.07+slot*TAU/3.0
		prop.lane_shift=float((s.seed+k)%7)
		slot+=1
	traffic(s)

## Vans approach from the opposite direction. Their position is a pure
## function of match time, so the snapshot is also enough for the replay.
static func traffic(s: Dictionary) -> void:
	for prop in s.props:
		if prop.has("offset"):
			var theta=prop.offset-s.t*VAN_RATE
			prop.p=point(theta,VAN_LANE*sin(2.0*theta+prop.lane_shift))
