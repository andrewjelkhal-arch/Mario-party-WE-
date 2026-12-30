extends Node3D
## Overhead armored-car derby. The continuous road is derived from the very
## same ellipse and outward normals as the authoritative driving simulation.
const S=preload("res://view/sculpt.gd")
const MeshPart=preload("res://view/rigid_mesh.gd")
const L=preload("res://view/light.gd")
const City=preload("res://view/city.gd")
const Roadblock=preload("res://view/roadblock.gd")
const Road=preload("res://arenas/ride.gd")
const C=preload("res://core/config.gd")
const FX=preload("res://view/particles.gd")
const W=Road.HALF_ROAD
const CAM=Vector3(0,32.0,16.4)
static var frond: ArrayMesh
var world: WorldEnvironment
var water: ShaderMaterial
var express=false
var camera: Camera3D
var cars=[]
var local=[]
var obstacles=[]
var shots=[]
var pads=[]
var tokens=[]
var reduced=false
var sparks=FX.new()
var treads=null
var last_event=-1.0
var audience=preload("res://view/grandstand.gd").new()
var focus=Vector3.ZERO
var shake=0.0
var rng=RandomNumberGenerator.new()

static func v(p: Vector2,height: float=0) -> Vector3:
	return Vector3(p.x,height,p.y)

static func yaw(direction: Vector2) -> float:
	return atan2(-direction.y,direction.x)

func build(s: Dictionary,shadows: bool=true) -> void:
	world=L.studio(self,"101e33",true,shadows)
	var env=world.environment
	env.ambient_light_energy=0.43
	env.ambient_light_color=Color("babcff")
	env.tonemap_white=2.48
	env.adjustment_saturation=1.23
	express=s.arena.get("special",false)
	if express:
		env.ambient_light_color=Color("e6bcff")
		env.ambient_light_energy=0.50
		for child in get_children():
			if child is DirectionalLight3D and child.name=="RimLight":
				child.light_color=Color("ff7144")
	camera=L.camera(self,CAM,Vector3(0,0,0.43),22.86)
	rng.seed=5433
	# Merge the static pieces before entering the world. Only the surviving
	# instances need to register with the renderer.
	var static_set=Node3D.new()
	_environment(static_set)
	_road(static_set)
	if express:
		for i in Road.GATES_PER_LAP:
			_gold_gate(static_set,s.arena,i)
	S.batch(static_set)
	add_child(static_set)
	for pos in s.arena.pads:
		var pad=S.group(self,v(pos,0.046))
		pad.rotation.y=yaw(Road.tangent(Road.nearest(pos,atan2(pos.x/Road.AXIS.x,pos.y/Road.AXIS.y))))
		if not MeshPart.cache.has("turbo-pad"):
			S.box(pad,Vector3.ZERO,Vector3(2.12,0.055,1.87),"097469",0.027)
			for k in 3:
				for sign_dir in [-1,1]:
					S.box(pad,Vector3((k-1)*0.567,0.04,0.345*sign_dir),Vector3(0.185,0.044,0.981),"6affa4",0,"neon").rotation.y=-sign_dir*0.548
		MeshPart.join(pad,"turbo-pad")
		pads.append(pad)
	for item in s.arena.props:
		var object=Roadblock.new()
		add_child(object)
		object.setup(item)
		obstacles.append(object)
	for car in s.arena.cars:
		cars.append(car_model(self,car))
	for i in 48:
		var shot=S.group(self)
		if not MeshPart.cache.has("speedway-tracer"):
			S.ball(shot,Vector3.ZERO,Vector3(0.414,0.314,0.314),"ffef82","neon",12)
			S.ball(shot,Vector3(-0.37,0,0),Vector3(0.648,0.209,0.209),"ff982d","lit",8)
		MeshPart.join(shot,"speedway-tracer")
		shot.visible=false
		shots.append(shot)
	add_child(sparks)
	sparks.setup(96)
	quality(shadows)

func quality(high: bool) -> void:
	if not high and treads!=null:
		treads.free()
		treads=null
		for car in cars:car.erase("axle")
	elif high and treads==null:
		treads=preload("res://view/treads.gd").new()
		add_child(treads)

func _environment(root: Node3D) -> void:
	var sea=City.water(self,-1.41)
	water=sea.material_override
	water.set_shader_parameter("circuit",1.0)
	if express:water.set_shader_parameter("dusk",0.93)
	_breakwater(root)
	for k in 44:
		var t=TAU*k/44
		var p=v(Road.point(t,W+1.12))
		p.y=-0.8
		var bed=S.group(root,p)
		bed.rotation.y=yaw(Road.tangent(t))
		S.box(bed,Vector3(0,0.517,1.131),Vector3(0.851,0.077,0.064),"ffa147" if express else "82e4e0",0.0,"lit")
		# Keep foliage and floodlights behind the outer guardrail in both
		# the overhead and the lower, traveling replay camera.
		var near_edge=Road.normal(t).y>0.05
		if k%4==1:
			_flood(bed,Vector3(0,0.6,0.95 if near_edge else 0.5),0.78 if near_edge else 1.0)
		elif k%2==0:
			var scale_tree=0.64+k%3*0.054 if near_edge else 1.01+k%3*0.16
			_palm(bed,Vector3(0,0.533,0.97 if near_edge else 0.62),scale_tree)
	audience.stands(root,express)
	# Keep the infield inside the inner barrier. Its painted edge
	# follows the same ellipse that stops a gunner's shot.
	var island=S.group(root)
	island.scale=Vector3(Road.PIT.x,1.0,Road.PIT.y)
	S.drum(island,Vector3.DOWN*0.692,1.055,1.055,1.308,"1e475a","satin",96)
	S.drum(island,Vector3.DOWN*0.042,1.012,1.012,0.102,"e5d385","lit",96)
	S.drum(island,Vector3.DOWN*0.025,0.977,0.977,0.098,"228980" if not express else "41345e","satin",96)
	for side in [-1,1]:
		for k in range(3):
			var z=0.0 if k==2 else 0.27
			var building=City.tower(root,Vector3((4.13+k*1.529)*side,0.05,z),[5,3,2][k],
				["308c95","635b8a","d37555"][k],k+2,1.14)
			building.rotation.y=-side*0.106
			_palm(root,Vector3((3.56+k*1.877)*side,0.06,1.022 if k==2 else 1.531),0.49 if k==2 else 0.767)

	S.box(root,Vector3(0,0.174,0),Vector3(6.338,0.485,3.768),"0b192c",0.198)
	S.box(root,Vector3(0,0.432,0),Vector3(6.046,0.074,3.475),"f98f47",0.033,"lit")
	S.box(root,Vector3(0,0.486,0),Vector3(5.936,0.058,3.362),"12203b",0.026)
	S.text3(root,"EXPRESS" if express else "BULLION",Vector3(0,0.553,-0.361),1.15,"ffe8c2").rotation.x=-PI/2
	S.text3(root,"H I T    T H E    G A T E S" if express else "B A Y   •   S P E E D W A Y",Vector3(0,0.555,0.844),0.347,"62f6df").rotation.x=-PI/2
	for k in 7:
		for side in [-1,1]:
			S.box(root,Vector3((k-3)*0.807,0.526,side*1.377),Vector3(0.392,0.032,0.083),"ea5250",0.0,"lit")

func _breakwater(root: Node3D) -> void:
	var edge=W+2.426
	_ribbon(root,W+0.38,edge,-0.284,"27354e")
	_ribbon(root,edge-0.099,edge,-0.278,"546579")
	var skin=SurfaceTool.new()
	skin.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 172:
		var a=TAU*k/172
		var b=TAU*(k+1)/172
		var start=v(Road.point(a,edge),-0.277)
		var end=v(Road.point(b,edge),-0.277)
		var drop=Vector3.DOWN*1.41
		for p in [start,start+drop,end,end,start+drop,end+drop]:
			skin.set_normal(v(Road.normal((a+b)*0.5)))
			skin.add_vertex(p)
	var wall=S.item(root,skin.commit(),Vector3.ZERO,"152140")
	wall.material_override=wall.material_override.duplicate()
	wall.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED

static func _make_frond() -> ArrayMesh:
	# Fold a single leaf along a curved rib. Fine slits at the tips
	# catch the sunset. The underside never faces either camera.
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spine=[Vector3(-0.06,0.038,0),Vector3(0.254,0.171,0.017),Vector3(0.602,0.223,0.048),
		Vector3(0.902,0.129,0.082),Vector3(1.178,-0.06,0.133),Vector3(1.326,-0.399,0.172)]
	var widths=[0.066,0.223,0.27,0.244,0.132,0.007]
	for side in [-1,1]:
		for j in range(1,spine.size()):
			var a=spine[j-1]
			var b=spine[j]
			var c=b+Vector3(0.072*widths[j],-0.52*widths[j],side*widths[j])
			var d=a+Vector3(0.249*widths[j-1],-0.49*widths[j-1],side*widths[j-1])
			var normal=(b-a).cross(d-a).normalized()*(-side)
			for vertex in ([a,b,c,a,c,d] if side==1 else [a,c,b,a,d,c]):
				mesh.set_normal(normal)
				mesh.add_vertex(vertex)
	return mesh.commit()

func _palm(root: Node3D,p: Vector3,sc: float) -> void:
	if not frond:frond=_make_frond()
	var tree=S.group(root,p)
	tree.scale=Vector3.ONE*sc
	var top=Vector3(0.28,2.248,0.12)
	S.bar(tree,Vector3.ZERO,top,0.086,"98664f")
	for i in 7:
		var branch=S.group(tree,top)
		branch.rotation.y=TAU*i/7
		branch.rotation.z=0.24*sin(18.2*i)
		S.item(branch,frond,Vector3.ZERO,["15634c","4b9d51","267e49"][i%3])

func _flood(root: Node3D,p: Vector3,sc: float) -> void:
	var mast=S.group(root,p)
	mast.scale.y=sc
	S.drum(mast,Vector3.UP*1.349,0.097,0.066,2.69,S.INK)
	S.box(mast,Vector3.UP*2.756,Vector3(1.776,0.607,0.303),"1d2432",0.082)
	for n in 4:
		S.box(mast,Vector3((n-1.5)*0.413,2.796,-0.139),Vector3(0.327,0.448,0.139),"ffdd8b",0.039,"neon")
	var bulb=OmniLight3D.new()
	bulb.position=Vector3(0,2.16,-0.75)
	bulb.light_color=Color("fcd291")
	bulb.light_energy=2.16
	bulb.omni_range=5.93
	mast.add_child(bulb)

func _ribbon(root: Node3D,low: float,high: float,y: float,col: String,paved: bool=false) -> void:
	var mesh=SurfaceTool.new()
	mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SAMPLES=176
	for i in SAMPLES:
		var left=float(i)/SAMPLES
		var right=float(i+1)/SAMPLES
		var a=v(Road.point(left*TAU,low),y)
		var b=v(Road.point(left*TAU,high),y)
		var c=v(Road.point(right*TAU,high),y)
		var d=v(Road.point(right*TAU,low),y)
		var verts=[a,c,b,a,d,c]
		for k in 6:
			if paved:mesh.set_uv(Vector2(right if k in [1,4,5] else left,-1 if k in [0,3,4] else 1))
			mesh.set_normal(Vector3.UP)
			mesh.add_vertex(verts[k])
	var n=S.item(root,mesh.commit(),Vector3.ZERO,col)
	if paved:
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://view/asphalt.gdshader")
		mat.set_shader_parameter("paint",Color(col))
		mat.set_shader_parameter("lamps",Color("882627") if express else Color("05657b"))
		n.material_override=mat
	else:
		n.material_override=n.material_override.duplicate()
		n.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED

# Work in metres, since equal steps in ellipse angle bunch up in the bends.
static func dashes(lane: float) -> Array:
	var points=PackedVector2Array([Road.point(0,lane)])
	var meters=PackedFloat32Array([0.0])
	const SAMPLES=320
	for i in SAMPLES:
		var next=Road.point(TAU*(i+1)/SAMPLES,lane)
		meters.append(meters[i]+points[i].distance_to(next))
		points.append(next)
	var count=roundi(meters[SAMPLES]/1.093)
	var result=[]
	var k=0
	for j in count:
		var dist=(j+0.5)*meters[SAMPLES]/count
		while k+1<SAMPLES and meters[k+1]<dist:k+=1
		var weight=inverse_lerp(meters[k],meters[k+1],dist)
		result.append([points[k].lerp(points[k+1],weight),points[k].direction_to(points[k+1])])
	return result

func _road(root: Node3D) -> void:
	_ribbon(root,-W-0.75,W+0.75,-0.12,"172039")
	_ribbon(root,-W,W,0.0,"2c213e" if express else "2d3947",true)
	for dir in [-1,1]:
		_ribbon(root,(W-0.091)*dir,(W-0.024)*dir,0.026,"f6d49f")
		for k in 112:
			var a=Road.point(k*TAU/112,dir*(W+0.153))
			var b=Road.point((k+1)*TAU/112,dir*(W+0.153))
			var col="ffe3b0" if (k/2)%2 else "f85350"
			S.box(root,v((a+b)*0.5,0.102),Vector3(a.distance_to(b)+0.024,0.27,0.354),col,0.0).rotation.y=yaw(b-a)
			if k%7==0:
				S.ball(root,v(a,0.271),Vector3(0.157,0.123,0.157),"ffdc91","neon",8)
		for mark in dashes(dir*0.873):
			S.box(root,v(mark[0],0.014),Vector3(0.514,0.015,0.072),"959eac" if express else "9daca8").rotation.y=yaw(mark[1])
	for x in 3:
		for y in 16:
			S.box(root,v(Road.point(0,(y-7.5)*0.321),0.035)+Vector3.RIGHT*x*0.326,
				Vector3(0.324,0.027,0.324),"f1f8f9" if (x+y)%2 else "17233b")
	for k in 10:
		var angle=(k+0.5)*TAU/10
		var r=S.group(root,v(Road.point(angle,W-0.5),0.042))
		r.rotation.y=yaw(Road.tangent(angle))
		for side in [-1,1]:
			S.box(r,Vector3(0,0.004,side*0.134),Vector3(0.1,0.024,0.412),"ffce63",0,"lit").rotation.y=-side*0.732

static func car_model(parent: Node3D,data: Dictionary) -> Dictionary:
	var root=S.group(parent)
	var hull=S.group(root,Vector3.UP*0.083)
	var tint=C.INK[data.crew[0]]
	var trim=C.INK[data.crew[-1]]
	if not MeshPart.cache.has("hull%s%d"%[tint,int(data.rig)]):
		S.box(hull,Vector3(0,0.303,0),Vector3(1.95,0.521,1.007),S.EBONY,0.172)
		S.box(hull,Vector3(0.039,0.5,0),Vector3(1.896,0.417,1.25),tint,0.147,"satin")
		S.box(hull,Vector3(-0.141,0.75,0),Vector3(1.133,0.384,1.119),"172136",0.12,"glass")
		S.box(hull,Vector3(-0.255,0.954,0),Vector3(0.88,0.139,1.094),tint,0.065)
		S.box(hull,Vector3(0.936,0.434,0),Vector3(0.195,0.247,0.99),"817a92",0.056,"gold")
		for side in [-1,1]:
			S.box(hull,Vector3(0.697,0.703,side*0.21),Vector3(0.564,0.047,0.116),"fff5dc")
			S.box(hull,Vector3(0.908,0.56,side*0.413),Vector3(0.19,0.186,0.26),"fff49d",0.059,"neon")
			S.box(hull,Vector3(-0.87,0.486,side*0.379),Vector3(0.21,0.247,0.213),"ff4b24",0.043,"lit")
			for x in [-1,1]:
				S.drum(hull,Vector3(0.64*x,0.263,side*0.59),0.287,0.287,0.227,"131429","satin",16).rotation.x=PI/2
				S.drum(hull,Vector3(0.64*x,0.263,side*0.708),0.143,0.143,0.032,tint,"gold",12).rotation.x=PI/2
		if data.rig:
			for k in 3:
				S.box(hull,Vector3(-0.421+k*0.16,1.052,0),Vector3(0.09,0.12,0.886),"ffcf45",0.03,"neon")
	if data.rig:
		S.ring(root,Vector3.UP*0.072,1.15,0.032,S.GOLD,"lit",48)
	MeshPart.join(hull,"hull%s%d"%[tint,int(data.rig)])
	S.shade(hull,Vector3(0,-0.03,0),2.22,1.424,0.66)
	var gun=S.group(root,Vector3(0,1.213,0))
	S.drum(gun,Vector3.ZERO,0.364,0.276,0.409,trim,"gold",16)
	var barrel=S.group(gun)
	if not MeshPart.cache.has("barrel"+trim):
		S.bar(barrel,Vector3.ZERO,Vector3(0.824,0,0),0.132,"4d4a62","gold")
		S.bar(barrel,Vector3(0.76,0,0),Vector3(1.018,0,0),0.184,trim,"gold")
		S.ball(barrel,Vector3(1.011,0,0),Vector3(0.039,0.282,0.281),"141828")
	MeshPart.join(barrel,"barrel"+trim)
	var jets=S.group(hull,Vector3(-1.0,0.379,0))
	for side in [-1,1]:
		S.drum(jets,Vector3(-0.673,0,side*0.339),0.161,0.004,1.58,"48fdfc","neon",8).rotation.z=PI/2
	var muzzle=S.group(barrel,Vector3(1.07,0.0,0.0))
	for k in 3:
		var spark=S.ball(muzzle,Vector3.RIGHT*0.21,Vector3(0.75,0.12,0.09),"fff5b3","neon",8)
		spark.rotation.z=(k-1)*1.0
		spark.rotation.x=k*1.07
	muzzle.visible=false
	var wave=S.ring(root,Vector3.UP*0.141,1.0,0.033,trim,"neon")
	var guard=S.ring(root,Vector3.UP*0.138,1.154,0.052,"96eaff","lit",24)
	var aim=S.group(root,Vector3.UP*1.209)
	var dashes=[]
	if data.crew.size()>1:
		for i in 13:
			var piece=S.box(aim,Vector3(1.539+i*0.5,0,0),Vector3(0.305,0.073,0.091),"fff5cd",0,"lit")
			dashes.append(piece)
	var reticle=S.group(aim)
	if not dashes.is_empty():
		S.ring(reticle,Vector3.ZERO,0.521,0.059,S.INK,"flat",24)
		S.ring(reticle,Vector3.UP*0.052,0.521,0.033,"fff5cd","lit",24)
		for i in 4:
			var dir=Vector3.RIGHT.rotated(Vector3.UP,i*PI/2)
			S.box(reticle,dir*0.547,Vector3(0.344,0.075,0.101),trim,0,"lit").rotation.y=i*PI/2
	return {"muzzle":muzzle,"root":root,"hull":hull,"gun":gun,"barrel":barrel,"jets":jets,
		"wave":wave,"shield":guard,"beam":aim,"dots":dashes,"focus":reticle,"init":false,"color":tint,"last":0.0,"recoil":0.0,"exhaust":0.0}

func rewind(a: Dictionary) -> void:
	sparks.rewind()
	if treads:treads.rewind()
	shake=0.0
	last_event=a.event.get("t",-1.0)
	for n in cars:
		n.init=false
		n.recoil=0.0
		n.exhaust=0.04
		n.erase("axle")

func anchor(i: int) -> Vector2:
	if i<0 or i>=cars.size():return Vector2(-1,-1)
	return camera.unproject_position(cars[i].root.position+Vector3.UP*0.6)*Vector2(1600,900)/camera.get_viewport().get_visible_rect().size

func refresh(s: Dictionary,t: float,dt: float) -> void:
	var a=s.arena
	water.set_shader_parameter("tide_scale",0.0 if reduced else 1.0)
	audience.cheer(a,reduced)
	sparks.visible=not reduced
	if treads: treads.fade(dt)
	if not a.event.is_empty() and a.event.t!=last_event:
		last_event=a.event.t
		if not reduced:
			sparks.burst(v(a.event.p,0.626),["fff9d0","fc8131","fb3e31"],19,1.04)
			shake=0.153 if a.event.type=="crash" else 0.058
	for i in cars.size():
		var n=cars[i]
		var c=a.cars[i]
		var target=v(c.p)
		var turn=yaw(c.f)
		var aim=yaw(c.turret)
		var f=1.0 if not n.init else 1.0-exp(-36*dt)
		n.root.position=n.root.position.lerp(target,f)
		if express and not reduced and c.next_gate>n.get("passed",0) and n.init and c.gate_flash>0:
			sparks.burst(target+Vector3.UP*0.63,["ffad36","ffd36c","fff892"],12,0.68)
		n.passed=c.next_gate
		n.hull.rotation.y=lerp_angle(n.hull.rotation.y,turn,f)
		var lateral=c.f.cross(c.v)
		if treads and not reduced:
			treads.mark(n,Vector2(n.root.position.x,n.root.position.z),c.f,lateral)
		# A sudden turn loads the outside wheels. A stunned chassis hops,
		# while the gun stays aligned with the player's aim.
		var hop=0.0 if reduced else 0.21*sin(PI*clampf(c.crash/0.4,0.0,1.0))
		n.hull.position.y=0.075+hop+(0.0 if reduced else absf(sin(t*9.21+i))*0.022)
		var lean=clampf(-lateral*0.031,-0.16,0.16)+sin(t*39)*c.crash*0.68
		n.hull.rotation.x=lerpf(n.hull.rotation.x,lean if not reduced else 0.0,f)
		n.hull.rotation.z=lerpf(n.hull.rotation.z,0.0 if reduced else 0.037*minf(c.boost*7,1.0)-hop*0.48,f)
		n.gun.position.y=1.213+hop
		n.gun.rotation.y=lerp_angle(n.gun.rotation.y,aim,f)
		n.recoil=maxf(0.0,n.recoil-dt)
		if c.gcd>n.last+0.03 and n.init:
			n.recoil=0.12
		n.last=c.gcd
		n.barrel.position.x=-0.179*pow(n.recoil/0.12,2)
		n.muzzle.visible=n.recoil>0.045 and not reduced
		n.muzzle.scale=Vector3.ONE*maxf(0.01,n.recoil/0.12)
		n.wave.visible=c.wave>0
		n.wave.scale=Vector3.ONE*lerpf(Road.PULSE_RADIUS,1.135,c.wave/Road.PULSE_WINDOW)
		n.shield.visible=c.wave>0 or (c.safe>0 and c.crash<=0 and a.t>1.1)
		n.beam.visible=c.gunner in local and c.driver!=c.gunner and c.stun<=0 and s.phase=="live"
		if n.beam.visible:
			n.beam.rotation.y=aim
			var dist=Road.sight(a,c)
			n.focus.position.x=dist
			for dash in n.dots:
				dash.visible=dash.position.x<dist-0.495
		n.jets.visible=c.boost>0
		n.jets.scale.x=1.0 if reduced else 0.93+sin(t*34.5)*0.17
		n.exhaust=maxf(0.0,n.exhaust-dt)
		if c.boost>0 and not reduced and n.exhaust<=0:
			sparks.burst(n.root.position-v(c.f, -0.3),["65ffff",n.color],1,0.33)
			n.exhaust=0.061
		n.init=true
	for i in obstacles.size():obstacles[i].refresh(a.props[i],a.t,reduced)
	for i in shots.size():
		var shot=shots[i]
		shot.visible=i<a.shots.size()
		if shot.visible:
			shot.position=v(a.shots[i].p,1.03)
			shot.rotation.y=yaw(a.shots[i].v)
	shake=0.0 if reduced else maxf(0,shake-dt)
	camera.position=CAM+shake*Vector3(0.43*sin(t*83),cos(t*50)*0.13,0.16)
	sparks.step(dt)

func _gold_gate(parent: Node3D,a: Dictionary,index: int) -> void:
	var angle=Road.gate_angle(index)
	var pad=S.group(parent,v(Road.point(angle,Road.gate_lane(a,index)),0.05))
	pad.rotation.y=yaw(Road.tangent(angle))
	var edge=Road.GATE_HALF
	S.box(pad,Vector3.ZERO,Vector3(1.926,0.048,edge*2),"a24d19",0.022)
	S.box(pad,Vector3(0,0.027,0),Vector3(1.743,0.028,edge*2-0.122),"e48a26")
	for side in [-1,1]:
		for n in range(-1,2):
			S.box(pad,Vector3(n*0.532,0.079,0.343*side),Vector3(0.149,0.062,0.823),"fff28b",0.0,"neon").rotation.y=-side*0.56
		S.box(pad,Vector3(0,0.078,edge*side),Vector3(1.907,0.09,0.113),"ffd045",0.0,"neon")
		var post=S.group(pad,Vector3(0,0,(edge+0.09)*side))
		S.drum(post,Vector3.UP*0.062,0.228,0.187,0.141,S.INK,"satin",8)
		S.drum(post,Vector3.UP*0.459,0.113,0.113,0.817,"ffba25","neon",8)
		S.drum(post,Vector3.UP*0.872,0.135,0.136,0.095,S.INK,"satin",8)
		S.ball(post,Vector3.UP*1.031,Vector3(0.329,0.338,0.329),"ffe686","neon",10)
