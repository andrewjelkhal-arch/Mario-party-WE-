extends SceneTree
## Render batching regression tests. An out-of-range index may show corrupted
## triangles on only some drivers and will not necessarily cause a script error.
const Actor=preload("res://view/actor.gd")
const Rig=Actor.MeshPart
var successes=0
var failures=0

func check(ok: bool,message: String) -> void:
	if ok:successes+=1
	else:
		failures+=1
		printerr("FAIL ",message)

func _initialize() -> void:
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
