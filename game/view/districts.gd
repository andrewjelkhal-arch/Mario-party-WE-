extends RefCounted
## Bullion Bay miniatures. The roof stays with the site as the property
## grows. An entire parcel uses one mesh at each height, shared by the block.
const C=preload("res://core/config.gd")
const S=preload("res://view/sculpt.gd")
const Parts=preload("res://view/rigid_mesh.gd")
const CREAM="fff1cc"
const INK="11294a"
const GLASS=["2c6281","065058","902c50","4d3278","204476","8d4130","18564c","59402d"]
const RISE=0.452
static var star_mesh:ArrayMesh

static func _facet(face: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
	face.set_normal((c-a).cross(b-a).normalized())
	face.add_vertex(a)
	face.add_vertex(b)
	face.add_vertex(c)

static func star(parent: Node3D,p: Vector3,radius: float,paint: String=S.GOLD) -> MeshInstance3D:
	if not star_mesh:
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var center=Vector3.BACK*0.28
		var lip=Vector3.FORWARD*0.21
		for k in 10:
			var a=Vector3.UP.rotated(Vector3.FORWARD,k*TAU/10.0)*(1.0 if k%2==0 else 0.445)
			var b=Vector3.UP.rotated(Vector3.FORWARD,(k+1)*TAU/10.0)*(0.445 if k%2==0 else 1.0)
			_facet(st,center,a,b)
			_facet(st,lip,b+lip,a+lip)
			_facet(st,b,a,a+lip)
			_facet(st,b,a+lip,b+lip)
		st.index()
		star_mesh=st.commit()
	var n=S.item(parent,star_mesh,p,paint,"lit")
	n.scale=Vector3.ONE*radius
	n.rotation.x=-0.58
	return n

static func lighthouse(parent: Node3D,at: Vector3,size: float) -> Node3D:
	var n=S.group(parent,at)
	n.scale=Vector3.ONE*size
	for k in 4:
		var r=0.45-0.041*k
		S.drum(n,Vector3.UP*(0.166+0.33*k),r,r-0.041,0.337,"de4243" if k%2 else CREAM,"satin",10)
	S.drum(n,Vector3.UP*1.372,0.44,0.45,0.12,INK,"satin",10)
	S.drum(n,Vector3.UP*1.583,0.29,0.29,0.325,"ffda72","neon",10)
	S.drum(n,Vector3.UP*1.844,0.423,0.048,0.284,"e73745","satin",10)
	return n

static func leaves(parent: Node3D,at: Vector3,size: float) -> void:
	var n=S.group(parent,at)
	n.scale=Vector3.ONE*size
	S.bar(n,Vector3.ZERO,Vector3.UP*0.51,0.046,"255c42","satin",6)
	S.ball(n,Vector3(-0.174,0.433,0),Vector3(0.338,0.598,0.363),"78cc35","satin",8).rotation.z=0.856
	S.ball(n,Vector3(0.179,0.582,0),Vector3(0.41,0.691,0.381),"b5ed44","satin",8).rotation.z=-0.569

static func tent(parent: Node3D,at: Vector3,size: float) -> void:
	var n=S.group(parent,at)
	n.scale=Vector3.ONE*size
	S.drum(n,Vector3.UP*0.275,0.714,0.087,0.543,"e32d6d","satin",10)
	for k in 5:
		var v=Vector3.BACK.rotated(Vector3.UP,k*TAU/5.0)
		S.bar(n,v*0.623+Vector3.UP*0.04,v*0.071+Vector3.UP*0.539,0.096,CREAM,"satin",5)
	S.bar(n,Vector3.UP*0.515,Vector3.UP*0.916,0.034,INK,"satin",6)
	S.box(n,Vector3(0.17,0.813,0),Vector3(0.34,0.207,0.065),"ffcc36",0,"lit")

static func penthouse(d: int,level: int) -> ArrayMesh:
	var key="lot%d:%d"%[d,level]
	if not Parts.cache.has(key):
		var root=Node3D.new()
		var owned=level>=0
		var pigment=Color(C.DISTRICTS[d][1])
		var trim=Color(S.GOLD) if owned else pigment.lightened(0.37)
		var h=RISE*(level+1) if owned else 0.28
		var facade=GLASS[d] if not owned else "173d5a"
		S.box(root,Vector3.UP*(h*0.5),Vector3(1.08,h,0.848),facade,0.019,"glass")
		for k in maxi(1,level+1):
			var floor_h=h-k*RISE
			S.box(root,Vector3.UP*floor_h,Vector3(1.204,0.108,0.957),trim,0,"gold" if owned else "satin")
			for j in [-1,0,1]:
				S.box(root,Vector3(j*0.29,floor_h-(0.233 if owned else 0.17),0),Vector3(0.107,0.245 if owned else 0.157,0.866),
					"ffdc86" if owned else trim,0,"lit" if owned else "satin")
		S.box(root,Vector3.UP*(h+0.071),Vector3(1.058,0.042,0.831),pigment.darkened(0.18))
		var cap=S.group(root,Vector3.UP*(h+0.092))
		match d:
			0:
				lighthouse(cap,Vector3(-0.067,0,0),0.491)
				S.box(cap,Vector3(0.32,0.116,0.02),Vector3(0.31,0.234,0.456),CREAM)
				S.box(cap,Vector3(0.33,0.252,0.02),Vector3(0.357,0.091,0.51),"e73c47")
			1:
				# Teal processor with a bright square cooling core.
				S.box(cap,Vector3.UP*0.17,Vector3(0.799,0.35,0.664),INK,0.044)
				for j in [-1,0,1]:
					S.box(cap,Vector3(j*0.235,0.185,0),Vector3(0.096,0.144,0.801),"54ffda",0,"neon")
					S.box(cap,Vector3(0,0.17,j*0.212),Vector3(0.963,0.144,0.086),"54ffda",0,"lit")
				S.box(cap,Vector3.UP*0.379,Vector3(0.47,0.116,0.417),"4af2ca",0,"lit")
			2:tent(cap,Vector3.ZERO,0.81)
			3:
				for j in 3:
					S.box(cap,Vector3.UP*(0.058+0.111*j),Vector3(1.009-0.222*j,0.114,0.621-0.13*j),"6037ac" if j!=1 else "bd80f4")
				star(cap,Vector3(0,0.516,0.11),0.408)
			4:
				for j in 2:
					var x=0.49*j-0.263
					var top=0.657-0.23*j
					S.drum(cap,Vector3(x,top/2,0),0.211,0.186,top,CREAM,"satin",8)
					S.drum(cap,Vector3(x,top-0.156,0),0.203,0.203,0.144,"fe573a","satin",8)
					S.drum(cap,Vector3(x,top,0),0.164,0.164,0.037,INK,"satin",8)
			5:
				S.box(cap,Vector3.UP*0.264,Vector3(1.042,0.512,0.593),"ff542a",0.067)
				S.box(cap,Vector3(-0.24,0.544,0),Vector3(0.377,0.146,0.361),CREAM)
				var lens=S.group(cap,Vector3(0.074,0.295,0.24))
				lens.rotation.x=1.067
				S.drum(lens,Vector3.ZERO,0.255,0.281,0.31,INK,"satin",10)
				S.drum(lens,Vector3.UP*0.173,0.17,0.124,0.08,"42e3fb","lit",10)
			6:
				S.ball(cap,Vector3.UP*0.057,Vector3(0.98,0.543,0.84),"36c8a9","glass",10)
				leaves(cap,Vector3.UP*0.12,0.878)
			7:
				for x in [-0.386,-0.127,0.127,0.386]:
					S.drum(cap,Vector3(x,0.196,0.12),0.086,0.086,0.403,CREAM,"satin",6)
				S.box(cap,Vector3.UP*0.39,Vector3(1.101,0.122,0.742),CREAM)
				for side in [-1,1]:
					S.box(cap,Vector3(side*0.25,0.564,0),Vector3(0.617,0.131,0.721),S.GOLD,0,"gold").rotation.z=-side*0.477
		Parts.join(root,key)
		root.free()
	return Parts.cache[key]
