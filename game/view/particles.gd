extends Node3D
## Tiny pooled mesh effects with analytic arcs. Used only in presentation.
const S=preload("res://view/sculpt.gd")
var pieces=[]
var cursor=0
var rng=RandomNumberGenerator.new()

func setup(count: int) -> void:
	rng.seed=16830
	for i in count:
		var n=S.box(self,Vector3.ZERO,Vector3.ONE,"ffffff")
		n.visible=false
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pieces.append({"node":n,"t":-1.0})

func rewind() -> void:
	cursor=0
	for p in pieces:
		p.t=-1.0
		p.node.visible=false

func burst(pos: Vector3, palette: Array, count: int=14, power: float=1.0, bills: bool=false) -> void:
	for j in count:
		var p=pieces[cursor]
		cursor=(cursor+1)%pieces.size()
		p.t=rng.randf_range(0.31,0.82)*power
		p.total=p.t
		p.nudge=Vector3(rng.randf_range(-1,1),0,rng.randf_range(-1,1)).normalized()
		p.v=(p.nudge*rng.randf_range(1.15,6.02)+Vector3.UP*rng.randf_range(2.0,7.26))*power
		p.gravity=12.0 if bills else 21.0
		p.spin=Vector3(rng.randf_range(-7,9),rng.randf_range(-10,12),rng.randf_range(-7,9))
		p.node.material_override=S.paint(palette[j%palette.size()],"lit")
		p.node.position=pos+p.nudge*0.16
		p.node.visible=true
		p.size=(Vector3(0.442,0.032,0.231) if bills else Vector3(0.125,0.119,0.245))*rng.randf_range(0.51,1.5)*power
		p.node.scale=p.size

func step(dt: float) -> void:
	for p in pieces:
		if p.t<0:
			continue
		p.t-=dt
		if p.t<=0:
			p.node.visible=false
			continue
		p.v.y-=dt*p.gravity
		p.node.position+=p.v*dt
		p.node.rotation+=p.spin*dt
		p.node.scale=p.size*clampf(p.t*5,0.01,1.0)
