extends Node3D
## A solid object always means it can be hit. While a destroyed obstacle
## is returning, paint the countdown on the tarmac below it.
const S=preload("res://view/sculpt.gd")
const MeshPart=preload("res://view/rigid_mesh.gd")
const Road=preload("res://arenas/ride.gd")
const LEAD=0.95
const DELINEATION="ff501e"
const AMBER="ffb71f"
const STRIPE="171a28"
var body: Node3D
var alert: MeshInstance3D
var warning: ShaderMaterial
var van=false

func setup(prop: Dictionary) -> void:
	van=prop.has("offset")
	body=S.group(self)
	var key="cash-truck" if van else "striped-crate"
	if not MeshPart.cache.has(key):
		if van:_truck()
		else:_crate()
	MeshPart.join(body,key)
	S.shade(body,Vector3.UP*0.043,2.52 if van else 1.67,1.59,0.58)
	warning=ShaderMaterial.new()
	warning.shader=preload("res://view/return.gdshader")
	alert=MeshInstance3D.new()
	var tile=PlaneMesh.new()
	tile.size=Vector2.ONE*(Road.BARRIER+0.36)*2
	alert.mesh=tile
	alert.material_override=warning
	alert.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	alert.position=Vector3.UP*0.092
	add_child(alert)
	refresh(prop,0.0,false)

func refresh(prop: Dictionary,clock: float,reduce: bool) -> void:
	var remaining=prop.cd
	body.visible=remaining<=0.0
	alert.visible=remaining>0.0 and remaining<=LEAD
	visible=body.visible or alert.visible
	if not visible:return
	position=Vector3(prop.p.x,0,prop.p.y)
	if van:
		var heading=-Road.tangent(prop.offset-clock*Road.VAN_RATE)
		body.rotation.y=atan2(-heading.y,heading.x)
	if alert.visible:warning.set_shader_parameter("progress",1.0 if reduce else 1.0-remaining/LEAD)

func _crate() -> void:
	# Red hazmat crate, yellow sides, permanent upright mark. Keep the
	# footprint true even at the inside apex. No ribbon or bow on top.
	var edge=Road.BARRIER*0.85
	var w=edge*2.0
	S.box(body,Vector3(0,0.48,0),Vector3(w,0.93,w),DELINEATION,0.087)
	for level in [0.166,0.728]:
		S.box(body,Vector3.UP*level,Vector3(w+0.056,0.114,w+0.056),STRIPE,0.043,"gold")
	for k in 4:
		var side=S.group(body)
		side.rotation.y=k*PI/2
		S.box(side,Vector3(0,0.452,edge),Vector3(w*0.942,0.423,0.033),AMBER)
		for j in [-1,0,1]:
			S.box(side,Vector3(j*0.344,0.451,edge+0.018),Vector3(0.184,0.448,0.033),STRIPE).rotation.z=-0.464
	S.box(body,Vector3.UP*0.939,Vector3(w+0.04,0.13,w+0.04),AMBER,0.062,"lit")
	S.box(body,Vector3.UP*1.013,Vector3(w-0.075,0.084,w-0.075),"260f21",0.04)
	S.box(body,Vector3(0,1.056,-0.14),Vector3(0.227,0.064,0.532),"ffefad",0.03,"neon")
	S.drum(body,Vector3(0,1.065,0.288),0.121,0.121,0.047,"ffefad","neon",12)

func _truck() -> void:
	S.box(body,Vector3(0,0.285,0),Vector3(2.01,0.394,1.23),S.INK,0.103)
	S.box(body,Vector3(-0.32,0.819,0),Vector3(1.398,1.157,1.304),"e73222",0.093)
	S.box(body,Vector3(-0.319,1.386,0),Vector3(1.443,0.093,1.32),AMBER,0.04)
	S.box(body,Vector3(0.666,0.68,0),Vector3(0.799,0.84,1.257),DELINEATION,0.082)
	S.box(body,Vector3(0.695,0.999,0),Vector3(0.74,0.38,1.292),"1e2c41",0.092)
	S.box(body,Vector3(0.673,1.216,0),Vector3(0.841,0.102,1.267),AMBER,0.045)
	S.box(body,Vector3(0.678,1.298,0),Vector3(0.264,0.14,0.91),STRIPE,0.041)
	for side in [-1,1]:
		S.box(body,Vector3(0.678,1.325,side*0.246),Vector3(0.231,0.113,0.371),"ff3523",0.037,"neon")
		S.box(body,Vector3(1.084,0.596,0.381*side),Vector3(0.146,0.156,0.319),"ffffa1",0.02,"neon")
		S.box(body,Vector3(-0.32,0.729,side*0.665),Vector3(1.369,0.167,0.054),"fff3bc",0.02,"lit")
		for axle in [-1,1]:
			var wheel=Vector3(axle*0.637,0.326,side*0.612)
			S.drum(body,wheel,0.304,0.304,0.22,S.EBONY,"cloth",14).rotation.x=PI*0.5
			S.drum(body,wheel+Vector3.BACK*0.103*side,0.166,0.166,0.071,"8da1bb","satin",12).rotation.x=PI*0.5
	# Roof chevron reads from every direction. Point into traffic.
	S.box(body,Vector3(-0.32,1.441,0),Vector3(1.25,0.051,1.122),STRIPE,0.025)
	for side in [-1,1]:
		for i in 2:
			S.box(body,Vector3(-0.591+i*0.449,1.481,0.234*side),Vector3(0.217,0.03,0.619),"fff4bd",0,"lit").rotation.y=-side*0.57
