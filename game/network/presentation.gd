extends RefCounted
## Only a client's render state. The host acknowledges the latest input it
## applied in the same packet as the position. Replay the unacknowledged
## local moves with the real physics, bounded to 200 ms. Keep all decisions,
## collisions, inventory and win conditions in the authoritative snapshot.
const C=preload("res://core/config.gd")
const Games=preload("res://arenas/contest.gd")
const LIMIT=12
# Fill the ordinary two frames between downlink updates. With jitter allow
# only two extra frames, never run a remote character through a long outage.
const FORWARD=4*C.TICK
var display_at=-1.0
var history=[]
var epoch=-1
var stamp=-1.0
var simulated={}
var preview={}
var controls={}
var active=[]
var replayed=0

func reset() -> void:
	epoch=-1
	display_at=-1.0
	history.clear()
	simulated={}
	preview={}
	controls.clear()
	active.clear()
	replayed=0
	stamp=-1.0

func advance(s: Dictionary,local: Array,moves: Dictionary,tick: int,receipt: int) -> void:
	if s.is_empty() or s.phase!="live":
		if epoch!=-1:
			reset()
		return
	var world=s.arena
	if epoch!=s.epoch:
		reset()
		epoch=s.epoch
		for i in local:
			if i!=s.contest.proxy and world.actors.has(i):
				active.append(i)
	display_at=clampf(display_at+C.TICK,world.t,minf(world.duration,world.t+FORWARD))
	if active.is_empty():
		_preview(s)
		return
	history.append([tick,moves])
	while not history.is_empty() and (history.size()>LIMIT or history.front()[0]<=receipt):
		history.pop_front()
	if stamp!=world.t:
		stamp=world.t
		replayed=0
		simulated=world.duplicate(true)
		# Remote controls are intentionally unavailable. Preserve momentum only.
		for i in simulated.actors:
			var a=simulated.actors[i]
			var dir=Vector2.ZERO
			if world.game==0:
				dir=(a.v/Games.Roof.SPEED).limit_length()
			elif world.game==2:
				var car=simulated.cars[a.side]
				dir=car.f if i==car.driver else car.turret
			controls[i]={"dir":dir,"a":false,"b":false}
		for entry in history:
			_step(entry[1])
	elif replayed<LIMIT:
		_step(moves)
	_preview(s)

func _step(moves: Dictionary) -> void:
	replayed+=1
	for i in active:
		controls[i]=moves.get(i,{"dir":Vector2.ZERO,"a":false,"b":false})
	if not simulated.get("cleared",false):
		Games.MODES[simulated.game].step(simulated,controls,C.TICK)

func _preview(s: Dictionary) -> void:
	var source=s.arena
	preview=s.duplicate()
	var out=source.duplicate()
	preview.arena=out
	var lead=maxf(0.0,display_at-source.t)
	if source.game==2:
		out.cars=source.cars.duplicate()
		if lead>0.0:_project_road(out,lead)
		for car in source.cars:
			var view=car.duplicate()
			out.cars[car.side]=view
			if car.driver not in active:
				view.p=car.p+(car.v*lead).limit_length(1.1)
				if car.gunner not in active:continue
			var pred=simulated.cars[car.side]
			if car.driver in active and car.stun<=0.0 and car.driver==pred.driver:
				view.p=car.p+(pred.p-car.p).limit_length(2.6)
				view.f=pred.f
				view.boost=pred.boost
			if car.gunner in active and pred.gunner==car.gunner:
				view.turret=pred.turret
				view.gcd=pred.gcd
		return
	out.actors=source.actors.duplicate()
	if lead>0.0:
		for i in out.actors:
			if i not in active:_project_actor(out,i,lead)
	for i in active:
		var view=source.actors[i].duplicate()
		var pred=simulated.actors[i]
		out.actors[i]=view
		if source.game==0:
			if view.out>0.0 or view.stun>0.0 or view.rescue>0.0:
				continue
			view.p=(view.p+(pred.p-view.p).limit_length(1.6)).limit_length(source.radius)
			view.face=pred.face
			view.cd=pred.cd
			view.guard=pred.guard
			view.gcd=pred.gcd
			view.charge=pred.charge
		elif source.game==1 and view.stun<=0.0:
			view.x=pred.x
			view.lane=pred.lane
			if view.rock<0:
				view.z=clampf(pred.z,view.z,maxf(view.z,floorf(view.z)+0.99999))
			# Show the downswing, never remove a rock until the host confirms.
			if pred.last_hit>view.last_hit:
				view.last_hit=source.t-(simulated.t-pred.last_hit)
				view.dust_at=pred.dust_at

func _project_actor(out: Dictionary,i: int,lead: float) -> void:
	var f=out.actors[i].duplicate()
	out.actors[i]=f
	if out.game==0:
		if f.rescue>0:
			f.p=f.p.move_toward(Vector2.ZERO,lead*Games.Roof.RETURN_SPEED)
			f.rescue=maxf(0.001,f.rescue-lead)
		elif f.out>0:
			f.p+=f.v*lead
			f.out=maxf(0.001,f.out-lead)
		else:
			f.p=(f.p+(f.v*lead).limit_length(1.0)).limit_length(maxf(out.radius,f.p.length()))
	elif f.stun<=0.0:
		f.x=move_toward(f.x,f.lane,lead*Games.Mine.LANE_SPEED)
		if f.rock<0 and f.z<Games.Mine.depth(out)+1:
			f.z=minf(f.z+lead*Games.Mine.SPEED,floorf(f.z)+0.99999)

func _project_road(out: Dictionary,lead: float) -> void:
	out.shots=out.shots.duplicate(true)
	for shot in out.shots:
		shot.p+=shot.v*minf(lead,shot.life)
	if out.get("twist",false):
		out.props=out.props.duplicate(true)
		var display=out.duplicate()
		display.t+=lead
		Games.Ride.traffic(display)
