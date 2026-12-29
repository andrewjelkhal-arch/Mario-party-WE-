extends SceneTree
## Nominal geometry for fixed, fully populated scenes. Count visible mesh
## instances in the tree before camera culling or extra renderer passes.
const SCENES=["Full city","Takeover","Gem Rush","Two-Seater"]
const Model=preload("res://core/match.gd")
const B=Model.B
const C=Model.C
const S=preload("res://view/sculpt.gd")
const Rig=preload("res://view/rigid_mesh.gd")
const Scenes=[preload("res://view/board.gd"),preload("res://view/roof.gd"),preload("res://view/cave.gd"),preload("res://view/track.gd")]
var count={}
var drawn=0
var total=0
var cum=0
func _initialize() -> void:
	call_deferred("run")

func tally(mesh: Mesh,tag: bool,n: int) -> void:
	if not mesh:return
	var v=0
	for k in mesh.get_surface_count():
		var part=mesh.surface_get_arrays(k)
		if part[Mesh.ARRAY_INDEX]!=null:v+=part[Mesh.ARRAY_INDEX].size()/3
		else:v+=part[Mesh.ARRAY_VERTEX].size()/3
	var name_tag=mesh.get_class()
	if name_tag=="ArrayMesh" and mesh in Rig.cache.values():name_tag="Joint"
	elif name_tag=="ArrayMesh" and mesh in S.shapes.values():name_tag="Round"
	if name_tag=="Joint":name_tag+=str(Rig.cache.find_key(mesh)).left(3)
	if tag:name_tag="Batch "+name_tag
	if not count.has(name_tag):count[name_tag]=[0,0,0]
	count[name_tag][0]+=v*n
	count[name_tag][1]+=1
	count[name_tag][2]+=n
	total+=v*n
	cum+=n
	drawn+=1

func run():
	for k in 4:
		var m=Model.new()
		m.start(8,false,12,7777,[],k-1)
		var s=m.s
		if k==0:
			for i in 8:
				s.seats[i].pos=i*4
				for j in 3:
					var id=i*4+j+1
					B.buy(s,i,id)
					for level in 3:B.upgrade(s,i,id,true)
		else:
			m._stage("live",s.arena.duration)
			for frame in 360:m.tick(C.TICK,[],{})
		var stage=Scenes[k].new()
		root.add_child(stage)
		if k==2:stage.low=true
		stage.build(s,false)
		stage.refresh(s,6.0,C.TICK)
		for n in stage.find_children("*","MeshInstance3D",true,false):
			if n.is_visible_in_tree():tally(n.mesh,false,1)
		for n in stage.find_children("*","MultiMeshInstance3D",true,false):
			if n.is_visible_in_tree():
				var used=n.multimesh.visible_instance_count
				if used==0:continue
				tally(n.multimesh.mesh,true,used if used>0 else n.multimesh.instance_count)
		var keys=count.keys()
		keys.sort_custom(func(a,b):return count[a][0]>count[b][0])
		print(SCENES[k]," • triangles ",total," • groups ",drawn," • instances ",cum)
		if "detail" in OS.get_cmdline_user_args():
			for j in keys:print("  ",j," ",count[j])
		stage.free()
		count.clear()
		drawn=0
		total=0
		cum=0
	quit()
