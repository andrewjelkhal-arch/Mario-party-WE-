extends RefCounted
## The live camera on a two-person roof. Keep world axes aligned to the
## controls and let both fighters pull on a common, damped center. The
## replay director and reduced-motion users have independent cameras.
const Roof=preload("res://arenas/rooftop.gd")
const PITCH=43.0*PI/180.0
const LENGTH=28.0
const AIM=0.0
const EYE=Vector3(0,AIM+LENGTH*sin(PITCH),LENGTH*cos(PITCH))
const LEAD=0.19
var focus=Vector2.ZERO
var slope=0.0

func reset():
	focus=Vector2.ZERO
	slope=0.0

# Vertical half-angle tangent needed to fit a cylinder inside the HUD.
# The far crown, near feet and two closest sides set the four limits.
func _fit(p: Vector2,r: float,h: float) -> float:
	var z=p.y-focus.y
	var top=(h-AIM)*cos(PITCH)-(z-r)*sin(PITCH)
	var bottom=AIM*cos(PITCH)+(z+r)*sin(PITCH)
	var depth=LENGTH-(h-AIM)*sin(PITCH)
	var span=397.0 if p.x>focus.x else 467.0
	var horizontal=(absf(p.x-focus.x)+r)*450.0/(span*(depth-(z+r)*cos(PITCH)))
	var up=top*450.0/(320.0*(depth-(z-r)*cos(PITCH)))
	var down=bottom*450.0/(307.0*(LENGTH+AIM*sin(PITCH)-(z+r)*cos(PITCH)))
	return maxf(horizontal,maxf(up,down))

# The lines pay out from the backpack just after the save. Animating the
# opening also gives the lens time to follow the new part of the silhouette.
static func canopy(remaining: float) -> float:
	return lerpf(0.08,1.0,smoothstep(0.0,0.29,Roof.RETURN_TIME-remaining))

func frame(camera: Camera3D,a: Dictionary,dt: float,wide: float,bias: Vector3) -> void:
	var delta=clampf(dt,0.0,0.1)
	var center=Vector2.ZERO
	for f in a.actors.values():
		var weight=1.0 if f.out<=0.0 else smoothstep(0.0,Roof.FALL_TIME,f.out)
		center+=f.p.limit_length(a.radius)*weight*0.5
	var target=center.move_toward(Vector2.ZERO,0.65).limit_length(4.96)*0.60
	# Reserve extra space on the right for the hazard call and
	# touch actions. Players still steer relative to the roof.
	target.x+=0.51
	if slope==0.0:focus=target
	else:focus=focus.move_toward(focus.lerp(target,1.0-exp(-3.4*delta)),3.8*delta)
	var want=tan(deg_to_rad(maxf(23.8,wide/1.45))*0.5)
	var need=0.0
	for f in a.actors.values():
		var mark=f.p.limit_length(a.radius+0.2)
		var h=2.42
		if f.rescue>0:h+=1.7*canopy(f.rescue)+2.36*sin(PI*f.rescue/Roof.RETURN_TIME)
		var bound=_fit(mark,0.98,h)
		if f.out>0.0:
			want=maxf(want,bound*smoothstep(0.0,0.95,f.out))
			continue
		need=maxf(need,bound)
		var forecast=(mark+f.v*LEAD).limit_length(a.radius+0.20)
		var crown=h
		if f.chute:
			crown+=1.36*smoothstep(a.radius-3.25,a.radius-0.27,forecast.length())
		elif f.rescue>0:
			forecast=mark.move_toward(Vector2.ZERO,LEAD*Roof.RETURN_SPEED)
			crown=4.12+2.36*sin(PI*maxf(f.rescue-LEAD,0.0)/Roof.RETURN_TIME)
		# Leave a little space for a counter even before the blow lands.
		var buffer=0.48*smoothstep(a.radius-2.7,a.radius-0.6,mark.length())
		want=maxf(want,_fit(forecast,1.18+buffer,crown))
	if a.get("special",false):
		need=maxf(need,_fit(Roof.zone(a),Roof.ZONE_RADIUS,0.1))
		want=maxf(want,_fit(Roof.zone(a,LEAD),Roof.ZONE_RADIUS,0.1))
	if a.get("twist",false):
		var sweep=Roof.swing(a)
		if sweep.warning or sweep.moving:
			# Frame the approach in advance. Never chase the flying safe.
			var rise=Roof.CABLE-sqrt(Roof.CABLE*Roof.CABLE-a.radius*a.radius)
			for signum in [-1,1]:
				want=maxf(want,_fit(sweep.direction*signum*a.radius,0.33,1.15+rise))
	want=maxf(want,need)
	if slope==0.0:
		slope=want
		camera.look_at_from_position(EYE,Vector3.UP*AIM)
	else:
		var rate=4.5 if want>slope else 1.53
		var smooth=lerpf(slope,want,1.0-exp(-rate*delta))
		slope=minf(slope*exp(0.90*delta),smooth)
	camera.position=EYE+Vector3(focus.x,0,focus.y)+bias
	camera.fov=rad_to_deg(2.0*atan(slope))
