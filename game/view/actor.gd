extends Node3D
## Articulated executives. Local +Z is forward. The planted foot is y = 0.
const S=preload("res://view/sculpt.gd")
const MeshPart=preload("res://view/rigid_mesh.gd")
const C=preload("res://core/config.gd")
const SKIN=["f48079","ec7025","303140","f9eaeb","558dba","232841","8e8281","73ae4d"]
const TAILOR=["253055","ca3938","08756e","7f499d","194b82","b7346c","365d48","aa542e"]
const TRIM=["ed3036","ffe2ac","4de7bd","f64d8e","ebc13e","ffbccd","a6dd58","ffcf5f"]
const EYE="191424"
const IVORY="fff3d9"
const BOOT="262132"
var face_id=0
var body: Node3D
var head: Node3D
var legs=[]
var arms=[]
var eyes=[]
var tail: Node3D
var case_prop: Node3D
var rescue: Node3D
var hat: Node3D
var pigment: String
var coat: String
var tie: String

func build(who: int, with_case: bool=false, temp: bool=false) -> void:
	face_id=who
	pigment=SKIN[who]
	coat="5c606d" if temp else TAILOR[who]
	tie=S.GOLD if temp else TRIM[who]
	body=S.group(self,Vector3(0,0.48,0),"Torso")
	_suit()
	head=S.group(body,Vector3(0,1.02,0.025),"Head")
	var face=S.group(head)
	match face_id:
		0:_boar(face)
		1:_fox(face)
		2:_cat(face)
		3:_rabbit(face)
		4:_shark(face)
		5:_penguin(face)
		6:_raccoon(face)
		7:_gator(face)
	MeshPart.join(face,"face%d"%who)
	for i in eyes.size():MeshPart.join(eyes[i],"eyes%d-%d"%[who,i])
	if temp:
		hat=S.group(head,Vector3(0,0.47,0))
		S.ball(hat,Vector3.ZERO,Vector3(1.4,0.55,1.12),S.GOLD)
		S.box(hat,Vector3(0,-0.055,0.2),Vector3(1.53,0.13,1.00),S.GOLD,0.06)
		S.box(hat,Vector3(0,0.08,0.34),Vector3(0.33,0.14,0.34),S.BRASS,0.04)
		MeshPart.join(hat,"proxy")
	if with_case:
		_case()
		MeshPart.join(case_prop,"case")
		_chute()

func _suit() -> void:
	var suit=S.group(body)
	S.ball(suit,Vector3(0,0.03,0),Vector3(0.84,0.44,0.65),coat,"cloth")
	S.box(suit,Vector3(0,0.37,0),Vector3(0.97,0.94,0.78),coat,0.26,"cloth")
	S.ball(suit,Vector3(0,0.32,0.03),Vector3(1.04,1.02,0.81),coat,"cloth")
	S.box(suit,Vector3(0,0.60,0.382),Vector3(0.36,0.36,0.08),IVORY,0.03).rotation.z=PI/4
	S.drum(suit,Vector3(0,0.325,0.453),0.093,0.043,0.36,tie,"satin",4)
	S.box(suit,Vector3(0,0.53,0.467),Vector3(0.135,0.14,0.09),tie,0.02).rotation.z=PI/4
	for side in [-1,1]:
		var lapel=Color(coat).lightened(0.11)
		S.box(suit,Vector3(side*0.211,0.485,0.388),Vector3(0.12,0.59,0.064),lapel,0.025).rotation.z=-side*0.53
		S.box(suit,Vector3(side*0.284,0.533,0.373),Vector3(0.18,0.16,0.07),lapel,0.02).rotation.z=side*0.32
		for h in [0.064,0.212]:
			S.ball(suit,Vector3(side*0.14,h,0.414),Vector3(0.066,0.066,0.044),S.GOLD,"gold",12)
		var leg=S.group(body,Vector3(side*0.232,0,0))
		legs.append(leg)
		S.box(leg,Vector3(0,-0.175,0),Vector3(0.365,0.39,0.42),Color(coat).darkened(0.21),0.11,"cloth")
		S.box(leg,Vector3(0,-0.34,0.064),Vector3(0.395,0.256,0.57),BOOT,0.118,"glass")
		S.box(leg,Vector3(0,-0.448,0.064),Vector3(0.39,0.069,0.55),"151322",0.03)
		var arm=S.group(body,Vector3(side*0.45,0.628,0))
		arms.append(arm)
		S.ball(arm,Vector3(0,-0.232,0),Vector3(0.367,0.762,0.435),coat,"cloth")
		S.drum(arm,Vector3(0,-0.477,0.033),0.18,0.18,0.107,IVORY)
		S.ball(arm,Vector3(side*0.169,-0.473,0.035),Vector3.ONE*0.07,S.GOLD,"gold",10)
		var paw = EYE if face_id==1 or face_id==6 else pigment
		S.ball(arm,Vector3(0,-0.641,0.088),Vector3(0.362,0.364,0.41),paw)
		S.ball(arm,Vector3(-side*0.10,-0.6,0.208),Vector3(0.18,0.20,0.19),paw)
		var wardrobe="%d.%d.%s"%[face_id,side,coat]
		MeshPart.join(leg,"leg"+wardrobe)
		MeshPart.join(arm,"arm"+wardrobe)
	MeshPart.join(suit,"suit%d.%s"%[face_id,coat])

func _case() -> void:
	case_prop=S.group(arms[0],Vector3(0,-0.704,0.095))
	S.ring(case_prop,Vector3.DOWN*0.084,0.133,0.031,S.GOLD,"gold",16).rotation.x=PI/2
	S.box(case_prop,Vector3(0,-0.448,0),Vector3(0.245,0.596,0.87),"6f3225",0.055)
	S.box(case_prop,Vector3(0,-0.448,0),Vector3(0.25,0.073,0.895),"351d21",0.022)
	for k in [-1,1]:
		S.box(case_prop,Vector3(0,-0.212,k*0.253),Vector3(0.261,0.124,0.103),S.GOLD,0.021,"gold")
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

func _earnest(parent: Node3D, spread: float=0.255, height: float=0.08, z: float=0.47, white: String=IVORY, eyebrow: String=EYE) -> void:
	for side in [-1,1]:
		var eye=S.group(head,Vector3(spread*side,height,z))
		eyes.append(eye)
		eye.rotation.y=side*0.26
		S.ball(eye,Vector3.ZERO,Vector3(0.386,0.365,0.163),white)
		S.ball(eye,Vector3(-0.042*side,-0.007,0.066),Vector3(0.156,0.226,0.088),EYE,"glass")
		S.ball(eye,Vector3(-0.041*side-0.027,0.048,0.106),Vector3.ONE*0.049,"ffffff","lit",10)
		var brow=S.box(parent,Vector3(spread*side,height+0.165,z+0.035),Vector3(0.429,0.112,0.115),eyebrow,0.052)
		brow.rotation.z=0.31*side
		brow.rotation.y=0.27*side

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
	S.ball(parent,Vector3(0.075,-0.258,0.797),Vector3(0.227,0.046,0.054),EYE).rotation.z=0.21
	_earnest(parent,0.261,0.115,0.479,IVORY,"722920")

func _cat(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.458,1.158,1.063),pigment)
	_ears(parent,0.476,0.443,"ec8682")
	_earnest(parent,0.268,0.074,0.468,"ffd253","1a1721")
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.135,-0.153,0.467),Vector3(0.354,0.239,0.234),"454151")
		for k in 2:
			S.bar(parent,Vector3(side*0.32,-0.154,0.48),Vector3(side*0.818,-0.105-k*0.17,0.475),0.009,"eee8cd")
	S.ball(parent,Vector3(0,-0.099,0.577),Vector3(0.141,0.09,0.083),"f7818e")

func _rabbit(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.3,1.25,1.06),pigment)
	for side in [-1,1]:
		var ear=S.group(parent,Vector3(0.269*side,0.686,-0.075))
		ear.rotation.z=-side*0.248
		S.ball(ear,Vector3.ZERO,Vector3(0.40,1.031,0.314),pigment)
		S.ball(ear,Vector3(0,0.001,0.101),Vector3(0.217,0.823,0.142),"ef89aa")
		S.ball(parent,Vector3(0.375*side,-0.159,0.365),Vector3(0.237,0.115,0.128),"ffadb4")
		S.box(parent,Vector3(0.071*side,-0.31,0.491),Vector3(0.124,0.174,0.122),"fffdee",0.04)
	_earnest(parent,0.236,0.083,0.463,IVORY,"733750")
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
	_earnest(parent,0.36,0.15,0.445)

func _penguin(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.344,1.397,1.21),pigment)
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.192,-0.093,0.28),Vector3(0.789,1.034,0.656),IVORY)
		S.ring(parent,Vector3(side*0.256,0.077,0.646),0.224,0.022,S.GOLD,"gold",20).rotation.x=PI/2
	_earnest(parent,0.246,0.077,0.553,IVORY,"342036")
	S.ball(parent,Vector3(0,-0.157,0.637),Vector3(0.472,0.226,0.379),"f59d22")
	S.box(parent,Vector3(0,-0.201,0.776),Vector3(0.261,0.027,0.087),"b95525",0.01)

func _raccoon(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.565,1.188,1.097),pigment)
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.529,0.402,-0.005),Vector3(0.482,0.494,0.256),"e2d8c9")
		S.ball(parent,Vector3(side*0.543,0.426,0.074),Vector3(0.327,0.312,0.191),EYE)
		S.ball(parent,Vector3(side*0.327,0.056,0.34),Vector3(0.748,0.542,0.426),"2c2932").rotation.z=-0.28*side
	_earnest(parent,0.292,0.067,0.515,IVORY,"edddd1")
	S.ball(parent,Vector3(0,-0.203,0.492),Vector3(0.701,0.457,0.399),"ddcdba")
	S.ball(parent,Vector3(0,-0.117,0.678),Vector3(0.279,0.182,0.168),EYE,"glass")

func _gator(parent: Node3D) -> void:
	S.ball(parent,Vector3.ZERO,Vector3(1.408,1.19,1.061),pigment)
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.286,0.294,0.288),Vector3(0.65,0.666,0.55),pigment)
	_earnest(parent,0.277,0.237,0.523,"ffdf60","356939")
	S.box(parent,Vector3(0,-0.288,0.365),Vector3(1.294,0.385,1.008),"dddf8b",0.18)
	S.box(parent,Vector3(0,-0.216,0.48),Vector3(1.263,0.086,0.908),"463334",0.036)
	S.box(parent,Vector3(0,-0.038,0.497),Vector3(1.355,0.345,0.949),pigment,0.168)
	for side in [-1,1]:
		S.ball(parent,Vector3(side*0.172,0.114,0.784),Vector3(0.127,0.087,0.153),"355f30")
		S.drum(parent,Vector3(side*0.421,-0.247,0.899),0.07,0.003,0.178,IVORY)

func pose(t: float, pace: float=0.0, swing: float=0.0, guard: float=0.0, cheer: float=0.0) -> void:
	var age = t+face_id*0.91
	var footfall = sin(age*14.0)*pace
	var bounce = absf(footfall)
	body.position.y=0.482+sin(age*3)*0.015+bounce*0.086+cheer*absf(sin(age*5.1))*0.28
	body.rotation.x=pace*0.15-guard*0.16
	body.rotation.y=footfall*0.10-swing*0.61
	body.rotation.z=-swing*0.13+0.036*sin(age*2.8)
	head.rotation.z=sin(age*2.0)*0.067+0.07*footfall
	head.rotation.y=0.105*sin(age*1.8)-0.07*footfall+swing*0.45
	head.rotation.x=-0.13+0.041*sin(age*2.4)-pace*0.23
	var blink=clampf(absf(fmod(age+0.05,3.07)-1.43)*18.0,0.08,1.0)
	for eye in eyes:
		eye.scale.y=blink
	for i in 2:
		var side=2*i-1
		legs[i].rotation.x=side*footfall*0.93-0.2*cheer
		legs[i].position.y=0.06*maxf(0,footfall*side)
		arms[i].rotation.x=-0.18-side*footfall*0.78-guard*1.24-cheer*2.31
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
	case_prop.rotation.x=0.18+windup*0.32+thrown*0.45*sin(clock-1.09)
	case_prop.rotation.z=thrown*0.26*cos(clock*0.8)
