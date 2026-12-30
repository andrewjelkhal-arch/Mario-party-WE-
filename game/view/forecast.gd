extends SubViewport
## A short on-air close for the forecast. The server has already committed
## the three results. Pose the same dice used to move the board pieces.
const Light=preload("res://view/light.gd")
const Dice=preload("res://view/die.gd")
const C=preload("res://core/config.gd")
const DURATION=0.53
const GAP=0.078
const REVEAL=DURATION+GAP*(C.PROP_DICE-1)
var dice=[]
var stopped=false
var previous=[]

func quality(high: bool) -> void:
	size=Vector2i(756,288) if high else Vector2i(504,192)
	msaa_3d=Viewport.MSAA_2X if high else Viewport.MSAA_DISABLED
	stopped=false

func setup(high: bool,count: int=C.PROP_DICE) -> void:
	own_world_3d=true
	transparent_bg=true
	quality(high)
	var studio=Node3D.new()
	add_child(studio)
	var env=Light.studio(studio,"102842",false,false).environment
	env.tonemap_exposure=0.925
	Light.camera(studio,Vector3(0,0,10),Vector3.ZERO,3.9 if count==C.PROP_DICE else 5.26)
	for i in count:
		var die=Dice.new()
		studio.add_child(die)
		die.make_die()
		dice.append(die)

func update_roll(results: Array,age: float,reduce: bool) -> void:
	var extra=results.size()-C.PROP_DICE
	var settled=reduce or age>=REVEAL+extra*GAP
	if stopped and settled and results==previous:return
	previous=results
	stopped=settled
	for i in results.size():
		var model=dice[i]
		var step=clampf((age-i*GAP)/DURATION,0,1) if not settled else 1.0
		var free=1.0-smoothstep(0.0,0.92,step)
		var up=sin(PI*clampf(step*1.36,0,1))
		var bump=sin(PI*clampf((step-0.736)/0.264,0,1))
		var side=i-(results.size()-1)*0.5
		var incline=clampf(side,-1.0,1.0)
		var target=Basis.from_euler(Vector3(-0.19,incline*0.225,incline*0.083))*model.fronts[results[i]-1]
		model.body.basis=Basis.from_euler((Vector3(-4.63,5.8,-0.81)+Vector3(0.763,0.872,2.4)*side)*free)*target
		var gap=signf(side)*0.43 if extra else 0.0
		model.body.position=Vector3(side*3.02+gap,0.416*up+0.083*bump-0.22*free-0.108,0)
		model.body.scale=Vector3.ONE*(1.088-0.454*free-0.088*up)
	render_target_update_mode=SubViewport.UPDATE_ONCE if stopped else SubViewport.UPDATE_ALWAYS
