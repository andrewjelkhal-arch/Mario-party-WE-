extends RefCounted
## Fixed-step planar contacts and short impulses make every fall reproducible.
## Client ragdolls are visual only. Local and remote fighters use the same step.
const C = preload("res://core/config.gd")
const RADIUS = 8.45
const FINAL_RADIUS = 4.45
const SHRINK_DELAY = 6.0
const SPEED = 6.85
const ATTACK_RANGE = 2.95
const SWING = 0.88
const WINDUP = 0.225
const AIM_DOT = 0.04
const BUFFER = 0.135
const FALL_TIME = 1.35
const RETURN_TIME = 1.14
const RETURN_SPEED = 8.1
const WAVE_TIME = 0.44
const RESPAWN_SHIELD = 1.15
const WIND_PERIOD = 9.0
const WIND_START = 7.6
const WIND_WARNING = 1.25
const GUARD = 0.42
const GUARD_RESET = 1.68
const HIT = 7
const KO = 100
const FALL = 23
const CREDIT_TIME = 3.7
const ZONE_RADIUS = 2.31
const ZONE_PERIOD = 0.5
const ZONE_LOOP = 12.0

# A continuous path, initially centered so no spawn gets free points.
# As the roof shrinks the center stays a full radius inside the rim.
static func zone(s: Dictionary,lead: float=0.0) -> Vector2:
	var t=s.t+lead
	var angle=(s.seed%16)*TAU/16.0 + t*TAU/ZONE_LOOP*(1.0 if s.seed%2 else -1.0)
	var reach=maxf(0.0,s.radius-ZONE_RADIUS-0.45)
	var width=smoothstep(1.6,4.5,t)*(0.72+0.27*sin(t*0.821))
	return Vector2.RIGHT.rotated(angle)*width*reach

static func inside(s: Dictionary,f: Dictionary) -> bool:
	return f.out<=0 and f.rescue<=0 and f.p.distance_squared_to(zone(s))<=ZONE_RADIUS*ZONE_RADIUS

static func make(roster: Array, sides: Array, rig: int, seed_value: int) -> Dictionary:
	var actors = {}
	# Rotate the assignment independently of the low bits driving gusts,
	# crane and ring movement. Neighbors still start next to each other.
	var start=posmod(seed_value>>16,roster.size())
	for n in roster.size():
		var i = roster[n]
		var slot=(n+start)%roster.size()
		var p = Vector2.LEFT.rotated(TAU*slot/roster.size()+float(seed_value%10)*0.05)*5.3
		actors[i] = {"p":p,"v":Vector2.ZERO,"face":-p.normalized(),"cd":0.0,
			"guard":0.0,"gcd":0.0,"stun":0.0,"safe":0.0,"out":0.0,
			"hit_by":-1,"recent":0.0,"damage":0,"shove":0.0,"block":0.0,"hits":0,"kos":0,"falls":0,"score":0,
			"chute":i==rig, "rescue":0.0, "wave":0.0,"parries":0,"charge":0.0,
			"side":0,"skill":C.bot_style(seed_value,i,8)}
	for k in sides.size():
		for i in sides[k]:
			actors[i].side = k
	return {"game":0,"t":0.0,"duration":C.DURATION[0],"actors":actors,
		"radius":RADIUS,"event":{}, "gust":Vector2.ZERO, "seed":seed_value}

static func ai(s: Dictionary, i: int, seats: Array) -> Dictionary:
	var f = s.actors[i]
	var level=s.get("difficulty",C.NORMAL)
	var frame=roundi(s.t/C.TICK)
	if frame<f.get("think_at",0):
		return f.plan
	f.think_at=frame+C.ROOF_REACTION[level]+(f.skill%3)-1
	var target = null
	var distance = INF
	var block_wave=false
	for j in seats:
		var o = s.actors[j]
		if f.side==o.side or o.out>0:continue
		if o.rescue>0:
			# Use the same landing cue as a player. Attentive challengers
			# try a guard late in the descent if it is off cooldown.
			if o.rescue<GUARD-0.04 and f.skill>=[8,4,1][level]:block_wave=true
			continue
		var d = f.p.distance_to(o.p) + o.safe*1.7
		if d < distance:
			distance = d
			target = o
	var toward: Vector2 = -f.p.normalized()
	var go = false
	var block = false
	if target != null:
		toward = f.p.direction_to(target.p)
		var rhythm = sin(s.t*(2.4+f.skill*0.14)+i*8.0)
		if distance > ATTACK_RANGE or f.cd>0.1:
			toward = toward.rotated(rhythm * (0.36 if f.cd<0.15 else 1.12))
		if f.cd>0.4 and distance<2.2:
			toward = (toward.rotated(1.5)-f.p*0.15).normalized()
		go = distance < ATTACK_RANGE+0.2 and rhythm > [-0.35,-0.58,-0.72][level] - 0.028*f.skill
		block = not go and distance<3.3 and target.cd < 0.24 and rhythm < -0.6 and level>0
		if target.charge>0 and distance<3.7 and level>0 and rhythm>(0.92 if level==1 else 0.27):
			block = true
	if s.get("special",false):
		var aim=zone(s,[0.0,0.21,0.36][level])
		var offset=Vector2.RIGHT.rotated(f.skill*2.4+i*3.4+s.t*0.48)
		aim+=offset*[1.54,0.97,0.56][level]
		if f.p.distance_to(aim)>[1.25,0.94,0.61][level] or target==null or distance>ATTACK_RANGE:
			toward=f.p.direction_to(aim)
			go=go and distance<ATTACK_RANGE and toward.dot(f.p.direction_to(target.p))>0.26
		elif not go:
			toward*=0.23
	if f.p.length()>s.radius-1.15:
		toward = (-f.p.normalized()+toward*0.33).normalized()
	f.plan={"dir":toward, "a":go, "b":block or block_wave}
	return f.plan

static func gust_dir(s: Dictionary) -> Vector2:
	var angle = floori(s.t/WIND_PERIOD)*1.85 + (s.seed%4)*PI*0.5
	return Vector2.RIGHT.rotated(angle)

static func step(s: Dictionary, moves: Dictionary, dt: float) -> void:
	s.t += dt
	s.radius = lerpf(RADIUS,FINAL_RADIUS,smoothstep(SHRINK_DELAY,s.duration-1.0,s.t))
	var gust_age = fmod(s.t,WIND_PERIOD)
	s.gust = Vector2.ZERO
	if gust_age>WIND_START and not s.get("twist",false):
		s.gust = gust_dir(s)*sin((gust_age-WIND_START)*PI/(WIND_PERIOD-WIND_START))
	# Resolve coincident contacts, exact distance ties and overlapping
	# highlights in a reproducible order. Rotate first turn each tick.
	var seats=s.actors.keys()
	seats.sort()
	var first=posmod(s.seed+roundi(s.t/C.TICK),seats.size())
	if first>0:seats=seats.slice(first)+seats.slice(0,first)
	# Every fighter commits to an input before any fighter moves, starts a
	# swing or recovers. No last seat gets a same-tick reaction advantage.
	var plans=moves.duplicate()
	for i in seats:
		var f=s.actors[i]
		if not plans.has(i) and f.out<=0 and f.rescue<=0:
			plans[i]=ai(s,i,seats)
	var attacks = []
	var reentries=[]
	for i in seats:
		var f = s.actors[i]
		for key in ["cd","gcd","guard","stun","safe","recent","wave","shove","block"]:
			f[key] = maxf(0.0,f[key]-dt)
		if f.out > 0:
			f.out = maxf(0,f.out-dt)
			f.p += f.v*dt
			f.v *= exp(-4.0*dt)
			if f.out <= 0:
				f.p = Vector2.RIGHT.rotated(i*2.4+s.t*0.21)*1.85
				f.v = Vector2.ZERO
				f.hit_by = -1
				f.safe = RESPAWN_SHIELD
				f.face = -f.p.normalized()
			continue
		if f.rescue > 0:
			f.rescue = maxf(0.0,f.rescue-dt)
			f.p = f.p.move_toward(Vector2.ZERO,dt*RETURN_SPEED)
			if f.rescue == 0:
				f.safe = 0.8
				reentries.append(i)
			continue
		var m = plans[i]
		var dir: Vector2 = m.dir.limit_length()
		# A short grace period for taps made just before a cooldown ends.
		# Held buttons still repeat, and a guard always beats a shove.
		if f.stun<=0:
			if m.a: f.shove=BUFFER
			if m.b: f.block=BUFFER
		if f.charge > 0:
			f.charge = maxf(0.0, f.charge-dt)
			if f.charge == 0:
				attacks.append(i)
		if f.stun <= 0 and f.charge <= 0 and not i in attacks:
			if dir.length() > 0.1:
				f.face = dir.normalized()
			if f.block>0 and f.gcd <= 0 and f.cd < SWING-0.2:
				f.block=0.0
				f.shove=0.0
				f.guard = GUARD
				f.gcd = GUARD_RESET
			if f.shove>0 and f.cd <= 0 and f.guard <= 0:
				f.shove=0.0
				f.charge = WINDUP
				f.cd = SWING
				f.safe = 0.0
				# A short, readable lunge. Running in should not sail through
				# a stationary target while the briefcase is winding up.
				f.v = f.v*0.34+f.face*3.25
			else:
				var desired = dir*SPEED*(0.34 if f.guard > 0 else 1.0)
				f.v = f.v.move_toward(desired,52.0*dt)
		elif f.stun > 0:
			f.v *= exp(-3.2*dt)
		f.v += s.gust * (2.0 if f.guard > 0 else 12.0)*dt
		f.p += f.v*dt
	_contacts(s,seats)
	if s.get("twist",false):
		_collision(s,swing(s),seats)
	for i in reentries:
		_return_wave(s,i,seats)
	if not attacks.is_empty():
		_resolve_attacks(s,attacks,seats)
	for i in seats:
		var f = s.actors[i]
		if f.p.length() <= s.radius+0.08 or f.out > 0 or f.rescue > 0:
			continue
		_cancel(f)
		f.damage=0
		f.stun = 0.0
		f.guard = 0.0
		if f.chute:
			f.chute = false
			f.rescue = RETURN_TIME
			f.v = Vector2.ZERO
			s.event = {"t":s.t,"type":"rescue","i":i,"j":i,"p":f.p}
		else:
			var j = f.hit_by if f.recent > 0 else -1
			if j != -1:
				if not s.get("special",false):s.actors[j].score += KO
				s.actors[j].kos += 1
			else:
				if not s.get("special",false):f.score -= FALL
			f.falls += 1
			f.out = FALL_TIME
			f.v = f.v.limit_length(12)
			s.event = {"t":s.t,"type":"fall","i":i,"j":j,"p":f.p}
		# Preserve the scorer throughout the fall so multiple knockouts in a
		# single update remain individually legible to a late spectator.
		f.hit_by = f.hit_by if f.out>0 and f.recent>0 else -1
		f.recent = 0.0

	if s.get("special",false):
		var frame=roundi(s.t/C.TICK)
		if frame%roundi(ZONE_PERIOD/C.TICK)==0:
			for f in s.actors.values():
				if inside(s,f):
					f.score+=2 if f.get("sponsor",false) and f.score<C.RIG_RING_TICKS*2 else 1

# A deliberate counter reflects an incoming shove even during return
# protection. Otherwise a timed press can spend its full cooldown in vain.
static func protected(f: Dictionary) -> bool:
	return f.out>0 or f.rescue>0 or (f.safe>0 and f.guard<=0)

static func _return_wave(s: Dictionary,i: int,seats: Array) -> void:
	var f=s.actors[i]
	f.wave=WAVE_TIME
	var guarded=-1
	for j in seats:
		var o=s.actors[j]
		if o.side==f.side or protected(o) or f.p.distance_to(o.p)>C.RIG_REENTRY_RANGE:
			continue
		if o.guard>0:
			guarded=j
			o.parries+=1
			continue
		o.v=f.p.direction_to(o.p)*C.RIG_REENTRY_FORCE
		_cancel(o)
		o.damage+=1
		o.stun=0.41
		o.hit_by=i
		o.recent=CREDIT_TIME
		if not s.get("special",false):f.score+=HIT
		f.hits+=1
	s.event={"t":s.t,"type":"wave","i":i,"j":i,"p":f.p,"blocked":guarded}

static func _contacts(s: Dictionary,seats: Array) -> void:
	for idx in seats.size()-1:
		var a = s.actors[seats[idx]]
		if a.out > 0 or a.rescue > 0:
			continue
		for j in range(idx+1,seats.size()):
			var b = s.actors[seats[j]]
			if b.out > 0 or b.rescue > 0:
				continue
			var delta: Vector2 = b.p-a.p
			var d = delta.length()
			if d >= 1.12:
				continue
			var normal = delta/d if d>0.001 else Vector2.RIGHT
			var push = normal*(1.12-d)*0.5
			a.p -= push
			b.p += push
			var impulse = maxf(0.0,(a.v-b.v).dot(normal))*0.56
			a.v -= normal*impulse
			b.v += normal*impulse

static func _cancel(f: Dictionary) -> void:
	f.charge=0.0
	f.shove=0.0
	f.block=0.0

static func _resolve_attacks(s: Dictionary, attacks: Array,seats: Array=[]) -> void:
	if seats.is_empty():seats=s.actors.keys()
	# Collect before applying. Opposing shoves on exactly the same step can
	# trade. A shield or earlier hit interrupts an unfinished swing. Multiple
	# impacts on one target score once, favouring a counter then the closest
	# impact. Rotate the last-resort priority on a truly symmetric exchange.
	var impacts={}
	var first=posmod(s.seed+roundi(s.t/C.TICK),C.MAX_PLAYERS)
	for i in attacks:
		var f=s.actors[i]
		if f.stun>0 or f.out>0 or f.rescue>0:
			continue
		for j in seats:
			var o=s.actors[j]
			if o.side==f.side or protected(o):
				continue
			var diff: Vector2=o.p-f.p
			var distance=diff.length()
			if distance>ATTACK_RANGE or diff.normalized().dot(f.face)<AIM_DOT:
				continue
			var counter=o.guard>0
			var victim=i if counter else j
			var hitter=j if counter else i
			var priority=(0 if counter else 1)*100000+roundi(distance*1000)*C.MAX_PLAYERS+posmod(hitter-first,C.MAX_PLAYERS)
			if impacts.has(victim) and impacts[victim].priority<priority:
				continue
			var aim=(diff.normalized()*0.8+f.face*0.2).normalized()
			impacts[victim]={"hitter":hitter,"counter":counter,"aim":-aim if counter else aim,"priority":priority}
	for i in impacts:
		var hit=impacts[i]
		var victim=s.actors[i]
		var hitter=s.actors[hit.hitter]
		var force=(21.8 if hit.counter else 18.4)+minf(victim.damage*0.23,2.4)
		_cancel(victim)
		victim.v=hit.aim*force
		victim.stun=0.34
		victim.hit_by=hit.hitter
		victim.recent=CREDIT_TIME
		victim.safe=0.27
		victim.damage+=1
		if not s.get("special",false):hitter.score+=HIT
		hitter.hits+=1
		if hit.counter:
			hitter.parries+=1
		s.event={"t":s.t,"type":"counter" if hit.counter else "hit","i":i,
			"j":hit.hitter,"p":victim.p}

static func ranking(s: Dictionary) -> Array:
	var order = s.actors.keys()
	order.sort_custom(func(i,j):
		var a = s.actors[i]
		var b = s.actors[j]
		if a.score != b.score:
			return a.score > b.score
		if a.falls != b.falls:
			return a.falls < b.falls
		if not is_equal_approx(a.p.length(), b.p.length()):
			return a.p.length() < b.p.length()
		return i < j)
	return order

## An overhead safe on a crane swings across the tower. Use the same arc for
## the model, its warning strip and collision. No new live network fields.
const CABLE=23.0
const ARC=0.69
const SWEEP=6.0
const PASS_TIME=2.85
const WARNING=1.53
const COLLISION_RADIUS=1.62
const IMPACT=22.8

static func alternate(s: Dictionary) -> void:
	s.gust=Vector2.ZERO

static func swing(s: Dictionary) -> Dictionary:
	var time=fmod(s.t,SWEEP)
	var sweep=floori(s.t/SWEEP)
	var start=SWEEP-PASS_TIME-0.32
	var dir=Vector2.RIGHT.rotated((s.seed%8+sweep*3)*PI/4.0)
	var progress=clampf((time-start)/PASS_TIME,0,1)
	var angle=-ARC*cos(PI*progress)
	var x=CABLE*sin(angle)
	var height=CABLE*(1.0-cos(angle))
	return {"warning":time>=start-WARNING and progress<0.77,
		"visible":time>=start and progress<1.0,
		"p":dir*x,"direction":dir,"height":height,"angle":angle,
		"moving":time>=start and progress<1.0 and height<1.92}

static func _collision(s: Dictionary,ball: Dictionary,seats: Array=[]) -> void:
	if not ball.moving:return
	if seats.is_empty():seats=s.actors.keys()
	for i in seats:
		var f=s.actors[i]
		if f.safe>0 or f.rescue>0 or f.out>0 or f.p.distance_to(ball.p)>COLLISION_RADIUS:
			continue
		f.safe=0.50
		var guarded=f.guard>0
		if guarded:
			f.v=Vector2.ZERO
		else:
			f.v=ball.direction*IMPACT
			_cancel(f)
			f.stun=0.42
		s.event={"type":"brace" if guarded else "vault","i":i,"j":-1,"p":f.p,"t":s.t}
