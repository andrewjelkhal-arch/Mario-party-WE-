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
var single=false
var samples=0

func _initialize() -> void:
	call_deferred("start")

func start() -> void:
	root.size=Vector2i(1600,900)
	var seeds=OS.get_cmdline_user_args()
	if seeds.has("--single"):
		single=true
		seeds.remove_at(seeds.find("--single"))
	if seeds.is_empty():seeds=PackedStringArray(["790123","920140"])
	print("seed,mode,combined,labels,overlaps,obstructions,jumps,far,outside,longest,hidden,hidden_local,local_jumps,local_far,local_placements,faces,local_faces,turns,route_changes,spikes,local_changes,arrows")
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
	var faces=0
	var local_faces=0
	var prev={}
	var turns=0
	var changes=0
	var spikes=0
	var local_changes=0
	var arrows=0
	var hidden=0
	var hidden_local=0
	var local_jumps=0
	var local_far=0
	var focus_total=0
	var outside=0
	var longest=0.0
	var total=0
	var crew_switch=false
	var local=[test_seed%8] if single else [0,1,2,3]
	while s.phase=="live":
		m.tick(C.TICK,[],{})
		if s.phase!="live":break
		var a=s.arena
		stage.refresh(s,a.t,C.TICK)
		var moved={}
		var occupied=[]
		var labels=ui.arrange(s,stage,local,C.TICK)
		var focal=900.0/stage.camera.size if race else 450.0/tan(deg_to_rad(stage.camera.fov)*0.5)
		var heads={}
		for n in labels:
			if race:heads[n.id]=focal*0.455
			else:
				var head=stage.actors[n.id].character.head.global_position
				heads[n.id]=focal*0.45/maxf(1.0,(stage.camera.position-head).dot(stage.camera.basis.z))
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
			if label.focus:focus_total+=1
			if id in last and last[id].distance_to(delta)>24:
				jumps+=1
				if label.focus:local_jumps+=1
			if delta.length()>110 and label.focus:local_far+=1
			var end=label.tip
			if not box.has_point(label.origin) or end.distance_to(ui.frame.marks[id])>heads[id]+4.51:errors+=1
			if not label.line and label.origin.distance_to(end)>3.0:errors+=1
			if label.line:
				var path=label.path
				if path.size()<2 or path.size()>4 or path[0]!=label.origin or path[-1]!=end:
					errors+=1
					continue
				var direction=ui.frame.marks[id].direction_to(path[-2])
				if id in last and id in prev and direction.dot(prev[id])<0.55:
					turns+=1
					if last[id].distance_to(delta)<16:
						changes+=1
						if label.focus:local_changes+=1
				prev[id]=direction
				var crossed_arrow=false
				for k in range(2,path.size()):
					if path[k-2].direction_to(path[k-1]).dot(path[k-1].direction_to(path[k]))< -0.47:spikes+=1
				var hit_head=false
				var cut=false
				for n in labels:
					var mark=ui.frame.marks[n.id]
					if label.focus and n.id!=id:
						if Geometry2D.get_closest_point_to_segment(mark,end,end+direction*9.0).distance_to(mark)<heads[n.id]+9.0:crossed_arrow=true
					for k in range(1,path.size()):
						var p=path[k-1]
						var q=path[k]
						if n.id!=id:
							if crossed(p,q,n.box):cut=true
						if Geometry2D.get_closest_point_to_segment(mark,p,q).distance_to(mark)<heads[n.id]+2.25:
							hit_head=true
				if hit_head:
					faces+=1
					if label.focus:local_faces+=1
				if cut:
					hidden+=1
					if label.focus:hidden_local+=1
				if crossed_arrow:arrows+=1
			if delta.length()>110:far+=1
			longest=maxf(longest,delta.length())
			total+=1
		last=moved
	stage.free()
	errors+=hits+blocked+outside+spikes
	if hidden*125>total or faces*125>total or changes*80>total:errors+=1
	if total<9000 or jumps*30>total or far*60>total or duo!=crew_switch:errors+=1
	samples+=total
	print(test_seed,",",mode,",",int(combined),",",total,",",hits,",",blocked,",",jumps,",",far,",",outside,",",roundi(longest),",",hidden,",",hidden_local,",",local_jumps,",",local_far,",",focus_total,",",faces,",",local_faces,",",turns,",",changes,",",spikes,",",local_changes,",",arrows)

# A leader can be occluded even when the badge rectangles are clear.
static func crossed(start: Vector2,end: Vector2,box: Rect2) -> bool:
	if not box.intersects(Rect2(start,end-start).abs().grow(0.01)):return false
	if box.has_point(start) or box.has_point(end):return true
	var a=box.position
	var b=box.end
	var corners=[a,Vector2(a.x,b.y),b,Vector2(b.x,a.y)]
	for j in 4:
		if Geometry2D.segment_intersects_segment(start,end,corners[j],corners[(j+1)%4])!=null:return true
	return false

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
