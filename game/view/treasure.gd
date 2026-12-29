extends Node3D
## A recessed vault at the end of every mine. The mechanism is a function
## of the camera's distance to the gem, including when seeking backwards.
const S=preload("res://view/sculpt.gd")
const Rig=preload("res://view/rigid_mesh.gd")
const Mine=preload("res://arenas/mine.gd")
const TOWARD_EYE=Vector3.BACK
const CENTER=Vector3(0,2.012,-1.48)
const BRASS="ca7a29"
const MINT="49ffb8"
const SHELL="20324b"
const INSET="09172d"
const FACETS=10
const STEP=TAU/FACETS
static var stone: ArrayMesh
var wings=[]
var dial: Node3D
var jewel: MeshInstance3D
var glow: OmniLight3D

func build() -> void:
	var frame=S.group(self,CENTER)
	var case_id="gem_vault"
	if not Rig.cache.has(case_id):_housing(frame)
	Rig.join(frame,case_id)
	dial=S.group(self,CENTER+TOWARD_EYE*0.30)
	if not Rig.cache.has("gem_dial"):_clockwork(dial)
	Rig.join(dial,"gem_dial")
	for k in 2:
		var leaf=S.group(self)
		if not Rig.cache.has("gem_shutter"):_shutter(leaf)
		Rig.join(leaf,"gem_shutter")
		# Turning the left leaf around Z keeps triangle winding intact.
		if k==0:leaf.rotation.z=PI
		wings.append(leaf)
	if not stone:_cut()
	jewel=MeshInstance3D.new()
	jewel.mesh=stone
	jewel.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(jewel)
	glow=OmniLight3D.new()
	glow.omni_range=5.34
	glow.light_color=Color("5bffc5")
	glow.position=Vector3(0,2.6,0.42)
	add_child(glow)
	visible=false

func advance(delta_rows: float,t: float,reduced: bool) -> void:
	# The first view is almost 28 m down the tunnel, beyond the far fog.
	visible=delta_rows> -5.0
	if not visible:return
	position.z=delta_rows*Mine.STRIDE
	var open=1.0 if reduced else smoothstep(-1.02,-0.50,delta_rows)
	for k in 2:
		wings[k].position=Vector3((k*2-1)*(0.002+3.02*open),CENTER.y,0.23)
	dial.rotation.z=0.0 if reduced else open*0.474+0.072*t
	jewel.visible=open>0.055
	jewel.position=Vector3(0,2.067+(0.0 if reduced else sin(t*4.5)*0.077),lerpf(-0.73,0.13,open))
	jewel.rotation.y=0.517 if reduced else t*1.425
	jewel.scale=Vector3.ONE*lerpf(0.54,1.239,open)
	glow.light_energy=0.788*open

static func _disk(base: Node3D,z: float,r: float,thickness: float,tone: String,finish: String="gold"):
	S.drum(base,TOWARD_EYE*z,r,r,thickness,tone,finish,48).rotation.x=PI/2

static func _housing(frame: Node3D):
	S.box(frame,-TOWARD_EYE*0.3,Vector3(10.0,6.52,0.43),INSET)
	_disk(frame,-0.052,2.68,0.33,SHELL)
	_disk(frame,0.045,2.438,0.255,BRASS)
	_disk(frame,0.113,2.331,0.311,INSET,"cloth")
	for side in [-1,1]:
		var wing=S.group(frame,Vector3(3.177*side,0.119,0.011))
		S.box(wing,Vector3.ZERO,Vector3(0.728,5.12,0.25),SHELL)
		for j in 3:
			S.box(wing,Vector3((j-1)*0.224,0,0.15),Vector3(0.097,4.826,0.075),BRASS,0,"gold")
		for sign_y in [-1,1]:
			S.box(wing,Vector3(0,sign_y*1.681,0.211),Vector3(0.817,0.228,0.204),S.GOLD,0.0,"gold")
		for k in 3:
			var b=S.group(wing,Vector3(-0.67*side,(1-k)*0.267,0.226))
			S.box(b,Vector3.ZERO,Vector3(2.417-k*0.416,0.233,0.166),"432640")
			S.box(b,TOWARD_EYE*0.107,Vector3(2.278-k*0.416,0.124,0.066),S.GOLD,0,"lit")
		S.box(wing,TOWARD_EYE*0.423,Vector3(0.528,0.528,0.104),INSET).rotation.z=PI/4
		S.box(wing,TOWARD_EYE*0.493,Vector3(0.326,0.326,0.051),MINT,0,"neon").rotation.z=PI/4
	S.ring(frame,TOWARD_EYE*0.279,2.441,0.079,S.GOLD,"lit",48).rotation.x=PI/2
	S.ring(frame,TOWARD_EYE*0.358,2.021,0.042,MINT,"neon",48).rotation.x=PI/2
	for k in 16:
		var joint=S.group(frame)
		joint.rotation.z=k*TAU/16
		var p=Vector3(0,2.529,0.333)
		S.drum(joint,p,0.131,0.103,0.124,BRASS,"gold",6).rotation.x=PI/2
		S.drum(joint,p+TOWARD_EYE*0.071,0.068,0.065,0.037,"ffe49a","lit",6).rotation.x=PI/2

static func _clockwork(root: Node3D) -> void:
	for j in 40:
		var arm=S.group(root)
		arm.rotation.z=TAU*j/40
		var big=j%5==0
		S.box(arm,Vector3(0,2.208,0.08),Vector3(0.163 if big else 0.084,0.24 if big else 0.132,0.101),S.GOLD if big else "ed9c49",0,"lit" if big else "gold")
		if j%2==1:continue
		S.drum(arm,Vector3(0,1.13,-0.004),0.031,0.092,1.565,"2d7577" if j%4==0 else "124e60","lit",3).scale.z=0.14

static func _shutter(leaf: Node3D) -> void:
	S.box(leaf,Vector3(1.54,0,0),Vector3(3.08,5.981,0.224),SHELL)
	S.box(leaf,Vector3(0.145,0,0.179),Vector3(0.28,5.882,0.191),BRASS,0,"gold")
	S.box(leaf,Vector3(0.079,0,0.281),Vector3(0.047,5.82,0.071),"ffca7a",0,"lit")
	for j in 3:
		S.box(leaf,Vector3(1.487,0,0.153),Vector3(0.897+j*0.305,0.897+j*0.305,0.091-j*0.023),[INSET,S.GOLD,"5b3561"][j],0,"gold").rotation.z=PI/4
	for k in [-1,1]:
		var bracket=S.group(leaf,Vector3(1.523,1.627*k,0.209))
		S.box(bracket,Vector3.ZERO,Vector3(2.478,0.336,0.214),INSET)
		S.box(bracket,TOWARD_EYE*0.105,Vector3(2.483,0.094,0.091),BRASS,0,"gold")
		for edge in [-1,1]:
			S.drum(bracket,Vector3(0.989*edge,0,0.188),0.148,0.122,0.106,S.GOLD,"gold",8).rotation.x=PI/2
		S.box(leaf,Vector3(0.601,0.569*k,0.335),Vector3(0.124,1.543,0.091),MINT,0,"lit").rotation.z=k*PI/4

static func _point(r: float,y: float,angle: float) -> Vector3:
	return TOWARD_EYE.rotated(Vector3.UP,angle)*r+Vector3.UP*y

static func _cut() -> void:
	var facets=SurfaceTool.new()
	facets.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in FACETS:
		var angle=STEP*j
		var start=_point(1.179,0.096,angle)
		var end=_point(1.179,0.096,angle+STEP)
		var across=_point(0.793,-0.414,angle+STEP/2)
		var left=_point(0.793,-0.414,angle-STEP/2)
		var high=_point(0.585,0.634,angle+STEP/2)
		var low=_point(0.585,0.634,angle-STEP/2)
		_facet(facets,start,end,across,["06c1a0","10f7aa","009e91"][j%3])
		_facet(facets,start,across,left,["078fac","037990","09ce97"][j%3])
		_facet(facets,left,across,Vector3.DOWN*1.177,["0bc5bc","04739f","19daaa"][j%3])
		_facet(facets,end,start,high,["65ffcf","befff1","29f9ba"][j%3])
		_facet(facets,start,low,high,"ebffdf" if j%3==1 else "10d997")
		_facet(facets,low,Vector3.UP*0.634,high,"dcffed")
	var material=ShaderMaterial.new()
	material.shader=preload("res://view/gem.gdshader")
	facets.set_material(material)
	stone=facets.commit()

static func _facet(facets: SurfaceTool,a: Vector3,b: Vector3,c: Vector3,tint: String) -> void:
	facets.set_color(Color(tint))
	facets.set_normal((c-a).cross(b-a).normalized())
	facets.set_uv(Vector2.ZERO)
	facets.add_vertex(a)
	facets.set_uv(Vector2.RIGHT)
	facets.add_vertex(b)
	facets.set_uv(Vector2.DOWN)
	facets.add_vertex(c)
