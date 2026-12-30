extends RefCounted
## Planted shoulder, held case and contact pose. Work in the fighter's
## facing frame. Nothing here writes to a collision volume or a timer.
const Arena=preload("res://arenas/rooftop.gd")
const RECOVERY=0.214
const TELL=0.113
const REST=Vector3(-0.39,-0.56,0.601)
const SWING_ANGLE=0.136
const TOE=Vector3(0.197,0.034,0.276)

# Attack time is zero on release. Hold for two frames around the first
# active tick, then follow through instead of replaying a second hit.
static func since_impact(f: Dictionary) -> float:
	if f.stun>0 or f.rescue>0 or f.out>0:return 1.0
	if f.charge>0:return -f.charge
	# A cancelled windup keeps its cooldown. Do not draw a late swing
	# when the attacker recovers from the interrupting impulse.
	if f.recent>Arena.CREDIT_TIME-0.52:return 1.0
	# The authoritative charge expires on the next integer tick.
	var beat=Arena.SWING-f.cd-Arena.WINDUP
	return beat if beat>=-0.001 else 1.0

static func extension(beat: float) -> float:
	return smoothstep(-TELL,-0.012,beat)*(1.0-smoothstep(0.029,RECOVERY,beat))

static func apply(p,t: float,pace: float,beat: float,guard: float,stun: float,reduced: bool) -> void:
	var reach=extension(beat)
	var draw=sin(PI*clampf(-beat/Arena.WINDUP,0,1))
	var step=sin((t+p.face_id*0.91)*14)*pace
	var hit=minf(1.0,stun*3.12)
	var rhythm=0.0 if reduced else sin(t*12.36+p.face_id)*hit
	var tilt=Transform3D(Basis(Vector3.RIGHT,p.rotation.x),Vector3.ZERO)
	var ease=lerpf(1.0,0.72,float(reduced))
	var turn=0.649*reach-0.473*draw
	p.body.position.z=0.226*reach-0.081*draw
	p.body.rotation.x+=0.37*reach-0.05*draw
	p.body.rotation.y=turn+0.1*step*(1-reach)
	p.head.rotation.x-=0.249*reach
	p.head.rotation.y=-turn*0.714+0.092*step
	p.arms[1].rotation.x+=0.46*reach
	var chest=tilt*p.body.transform
	_ground(p,chest,pace,hit)
	chest=tilt*p.body.transform
	var arm=p.arms[0]
	var handle=p.case_prop
	var length=handle.position.length()
	var ready=REST+Vector3(-0.341*draw,-0.036*step,0.248*step-1.125*draw)
	ready=ready.lerp(Vector3(-0.327,0.139,0.874),guard)
	ready=ready.lerp(Vector3(-0.713,0.08+0.286*rhythm,-0.627),hit)
	var angle=SWING_ANGLE+0.812*(smoothstep(-0.108,0.108,beat)-0.5)
	var path=Vector3(sin(angle),-0.059,cos(angle))
	var axis=ready.normalized().lerp(path,reach).normalized()
	# The palm stays on the grip as the case moves from a downwards
	# carry into a horizontal strike and back.
	var carried=Vector3(-0.209*ease,0.248-0.252*step,-0.377-draw*0.394+0.164*rhythm)
	carried=carried.lerp(Vector3(-0.673,-0.521,-0.56),guard)
	var strike=Vector3(-PI*0.5+0.054,angle,0.0)
	var desired=Basis.from_euler(carried.lerp(strike,reach))
	var corner=0.044+0.448*desired.y.y+absf(desired.x.y)*0.156+absf(desired.y.y)*0.307+absf(desired.z.y)*0.455
	var shoulder=chest*arm.position
	var floor_y=clampf((corner-shoulder.y)/length,-1.0,0.86)
	if axis.y<floor_y:
		axis=Vector3(axis.x,0,axis.z).normalized()*sqrt(1.0-floor_y*floor_y)
		axis.y=floor_y
	var local=chest.basis.inverse()*axis
	arm.basis=Basis(Quaternion(handle.position.normalized(),local.normalized()))
	handle.basis=(chest.basis*arm.basis).inverse()*desired

static func _ground(p,chest: Transform3D,pace: float,hit: float) -> void:
	# Estimate support from the four corners of the sole. A stumble
	# can tip the torso without burying the heel below the platform.
	var floor_y=INF
	for leg in p.legs:
		var heel=chest*leg.transform
		var center=heel*Vector3(0,-0.448,0.064)
		var low=center.y-absf(heel.basis.x.y)*TOE.x-absf(heel.basis.y.y)*TOE.y-absf(heel.basis.z.y)*TOE.z
		floor_y=minf(floor_y,low)
	var step=0.046*pace+hit*0.048
	var offset=clampf(-0.054+step-floor_y,-0.066,0.452)
	p.body.position+=Vector3.UP.rotated(Vector3.RIGHT,-p.rotation.x)*offset
