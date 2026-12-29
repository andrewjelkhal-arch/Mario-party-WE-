extends Node3D
## A single miner's camera. The mine scrolls past a stationary camera to keep
## precision and vertex counts independent of the depth of the route.
const S=preload("res://view/sculpt.gd")
const MeshPart=preload("res://view/rigid_mesh.gd")
const L=preload("res://view/light.gd")
const Mine=preload("res://arenas/mine.gd")
const Particles=preload("res://view/particles.gd")
const GROUND=["48394c","503d56","372e46","583e53"]
const WALLS=["3b3156","443264","37365f","40365a","443761"]
const TEXTURES=["786a78","945943","d4924f","477388","4782a1","865086","934674","e7a629"]
const GEMS=["91fbf2","3defdc","50acc3","b07eef"]
const PLANK="925336"
const BAND="425063"
const DEPTH=Mine.STRIDE
const SPAN=Mine.WIDTH
# Each camera descends through its own mineral seams. None of the lighting
# choices change the number or the cost of a block.
const MIST=[Color("404175"),Color("117c93"),Color("b64134"),Color("14a577")]
const HUE=[Color("9ac4dd"),Color("69f8fb"),Color("ffb579"),Color("85ffda")]
const KEY=[Color("ffcb77"),Color("80ffff"),Color("ff9745"),Color("c6ffe9")]
const LAMPS=[Color("ff9737"),Color("2cdbff"),Color("ff5926"),Color("00ff9f")]
var env: Environment
var key_light: OmniLight3D
var rim_light: DirectionalLight3D
var camera: Camera3D
var terrain: Node3D
var ore=[]
var medallion: Node3D
var passages=[]
var tool: Node3D
# The camera looks down -Z. Keep all tool geometry below the lane labels
# even in the narrow, two-panel view. The angle is measured in camera space.
const PICK_SLOPE=0.184
var tool_bounds=PackedVector3Array()
var token: Node3D
var warning: Node3D
var hazard: Node3D
var dust=Particles.new()
var sparkles=MultiMesh.new()
var fleck_sizes=[]
var lamps=[]
var rng=RandomNumberGenerator.new()
var last_hit=-1.0
var last_rock=-1
var last_stun=false
var marker: MeshInstance3D
var lane: Node3D
var damp_z=-1.0
var damp_x=1.0
var flash: OmniLight3D
var lowered=false
var target=Vector2.ZERO
var reduced=false
var cross=[Vector2.ZERO,Vector2.ZERO,Vector2.ZERO]

func setup(aspect: float,quarter: bool=false) -> void:
	rng.seed=9527
	env=L.studio(self,"122841",true,false).environment
	rim_light=$RimLight
	env.ambient_light_color=Color("9ac4dd")
	env.ambient_light_energy=0.41
	env.tonemap_white=2.33
	env.tonemap_exposure=0.78
	env.adjustment_contrast=1.13
	env.adjustment_saturation=1.12
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=7.72
	env.fog_depth_end=25.0
	env.fog_light_color=Color("404175")
	env.fog_density=0.99
	env.fog_depth_curve=0.75
	camera=L.camera(self,Vector3(0,1.87,5.56),Vector3(0,1.45,0))
	# A four-up feed still needs space for the clock and progress.
	# Keep the crest of each lane below the overlaid selection arrow.
	if quarter:camera.rotation.x+=0.054
	camera.keep_aspect=Camera3D.KEEP_WIDTH
	camera.fov=111.0 if aspect>2.0 else (92.8 if aspect<1.1 else 91.0)
	terrain=S.group(self)
	_carve()
	_badge()
	for j in 4:
		for k in 3:
			ore.append(_vein(j==0))
	for k in 3:
		var way=S.group(self)
		var go=S.group(way)
		for sign_x in [-1,1]:
			for n in 2:
				S.box(go,Vector3(0.454*sign_x,0.129,1.064-n*0.568),Vector3(1.04,0.074,0.204),"48ffbf",0.038,"neon").rotation.y=-sign_x*0.506
		S.box(go,Vector3(0,1.527,0.44),Vector3(1.574,0.89,0.189),"083f40",0.149)
		MeshPart.join(go,"open_lane")
		var free=S.text3(go,"GO",Vector3(0,1.53,0.549),0.67,"78ffcf",4)
		free.no_depth_test=true
		var stop=S.group(way)
		S.box(stop,Vector3(0,1.527,0.44),Vector3(1.574,0.89,0.189),"4a0e26",0.149)
		var risk=S.text3(stop,"!",Vector3(0,1.53,0.549),0.73,"ff795a",4)
		risk.no_depth_test=true
		passages.append({"node":way,"safe":go,"danger":stop})
	tool=S.group(camera)
	_pickaxe()
	tool.scale=Vector3.ONE*0.88
	for part in tool.get_children():
		var bounds=part.get_aabb()
		for corner in 8:
			tool_bounds.append(part.transform*bounds.get_endpoint(corner))
	MeshPart.join(tool,"pickaxe")
	lane=S.group(self)
	for side in [-1,1]:
		S.box(lane,Vector3(side*1.019,0.087,2.042),Vector3(0.085,0.033,3.73),"ffc046",0,"neon")
	for k in 3:
		for side in [-1,1]:
			S.box(lane,Vector3(side*0.296,0.147,k*0.501+1.266),Vector3(0.702,0.042,0.152),"ffe97f",0,"lit").rotation.y=-side*0.474
	MeshPart.join(lane,"lane")
	flash=_point(self,Vector3(0,2,2),5,"ffa337",0)
	key_light=_point(self,Vector3(0,3,3.2),7.4,"ffcb77",1.45)
	key_light.omni_attenuation=0.9
	hazard=S.group(self)
	for edge in [-1,1]:
		S.box(hazard,Vector3(edge*0.83,0.091,1.92),Vector3(0.106,0.052,3.8),"f63530",0.0,"neon")
		S.box(hazard,Vector3(0,0.106,1.74),Vector3(1.23,0.046,0.18),"ff4528",0.0,"neon").rotation.y=0.71*edge
	for j in 5:
		S.box(hazard,Vector3((j-2)*0.32,0.098,3.117),Vector3(0.17,0.05,0.42),"f92228" if j%2==0 else "ffcd54",0.0,"lit").rotation.y=0.52
	MeshPart.join(hazard,"collapse_warning")
	warning=S.group(self)
	for k in 10:
		var rock=S.drum(warning,Vector3(0,0,0),0.41,0.26,0.62,WALLS[k%5],"satin",6)
		rock.rotation=Vector3(k*1.6,k*2.54,k*0.765)
	token=S.group(self)
	_cut_gem()
	_point(token,Vector3.UP,5.6,"44ffde",2.56)
	add_child(dust)
	dust.setup(42)
	dust.filter=_clear_signs
	var mote=S.ball(self,Vector3.ZERO,Vector3.ONE,"fabe87","lit",6)
	sparkles.mesh=mote.mesh
	sparkles.transform_format=MultiMesh.TRANSFORM_3D
	sparkles.instance_count=60
	var cloud=MultiMeshInstance3D.new()
	cloud.multimesh=sparkles
	cloud.material_override=mote.material_override
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mote.free()
	add_child(cloud)
	for k in sparkles.instance_count:fleck_sizes.append(Basis.from_scale(Vector3.ONE*rng.randf_range(0.016,0.063)))

func _strata(z: float) -> void:
	var layer=0 if z<20 else (1 if z<33 else 2)
	var f=smoothstep([8.0,22.0,34.0][layer],[14.0,28.0,38.0][layer],z)
	env.fog_light_color=MIST[layer].lerp(MIST[layer+1],f)
	env.ambient_light_color=HUE[layer].lerp(HUE[layer+1],f)
	key_light.light_color=KEY[layer].lerp(KEY[layer+1],f)
	rim_light.light_color=env.fog_light_color.lightened(0.23)
	var glow=LAMPS[layer].lerp(LAMPS[layer+1],f)
	for lamp in lamps:lamp.light_color=glow

func _cut_gem() -> void:
	# Offset the smaller top ring half a face from the girdle. Solid colors
	# keep even the smallest facets legible in split-screen and on WebGL.
	var facets=SurfaceTool.new()
	facets.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 9:
		var angle=TAU*j/9
		var start=Vector3.BACK.rotated(Vector3.UP,angle)*1.19+Vector3.UP*0.13
		var end=Vector3.BACK.rotated(Vector3.UP,angle+TAU/9)*1.19+Vector3.UP*0.13
		var low=Vector3.BACK.rotated(Vector3.UP,angle-PI/9)*0.59+Vector3.UP*0.62
		var high=Vector3.BACK.rotated(Vector3.UP,angle+PI/9)*0.59+Vector3.UP*0.62
		_facet(facets,start,end,Vector3.DOWN*1.16,["00c4a2","00facc","00879c"][j%3])
		_facet(facets,end,start,high,["32fcd2","baffef","59ffdb"][j%3])
		_facet(facets,start,low,high,"ecffdc" if j%3==1 else "15dca1")
		_facet(facets,low,Vector3.UP*0.62,high,"cbffee")
		S.bar(token,Vector3.DOWN*1.16,start,0.016,"ddfffc","lit",6)
		S.bar(token,start,end,0.017,"90ffee","lit",6)
	var mesh=MeshInstance3D.new()
	mesh.mesh=facets.commit()
	var mat=S.paint("ffffff","flat").duplicate()
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	mesh.material_override=mat
	token.add_child(mesh)

func _facet(facets: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,hex: String) -> void:
	facets.set_color(Color(hex))
	for point in [a,b,c]:facets.add_vertex(point)

func _point(parent: Node3D,pos: Vector3,radius: float,color: String,power: float) -> OmniLight3D:
	var n=OmniLight3D.new()
	n.position=pos
	n.omni_range=radius
	n.light_color=Color(color)
	n.light_energy=power
	parent.add_child(n)
	return n

func _carve() -> void:
	for row in range(-2,9):
		var z=-row*DEPTH
		var group=S.group(terrain,Vector3(0,0,z))
		S.box(group,Vector3(0,-0.29,0),Vector3(13.08,0.458,DEPTH+0.065),GROUND[posmod(row,4)])
		for j in [-1,0,1]:
			for k in 3:
				S.box(group,Vector3(j*SPAN,-0.004,1.27-k*1.225),Vector3(1.72,0.125,0.363),
					"734535" if k%2 else "6c4639",0.021)
			for side in [-1,1]:
				S.box(group,Vector3(j*SPAN+side*0.6,0.054,0),Vector3(0.098,0.123,DEPTH+0.025),BAND,0.0,"gold")
		for j in range(-3,4):
			var x=j*1.716
			var p=Vector3(x,6.61-0.106*x*x,0)
			var top=S.box(group,p,Vector3(2.85,1.817,DEPTH*1.32),WALLS[rng.randi_range(0,4)],0.17)
			top.rotation.z=-j*0.247+rng.randf_range(-0.23,0.21)
			top.rotation.y=rng.randf_range(-0.17,0.17)
		for dir in [-1,1]:
			S.box(group,Vector3(4.93*dir,2.5,0),Vector3(0.463,5.0,DEPTH+0.21),"27253b")
			for j in 4:
				var p=Vector3((5.278+rng.randf_range(-0.016,0.30))*dir,j*1.33+0.447,rng.randf_range(-0.2,0.2))
				var rock=S.drum(group,p,1.396,0.963,2.643,WALLS[rng.randi_range(0,4)],"satin",6)
				rock.scale.z*=1.80
				rock.rotation=Vector3(rng.randf_range(-0.35,0.29),rng.randf_range(-0.45,0.45),rng.randf_range(-0.38,0.39))
			for j in 5:
				var pos=Vector3(dir*rng.randf_range(3.81,4.294),rng.randf_range(0.027,0.284),rng.randf_range(-1.65,1.65))
				var size=rng.randf_range(0.38,0.98)
				S.drum(group,pos,size*0.611,size*0.467,size,WALLS[j],"satin",7).rotation.z=rng.randf_range(-1.0,1.0)
			if (row*dir+dir)%3==1 or posmod(row,3)==0:
				for j in 5:
					var gem=S.group(group,Vector3(3.87*dir+rng.randf_range(-0.29,0.27),0.14,-0.755+j*0.287))
					gem.scale=Vector3.ONE*rng.randf_range(0.424,0.947)
					gem.rotation=Vector3(rng.randf_range(-0.32,0.37),0,dir*rng.randf_range(0,0.49))
					S.drum(gem,Vector3.UP*0.71,0.223,0.214,1.42,GEMS[j%4],"lit",5)
					S.drum(gem,Vector3.UP*1.61,0.214,0.001,0.39,"97fff9","lit",5)
			if row%2==0:
				var x=dir*4.133
				S.box(group,Vector3(x,2.4,0),Vector3(0.407,5.034,0.407),PLANK,0.049)
				for y in [0.501,3.33,4.31]:
					S.box(group,Vector3(x,y,0),Vector3(0.455,0.243,0.464),BAND,0.042,"gold")
				S.box(group,Vector3(x-dir*0.678,4.08,0),Vector3(0.337,2.369,0.343),PLANK,0.045).rotation.z=dir*0.80
				var light=S.group(group,Vector3(x-dir*0.346,3.37,0.3))
				S.drum(light,Vector3.ZERO,0.159,0.142,0.433,"ffba55","neon",12)
				for y in [-1,1]:
					S.drum(light,Vector3.UP*y*0.26,0.204,0.218,0.122,"3f2a39","gold",12)
				if row<5:
					lamps.append(_point(light,Vector3(-dir*0.3,0,0),3.947,"ff9737",3.21))
			else:
				S.bar(group,Vector3(4.3*dir,4.299,DEPTH*0.5),Vector3(3.215*dir,3.489,-DEPTH*0.5),0.076,"161426")
		if row%2==0:
			S.box(group,Vector3(0,4.85,0),Vector3(9.4,0.38,0.467),PLANK,0.045)
			S.box(group,Vector3(0,4.862,0.259),Vector3(9.39,0.076,0.028),"57382f")
	S.batch(terrain)

func _vein(front: bool) -> Dictionary:
	var base=S.group(self)
	var stones=S.group(base)
	for j in 6:
		var x=j%2
		var y=j/2
		var slab=S.box(stones,Vector3((x-0.5)*1.172,y*0.949+0.518,0),Vector3(1.169,0.929,1.054),TEXTURES[2],0.127)
		slab.rotation.z=sin(j*14.69)*0.031
	S.batch(stones)
	var slabs=stones.get_child(0).multimesh
	var ore_seams=S.group(base)
	for side in [-1,1]:
		S.box(ore_seams,Vector3(side*0.85,1.87,0.525),Vector3(0.097,0.995,0.09),"ffca62",0.034,"gold").rotation.z=-side*0.31
		S.box(ore_seams,Vector3(side*0.855,0.917,0.525),Vector3(0.086,0.972,0.09),"e09349",0.034,"gold").rotation.z=side*0.31
	MeshPart.join(ore_seams,"gold_seams")
	var shell=S.box(base,Vector3(0,1.479,0.559),Vector3(1.33,1.139,0.286),"21223a",0.14)
	var amount=S.text3(base,"3",Vector3(0,1.522,0.715),0.845,"fff0c8",4)
	# Never let flying rock chips erase a hit count. Only the front
	# wall has a label, including when seen through the vault doors.
	amount.no_depth_test=front
	var holder=S.group(base)
	for side in [1,-1]:
		S.box(holder,Vector3(0,1.46+side*1.129,0.549),Vector3(2.26,0.263,0.108),"ffbf32",0.043)
		for k in 7:
			S.box(holder,Vector3((k-3)*0.311,1.46+side*1.129,0.616),Vector3(0.136,0.267,0.043),S.INK).rotation.z=0.424
	MeshPart.join(holder,"warning_stripes")
	var bar=S.box(base,Vector3(0,0.658,0.598),Vector3(1.218,0.087,0.062),"ffe3a1",0.02,"lit")
	# A more distant wall seen through an opening must not look actionable.
	shell.visible=front
	amount.visible=front
	bar.visible=front
	return {"base":base,"blocks":slabs,"bars":holder,"amount":amount,"hp":bar,"shell":shell,"key":-1}

func _pickaxe() -> void:
	S.box(tool,Vector3(0.545,-0.589,0.16),Vector3(0.348,0.848,0.352),"215181",0.082).rotation.z=0.684
	S.drum(tool,Vector3(0.143,-0.103,0.079),0.183,0.184,0.122,"ffe9c7").rotation.z=0.74
	S.drum(tool,Vector3(0,-0.451,0),0.079,0.081,0.047,"c18132","gold",12)
	tool.rotation.y=-0.211
	S.drum(tool,Vector3(0,0.16,0),0.067,0.058,1.155,"9e5222","satin",16)
	S.drum(tool,Vector3(0,-0.082,0),0.079,0.077,0.364,"3a2931","cloth",16)
	S.box(tool,Vector3(0,0.725,0),Vector3(0.32,0.234,0.201),S.GOLD,0.045,"gold")
	for side in [-1,1]:
		var end=S.drum(tool,Vector3(0.345*side,0.654,0),0.122,0.018,0.562,"91acbf","gold",7)
		end.rotation.z=-side*1.892
		S.drum(tool,Vector3(0,0.617+side*0.132,0),0.073,0.073,0.076,S.BRASS,"gold")
	S.ball(tool,Vector3(0.055,0.014,-0.023),Vector3(0.32,0.283,0.314),"472635")
	S.ball(tool,Vector3(-0.053,0.042,0.069),Vector3(0.138,0.124,0.142),"9d582c")
	S.box(tool,Vector3(0.215,-0.188,0.091),Vector3(0.36,0.42,0.313),"28628c",0.05).rotation.z=0.78

func sync(s: Dictionary, i: int, t: float, dt: float) -> void:
	var a=s.actors[i]
	if damp_z<0:
		damp_z=a.z
		damp_x=a.x
	damp_z=lerpf(damp_z,a.z,1-exp(-27*dt))
	damp_x=lerpf(damp_x,a.x,1-exp(-31*dt))
	terrain.position.z=fposmod(damp_z,2.0)*DEPTH
	_strata(damp_z)
	var nearest=a.rock if a.rock>=0 else floori(a.z)
	medallion.visible=false
	for door in doors: door.root.visible=false
	for go in passages: go.node.visible=false
	for depth in 4:
		var row=nearest+depth
		for k in 3:
			var wall=ore[depth*3+k]
			if row>=Mine.depth(s):
				wall.base.visible=false
				continue
			var kind=s.rows[row*3+k]
			if kind==Mine.DOOR:
				wall.base.visible=false
				_gate(k,(damp_z-row-1)*DEPTH,Mine.opening(s,row)==k,depth==0)
				continue
			var hp=a.hp[k] if a.rock==row else Mine.hp_for(kind)
			wall.base.visible=hp>0
			if hp==0:
				if depth==0 and row>0:
					var way=passages[k]
					way.node.visible=true
					way.safe.visible=k!=s.alarm
					way.danger.visible=k==s.alarm
					way.node.position=Vector3((k-1)*SPAN,0,(damp_z-row-1)*DEPTH)
				continue
			var blink=a.blink>0 and depth==0 and k==a.dust_at.x and row==a.dust_at.y
			var rich=Mine.seam(s,row)==k
			var key=kind*100+hp*2+int(blink)+(1000 if rich else 0)+(2000 if k==s.alarm else 0)
			if wall.key!=key:
				wall.key=key
				wall.bars.visible=kind==7
				wall.amount.text=str(hp)
				wall.amount.modulate=Color("ff795a") if k==s.alarm else Color("fff0c8")
				wall.hp.scale.x=float(hp)/maxi(1,Mine.hp_for(kind))
				for j in 6:
					var shade=Color("ed9225" if rich else TEXTURES[kind]).lightened(float(j%3)*0.039)
					wall.blocks.set_instance_color(j,shade.lightened(0.37) if blink else shade)
			wall.base.position=Vector3((k-1)*SPAN,0,(damp_z-row-1)*DEPTH)
			if rich and depth==0:
				medallion.visible=true
				medallion.position=wall.base.position+Vector3(0.785 if k==0 else -0.785,1.542,0.824)
			if blink and not reduced:
				wall.base.position.x+=sin(t*87)*0.061
	for k in lamps.size():
		lamps[k].light_energy=2.921+sin(t*8.71+k)*0.19
	token.visible=damp_z>Mine.depth(s)-5
	if token.visible:
		var glint=0.0 if reduced else sin(t*5)*0.115
		token.position=Vector3(0,1.92+glint,(damp_z-Mine.depth(s)-1)*DEPTH)
		token.rotation.y=t*(0.58 if reduced else 1.63)
		token.scale=Vector3.ONE*lerpf(1.16,1.49,smoothstep(Mine.depth(s)-0.26,Mine.depth(s)+0.75,damp_z))
	lane.position.x=(damp_x-1)*SPAN
	var jitter=0.0 if reduced else a.stun*0.135+a.boom*0.31
	var bob=0.0 if reduced else sin(t*6)*0.022+jitter*sin(t*56)
	camera.position=Vector3((damp_x-1)*0.458,1.791+bob,5.51)
	camera.rotation.z=0.0 if reduced else 0.025*(damp_x-a.lane)+sin(t*46)*jitter*0.48
	var pos=Vector3((a.lane-1)*SPAN,1.59,0.614+(damp_z-nearest-1)*DEPTH)
	if a.last_hit!=last_hit:
		last_hit=a.last_hit
		if last_hit>=0 and not reduced:
			dust.burst(Vector3((a.dust_at.x-1)*SPAN,1.363,0.699),
				["ffac4e","fff198","8a6552","b58a63"],28 if a.boom>0 else 12,1.46 if a.boom>0 else 0.87)
	flash.light_energy=a.boom*17
	flash.position.x=lane.position.x
	_protect_signs()
	dust.step(dt)
	hazard.visible=s.alarm>=0
	if hazard.visible:
		hazard.position.x=(s.alarm-1)*SPAN
	warning.visible=s.alarm>=0 or a.stun>0.69
	if warning.visible:
		if s.alarm>=0:
			warning.position.x=(s.alarm-1)*SPAN
		var age=1.0-fmod(s.t,Mine.QUAKE_INTERVAL)/Mine.QUAKE_INTERVAL
		for k in warning.get_child_count():
			var rock=warning.get_child(k)
			rock.position=Vector3(sin(k*17)*0.972,4.45-fmod(t*3+k*0.887,1.41),2.0+cos(k*14)*1.16)
			rock.scale=Vector3.ONE*(0.13+0.28*(1-age))
			if s.alarm<0:
				rock.position.y-=minf(5,(Mine.STUN_TIME-a.stun)*13.8)
				rock.scale=Vector3.ONE*0.84
	for k in sparkles.instance_count:
		var fleck=Vector3(3.98*sin(k*3.688+t*0.256),
			2.1+sin(k*41.29+t*0.528)*2.1,3-fposmod(k*5.92-t*0.785-damp_z*DEPTH,15.0))
		sparkles.set_instance_transform(k,Transform3D(fleck_sizes[k],fleck))
	var impact=sin(PI*clampf((s.t-a.last_hit)/0.32,0,1))
	if reduced:
		impact*=0.34
	_swing_pick(t,impact)
	for k in 3:
		cross[k]=camera.unproject_position(Vector3((k-1)*SPAN,2.89,pos.z))/camera.get_viewport().get_visible_rect().size
	target=cross[a.lane]

# A projection from the eye through a rectangular sign intersects all
# flying chips that could cover it, independently of zoom or split size.
var guards=[]
func _reserve(center: Vector3,w: float,h: float) -> void:
	var line=center-camera.position
	guards.append(Vector4(line.x,line.y,w,h)/(-line.z))

func _protect_signs() -> void:
	guards.clear()
	for k in 3:
		if ore[k].base.visible:
			_reserve(ore[k].base.position+ore[k].amount.position,0.69,0.596)
		elif passages[k].node.visible:
			_reserve(passages[k].node.position+Vector3(0,1.53,0.549),0.803,0.49)
		elif not doors.is_empty() and doors[k].root.visible:
			var opened=doors[k].free.visible
			var mid=doors[k].title.position if opened else Vector3(0,1.625,0.747)
			_reserve(doors[k].root.position+mid,0.90 if opened else 0.61,0.40 if opened else 0.61)
	if medallion.visible:
		_reserve(medallion.position+Vector3.BACK*0.09,0.387,0.387)

func _clear_signs(point: Vector3,radius: float) -> float:
	var v=point-camera.position
	# A fragment should never grow to fill the camera at the near plane.
	var room=-v.z-0.99
	for sign in guards:
		var across=absf(v.x+sign.x*v.z)+sign.z*v.z
		var up=absf(v.y+sign.y*v.z)+sign.w*v.z
		room=minf(room,maxf(across,up))
	# 1.6 bounds the greatest projected slope of a sign edge.
	return clampf(room/(1.6*radius),0.0,1.0)

func _swing_pick(t: float,impact: float) -> void:
	tool.position=Vector3(0.767-impact*0.228,-0.676+sin(t*4)*0.024,-1.185-impact*0.34)
	tool.rotation.z=-0.461+0.062*sin(t*5)+impact*0.94
	tool.rotation.x=-0.284-impact*1.18
	var plane=Vector3(0,1,-PICK_SLOPE)
	var offset=0.0
	var pose=tool.transform
	for point in tool_bounds:
		offset=maxf(offset,plane.dot(pose*point))
	tool.position.y-=offset

# Only one bank of doors can be in the four visible rows at once.
var doors=[]

func _vault() -> void:
	for k in 3:
		var frame=S.group(self)
		var entrance=S.group(frame)
		for side in [-1,1]:
			S.box(entrance,Vector3(1.215*side,1.66,0),Vector3(0.16,3.61,1.14),BAND,0.052)
			S.box(entrance,Vector3(1.214*side,1.66,0.61),Vector3(0.056,3.24,0.12),"e7d194",0.02,"lit")
		S.box(entrance,Vector3(0,3.25,0),Vector3(2.53,0.49,1.19),"24364e",0.07)
		MeshPart.join(entrance,"mine_entrance")
		var shutter=S.group(frame)
		S.box(shutter,Vector3(0,1.59,0),Vector3(2.39,3.18,0.72),"304562",0.094)
		S.box(shutter,Vector3(0,1.58,0.323),Vector3(2.02,2.72,0.21),"152337",0.06)
		for side in [-1,1]:
			for j in 5:
				S.box(shutter,Vector3(side*0.822,0.52+j*0.516,0.454),Vector3(0.176,0.253,0.125),"8698ac",0.036,"gold")
			S.box(shutter,Vector3(0,1.64+side*0.94,0.528),Vector3(1.32,0.091,0.12),"fd5632",0.03,"neon")
		S.drum(shutter,Vector3(0,1.628,0.502),0.70,0.72,0.23,S.BRASS,"gold").rotation.x=PI*0.5
		S.drum(shutter,Vector3(0,1.628,0.633),0.61,0.61,0.096,S.INK).rotation.x=PI*0.5
		for j in [-1,1]:
			S.box(shutter,Vector3(0,1.625,0.747),Vector3(0.14,0.96,0.103),"ff4d34",0.048,"neon").rotation.z=PI*0.25*j
		MeshPart.join(shutter,"mine_shutter")
		var free=S.group(frame)
		for side in [-1,1]:
			S.box(free,Vector3(1.11*side,1.482,0.495),Vector3(0.135,3.073,0.223),"3bffc2",0.035,"neon")
			for j in 3:
				S.box(free,Vector3(0.396*side,0.13,1.592-j*0.61),Vector3(0.92,0.064,0.156),"4fffc5",0.03,"neon").rotation.y=-side*0.475
		S.box(free,Vector3(0,3.25,0.616),Vector3(2.13,0.432,0.061),"086457")
		MeshPart.join(free,"mine_open")
		var title=S.text3(free,"OPEN",Vector3(0,1.53,0.68),0.48,"88ffcb",13)
		title.no_depth_test=true
		doors.append({"root":frame,"shutter":shutter,"free":free,"title":title})

func _gate(k: int,distance: float,open: bool,front: bool) -> void:
	if doors.is_empty():_vault()
	var door=doors[k]
	door.root.position=Vector3((k-1)*SPAN,0,distance)
	door.root.visible=true
	door.free.visible=open
	door.title.visible=front
	door.shutter.visible=not open

func _badge() -> void:
	medallion=S.group(self)
	S.drum(medallion,Vector3.ZERO,0.384,0.392,0.082,"202039","satin",32).rotation.x=PI/2
	S.ring(medallion,Vector3.BACK*0.047,0.373,0.036,"ffbf39","lit",32).rotation.x=PI/2
	for k in 5:
		var spike=S.drum(medallion,Vector3.UP.rotated(Vector3.BACK,k*TAU/5)*0.154+Vector3.BACK*0.079,0.137,0.0,0.32,"ffe264","lit",5)
		spike.rotation.z=k*TAU/5
		spike.scale.z*=0.30
	MeshPart.join(medallion,"gold_seam_mark")
	medallion.scale=Vector3.ONE*0.81
	medallion.visible=false
