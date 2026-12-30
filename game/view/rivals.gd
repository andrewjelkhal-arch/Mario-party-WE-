extends SubViewport
## Both close-ups share one transparent frame in the betting panel.
## A contractor wears the same hard hat as the replacement in the arena.
const Actor=preload("res://view/actor.gd")
const Light=preload("res://view/light.gd")
var cast=[]
var start=-1.0
var seats=[]
var calls=[0,0]
var applause=[-10.0,-10.0]
var epoch=-1

func quality(high: bool) -> void:
	size=Vector2i(864,333) if high else Vector2i(576,222)
	msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED

func setup(high: bool) -> void:
	own_world_3d=true
	transparent_bg=true
	quality(high)
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var world=Node3D.new()
	add_child(world)
	var env=Light.studio(world,"061829",false,false).environment
	env.tonemap_exposure=0.94
	env.adjustment_saturation=1.14
	Light.camera(world,Vector3(0,1.43,7.0),Vector3(0,1.45,0),2.37)

func update_cast(s: Dictionary,t: float,still: bool) -> void:
	if s.epoch!=epoch:
		start=t
		epoch=s.epoch
		for actor in cast:actor.free()
		cast.clear()
		seats.clear()
		for side in 2:
			var player=s.contest.sides[side][0]
			seats.append(player)
			var actor=Actor.new()
			add_child(actor)
			actor.build(s.seats[player].face,false,player==s.contest.proxy,true)
			# Keep the rabbit's ears, dorsal fin and hard hats in the frame.
			if actor.face_id==3:actor.scale=Vector3.ONE*0.868
			elif actor.face_id in [1,4]:actor.scale=Vector3.ONE*0.946
			cast.append(actor)
			applause[side]=-10.0
			calls[side]=0
	for k in 2:
		var count=0
		for ticket in s.bets:
			if ticket.pick==k and ticket.amount>0:count+=1
		if count>calls[k]:
			applause[k]=t
			calls[k]=count
		var dir=1 if k==0 else -1
		var elapsed=maxf(0.0,t-start)
		var land=0.0 if still else exp(-elapsed*11.2)*cos(elapsed*12.5)
		var vote=0.0 if still else sin(PI*clampf((t-applause[k])/0.43,0,1))
		var v=cast[k]
		var p=0.0 if still else t+k*0.78
		v.position=Vector3(-dir*(1.66+0.236*land-0.064*vote),0,0)
		v.rotation.y=dir*(0.50+0.05*sin(p*1.75)+0.11*vote-0.15*land)
		v.pose(p,0,0,0.81+0.14*sin(p*3.83))
		v.expression(p,0.438+0.227*sin(p*2.6),vote*0.8)
		v.head.rotation.z+=dir*(0.11+0.08*vote)
		v.head.rotation.y+=dir*0.16
		v.body.rotation.x+=0.15+0.115*vote
		v.arms[k].rotation.x-=0.48+vote*0.62
		v.arms[k].rotation.z+=dir*0.24
		v.arms[1-k].rotation.x-=0.26
