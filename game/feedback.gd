extends RefCounted
## Read only completed simulation steps. Predicted motion, movie playback
## and replay seeks must never actuate a real device.
const SCALE=[0.0,0.44,1.0]
# Weak motor, strong motor, duration in seconds.
const BUMP=Vector3(0.14,0.58,0.107)
const HEAVY=Vector3(0.33,0.87,0.162)
const POP=Vector3(0.64,0.16,0.079)
const TAP=Vector3(0.32,0.04,0.044)
const BOOST=Vector3(0.57,0.32,0.120)
const FIELDS=[
	["falls","stun","hits","parries","wave","rescue","kos"],
	["stun","hits","boom","gold","crate"],
	["stun","cd","gcd","pcd","pad","hits","next_gate"]
]
var epoch=-1
var time=-1.0
var previous={}
var running={}
var motor: Callable=_output

func _output(id: int,pulse: Vector3) -> void:
	if pulse==Vector3.ZERO:
		Input.stop_joy_vibration(id)
	else:
		Input.start_joy_vibration(id,pulse.x,pulse.y,pulse.z)

func stop() -> void:
	if epoch<0:return
	for id in running:motor.call(id,Vector3.ZERO)
	running.clear()
	previous.clear()
	epoch=-1
	time=-1.0

static func pulse(game: int,seat: int,f: Dictionary,old: Dictionary) -> Vector3:
	match game:
		0:
			if f.falls>old.falls or f.rescue>old.rescue:return HEAVY
			if f.stun>old.stun:return BUMP
			if f.wave>old.wave or f.kos>old.kos:return BOOST
			if f.parries>old.parries or f.hits>old.hits:return POP
		1:
			if f.stun>old.stun:return HEAVY
			if f.boom>old.boom:return BUMP
			if f.gold>old.gold or f.crate>old.crate:return POP
			if f.hits>old.hits:return TAP
		2:
			if f.stun>old.stun:return HEAVY
			if f.pcd>old.pcd:return BUMP
			if f.next_gate>old.next_gate:return POP if f.gate_flash>0 else BUMP
			if seat==f.driver and (f.cd>old.cd or f.pad>old.pad):return BOOST
			if seat==f.gunner:
				if f.hits>old.hits:return POP
				# A solo driver's turret fires continuously on its own.
				if f.driver!=seat and f.gcd>old.gcd:return TAP
	return Vector3.ZERO

func frame(s: Dictionary,seats: Array,devices: Array,pads: Array,level: int) -> void:
	if level<=0 or level>=SCALE.size() or pads.is_empty() or s.get("phase")!="live":
		stop()
		return
	if s.epoch!=epoch:
		stop()
		epoch=s.epoch
	var a=s.arena
	if a.t<=time:return
	# A reconnect can skip many events. Use that snapshot as a baseline.
	var fresh=time>=0 and a.t-time<0.25
	time=a.t
	for slot in mini(seats.size(),devices.size()):
		var i=seats[slot]
		var id=devices[slot]
		if id<0 or id not in pads or i==s.contest.proxy or not a.actors.has(i):continue
		var f=a.actors[i]
		if a.game==2:f=a.cars[f.side]
		var old=previous.get(id,{})
		if fresh and old.get("seat")==i:
			var p=pulse(a.game,i,f,old)
			if p!=Vector3.ZERO:
				p.x*=SCALE[level]
				p.y*=SCALE[level]
				motor.call(id,p)
				running[id]=true
		old.seat=i
		for key in FIELDS[a.game]:old[key]=f[key]
		previous[id]=old
