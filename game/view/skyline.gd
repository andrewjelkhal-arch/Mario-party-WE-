extends RefCounted
## A second, lower city beneath the trading floor. Hundreds of windows
## share each building's shell. Keep the recognizable machinery on roofs
## close enough to matter in the replay camera.
const S=preload("res://view/sculpt.gd")
const PITCH=Vector2(5.25,5.62)
const STREET=-39.5
const BLOCKS=["a65259","77446b","8b5268","bd7568","533859","5b537c","844761"]
const NEON=["363064","724474","273263","343979","542b65","302a53","353060"]

static func build(root: Node3D,evening: bool,orbit: bool=false) -> void:
	var rng=RandomNumberGenerator.new()
	rng.seed=5125
	var streets=S.box(root,Vector3(0,STREET-0.06,0),Vector3(264,0.10,264),"382655")
	var ground=ShaderMaterial.new()
	ground.shader=preload("res://view/avenues.gdshader")
	ground.set_shader_parameter("evening",evening)
	streets.material_override=ground
	streets.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var volumes=[]
	for row in range(-10,4):
		for col in range(-10,11):
			var center=PITCH*Vector2(col,row)
			var d=center.length()
			if d<11.9 or (row>0 and absi(col)<=2) or (row==0 and absi(col)==3):continue
			if d>43.0 and rng.randf()<0.48:continue
			if row>=1 and absi(col)>6:continue
			if row>1 and absi(col)<4:continue
			var offset=Vector2(rng.randf_range(-0.356,0.356),rng.randf_range(-0.412,0.412))
			var p=center+offset
			var far=d>31.0
			var w=rng.randf_range(2.55,4.23)
			var l=rng.randf_range(2.68,4.19)
			var top=rng.randf_range(-23.0,-9.2) if far else rng.randf_range(-19.2,-4.5)
			if row>0:top-=9.2
			if col==0 and row==-3:top=-17.0
			var style=rng.randi_range(0,6)
			if row in [-2,-3] and absi(col)<=4:
				# Keep spires, tanks and the highest blade clear of the airship.
				var crown=4.21 if style in [2,4] else 2.11 if style==3 else 1.21
				top=minf(top,-7.0-crown)
			var h=top-STREET
			var ref=Vector3(p.x,top,p.y)
			var tone=Color((NEON if evening else BLOCKS)[style])
			var key=rng.randf()
			var panels=roundf(w*1.53)
			var floors=roundf(h*1.20)
			var features=Color(floors,panels,key,style/6.0)
			volumes.append([Transform3D(Basis.from_scale(Vector3(w,h,l)),ref-Vector3.UP*h*0.5),features])
			if far:continue
			var cap=S.group(root,ref)
			var accent=tone.lightened(0.12)
			S.box(cap,Vector3.DOWN*0.074,Vector3(w+0.162,0.225,l+0.162),accent)
			S.box(cap,Vector3.UP*0.043,Vector3(w-0.236,0.126,l-0.242),tone.darkened(0.15))
			match style:
				1,5:
					for i in [-1,1]:
						var at=Vector3(i*w*0.22,0.34,-l*0.147)
						S.box(cap,at,Vector3(w*0.34,0.471,1.4),accent)
						S.drum(cap,at+Vector3.UP*0.24,0.455,0.455,0.052,S.INK,"satin",8)
						S.drum(cap,at+Vector3.UP*0.276,0.305,0.305,0.058,tone,"satin",8)
				2,4:
					for level in 3:
						var span=0.741-0.219*level
						S.box(cap,Vector3.UP*(0.48+0.752*level),Vector3(w*span,0.761,l*span),tone)
						S.box(cap,Vector3.UP*(0.80+0.752*level),Vector3(w*span+0.063,0.135,l*span+0.063),accent)
					S.drum(cap,Vector3.UP*3.16,0.162,0.031,1.62,accent,"satin",6)
					S.drum(cap,Vector3.UP*4.03,0.089,0.089,0.21,"ff5577","lit",6)
				3:
					var at=Vector3(w*0.087,0.785,-l*0.081)
					S.drum(cap,at,0.84,0.84,1.354,tone,"satin",12)
					S.drum(cap,at+Vector3.UP*0.942,1.05,0.102,0.532,"2c3155","satin",12)
					for i in [-1,1]:
						S.drum(cap,at+Vector3.UP*0.45*i,0.886,0.886,0.103,accent,"satin",12)
				_:
					S.box(cap,Vector3.UP*0.44,Vector3(w*0.69,0.69,l*0.66),tone)
					S.box(cap,Vector3.UP*0.811,Vector3(w*0.74,0.105,l*0.72),accent)
					if evening:S.box(cap,Vector3.UP*0.957,Vector3(0.10,0.396,0.133),"ff728e",0.0,"lit")
	# The traveling replay camera also sees the streets behind the fixed
	# seat camera. Batch their windows with the skyline, using an independent
	# seed to keep the visible rooftops identical across the two views.
	if orbit:_backdrop(volumes)
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_custom_data=true
	batch.mesh=BoxMesh.new()
	batch.instance_count=volumes.size()
	for i in volumes.size():
		batch.set_instance_transform(i,volumes[i][0])
		batch.set_instance_custom_data(i,volumes[i][1])
	var glass=ShaderMaterial.new()
	glass.shader=preload("res://view/exchange.gdshader")
	glass.set_shader_parameter("evening",evening)
	var buildings=MultiMeshInstance3D.new()
	buildings.multimesh=batch
	buildings.material_override=glass
	buildings.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(buildings)

static func _backdrop(volumes: Array) -> void:
	var rng=RandomNumberGenerator.new()
	rng.seed=86399
	for row in range(1,11):
		for col in range(-10,11):
			if row<=3 and absi(col)<=6 and absi(col)>=(3 if row==1 else 4):continue
			var p=PITCH*Vector2(col,row)
			var d=p.length()
			if d<11.9 or (d>46 and rng.randf()<0.52):continue
			p+=Vector2(rng.randf_range(-0.258,0.258),rng.randf_range(-0.253,0.253))
			var base=Vector3(rng.randf_range(2.775,4.11),rng.randf_range(17.72,29.95),rng.randf_range(2.797,4.28))
			var color=Color(roundf(base.y*1.53),roundf(base.x*1.53),rng.randf(),rng.randf())
			var center=Vector3(p.x,STREET+base.y*0.5,p.y)
			volumes.append([Transform3D(Basis.from_scale(base),center),color])
			if d>29.0:continue
			for tier in rng.randi_range(1,3):
				var h=rng.randf_range(0.79,1.53)
				center.y+=(base.y+h)*0.5
				base=Vector3(base.x*0.73,h,base.z*0.73)
				var top=Color(2.0,roundf(2.0*base.x),color.b,color.a)
				volumes.append([Transform3D(Basis.from_scale(base),center),top])

static func flight(root: Node3D) -> Node3D:
	var ship=S.group(root)
	var hull=S.group(ship)
	var join=preload("res://view/rigid_mesh.gd")
	S.ball(hull,Vector3.ZERO,Vector3(6.62,2.27,2.27),"ffb029","satin",28)
	for side in [-1,1]:
		# The red bands taper with the envelope toward each end.
		for x in [1.282,1.54]:
			var p=x*side
			var left=1.155*sqrt(1.-pow((p-0.077)/3.31,2))
			var right=1.155*sqrt(1.-pow((p+0.077)/3.31,2))
			S.drum(hull,Vector3(p,0,0),right,left,0.154,"e74437","satin",20).rotation.z=PI/2
		var word=S.text3(ship,"HOLD!",Vector3(0,0.688,side*0.974),0.763,S.INK)
		word.rotation=Vector3(-0.615,PI if side<0 else 0.0,0.0)
		for k in 3:
			S.box(hull,Vector3(0.713-k*0.433,-1.291,side*0.475),Vector3(0.302,0.285,0.05),"173450")
		for angle in [0,PI/2]:
			var base=S.group(hull,Vector3(-2.908,0,0))
			base.rotation.x=angle
			var fin=S.group(base,Vector3(0,side*0.96,0))
			fin.rotation.z=side*0.443
			S.box(fin,Vector3.ZERO,Vector3(0.852,1.113,0.133),"ed4731",0.06)
			S.box(fin,Vector3.UP*side*0.341,Vector3(0.861,0.117,0.144),"ffe892")
	S.box(hull,Vector3(0.276,-1.302,0),Vector3(2.022,0.588,0.941),"e44a38",0.127)
	S.box(hull,Vector3(0.276,-1.035,0),Vector3(2.146,0.091,1.00),S.INK)
	S.box(hull,Vector3(1.275,-1.287,0),Vector3(0.10,0.281,0.673),"173450")
	S.ball(hull,Vector3(-3.17,0,0),Vector3(0.63,0.58,0.58),S.INK,"satin",12)
	S.ball(hull,Vector3(3.24,0,0),Vector3(0.28,0.55,0.55),"ffebd8","lit",12)
	join.join(hull,"airship")
	var rotor=S.group(ship,Vector3(-3.57,0,0),"Rotor")
	S.drum(rotor,Vector3.ZERO,0.13,0.13,0.31,S.GOLD,"gold",8).rotation.z=PI/2
	for k in 3:
		var spoke=S.group(rotor)
		spoke.rotation.x=TAU*k/3.0
		S.box(spoke,Vector3.UP*0.48,Vector3(0.09,0.836,0.18),S.INK).rotation.y=0.49
		S.box(spoke,Vector3.UP*0.808,Vector3(0.11,0.151,0.20),"ffdc81").rotation.y=0.49
	join.join(rotor,"propeller")
	return ship
