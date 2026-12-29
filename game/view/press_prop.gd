extends SubViewport
## Ten props in the same light and lacquer as the city. Bake the pieces of a
## card on its first draw, keep the mesh by event, never by player or match.
const S=preload("res://view/sculpt.gd")
const Part=preload("res://view/rigid_mesh.gd")
const Sites=preload("res://view/districts.gd")
const Light=preload("res://view/light.gd")
const C=preload("res://core/config.gd")
const INK="142745"
const RED="ef3632"
const AQUA="10c69c"
const GOLD="ffad18"
const CREAM="fff3cd"
const CHROME="b0e2ec"
var pivot: Node3D
var shape: Node3D
var index=-1
var proportion=1.0
var was_still=false

func quality(high: bool) -> void:
	size=Vector2i(392,392) if high else Vector2i(232,232)
	msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	was_still=false

func setup(high: bool) -> void:
	own_world_3d=true
	transparent_bg=true
	quality(high)
	var studio=S.group(self)
	var env=Light.studio(studio,"102842",false,false).environment
	env.tonemap_exposure=0.902
	env.adjustment_saturation=1.129
	Light.camera(studio,Vector3(0,2.416,7.0),Vector3.ZERO,3.3)
	pivot=S.group(studio)
	shape=S.group(pivot)

func update_event(id: int,age: float,still: bool) -> void:
	if index!=id:
		index=id
		was_still=false
		_install()
	if still and was_still:return
	was_still=still
	var t=0.92 if still else age
	var wave=0.0 if still else sin(t*2.86)
	var entry=0.0 if still else exp(-t*10.6)*cos(t*13.2)
	pivot.rotation=Vector3(-0.08+0.061*wave,0.19+0.269*sin(t*1.798)-0.849*entry,0.067+0.04*wave-0.18*entry)
	pivot.position.y=0.06*wave-0.1*entry
	pivot.scale=Vector3.ONE*proportion*(1.0-0.32*entry)
	render_target_update_mode=SubViewport.UPDATE_ONCE if still else SubViewport.UPDATE_ALWAYS

func _install() -> void:
	var key="headline-%d"%index
	if not Part.cache.has(key):
		# Do not include the prior baked model in a new card.
		for p in shape.get_children():p.free()
		match index:
			0:_crash()
			1:_expenses()
			2:_bonus()
			3:_dividend()
			4:_tax()
			5:_merger()
			6:_tip()
			7:_grant()
			8:_trophy()
			9:_blame()
	Part.join(shape,key)
	var box=Part.cache[key].get_aabb()
	proportion=2.495/box.get_longest_axis_size()
	shape.position=-box.get_center()

func _coin(at: Vector3,r: float,angle: float=0.0) -> void:
	var root=S.group(shape,at)
	root.rotation=Vector3(1.295,angle,0.128)
	S.drum(root,Vector3.ZERO,r,r,r*0.302,GOLD,"gold",24)
	for side in [-1,1]:
		S.ring(root,Vector3.UP*(side*r*0.15),r*0.885,r*0.072,"ffd85e","gold",24)
	var mark=Sites.star(root,Vector3.UP*(r*0.168),r*0.697,"ffe384")
	mark.rotation.x=-PI/2

func _pointer(a: Vector3,b: Vector3,col: String,weight: float=1.0) -> void:
	var dir=a.direction_to(b)
	var tip=b-0.24*weight*dir
	var edge=Vector3.BACK.cross(dir)
	S.bar(shape,a,tip,0.093*weight,col,"satin")
	for side in [-1,1]:
		S.bar(shape,b-dir*0.367*weight+edge*side*0.34*weight,b,0.121*weight,col,"satin")
	S.ball(shape,b,Vector3.ONE*(0.238*weight),col,"satin",10)

func _crash() -> void:
	S.box(shape,Vector3(0,-0.889,-0.24),Vector3(2.57,0.25,1.135),INK,0.104)
	for j in 4:
		var h=[1.933,1.334,1.545,0.671][j]
		var x=(j-1.5)*0.57
		S.box(shape,Vector3(x,h*0.5-0.776,-0.32),Vector3(0.475,h,0.619),"13b6ce" if j%2==0 else "1265b5",0.065,"glass")
		for k in floori(h/0.255):
			S.box(shape,Vector3(x,-0.619+k*0.246,-0.019),Vector3(0.315,0.083,0.039),CHROME)
	var path=[Vector3(-1.156,1.382,0.31),Vector3(-0.186,0.258,0.31),Vector3(0.248,0.651,0.31)]
	for j in 2:
		S.bar(shape,path[j],path[j+1],0.118,RED,"satin")
		S.ball(shape,path[j+1],Vector3.ONE*0.234,RED,"satin",10)
	_pointer(path[2],Vector3(1.153,-0.493,0.31),RED,1.23)

func _expenses() -> void:
	# The board of directors would like a word about lunch.
	S.drum(shape,Vector3.DOWN*0.857,1.148,1.381,0.179,CREAM,"satin",32)
	S.ring(shape,Vector3.DOWN*0.758,1.267,0.042,RED,"satin",32)
	S.ball(shape,Vector3.DOWN*0.617,Vector3(1.906,0.469,1.906),"da6f22","satin",24)
	S.drum(shape,Vector3.DOWN*0.339,0.968,0.923,0.194,"71321c","cloth",24)
	for k in 9:
		var v=Vector3.BACK.rotated(Vector3.UP,k*TAU/9)
		S.ball(shape,v*0.821+Vector3.DOWN*0.166,Vector3(0.659,0.232,0.579),"70b639","satin",12)
	S.drum(shape,Vector3.DOWN*0.032,0.972,0.984,0.182,RED,"satin",24)
	S.box(shape,Vector3.UP*0.068,Vector3(1.668,0.147,1.678),"ffb025",0.065).rotation.y=0.341
	S.ball(shape,Vector3.UP*0.198,Vector3(2.017,0.877,2.03),"f6902e","satin",24)
	for k in 14:
		var p=Vector3.BACK.rotated(Vector3.UP,k*2.4)*sqrt(k/16.0)
		var seed_at=p+Vector3.UP*(0.192+0.44*sqrt(1-p.length_squared()))
		S.ball(shape,seed_at,Vector3(0.093,0.052,0.158),CREAM,"satin",8).rotation.y=k*2.27
	S.drum(shape,Vector3.UP*0.974,0.028,0.028,1.128,"7a4e37","satin",8)
	S.box(shape,Vector3(0.41,1.283,0),Vector3(0.862,0.443,0.083),RED,0.039)
	Sites.star(shape,Vector3(0.39,1.27,0.051),0.211,CREAM).rotation.x=0.0

func _bonus() -> void:
	S.box(shape,Vector3(0,-0.32,0),Vector3(1.95,1.153,1.678),"ce234c",0.095)
	S.box(shape,Vector3(0,-0.32,0),Vector3(0.416,1.197,1.702),GOLD,0.034,"gold")
	S.box(shape,Vector3(0,-0.32,0),Vector3(1.967,1.173,0.416),GOLD,0.031,"gold")
	S.box(shape,Vector3.UP*0.26,Vector3(1.851,0.164,1.467),"73132d",0.076)
	var lid=S.group(shape,Vector3(-0.214,0.89,-0.19))
	lid.rotation=Vector3(0.31,-0.16,-0.194)
	S.box(lid,Vector3.ZERO,Vector3(2.103,0.344,1.776),"fb3159",0.067)
	S.box(lid,Vector3.ZERO,Vector3(0.433,0.377,1.823),"ffcd22",0.032,"gold")
	S.box(lid,Vector3.ZERO,Vector3(2.155,0.375,0.435),"ffcd22",0.034,"gold")
	for side in [1,-1]:
		var bow=S.ring(lid,Vector3(side*0.368,0.451,0),0.347,0.112,GOLD,"gold",18)
		bow.rotation=Vector3(1.28,0,side*0.45)
		bow.scale*=Vector3(1.272,1.0,0.727)
	S.ball(lid,Vector3(0,0.35,0.029),Vector3(0.49,0.476,0.435),"ffbf31","gold",14)
	_coin(Vector3(0.572,0.588,0.866),0.409,-0.26)
	_coin(Vector3(-0.944,0.389,0.815),0.343,0.26)
	_coin(Vector3(1.102,1.356,0.102),0.293,-0.471)

func _dividend() -> void:
	S.drum(shape,Vector3.DOWN*0.728,0.43,0.629,0.845,"df522c","satin",16)
	S.drum(shape,Vector3.DOWN*0.343,0.704,0.706,0.244,"ff7a28","satin",16)
	S.drum(shape,Vector3.DOWN*0.219,0.597,0.598,0.047,"4c271a","cloth",14)
	S.bar(shape,Vector3.DOWN*0.314,Vector3.UP*1.222,0.092,"4a8f27","satin",8)
	for side in [-1,1]:
		var h=0.389+side*0.236
		var tip=Vector3(side*0.889,h+0.231,0.153)
		S.bar(shape,Vector3.UP*(h-0.24),tip,0.068,"428421","satin",8)
		S.ball(shape,Vector3(0.49*side,h+0.195,0),Vector3(0.439,0.873,0.294),"7cc323","satin",14).rotation.z=-side*0.534
		S.ball(shape,Vector3(0.686*side,h-0.046,0),Vector3(0.268,0.732,0.398),"54b034","satin",14).rotation.z=-side*1.844
		_coin(tip,0.445,-side*0.358)
	_coin(Vector3(0,1.365,0),0.58,-0.174)
	Sites.star(shape,Vector3(0,-0.712,0.544),0.305).rotation.x=-0.164

func _tax() -> void:
	# A bent iron magnet intercepts the boss's loose change.
	var magnet=S.group(shape,Vector3(-0.514,-0.212,0))
	magnet.rotation.z=-1.011
	var last=Vector3.LEFT*0.569
	for k in range(1,13):
		var p=Vector3.LEFT.rotated(Vector3.BACK,PI*k/12.0)*0.569
		S.bar(magnet,last,p,0.262,RED,"satin",12)
		S.ball(magnet,p,Vector3.ONE*0.521,RED,"satin",12)
		last=p
	for side in [-1,1]:
		var x=0.569*side
		S.drum(magnet,Vector3(x,0.409,0),0.26,0.26,0.862,RED,"satin",12)
		S.drum(magnet,Vector3(x,1.043,0),0.268,0.268,0.466,CHROME,"glass",12)
		S.drum(magnet,Vector3(x,0.813,0),0.271,0.271,0.079,INK,"satin",12)
		for k in 2:
			var p=Vector3(x-0.351+0.068*side,1.473,0.126)
			if k:
				p.x=x+0.295
			S.bar(magnet,p,p+Vector3((0.186 if k else -0.166),0.345,0),0.043,"ffdd47","lit",6)
	_coin(Vector3(1.532,0.286,0.222),0.475,-0.642)
	_coin(Vector3(0.588,1.384,0.364),0.368,0.126)
	_coin(Vector3(1.587,1.471,-0.32),0.244,0.454)

func _merger() -> void:
	for side in [-1,1]:
		var tower=S.group(shape,Vector3(side*0.66,-1.096,side*0.14))
		tower.rotation.y=side*0.309
		var color=RED if side==1 else AQUA
		var floors=3 if side==1 else 4
		S.box(tower,Vector3.UP*(0.235*floors),Vector3(0.976,0.47*floors,0.991),INK,0.049,"glass")
		for i in floors:
			var y=0.47*i
			S.box(tower,Vector3.UP*y,Vector3(1.081,0.123,1.075),color,0.031)
			for n in [-1,0,1]:
				S.box(tower,Vector3(0.293*n,y+0.253,0),Vector3(0.188,0.225,1.004),CREAM,0,"lit")
				S.box(tower,Vector3(0,y+0.253,0.293*n),Vector3(0.997,0.225,0.161),color,0,"lit")
		var top=Vector3.UP*(0.47*floors)
		S.box(tower,top,Vector3(1.109,0.143,1.096),color,0.049)
		S.box(tower,top+Vector3.UP*0.177,Vector3(0.596,0.304,0.541),color,0.043)
	_pointer(Vector3(1.221,-0.598,1.096),Vector3(-0.91,-0.598,1.096),GOLD,1.186)
	_pointer(Vector3(-1.053,0.518,1.096),Vector3(1.164,0.518,1.096),GOLD,1.186)

func _tip() -> void:
	var horn=S.group(shape,Vector3(-0.335,0.296,0))
	horn.rotation=Vector3(0.192,-0.76,-1.224)
	S.box(horn,Vector3(0.729,-0.42,0),Vector3(1.425,0.356,0.369),INK,0.107).rotation.z=-0.196
	S.box(horn,Vector3(0.571,-0.308,0),Vector3(0.287,0.37,0.19),RED,0.063)
	S.drum(horn,Vector3.DOWN*0.504,0.42,0.43,0.579,"2479ae","satin",18)
	S.drum(horn,Vector3.UP*0.308,0.404,0.968,1.157,CREAM,"satin",24)
	S.drum(horn,Vector3.UP*0.92,1.055,1.055,0.243,RED,"satin",24)
	S.drum(horn,Vector3.UP*1.051,0.921,0.921,0.027,INK,"satin",24)
	S.drum(horn,Vector3.UP*1.222,0.386,0.211,0.344,"d7dacf","satin",16)
	for j in [-1,0,1]:
		var start=Vector3(j*0.693,1.569,-0.222)
		S.bar(horn,start,start+Vector3(j*0.279,0.505,0),0.069,"ffca37","lit",8)
	S.ball(horn,Vector3.DOWN*0.771,Vector3(0.869,0.324,0.871),INK,"satin",16)

func _grant() -> void:
	# Safety first. The grant pays for the whole floor.
	var tool=S.group(shape,Vector3(-0.185,0,0))
	tool.rotation.z=-0.541
	S.drum(tool,Vector3.UP*0.053,0.134,0.168,2.52,INK,"satin",10)
	S.drum(tool,Vector3.DOWN*0.405,0.204,0.189,1.616,RED,"satin",10)
	S.box(tool,Vector3.UP*1.133,Vector3(1.758,0.527,0.608),CHROME,0.127,"glass")
	S.box(tool,Vector3.UP*1.138,Vector3(0.533,0.556,0.648),"376389",0.051)
	for x in [-0.809,0.809]:
		S.box(tool,Vector3(x,1.151,0),Vector3(0.194,0.633,0.654),INK,0.056)
	var hat=S.group(shape,Vector3(-0.338,-0.813,0.766))
	hat.rotation.y=-0.64
	var dome=SphereMesh.new()
	dome.radius=0.922
	dome.height=0.926
	dome.radial_segments=22
	dome.rings=9
	dome.is_hemisphere=true
	S.item(hat,dome,Vector3.ZERO,GOLD,"gold")
	S.ball(hat,Vector3(0,-0.078,0.258),Vector3(2.038,0.233,2.444),"ffc722","satin",22)
	S.drum(hat,Vector3.DOWN*0.201,0.905,0.9,0.169,INK,"satin",18)
	S.box(hat,Vector3(0,0.737,0),Vector3(0.345,0.475,0.963),"ffbd13",0.143)
	Sites.star(hat,Vector3(0,0.391,0.816),0.364,CREAM).rotation.x=-0.36

func _trophy() -> void:
	S.box(shape,Vector3.DOWN*1.142,Vector3(1.661,0.42,1.241),INK,0.104)
	S.box(shape,Vector3(0,-1.129,0.628),Vector3(1.018,0.237,0.071),"f9b545",0.031,"gold")
	S.drum(shape,Vector3.DOWN*0.861,0.698,0.315,0.207,GOLD,"gold",20)
	S.drum(shape,Vector3.DOWN*0.558,0.189,0.217,0.504,GOLD,"gold",14)
	for side in [-1,1]:
		var handle=S.ring(shape,Vector3(side*0.777,0.468,0),0.48,0.139,GOLD,"gold",22)
		handle.rotation.x=PI/2
		handle.scale.z*=1.1
		S.box(shape,Vector3(side*0.843,-0.284,-0.283),Vector3(0.318,1.2,0.111),RED,0.053).rotation.z=side*0.237
	S.drum(shape,Vector3.UP*0.345,0.45,0.957,1.383,GOLD,"gold",26)
	S.drum(shape,Vector3.UP*1.02,0.968,0.968,0.147,"ffd043","gold",26)
	S.drum(shape,Vector3.UP*1.109,0.843,0.803,0.027,"ae5817","gold",24)
	Sites.star(shape,Vector3(0,0.454,0.779),0.536,CREAM).rotation.x=-0.29

func _blame() -> void:
	# Oversized foam hand with an accusing finger.
	var hand=S.group(shape)
	hand.rotation.z=-0.147
	S.box(hand,Vector3(-0.448,0.005,-0.201),Vector3(1.293,1.454,0.598),"b61939",0.249)
	S.box(hand,Vector3(-0.717,-0.875,-0.214),Vector3(1.053,0.625,0.824),RED,0.168)
	S.box(hand,Vector3(-0.718,-1.039,-0.213),Vector3(1.073,0.157,0.839),CREAM,0.069)
	S.box(hand,Vector3(0.258,0.613,-0.156),Vector3(2.679,0.604,0.596),RED,0.289)
	for k in 3:
		var y=0.242-0.365*k
		S.box(hand,Vector3(0.063-0.112*k,y,0.025),Vector3(0.757,0.403,0.671),RED,0.174)
	S.box(hand,Vector3(-0.554,0.151,0.314),Vector3(1.091,0.58,0.499),"ff5339",0.232).rotation.z=0.921
	Sites.star(hand,Vector3(-0.742,-0.543,0.205),0.255,CREAM).rotation.x=0
	for j in [-1,0,1]:
		var v=Vector3.RIGHT.rotated(Vector3.BACK,j*0.929)
		var p=Vector3(1.44,0.63,-0.14)
		S.bar(hand,p+v*0.411,p+v*0.933,0.089,"ffca22","lit",10)
