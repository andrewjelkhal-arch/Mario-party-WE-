extends RefCounted
## Each cut is part of the jacket (one draw), even under a moving arm.
## No clothing choice affects the contact volume or movement of a player.
const S=preload("res://view/sculpt.gd")
const GOLD="ffca56"
const IVORY="fff4dc"
const SHOES=["291e2a","35192a","1a1d2b","4a264d","e4eceb","471a38","211d29","502823"]
const LEATHER=["693027","7d152e","132637","71348c","172e50","8a1e51","343831","84391d"]
const LINING=["f44f39","ffce7d","19cbaf","ff548e","dbac45","82f5fb","b3de5d","50dfdf"]
const TEMP="5c606d"

static func outfit(s: Node3D,id: int,coat: String,tie: String) -> void:
	var pale=Color(coat).lightened(0.13)
	var shade=Color(coat).darkened(0.28)
	S.ball(s,Vector3(0,0.03,0),Vector3(0.84,0.44,0.65),coat,"cloth",16)
	S.box(s,Vector3(0,0.37,0),Vector3(0.97,0.94,0.78),coat,0.26,"cloth")
	S.ball(s,Vector3(0,0.32,0.03),Vector3(1.04,1.02,0.81),coat,"cloth",16)
	var collar="284348" if id==6 else IVORY
	S.box(s,Vector3(0,0.585,0.385),Vector3(0.37,0.38,0.086),collar,0.03).rotation.z=PI/4
	for side in [-1,1]:
		if id!=6:
			var color=shade if id in [2,4,5] else pale
			S.box(s,Vector3(side*0.211,0.485,0.397),Vector3(0.125,0.59,0.064),color,0.023).rotation.z=-side*0.53
			S.box(s,Vector3(side*0.284,0.533,0.383),Vector3(0.18,0.16,0.07),color,0.018).rotation.z=side*0.32
		if id not in [1,3,5,6,7]:
			for h in [0.064,0.212]:
				button(s,Vector3(side*0.14,h,0.416))
		if id in [0,4]:
			S.box(s,Vector3(side*0.292,0.123,0.385),Vector3(0.154,0.058,0.017),shade,0.007).rotation.z=side*0.13
	match id:
		0: _chief(s,tie)
		1: _scarf(s)
		2: _pocket_watch(s,tie)
		3: _bow(s,tie)
		4: _captain(s,tie)
		5: _pearls(s)
		6: _coveralls(s,shade)
		7: _bolo(s)
		_: _tie(s,tie)

static func button(s: Node3D,at: Vector3) -> void:
	S.drum(s,at,0.038,0.032,0.028,GOLD,"gold",12).rotation.x=PI/2

static func _tie(s: Node3D,color) -> void:
	S.drum(s,Vector3(0,0.328,0.453),0.093,0.043,0.36,color,"satin",4)
	S.box(s,Vector3(0,0.528,0.467),Vector3(0.135,0.14,0.09),color,0.02).rotation.z=PI/4

static func _chief(s: Node3D,tie: String) -> void:
	_tie(s,tie)
	S.box(s,Vector3(0,0.302,0.524),Vector3(0.147,0.026,0.031),GOLD,0.006,"gold").rotation.z=0.08
	# A double row on the back as well, visible from the arena camera.
	for side in [-1,1]:
		for k in 3:
			var x=side*(0.13+k*0.089)
			S.box(s,Vector3(x,0.357,-0.391),Vector3(0.008,0.562,0.003),"5b6891")
			S.box(s,Vector3(side*(0.237+k*0.053),0.192,0.390),Vector3(0.009,0.249,0.006),"536287")
	for k in 2:
		S.box(s,Vector3(0.302+0.06*k,0.405-0.016*k,0.42),Vector3(0.083,0.077,0.028),IVORY).rotation.z=-0.44
	S.box(s,Vector3(0.335,0.367,0.437),Vector3(0.185,0.046,0.039),"152546").rotation.z=0.11

static func _scarf(s: Node3D) -> void:
	for side in [-1,1]:
		S.box(s,Vector3(side*0.103,0.526,0.456),Vector3(0.15,0.406,0.089),IVORY,0.036).rotation.z=-side*0.84
		button(s,Vector3(0.08,0.165+side*0.073,0.432))
	S.box(s,Vector3(-0.154,0.317,0.463),Vector3(0.153,0.448,0.069),"ffc867",0.027).rotation.z=-0.715
	S.box(s,Vector3(-0.228,0.399,0.492),Vector3(0.378,0.119,0.074),IVORY,0.033).rotation.z=0.237
	S.box(s,Vector3(-0.093,0.44,0.512),Vector3(0.136,0.134,0.077),GOLD,0.026,"gold").rotation.z=PI/4
	S.ball(s,Vector3(-0.095,0.444,0.539),Vector3(0.083,0.092,0.059),"ce151e","glass",10)

static func _pocket_watch(s: Node3D,tie: String) -> void:
	_tie(s,tie)
	S.box(s,Vector3(0,0.402,0.506),Vector3(0.075,0.079,0.036),GOLD,0.012,"gold").rotation.z=PI/4
	var prev=Vector3(0.13,0.218,0.451)
	for k in range(1,9):
		var u=k/8.0
		var end=Vector3(0.136+u*0.211,0.217-0.113*sin(u*PI)+u*0.076,0.45-0.031*u)
		S.bar(s,prev,end,0.012,GOLD,"gold",6)
		prev=end
	S.drum(s,prev,0.083,0.081,0.039,GOLD,"gold",16).rotation.x=PI/2
	S.drum(s,prev+Vector3.BACK*0.023,0.057,0.057,0.02,IVORY,"satin",16).rotation.x=PI/2
	S.box(s,prev+Vector3(0.008,0.017,0.035),Vector3(0.012,0.051,0.01),"352536").rotation.z=-0.46

static func _bow(s: Node3D,tie: String) -> void:
	for side in [-1,1]:
		button(s,Vector3(0.0,0.173+0.081*side,0.449))
		S.box(s,Vector3(side*0.253,0.189,0.401),Vector3(0.18,0.047,0.034),tie,0.01).rotation.z=side*0.238
		S.drum(s,Vector3(side*0.116,0.475,0.481),0.131,0.037,0.205,tie,"satin",8).rotation.z=side*1.56
	S.ball(s,Vector3(0,0.472,0.511),Vector3(0.139,0.14,0.124),"ff9bad","satin",12)

static func _captain(s: Node3D,tie: String) -> void:
	_tie(s,"172941")
	for side in [-1,1]:
		S.box(s,Vector3(side*0.449,0.767,0.013),Vector3(0.30,0.142,0.43),tie,0.06,"gold")
		S.box(s,Vector3(side*0.479,0.795,0.012),Vector3(0.035,0.105,0.442),IVORY)
	for i in 3:
		S.box(s,Vector3(0.226+0.057*i,0.392,0.443),Vector3(0.052,0.108,0.032),["e94354",IVORY,"16bdd2"][i])
	S.box(s,Vector3(0.28,0.329,0.453),Vector3(0.15,0.07,0.047),GOLD,0.016,"gold")

static func _pearls(s: Node3D) -> void:
	for k in range(-5,6):
		var a=k*0.253
		S.ball(s,Vector3(0.323*sin(a),0.579-0.31*cos(a),0.434+0.033*cos(a)),Vector3.ONE*0.074,"fff5eb","glass",10)
	for side in [-1,1]:
		S.box(s,Vector3(0.242*side,0.102,0.395),Vector3(0.17,0.032,0.032),IVORY,0.009)
	S.box(s,Vector3(0,0.203,0.473),Vector3(0.137,0.137,0.043),GOLD,0.009,"gold").rotation.z=PI/4
	S.box(s,Vector3(0,0.202,0.497),Vector3(0.094,0.094,0.035),"3bedff",0.008,"glass").rotation.z=PI/4

static func _coveralls(s: Node3D,shade: Color) -> void:
	S.box(s,Vector3(0,0.237,0.403),Vector3(0.592,0.484,0.088),shade,0.036,"cloth")
	for side in [-1,1]:
		S.box(s,Vector3(0.232*side,0.555,0.429),Vector3(0.107,0.443,0.056),"c49349",0.014).rotation.z=-side*0.213
		button(s,Vector3(0.211*side,0.401,0.464))
	S.box(s,Vector3(0,0.221,0.457),Vector3(0.309,0.207,0.042),"528764",0.017)
	S.box(s,Vector3(0,0.283,0.488),Vector3(0.318,0.046,0.023),"c6dc42")
	button(s,Vector3(0,0.236,0.492))

static func _bolo(s: Node3D) -> void:
	for side in [-1,1]:
		var stem=Vector3(side*0.078,0.145,0.458)
		S.bar(s,Vector3(0,0.471,0.487),stem,0.018,"45232b","cloth",8)
		S.bar(s,stem+Vector3.UP*0.025,stem+Vector3.DOWN*0.048,0.029,GOLD,"gold",8)
		S.box(s,Vector3(0.261*side,0.32,0.421),Vector3(0.175,0.051,0.034),"ffc570",0.01).rotation.z=side*0.351
		button(s,Vector3(0.282*side,0.236,0.42))
	S.box(s,Vector3(0,0.494,0.482),Vector3(0.175,0.19,0.074),GOLD,0.029,"gold").rotation.z=PI/4
	S.box(s,Vector3(0,0.493,0.526),Vector3(0.123,0.137,0.06),"23d8cb",0.02,"glass").rotation.z=PI/4

static func sleeve(arm: Node3D,id: int,side: int) -> void:
	var band=IVORY if id!=6 else "d5e94a"
	S.drum(arm,Vector3(0,-0.477,0.033),0.18,0.18,0.107,band,"satin",16)
	if id in [0,4,6,7]:
		var color=GOLD if id!=6 else IVORY
		for h in ([-0.389,-0.319] if id==4 else [-0.389]):
			var stripe=S.drum(arm,Vector3(0,h,0),0.181,0.190,0.038,color,"gold",16)
			stripe.scale.z*=1.19
	S.ball(arm,Vector3(side*0.169,-0.473,0.035),Vector3.ONE*0.07,GOLD,"gold",10)

static func shoe(leg: Node3D,id: int) -> void:
	var leather=SHOES[id] if id>=0 else "251d2c"
	S.box(leg,Vector3(0,-0.34,0.064),Vector3(0.395,0.256,0.57),leather,0.118,"glass")
	S.box(leg,Vector3(0,-0.448,0.064),Vector3(0.39,0.069,0.55),"151322",0.03)
	if id in [0,1,2,3,5]:
		S.box(leg,Vector3(0,-0.244,0.23),Vector3(0.176,0.031,0.042),GOLD if id!=3 else "ff7aa4",0.009,"gold").rotation.x=0.363
	elif id==7:
		S.box(leg,Vector3(0,-0.298,0.309),Vector3(0.224,0.051,0.052),"ac682f",0.016,"gold")

static func briefcase(p: Node3D,id: int) -> void:
	var shell=LEATHER[id] if id>=0 else TEMP
	var trim=LINING[id] if id>=0 else GOLD
	var edge=Color(shell).darkened(0.42)
	S.ring(p,Vector3.DOWN*0.084,0.133,0.031,S.GOLD,"gold",16).rotation.x=PI/2
	S.box(p,Vector3(0,-0.448,0),Vector3(0.245,0.596,0.87),shell,0.055)
	S.box(p,Vector3(0,-0.448,0),Vector3(0.25,0.073,0.895),edge,0.022)
	for k in [-1,1]:
		S.box(p,Vector3(0,-0.212,k*0.253),Vector3(0.261,0.124,0.103),S.GOLD,0.021,"gold")
		S.box(p,Vector3(0,-0.448,k*0.29),Vector3(0.26,0.574,0.049),edge,0.011)
		for j in [-1,1]:
			S.box(p,Vector3(0,-0.448+0.24*j,0.379*k),Vector3(0.253,0.115,0.109),S.BRASS,0.027,"gold")
			S.box(p,Vector3(j*0.132,-0.449,k*0.18),Vector3(0.016,0.04,0.117),S.GOLD,0,"gold")
	for j in [-1,1]:
		S.drum(p,Vector3(j*0.127,-0.448,0),0.131,0.131,0.025,S.GOLD,"gold",6).rotation.z=PI/2
		S.box(p,Vector3(j*0.145,-0.449,0),Vector3(0.021,0.102,0.101),trim,0.007,"glass").rotation.x=PI/4

# A single tapered volume per brush, with separate rings on a color
# boundary. Derive the normal from both the path and the local taper.
static func brush(id: int,color: String) -> ArrayMesh:
	var rig=preload("res://view/rigid_mesh.gd").new()
	var samples=32
	var spokes=14
	var path=PackedVector3Array()
	var width=PackedFloat32Array()
	var end=Vector3(0.902,0.936,-0.562) if id==6 else Vector3(1.104,0.792,-0.462)
	for j in samples+1:
		var u=j/float(samples)
		var start=Vector3.ZERO
		var center=start.bezier_interpolate(Vector3(0.348,-0.326,-0.36),Vector3(1.321,-0.114,-0.586),end,u)
		var radius=0.127+sin(PI*u)*0.075
		if id==1:
			center=start.bezier_interpolate(Vector3(0.476,-0.247,-0.386),Vector3(1.099,-0.007,-0.494),end,u)
			radius=0.12+0.22*pow(maxf(0,sin(PI*u)),1.5)
		elif id==2:
			center=start.bezier_interpolate(Vector3(0.491,-0.448,-0.384),Vector3(1.391,-0.034,-0.633),Vector3(0.875,0.849,-0.598),u)
			radius=0.095
		var cap=0.82 if id==1 else 0.91
		radius*=sqrt(maxf(0.0001,1.0-pow(clampf((u-cap)/(1.0-cap),0.0,1.0),2.0)))
		path.append(center)
		width.append(radius)
	for j in samples:
		var shade=color
		if id==1 and j>=23:shade=IVORY
		if id==6 and int((j+1)/6)%2:shade="242234"
		var index=rig.vertices.size()
		for ring in [j,j+1]:
			var a=maxi(0,ring-1)
			var b=mini(samples,ring+1)
			var chord=path[b]-path[a]
			var tangent=chord.normalized()
			var across=tangent.cross(Vector3.BACK).normalized()
			var out=across.cross(tangent)
			var slope=(width[b]-width[a])/chord.length()
			for k in spokes:
				var angle=TAU*k/spokes
				var spoke=across*cos(angle)+out*sin(angle)
				rig.vertices.append(path[ring]+width[ring]*spoke)
				rig.normals.append((spoke-slope*tangent).normalized())
				rig.colors.append(Color(shade,0.0))
				rig.settings.append(Vector2(0.864,0.0))
		for k in spokes:
			var a=index+k
			var b=index+(k+1)%spokes
			rig.indices.append_array([a,b,b+spokes,a,b+spokes,a+spokes])
	return rig.finish()
