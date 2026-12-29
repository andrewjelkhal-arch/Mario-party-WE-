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
			for prop in a.props:
				out.append(prop.cd)
			for shot in a.shots:
				_vec(out,shot.p)
				_vec(out,shot.v)
				out.append(shot.side)
				out.append(shot.life)
	return [out,a.event]

static func unpack(a: Dictionary,payload: Array) -> bool:
	if payload.size()!=2 or not payload[0] is PackedFloat32Array or not payload[1] is Dictionary or a.is_empty():
		return false
	var data: PackedFloat32Array=payload[0]
	var event: Dictionary=payload[1]
	if data.size()<2 or data.size()>512 or not is_finite(data[0]) or data[0]<0.0:
		return false
	if not event.is_empty():
		if not event.has_all(["i","t","type"]) or not a.actors.has(event.i) or not event.t is float or not event.type is String:
			return false
		if a.game!=1 and (not event.get("p") is Vector2 or not event.p.is_finite()):
			return false
		if a.game==0 and (not event.get("j") is int or (event.j!=-1 and not a.actors.has(event.j))):
			return false
	for value in data:
		if not is_finite(value) or absf(value)>100000.0:
			return false
	var n=2
	match a.game:
		0:
			if data.size()!=4+a.actors.size()*(2*ROOF_VECTOR.size()+ROOF_SCALAR.size()):
				return false
			a.radius=data[1]
			a.gust=Vector2(data[2],data[3])
			n=4
			for i in C.MAX_PLAYERS:
				if a.actors.has(i):
					n=_read(data,n,a.actors[i],ROOF_VECTOR,ROOF_SCALAR)
		1:
			var stride=MINE_SCALAR.size()+5
			if data.size()!=2+a.actors.size()*stride or data[1]<-1 or data[1]>2:
				return false
			for k in a.actors.size():
				var lane=data[2+stride*k+4]
				if lane<0 or lane>2:
					return false
			a.alarm=roundi(data[1])
			for i in C.MAX_PLAYERS:
				if a.actors.has(i):
					var miner=a.actors[i]
					n=_read(data,n,miner,["dust_at"],MINE_SCALAR)
					for lane in 3:
						miner.hp[lane]=roundi(data[n])
						n+=1
		2:
			var base=2+a.cars.size()*(2*RACE_VECTOR.size()+RACE_SCALAR.size())+a.props.size()
			var rest=data.size()-base
			if rest<0 or rest%SHOT_WORDS!=0 or rest/SHOT_WORDS>SHOT_CAP:
				return false
			a.swap=bool(data[1])
			for car in a.cars:
				n=_read(data,n,car,RACE_VECTOR,RACE_SCALAR)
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
