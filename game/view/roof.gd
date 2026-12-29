extends Node3D
const S=preload("res://view/sculpt.gd")
const City=preload("res://view/city.gd")
const Light=preload("res://view/light.gd")
const Actor=preload("res://view/actor.gd")
const C=preload("res://core/config.gd")
const Arena=preload("res://arenas/rooftop.gd")
const Sparks=preload("res://view/particles.gd")
var camera: Camera3D
var world: WorldEnvironment
var actors={}
var airship: Node3D
var platform: Node3D
var zone: Node3D
var zone_light: Node3D
var evening=false
var fans=[]
var warning: MeshInstance3D
var return_rings=[]
var papers=[]
var rng=RandomNumberGenerator.new()
var effects=Sparks.new()
var last_event=-1.0
var shake=0.0
var reduced=false
var tags={}
var wind=Vector2.ZERO
var impact=Vector3.ZERO
const CAM=Vector3(0,21.6,17.4)

func build(s: Dictionary,shadows: bool=true) -> void:
	rng.seed=5125
	world=Light.studio(self,"544269",false,shadows)
	var env=world.environment
	env.tonemap_white=2.09
	env.adjustment_saturation=1.17
	env.ambient_light_color=Color("b9bdfd")
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_light_color=Color("ff9462")
	env.fog_depth_begin=29.0
	env.fog_depth_end=68.0
	env.fog_density=0.84
	env.fog_depth_curve=1.13
	evening=s.arena.get("special",false)
	if evening:
		env.background_color=Color("151642")
		env.fog_light_color=Color("402276")
		env.fog_depth_begin=26
		env.fog_depth_end=67
		env.ambient_light_color=Color("b3c3ff")
		env.ambient_light_energy=0.39
		var list=get_children().filter(func(n):return n is DirectionalLight3D)
		list[0].light_color=Color("adc2ff")
		list[0].light_energy=0.95
		list[1].light_color=Color("ff5390")
		list[2].light_color=Color("4dffe1")
	camera=Light.camera(self,CAM,Vector3(0,-0.32,0))
	camera.fov=39.59
	var city=S.group(self)
	_skyline(city)
	_build_roof(s.contest.district)
	if s.arena.get("twist",false):_construction()
	if s.arena.get("special",false):_mark_zone()
	S.batch(city)
	add_child(effects)
	effects.setup(72)
	for k in 3:
		var ring=S.ring(self,Vector3(0,0.10+k*0.045,0),1.0,0.017,["fff2aa","ffaf21","fff68a"][k],"neon",80)
		ring.visible=false
		return_rings.append(ring)
	for i in s.contest.roster:
		var root=S.group(self)
		var figure=Actor.new()
		root.add_child(figure)
		figure.build(s.seats[i].face,true,s.contest.proxy==i)
		figure.scale=Vector3.ONE*0.81
		var shadow=S.shade(root,Vector3.UP*0.038,1.63,1.247,0.51)
		var band=S.ring(root,Vector3.UP*0.073,0.85,0.063,C.INK[i],"lit",32)
		var face=S.group(root)
		S.drum(face,Vector3(0,0.09,1.12),0.242,0.242,0.075,C.INK[i],"lit",3)
		var shell=S.ball(root,Vector3.UP*0.892,Vector3(2.26,2.68,2.26),Color(0.51,0.98,1,0.42),"lit")
		var coating=ShaderMaterial.new()
		coating.shader=preload("res://view/defense.gdshader")
		shell.material_override=coating
		var tell=S.group(face,Vector3.UP*0.035)
		var arc=acos(Arena.AIM_DOT)
		S.sector(tell,Vector3.ZERO,0.82,Arena.ATTACK_RANGE,arc,Color(1,0.48,0.088,0.32))
		S.sector(tell,Vector3.UP*0.012,Arena.ATTACK_RANGE-0.102,Arena.ATTACK_RANGE,arc,Color(1,0.87,0.42,0.96))
		var sweep=S.sector(tell,Vector3.UP*0.018,Arena.ATTACK_RANGE-0.16,Arena.ATTACK_RANGE,arc,Color(1.0,0.98,0.84,0.87))
		var swipe=S.group(root)
		for j in 7:
			var slice=Vector3.BACK.rotated(Vector3.UP,(j-3)*0.345)*1.86
			var streak=S.ball(swipe,slice+Vector3.UP*1.059,Vector3(0.81,0.086,0.125),Color(1,0.89,0.54,0.78),"lit",8)
			streak.rotation.y=(j-3)*0.345
		actors[i]={"root":root,"character":figure,"circle":band,"shadow":shadow,"face":face,
			"tell":tell,"sweep":sweep,"shield":shell,"swipe":swipe,"init":false,"prev_out":false}
		tags[i]=Vector2.ZERO
	for k in 54:
		var bill=S.box(self,Vector3.ZERO,Vector3(0.414,0.022,0.206),
			["f9e5a2","e0fce7","52ecaa","ffeaae"][k%4],0,"satin")
		bill.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		papers.append(bill)

func _skyline(city: Node3D) -> void:
	S.box(city,Vector3(0,-35,0),Vector3(145,0.11,145),"5c3659")
	for row in range(-4,5):
		for col in range(-5,6):
			var pos=Vector3(col*5.25+rng.randf_range(-0.9,0.9),0,row*5.62)
			if pos.length()<11.5 or pos.z>9 or (pos.z>0 and absf(pos.x)<12):
				continue
			var floors=rng.randi_range(6,18)
			var w=rng.randf_range(1.87,3.47)
			pos.y=-(floors*0.31+0.25)*w-rng.randf_range(4.0,18.0)
			if pos.z>0:
				pos.y-=7.5
			var tone=["563d68","f08e57","eb9f76","4d476c","563458","3f4170"][rng.randi_range(0,5)]
			if evening:
				tone=["283b68","784572","223150","273b70","363660"][floors%5]
				S.drum(city,pos+Vector3.UP*(((floors*0.31+0.693)*w)),0.111,0.111,0.194,"fe367d","neon",8)
			City.tower(city,pos,floors,tone,rng.randi_range(0,3),w)
	for side in [-1,1]:
		var block=City.tower(city,Vector3(side*13.09,-18.86,-2.9),14,"4b4570",1,3.27)
		block.rotation.y=0.29*side
		var signboard=S.group(city,Vector3(side*13.12,-3.13,-2.7))
		signboard.rotation.y=-side*0.35
		signboard.rotation.x=-0.42
		for pillar in [-1,1]:
			S.bar(signboard,Vector3(pillar,-1,0),Vector3(pillar,1,0),0.077,S.INK)
		S.box(signboard,Vector3(0,0.8,0),Vector3(4.48,1.72,0.29),"302343",0.1)
		S.box(signboard,Vector3(0,0.8,0.157),Vector3(4.281,1.55,0.072),"b63452" if side<0 else "137a73")
		S.text3(signboard,"SELL!" if side<0 else "BUY!",Vector3(0,0.833,0.211),1.062,"ffea98")
	airship=S.group(self)
	S.ball(airship,Vector3.ZERO,Vector3(6.62,2.251,2.193),"ffb029","satin",28)
	for x in [-1.47,-1.25,1.25,1.47]:
		S.drum(airship,Vector3(x,0,0),1.067 if absf(x)<1.3 else 1.025,1.044 if absf(x)<1.3 else 1.009,0.163,"ef4e41").rotation.z=PI/2
	S.box(airship,Vector3(0,-1.192,0),Vector3(1.926,0.511,1.082),"fc6747",0.166)
	S.box(airship,Vector3(-2.887,0,0),Vector3(0.845,2.406,0.214),"e44941",0.086)
	S.text3(airship,"HOLD",Vector3(0,0,1.105),0.694,S.INK)
	airship.rotation.x=-0.428

func _build_roof(district: int) -> void:
	platform=S.group(self)
	var col=C.DISTRICTS[district][1]
	var rim="539ae1" if evening else "e4ac65"
	S.drum(platform,Vector3.DOWN*10.5,8.211,8.211,20.5,"17324a","glass",48)
	for j in range(1,13):
		S.drum(platform,Vector3.DOWN*(0.84+j*1.067),8.29,8.29,0.276,"a16b4f","gold",48)
	for i in 36:
		var spoke=S.group(platform)
		spoke.rotation.y=i*PI/18
		S.box(spoke,Vector3(0,-7.5,8.21),Vector3(0.137,14,0.121),rim)
		S.box(spoke,Vector3(0.55,-7.5,8.203),Vector3(0.21,14,0.065),"ffa036",0,"lit")
		S.box(spoke,Vector3(0,0.028,8.075),Vector3(0.76,0.032,0.267),col,0.0,"lit").rotation.y=0.25
		if i%3==0:
			S.box(spoke,Vector3(0,0.032,6.75),Vector3(0.064,0.036,1.612),rim)
	S.drum(platform,Vector3.DOWN*0.4,8.55,8.55,0.646,rim,"gold",64)
	S.drum(platform,Vector3.DOWN*0.153,8.45,8.45,0.306,"164364","satin",96)
	S.drum(platform,Vector3.UP*0.004,6.94,6.94,0.013,"205571","satin",80)
	S.drum(platform,Vector3.UP*0.011,3.52,3.52,0.015,"163650","satin",64)
	for r in [3.64,3.94,6.93,7.18,7.82]:
		S.ring(platform,Vector3.UP*0.018,r,0.045,rim,"gold",96)
	warning=S.ring(platform,Vector3.UP*0.014,8.391,0.104,"ff7c33","lit",96)
	if evening:
		for j in 32:
			var radial=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/32.0)
			S.bar(platform,radial*3.72+Vector3.UP*0.033,radial*3.91+Vector3.UP*0.033,0.031,"799af3","lit",6)
		S.batch(platform)
		return
	# A winged coin embossed into the helipad.
	City.coin(platform,Vector3(0,0.018,0),2.504,true).scale.y=0.25
	for side in [-1,1]:
		for j in 4:
			S.box(platform,Vector3(side*(2.457-j*0.135),0.041,-0.476+0.317*j),
				Vector3(1.97-j*0.277,0.017,0.198),S.GOLD,0.007).rotation.y=0.154*side
	S.batch(platform)

func rewind(a: Dictionary) -> void:
	effects.rewind()
	shake=0.0
	last_event=a.event.get("t",-1.0)
	for n in actors.values():n.init=false

func anchor(i: int) -> Vector2:
	if not actors.has(i):return Vector2(-1,-1)
	return camera.unproject_position(actors[i].root.position+Vector3.UP*0.95)*Vector2(1600,900)/camera.get_viewport().get_visible_rect().size

func refresh(s: Dictionary,t: float,dt: float) -> void:
	var a = s.arena
	var scale_arena=a.radius/Arena.RADIUS
	platform.scale=Vector3(scale_arena,1,scale_arena)
	effects.visible=not reduced
	airship.position=Vector3(-5.0,-4.34,-12.54) if reduced else Vector3(14.84*sin(t*0.198),-4.34+0.38*sin(t*0.48),-12.54)
	if zone:
		var center=Arena.zone(a)
		zone.position=Vector3(center.x,0.068,center.y)
		var pulse=fposmod(a.t,Arena.ZONE_PERIOD)/Arena.ZONE_PERIOD
		zone_light.scale=Vector3.ONE*(0.96 if reduced else lerpf(0.67,0.98,pulse))
		if not reduced:zone.rotation.y=0.5*a.t
	if crane:_sweep(a)
	var danger=strip.visible if strip else fmod(a.t,Arena.WIND_PERIOD)>Arena.WIND_START-Arena.WIND_WARNING
	warning.material_override=S.paint("ff3f31" if danger and (reduced or sin(t*9)>0) else "50cbef" if evening else "ffb642","lit")
	if not a.event.is_empty() and a.event.t!=last_event:
		last_event=a.event.t
		var pos=a.event.p
		var big=a.event.type in ["fall","rescue","wave"]
		impact=Vector3(pos.x,0.716,pos.y)
		shake=0.24 if big else 0.095
		if not reduced:
			effects.burst(impact,["fff3bf","ffd141","54efc0"] if big else ["ffe894","ffffff","ff7b35"],23 if big else 10,1.3 if big else 0.87,big)
	if s.contest.rig>=0:
		var landlord=a.actors[s.contest.rig]
		for k in return_rings.size():
			var ring=return_rings[k]
			var elapsed=1.0-landlord.wave/Arena.WAVE_TIME-0.076*k
			ring.visible=landlord.wave>0 and elapsed>0
			var size=maxf(0.01,elapsed*C.RIG_REENTRY_RANGE)
			if landlord.rescue>0:
				# The outer ring shows reach, the inner ring counts down.
				ring.visible=k==1 or (k==0 and not reduced)
				size=C.RIG_REENTRY_RANGE*(1.0 if k==1 else 1.0-landlord.rescue/Arena.RETURN_TIME)
			ring.scale=Vector3(size,1,size)
	for i in actors:
		var n=actors[i]
		var f=a.actors[i]
		var p=Vector3(f.p.x,0.072,f.p.y)
		var out=f.out>0
		var deploying=f.rescue>0
		var airborne=Arena.FALL_TIME-f.out if out else 0.0
		if out:
			p.y+=3.4*airborne-11.86*airborne*airborne
		if deploying:
			p.y+=2.36*sin((f.rescue/Arena.RETURN_TIME)*PI)
		var snap=not n.init or (n.prev_out and not out)
		n.root.position=p if snap else n.root.position.lerp(p,1-exp(-37*dt))
		n.init=true
		n.prev_out=out
		n.root.visible=n.root.position.y> -7.0
		var target=atan2(f.face.x,f.face.y)
		var figure=n.character
		figure.rotation.y=target if snap else lerp_angle(figure.rotation.y,target,1-exp(-26*dt))
		# Rotate about the torso instead of the feet. A glancing hit rolls
		# the victim over the side the impulse came from.
		var spin=-1.0 if f.face.cross(f.v)<0.0 else 1.0
		figure.rotation.x=-0.15-f.stun*(0.81 if reduced else 1.84)
		figure.rotation.z=airborne*spin*(0.71 if reduced else 9.31)
		if out:
			var center=Vector3.UP*0.956
			figure.position=center*0.81-figure.basis*center
		else:
			figure.position=Vector3.ZERO
		var hit=clampf((Arena.SWING-f.cd-Arena.WINDUP+0.060)/0.31,0.0,1.0)
		var stagger=clampf(f.stun*3.12,0.0,1.0)
		var grounded=not out and not deploying
		var step=minf(f.v.length()/7,1)*(1.0-stagger) if grounded else 0.0
		var swing=sin(hit*PI) if grounded else 0.0
		figure.pose(t,step,swing,minf(f.guard*10,1),0.86 if deploying else 0.0)
		var windup=sin(PI*clampf(f.charge/Arena.WINDUP,0,1)) if grounded else 0.0
		figure.impact_pose(windup,stagger*0.3 if reduced else stagger,0.0 if reduced else airborne,a.t)
		figure.rescue.visible=deploying
		n.circle.visible=not out and not deploying
		n.shadow.visible=n.circle.visible
		n.shield.visible=grounded and (f.guard>0 or (f.safe>0 and f.stun<=0))
		if n.shield.visible:
			var coating=n.shield.material_override
			var parry=f.guard>0
			coating.set_shader_parameter("counter",parry)
			var remaining=f.guard/Arena.GUARD if parry else f.safe/Arena.RESPAWN_SHIELD
			coating.set_shader_parameter("remaining",1.0 if reduced else remaining)
		n.tell.visible=grounded and f.charge>0 and f.stun<=0
		if n.tell.visible:
			n.sweep.visible=not reduced
			n.sweep.scale=Vector3.ONE*lerpf(1.0,0.34,f.charge/Arena.WINDUP)
		n.swipe.visible=grounded and f.stun<=0 and hit>0.105 and hit<0.871
		n.swipe.rotation.y=target
		n.swipe.scale=Vector3.ONE*(0.808+0.53*hit)
		n.face.rotation.y=target
		n.face.visible=n.circle.visible
		var screen=n.root.position+Vector3.UP*2.37-Vector3.BACK*0.28
		tags[i]=camera.unproject_position(screen)*Vector2(1600,900)/camera.get_viewport().get_visible_rect().size
	shake=0.0 if reduced else maxf(0,shake-dt)
	var camera_bias=Vector3.ZERO
	if not reduced:
		camera_bias=Vector3(0.42*sin(t*69.13),0.291*cos(t*52.4),0.15)*shake
	camera.position=CAM+camera_bias
	camera.fov=39.59 if reduced else lerpf(31.0,39.59,scale_arena*scale_arena)
	wind=a.gust
	for i in papers.size():
		var bill=papers[i]
		var dir=Vector3(a.gust.x,0,a.gust.y)
		bill.visible=not reduced and (i<12 or dir.length()>0.03)
		if not bill.visible:
			continue
		if i<12:
			bill.position=Vector3(12.1*sin(t*0.25+i*13.562),-1.62+sin(i+t*0.526),10*cos(t*0.25+i*13.562))
		else:
			var lane=dir.normalized()
			bill.position=lane*(fposmod(t*17+i*1.734,23)-11.5)+Vector3(-lane.z,0,lane.x)*(i%19-9)*0.96+Vector3.UP*(0.49+absf(sin(i+t*6.5)))
		bill.rotation=Vector3(i+t*4.6,t*2.5,i*4.75+t*1.4)
	effects.step(dt)

var crane: Node3D
var safe: Node3D
var strip: Node3D
var shade: Node3D

func _construction() -> void:
	crane=S.group(self)
	safe=S.group(crane)
	S.box(safe,Vector3.ZERO,Vector3(2.15,2.1,1.88),"2a3243",0.19)
	S.box(safe,Vector3(0,0,0.92),Vector3(1.89,1.78,0.17),"f47834",0.09)
	S.box(safe,Vector3(0,0,1.02),Vector3(1.52,1.44,0.10),"493544",0.07)
	for side in [-1,1]:
		S.box(safe,Vector3(side*0.84,0,0),Vector3(0.19,2.15,1.92),"ffa52a",0.03,"gold")
		S.box(safe,Vector3(0,side*0.79,1.041),Vector3(1.68,0.14,0.13),"ffb52c",0.03,"gold")
	for j in 6:
		S.box(safe,Vector3((j-2.5)*0.248,1.069,0),Vector3(0.124,0.04,1.58),"ffd22e",0.0,"lit").rotation.y=-0.13
	for y in [-1,1]:
		S.drum(safe,Vector3(-0.987,y*0.563,0.964),0.09,0.09,0.32,"ccd4df","gold")
	var dial=S.group(safe,Vector3(0,0,1.10))
	S.drum(dial,Vector3.ZERO,0.55,0.55,0.105,S.INK).rotation.x=PI*0.5
	S.ring(dial,Vector3.BACK*0.138,0.418,0.048,"ffe88c","gold").rotation.x=PI*0.5
	for j in 3:
		S.box(dial,Vector3.BACK*0.145,Vector3(0.08,0.93,0.085),"ffd64c",0.03,"gold").rotation.z=PI*j/3
	S.ball(dial,Vector3.BACK*0.17,Vector3.ONE*0.385,"e23224")
	S.ring(safe,Vector3.UP*1.27,0.24,0.074,"8295af","gold").rotation.x=PI*0.5
	S.bar(safe,Vector3.UP*1.47,Vector3.UP*Arena.CABLE,0.052,"24232d")
	for j in 8:
		S.ring(safe,Vector3.UP*(1.6+j*0.208),0.135,0.031,"c0d0dc","gold",18).rotation=Vector3(PI*0.5,PI*0.5*(j%2),0)
	S.batch(safe)
	shade=S.shade(self,Vector3.UP*0.076,2.8,2.02,0.58)
	strip=S.group(self)
	for side in [-1,1]:
		S.box(strip,Vector3(0,0.095,side*1.54),Vector3(2.0,0.018,0.098),"ff4825",0,"neon")
	for k in 7:
		for side in [-1,1]:
			S.box(strip,Vector3((k-3)*0.296,0.091,side*0.244),Vector3(0.035,0.015,0.57),"ffce54",0,"lit").rotation.y=side*-0.127
	S.batch(strip)

func _sweep(a: Dictionary) -> void:
	var pass_info=Arena.swing(a)
	var dir=pass_info.direction
	var p=pass_info.p
	var normal=Vector3(-dir.y,0,dir.x)
	crane.visible=pass_info.visible
	crane.position=Vector3(p.x,1.15+pass_info.height,p.y)
	# Rotating the suspended body with its cable keeps the pivot fixed.
	crane.quaternion=Quaternion(normal,pass_info.angle)
	strip.visible=pass_info.warning
	strip.rotation.y=-dir.angle()
	strip.scale.x=maxf(1,a.radius-0.11)
	shade.visible=pass_info.visible and p.length()<a.radius-0.5
	shade.position=Vector3(p.x,0.076,p.y)

func _mark_zone() -> void:
	zone=S.group(self)
	var r=Arena.ZONE_RADIUS
	S.drum(zone,Vector3.ZERO,r,r,0.018,Color("ffb62d97"),"flat",64)
	var lamp=OmniLight3D.new()
	lamp.position=Vector3.UP*3.2
	lamp.omni_range=5.5
	lamp.light_color=Color("ffba44")
	lamp.light_energy=3.25
	zone.add_child(lamp)
	S.ring(zone,Vector3.UP*0.036,r,0.077,"ffda38","neon",72)
	for k in 12:
		var p=Vector3.RIGHT.rotated(Vector3.UP,TAU*k/12)
		S.bar(zone,p*(r-0.32)+Vector3.UP*0.034,p*(r-0.14)+Vector3.UP*0.034,0.042,"fff19e","lit",6)
	S.batch(zone)
	zone_light=S.ring(zone,Vector3.UP*0.027,r,0.026,"ffecad","lit",64)
