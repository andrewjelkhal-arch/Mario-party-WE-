extends SubViewport
## Animate the same ivory die that moves the cast. No match randomness
## is consumed and a resting die doesn't need another 3D pass.
const Light=preload("res://view/light.gd")
const Dice=preload("res://view/die.gd")
var die=Dice.new()
var parked=false
var previous=-1
const PERIOD=7.6
const TOSS=0.94
const FACES=[4,2,5,0,3,1]
var frame=Rect2()
var height=0.0

func setup(low: bool) -> void:
	own_world_3d=true
	transparent_bg=true
	size=Vector2i.ONE*(152 if low else 256)
	msaa_3d=Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	var studio=Node3D.new()
	add_child(studio)
	var env=Light.studio(studio,"102842",false,false).environment
	env.tonemap_exposure=1.0
	Light.camera(studio,Vector3(0,0,9),Vector3.ZERO,4.12)
	studio.add_child(die)
	die.make_die()

func present(age: float,still: bool) -> void:
	var phase=0.0 if still else fposmod(age,PERIOD)
	var turn=0 if still else int(age/PERIOD)
	var rest=still or phase>=TOSS
	var face=FACES[turn%6]
	var beat=0.0 if still else sin(age*2.7)
	height=0.0
	if parked and rest and face==previous:
		_place(beat)
		return
	parked=rest
	previous=face
	var entry=Basis.from_euler(Vector3(-0.23,0.41,-0.26))
	var rotation=entry*die.fronts[face]
	if not rest:
		# One release and a much smaller second bounce. Land on a
		# deterministic face, independent of frame rate or a window stall.
		var u=phase/TOSS
		var p=clampf(u/0.74,0.0,1.0)
		var bounce=maxf(0.0,(u-0.74)/0.26)
		height=4.0*(p*(1-p)+0.174*bounce*(1-bounce))
		var start=entry*die.fronts[FACES[posmod(turn-1,6)]]
		var n=smoothstep(0.0,1.0,p)
		rotation=start.slerp(rotation,n)
		rotation=Basis(Vector3(0.60,0.89,0.21).normalized(),TAU*n)*rotation
		rotation=Basis(Vector3.FORWARD,0.097*sin(PI*bounce))*rotation
	die.body.basis=rotation
	die.body.scale=Vector3.ONE*(1.0+0.055*height)
	_place(beat)
	render_target_update_mode=SubViewport.UPDATE_ONCE if rest else SubViewport.UPDATE_ALWAYS

func _place(beat: float) -> void:
	var center=Vector2(631+height*93,261-height*19+beat*3)
	frame=Rect2(center-Vector2(75,75),Vector2(150,150))
