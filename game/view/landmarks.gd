extends Node3D
## One landmark inside the taxi loop for each district. Static parts share
## one opaque draw. Only the machinery and lights have moving transforms.
const S=preload("res://view/sculpt.gd")
const Part=preload("res://view/rigid_mesh.gd")
const Sites=preload("res://view/districts.gd")
const INK="102a42"
const IVORY="fff2d7"
const STEEL="5e8795"
const POOL=Vector3(4.65,0.282,3.16)
const SWAMP=Vector3(8.27,0.144,2.674)
const PARK=Vector3(8.377,0.147,-2.822)
const VELVET=Vector3(4.65,0.282,-3.165)
const SLICK=Vector3(-4.65,0.282,-3.16)
const VANITY=Vector3(-8.342,0.147,-2.641)
const ECO=Vector3(-8.293,0.147,2.746)
const CLUB=Vector3(-4.65,0.282,3.135)
const SHAFT=Vector3(0,1.606,0.684)
const HUB=Vector3(0,1.945,0)
const RIM=1.383
const SEATS=8
const YAW=0.172
const WIND=Vector3(0,2.31,0.279)
const BEACON=1.485
var cars:MultiMesh
var spokes:Node3D
var rotor:Node3D
var rocker:Node3D
var drill:Node3D
var mast:Node3D
var sail:Node3D
var lantern:Node3D
var lens:Node3D

func build(spots: Array) -> void:
	var still=S.group(self)
	var key="BullionBay"
	if not Part.cache.has(key):
		_harbor(S.group(still,POOL))
		_cluster(S.group(still,SWAMP))
		_midway(S.group(still,PARK))
		_theater(S.group(still,VELVET))
		_refinery(S.group(still,SLICK))
		_camera(S.group(still,VANITY))
		_gardens(S.group(still,ECO))
		_country_club(S.group(still,CLUB))
	Part.join(still,key)
	_little_boat()
	_sweep()
	_gondolas()
	_pump()
	_wind()
	_camera_lens()
	spots.append([POOL+Vector3.UP*(0.286+1.59*BEACON),3.38,Color("ffb749")])
	spots.append([SWAMP+Vector3(0,1.33,0.58),2.26,Color("51ffd0")])
	spots.append([PARK+HUB+Vector3.BACK*0.19,2.279,Color("ff427c")])
	spots.append([VELVET+Vector3(0,3.868,0.739),2.46,Color("fca01f")])
	spots.append([VANITY+Vector3(-0.494,2.866,0.518),2.15,Color("ff8c3c")])
	spots.append([CLUB+Vector3(0,1.626,0.883),2.48,Color("ffc35b")])
	animate(0.0)

func _harbor(root: Node3D) -> void:
	# A tidal pool and a tiny public ferry at the foot of Brass Quay.
	S.drum(root,Vector3.UP*0.068,1.777,1.777,0.148,"e6bd77","satin",28)
	S.drum(root,Vector3.UP*0.151,1.698,1.698,0.091,"20bad4","glass",28)
	S.ring(root,Vector3.UP*0.154,1.696,0.081,IVORY,"satin",28)
	S.drum(root,Vector3.UP*0.241,0.855,0.811,0.155,"e6b562","satin",16)
	S.ring(root,Vector3.UP*0.287,0.782,0.052,IVORY,"satin",16)
	Sites.lighthouse(root,Vector3.UP*0.286,BEACON)
	for j in 5:
		var at=Vector3.BACK.rotated(Vector3.UP,TAU*j/5.0+0.19)
		S.box(root,at*0.59+Vector3.UP*0.926,Vector3(0.143,0.249,0.133),INK)
		S.box(root,at*0.493+Vector3.UP*1.861,Vector3(0.127,0.188,0.134),INK)
		S.ball(root,at*1.56+Vector3.UP*0.216,Vector3.ONE*0.137,IVORY,"lit",8)
	S.drum(root,Vector3.UP*3.3,0.034,0.034,0.31,INK,"satin",6)
	S.box(root,Vector3(0.199,3.414,0),Vector3(0.413,0.22,0.054),"ff9034",0,"lit")

func _little_boat() -> void:
	var pier=S.group(self,POOL)
	sail=S.group(pier)
	if not Part.cache.has("harborShip"):
		var launch=S.group(sail,Vector3(0,0.276,1.263))
		S.ball(launch,Vector3.ZERO,Vector3(0.768,0.204,0.325),IVORY,"satin",10)
		S.box(launch,Vector3(0,0.101,0),Vector3(0.29,0.166,0.235),"eb5345")
		S.box(launch,Vector3(0,0.206,0),Vector3(0.359,0.058,0.251),IVORY)
	Part.join(sail,"harborShip")
	lantern=S.group(pier,Vector3.UP*(0.286+BEACON*1.584))
	for x in [-1,1]:
		S.bar(lantern,Vector3(0,0,0.28*x),Vector3(0,0,0.479*x),0.214,INK,"satin",10)
		S.bar(lantern,Vector3(0,0,0.479*x),Vector3(0,0,0.511*x),0.16,"ffdd76","neon",10)
	Part.join(lantern,"beacon")

func _cluster(root: Node3D) -> void:
	# Processor blocks at different heights under a scanning dish.
	S.box(root,Vector3.UP*0.057,Vector3(2.032,0.141,2.892),INK,0.061)
	for j in 3:
		var h=[2.322,1.688,1.023][j]
		var x=[-0.398,0.421,-0.312][j]
		var z=[-0.661,0.258,0.942][j]
		S.box(root,Vector3(x,h/2,z),Vector3(0.887,h,0.772),"1b4b62",0.072,"glass")
		for k in 3+j:
			var y=(k+1)*(h-0.12)/(4+j)
			S.box(root,Vector3(x,y,z),Vector3(0.906,0.063,0.803),"33dfb2" if k%2==0 else "62afa7",0,"lit")
		S.box(root,Vector3(x,h,z),Vector3(0.964,0.15,0.876),"32ccb4",0.05)
		S.box(root,Vector3(x,h+0.094,z),Vector3(0.648,0.057,0.584),INK)
		if j>0:S.box(root,Vector3(x,h+0.168,z),Vector3(0.381,0.111,0.345),"90fff5",0,"lit")
	S.drum(root,Vector3(-0.398,2.505,-0.661),0.208,0.069,0.452,IVORY,"satin",10)

func _sweep() -> void:
	mast=S.group(self,SWAMP+Vector3(-0.398,2.686,-0.661))
	var dish=S.group(mast)
	dish.rotation.x=1.32
	S.drum(dish,Vector3.ZERO,0.169,0.675,0.318,"d1eff1","satin",16)
	S.drum(dish,Vector3.UP*0.169,0.576,0.56,0.024,"49a4af","satin",16)
	S.drum(dish,Vector3.UP*0.29,0.046,0.046,0.578,IVORY,"satin",7)
	S.ball(dish,Vector3.UP*0.566,Vector3.ONE*0.202,"38ffe3","neon",8)
	Part.join(mast,"siliconDish")


func _midway(root: Node3D) -> void:
	var stand=S.group(root)
	stand.rotation.y=YAW
	S.box(stand,Vector3.UP*0.135,Vector3(2.48,0.253,1.346),"dc2868",0.122)
	S.box(stand,Vector3.UP*0.262,Vector3(2.508,0.091,1.338),IVORY)
	for x in [-1,1]:
		for z in [-1,1]:
			S.bar(stand,Vector3(x*0.87,0.226,z*0.469),HUB+Vector3.BACK*z*0.155,0.092,
				"ffbb27" if z>0 else "8d2446","gold",8)
		var size=0.767 if x>0 else 0.628
		var top=Vector3(x*0.816,0,1.043)
		S.drum(stand,top+Vector3.UP*0.29,0.53*size,0.526*size,0.581,IVORY,"satin",10)
		S.box(stand,top+Vector3(0,0.29,0.461*size),Vector3(0.319,0.569,0.123),"ab1e58")
		Sites.tent(stand,top+Vector3.UP*0.567,size)
	S.bar(stand,HUB-Vector3.BACK*0.244,HUB+Vector3.BACK*0.204,0.193,INK,"satin",10)

func _gondolas() -> void:
	var rail=S.group(self,PARK+HUB)
	rail.rotation=Vector3(-0.36,YAW,0)
	spokes=S.group(rail)
	if not Part.cache.has("midwayWheel"):
		S.ring(spokes,Vector3.ZERO,RIM,0.096,"e9396d","lit",32).rotation.x=PI/2
		S.ring(spokes,Vector3.BACK*0.028,RIM-0.131,0.043,IVORY,"lit",32).rotation.x=PI/2
		for i in SEATS:
			var axis=Vector3.UP.rotated(Vector3.BACK,i*TAU/SEATS)
			S.bar(spokes,Vector3.ZERO,axis*RIM,0.05,"df3946","satin",6)
			var corner=axis.rotated(Vector3.BACK,PI/SEATS)*RIM
			S.ball(spokes,corner+Vector3.BACK*0.076,Vector3.ONE*0.125,"ffda76","neon",8)
		S.bar(spokes,Vector3.ZERO,Vector3.BACK*0.289,0.393,"d72a58","satin",12)
		Sites.star(spokes,Vector3.BACK*0.349,0.361).rotation.x=0
	Part.join(spokes,"midwayWheel")
	if not Part.cache.has("gondola"):
		var pod=Node3D.new()
		S.box(pod,Vector3.DOWN*0.091,Vector3(0.401,0.241,0.308),"ffbf2e",0.062)
		S.box(pod,Vector3.UP*0.044,Vector3(0.289,0.169,0.241),INK)
		S.box(pod,Vector3.UP*0.144,Vector3(0.392,0.088,0.287),IVORY)
		Part.join(pod,"gondola")
		pod.free()
	cars=MultiMesh.new()
	cars.transform_format=MultiMesh.TRANSFORM_3D
	cars.mesh=Part.cache.gondola
	cars.instance_count=SEATS
	var coaches=MultiMeshInstance3D.new()
	coaches.multimesh=cars
	coaches.material_override=Part.material
	rail.add_child(coaches)

func _theater(root: Node3D) -> void:
	# Deco fan, gilded marquee and a very short red carpet.
	S.box(root,Vector3(0,0.986,-0.267),Vector3(3.54,1.957,1.906),"522582",0.127)
	for i in 3:
		S.box(root,Vector3(0,0.074+i*0.128,1.233-i*0.24),Vector3(2.893-i*0.229,0.152,0.519),IVORY)
		S.box(root,Vector3(0,0.096+i*0.128,1.267-i*0.24),Vector3(1.276,0.157,0.529),"cc284c")
		S.box(root,Vector3(0,2.091+0.364*i,-0.138),Vector3(3.546-0.696*i,0.448,1.865-0.333*i),
			"9d52c2",0.061)
		S.box(root,Vector3(0,2.278+0.364*i,-0.128),Vector3(3.626-0.696*i,0.091,1.892-0.333*i),S.GOLD,0,"gold")
	for side in [-1,1]:
		S.box(root,Vector3(0.407*side,0.939,0.718),Vector3(0.74,1.166,0.124),INK)
		S.box(root,Vector3(0.072*side,0.939,0.79),Vector3(0.07,1.134,0.107),S.GOLD,0,"gold")
		for i in 3:
			var h=2.691-i*0.376
			var x=(0.951+i*0.299)*side
			S.drum(root,Vector3(x,h/2,0.68),0.171,0.17,h,"a83fbf","satin",8)
			S.drum(root,Vector3(x,h*0.5,0.795),0.044,0.052,h+0.142,"ffe877","lit",6)
	S.box(root,Vector3(0,1.524,0.923),Vector3(2.563,0.392,1.113),"f06d32",0.073)
	S.box(root,Vector3(0,1.555,1.471),Vector3(2.492,0.28,0.097),"61143d")
	for k in 9:
		S.ball(root,Vector3((k-4)*0.282,1.574,1.552),Vector3.ONE*0.127,"ffe9a7","neon",8)
	S.box(root,Vector3(0,3.258,0.252),Vector3(0.947,1.032,0.418),"512283",0.065)
	Sites.star(root,Vector3(0,3.868,0.739),0.873)

func _refinery(root: Node3D) -> void:
	# Riveted tanks and colour-coded chimneys behind the counterweight.
	S.box(root,Vector3.UP*0.071,Vector3(3.642,0.135,2.995),"4c7389",0.063)
	for k in 2:
		var x=-1.326+0.747*k
		var top=3.947-1.064*k
		S.drum(root,Vector3(x,top*0.5,-0.858),0.37,0.239,top,IVORY,"satin",10)
		S.drum(root,Vector3(x,0.456,-0.858),0.437,0.41,0.901,INK,"satin",10)
		for i in 2:
			S.drum(root,Vector3(x,top-0.302-0.628*i,-0.858),0.295,0.291,0.308,"ed4a37","satin",10)
		S.drum(root,Vector3(x,top,-0.858),0.278,0.276,0.118,INK,"satin",10)
		var p=Vector3(0.324+0.982*k,0,-0.753)
		var h=1.927-0.586*k
		S.drum(root,p+Vector3.UP*(h/2),0.472,0.472,h,"a9d0d9","satin",12)
		S.drum(root,p+Vector3.UP*h,0.475,0.115,0.284,"e7edde","satin",12)
		for i in 3:
			S.drum(root,p+Vector3.UP*(0.299+i*(h-0.424)/2),0.491,0.491,0.082,"256dac","satin",12)
	for dir in [-1,1]:
		for side in [-1,1]:
			S.bar(root,Vector3(0.718*dir,0.13,SHAFT.z+0.388*side),SHAFT+Vector3.BACK*0.219*side,
				0.093,INK,"satin",6)
		S.box(root,Vector3(0,0.658,SHAFT.z+0.336*dir),Vector3(1.054,0.124,0.099),S.GOLD)
	S.bar(root,SHAFT-Vector3.BACK*0.443,SHAFT+Vector3.BACK*0.442,0.151,S.GOLD,"gold",10)
	S.drum(root,Vector3(1.198,0.528,SHAFT.z),0.262,0.254,0.915,STEEL,"satin",12)
	S.drum(root,Vector3(1.198,0.943,SHAFT.z),0.306,0.306,0.142,"fa7439","satin",12)

func _pump() -> void:
	rocker=S.group(self,SLICK+SHAFT)
	S.box(rocker,Vector3.ZERO,Vector3(2.855,0.221,0.381),"1c4872",0.049)
	S.box(rocker,Vector3(-1.246,-0.129,0),Vector3(0.553,0.633,0.55),"298bd1",0.076)
	S.box(rocker,Vector3(1.27,-0.089,0),Vector3(0.4,0.754,0.503),"fcaa22",0.077)
	S.box(rocker,Vector3(1.377,-0.16,0),Vector3(0.304,0.879,0.574),"ef5822",0.054).rotation.z=-0.186
	Part.join(rocker,"wellBeam")
	drill=S.group(self)
	S.drum(drill,Vector3.DOWN*0.683,0.052,0.052,1.256,IVORY,"satin",6)
	Part.join(drill,"wellDrill")

const SHUTTER=Vector3(0.024,2.317,0.081)
const TILT=-0.512
func _camera(root: Node3D) -> void:
	for side in [-1,1]:
		S.box(root,Vector3(0.569*side,0.674,-0.129),Vector3(0.22,1.62,0.234),INK)
		S.box(root,Vector3(side*0.577,0.458,0),Vector3(1.012,0.953,1.635),"dc6e48",0.073)
		S.box(root,Vector3(side*0.577,0.959,0),Vector3(1.062,0.121,1.732),IVORY)
		for j in 3:
			S.box(root,Vector3(side*(0.252+j*0.285),0.447,0.811),Vector3(0.184,0.51,0.048),INK)
	var n=S.group(root,SHUTTER)
	n.rotation.x=TILT
	S.box(n,Vector3.ZERO,Vector3(2.508,1.556,0.972),"f54825",0.223)
	S.box(n,Vector3(0,0.416,0),Vector3(2.539,0.071,0.983),IVORY,0.032)
	S.box(n,Vector3(-0.488,0.864,0),Vector3(0.965,0.471,0.799),"ff9b2a",0.088)
	S.box(n,Vector3(-0.463,0.866,0.399),Vector3(0.646,0.233,0.089),"fff3c7",0,"neon")
	S.drum(n,Vector3(0.768,0.821,0),0.221,0.218,0.197,INK,"satin",12)
	S.ball(n,Vector3(-0.912,0.119,0.493),Vector3.ONE*0.172,"ffdf37","lit",8)
	S.bar(n,Vector3(0.143,0,0.37),Vector3(0.143,0,0.714),0.675,IVORY,"satin",20)
	S.bar(n,Vector3(0.143,0,0.674),Vector3(0.143,0,0.982),0.561,INK,"satin",20)

func _camera_lens() -> void:
	lens=S.group(self,VANITY+SHUTTER+Vector3(0.143,0,0.952).rotated(Vector3.RIGHT,TILT))
	S.bar(lens,Vector3.ZERO,Vector3.BACK*0.061,0.418,"0cb8e0","lit",20)
	S.ball(lens,Vector3.BACK*0.081,Vector3(0.613,0.613,0.245),"1259a2","glass",14)
	S.ball(lens,Vector3(-0.109,0.114,0.199),Vector3(0.152,0.152,0.086),"baffff","neon",8)
	Part.join(lens,"flashBulb")

func _gardens(root: Node3D) -> void:
	# Conservatory, sales sample and a very conspicuous turbine.
	S.box(root,Vector3.UP*0.139,Vector3(2.174,0.283,2.577),"8fc347",0.103)
	S.box(root,Vector3(0,0.496,-0.237),Vector3(1.899,0.686,1.685),"087575",0.045,"glass")
	S.box(root,Vector3(0,0.844,-0.237),Vector3(2.039,0.133,1.797),IVORY,0.059)
	S.ball(root,Vector3(0,0.927,-0.237),Vector3(1.846,1.298,1.624),"42c79f","glass",16)
	for side in [-1,1]:
		S.box(root,Vector3(0.816*side,0.544,-0.239),Vector3(0.108,0.652,1.807),IVORY)
		Sites.leaves(root,Vector3(side*0.475,0.261,1.029),0.94 if side>0 else 1.172)
		S.ring(root,Vector3(0,0.893,-0.237),0.847,0.04,"b8ee8e","satin",14).rotation.z=side*0.923
	S.drum(root,Vector3(0,1.574,0),0.162,0.082,1.401,IVORY,"satin",8)
	S.bar(root,WIND-Vector3.BACK*0.531,WIND,0.168,"9ec753","satin",10)

func _wind() -> void:
	rotor=S.group(self,ECO+WIND)
	for k in 3:
		var leaf=S.group(rotor)
		leaf.rotation.z=k*TAU/3.0
		S.drum(leaf,Vector3.UP*0.731,0.158,0.052,1.212,IVORY,"satin",5)
		S.drum(leaf,Vector3.UP*1.178,0.098,0.082,0.13,"43903a","satin",5)
	S.ball(rotor,Vector3.BACK*0.081,Vector3.ONE*0.411,"a5df33","lit",10)
	Part.join(rotor,"greenPower")

func _country_club(root: Node3D) -> void:
	# An old hilltop manor, copper cupola and warm windows.
	S.box(root,Vector3(0,0.158,0.118),Vector3(3.457,0.254,2.414),"ce924e",0.061)
	S.box(root,Vector3(0,0.327,0.118),Vector3(3.264,0.148,2.166),IVORY)
	S.box(root,Vector3(0,0.97,-0.284),Vector3(2.962,1.136,1.664),"d58844")
	for n in 5:
		var x=(n-2)*0.596
		S.box(root,Vector3(x,0.944,0.544),Vector3(0.387,0.971,0.127),INK)
		S.box(root,Vector3(x,1.043,0.618),Vector3(0.218,0.593,0.023),"ffd276",0,"lit")
	for n in 6:
		var x=(n-2.5)*0.571
		S.drum(root,Vector3(x,0.963,0.935),0.137,0.107,1.207,IVORY,"satin",8)
		S.box(root,Vector3(x,1.463,0.935),Vector3.ONE*0.312,"efc886")
	S.box(root,Vector3(0,1.621,-0.022),Vector3(3.39,0.195,2.582),IVORY)
	S.box(root,Vector3(0,1.753,-0.022),Vector3(3.293,0.132,2.423),"4d8272")
	for side in [-1,1]:
		S.box(root,Vector3(0.835*side,2.096,0.936),Vector3(1.922,0.145,0.836),S.GOLD,0,"gold").rotation.z=-side*0.377
	S.drum(root,Vector3(0,2.108,-0.352),0.814,0.784,0.664,IVORY,"satin",12)
	for i in 10:
		var pier=Vector3.BACK.rotated(Vector3.UP,i*TAU/10.0)*0.791
		S.drum(root,pier+Vector3(0,2.108,-0.352),0.074,0.063,0.601,"a06a37","satin",6)
	S.ball(root,Vector3(0,2.307,-0.352),Vector3(1.851,1.858,1.851),"388f82","glass",16)
	S.drum(root,Vector3(0,2.514,-0.352),0.952,0.962,0.139,S.GOLD,"gold",14)
	S.drum(root,Vector3(0,3.314,-0.352),0.143,0.057,0.36,IVORY,"satin",8)
	S.ball(root,Vector3(0,3.476,-0.352),Vector3.ONE*0.222,S.GOLD,"lit",8)
	Sites.star(root,Vector3(0,2.024,1.277),0.278)

func animate(t: float) -> void:
	sail.rotation.y=t*0.459
	lantern.rotation.y=-t*0.681
	mast.rotation.y=sin(t*0.349)*0.881+0.238
	lens.basis=Basis(Vector3.RIGHT,TILT)*Basis(Vector3.BACK,sin(t*0.82)*0.87)
	rotor.basis=Basis.from_euler(Vector3(-0.216,0.176,0))*Basis(Vector3.BACK,-0.294-t*0.978)
	var crank=0.321*sin(t*1.469-0.386)
	rocker.rotation.z=crank
	drill.position=SLICK+SHAFT+Vector3(1.198,0,0).rotated(Vector3.BACK,crank)
	var angle=t*0.244
	spokes.rotation.z=angle
	for j in SEATS:
		var p=(Vector3.UP*RIM).rotated(Vector3.BACK,j*TAU/SEATS+angle)
		cars.set_instance_transform(j,Transform3D(Basis.IDENTITY,p+Vector3.BACK*0.146))
