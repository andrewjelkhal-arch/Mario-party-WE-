extends RefCounted
## Turntable choreography. The shoe soles stay put during breathing, then
## follow a ballistic arc between takeoff and landing. Evaluate from the
## local show clock so seeking, reduced motion and cast swaps are stable.
const STANCE=[0.052,0.067,0.042,0.038,0.09,0.035,0.068,0.09]
const HEIGHT=[0.161,0.189,0.14,0.251,0.135,0.106,0.194,0.105]
const GRAVITY=11.8

static func _bell(t: float,start: float,top: float,end: float) -> float:
	if t<start or t>end:return 0.0
	if t<top:return smoothstep(start,top,t)
	return 1.0-smoothstep(top,end,t)

static func show(p,t: float,won: bool,still: bool,crowded: bool) -> void:
	var id=p.face_id
	var spin=0.0 if still else t
	var period=3.81+id*0.062
	var phase=fposmod(spin,period)
	var cycle=phase*TAU/period
	var glory=1.0 if won else 0.0
	var greeting=0.0 if still else _bell(phase,0.04,0.47,1.35)
	var accent=0.0 if still else _bell(phase,1.28,1.76,2.24)
	var sway=0.0 if still else sin(cycle*2.0+id*0.65)
	var bounce=0.0 if still else sin(cycle*3.0+id)*0.023
	var show_off=greeting+accent*0.602+glory*0.37
	var high=HEIGHT[id]*(1.0 if won else 0.38)
	var flight=sqrt(8.0*high/GRAVITY)
	var trigger=0.265
	var air=0.0
	var squat=0.0
	if not still and (won or id==3):
		var since=phase-trigger
		air=maxf(0.0,0.5*GRAVITY*since*(flight-since))
		var land=trigger+flight
		squat=_bell(phase,0.035,0.188,trigger)+_bell(phase,land-0.026,land+0.087,land+0.262)
	p.pose(spin)
	p.expression(spin,0.0,0.15+0.26*glory,0.33*greeting)
	p.body.position.y=0.495+bounce-0.083*squat+air
	p.body.rotation=Vector3(0.139*squat,0.069*sway,0.048*sway)
	p.head.rotation=Vector3(-0.09+0.061*sway-0.088*greeting,0.072*sway,-0.032*sway)
	var case_arm=p.arms[0]
	var free=p.arms[1]
	case_arm.rotation=Vector3(-0.654-0.18*show_off,0.102,-0.673-0.046*sway)
	free.rotation=Vector3(-0.236-0.114*sway,0.0,0.364+0.057*sway)
	var roll=0.0
	var cock=0.0
	var wave=sin(cycle*8.0)
	match id:
		0: # The closer. Wind the fist up, jab, then hold the pose.
			p.body.rotation.y-=0.264*greeting
			p.head.rotation.y+=0.223*greeting
			free.rotation.x-=0.22+glory*1.19+greeting*1.05
			free.rotation.z+=0.122+greeting*0.312
			case_arm.rotation.x-=accent*0.973
			roll=-accent*0.742
		1: # A lopsided bow, then a quick wave.
			p.head.rotation.z-=0.108+0.151*show_off
			p.body.rotation.x+=0.222*accent
			free.rotation.z+=0.35+0.363*wave*greeting
			free.rotation.x-=0.445+0.534*glory+greeting*1.297
			case_arm.rotation.z-=0.118*show_off
		2: # Check the time and look back at the camera.
			p.body.rotation.y+=0.144
			p.head.rotation.x+=0.23*greeting
			p.head.rotation.y-=0.253*greeting
			free.rotation=Vector3(-0.296-0.514*greeting-0.087*glory,0.0,0.384-0.751*greeting)
			case_arm.rotation.x-=glory*0.901+accent*0.488
			cock=0.203*show_off
		3: # A two-footed spring and an extra fist pump.
			free.rotation.x-=0.305+0.959*glory+1.16*greeting+0.572*accent
			free.rotation.z+=0.234+0.397*accent
			case_arm.rotation.x-=0.364+0.412*show_off
			p.head.rotation.z+=0.166*sway
			roll=-0.216*greeting
		4: # Wide chest and a held salute.
			p.body.rotation.x-=0.084
			p.head.rotation.z+=0.079*greeting
			free.rotation.x-=0.11+greeting*1.85+0.311*glory
			free.rotation.z+=0.26+0.134*greeting
			case_arm.rotation.x-=0.718*glory
		5: # Curtsy on the opening beat. Present the briefcase.
			p.body.rotation.x+=0.311*greeting
			p.head.rotation.x+=0.136*greeting
			free.rotation.z+=0.194+0.586*greeting+glory*0.281
			free.rotation.x-=0.805*accent+0.46*glory
			case_arm.rotation.x-=accent*1.12+glory*0.31
			roll=-0.769*accent
		6: # Shake the case to check for loose change.
			var shake=0.174*wave*show_off
			case_arm.rotation.x-=0.414+0.7*show_off+shake
			free.rotation.x-=0.102+0.611*show_off
			p.head.rotation.y-=greeting*0.383
			p.body.rotation.z-=0.103*greeting
			cock=0.161+shake
			roll=-0.316*show_off
		7: # Tip the chin, then sweep the free arm out.
			p.body.rotation.y-=0.164
			p.head.rotation.x-=0.094*greeting
			p.head.rotation.z+=0.115+0.034*sway
			free.rotation.x-=0.378+show_off*0.776
			free.rotation.z+=0.196+0.661*greeting
			case_arm.rotation.z-=0.177+0.282*glory
			roll=-glory*0.459
	# Groups keep the leading costumes visible. Room for every case is
	# reserved only on a solo turntable.
	if crowded:
		free.rotation.z=clampf(free.rotation.z*0.48,0.26,0.435)
		free.rotation.x=maxf(free.rotation.x,-1.465)
		case_arm.rotation.z=-0.391
		case_arm.rotation.x=maxf(case_arm.rotation.x,-1.397)
	if p.tail:
		p.tail.visible=not crowded
		p.tail.rotation=Vector3(0.086*sway,-0.116+0.152*sway,0.074*sway+0.143*accent)
	_feet(p,air)
	_case(p,sway,cock,roll,crowded)

static func _feet(p,air: float) -> void:
	var local=p.body.transform.affine_inverse()
	for i in 2:
		var side=i*2-1
		var heel=Vector3(side*(0.224+STANCE[p.face_id]),0.484+air+air*(i*0.34),-side*0.058)
		var angle=Vector3(-air*side,side*0.166,0.0)
		p.legs[i].transform=local*Transform3D(Basis.from_euler(angle),heel)

static func _case(p,sway: float,cock: float,roll: float,crowded: bool) -> void:
	var prop=p.case_prop
	prop.visible=not crowded
	if crowded:return
	var arm=p.arms[0]
	var palm=p.body.transform*arm.transform
	var angle=Vector3(-0.012+cock,-0.897+0.138*sway,-0.176+roll)
	var desired=Basis.from_euler(angle).scaled(Vector3.ONE*0.826)
	# Lift from the shoulder when a low swing would take the far corner
	# through the stage. Keep the handle attached to the hand.
	var clearance=0.04+0.448*desired.y.y+absf(desired.x.y)*0.16+absf(desired.y.y)*0.30+absf(desired.z.y)*0.45
	for k in 4:
		var delta=clearance-(palm*prop.position).y
		if delta<=0:break
		arm.rotation.z-=delta*1.9
		palm=p.body.transform*arm.transform
	prop.basis=palm.basis.inverse()*desired
