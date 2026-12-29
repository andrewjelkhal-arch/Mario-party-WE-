extends SceneTree
## Freeze different final strides, including the late quake. Project actual
## cut vertices through the split-screen cameras, without rendering a frame.
const Cave=preload("res://view/cave.gd")
const Match=preload("res://core/match.gd")
const Mine=preload("res://arenas/mine.gd")
const Pace=preload("res://ui/mine_pace.gd")
const Stone=preload("res://view/treasure.gd")
const C=Match.C
var errors={}
var vertices=PackedVector3Array()
var checks=0
var samples=0

func _initialize():
	call_deferred("run")

func run():
	root.size=Vector2i(1600,900)
	for seats in range(1,5):probe(seats)
	if samples!=4200 or checks<samples*32:errors.sample=samples
	if errors.is_empty():
		print("PASS treasure / ",samples," views / ",checks," vertices")
		quit(0)
	else:
		printerr("FAIL treasure ",errors)
		quit(1)

func probe(count: int):
	var m=Match.new()
	m.start(8,false,C.ROUNDS,81471,[],1)
	var s=m.s
	m._stage("live",s.arena.duration)
	var a=s.arena
	var stage=Cave.new()
	stage.low=count==1 or count==4
	root.add_child(stage)
	stage.local=range(count)
	stage.build(s,false)
	vertices.clear()
	for vertex in Stone.stone.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if not vertices.has(vertex):vertices.append(vertex)
	for reduced in [false,true]:
		stage.reduced=reduced
		for lane in 3:
			for tick in range(0,70):
				for i in count:
					var miner=a.actors[i]
					miner.z=Mine.ROWS+0.31+tick*0.01
					miner.rock=-1
					miner.score=Mine.ROWS
					miner.lane=lane
					miner.x=float(lane)
					stage.feeds[i].damp_z=-1.0
				stage.refresh(s,lane*2.09+tick*0.313,0.0)
				for i in count:check(stage.feeds[i],stage.areas[i],str(count)+"."+str(i))
	stage.free()

func issue(kind: String,key: String,point: Vector2):
	if not errors.has(kind):print(kind," ",key," ",point)
	errors[kind]=errors.get(kind,0)+1

func check(feed,box: Rect2,key: String):
	var score=Pace.plate(box,true).grow(2)
	var alert=Pace.alert(box).grow(2)
	var header=box.position.y+84 if box.position.y==0 else box.position.y+3
	var floor_y=box.end.y-71
	var stone=feed.token.jewel
	if not stone.is_visible_in_tree():
		issue("invisible",key,box.position)
		return
	var dim=feed.camera.get_viewport().get_visible_rect().size
	samples+=1
	for vertex in vertices:
		var p=box.position+feed.camera.unproject_position(stone.global_transform*vertex)*box.size/dim
		checks+=1
		if not box.has_point(p):issue("clipped",key,p)
		if score.has_point(p):issue("rank",key,p)
		if alert.has_point(p):issue("alert",key,p)
		if p.y<header:issue("top",key,p)
		if p.y>floor_y:issue("keys",key,p)
