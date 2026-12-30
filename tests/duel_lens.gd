extends SceneTree
## Probe the live camera using the same models and label solver as gameplay.
## Cover all courses, a party of two and rigged duels, close marks, opposite
## edges and forced recoveries that may not occur in an ordinary bot round.
const Match=preload("res://core/match.gd")
const Stage=preload("res://view/roof.gd")
const Placards=preload("res://ui/placards.gd")
const Roof=Stage.Arena
const C=Stage.C
const SCREEN=Rect2(312,92,895,678)
var tags=Placards.new()
var bad={}
var stage
var s={}
var game=Match.new()
var bodies=0
var edges=0
var rescues=0
var sweeps=0
var circles=0
var distances=[]
var early=[]
var ratio=[]
var total_pan=0.0
var total_zoom=0.0
var worst_pan=0.0
var worst_step=0.0
var worst_speed=0.0
var spike=""
var seen=0
var old
var reference=preload("res://view/framing.gd").new()

func _initialize():
	call_deferred("start")

func check(ok: bool,why: String,context=null):
	if ok:return
	if bad.get(why,0)<2:printerr(why," ",context," t ",s.arena.t)
	bad[why]=bad.get(why,0)+1

func prepare(salt: int,mode: int,rig: bool):
	var twist=bool(mode&1)
	var special=mode>=2
	game.start(2,false,C.ROUNDS,salt,[],0,twist,C.NORMAL,special)
	s=game.s
	if rig:
		s.contest.finale=false
		s.contest.rig=0
		s.arena=game.Arena.make(s.contest)
	game._stage("live",s.arena.duration)
	if stage:stage.free()
	stage=Stage.new()
	root.add_child(stage)
	stage.build(s,false)
	stage.refresh(s,0,0)

func measure(dt: float,natural: bool,track: bool=false):
	var a=s.arena
	var last=stage.lens.slope
	var start_focus=stage.lens.focus
	stage.refresh(s,a.t,dt)
	if natural or track:
		var pan=stage.lens.focus.distance_to(start_focus)
		var zoom=absf(log(stage.lens.slope/last))
		if zoom/dt>worst_speed:
			worst_speed=zoom/dt
			spike=str([a.seed,a.t,dt,last,stage.lens.slope,a.actors[0].p,a.actors[1].p,a.event.get("type","")])
		worst_step=maxf(worst_step,zoom)
		worst_pan=maxf(worst_pan,pan/dt)
		total_zoom+=zoom
		total_pan+=pan
	var labels=tags.arrange(s,stage,[0],dt)
	var frame=tags.frame
	if labels.size()==2:check(not labels[0].box.intersects(labels[1].box),"collision")
	if natural and a.t<9:
		old.fov=lerpf(21,39.59,(a.radius/Roof.RADIUS)**2)
		reference.begin(old)
	for i in a.actors:
		var f=a.actors[i]
		if f.out>0:continue
		if f.rescue>0:rescues+=1
		bodies+=1
		var label=labels.filter(func(l):return l.id==i)
		check(label.size()==1,"missing",f.p)
		if not frame.bounds.has(i) or label.is_empty():continue
		var body=frame.bounds[i]
		var pos=frame.project(Vector3(f.p.x,0.066,f.p.y))
		check(SCREEN.encloses(body),"body",[body, a.radius, f.p, f.rescue, stage.lens.focus, stage.lens.slope])
		check(SCREEN.has_point(pos),"feet",pos)
		for card in labels:check(not card.box.intersects(body),"tag on fighter",card.box)
		check(Placards.LIMITS.encloses(label.front().box),"tag outside")
		distances.append(label.front().box.get_center().distance_to(label.front().point))
		if f.rescue>0:continue
		if natural and a.t<9:
			reference.fighter(i,stage.actors[i])
			ratio.append(body.size.y/reference.bounds[i].size.y)
			early.append(body.size.y)
		if f.p.length()>=a.radius-1.1:
			var rim=f.p.normalized()*a.radius
			var endpoint=frame.project(Vector3(rim.x,0.02,rim.y))
			check(SCREEN.has_point(endpoint),"edge",endpoint)
			edges+=1
	if a.special:
		var zone=Roof.zone(a)
		for k in 8:
			var p=zone+Vector2.RIGHT.rotated(k*TAU/8)*Roof.ZONE_RADIUS
			var q=frame.project(Vector3(p.x,0.065,p.y))
			check(SCREEN.has_point(q),"circle",q)
		circles+=1
	if a.twist:
		var safe=Roof.swing(a)
		if safe.moving and safe.p.length()<=a.radius:
			var q=frame.project(Vector3(safe.p.x,1.15+safe.height,safe.p.y))
			check(SCREEN.has_point(q),"crane",q)
			sweeps+=1
	seen+=1

func play(salt: int,mode: int,stride: int,rig: bool):
	prepare(salt,mode,rig)
	var a=s.arena
	while a.t<a.duration-C.TICK:
		for k in stride:Roof.step(a,{},C.TICK)
		measure(C.TICK*stride,true)

func sweep():
	prepare(772,3,true)
	var a=s.arena
	for r in [Roof.RADIUS,Roof.FINAL_RADIUS]:
		a.radius=r
		for k in 64:
			var p=Vector2.RIGHT.rotated(k*TAU/64)
			for offset in [PI,PI/4,0.0]:
				var f=a.actors[0]
				f.chute=true
				var other=a.actors[1]
				a.t=12.0*k/64
				f.p=p*(r+0.061)
				f.rescue=0
				other.p=p.rotated(offset)*(r-1.25)
				stage.rewind(a)
				measure(0,false)
				for tick in range(0,68,4):
					f.p=p*maxf(0,r-Roof.RETURN_SPEED*tick*C.TICK)
					f.rescue=Roof.RETURN_TIME-tick*C.TICK
					a.t+=4*C.TICK
					measure(4*C.TICK,false)
	stage.reduced=true
	stage.refresh(s,5,C.TICK)
	var transform=stage.camera.transform
	check(transform.origin.is_equal_approx(stage.CAM) and is_equal_approx(stage.camera.fov,39.59),"reduced")
	stage.reduced=false
	stage.refresh(s,5,C.TICK)
	check(stage.lens.slope>0,"restore")
	stage.replay=true
	stage.refresh(s,5,C.TICK)
	check(stage.camera.transform.is_equal_approx(transform) and stage.lens.slope==0,"replay")

func throws():
	prepare(101,0,true)
	var a=s.arena
	# Simulate a pair holding position until a full-strength counter
	# knocks one of them out. Include returns at maximum camera travel.
	for r in [Roof.RADIUS,6.7,Roof.FINAL_RADIUS]:
		for k in 48:
			var dir=Vector2.RIGHT.rotated(k*TAU/48)
			for offset in [-0.46,-0.16,0.16,0.46,0.78,0.91]:
				a.radius=r
				a.t=20
				var f=a.actors[0]
				var other=a.actors[1]
				f.p=dir*offset*r
				f.face=-dir
				f.v=Vector2.ZERO
				f.chute=true
				f.rescue=0
				other.p=(f.p-dir*2.04).limit_length(r)
				stage.rewind(a)
				measure(0,false)
				f.v=dir*24.2
				for frame in 90:
					var dt=C.TICK
					if f.rescue>0:
						f.rescue=maxf(0.0,f.rescue-dt)
						f.p=f.p.move_toward(Vector2.ZERO,Roof.RETURN_SPEED*dt)
					else:
						f.p+=f.v*dt
						f.v*=exp(-3.2*dt)
						if f.chute and f.p.length()>r+0.08:
							f.chute=false
							f.rescue=Roof.RETURN_TIME
							f.v=Vector2.ZERO
					a.t+=dt
					if frame%3==2:measure(3*dt,false,true)

func start():
	root.size=Vector2i(1600,900)
	old=Stage.Light.camera(root,Stage.CAM,Vector3(0,-0.32,0))
	var seeds=OS.get_cmdline_user_args()
	if seeds.is_empty():seeds=PackedStringArray(["352610","80941"])
	for salt in seeds:
		for mode in 4:
			for stride in [1,3]:
				play(int(salt),mode,stride,stride==1)
	var natural=seen
	throws()
	sweep()
	stage.free()
	old.free()
	early.sort()
	ratio.sort()
	distances.sort()
	print("Frames ",natural," + ",seen-natural," bodies ",bodies,", rescues ",rescues,", near edges ",edges,", safe ",sweeps,", ring ",circles)
	print("Pan max ",worst_pan," m/s, total ",total_pan,". Largest log zoom step ",worst_step," max/s ",worst_speed," total ",total_zoom," at ",spike)
	print("Median h ",early[early.size()/2]," ratio ",ratio[ratio.size()/2]," label p99 ",distances[int(distances.size()*0.99)])
	check(bodies>17000 and edges>1400 and rescues>3000 and sweeps>400 and circles>5000,"sample counts")
	check(worst_speed<=0.901 and worst_pan<3.81,"camera speed")
	check(ratio[ratio.size()/2]>1.15,"early framing")
	check(distances[int(distances.size()*0.99)]<130,"loose tags")
	if bad.is_empty():print("PASS duel lens / ",bodies," fighter projections")
	else:printerr("Errors ",bad)
	quit(int(not bad.is_empty()))
