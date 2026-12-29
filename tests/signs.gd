extends SceneTree
## Project plate corners through the actual tunnel cameras and check the
## four layouts at alternate frame rates, including the narrow couch lenses.
const Cave=preload("res://view/cave.gd")
const Match=preload("res://core/match.gd")
const Mine=preload("res://arenas/mine.gd")
const Pace=preload("res://ui/mine_pace.gd")
const C=Match.C
var total=0
var errors={}
var danger=0
var tests=0
var bands={}

func _initialize():
	call_deferred("run")

func run():
	root.size=Vector2i(1600,900)
	for cycle in 4:
		for seats in range(1,5):
			test(cycle,seats)
	if danger<20 or total<10000:problem("missing sample")
	print("Plate clearance ",bands)
	print("signs ",total," signs / ",danger," hazard passages / ",tests," cameras / ",errors)
	if not errors.is_empty():quit(1)
	else:
		print("PASS signs")
		quit()

func problem(key: String,area=Rect2(),p=Rect2()):
	if not errors.has(key):print("check ",key," ",area," ",p)
	errors[key]=errors.get(key,0)+1

func test(cycle: int,seats: int):
	var m=Match.new()
	m.start(8,false,C.ROUNDS,390519+cycle*227,[],1,bool(cycle&1),C.NORMAL,bool(cycle&2))
	var s=m.s
	m._stage("live",s.arena.duration)
	var stage=Cave.new()
	root.add_child(stage)
	stage.local=range(seats)
	stage.low=seats==2
	stage.reduced=seats==3
	stage.build(s,false)
	var stride=[2,3,1,4][cycle]
	while s.phase=="live":
		var a=s.arena
		stage.refresh(s,a.t,C.TICK*stride)
		for i in stage.feeds:check(stage.feeds[i],stage.areas[i],a,a.actors[i],seats)
		for k in stride:
			if s.phase!="live":break
			m.tick(C.TICK,[],{})
	stage.free()

func project(feed,box: Rect2,center: Vector3,w: float,h: float) -> Rect2:
	var span=feed.camera.get_viewport().get_visible_rect().size
	var plate=Rect2()
	for x in [-w,w]:
		for y in [-h,h]:
			var at=box.position+feed.camera.unproject_position(center+Vector3(x,y,0))*box.size/span
			if x==-w and y==-h:plate=Rect2(at,Vector2.ZERO)
			else:plate=plate.expand(at)
	return plate

func check(feed,box: Rect2,a: Dictionary,miner: Dictionary,seats: int):
	tests+=1
	var arrow=Pace.cursor(box,feed.target,false)
	var tip=Rect2(arrow-Vector2(17,13),Vector2(34,25))
	var top=box.position.y+14 if box.position.y>0 else 93
	var strip=Rect2(box.position.x,top,box.size.x,61)
	var bottom=box.end.y-(275 if seats==1 else 68)
	var lower=Rect2(box.position.x,bottom,box.size.x,68)
	var front=miner.score
	var gate=front<Mine.depth(a) and a.rows[front*3]==Mine.DOOR
	if gate:lower=lower.grow_side(SIDE_TOP,78)
	elif miner.stun>0:lower=lower.grow_side(SIDE_TOP,76)
	elif a.alarm>=0 or maxf(miner.shine,maxf(miner.crate,miner.supply))>0:lower=lower.grow_side(SIDE_TOP,70)
	if strip.intersects(tip):problem("panel covers tip",strip,tip)
	for lane in 3:
		var ore=feed.ore[lane]
		var walk=feed.passages[lane]
		var labels={}
		if ore.base.visible:
			labels["digits"]=project(feed,box,ore.base.position+ore.amount.position,0.365,0.451)
		elif walk.node.visible:
			labels["opening"]=project(feed,box,walk.node.position+Vector3(0,1.53,0.549),0.562,0.355)
			if lane==a.alarm:
				danger+=1
				if walk.safe.visible or not walk.danger.visible:problem("unsafe GO sign")
			elif not walk.safe.visible or walk.danger.visible:problem("missing GO sign")
		elif gate:
			var door=feed.doors[lane]
			if door.free.visible!=(Mine.opening(a,front)==lane):problem("gate phase")
			if door.free.visible:
				labels["gate"]=project(feed,box,door.root.position+door.title.position,0.72,0.31)
			else:
				labels["lock"]=project(feed,box,door.root.position+Vector3(0,1.625,0.747),0.34,0.34)
		if lane==Mine.seam(a,front) and feed.medallion.visible:
			labels["star"]=project(feed,box,feed.medallion.position+Vector3.BACK*0.09,0.28,0.28)
		for kind in labels:
			total+=1
			var plate=labels[kind]
			var key=str(seats)+" "+str(int(box.position.y))
			var head=plate.position.y-strip.end.y
			var foot=lower.position.y-plate.end.y
			var drift=plate.position.y-tip.end.y if miner.lane==lane else 999.0
			bands[key]=bands.get(key,Vector3.ONE*999.0).min(Vector3(head,foot,drift))
			if not box.encloses(plate):problem(kind+" outside "+str(seats),plate,box)
			if strip.intersects(plate):problem(kind+" top "+str(seats),plate,strip)
			if lower.intersects(plate):problem(kind+" bottom "+str(seats),plate,lower)
			if tip.intersects(plate):problem(kind+" selector "+str(seats),plate,tip)
			if kind=="digits" and ore.amount.text!=str(miner.hp[lane] if miner.rock>=0 else Mine.hp_for(a.rows[front*3+lane])):
				problem("wrong cost")
