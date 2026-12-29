extends Node3D
## The authority rolls once. Pose an actual six-sided die on that answer.
## The hop arc has two diminishing bounces and then settles face up.
const S=preload("res://view/sculpt.gd")
const C=preload("res://core/config.gd")
const Part=preload("res://view/rigid_mesh.gd")
const FACES=[Vector3.BACK,Vector3.UP,Vector3.RIGHT,Vector3.LEFT,Vector3.DOWN,Vector3.FORWARD]
const DOTS=[[4],[0,8],[0,4,8],[0,2,6,8],[0,2,4,6,8],[0,2,3,5,6,8]]
var body: Node3D
var fronts=[]
var rings=[]
var stars=[]

func make_die() -> void:
	body=S.group(self)
	var key="ivory-die"
	var bake=not Part.cache.has(key)
	if bake:S.box(body,Vector3.ZERO,Vector3.ONE*2.0,"fff6df",0.267,"satin")
	for index in FACES.size():
		var basis1=Basis.looking_at(-FACES[index],Vector3.BACK if index in [1,4] else Vector3.UP)
		fronts.append(basis1.inverse())
		if not bake:continue
		var face=S.group(body)
		face.basis=basis1
		for k in DOTS[index]:
			var pos=Vector3((k%3-1)*0.528,(k/3-1)*0.528,1.002)
			var radius=0.219 if index==0 else 0.172
			S.drum(face,pos,radius,radius,0.014,"bd7735","gold",32).rotation.x=PI/2
			S.drum(face,pos+Vector3.BACK*0.012,radius*0.90,radius*0.90,0.018,"bd2939" if index==0 else "111629","satin",32).rotation.x=PI/2
	Part.join(body,key)

func build() -> void:
	make_die()
	for k in 2:
		var ring=S.ring(self,Vector3(0,0,-4.5),1.0,0.012,"ffc047" if k==0 else "fff4ca","lit",64)
		ring.rotation.x=PI*0.5
		rings.append(ring)
	for k in 12:
		var star=S.group(self)
		for j in 4:
			var axis=Vector3.UP.rotated(Vector3.BACK,PI*j/2)
			var spike=S.drum(star,axis*0.23,0.128,0.002,0.471,"fff497" if k%2 else "ffbe43","lit",4)
			spike.rotation.z=PI*j/2
		stars.append(star)
	visible=false

func throw(s: Dictionary,reduced: bool) -> void:
	visible=s.phase=="move" and not reduced
	if not visible:
		return
	var age=C.motion_age(s)/C.MOVE_START
	visible=age<1.205
	if not visible:
		return
	var progress=smoothstep(0.0,C.DIE_REVEAL,age)
	var free=1.0-progress
	var hang=0.0
	if age<0.545:
		var u=age/0.545
		hang=4.0*u*(1.0-u)
	elif age<0.724:
		var u=(age-0.545)/0.179
		hang=0.71*u*(1.0-u)
	elif age<0.82:
		var u=(age-0.724)/0.096
		hang=0.22*u*(1.0-u)
	var size=2.73*(1.0-smoothstep(0.973,1.202,age))*(1.0-0.56*free+0.13*hang)
	var target=Basis.from_euler(Vector3(-0.223,-0.305,0.093))*fronts[s.die-1]
	var spin=Basis.from_euler(Vector3(-9.2,11.11,-5.2)*free)
	body.basis=spin*target
	body.scale=Vector3.ONE*maxf(size,0.0001)
	body.position=Vector3(19*free,5.46*hang-3.876*free,0.0)
	for k in rings.size():
		var ring=rings[k]
		var u=clampf((age-0.507-k*0.062)/0.637,0.0,1.0)
		ring.visible=u>0.055 and u<0.965
		ring.scale=Vector3.ONE*(2.91+u*4.15)
	for k in stars.size():
		var star=stars[k]
		var u=clampf((age-0.502-(k%4)*0.026)*1.82,0,1)
		var angle=TAU*(float(k)+0.105*sin(k*9.13))/stars.size()
		var dir=Vector3(cos(angle),sin(angle),0)
		star.position=dir*(2.9+u*3.7)
		star.visible=u>0.01 and u<0.99
		star.rotation.z=u*2.121
		star.scale=Vector3.ONE*maxf(0.001,sin(u*PI)*(1.29 if k%2 else 0.70))
