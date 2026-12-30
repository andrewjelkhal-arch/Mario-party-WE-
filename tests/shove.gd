extends SceneTree
## Exercise the same geometry and time values used in the arena.
const Actor=preload("res://view/actor.gd")
const Shove=preload("res://view/shove.gd")
const A=Shove.Arena
const C=A.C
var errors=0
var checks=0
var min_case=INF
var min_foot=INF
var frames=0
var contact=0

func expect(ok: bool,why: String) -> void:
	checks+=1
	if ok:return
	if errors<5:printerr("FAIL ",why)
	errors+=1

func sample(i: int,quiet: bool) -> void:
	var p=Actor.new()
	p.build(i,true,quiet)
	var case_points=p.case_prop.get_child(0).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var shoe=p.legs[0].get_child(0).mesh.get_aabb()
	for mode in ["wait","run","swipe","dash","guard","impact","return"]:
		var swinging=mode in ["swipe","dash"]
		var far=-INF
		var at_hit=0.0
		for j in 72:
			var t=j*C.TICK
			var age=minf(t,A.SWING)
			var freeze=maxf(0.0,0.42-t) if mode=="impact" else 0.0
			var delay=maxf(0.0,A.WINDUP-age) if swinging else 0.0
			var status={"cd":A.SWING-age if swinging else 0.0,"stun":freeze,"charge":delay,"recent":0.0,
				"out":0.0,"rescue":maxf(0,A.RETURN_TIME-age) if mode=="return" else 0.0}
			var beat=Shove.since_impact(status)
			var windup=sin(PI*delay/A.WINDUP)
			var swing=Shove.extension(beat)
			var step=1.0 if mode in ["dash","run"] else 0.0
			var guard=1.0 if mode=="guard" else 0.0
			var stagger=clampf(freeze*3.12,0,1)
			p.rotation.x=-0.15-freeze*(0.81 if quiet else 1.84)
			p.pose(t,step,swing,guard,0.86 if status.rescue>0 else 0.0)
			p.impact_pose(windup,stagger*(0.3 if quiet else 1),0,t)
			if status.rescue<=0:Shove.apply(p,t,step,beat,guard,freeze,quiet)
			var frame=p.transform*p.body.transform
			var grip=frame*p.arms[0].transform*p.case_prop.transform
			var height=INF
			var reach=-INF
			for v in grip*case_points:
				height=minf(v.y,height)
				reach=maxf(v.z,reach)
			min_case=minf(min_case,height)
			var sole=INF
			for leg in p.legs:sole=minf(sole,(frame*leg.transform*shoe).position.y)
			min_foot=minf(min_foot,sole)
			expect(height>0.0 and sole*0.81+0.072>0.0,"deck clear "+mode+" "+str(i)+" "+str(t))
			expect(grip.is_finite() and absf(grip.basis.determinant()-1.0)<0.00002,"stable hand attachment")
			far=maxf(far,reach)
			if swinging and j==ceili(A.WINDUP/C.TICK):
				var center=grip*Vector3(0,-0.448,0)
				at_hit=reach
				expect(swing>0.96 and absf(center.x)<0.18 and center.z>1.49,"aligned with hit on first active step "+str(center))
				contact+=1
			frames+=1
		if swinging:expect(at_hit+0.07>far and at_hit>1.81,"peak reach at contact")
		elif mode in ["run","wait"]:expect(far<1.35,"no idle jabs")
	p.free()

func _initialize() -> void:
	for i in 8:
		for quiet in [true,false]:sample(i,quiet)
	for j in 14:
		var interrupted={"cd":A.SWING-0.34-j*C.TICK,"charge":0.0,"stun":0.0,"recent":A.CREDIT_TIME-0.34,"out":0.0,"rescue":0.0}
		expect(Shove.since_impact(interrupted)>=Shove.RECOVERY,"cooldown is not proof of a strike")
	print(frames," frames • ",contact," contacts • lowest case / shoe in world units ",snappedf(min_case*0.81+0.072,0.001)," / ",snappedf(min_foot*0.81+0.072,0.001))
	if errors==0:print("PASS shove / ",checks," checks")
	else:printerr("FAIL shove ",errors," errors")
	quit(1 if errors else 0)
