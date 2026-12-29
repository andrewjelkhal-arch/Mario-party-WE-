extends Node3D
## The camera travels through ten distinct rock and trestle sections.
## A spent section returns beyond the fog only after it is behind the eye.
const S=preload("res://view/sculpt.gd")
const Rig=preload("res://view/rigid_mesh.gd")
const Mine=preload("res://arenas/mine.gd")
const LENGTH=Mine.STRIDE
const WIDTH=Mine.WIDTH
const N=10
const WOOD=["87442b","9c5232","ae633e","6a392c","6d4135"]
const BASALT=["433758","453058","403868","483e66","332946","50405f"]
const ORE=["55dcde","7fe0f2","4687de","8d57d7"]
const BAND="58647b"
const TRIM="b69062"
const SHALE="cloth"
var sections=[]
var lights=[]
var surface=ShaderMaterial.new()
var rng=RandomNumberGenerator.new()

func build():
	surface.shader=preload("res://view/gallery.gdshader")
	for k in N:
		var span=S.group(self)
		var name_id="gallery_"+str(k)
		if not Rig.cache.has(name_id):
			rng.seed=5719117+k*917
			_build_section(span,k)
		Rig.join(span,name_id)
		var piece=span.get_child(0)
		piece.material_override=surface
		piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sections.append(span)
		if k%2==0:
			for side in [-1,1]:
				var light=OmniLight3D.new()
				span.add_child(light)
				light.position=Vector3(3.386*side,3.49,0.41)
				light.omni_range=4.23
				lights.append(light)

func travel(z: float,t: float,lamp: Color,crystal: Color) -> void:
	surface.set_shader_parameter("bulb",lamp)
	surface.set_shader_parameter("mineral",crystal)
	var start=floori(z)
	for k in N:
		var ahead=posmod(k-start+1,N)-1
		sections[k].position.z=(z-start-ahead)*LENGTH
	for j in lights.size():
		var light=lights[j]
		var d=light.get_parent().position.z
		var gain=smoothstep(-18,-9,d)*(1.0-smoothstep(4.5,7.36,d))
		light.visible=gain>0
		light.light_color=lamp
		light.light_energy=gain*(2.77+0.12*sin(t*5.73+j))

func _build_section(root: Node3D,k: int):
	# Recess the ties into the gravel, with the crown of the rails
	# sitting below the colored warnings and lane arrows.
	S.box(root,Vector3(0,-0.22,0),Vector3(12.0,0.415,LENGTH),"37293a",0,SHALE)
	for lane in [-1,0,1]:
		var x=lane*WIDTH
		for j in 3:
			var z=(j-1)*LENGTH/3.0
			S.box(root,Vector3(x,0.003,z),Vector3(1.775,0.076,0.341),WOOD[(j+2)%5],0)
			for side in [-1,1]:
				S.box(root,Vector3(x+side*0.715,0.043,z),Vector3(0.107,0.039,0.146),TRIM,0,"gold")
		for side in [-1,1]:
			S.box(root,Vector3(x+side*0.6,0.038,0),Vector3(0.114,0.077,LENGTH),BAND,0,"gold")
			S.box(root,Vector3(x+side*0.63,0.077,0),Vector3(0.031,0.007,LENGTH),"b4adc1",0,"gold")
	_arch(root,k)
	for side in [-1,1]:
		for j in 8:
			var p=Vector3(side*rng.randf_range(3.772,4.352),rng.randf_range(-0.076,0.24),rng.randf_range(-1.58,1.58))
			var size=rng.randf_range(0.245,0.92)
			var rock=S.drum(root,p,size*0.56,size*0.327,size,BASALT[j%6],SHALE,5)
			rock.rotation.z=rng.randf_range(-1.0,1.0)
		if posmod(k+side,3)!=0:
			_crystals(root,side)
		if k%2==0:_post(root,side)
		else:_pipes(root,side,k)
	if k%2==0:
		S.box(root,Vector3(0,4.727,0),Vector3(9.4,0.383,0.467),WOOD[1],0.036)
		S.box(root,Vector3(0,4.576,0.243),Vector3(9.371,0.07,0.035),BAND,0,"gold")
		for side in [-1,1]:
			S.box(root,Vector3(2.75*side,4.728,0),Vector3(0.292,0.45,0.525),BAND,0,"gold")
			S.box(root,Vector3(2.75*side,4.724,0.27),Vector3(0.13,0.13,0.056),TRIM,0,"gold")

func _post(root: Node3D,side: int):
	var mast=S.group(root,Vector3(4.16*side,0,0))
	S.box(mast,Vector3(0,2.35,0),Vector3(0.424,4.735,0.387),WOOD[1],0.042)
	for y in [0.47,3.38,4.472]:
		S.box(mast,Vector3(0,y,0),Vector3(0.488,0.301,0.473),BAND,0.0,"gold")
		S.box(mast,Vector3(-side*0.238,y,0),Vector3(0.088,0.138,0.127),TRIM,0,"gold")
		S.box(mast,Vector3(0,y,0.242),Vector3(0.137,0.137,0.066),TRIM,0,"gold")
	S.box(mast,Vector3(-side*0.699,4.057,0),Vector3(0.323,2.003,0.307),WOOD[2],0.0).rotation.z=side*0.84
	S.box(mast,Vector3(0,3.13,0),Vector3(0.476,0.452,0.492),BAND,0,"gold")
	S.box(mast,Vector3(-side*0.362,3.707,0.108),Vector3(0.492,0.067,0.524),TRIM,0,"gold")
	var lamp=S.group(mast,Vector3(-side*0.436,3.41,0.301))
	S.drum(lamp,Vector3.ZERO,0.173,0.14,0.455,"ffad41","neon",10)
	for edge in [-1,1]:
		S.drum(lamp,Vector3.UP*(edge*0.264),0.217,0.2,0.106,"42303b","gold",8)
		S.box(lamp,Vector3(-side*0.113,0,edge*0.113),Vector3(0.026,0.51,0.025),"584143",0,"gold")
	S.drum(lamp,Vector3.UP*0.366,0.227,0.072,0.113,TRIM,"gold",10)

func _crystals(root: Node3D,side: int):
	for j in 5:
		var p=Vector3(side*rng.randf_range(3.761,4.142),0.23,-0.71+j*0.32)
		var crystal=S.group(root,p)
		crystal.scale=Vector3.ONE*rng.randf_range(0.459,1.04)
		crystal.rotation=Vector3(rng.randf_range(-0.36,0.37),j*0.825,0)
		crystal.rotate(Vector3.BACK,side*rng.randf_range(0.074,0.443))
		S.drum(crystal,Vector3.UP*0.595,0.184,0.182,1.218,ORE[j%4],"lit",5)
		S.drum(crystal,Vector3.UP*1.378,0.182,0.001,0.35,"cdfcff","lit",5)

func _pipes(root: Node3D,side: int,k: int):
	for j in 2:
		var y=3.06+j*0.22
		var color="b76f46" if k%3 else "345b79"
		S.bar(root,Vector3(side*4.148,y,LENGTH),Vector3(side*4.148,y,-LENGTH),0.093,color,"gold",7)
		for edge in [-1,1]:
			S.bar(root,Vector3(side*4.148,y,1.262*edge),Vector3(side*4.148,y,1.397*edge),0.124,TRIM,"gold",7)

# The last edge of each span is exactly the first edge of its neighbor.
# Keep a continuous clear profile around doors, lamps, joists and posts.
const OUTLINE=[
	Vector2(-4.72,-0.28),Vector2(-4.71,0.37),Vector2(-4.88,1.43),
	Vector2(-4.75,2.61),Vector2(-4.84,3.51),Vector2(-4.92,4.79),
	Vector2(-4.24,5.28),Vector2(-3.45,5.39),Vector2(-2.71,5.74),
	Vector2(-1.39,5.81),Vector2(0,6.1)
]
const BANDS=3
func _contour(edge: int) -> PackedVector3Array:
	var noise=RandomNumberGenerator.new()
	noise.seed=109+posmod(edge,N*BANDS)*873
	var arc=PackedVector3Array()
	var z=LENGTH*(0.5-(edge%BANDS)/float(BANDS))
	for j in OUTLINE.size()*2-1:
		var p=OUTLINE[mini(j,OUTLINE.size()*2-2-j)]
		if j>=OUTLINE.size():p.x=-p.x
		p+=Vector2(noise.randf_range(-0.22,0.22),noise.randf_range(-0.16,0.16))
		arc.append(Vector3(p.x,p.y,z+noise.randf_range(-0.218,0.218)))
	return arc

func _arch(root: Node3D,k: int) -> void:
	var start=_contour(k*BANDS)
	var faces=[]
	for ink in BASALT:faces.append(PackedVector3Array())
	for layer in BANDS:
		var next=_contour(k*BANDS+layer+1)
		if layer+1==BANDS:
			for j in next.size():next[j].z-=LENGTH
		for j in start.size()-1:
			var s=start[j]
			var fall=next[j+1]
			var shade=rng.randi_range(0,faces.size()-1)
			faces[shade].append_array([s,start[j+1],fall])
			if rng.randf()<0.32:shade=rng.randi_range(0,faces.size()-1)
			faces[shade].append_array([s,fall,next[j]])
		start=next
	for j in faces.size():
		var points=faces[j]
		if points.is_empty():continue
		var normals=PackedVector3Array()
		var ids=PackedInt32Array()
		for m in range(0,points.size(),3):
			var normal=(points[m+2]-points[m]).cross(points[m+1]-points[m]).normalized()
			normals.append_array([normal,normal,normal])
			ids.append_array([m,m+1,m+2])
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_NORMAL]=normals
		data[Mesh.ARRAY_INDEX]=ids
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		S.item(root,mesh,Vector3.ZERO,BASALT[j],SHALE)
