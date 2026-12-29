extends SceneTree
## Render batching regression tests. An out-of-range index may show corrupted
## triangles on only some drivers and will not necessarily cause a script error.
const Actor=preload("res://view/actor.gd")
const Rig=Actor.MeshPart
const Board=preload("res://view/board.gd")
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
var successes=0
var failures=0

func check(ok: bool,message: String) -> void:
	if ok:successes+=1
	else:
		failures+=1
		printerr("FAIL ",message)

func _initialize() -> void:
	crowds()
	for variant in [false,true,false]:
		for who in 8:
			var figure=Actor.new()
			figure.build(who,true,variant)
			figure.pose(2.35,0.85,0.45)
			check(figure.legs.size()==2 and figure.arms.size()==2,"keep animation joints")
			check(figure.eyes.size()==(0 if who==0 else 2),"retain blink nodes")
			figure.free()
	for mesh in Rig.shapes:
		var source=mesh.surface_get_arrays(0)
		check(source[Mesh.ARRAY_INDEX]==Rig.shapes[mesh][Mesh.ARRAY_INDEX],"never offset the shared indices")
	for key in Rig.cache:
		var mesh=Rig.cache[key]
		var data=mesh.surface_get_arrays(0)
		var n=data[Mesh.ARRAY_VERTEX].size()
		var indices: PackedInt32Array=data[Mesh.ARRAY_INDEX]
		var valid=indices.size()%3==0 and not indices.is_empty()
		for index in indices:
			if index<0 or index>=n:
				valid=false
				break
		check(valid,"triangle indices stay inside "+key)
		check(n>0 and data[Mesh.ARRAY_COLOR].size()==n and data[Mesh.ARRAY_TEX_UV].size()==n,"one material per vertex")
		check(mesh.get_aabb().size.length()<5.0,"actor part bounds")
		var normalized=true
		for normal in data[Mesh.ARRAY_NORMAL]:
			if absf(1.0-normal.length())>0.005:
				normalized=false
				break
		check(normalized,"unit normals after nonuniform scale")
	if failures==0:print("PASS parts / ",successes," checks")
	quit(1 if failures else 0)

func crowds() -> void:
	var board=Board.new()
	for j in C.SPACES:board.points.append(board.path(j))
	for count in range(2,C.MAX_PLAYERS+1):
		var s=B.book(count,false)
		var origin=C.SPACES-1
		s.merge({"turn":0,"phase":"move","duration":C.MOVE_START+C.MOVE_STEP*3,"die":3,"from":origin,"timer":0.0})
		for seat in s.seats:seat.pos=origin
		s.timer=s.duration-C.MOVE_START*C.DIE_REVEAL
		board._gather(s,0)
		check(board.occupants.keys()==[origin] and board.occupants[origin].size()==count,"all on origin before hop")
		for i in count:
			board.pointing=i
			var before=s.duplicate(true)
			board._gather(s,0)
			var group=board.occupants[origin]
			check(count<3 or group.front()==i,"focused seat comes to front")
			check(board._place(s,i,group).distance_to(board.path(origin))<2.0,"token stays on parcel")
			check(before==s,"looking up a seat cannot change the match")
		board.pointing=-1
		s.seats[1].pos=0
		s.timer=s.duration-C.MOVE_START+0.08-C.MOVE_STEP
		board._gather(s,0)
		check(board.occupants[0]==[1],"passing through Payday does not obscure another player")
		check(board._place(s,0,[]).distance_to(board.points[0])<1.0,"crosses Payday")
		for i in range(1,count):s.seats[i].pos=2
		s.timer=0.0
		board._gather(s,0)
		check(board.occupants.keys()==[2] and board.occupants[2].size()==count,"arrival after wrap")
		var marker=board._place(s,0,board.occupants[2])
		s.phase="roll"
		s.seats[0].pos=2
		board._gather(s,0)
		check(marker==board._place(s,0,board.occupants[2]),"no jump across landing transition")
	board.free()
