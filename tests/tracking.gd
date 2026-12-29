extends SceneTree
## Real camera projections, full 60 Hz rounds and four local seats. A jump
## is a >24 px change of offset from the tag's own anchor between frames.
const Placards=preload("res://ui/placards.gd")
const Match=preload("res://core/match.gd")
const Roof=preload("res://view/roof.gd")
const Road=preload("res://view/track.gd")
const C=Match.C
var ui=Placards.new()
var errors=0
var samples=0

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	root.size=Vector2i(1600,900)
	var seeds=OS.get_cmdline_user_args()
	if seeds.is_empty():seeds=PackedStringArray(["790123","920140"])
	print("seed,mode,combined,labels,overlaps,obstructions,jumps,far,outside,longest")
	for value in seeds:
		for mode in [0,2,3]:
			for special in [false,true]:probe(mode,special,int(value))
	if errors:printerr("Tracking failures ",errors)
	else:print("PASS tracking / ",samples," placements")
	quit(int(errors>0))

func probe(mode: int,combined: bool,test_seed: int) -> void:
	var m=Match.new()
	var duo=mode==3
	var race=mode!=0
	m.start(8,duo,C.ROUNDS,test_seed,[],mini(mode,2),combined,C.NORMAL,combined)
	var s=m.s
	m._stage("live",s.arena.duration)
	var stage=Road.new() if race else Roof.new()
	root.add_child(stage)
	stage.build(s,false)
	stage.refresh(s,0.0,0.0)
	var last={}
	var hits=0
	var blocked=0
	var jumps=0
	var far=0
	var outside=0
	var longest=0.0
	var total=0
	var crew_switch=false
	var local=[0,1,2,3]
	while s.phase=="live":
		m.tick(C.TICK,[],{})
		if s.phase!="live":break
		var a=s.arena
		stage.refresh(s,a.t,C.TICK)
		var moved={}
		var occupied=[]
		var labels=ui.arrange(s,stage,local,C.TICK)
		if race and labels.size()!=a.cars.size():errors+=1
		if not race and labels.size()!=a.actors.values().filter(func(p):return p.out<=0.0).size():errors+=1
		for label in labels:
			var id=label.id
			if duo:
				var car=a.cars[id]
				if label.seat!=car.crew[int(a.swap)] or label.partner!=car.crew[1-int(a.swap)]:errors+=1
				if a.swap:crew_switch=true
			if label.focus!=(label.seat in local or label.partner in local):errors+=1
			if roundi(a.t/C.TICK)%23==0:
				verify_corners(stage,race,id,ui.frame.bounds[id])
			var box=label.box
			for old in occupied:
				if box.intersects(old):hits+=1
			for neighbor in labels:
				var body=ui.frame.bounds[neighbor.id]
				if box.intersects(body):blocked+=1
			if not Placards.LIMITS.encloses(box):outside+=1
			if duo and absf(a.duration/2-a.t)<3.1 and box.intersects(Placards.HANDOFF.grow(5)):blocked+=1
			if a.t<0.57 and box.intersects(Rect2(701,301,198,211)):blocked+=1
			occupied.append(box)
			var delta=box.get_center()-label.point
			moved[id]=delta
			if id in last and last[id].distance_to(delta)>24:jumps+=1
			if delta.length()>110:far+=1
			longest=maxf(longest,delta.length())
			total+=1
		last=moved
	stage.free()
	errors+=hits+blocked+outside
	if total<9000 or jumps*30>total or far*60>total or duo!=crew_switch:errors+=1
	samples+=total
	print(test_seed,",",mode,",",int(combined),",",total,",",hits,",",blocked,",",jumps,",",far,",",outside,",",roundi(longest))

# Validate the orthographic shortcut against the engine's projection and
# catch a changed scene hierarchy before it silently moves the anchors.
func verify_corners(stage,race: bool,id: int,box: Rect2):
	var parts=[]
	if race:
		var model=stage.cars[id]
		parts=[model.hull.get_child(0),model.gun.get_child(0),model.barrel.get_child(0)]
	else:
		var figure=stage.actors[id].character
		parts=[figure.head.get_child(0).get_child(0),figure.body.get_child(0).get_child(0)]
	for mesh in parts:
		var bounds=mesh.get_aabb()
		var pose=mesh.global_transform
		for k in 8:
			var p=stage.camera.unproject_position(pose*bounds.get_endpoint(k))
			if not box.has_point(p):
				if errors<4:printerr("Corner outside ",box," / ",p)
				errors+=1
