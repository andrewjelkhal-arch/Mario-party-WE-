extends RefCounted
## Read-only board inspection. Projection and wallet animations live on each
## machine. They never call an action, pause a decision or mutate the book.
const C=preload("res://core/config.gd")
const B=preload("res://core/bank.gd")
var pinned=-1
var hover=-1
var changed=0.0
var dismissed=-1
var last=[]
var transfers=[]
var in_board=false

func reset() -> void:
	hover=-1
	dismissed=-1
	pinned=-1
	changed=0.0
	transfers.clear()
	last.clear()
	in_board=false

func phase(s: Dictionary,t: float,on_board: bool) -> void:
	if not on_board:
		reset()
		return
	in_board=true
	if s.phase=="roll":
		pinned=-1
		hover=-1
		changed=t
	var now=s.accounts.map(func(a):return a.cash)
	if last.size()==now.size():
		for j in now.size():
			if last[j]!=now[j]:
				transfers=transfers.filter(func(d):return d.j!=j)
				var lot=s.built if s.phase=="move" and s.built>=0 else s.seats[s.turn].pos
				transfers.append({"j":j,"money":now[j]-last[j],"at":t,"lot":lot})
	last=now

func cycle(s: Dictionary,direction: int) -> void:
	if not in_board:
		return
	var from=pinned if pinned>=0 else s.seats[s.turn].pos
	pinned=posmod(from+direction,C.SPACES)

static func corners(stage,j: int) -> PackedVector2Array:
	var result=PackedVector2Array()
	var half=1.12 if j%8 in [4,5,6] else 1.282
	var a=stage.axis(j)
	var point=stage.points[j]+Vector3.UP*0.62
	for edge in [Vector3(-half,0,-1.251),Vector3(half,0,-1.251),Vector3(half,0,1.251),Vector3(-half,0,1.251)]:
		result.append(stage.projected(point+edge.rotated(Vector3.UP,a)))
	return result

func pick(stage,pos: Vector2) -> int:
	if not in_board or stage==null or not Rect2(0,91,1201,689).has_point(pos):
		return -1
	for j in C.SPACES:
		var p=stage.projected(stage.points[j]+Vector3.UP*0.62)
		if p.distance_squared_to(pos)<4800 and Geometry2D.is_point_in_polygon(pos,corners(stage,j)):
			return j
	return -1

func toggle(stage,pos: Vector2) -> bool:
	var chosen=pick(stage,pos)
	var previous=pinned
	pinned=chosen if chosen!=pinned else -1
	hover=-1
	dismissed=chosen
	return previous!=pinned

func aim(stage,pos: Vector2,time: float) -> void:
	var next=pick(stage,pos)
	if next!=hover:
		hover=next
		if next!=dismissed:
			dismissed=-1
		changed=time

func selected(t: float) -> int:
	return pinned if pinned>=0 else hover if hover!=dismissed and t-changed>0.21 else -1

func visible_lot(phase_name: String,t: float,use_mouse: bool) -> int:
	if not in_board or (pinned<0 and (phase_name=="move" or not use_mouse)):return -1
	return selected(t)

static func civic(j: int) -> String:
	match j:
		0:return "Collect %d for passing this space or landing here."%C.PAYDAY
		8:return "Pay an audit fine of up to %d. Then keep playing."%C.AUDIT
		16:return "Pick high or low on the next %d dice for %d chips."%[C.PROP_DICE,C.PROP_COST]
		24:return "The player in last place receives %d from the city."%C.BAILOUT
		_:return "Draw a headline. Property, cash or the lead can change hands."
