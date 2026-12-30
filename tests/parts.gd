extends SceneTree
## Render batching regression tests. An out-of-range index may show corrupted
## triangles on only some drivers and will not necessarily cause a script error.
const Budget=preload("res://view/budget.gd")
const S=preload("res://view/sculpt.gd")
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
	budget()
	particles()
	sections()
	ores()
	geometry()
	crowds()
	districts()
	headlines()
	skyline()
	dice_faces()
	road_safety()
	tile_lights()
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
		var span=mesh.get_aabb().size
		if key.begins_with("gallery_"):
			# 12 m of ballast, two full rows of pipe between the posts.
			var length=preload("res://view/gallery.gd").LENGTH
			check(span.is_finite() and is_equal_approx(span.x,12.0) and span.y<7.05 and span.z<=length*2+0.01,"gallery clearance "+key)
		else:check(span.is_finite() and span.length()<(24 if key=="BullionBay" else 9 if key=="airship" else 5),"rigid part bounds "+key)
		var normalized=true
		for normal in data[Mesh.ARRAY_NORMAL]:
			if not normal.is_finite() or absf(1.0-normal.length())>0.005:
				normalized=false
				break
		check(normalized,"unit normals after nonuniform scale")
	if failures==0:print("PASS parts / ",successes," checks")
	quit(1 if failures else 0)

func headlines() -> void:
	var prop=Board.PressProp.new()
	prop.pivot=S.group(prop)
	prop.shape=S.group(prop.pivot)
	for loop in 2:
		for j in C.EVENTS.size():
			prop.update_event(j,0.12,false)
			var node=prop.shape.get_child(0)
			check(prop.shape.get_child_count()==1 and node.mesh==Rig.cache["headline-%d"%j],"one baked prop per headline")
			var entry=prop.pivot.transform
			prop.update_event(j,0.23,true)
			check(prop.pivot.transform!=entry,"disable the bounce")
			var still=prop.pivot.transform
			prop.update_event(j,3.1,true)
			check(prop.pivot.transform==still and prop.pivot.transform.is_finite(),"freeze rendered pose")
			check((prop.shape.position+node.mesh.get_aabb().get_center()).length()<0.001,"recenter when swapping edition")
	prop.free()

func dice_faces() -> void:
	for n in [C.PROP_DICE,C.PAIR_DICE*2]:_tray(n)

func _tray(n: int) -> void:
	var tray=Board.Forecast.new()
	for k in n:
		var die=Board.Dice.new()
		tray.add_child(die)
		tray.dice.append(die)
		die.make_die()
		check(die.body.get_child_count()==1,"one rigid die")
	var first=tray.dice.front().body.get_child(0).mesh
	for number in range(1,C.DIE+1):
		var answers=[]
		for k in n:answers.append(1+(number+k-1)%C.DIE)
		tray.update_roll(answers,0.13,false)
		check(not tray.stopped,"turn before results")
		tray.update_roll(answers,0.11,true)
		check(tray.stopped,"no movement required")
		for k in answers.size():
			var die=tray.dice[k]
			var front=die.body.basis.orthonormalized()*die.FACES[answers[k]-1]
			check(front.dot(Vector3.BACK)>0.93,"visible face matches result")
			check(die.body.get_child(0).mesh==first,"all dice use the same mesh")
		tray.update_roll(answers,Board.Forecast.REVEAL+0.25,false)
		check(tray.stopped,"no further rendering once settled")
	tray.free()

func road_safety() -> void:
	var Track=preload("res://view/track.gd")
	var Road=Track.Road
	for lane in [-0.873,0.873]:
		var line=Track.dashes(lane)
		for k in line.size():
			var gap=line[k][0].distance_to(line[k-1][0])
			check(gap>1.049 and gap<1.142,"equal road markings on straights and turns")
			check(line[k][1].is_normalized(),"markings face with traffic")
	for k in 360:
		var t=TAU*k/360
		var edge=Road.point(t,-Road.HALF_ROAD)
		check((edge/Road.PIT).length()>1.055,"the raised island never enters the road")
	for pass_no in 2:
		var race=Road.make([0,1],[[0],[1]],-1,1485)
		Road.alternate(race)
		for prop in race.props:
			var object=Track.Roadblock.new()
			object.setup(prop)
			for remain in [3.5,0.9,0.3,0.005,0.0,0.8]:
				prop.cd=remain
				object.refresh(prop,0.0,pass_no==1)
				check(object.body.visible==(remain<=0.0),"only a solid prop can be hit")
				check(object.alert.visible==(remain>0.0 and remain<=object.LEAD),"return indicator")
				check(object.visible==(remain<=object.LEAD),"retire absent hazards")
				if object.visible:
					check(Vector2(object.position.x,object.position.z)==prop.p,"center the hazard at its collision point")
					if object.van:
						var direction=object.body.basis.x
						check(Vector2(direction.x,direction.z).dot(-Road.tangent(prop.offset))>0.999,"chevron faces into traffic")
			object.free()

func crowds() -> void:
	var board=Board.new()
	for j in C.SPACES:board.points.append(board.path(j))
	for die in range(1,C.DIE+1):
		for speed in [1.0,C.FULL_MOTION_SCALE]:
			var state={"die":die,"duration":C.motion_length(die)*speed,"timer":0.0}
			var prev=0.0
			for step in 121:
				state.timer=state.duration*(1.0-step/120.0)
				var hops=board._steps(state)
				check(hops>=prev and hops<=die,"forward motion across timing modes")
				if C.motion_age(state)<C.MOVE_START*C.DIE_REVEAL:
					check(hops==0.0,"never move before die reveal")
				prev=hops
			check(prev==die,"arrive at correct lot")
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

func geometry() -> void:
	var root3d=Node3D.new()
	var a=S.drum(root3d,Vector3.ZERO,0.5,0.25,0.5,"ffffff")
	var b=S.drum(root3d,Vector3.ZERO,4,2,7.75,"ed9867")
	var c=S.drum(root3d,Vector3.ZERO,1,1,2,"ed9867")
	check(a.mesh==b.mesh and a.mesh!=c.mesh,"only relative radii determine a frustum")
	check(a.mesh.rings==0 and b.mesh.height==1,"no intermediate rings on straight walls")
	check((b.transform*b.mesh.get_aabb()).size.is_equal_approx(Vector3(8,7.75,8)),"scale a shared frustum per rock")
	var shadow=S.shade(root3d,Vector3.ZERO,1.6,1.4,0.5)
	check(shadow.mesh.surface_get_array_index_len(0)==32*3 and is_equal_approx(shadow.material_override.albedo_color.a,0.75),"contact shadow has a single surface with combined opacity")
	for radius in [0.02,0.074,0.075,0.3]:
		var size=Vector3(2.0,1.5,1.0)
		var mesh=S.box(root3d,Vector3.ZERO,size,"f1a031",radius).mesh
		var arrays=mesh.surface_get_arrays(0)
		var indices: PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
		var verts: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
		check(mesh.get_aabb().size.is_equal_approx(size),"preserve trim dimensions")
		check(indices.size()==3*(108 if radius<=0.074 else 300),"bevel detail follows its width")
		var seams={}
		for i in verts.size():
			var vertex=verts[i]
			if seams.has(vertex):check(seams[vertex].is_equal_approx(normals[i]),"smooth edges across faces")
			seams[vertex]=normals[i]
		var edges={}
		for j in range(0,indices.size(),3):
			var p=verts[indices[j]]
			var q=verts[indices[j+1]]
			var r=verts[indices[j+2]]
			check((r-p).cross(q-p).dot(p)>0.0,"exterior winding, positive area")
			for edge in [[p,q],[q,r],[r,p]]:
				if edge[0]>edge[1]:edge.reverse()
				edges[edge]=edges.get(edge,0)+1
		check(edges.values().all(func(n):return n==2),"no holes in rounded edges")
	root3d.free()

func budget() -> void:
	for fps in [5,10,14,18,24,30,60,120]:
		var meter=Budget.new()
		var switches=0
		for k in fps*12:
			if meter.observe(1.0/fps):switches+=1
		check(meter.scaled==(fps<22) and switches==int(meter.scaled),"stable tier at %d fps"%fps)
		meter.reset()
		check(meter.scaled==(fps<22),"switches survive stage changes")
	var steady=Budget.new()
	for k in 10:
		for j in 11:steady.observe(0.1)
		steady.observe(4.0)
	check(not steady.scaled,"no samples across hidden tabs")
	for k in 5:
		steady.observe(0.25)
		for j in 118:steady.observe(1.0/60)
	check(not steady.scaled,"occasional stalls keep full resolution")
	check(steady.scale_for(1080)==1.0,"fast rendering stays at native resolution")
	steady.scaled=true
	check(steady.scale_for(360)==1.0,"do not shrink small screens or split views")
	check(steady.scale_for(540)*540.0>=359.9,"360p minimum")
	check(steady.scale_for(1080)>0.5 and steady.scale_for(1080)<1.0,"only scale the 3D surface")

func districts() -> void:
	var board=Board.new()
	var s=B.book(8,false)
	for i in C.SPACES:board.points.append(Board.path(i))
	s.merge({"turn":0,"phase":"notice","notice_key":"deed"})
	var unique={}
	for d in C.DISTRICTS.size():
		var j=d*4+1
		board._tile(board,j)
		var h=0.0
		for level in range(-1,C.MAX_LEVEL+1):
			var mesh=Board.Districts.penthouse(d,level)
			check(mesh==Board.Districts.penthouse(d,level) and not unique.has(mesh),"reuse one mesh per district and height")
			unique[mesh]=true
			var span=mesh.get_aabb()
			check(span.size.x<1.32 and span.size.z<1.18 and span.size.y<=3.04 and span.size.y>h,"small footprint and rising silhouette %d %d %s"%[d,level,span])
			h=span.size.y
			s.seats[0].pos=j
			s.lots[j].owner=-1 if level<0 else 0
			s.lots[j].level=maxi(0,level)
			for count in range(1,C.MAX_PLAYERS+1):
				for who in C.MAX_PLAYERS:s.seats[who].pos=j if who<count else 0
				board._set_deeds(s,C.TICK)
				var part=board.blocks[j].building
				check(part.mesh==mesh and part.visible==(level>=0 and count==1),"keep an occupied deed clear")
				if part.visible:
					var left=board._place(s,0,[0])
					var distance=(part.position-left).rotated(Vector3.UP,-board.facing).x
					check(distance>span.size.x*part.scale.x*0.5+0.56,"leave room for the buyer")
			for seat in s.seats:seat.pos=0
			board._set_deeds(s,C.TICK)
			var b=board.blocks[j].building
			check(b.visible and b.mesh==mesh and b.scale.x==1.0,"restore the site after visitors leave")
	for repeat in 2:
		var city=Board.Landmarks.new()
		var dots=[]
		city.build(dots)
		var keys=Rig.cache.size()
		var times=[city.rotor,city.mast,city.sail,city.lantern,city.rocker,city.drill,city.lens,city.spokes]
		var rest=times.map(func(r):return r.transform)
		for i in 23:
			city.animate(9.46*i)
			for n in times:check(n.transform.is_finite() and n.basis.is_conformal(),"rigid assembly")
			check(city.drill.position.distance_to(city.SLICK+city.SHAFT)<1.24,"pump connection")
		for i in times.size():check(times[i].transform!=rest[i],"machinery responds to time")
		city.animate(0.0)
		for i in times.size():check(times[i].transform==rest[i],"reduced motion returns to the same frame %d"%i)
		check(city.cars.instance_count==city.SEATS and city.cars.mesh==Rig.cache.gondola,"wheel shares cabins")
		check(Rig.cache.size()==keys and dots.size()==6,"bounded animation and light count")
		city.free()
	board.free()

func tile_lights() -> void:
	var board=Board.new()
	var s=B.book(8,true)
	for i in C.SPACES:board.points.append(Board.path(i))
	s.merge({"phase":"roll","turn":0,"projects":[1,11],"timer":5.0,"duration":5.5})
	var lights=board.trim
	lights.setup(board)
	lights.project=1
	lights.refresh(board,s,0)
	check(lights.lit.is_empty(),"no permit for another screen")
	board.local_seats=[0]
	lights.refresh(board,s,0)
	check(lights.lit==[9,10,11],"all related lots on a local permit")
	s.phase="buy"
	for j in C.SPACES:
		lights.inspect=j
		lights.refresh(board,s,2.0)
		var p=lights.lamps[0]
		check(lights.lit==[j] and p.visible and not lights.lamps[1].visible and not lights.lamps[2].visible,"inspection overrides preview")
		var edge=Vector3.RIGHT.rotated(Vector3.UP,Board.axis(j))
		check(p.position.is_equal_approx(Board.path(j)+Vector3.UP*0.563) and p.basis.x.normalized().is_equal_approx(edge),"align to every corner and tile")
	lights.inspect=-1
	s.phase="notice"
	s.notice_key="deed"
	s.seats[0].pos=6
	s.lots[6].owner=0
	lights.refresh(board,s,2.0)
	check(lights.lit==[6] and lights.sparks.size()==1,"single purchase")
	s.lots[5].owner=1
	s.lots[7].owner=0
	lights.refresh(board,s,2.0)
	check(lights.lit==[5,6,7] and lights.sparks.size()==3,"duo district celebration")
	board.reduced=true
	lights.refresh(board,s,2.5)
	check(lights.lit==[5,6,7] and lights.sparks.is_empty(),"reduced motion keeps only ground trim")
	s.lots[6].level=1
	lights.refresh(board,s,2.7)
	check(lights.lit==[6] and lights.sparks.is_empty(),"an upgrade does not imply another district bonus")
	s.timer=3.5
	lights.refresh(board,s,3.0)
	check(lights.lit.is_empty(),"celebration ends")
	board.free()

func skyline() -> void:
	var Roof=preload("res://view/roof.gd")
	var scene=Roof.new()
	scene.add_child(scene.effects)
	for night in [false,true]:
		var city=S.group(scene)
		scene.evening=night
		scene._skyline(city)
		var obstacles=[]
		for n in city.find_children("*","MeshInstance3D",true,false):
			var total=n.transform
			var parent=n.get_parent()
			while parent!=city:
				total=parent.transform*total
				parent=parent.get_parent()
			obstacles.append(total*n.mesh.get_aabb())
		for n in city.find_children("*","MultiMeshInstance3D",true,false):
			var item=n.multimesh
			for i in item.instance_count:obstacles.append(item.get_instance_transform(i)*item.mesh.get_aabb())
		var body=Rig.cache.airship.get_aabb().merge(AABB(Vector3(-3.80,-1,-1),Vector3(0.43,2,2)))
		check(obstacles.size()>200,"skyline has foreground and background geometry")
		var blocked=0
		for n in 360:
			scene._fly(TAU*n/360.0/scene.CRUISE)
			var box=scene.airship.transform*body
			# Bounding the pitch independently of the bob covers later laps.
			var lowest=-4.19-0.43+body.position.y-4.0*0.04
			box=box.expand(Vector3(box.position.x,lowest,box.position.z))
			for other in obstacles:
				if box.intersects(other):
					blocked+=1
					break
		check(blocked==0,"ship flight corridor, %d overlaps"%blocked)
		scene.reduced=true
		scene._fly(1.0)
		var still=scene.airship.transform
		var stopped=scene.rotor.transform
		scene._fly(9.0)
		check(still==scene.airship.transform and stopped==scene.rotor.transform,"reduced motion holds hull and propeller")
		scene.reduced=false
		city.free()
		scene.airship.free()
	scene.free()

func particles() -> void:
	var FX=preload("res://view/particles.gd")
	var a=FX.new()
	var b=FX.new()
	for v in [a,b]:
		v.setup(28)
		v.burst(Vector3(1,2,3),["eeffdd",Color.SALMON],28,1.46)
		check(v.cloud.visible_instance_count==0,"unused particle slots are hidden")
		check(v.get_child_count()==1,"single draw for every launch")
	var trace_a=[]
	var trace_b=[]
	a.filter=func(p,r):trace_a.append(Vector4(p.x,p.y,p.z,r));return 1.0
	b.filter=func(p,r):trace_b.append(Vector4(p.x,p.y,p.z,r));return 1.0
	for k in 24:a.step(1.0/60)
	for k in 6:b.step(1.0/15)
	check(a.cloud.visible_instance_count==28 and b.cloud.visible_instance_count==28,"all chips visible at 400 ms")
	# The dummy server acknowledges writes but cannot read the GPU buffer.
	var graphics=DisplayServer.get_name()!="headless"
	for k in 28:
		check(trace_a[k-28].is_equal_approx(trace_b[k-28]),"fixed launch at both frame rates")
		if graphics:
			check(a.cloud.get_instance_transform(k).is_equal_approx(b.cloud.get_instance_transform(k)),"same particle transform")
			check(a.cloud.get_instance_color(k).is_equal_approx(b.cloud.get_instance_color(k)),"preserve particle material")
	a.filter=func(p,_r):return 1.0 if p.x>1.0 else 0.0
	a.step(0.01)
	check(a.cloud.visible_instance_count>0 and a.cloud.visible_instance_count<28,"clip only obstructing particles")
	if graphics:
		for i in a.cloud.visible_instance_count:
			check(a.cloud.get_instance_transform(i).origin.x>1.0,"visible slots packed in order")
	a.rewind()
	b.step(3.0)
	for v in [a,b]:
		check(v.cloud.visible_instance_count==0,"all chips cleared on seek or expiry")
		v.free()

func sections() -> void:
	var Section=preload("res://view/gallery.gd")
	var tunnel=Section.new()
	tunnel.build()
	var start=tunnel._contour(0)
	var last=tunnel._contour(Section.N*Section.BANDS)
	check(start==last,"wrap to the first profile without an open seam")
	for i in Section.N*Section.BANDS:
		var wall=tunnel._contour(i)
		for p in wall:
			check(absf(p.x)>4.466 or p.y>5.046,"clear supports below the rock arch")
	var last_z=[]
	for k in range(81):
		tunnel.travel(k*0.5,k,Color.RED,Color.BLUE)
		for slot in Section.N:
			var pos=tunnel.sections[slot].position.z
			if k==0:last_z.append(pos)
			elif pos<last_z[slot]:check(last_z[slot]>5.5 and pos< -25,"sections wrap outside the visible volume")
			else:check(is_equal_approx(pos-last_z[slot],Section.LENGTH*0.5),"track stays fixed to the route")
			last_z[slot]=pos
	tunnel.free()

func ores() -> void:
	var Ore=preload("res://view/ore.gd")
	for kind in 4:
		var slab=Ore.rock(kind)
		check(slab==Ore.rock(kind),"reuse a small set of rock profiles")
		var data=slab.surface_get_arrays(0)
		var pts=data[Mesh.ARRAY_VERTEX]
		var normals=data[Mesh.ARRAY_NORMAL]
		var offset=data[Mesh.ARRAY_TEX_UV]
		check(pts.size()==864 and normals.size()==pts.size() and offset.size()==pts.size(),"closed, beveled rock face")
		var valid=true
		for j in pts.size():
			var hit=Vector2(pts[j].x,pts[j].y)+offset[j]*0.085
			if absf(hit.x)>=1.35 or hit.y>3 or pts[j].z>0.53 or normals[j].length_squared()<0.99:
				valid=false
				break
		check(valid,"chipped pieces stay behind the label and inside a single track")
