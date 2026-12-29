extends SceneTree
## Project the circuit scenery along both orthographic camera rays down to
## the colored bodywork. Probe all lanes and both shoulders of the road.
const Track=preload("res://view/track.gd")
const Road=Track.Road
const Reel=preload("res://replay/highlights.gd")
const HEIGHT=0.54
const RADIUS=0.43
const STEPS=384
const LANES=13
var points={}
var probes=0
# Covers every combination of sway and jump, including the tips of paws.
# Ensure the envelope stays larger than bleachers.gdshader's maxima.
const SWAY=0.055
const RISE=0.265

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var stage=Track.new()
	root.add_child(stage)
	stage.add_child(stage.sparks)
	var decorations=Node3D.new()
	stage.add_child(decorations)
	stage._environment(decorations)
	var limit=Road.HALF_ROAD-0.26
	for k in STEPS:
		var t=TAU*k/STEPS
		for lane in LANES:
			var center=Road.point(t,lerpf(-limit,limit,float(lane)/(LANES-1)))
			for v in [Vector2.ZERO,Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
				var point=center+v*RADIUS
				var cell=Vector2i(point.floor())
				if cell not in points:points[cell]=[]
				points[cell].append(point)
				probes+=1
	var meshes=decorations.find_children("*","MeshInstance3D",true,false)
	var errors=0
	for ray in [Track.CAM-Vector3(0,0,0.43),Reel.CAR_OFFSET]:
		var blocked={}
		var count=0
		var nearest={}
		var sections=0
		for part in meshes:
			var verts=PackedVector2Array()
			var top=0.0
			for v in part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				var pos=part.global_transform*v
				top=maxf(top,pos.y)
				var ground=pos-ray*maxf(0.0,pos.y-HEIGHT)/ray.y
				verts.append(Vector2(ground.x,ground.z))
			if top<HEIGHT or verts.size()<3:continue
			count+=1
			var shape=Geometry2D.convex_hull(verts)
			if part.mesh==stage.audience.fans:
				sections+=1
				var expanded=PackedVector2Array()
				var right=part.global_transform.basis.x*SWAY
				var shift=Vector2(right.x,right.z)
				var high=-Vector2(ray.x,ray.z)*RISE/ray.y
				for p in shape:
					expanded.append(p+shift)
					expanded.append(p-shift)
					expanded.append(p+shift+high)
					expanded.append(p-shift+high)
				shape=Geometry2D.convex_hull(expanded)
			var box=Rect2(verts[0],Vector2.ZERO)
			for v in shape:box=box.expand(v)
			for x in range(floori(box.position.x),floori(box.end.x)+1):
				for y in range(floori(box.position.y),floori(box.end.y)+1):
					for p in points.get(Vector2i(x,y),[]):
						if box.has_point(p) and Geometry2D.is_point_in_polygon(p,shape):
							blocked[p]=true
							var group=part
							while group.get_parent()!=decorations:
								group=group.get_parent()
							var key=Vector2i(roundi(group.position.x),roundi(group.position.z))
							nearest[key]=nearest.get(key,0)+1
		if count<100 or sections!=4:errors+=1
		if not nearest.is_empty():print("Occluders ",nearest)
		print("ray ",ray,"   meshes ",count,"   probes ",probes,"   blocked ",blocked.size())
		errors+=blocked.size()
	stage.free()
	if errors==0:print("PASS sightlines / ",probes*2," car body samples")
	quit(int(errors>0))
