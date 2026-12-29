extends RefCounted
## Keep the most interesting exchange in each sport and up to five player
## bookmarks. Only authoritative, public arena frames go into the reel.
const C=preload("res://core/config.gd")
const Wire=preload("res://network/wire.gd")
const MARKS=5
const LENGTH=5.9
const RATE=30.0
const CAR_OFFSET=Vector3(1.9,15.1,15.85)
const MAX_GAP=0.25
const Director=preload("res://replay/director.gd")
var director=Director.new()
var serial=0
var tutorial=false
var collection=[]
var automatic={}
var personal=[]
var current={}
var live_id=-1
var marked=[]
var frames=[]
var last_frame=-1.0
var game_id=-1
var selected=-1
var state={}
var clip={}
var playhead=0.0
var hold=0.0
var paused=false
var row=0
const Angle=preload("res://replay/angle.gd")
var orbit=Vector2(0,Angle.NORMAL)
var cam_target=Vector3.ZERO
var cam_ready=false
var wide=false
var tempo=0
var dragging=false
const TIMELINE=Rect2(44,767,1511,42)
const SPEED_LABELS=["Auto slow-mo","Real time","Half speed"]

func reset() -> void:
	stop()
	collection=[]
	automatic={}
	personal=[]
	serial=0
	tutorial=false
	_clear()
	game_id=-1

func _clear() -> void:
	current={}
	frames=[]
	marked=[]
	director=Director.new()
	live_id=-1
	last_frame=-1.0

func _start(s: Dictionary) -> void:
	_clear()
	live_id=s.epoch
	tutorial=s.get("lesson",false)
	# No address, room key, control history, IDs, chat or player files.
	current={"contest":s.contest.duplicate(true),"arena":s.arena.duplicate(true),
		"seats":s.seats.map(func(seat):return {"name":seat.name,"face":seat.face}),
		"practice":s.practice,"round":s.round,"phase":"live","duo":s.duo}

func record(s: Dictionary,match_number: int,local: Array) -> void:
	if game_id!=match_number:
		reset()
		game_id=match_number
	if not current.is_empty() and (s.phase not in ["live","result"] or
			s.epoch!=live_id+int(s.phase=="result") or current.contest.seed!=s.contest.seed):
		interrupt()
	if s.phase=="live":
		if current.is_empty():_start(s)
		_sample(s.arena,local)
	elif not current.is_empty() and s.phase=="result":
		_sample(s.arena,local,true)
		if frames.size()>1:_select(s)
		_clear()

# A host can close the room, or a guest can miss the entire result screen.
# Keep only deliberate bookmarks. There is no reliable winner in that case.
func interrupt() -> void:
	if not current.is_empty() and not marked.is_empty():
		current["summary"]={"unfinished":true,"name":"","winner":-1,"rig":current.contest.rig,
			"tie":false,"outcome":"Recording ended before the result"}
		_collect()
	_clear()

func _sample(a: Dictionary,local: Array,force: bool=false) -> void:
	if last_frame>=0 and (a.t<=last_frame or (not force and a.t-last_frame<1.0/RATE-0.0001)):
		return
	if last_frame>=0 and a.t-last_frame>MAX_GAP:
		director.resume(a.t)
	var snap=Wire.pack(a)
	snap[1]=a.event.duplicate()
	frames.append(snap)
	last_frame=a.t
	director.sample(a,local)

func mark(seat: int=-1) -> bool:
	if live_id<0 or frames.is_empty():return false
	var arena=current.arena.duplicate(true)
	if not Wire.unpack(arena,frames.back()):return false
	var focus=director.bookmark(arena,seat)
	for prior in marked:
		if prior.i==focus.i and absf(focus.moment_at-prior.moment_at)<1.0:return false
	serial+=1
	focus.score=100.0+serial
	marked.append(focus)
	if marked.size()>MARKS:marked.pop_front()
	return true

func _select(s: Dictionary) -> void:
	var winner=s.finalists[0]
	var a=s.arena
	var con=s.contest
	var stake=0
	var outcome=""
	if s.settlement.deals.size()>1:
		var paid=0
		var avoided=0
		for deal in s.settlement.deals:
			paid+=deal.amount
			avoided+=deal.saved
			stake+=deal.amount+deal.saved+deal.bounty
		outcome="%d rent challenges   •   %d paid   •   %d avoided"%[s.settlement.deals.size(),paid,avoided]
	elif not s.settlement.deals.is_empty():
		var d=s.settlement.deals[0]
		stake=d.amount+d.saved+d.bounty
		if d.saved>0:
			outcome=s.seats[d.guest].name+" dodged "+str(d.saved)+" rent"
			if d.bounty>0:
				outcome+="  +"+str(d.bounty)+" bounty"
		else:
			outcome=s.seats[d.owner].name+" collected "+str(d.amount)+" rent"
	elif s.practice<0 and not s.settlement.pool.is_empty():
		var total=s.settlement.pool.get("total",0)
		if total>0:
			outcome=str(total)+" chips in the pool"
	var name=s.seats[winner].name
	if s.finalists.size()>1:
		name+=" & "+s.seats[s.finalists[1]].name
	elif winner==con.proxy:
		name+="'s temp"
	if s.settlement.tie:
		name="Dead heat"
		if not con.finale:
			outcome="Normal rent due. Stakes returned."
		elif s.practice<0:
			var shared="Shared first prize. Stakes returned."
			outcome=shared if outcome.is_empty() or s.settlement.deals.is_empty() else shared+"    /    "+outcome
	current["summary"]={"name":name,"winner":winner,"outcome":outcome,"rig":con.rig,
		"tie":s.settlement.tie,"time":a.t,"margin":preload("res://ui/verdict.gd").reason(s)}
	var bonus=(6 if not con.finale else 0)+minf(12,stake/28.0)
	if con.rig>=0 and con.rig!=winner:
		bonus+=13
	var choice=director.choose(s)
	var saved=_trim(choice,bonus,false)
	if not saved.is_empty() and (not automatic.has(a.game) or saved.score>automatic[a.game].score):
		automatic[a.game]=saved
	_collect()

func _collect() -> void:
	# Newest first, independent of the stakes or final score. Keep the
	# automatic copy available if a near-identical bookmark later retires.
	for focus in marked:
		var kept=_trim(focus,0.0,true)
		if kept.is_empty():continue
		personal.push_front(kept)
		if personal.size()>MARKS:personal.pop_back()
	collection=personal.duplicate()
	var ranked=automatic.values()
	ranked.sort_custom(func(x,y):return x.score>y.score)
	for item in ranked:
		var covered=false
		for manual in personal:
			if not is_same(item.info,manual.info):continue
			if manual.moment.i==item.moment.i and absf(manual.moment.moment_at-item.moment.moment_at)<1.25:
				covered=true
				break
		if not covered:collection.append(item)

# Cuts never bridge a silent stretch of network time. Prefer the run that
# actually witnessed the event. A substitute angle may show real play from
# another run, but must not claim an unseen last-second hit or photo finish.
func _window(at: float,manual: bool) -> Vector2i:
	var start=0
	var best=Vector2i(-1,-1)
	var span=0.0
	for k in range(1,frames.size()+1):
		if k<frames.size() and frames[k][0][0]-frames[k-1][0][0]<=MAX_GAP:continue
		var first=frames[start][0][0]
		var last=frames[k-1][0][0]
		var usable=last-first
		if usable>=(0.25 if manual else 1.05) and k-start>=(4 if manual else 12):
			if first-0.0001<=at and at<=last+0.0001:return Vector2i(start,k-1)
			if not manual and usable>=span:
				best=Vector2i(start,k-1)
				span=minf(usable,LENGTH)
		start=k
	return best

func _trim(choice: Dictionary,bonus: float,manual: bool) -> Dictionary:
	var window=_window(choice.moment_at,manual)
	if window.x<0:return {}
	var first=window.x
	var final=window.y
	var early=frames[first][0][0]
	var late=frames[final][0][0]
	if choice.moment_at<early-0.0001 or choice.moment_at>late+0.0001:
		choice=Director.shot(late-0.28,"play",choice.i,choice.j,0.0)
		bonus=0.0
	var end=minf(late,maxf(early+LENGTH,choice.moment_at+(1.42 if manual else 2.17)))
	var begin=maxf(early,end-LENGTH)
	while first+1<final and frames[first+1][0][0]<=begin:
		first+=1
	while final>first+1 and frames[final-1][0][0]>=end:
		final-=1
	var data=frames.slice(first,final+1)
	# Hot states can arrive more slowly than the simulation. The marker
	# belongs to the frame showing the action, never the preceding one.
	choice=choice.duplicate()
	for sample in data:
		if sample[0][0]>=choice.moment_at-0.0001:
			choice.moment_at=sample[0][0]
			break
	return {"game":current.arena.game,"manual":manual,"score":choice.score+bonus,
		"moment":choice,"info":current,"data":data,"start":float(data[0][0][0]),"end":float(data[-1][0][0])}

func stop() -> void:
	dragging=false
	state={}
	clip={}
	selected=-1
	paused=false

func play(index: int) -> bool:
	if collection.is_empty():
		return false
	dragging=false
	selected=posmod(index,collection.size())
	clip=collection[selected]
	if clip.game==0:orbit=Angle.choose(clip)
	state=clip.info.duplicate(true)
	playhead=clip.start
	row=0
	hold=0.0
	cam_ready=false
	paused=false
	return Wire.unpack(state.arena,clip.data[0])

func speed() -> float:
	if tempo==2:return 0.5
	if tempo==1:return 1.0
	return 0.5 if absf(playhead-clip.moment.moment_at)<0.62 else 1.0

func seek(at: float) -> bool:
	if selected<0 or not is_finite(at):return false
	var dest=clampf(at,clip.start,clip.end)
	var target=0
	while target+1<clip.data.size() and clip.data[target+1][0][0]<=dest:
		target+=1
	if not Wire.unpack(state.arena,clip.data[target]):return false
	row=target
	playhead=dest
	hold=1.3 if dest>=clip.end else 0.0
	cam_ready=false
	paused=true
	return true

func time_at(x: float) -> float:
	return lerpf(clip.start,clip.end,clampf((x-TIMELINE.position.x)/TIMELINE.size.x,0,1))

func advance(dt: float) -> bool:
	if selected<0 or paused:
		return false
	if playhead>=clip.end:
		hold+=dt
		return hold>1.29
	playhead=minf(clip.end,playhead+speed()*dt)
	var next=row
	while next+1<clip.data.size() and clip.data[next+1][0][0]<=playhead:
		next+=1
	if next!=row:
		row=next
		if not Wire.unpack(state.arena,clip.data[row]):
			return true
	return false

func lens_seats() -> Array:
	var i=clip.moment.i
	var j=clip.moment.j
	if j==-1:
		for other in state.contest.roster:
			if state.arena.actors[other].side!=state.arena.actors[i].side:
				j=other
				break
	# In a proxy duel, both competitors still need a camera.
	return [i,j] if j>=0 and j!=i else [i]

func direct(stage,dt: float) -> void:
	if selected<0 or clip.game==1:
		return
	var a=state.arena
	var focus=clip.moment.i
	var actor=a.actors[focus]
	var pos=actor.p
	if clip.game==0 and clip.moment.j>=0:
		var other=a.actors[clip.moment.j].p
		if actor.out>0.0:
			pos=pos.limit_length(a.radius)
		pos=pos.lerp(other,0.45)
	if clip.game==2:
		var car=a.cars[actor.side]
		pos=car.p+car.v*0.135
	var target=Vector3(pos.x,Angle.LOOK,pos.y)
	cam_target=cam_target.lerp(target,1.0-exp(-dt*9.0)) if cam_ready else target
	cam_ready=true
	if wide or stage.reduced:
		if clip.game==2:
			stage.camera.size=22.86
		stage.camera.look_at(Vector3(0,0,0.43) if clip.game==2 else Vector3.ZERO)
		return
	var angle=clampf((playhead-clip.start)/(clip.end-clip.start),0,1)
	if clip.game==0:
		var yaw=orbit.x+Angle.ARC*(playhead-clip.moment.moment_at)/(clip.end-clip.start)
		var flat=Angle.D*cos(orbit.y)
		var offset=Vector3(sin(yaw)*flat,Angle.D*sin(orbit.y),cos(yaw)*flat)
		stage.camera.look_at_from_position(cam_target+offset,cam_target)
		stage.camera.fov=35.0+2.0*sin(angle*PI)
	else:
		stage.camera.size=12.43
		stage.camera.look_at_from_position(cam_target+CAR_OFFSET,cam_target)
