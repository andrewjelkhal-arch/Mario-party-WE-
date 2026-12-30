extends Node3D
## Articulated executives. Local +Z is forward. The planted foot is y = 0.
const S=preload("res://view/sculpt.gd")
const MeshPart=preload("res://view/rigid_mesh.gd")
const C=preload("res://core/config.gd")
const Tailor=preload("res://view/tailor.gd")
const SKIN=["f48079","ec7025","303140","f9eaeb","558dba","232841","8e8281","73ae4d"]
const TAILOR=["253055","ca3938","08756e","7f499d","194b82","b7346c","365d48","aa542e"]
const TRIM=["ed3036","ffe2ac","4de7bd","f64d8e","ebc13e","ffbccd","a6dd58","ffcf5f"]
const EYE="191424"
const IVORY="fff3d9"
var face_id=0
var body: Node3D
var head: Node3D
var legs=[]
var arms=[]
var eyes=[]
var brows=[]
var lashes=[]
var tail: Node3D
var case_prop: Node3D
var rescue: Node3D
var hat: Node3D
var pigment: String
var coat: String
var tie: String

func build(who: int, with_case: bool=false, temp: bool=false, expressive: bool=false) -> void:
	face_id=who
	pigment=SKIN[who]
	coat=Tailor.TEMP if temp else TAILOR[who]
	tie=S.GOLD if temp else TRIM[who]
	body=S.group(self,Vector3(0,0.48,0),"Torso")
	_suit()
	head=S.group(body,Vector3(0,1.02,0.025),"Head")
	var face=S.group(head)
	var key=("portrait%d" if expressive and who>0 else "face%d")%who
	var bake=not MeshPart.cache.has(key)
	if bake:
		match face_id:
			0:_boar(face)
			1:_fox(face)
			2:_cat(face)
			3:_rabbit(face)
			4:_shark(face)
			5:_penguin(face)
			6:_raccoon(face)
			7:_gator(face)
	_look(face,expressive,bake)
	MeshPart.join(face,key)
	if temp:
		hat=S.group(head,Vector3(0,0.47,0))
		S.ball(hat,Vector3.ZERO,Vector3(1.4,0.55,1.12),S.GOLD)
		S.box(hat,Vector3(0,-0.055,0.2),Vector3(1.53,0.13,1.00),S.GOLD,0.06)
		S.box(hat,Vector3(0,0.08,0.34),Vector3(0.33,0.14,0.34),S.BRASS,0.04)
		MeshPart.join(hat,"proxy")
	if with_case:
		_case()
		if expressive:
			if face_id in [1,2,4,6,7]:_tail()
		else:
			_chute()

# The large silhouette is reserved for the solo turntable. Crowded
# platforms and gameplay always show the same compact collision profile.
func _tail() -> void:
	var key="tail%d"%face_id
	tail=S.group(body,Vector3(0,0.102,-0.245))
	if not MeshPart.cache.has(key):
		match face_id:
			1,2,6:
				MeshPart.cache[key]=Tailor.brush(face_id,pigment)
			4:
				S.ball(tail,Vector3(0.474,-0.023,-0.315),Vector3(1.338,0.341,0.348),pigment,"satin",14).rotation.y=0.375
				for side in [-1,1]:
					S.ball(tail,Vector3(1.129,side*0.153,-0.515),Vector3(0.254,0.658,0.138),pigment,"satin",14).rotation.z=-side*0.494
			7:
				var wedge=S.group(tail,Vector3(0.682,0.042,-0.308))
				wedge.rotation=Vector3(0,0.337,-1.416)
				S.drum(wedge,Vector3.ZERO,0.328,0.056,1.362,pigment,"satin",12)
				for j in 5:
					var width=0.093-0.009*j
					S.drum(wedge,Vector3(-0.295+0.033*j,-0.342+0.178*j,0.023),width,0.005,0.215-j*0.013,"31593d","satin",6).rotation.z=1.368
	MeshPart.join(tail,key)

func _suit() -> void:
	var cut=-1 if coat==Tailor.TEMP else face_id
	var suit=S.group(body)
	var jacket="suit%d"%cut
	if not MeshPart.cache.has(jacket):
		Tailor.outfit(suit,cut,coat,tie)
	MeshPart.join(suit,jacket)
	for side in [-1,1]:
		var pants="leg%d"%cut
		var sleeve="arm%d.%d.%d"%[cut,face_id,side]
		var leg=S.group(body,Vector3(side*0.232,0,0))
		legs.append(leg)
		if not MeshPart.cache.has(pants):
			S.box(leg,Vector3(0,-0.175,0),Vector3(0.365,0.39,0.42),Color(coat).darkened(0.21),0.11,"cloth")
			Tailor.shoe(leg,cut)
		MeshPart.join(leg,pants)
		var arm=S.group(body,Vector3(side*0.45,0.628,0))
		arms.append(arm)
		if not MeshPart.cache.has(sleeve):
			S.ball(arm,Vector3(0,-0.232,0),Vector3(0.367,0.762,0.435),coat,"cloth",16)
			Tailor.sleeve(arm,cut,side)
			var paw = EYE if face_id==1 or face_id==6 else pigment
			S.ball(arm,Vector3(0,-0.641,0.088),Vector3(0.362,0.364,0.41),paw,"satin",16)
			S.ball(arm,Vector3(-side*0.10,-0.6,0.208),Vector3(0.18,0.20,0.19),paw,"satin",12)
		MeshPart.join(arm,sleeve)

func _case() -> void:
	var cut=-1 if coat==Tailor.TEMP else face_id
	var key="case%d"%cut
	case_prop=S.group(arms[0],Vector3(0,-0.704,0.095))
	if not MeshPart.cache.has(key):Tailor.briefcase(case_prop,cut)
	MeshPart.join(case_prop,key)
	case_prop.rotation.x=0.18

func _chute() -> void:
	rescue=S.group(self,Vector3(0,3.65,0))
	for k in 8:
		var edge=Vector3(cos(k*PI/4),0,sin(k*PI/4))
		S.ball(rescue,edge*0.76,Vector3(1.46,0.75,1.46),S.GOLD if k%2 else "ffdc76","gold",16)
		S.bar(rescue,edge*1.26,Vector3(edge.x*0.55,-2.55,0),0.016,"ffe4aa")
	S.ball(rescue,Vector3.UP*0.22,Vector3(2.16,0.87,2.16),S.GOLD,"gold")
	S.batch(rescue)
	rescue.visible=false

# Each character has a neutral expression. The studio and versus shots
# let the brows travel independently. Arena actors bake those two pieces
# into the skull and keep their eye joints for blinking and impacts.
const FACES=[
	[],
	[0.261,0.115,0.479,IVORY,"722920",0.203,-0.14,0.34,1.00],
	[0.268,0.074,0.468,"ffd253","1a1721",0.171,0.09,0.158,0.81],
	[0.236,0.083,0.463,IVORY,"733750",0.23,-0.094,-0.023,1.05],
	[0.36,0.15,0.445,IVORY,EYE,0.165,0.32,0.216,0.95],
	[0.246,0.077,0.553,IVORY,"342036",0.213,-0.101,0.023,0.88],
	[0.292,0.067,0.515,IVORY,"edddd1",0.194,0.24,-0.199,0.96],
	[0.277,0.237,0.523,"ffdf60","356939",0.143,0.128,0.116,0.78]
]

func _look(shape: Node3D,expressive: bool,bake: bool) -> void:
	if face_id==0:return
	var data=FACES[face_id]
	for i in 2:
		var side=2*i-1
		var anchor=Vector3(side*data[0],data[1],data[2])
		var eye=S.group(head,anchor)
		eyes.append(eye)
		eye.rotation.y=side*0.26
		var key="eyes%d-%d"%[face_id,i]
		if not MeshPart.cache.has(key):
			S.ball(eye,Vector3.ZERO,Vector3(0.386,0.365,0.163),data[3],"satin",16)
			var pupil=Vector3(0.102 if face_id==2 else 0.156,0.244,0.088)
			if face_id==3:pupil.x=0.181
			S.ball(eye,Vector3(-0.042*side,-0.007,0.066),pupil,EYE,"glass",16)
			S.ball(eye,Vector3(-0.041*side-0.027,0.048,0.106),Vector3.ONE*0.049,"ffffff","lit",10)
		MeshPart.join(eye,key)
		if not expressive and not bake:continue
		var thick=0.089 if face_id in [1,3,5] else 0.112
		var parent=head if expressive else shape
		var brow=S.box(parent,anchor+Vector3(0,data[5],0.035),Vector3(0.378,thick,0.111),data[4],0.043)
		brow.rotation.z=data[6+i]*side
		brow.rotation.y=0.27*side
		if expressive:
			brows.append(brow)
			var lash=S.box(head,anchor+Vector3(0,-0.018,0.081),Vector3(0.312,0.029,0.044),EYE,0.013)
			lash.rotation.y=0.21*side
			lash.visible=false
			lashes.append(lash)

func expression(t: float,effort: float=0.0,cheer: float=0.0,surprise: float=0.0) -> void:
	if eyes.is_empty():return
	var h=FACES[face_id]
	var time=t+face_id*0.91
	var blink=clampf(absf(fposmod(time+0.31,3.07)-1.43)*18.0,0.08,1.0)
	if is_zero_approx(t):blink=1.0
	var mood=clampf(effort,0,1)
	var sleepy=clampf(h[8]+0.162*surprise-mood*0.13-cheer*0.095,0.58,1.16)
	for i in 2:
		var sign_dir=i*2-1
		eyes[i].scale.y=sleepy*blink
		if not brows.is_empty():
			eyes[i].visible=blink>0.39
			lashes[i].visible=not eyes[i].visible
			var arch=pow(maxf(0.0,sin(time*1.791+i+1.198)),7)*0.036
			var lift=arch*(1.0-mood)+0.038*cheer-mood*0.035+surprise*0.069
			var angle=lerpf(h[6+i],0.356,mood)-0.195*cheer-0.373*surprise
			brows[i].position.y=h[1]+h[5]+lift
			brows[i].rotation.z=sign_dir*angle

func _ears(parent: Node3D, base: float, top: float, inset: String) -> void:
	for side in [-1,1]:
		var ear=S.group(parent,Vector3(side*base,top,-0.045))
		ear.rotation.z=-side*0.43
		S.drum(ear,Vector3.ZERO,0.301,0.029,0.59,pigment,"satin",12).scale.z*=0.72
		S.drum(ear,Vector3(0,-0.008,0.096),0.19,0.009,0.4,inset,"satin",12).scale.z*=0.56

func _boar(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.46,1.31,1.13),pigment,"satin",32)
	S.ball(parent,Vector3(0,-0.21,0.035),Vector3(1.60,0.83,1.06),pigment)
	S.ball(parent,Vector3(0,-0.322,0.497),Vector3(0.743,0.327,0.139),"581d29")
	S.box(parent,Vector3(0,-0.26,0.554),Vector3(0.58,0.131,0.082),IVORY,0.056)
	S.ball(parent,Vector3(0,-0.41,0.535),Vector3(0.314,0.101,0.052),"ff6169")
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.617,0.384,0),Vector3(0.442,0.46,0.2),pigment).rotation.z=-side*0.43
		S.ball(parent,Vector3(side*0.666,0.406,0.086),Vector3(0.238,0.246,0.122),"d95454")
		S.drum(parent,Vector3(side*0.38,-0.272,0.498),0.08,0.012,0.256,IVORY).rotation.z=side*0.15
		var frame=S.group(parent,Vector3(side*0.319,0.144,0.507))
		frame.rotation.y=side*0.39
		frame.rotation.z=side*0.109
		S.box(frame,Vector3.ZERO,Vector3(0.641,0.427,0.131),S.GOLD,0.063,"gold")
		S.box(frame,Vector3(0,0,0.046),Vector3(0.578,0.363,0.089),"18172a",0.042,"glass")
		S.box(frame,Vector3(-0.144,0.054,0.092),Vector3(0.061,0.156,0.012),"524153",0.003).rotation.z=-0.51
		S.box(frame,Vector3(0.281*side,0.056,-0.185),Vector3(0.055,0.128,0.455),S.GOLD,0.025,"gold")
	S.box(parent,Vector3(0,0.156,0.57),Vector3(0.173,0.067,0.095),S.GOLD,0.03,"gold")
	S.ball(parent,Vector3(0,-0.092,0.625),Vector3(0.583,0.365,0.32),"ff9288")
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.12,-0.095,0.765),Vector3(0.089,0.145,0.039),"9b3b3b")
	for k in 5:
		var tuft=S.ball(parent,Vector3(-0.27+k*0.12,0.54+0.05*sin(k*0.9),0.1+k*0.038),
			Vector3(0.33,0.45,0.63-k*0.045),["c06c1d","de8226","f5a027","ffbb33","e58717"][k])
		tuft.rotation.z=-0.78+k*0.10
		tuft.rotation.x=0.24

func _fox(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.39,1.13,1.11),pigment)
	_ears(parent,0.487,0.514,"692733")
	for side in [-1,1]:
		S.ball(parent,Vector3(0.338*side,-0.175,0.221),Vector3(0.876,0.422,0.56),IVORY).rotation.z=0.252*side
	S.ball(parent,Vector3(0,-0.17,0.486),Vector3(0.784,0.517,0.673),IVORY)
	S.ball(parent,Vector3(0,-0.073,0.79),Vector3(0.264,0.154,0.166),EYE,"glass")
	S.ball(parent,Vector3(0.067,-0.259,0.796),Vector3(0.251,0.062,0.053),"57242a","satin",12).rotation.z=0.216
	S.ball(parent,Vector3(0.177,-0.21,0.767),Vector3(0.146,0.031,0.043),"57242a","satin",12).rotation.z=0.636
	for side in [-1,1]:
		for dot in 3:
			S.ball(parent,Vector3((0.22+dot*0.039)*side,-0.18+0.054*(dot%2),0.762-dot*0.034),Vector3.ONE*0.022,"a66349","cloth",8)

func _cat(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.458,1.158,1.063),pigment)
	_ears(parent,0.476,0.443,"ec8682")
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.135,-0.153,0.467),Vector3(0.354,0.239,0.234),"454151")
		for k in 2:
			S.bar(parent,Vector3(side*0.32,-0.154,0.48),Vector3(side*0.818,-0.105-k*0.17,0.475),0.009,"eee8cd")
	S.ball(parent,Vector3(0,-0.099,0.577),Vector3(0.141,0.09,0.083),"f7818e")
	S.ring(parent,Vector3(0.634,0.367,0.118),0.069,0.018,S.GOLD,"gold",12).rotation.x=1.27

func _rabbit(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.3,1.25,1.06),pigment)
	for side in [-1,1]:
		var ear=S.group(parent,Vector3(0.269*side,0.686,-0.075))
		ear.rotation.z=-side*0.248
		S.ball(ear,Vector3.ZERO,Vector3(0.40,1.031,0.314),pigment)
		S.ball(ear,Vector3(0,0.001,0.101),Vector3(0.217,0.823,0.142),"ef89aa")
		S.ball(parent,Vector3(0.375*side,-0.159,0.365),Vector3(0.237,0.115,0.128),"ffadb4")
		S.box(parent,Vector3(0.071*side,-0.31,0.491),Vector3(0.124,0.174,0.122),"fffdee",0.04)
	S.ball(parent,Vector3(0,-0.147,0.513),Vector3(0.212,0.137,0.154),"cd6481")

func _shark(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.57,1.325,1.12),pigment)
	S.drum(parent,Vector3(0,0.7,-0.08),0.348,0.013,0.56,pigment).scale.x*=0.35
	S.ball(parent,Vector3(0,-0.25,0.06),Vector3(1.45,0.826,1.128),"d1edee")
	S.ball(parent,Vector3(0,-0.253,0.534),Vector3(1.066,0.459,0.24),"48192f")
	for k in 7:
		S.drum(parent,Vector3((k-3)*0.119,-0.227-0.076*sin(PI*k/6),0.659-abs(k-3)*0.037),
			0.013,0.078,0.188,IVORY,"satin",5)
	S.ball(parent,Vector3(0,-0.066,0.48),Vector3(1.169,0.347,0.549),pigment)

func _penguin(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.344,1.397,1.21),pigment)
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.192,-0.093,0.28),Vector3(0.789,1.034,0.656),IVORY)
		S.ring(parent,Vector3(side*0.256,0.077,0.646),0.224,0.022,S.GOLD,"gold",20).rotation.x=PI/2
	S.ball(parent,Vector3(0,-0.317,0.341),Vector3(0.951,0.623,0.513),IVORY,"satin",16)
	S.bar(parent,Vector3(-0.054,0.073,0.644),Vector3(0.054,0.073,0.644),0.019,S.GOLD,"gold")
	S.ball(parent,Vector3(0,-0.157,0.637),Vector3(0.472,0.226,0.379),"f59d22")
	S.box(parent,Vector3(0,-0.201,0.776),Vector3(0.261,0.027,0.087),"b95525",0.01)

func _raccoon(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.565,1.188,1.097),pigment)
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.529,0.402,-0.005),Vector3(0.482,0.494,0.256),"e2d8c9")
		S.ball(parent,Vector3(side*0.543,0.426,0.074),Vector3(0.327,0.312,0.191),EYE)
		S.ball(parent,Vector3(side*0.327,0.056,0.34),Vector3(0.748,0.542,0.426),"2c2932").rotation.z=-0.28*side
	S.ball(parent,Vector3(0,-0.203,0.492),Vector3(0.701,0.457,0.399),"ddcdba")
	S.ball(parent,Vector3(0,-0.117,0.678),Vector3(0.279,0.182,0.168),EYE,"glass")
	S.ball(parent,Vector3(0.042,-0.263,0.663),Vector3(0.274,0.123,0.042),"472433","cloth",14).rotation.z=-0.123
	S.box(parent,Vector3(0.085,-0.239,0.684),Vector3(0.093,0.064,0.036),IVORY,0.012).rotation.z=-0.1

func _gator(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.408,1.19,1.061),pigment)
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.286,0.294,0.288),Vector3(0.65,0.666,0.55),pigment)
	S.box(parent,Vector3(0,-0.288,0.365),Vector3(1.294,0.385,1.008),"dddf8b",0.18)
	S.box(parent,Vector3(0,-0.224,0.471),Vector3(1.242,0.101,0.909),"463334",0.049)
	S.box(parent,Vector3(0,-0.038,0.497),Vector3(1.355,0.345,0.949),pigment,0.168)
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.172,0.114,0.784),Vector3(0.127,0.087,0.153),"355f30")
		S.drum(parent,Vector3(side*0.421,-0.247,0.899),0.07,0.003,0.178,IVORY)

func pose(t: float, pace: float=0.0, swing: float=0.0, guard: float=0.0, cheer: float=0.0) -> void:
	var age = t+face_id*0.91
	var footfall = sin(age*14.0)*pace
	var bounce = absf(footfall)
	body.position.z=0.0
	body.position.y=0.482+sin(age*3)*0.015+bounce*0.086+cheer*absf(sin(age*5.1))*0.28
	body.rotation.x=pace*0.15-guard*0.16
	body.rotation.y=footfall*0.10-swing*0.61
	body.rotation.z=-swing*0.13+0.036*sin(age*2.8)
	head.rotation.z=sin(age*2.0)*0.067+0.07*footfall
	head.rotation.y=0.105*sin(age*1.8)-0.07*footfall+swing*0.45
	head.rotation.x=-0.13+0.041*sin(age*2.4)-pace*0.23
	expression(t,maxf(swing,guard),cheer)
	for i in 2:
		var side=2*i-1
		legs[i].rotation=Vector3(side*footfall*0.93-0.2*cheer,0,0)
		legs[i].position.y=0.06*maxf(0,footfall*side)
		arms[i].rotation=Vector3(-0.18-side*footfall*0.78-guard*1.24-cheer*2.31,0,0)
		arms[i].rotation.z=side*(0.35+sin(age*3.14)*0.058+cheer*0.69)
		if i==0:
			arms[i].rotation.x-=swing*1.95
			arms[i].rotation.z+=swing*0.54
			arms[i].rotation.y=swing*0.80

## Upper-body windup and loose limbs on impact. All pose offsets are
## evaluated from the live contest state so replay seeks never accumulate
## a rotation. The briefcase hangs from the hand even during a tumble.
func impact_pose(windup: float,stagger: float,air: float,t: float) -> void:
	var lift=clampf(air*7.0,0.0,1.0)
	var thrown=maxf(stagger,lift)
	var clock=air*16.0 if air>0 else t*17.0
	var roll=sin(clock+face_id)
	body.rotation.x-=windup*0.16+thrown*0.14
	body.rotation.y+=windup*0.44
	head.rotation.x+=0.27*thrown*roll
	head.rotation.z+=0.12*thrown*cos(clock-0.33)
	for i in 2:
		var side=2*i-1
		var shift=clock+i*PI
		arms[i].rotation.x-=thrown*(0.78+0.89*cos(shift))
		arms[i].rotation.z+=thrown*side*(0.91+0.42*sin(shift))
		legs[i].rotation.x+=side*thrown*(0.66*sin(shift*0.73)+0.32)
		legs[i].rotation.z=side*thrown*(0.29+0.18*cos(shift))
	arms[0].rotation.x+=windup*0.95
	arms[0].rotation.z-=windup*0.55
	arms[1].rotation.x-=windup*0.79
	case_prop.rotation=Vector3(0.18+windup*0.32+thrown*0.45*sin(clock-1.09),0,thrown*0.26*cos(clock*0.8))
