extends SceneTree
## Follow finished bot matches through the actual replay lenses. Avoid
## banner areas both when playing and when the movie controls are hidden.
const G=preload("res://core/match.gd")
const C=G.C
const Reel=preload("res://replay/highlights.gd")
const Roof=preload("res://view/roof.gd")
const Track=preload("res://view/track.gd")
const ShotLabels=preload("res://ui/shot_labels.gd")
var tested=0
var frames=0
var missing={}
var mistakes={}
var prior={}
var changes=0
var focus=0
var no_face=0
var visible=0
var missing_visible=0
var overlaps=0
var heads=0
var obscured=0
var links=0
var links_at=0
var crosses=0
var too_far=0
var max_offset=0.0
var clips=0
var crew=0

func _initialize():
	call_deferred("run")

func problem(what: String):
	mistakes[what]=mistakes.get(what,0)+1

func run():
	root.size=Vector2i(1600,900)
	var seeds=OS.get_cmdline_user_args()
	if seeds.is_empty():seeds=PackedStringArray(["186536"])
	for seed_value in seeds:
		for game in [0,2]:
			for setup in 3:
				for layout in 4:
					study(game,setup,layout,int(seed_value)+17*layout+91*setup)
	print("lenses ",clips," frames ",frames," labels ",tested," crews ",crew," jumps ",changes," long ",too_far," max ",max_offset)
	print("missing primary ",no_face," / ",focus,"  ",missing," active ",missing_visible,"/",visible)
	print("close camera • heads ",heads," crowd ",overlaps," • lines ",links," crosses ",obscured," • lines at action ",links_at," crosses ",crosses)
	if obscured>0:problem("line over a face")
	if links_at<400 or overlaps*8>heads:problem("close camera")
	if crew<200 or tested<1000 or clips<60:problem("coverage")
	if not mistakes.is_empty():printerr("FAIL orbit ",mistakes)
	else:print("PASS orbit")
	quit(int(not mistakes.is_empty()))

func study(game: int,setup: int,layout: int,roll: int) -> void:
	var m=G.new()
	var duel=setup==2
	m.start(8,setup==1,12,roll,[],-1 if duel else game,layout%2==1,C.NORMAL,layout>=2)
	var s=m.s
	if duel:
		s.turn=7
		m._contract(4,1,56,false)
		s.contract.game=game
		s.contract.course=layout
		m._duel((roll&1)==0)
		m._brief()
	m._stage("live",s.arena.duration)
	var take=Reel.new()
	while s.phase=="live":
		take.record(s,1,[7,4])
		m.tick(C.TICK,[],{})
	take.record(s,1,[7,4])
	if take.collection.is_empty():problem("empty");return
	var ui=ShotLabels.new()
	for mode in 3:
		var stage=Track.new() if game==2 else Roof.new()
		root.add_child(stage)
		take.play(0)
		if game==0:stage.replay=true
		stage.reduced=mode==2
		take.wide=mode==1
		take.tempo=(layout+mode)%3
		stage.build(take.state,false)
		clips+=1
		var saved=mode==0
		prior={}
		for f in 475:
			var dt=1.0/30.0
			var speed=take.speed()
			if take.advance(dt):break
			var a=take.state.arena
			stage.refresh(take.state,a.t,dt*speed)
			take.direct(stage,dt)
			measure(take,stage,ui,saved,mode)
		stage.free()

func measure(take,stage,ui: ShotLabels,saved: bool,mode: int):
	var moment=take.clip.moment
	var arena=take.state.arena
	var car=arena.game==2
	var occupied=[]
	var found=false
	var diff={}
	var list=ui.show(take,stage,saved)
	frames+=1
	for label in list:
		if mode==0 and not car:compare(stage,ui,label,absf(take.playhead-moment.moment_at)<0.225)
		tested+=1
		if moment.i in label.seats:found=true
		if label.seats.size()==2:
			crew+=1
			if not car or arena.cars[label.id].crew!=label.seats:problem("seats")
		var box=label.box
		if not ui.limits.encloses(box) or box.intersects(ui.TITLE):problem("panel")
		for other in ui.frame.bounds.values():
			if other.intersects(box):problem("covered")
		for rect in occupied:
			if rect.intersects(box):problem("overlap")
		occupied.append(box)
		var delta=box.get_center()-label.anchor
		if label.id in prior and prior[label.id].distance_to(delta)>48:changes+=1
		if delta.length()>220:too_far+=1
		max_offset=maxf(delta.length(),max_offset)
		diff[label.id]=delta
	prior=diff
	if absf(take.playhead-moment.moment_at)<0.12:
		focus+=1
		var awake=car or arena.actors[moment.i].out<=0.0
		if awake:visible+=1
		if arena.t+0.00001>=moment.moment_at:
			if awake and not found:problem("primary out of frame")
		if not found:
			if awake:missing_visible+=1
			no_face+=1
			if awake and missing_visible<8:
				var part=arena.actors[moment.i]
				print("No #",moment.i," / ",mode," ",moment.what," Δ ",take.playhead-moment.moment_at," pos ",part.p," t ",arena.t," out ",part.get("out",0)," mark ",ui.frame.marks.get(part.side if car else moment.i,"off")," aim ",take.cam_target)
			var key=str(arena.game)+"."+str(mode)+"."+moment.what
			missing[key]=missing.get(key,0)+1

func compare(stage,ui,label,near: bool):
	var head=ui.frame.marks[label.id]
	var crossed=false
	var close=false
	for id in ui.frame.marks:
		if id==label.id:continue
		var other=ui.frame.marks[id]
		var where=stage.actors[id].character.head.global_position
		var lens=450.0/tan(deg_to_rad(stage.camera.fov)*0.5)
		var ppm=lens/maxf(1.0,(stage.camera.position-where).dot(stage.camera.basis.z))
		if other.distance_to(head)<0.93*ppm:close=true
		if label.dot and label.point.distance_to(other)<0.421*ppm+6.0:crossed=true
		for path in label.parts:
			var p=Geometry2D.get_closest_point_to_segment(other,path[0],path[1])
			if p.distance_to(other)<0.421*ppm+3.0:crossed=true
	links+=1
	if crossed:obscured+=1
	if near:
		links_at+=1
		if crossed:crosses+=1
		heads+=1
		if close:overlaps+=1
