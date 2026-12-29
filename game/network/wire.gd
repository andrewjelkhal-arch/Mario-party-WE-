extends RefCounted
## Self-contained hot state for one fixed step. Geometry, rock layout,
## cosmetics, crew and input mappings travel reliably at phase boundaries.
## Every frame decodes against that baseline, never the preceding datagram.
const ROOF_VECTOR=["p","v","face"]
const ROOF_SCALAR=["cd","guard","gcd","stun","safe","out","rescue","charge",
	"score","falls","hits","kos","parries","chute","recent","hit_by","wave","damage","shove","block"]
const MINE_SCALAR=["z","x","lane","step_cd","pick","stun","blink","boom",
	"rock","score","finish","blasts","last_hit","hits","crate","dir","supply","armed","was_b","gold","shine"]
const RACE_VECTOR=["p","v","f","turret"]
const RACE_SCALAR=["theta","dist","hits","stun","safe","cd","pcd","gcd","boost",
	"pad","wave","crash","turbo_key","wave_key","fire_key","stamps","next_gate","gate_flash"]
const CREW_WORDS=3
const SHOT_WORDS=6
const SHOT_CAP=48
const C=preload("res://core/config.gd")

static func _vec(out: PackedFloat32Array,v: Vector2) -> void:
	out.append(v.x)
	out.append(v.y)

static func _write(out: PackedFloat32Array,record: Dictionary,vectors: Array,scalars: Array) -> void:
	for key in vectors:
		_vec(out,record[key])
	for key in scalars:
		out.append(float(record[key]))

static func _read(data: PackedFloat32Array,n: int,record: Dictionary,vectors: Array,scalars: Array) -> int:
	for key in vectors:
		record[key]=Vector2(data[n],data[n+1])
		n+=2
	for key in scalars:
		match typeof(record[key]):
			TYPE_INT:record[key]=roundi(data[n])
			TYPE_BOOL:record[key]=bool(data[n])
			_:record[key]=data[n]
		n+=1
	return n

static func pack(a: Dictionary) -> Array:
	if a.is_empty():
		return []
	var out=PackedFloat32Array([a.t])
	match a.game:
		0:
			out.append(a.radius)
			_vec(out,a.gust)
			for i in C.MAX_PLAYERS:
				if a.actors.has(i):
					_write(out,a.actors[i],ROOF_VECTOR,ROOF_SCALAR)
		1:
			out.append(a.alarm)
			for i in C.MAX_PLAYERS:
				if a.actors.has(i):
					var miner=a.actors[i]
					_write(out,miner,["dust_at"],MINE_SCALAR)
					for v in miner.hp:
						out.append(v)
		2:
			out.append(float(a.swap))
			for car in a.cars:
				_write(out,car,RACE_VECTOR,RACE_SCALAR)
				if car.crew.size()==2:
					out.append(float(car.get("hold_fire",false)))
					_vec(out,car.get("hold_aim",Vector2.ZERO))
			for prop in a.props:
				out.append(prop.cd)
			for shot in a.shots:
				_vec(out,shot.p)
				_vec(out,shot.v)
				out.append(shot.side)
				out.append(shot.life)
	return [out,a.event]

const Roof=preload("res://arenas/rooftop.gd")
const Mine=preload("res://arenas/mine.gd")
const Ride=preload("res://arenas/ride.gd")
const TYPES=[["wave","hit","counter","rescue","fall","brace","vault"],
	["dig","blast","collapse"],["crash","smash"]]

static func _whole(word: float, low: int, high: int) -> bool:
	return word>=low and word<=high and word==floorf(word)

static func _optional_actor(a: Dictionary, i) -> bool:
	return i is int and (i==-1 or a.actors.has(i))

static func valid_event(a: Dictionary,event: Dictionary,stamp: float) -> bool:
	if event.is_empty():return true
	if not event.get("i") is int or not a.actors.has(event.i) or not event.get("type") is String or event.type not in TYPES[a.game]:return false
	if not event.get("t") is float or not is_finite(event.t) or event.t<0.0 or event.t>stamp+0.0001:return false
	if a.game!=1 and (not event.get("p") is Vector2 or not event.p.is_finite()):return false
	match a.game:
		0:
			if not _optional_actor(a,event.get("j")) or not _optional_actor(a,event.get("blocked",-1)):return false
		1:
			if event.has("j"):return false
		2:
			if event.type=="smash":return not event.has("j")
			if not event.get("j") is int or event.j< -1 or event.j>=a.cars.size():return false
	return true

# Check every variable-length record and index before touching the rendered
# world. A damaged frame must not leave the first few actors on a newer step.
static func valid(a: Dictionary,data: PackedFloat32Array,event: Dictionary) -> bool:
	if data.size()<2 or data.size()>512 or data[0]<0.0 or data[0]>a.duration+C.TICK:return false
	for value in data:
		if not is_finite(value) or absf(value)>100000.0:return false
	if not valid_event(a,event,data[0]):return false
	match a.game:
		0:
			var stride=2*ROOF_VECTOR.size()+ROOF_SCALAR.size()
			if data.size()!=4+a.actors.size()*stride:return false
			if data[1]<Roof.FINAL_RADIUS-0.001 or data[1]>Roof.RADIUS+0.001:return false
			var hit=2*ROOF_VECTOR.size()+ROOF_SCALAR.find("hit_by")
			var chute=2*ROOF_VECTOR.size()+ROOF_SCALAR.find("chute")
			for n in range(4,data.size(),stride):
				var i=data[n+hit]
				if i!=floorf(i) or not _optional_actor(a,int(i)) or not _whole(data[n+chute],0,1):return false
		1:
			var stride=MINE_SCALAR.size()+5
			var depth=Mine.depth(a)
			if data.size()!=2+a.actors.size()*stride or not _whole(data[1],-1,2):return false
			var rock=2+MINE_SCALAR.find("rock")
			var blasts=2+MINE_SCALAR.find("blasts")
			var key=2+MINE_SCALAR.find("was_b")
			for n in range(2,data.size(),stride):
				if data[n+2]<0 or data[n+2]>depth+1 or data[n+3]<0 or data[n+3]>2:return false
				if not _whole(data[n+4],0,2) or not _whole(data[n+rock],-1,depth-1):return false
				if not _whole(data[n+blasts],0,Mine.RELOAD) or not _whole(data[n+key],0,1):return false
				for k in 3:
					if not _whole(data[n+stride-3+k],0,Mine.DOOR):return false
		2:
			var stride=2*RACE_VECTOR.size()+RACE_SCALAR.size()
			var paired=a.cars[0].crew.size()==2
			if paired:stride+=CREW_WORDS
			var base=2+a.cars.size()*stride+a.props.size()
			var rest=data.size()-base
			if rest<0 or rest%SHOT_WORDS!=0 or rest/SHOT_WORDS>SHOT_CAP or not _whole(data[1],0,1):return false
			var age=data[0]-a.duration*0.5
			if bool(data[1])!=(age>=-0.000001):return false
			var gate=2*RACE_VECTOR.size()+RACE_SCALAR.find("next_gate")
			var points=2*RACE_VECTOR.size()+RACE_SCALAR.find("stamps")
			for k in a.cars.size():
				var n=2+k*stride
				if paired:
					var pos=n+stride-CREW_WORDS
					var aim=Vector2(data[pos+1],data[pos+2]).length_squared()
					if not _whole(data[pos],0,1) or aim>1.0001:return false
					if age < -Ride.KEY_BUFFER-0.0001 and (aim>0 or data[pos]!=0):return false
					if age>Ride.HANDOFF_GRACE+0.0001 and aim>0:return false
				var credit=C.RIG_GATE_CREDIT if a.get("special",false) and a.cars[k].rig else 0
				if not _whole(data[n+gate],0,ceili(a.duration/C.TICK)) or not _whole(data[n+points],credit,int(data[n+gate])+credit):return false
			for n in range(base,data.size(),SHOT_WORDS):
				if not _whole(data[n+4],0,a.cars.size()-1) or data[n+5]<0 or data[n+5]>Ride.SHOT_LIFE+0.001:return false
		_:return false
	return true

static func unpack(a: Dictionary,payload: Array) -> bool:
	if payload.size()!=2 or not payload[0] is PackedFloat32Array or not payload[1] is Dictionary or a.is_empty():return false
	var data: PackedFloat32Array=payload[0]
	var event: Dictionary=payload[1]
	if not valid(a,data,event):return false
	var n=2
	match a.game:
		0:
			a.radius=data[1]
			a.gust=Vector2(data[2],data[3])
			n=4
			for i in C.MAX_PLAYERS:
				if a.actors.has(i):
					n=_read(data,n,a.actors[i],ROOF_VECTOR,ROOF_SCALAR)
		1:
			a.alarm=roundi(data[1])
			for i in C.MAX_PLAYERS:
				if a.actors.has(i):
					var miner=a.actors[i]
					n=_read(data,n,miner,["dust_at"],MINE_SCALAR)
					for lane in 3:
						miner.hp[lane]=roundi(data[n])
						n+=1
		2:
			a.swap=bool(data[1])
			for car in a.cars:
				n=_read(data,n,car,RACE_VECTOR,RACE_SCALAR)
				if car.crew.size()==2:
					var aim=Vector2(data[n+1],data[n+2])
					if bool(data[n]) or aim!=Vector2.ZERO:
						car.hold_fire=bool(data[n])
						car.hold_aim=aim
					else:
						car.erase("hold_fire")
						car.erase("hold_aim")
					n+=CREW_WORDS
				car.driver=car.crew[-1] if a.swap else car.crew[0]
				car.gunner=car.crew[0] if a.swap else car.crew[-1]
				for i in car.crew:
					a.actors[i].p=car.p
					a.actors[i].score=car.stamps if a.get("special",false) else floori(car.dist*100)
			for prop in a.props:
				prop.cd=data[n]
				n+=1
			a.shots.clear()
			while n<data.size():
				a.shots.append({"p":Vector2(data[n],data[n+1]),"v":Vector2(data[n+2],data[n+3]),
					"side":roundi(data[n+4]),"life":data[n+5]})
				n+=SHOT_WORDS
		_:
			return false
	a.t=data[0]
	if a.game==2 and a.get("twist",false):
		preload("res://arenas/ride.gd").traffic(a)
	a.event=event
	return true
