extends RefCounted
## A three-lane first-person excavation race. Everyone reads the same seeded
## rock face but each miner breaks their own route. Depth is measured in rows.
const C = preload("res://core/config.gd")
const ROWS = 39
const STRIDE = 3.7
const WIDTH = 2.7
const SPEED = 1.58
const PICK = 0.335
const START_BLASTS = 2
const RELOAD = 4
const LANE_TIME = 0.235
const LANE_SPEED = 6.3
const BLAST_BUFFER = 0.36
const SUPPLY_FLASH = 0.86
const QUAKE_INTERVAL = 6.5
const ALERT = 1.72
const STUN_TIME = 1.18
const ROW_GOLD=1
const SEAM_BONUS=3
const EXIT_BONUS=8
const SHINE_TIME=0.62

static func make(_roster: Array, sides: Array, rig: int, seed_value: int) -> Dictionary:
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_value
	var rows = PackedByteArray()
	for n in ROWS:
		var costs = [rng.randi_range(1,2),rng.randi_range(2,4),rng.randi_range(4,6)]
		if n%4==2:
			costs[0]=0
		if n%5==4:
			costs[0]=2
			costs[1]=5
		if n%6==4:
			costs[1]=7 # Striped powder crate. Two hits, adds dynamite.
		if n==0:
			costs = [0,0,0]
		for j in 3:
			rows.append(costs.pop_at(rng.randi_range(0,costs.size()-1)))
	var actors = {}
	for k in sides.size():
		for i in sides[k]:
			var start=C.RIG_MINE_START if i==rig else 0
			actors[i] = {"z":float(start),"x":1.0,"lane":1,"step_cd":0.0,"pick":0.0,
				"stun":0.0,"blink":0.0,"boom":0.0,"left":0,"dir":0,
				"hp":[0,0,0],"rock":-1,"score":start,"finish":-1.0,"gold":0,"shine":0.0,
				"side":k,"blasts":START_BLASTS,
				"last_hit":-1.0,"dust_at":Vector2.ZERO,"choice":1,"hits":0,
				"crate":0.0,"supply":0.0,"armed":0.0,"was_b":false,"pace":C.bot_style(seed_value,i,12)}
	return {"game":1,"t":0.0,"duration":C.DURATION[1],"actors":actors,
		"rows":rows,"seed":seed_value,"event":{},"alarm":-1,"cleared":false}

static func depth(s: Dictionary) -> int:
	return s.rows.size()/3

const FINAL_ROWS=4

# The obstruction-free last row still advances at 60 Hz. If the roof
# falls on the very tick the miner would arrive, the stun resolves first.
# Leave a little headroom for the time/position rounding in a guest view.
static func threatened(s: Dictionary,miner: Dictionary) -> bool:
	if s.alarm<0:return false
	if miner.score<depth(s):return true
	var arrival=maxf(0.0,(depth(s)+1-miner.z)/SPEED)
	var warning=QUAKE_INTERVAL-fmod(s.t,QUAKE_INTERVAL)
	return warning<=ceili((arrival+0.00001)/C.TICK)*C.TICK+miner.stun+0.00001

static func closing(s: Dictionary) -> bool:
	var start=depth(s)-FINAL_ROWS
	for i in s.actors:
		if s.actors[i].score>=start:return true
	return false

static func hp_for(code: int) -> int:
	return 2 if code==7 else code

# The full seam layout travels with the cave once. Every player gets the
# same choice on a given row. No bonus can hide inside a gate or empty lane.
static func mark_gold(s: Dictionary) -> void:
	s.seams=PackedInt32Array()
	var rng=RandomNumberGenerator.new()
	rng.seed=s.seed+19531
	for row in depth(s):
		var options=[]
		if row%2==1:
			for k in 3:
				if s.rows[row*3+k] in [2,3,4,5,6]:options.append(k)
		s.seams.append(options[rng.randi_range(0,options.size()-1)] if not options.is_empty() else -1)

static func seam(s: Dictionary,row: int) -> int:
	return s.seams[row] if s.has("seams") and row>=0 and row<s.seams.size() else -1

static func ai(s: Dictionary, i: int, a: Dictionary) -> Dictionary:
	var level=s.get("difficulty",C.NORMAL)
	var frame=roundi(s.t/C.TICK)
	if frame<a.get("think_at",0):
		return a.plan
	a.think_at=frame+C.MINE_REACTION[level]+(a.pace%3)-1
	var n = mini(depth(s)-1,floori(a.z))
	var target = a.lane
	var best = 100.0
	var costly = false
	if a.rock>=0:
		n = a.rock
	var pay=seam(s,n)
	for lane in 3:
		var hp = a.hp[lane] if a.rock>=0 else hp_for(s.rows[n*3+lane])
		var rate = hp+absf(lane-a.x)*0.72
		rate += sin(n*5.67+i*3.777+lane*2.8)*([1.92,1.42,0.87][level]-float(a.pace)*0.062)
		if lane==pay:rate-=[1.38,2.20,5.2][level]
		if lane == s.alarm:
			rate += 5.0
		if rate < best:
			best = rate
			target = lane
			costly = hp>=(2 if level==2 or (level==1 and a.pace>=9) else 3)
	if a.rock<0 and a.pace<[12,10,0][level] and s.alarm<0:
		target = a.lane
	a.plan={"dir":Vector2(signi(target-a.lane),0),
		"a":sin(s.t*3.1+i) > [-0.54,-0.64,-0.94][level]-a.pace*0.024,
		"b":costly and target!=pay and a.rock>=0 and a.blasts>0 and target==a.lane}
	return a.plan

static func step(s: Dictionary, moves: Dictionary, dt: float) -> void:
	var old_time: float = s.t
	s.t += dt
	var wave = floori(s.t/QUAKE_INTERVAL)
	var fall = wave > floori(old_time/QUAKE_INTERVAL)
	var supply=[]
	var warned = s.alarm
	s.alarm = (s.seed + wave*5)%3 if not s.get("twist",false) and fmod(s.t,QUAKE_INTERVAL) >= QUAKE_INTERVAL-ALERT else -1
	for i in s.actors:
		var a = s.actors[i]
		for key in ["step_cd","pick","stun","blink","boom","crate","supply","shine"]:
			a[key]=maxf(0,a[key]-dt)
		if fall and a.lane==warned:
			a.stun=STUN_TIME
			s.event={"t":s.t,"type":"collapse","i":i}
		var m = moves[i] if moves.has(i) else ai(s,i,a)
		# One charge per press. Keep a quick tap across a late lane change,
		# pick recovery or brief network delay, never across a row change.
		# Remote releases can be lost. Only a fresh press can spend powder,
		# including when an older hold comes back after an input timeout.
		if m.b and m.get("tap_b",not a.was_b) and a.blasts>0 and a.stun<=0:
			a.armed=BLAST_BUFFER
		if not m.b: a.armed=maxf(0,a.armed-dt)
		if a.stun>0: a.armed=0.0
		a.was_b=m.b
		var dir = 0
		if absf(m.dir.x)>0.3:
			dir=1 if m.dir.x>0.0 else -1
		if dir!=0 and (a.step_cd<=0 or dir!=a.dir) and a.stun<=0:
			a.lane = clampi(a.lane+dir,0,2)
			a.step_cd = LANE_TIME
		a.dir = dir
		a.x = move_toward(a.x,a.lane,dt*LANE_SPEED)
		if a.stun>0:
			continue
		if a.rock<0:
			var next = floori(a.z)+1
			a.z = minf(a.z+dt*SPEED,next)
			if a.z>=next:
				if next > depth(s):
					a.finish = s.t
					s.cleared = true
					a.score = depth(s)
					if s.get("special",false):a.gold+=EXIT_BONUS
					continue
				a.rock=next-1
				for lane in 3:
					a.hp[lane]=hp_for(s.rows[a.rock*3+lane])
		var gate=a.rock>=0 and s.rows[a.rock*3]==DOOR
		if gate:
			var free=opening(s,a.rock)
			for k in 3: a.hp[k]=0 if free==k else DOOR
		if a.rock>=0 and absf(a.x-a.lane)<0.06:
			var lane = a.lane
			if a.hp[lane]>0 and a.pick <= 0 and ((not gate and m.a) or (a.armed>0 and a.blasts>0)):
				var blast = a.armed>0 and a.blasts>0
				a.pick = PICK
				a.last_hit=s.t
				a.dust_at=Vector2(lane,a.rock)
				a.hits+=1
				if blast:
					a.hp = [0,0,0]
					a.blasts-=1
					a.boom=0.36
				else:
					a.hp[lane]-=1
					a.blink=0.14
					if a.hp[lane]==0 and seam(s,a.rock)==lane:
						a.gold+=SEAM_BONUS
						a.shine=SHINE_TIME
				if a.hp[lane]==0 and s.rows[a.rock*3+lane]==7:
					if a.blasts<RELOAD:
						a.blasts+=1
						a.crate=0.55
					supply.append(i)
				s.event={"type":"blast" if blast else "dig","i":i,"t":s.t}
			if a.hp[lane]<=0:
				if s.get("special",false):a.gold+=ROW_GOLD
				a.score=a.rock+1
				a.rock=-1
				a.armed=0.0
	# Resolve gifts after both partners have moved. A seat appearing first in
	# the dictionary must not deliver usable dynamite a frame earlier.
	for sender in supply:
		for i in s.actors:
			var other=s.actors[i]
			if i!=sender and other.side==s.actors[sender].side and other.blasts<RELOAD:
				other.blasts+=1
				other.supply=SUPPLY_FLASH

static func depth_milli(actor: Dictionary) -> int:
	return roundi(actor.z*1000)

static func mark(actor: Dictionary) -> int:
	# Depth wins, then whether the last wall has actually been cleared.
	return depth_milli(actor)*100+actor.score

static func ranking(s: Dictionary) -> Array:
	var order = s.actors.keys()
	order.sort_custom(func(i,j):
		var a = s.actors[i]
		var b = s.actors[j]
		if s.get("special",false) and a.gold!=b.gold:return a.gold>b.gold
		if depth_milli(a)!=depth_milli(b):
			return depth_milli(a)>depth_milli(b)
		if a.score != b.score:
			return a.score>b.score
		if a.hits!=b.hits:
			return a.hits<b.hits
		return i<j)
	return order

const DOOR=8
const GATE_TIME=1.32
const GATES=[5,12,19,26,33]

static func alternate(s: Dictionary) -> void:
	# A vault door row replaces the collapse event. Always leave one lane
	# open, including when the player has spent all dynamite.
	for row in GATES:
		if row>=depth(s):break
		for lane in 3:
			s.rows[row*3+lane]=DOOR

static func opening(s: Dictionary,row: int) -> int:
	var step=floori(s.t/GATE_TIME)
	return [0,1,2,1][posmod(s.seed+row+step,4)]
