extends RefCounted
## Armored car circuit. A direction always means a screen direction.
## Paired crews rotate driver and gunner at halfway. Automatic aiming keeps a
## solo car viable. Distance is the unwrapped angle, never a requested lap.
const C = preload("res://core/config.gd")
const AXIS = Vector2(12.0,6.05)
const HALF_ROAD = 2.68
const MAX_SPEED = 10.5
const TURN_RATE = 5.65
const TURBO_CD = 4.4
const TURBO_TIME = 1.08
const FIRE_RATE = 0.5
const PULSE_CD = 3.5
const TIRE = 0.66
const BARRIER = 0.7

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
		var start = -floori(k/3.0)*0.158
		var lane = (k%3-1)*1.7
		if sides.size()==2:
			lane = (k-0.5)*2.4
		cars.append({"p":point(start,lane),"f":tangent(start),"v":Vector2.ZERO,
			"turret":tangent(start),"start":start,"theta":start,"dist":0.0,
			"crew":side,"driver":side[0],"gunner":side[-1],"hits":0,"stun":0.0,
			"safe":1.1, "cd":0.0, "gcd":0.0,"pcd":0.0, "wave":0.0,
			"rig":rig in side,"boost":0.0,"pad":0.0,"crash":0.0,"side":k,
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
	var drift=sin(s.t*1.57+a.side*3.64)
	var lane = [1.52,1.13,0.58][level]*drift+[0.18,-0.34,-0.93][level]
	var ahead = a.theta+[0.49,0.39,0.31][level]
	var target = point(ahead,lane)
	var dir = a.p.direction_to(target)
	var pulse=false
	if level>0 and a.pcd<=0:
		for rival in s.cars:
			if rival.side!=a.side and rival.safe<=0 and rival.p.distance_to(a.p)<[0,2.45,3.02][level]:
				pulse=true
				break
	var period=[6.35,5.32,4.46][level]
	a.plan={"dir":dir,"a":fmod(s.t+a.side*0.79,period)<0.32,"b":pulse}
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
		if b.side == a.side or b.safe>0:
			continue
		var delta: Vector2 = b.p-a.p
		if delta.length()<closest and delta.normalized().dot(a.f)>-0.7:
			shot=(delta+b.v*delta.length()/26.0).normalized()
			closest=delta.length()
	return shot

static func _damage(s: Dictionary, a: Dictionary, attacker: int) -> void:
	if a.safe>0:
		return
	a.v *= 0.3
	a.stun = 0.36
	a.safe = 1.8
	a.crash = 0.4
	a.boost = 0.0
	if attacker>=0:
		s.cars[attacker].hits += 1
	s.event = {"t":s.t,"type":"crash","i":a.driver,"j":attacker,"p":a.p}

static func step(s: Dictionary, moves: Dictionary, dt: float) -> void:
	s.t += dt
	s.swap = s.t>=s.duration*0.5
	if s.get("twist",false): traffic(s)
	for prop in s.props:
		prop.cd = maxf(0,prop.cd-dt)
	for c in s.cars:
		if c.crew.size()>1 and s.swap:
			c.driver = c.crew[1]
			c.gunner = c.crew[0]
		for key in ["stun","safe","cd","gcd","pcd","wave","boost","pad","crash"]:
			c[key] = maxf(0.0,c[key]-dt)
		var drive = moves[c.driver] if moves.has(c.driver) else _drive_ai(s,c)
		var gun = moves.get(c.gunner,{})
		var auto = gun.is_empty() or c.gunner==c.driver
		var aim = _aim(s,c)
		if not auto and gun.dir.length_squared()>0.1:
			aim = gun.dir.normalized()
		if aim.length_squared()>0.0:
			c.turret = aim
		if c.stun <= 0:
			if drive.a and c.cd <= 0:
				c.cd = TURBO_CD
				c.boost = TURBO_TIME
			if ((not auto and gun.b) or drive.b) and c.pcd<=0:
				c.wave = 0.48
				c.pcd = PULSE_CD
				for other in s.cars:
					if other.side!=c.side and other.p.distance_to(c.p)<3.1:
						_damage(s,other,c.side)
				for obstacle in s.props:
					if c.p.distance_to(obstacle.p)<3.1:
						obstacle.cd=4.2
			if (auto or gun.a) and c.gcd<=0:
				s.shots.append({"p":c.p+c.turret*0.83,"v":c.turret*25.0,
					"side":c.side,"life":0.63})
				c.gcd = FIRE_RATE*(1.22 if auto else 0.74)
			var active = drive.dir.length_squared()>0.1
			var wanted: Vector2 = drive.dir.normalized() if active else tangent(c.theta)
			c.f = c.f.rotated(clampf(c.f.angle_to(wanted),-dt*TURN_RATE,dt*TURN_RATE))
			var speed = MAX_SPEED*(1.65 if c.boost>0 else 1.0)
			if c.rig:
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
		for obstacle in s.props:
			if obstacle.cd<=0 and c.p.distance_to(obstacle.p)<TIRE+BARRIER:
				obstacle.cd = 3.6
				if c.boost<=0 and c.wave<=0:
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
		for seat in a.crew:
			s.actors[seat].score = floori(a.dist*100)
			s.actors[seat].p = a.p
	for k in range(s.shots.size()-1,-1,-1):
		var shot = s.shots[k]
		shot.p += shot.v*dt
		shot.life -= dt
		for prop in s.props:
			if prop.cd<=0 and shot.p.distance_to(prop.p)<BARRIER+0.24:
				prop.cd=4.0
				shot.life=0.0
				s.event={"type":"smash","t":s.t,"p":prop.p,"i":s.cars[shot.side].gunner}
				break
		if shot.life>0.0:
			for c in s.cars:
				if c.side!=shot.side and c.safe<=0 and shot.p.distance_to(c.p)<TIRE+0.34:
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
		if a.dist != b.dist:
			return a.dist > b.dist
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
