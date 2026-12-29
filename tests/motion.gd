extends SceneTree
## Compare camera-space inputs at 60 Hz using identical continuous games.
## The old path holds every remote sample until the next update. Both paths
## include the same exponential smoothing used by the game views.
const C=preload("res://core/config.gd")
const Mine=preload("res://arenas/mine.gd")
const Match=preload("res://core/match.gd")
const Presentation=preload("res://network/presentation.gd")
const Wire=preload("res://network/wire.gd")
const LABEL=["Roof","Mine","Road"]
var failed=0
var counts=0

func check(ok: bool,what: String) -> void:
	if not ok:
		failed+=1
		if failed<=5:printerr("FAIL ",what)
	counts+=1

func _initialize() -> void:
	for g in 3:
		for rough in [false,true]:
			run(g,rough)
	bounded_projection()
	if not failed:print("PASS motion / ",counts," checks")
	quit(1 if failed else 0)

func point(a: Dictionary,i: int) -> Vector2:
	if a.game==2:return a.cars[i].p
	var f=a.actors[i]
	if a.game==1:return Vector2(f.x*Mine.WIDTH,f.z*Mine.STRIDE)
	return f.p

func run(g: int,rough: bool) -> void:
	var sample=RandomNumberGenerator.new()
	sample.seed=78040+g
	var trail={}
	var m=Match.new()
	m.start(8,false,C.ROUNDS,145265,[],g,true,C.NORMAL,true)
	m._stage("live",m.s.arena.duration)
	var guest=m.s.duplicate(true)
	var queue=[]
	var projector=Presentation.new()
	var response=Vector2.ONE*(1.0-exp(-[37.0,27.0,36.0][g]*C.TICK))
	if g==1:response.x=1.0-exp(-31.0*C.TICK)
	var accel=[0.0,0.0]
	var miss=[0.0,0.0]
	var frames=0
	for tick in range(1,1801):
		m.tick(C.TICK,[],{})
		if m.s.phase!="live":break
		if tick%3==0 and (not rough or sample.randf()>0.08):
			var lag=sample.randi_range(2,6) if rough else 0
			queue.append([tick+lag,Wire.pack(m.s.arena)])
		for idx in range(queue.size()-1,-1,-1):
			var at=queue[idx]
			if at[0]>tick:continue
			if at[1][0][0]>guest.arena.t:
				check(Wire.unpack(guest.arena,at[1]),"valid source packet")
			queue.remove_at(idx)
		var base=var_to_bytes(guest) if tick%32==0 else PackedByteArray()
		projector.advance(guest,[],{},tick,-1)
		if not base.is_empty():check(base==var_to_bytes(guest),"rendering changed a snapshot")
		var view=guest.arena if projector.preview.is_empty() else projector.preview.arena
		for i in 8:
			var ref=point(m.s.arena,i)
			if g==0 and (m.s.arena.actors[i].out>0 or guest.arena.actors[i].out>0):
				trail.erase(i)
				continue
			if not trail.has(i):
				trail[i]={"age":0,"prev":[ref,ref],"delta":[Vector2.ZERO,Vector2.ZERO]}
			var state=trail[i]
			state.age+=1
			for j in 2:
				var target=point(guest.arena if j==0 else view,i)
				var pos=state.prev[j]+(target-state.prev[j])*response
				var vel=pos-state.prev[j]
				if state.age>20:
					accel[j]+=vel.distance_squared_to(state.delta[j])
					miss[j]+=pos.distance_squared_to(ref)
					frames+=int(j==0)
				state.prev[j]=pos
				state.delta[j]=vel
		if g==2:
			check(guest.arena.shots.size()==view.shots.size(),"unchanged projectile count")
			for k in view.cars.size():
				check(view.cars[k].stamps==guest.arena.cars[k].stamps and view.cars[k].driver==guest.arena.cars[k].driver,"no extra gate or role swap")
		elif g==1:
			check(guest.arena.actors[0].hp==view.actors[0].hp,"no invented tunneling")
		else:
			check(guest.arena.actors[2].score==view.actors[2].score,"no invented knockouts")
	var mode="loss" if rough else "clean"
	var output=[]
	for metric in [accel,miss]:
		for value in metric:output.append(snappedf(sqrt(value/frames),0.00001))
	print(LABEL[g]," / ",mode," / ",frames," samples / RMS step change ",output[0]," -> ",output[1]," / RMS offset ",output[2]," -> ",output[3])
	check(accel[1]<accel[0]*0.85,"smoother "+LABEL[g]+" "+mode)
	check(miss[1]<miss[0],"closer "+LABEL[g]+" "+mode)

func bounded_projection() -> void:
	for g in 3:
		var m=Match.new()
		m.start(8,true,C.ROUNDS,23912,[],g,true,C.NORMAL,true)
		m._stage("live",m.s.arena.duration)
		for tick in 198:m.tick(C.TICK,[],{})
		var original=var_to_bytes(m.s)
		for local in [[],[0],[1,4]]:
			var projector=Presentation.new()
			var frozen=PackedByteArray()
			var moves={}
			for i in local:moves[i]={"dir":Vector2.UP,"a":true,"b":true}
			for tick in 120:
				projector.advance(m.s,local,moves,tick,-1)
				if tick==20:frozen=var_to_bytes(projector.preview)
			check(frozen==var_to_bytes(projector.preview),"stops on a stale connection")
			check(projector.replayed<=Presentation.LIMIT and projector.display_at<=m.s.arena.t+Presentation.FORWARD,"bounded input replay and projection")
			check(var_to_bytes(m.s)==original,"rendering local and remote seats leaves authority intact")
			projector.advance({},[],{},120,-1)
			check(projector.preview.is_empty() and projector.history.is_empty(),"preview released")
