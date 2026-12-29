extends RefCounted
## Fold the audience into one shared mesh. Shirt, muzzle, ears, paws and
## hats move together. A crew passing the stand sets off a local wave.
const S=preload("res://view/sculpt.gd")
const STEP=0.274
const HEIGHT=1.08
const ROWS=4
const COLUMNS=10
const ACCENT=["8cf2ed","ffd67d","ffa994","85ceff"]
const JERSEY=["104667","b53d3c","1b8a86","b28b53","554428","263967","ddd3b1","5b456e"]
const FUR=["cd775d","3d3b44","b69d7b","dbb595","887661","d5c6b7","996251","56434b"]
static var fans:ArrayMesh
var sections=[]
var vertices=PackedVector3Array()
var normals=PackedVector3Array()
var colors=PackedColorArray()
var motions=PackedVector2Array()
var indices=PackedInt32Array()

func stands(root: Node3D,night: bool) -> void:
	if not fans:fans=_make_spectators()
	for sx in [-1,1]:
		for sz in [-1,1]:
			var pos=Vector3(15.85*sx,-0.56,8.47*sz)
			var corner=S.group(root,pos)
			corner.rotation.y=sx*sz*0.318+(PI if sz==1 else 0.0)
			var accent=ACCENT[sections.size()]
			S.box(corner,Vector3.ZERO,Vector3(7.95,1.404,4.729),"18283d",0.209)
			for k in ROWS:
				var seat=HEIGHT+STEP*k
				S.box(corner,Vector3(0,seat-0.241,1.392-k*0.928),Vector3(7.604,0.482,0.975),"35435d",0.049)
				S.box(corner,Vector3(0,seat-0.017,1.842-k*0.928),Vector3(7.35,0.025,0.036),"74899d")
			for end in [-1,1]:
				var p=Vector3(end*3.752,1.569,0)
				S.box(corner,p,Vector3(0.217,0.363,4.182),"1b2940",0.054).rotation.x=0.291
				S.box(corner,p+Vector3.UP*0.19,Vector3(0.095,0.022,4.107),accent,0.0,"lit").rotation.x=0.291
			for edge in [-1,1]:
				var h=2.166 if edge==-1 else 1.292
				S.box(corner,Vector3(0,h-0.199,edge*2.071),Vector3(7.588,0.61,0.195),"142137",0.079)
				S.box(corner,Vector3(0,h+0.107,edge*2.071),Vector3(7.437,0.059,0.074),accent,0,"lit")
			var group=MeshInstance3D.new()
			group.mesh=fans
			# Reserve room for the two highest hands during a wave.
			group.custom_aabb=fans.get_aabb().grow(0.31)
			group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var paint=ShaderMaterial.new()
			paint.shader=preload("res://view/bleachers.gdshader")
			paint.set_shader_parameter("night",night)
			paint.set_shader_parameter("delay",sections.size()*2.652)
			group.material_override=paint
			corner.add_child(group)
			sections.append({"at":Vector2(pos.x,pos.z),"material":paint})

func cheer(a: Dictionary,still: bool) -> void:
	for section in sections:
		var level=0.0
		if not still:
			var closest=145.0
			for car in a.cars:closest=minf(closest,section.at.distance_squared_to(car.p))
			level=1.0-smoothstep(29,145,closest)
		section.material.set_shader_parameter("clock",0.0 if still else a.t)
		section.material.set_shader_parameter("nearby",level)

func _make_spectators() -> ArrayMesh:
	var block=BoxMesh.new().surface_get_arrays(0)
	var mesh=SphereMesh.new()
	mesh.height=1.0
	mesh.radius=0.5
	mesh.radial_segments=7
	mesh.rings=2
	var rounded=mesh.surface_get_arrays(0)
	var r=RandomNumberGenerator.new()
	r.seed=891015
	for row in ROWS:
		for col in COLUMNS:
			var pos=Vector3((col-(COLUMNS-1)*0.5)*0.705,HEIGHT+STEP*row,1.421-row*0.928)
			var fur=r.randi_range(0,FUR.size()-1)
			var coat=JERSEY[r.randi_range(0,JERSEY.size()-1)]
			var hat=r.randi_range(0,3)==1
			var lever=r.randf_range(0.387,0.499)
			var tune=Vector2(r.randf_range(0.0,TAU),0.46)
			_add(block,pos+Vector3.UP*0.139,Vector3(0.413,0.327,0.311),coat,Vector2(tune.x,0.0))
			_add(block,pos+Vector3(0,0.069,0.217),Vector3(0.32,0.139,0.253),"152635",Vector2(tune.x,0.0))
			var head=pos+Vector3.UP*lever
			_add(rounded,head,Vector3(0.489,0.457,0.486),FUR[fur],tune)
			_add(block,head+Vector3(0,-0.024,0.211),Vector3(0.195,0.136,0.102),"e8bb98",tune)
			if hat:
				_add(block,head+Vector3.UP*0.19,Vector3(0.404,0.13,0.391),coat,tune)
				_add(block,head+Vector3(0,0.157,0.188),Vector3(0.398,0.047,0.31),coat,tune)
			for side in [-1,1]:
				if not hat:
					var height=0.231 if fur in [2,5] else 0.116
					_add(block,head+Vector3(side*0.144,0.184,0),Vector3(0.102,height,0.122),FUR[fur],tune)
				_add(block,head+Vector3(side*0.104,0.059,0.201),Vector3(0.059,0.084,0.061),"101725",tune)
				var wave=r.randi_range(0,3)==0
				var hand=pos+Vector3(side*0.273,0.414 if wave else 0.296,0.089)
				var flex=Vector2(tune.x,1.0 if wave else 0.71)
				_add(block,hand-Vector3.UP*0.125,Vector3(0.11,0.23,0.133),coat,flex)
				_add(block,hand,Vector3(0.121,0.127,0.133),"fbd792",flex)
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=vertices
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_INDEX]=indices
	data[Mesh.ARRAY_COLOR]=colors
	data[Mesh.ARRAY_TEX_UV]=motions
	var crowd=ArrayMesh.new()
	crowd.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	vertices.clear()
	normals.clear()
	indices.clear()
	colors.clear()
	motions.clear()
	return crowd

func _add(source: Array,at: Vector3,dim: Vector3,tone: String,info: Vector2) -> void:
	var offset=vertices.size()
	var tint=Color(tone)
	for k in source[Mesh.ARRAY_INDEX]:indices.append(k+offset)
	vertices.append_array(Transform3D(Basis.from_scale(dim),at)*source[Mesh.ARRAY_VERTEX])
	normals.append_array(source[Mesh.ARRAY_NORMAL])
	for k in source[Mesh.ARRAY_VERTEX].size():
		colors.append(tint)
		motions.append(info)
