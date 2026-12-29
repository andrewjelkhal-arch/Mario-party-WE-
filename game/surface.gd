extends RefCounted
## Local-only pointer controls. Only a direction and two buttons leave this
## client, through the same input buffer and limits as a physical controller.
const KEYS=0
const MOUSE=1
const TOUCH=2
const STYLES=["Keys & pads","Mouse","Touch"]
const PAD=Vector2(161,737)
const RADIUS=104.0
const KEYS_AT=[Vector2(1326,779),Vector2(1486,696)]
const BUTTON_SIZE=[80.0,72.0]
const LANES=Rect2(53,690,405,137)
const NONE=Vector2(-1,-1)
const PULSE=4
var chosen=-1
var detected=false
var origin=PAD
var axis=Vector2.ZERO
var pointer=NONE
var stick=-1
var lane_finger=-1
var lane=-1
var owner=[-1,-1]
var sticky=[0,0]
var gui=-1
var countdown=-1

func mode() -> int:
	return chosen if chosen>=0 else TOUCH if detected else KEYS

func select_mode(value: int) -> void:
	chosen=value if value in [KEYS,MOUSE,TOUCH] else -1
	clear()

func clear() -> void:
	gui=-1
	origin=PAD
	axis=Vector2.ZERO
	stick=-1
	lane_finger=-1
	lane=-1
	pointer=NONE
	owner=[-1,-1]
	sticky=[0,0]
	countdown=-1

func start_phase(phase: String,epoch: int) -> void:
	# Allow a thumb already steering at the end of GO to keep its grip.
	if phase!="live" or countdown!=epoch-1:
		clear()
	countdown=epoch if phase=="countdown" else -1

func pressed(button: int) -> bool:
	return owner[button]!=-1 or sticky[button]>0

func _press(index: int,button: int) -> bool:
	if owner[button]!=-1:return false
	owner[button]=index
	sticky[button]=PULSE
	return button==0

func lift(index: int,cancelled: bool=false) -> void:
	if index==stick:
		stick=-1
		origin=PAD
		axis=Vector2.ZERO
	if index==lane_finger:
		lane_finger=-1
		if cancelled:lane=-1
	for k in 2:
		if owner[k]==index:
			owner[k]=-1
			if cancelled:sticky[k]=0

func _steer(pos: Vector2) -> void:
	# Keep the thumb near the player’s hand, even on very long drags.
	var d=pos-origin
	if d.length()>RADIUS*1.5:
		origin=pos-d.limit_length(RADIUS*1.5)
	var amount=clampf((d.length()-11.0)/63.0,0.0,1.0)
	axis=d.normalized()*amount

func _lane(pos: Vector2,centers: Array) -> void:
	if LANES.grow(23).has_point(pos):
		lane=clampi(floori((pos.x-LANES.position.x)*3.0/LANES.size.x),0,2)
	elif pos.y>158 and pos.y<654 and centers.size()==3:
		lane=0
		for j in range(1,3):
			if absf(pos.x-centers[j])<absf(pos.x-centers[lane]):lane=j

func drag(index: int,pos: Vector2,centers: Array) -> void:
	if index==stick:_steer(pos)
	elif index==lane_finger:_lane(pos,centers)

func touch(index: int,pos: Vector2,mine: bool,centers: Array) -> bool:
	lift(index,true)
	var first=0 if pos.distance_to(KEYS_AT[0])<pos.distance_to(KEYS_AT[1]) else 1
	if pos.distance_to(KEYS_AT[first])<BUTTON_SIZE[first]+25:
		return _press(index,first)
	if mine:
		if lane_finger==-1:
			lane_finger=index
			_lane(pos,centers)
	elif stick==-1 and pos.x<805 and pos.y>118:
		stick=index
		origin=PAD if pos.distance_to(PAD)<138 else pos
		_steer(pos)
	return false

func point(pos: Vector2,mine: bool,centers: Array) -> void:
	pointer=pos
	if mine and pos!=NONE and centers.size()==3:
		_lane(Vector2(pos.x,400),centers)

func click(button: int,down: bool) -> bool:
	if down:return _press(button,button)
	lift(button)
	return false

func combine(input: Dictionary,mine: bool,current: int,target: Vector2,toggle: bool) -> void:
	if mine:
		if lane==current:lane=-1
		if absf(input.dir.x)>0.3:lane=-1
		if lane>=0:input.dir=Vector2(signi(lane-current),0)
	elif mode()==TOUCH and stick!=-1:
		input.dir=axis
	elif mode()==MOUSE and pointer!=NONE and target!=NONE and input.dir.is_zero_approx():
		var d=pointer-target
		input.dir=d.normalized()*clampf((d.length()-24.0)/71.0,0.0,1.0)
	if not toggle and pressed(0):input.a=true
	if pressed(1):input.b=true
	for k in 2:
		sticky[k]=maxi(0,sticky[k]-1)
