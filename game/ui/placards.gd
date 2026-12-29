extends RefCounted
## Label centers are points. Grow the occupied rectangles by the radius
## of one label and project its preferred center onto the nearest free space.
## Stay close to the previous offset to avoid flicker in a moving crowd.
const HANDOFF=Rect2(629,368,342,121)
const HEIGHT=29.0
const ABOVE=Vector2(0,-20)
const BODY=[Rect2(-30,-2,60,92),Rect2(-36,-1,72,59)]
const LIMITS=Rect2(6,89,1588,672)
var previous={}
var obstacles=[]
var offsets={}
var zone=-1
var memory=0.0
var frame_time=0.0

func arrange(s: Dictionary,anchors: Dictionary,local: Array,generation: int,delta: float,bodies: Dictionary={}) -> Array:
	var a=s.arena
	var race=a.game==2
	var duos=race and a.cars[0].crew.size()>1
	var points={}
	for i in anchors:
		if race or a.actors[i].out<=0.0:points[i]=anchors[i]
	var exclusions=[]
	if duos and absf(a.duration/2.0-a.t)<3.1:exclusions.append(HANDOFF.grow(5))
	if s.phase=="countdown" or a.t<0.57:exclusions.append(Rect2(701,301,198,211))
	if not race:
		exclusions.append(Rect2(17,100,290,458))
		exclusions.append(Rect2(1215,97,359,220))
		exclusions.append(Rect2(1318,321,254,186))
	begin(points,race,generation,delta,exclusions,bodies)
	var labels=[]
	for i in points:
		var pos=points[i]
		var seat=a.cars[i].driver if race else i
		var partner=a.cars[i].gunner if duos else -1
		var focus=seat in local or partner in local
		var temp=seat==s.contest.proxy
		var box=place(i,pos,86.0 if duos else 58.0 if temp else 46.0)
		labels.append({"id":i,"point":pos,"box":box,"seat":seat,"partner":partner,"temp":temp,"focus":focus})
	return labels

func begin(points: Dictionary,race: bool,generation: int,delta: float,exclusions: Array=[],bodies: Dictionary={}) -> void:
	previous=offsets if generation==zone else {}
	zone=generation
	offsets={}
	obstacles=exclusions.duplicate()
	var collider=BODY[int(race)]
	for id in points:obstacles.append(bodies.get(id,Rect2(collider.position+points[id],collider.size)))
	frame_time=clampf(delta,0.0,0.067)
	memory=exp(-9.0*frame_time)

func place(id: int,point: Vector2,width: float) -> Rect2:
	var radius=Vector2(width*0.5,HEIGHT*0.5)
	var ideal=point+ABOVE
	var desired=ideal
	if previous.has(id):
		var keep=memory
		# Avoid carrying a distant label around the outside of the pack.
		# Use time, not the number of renders, to relax back into place.
		if frame_time>0 and previous[id].length_squared()>4225.0:
			keep*=pow(clampf((130.0-previous[id].length())/65.0,0.0,1.0),60.0*frame_time)
		desired=point+ABOVE.lerp(previous[id],keep)
	var center=_fit(desired,radius)
	offsets[id]=center-point
	var box=Rect2(center-radius,radius*2)
	obstacles.append(box.grow(4))
	return box

func _fit(target: Vector2,radius: Vector2) -> Vector2:
	var lo=LIMITS.position+radius
	var hi=LIMITS.end-radius
	var center=target.clamp(lo,hi)
	var inflated=radius+Vector2.ONE
	var pad=inflated*2
	var collisions=[]
	var direct=true
	for block in obstacles:
		var rect=Rect2(block.position-inflated,block.size+pad)
		if rect.has_point(center):direct=false
		collisions.append(rect)
	if direct:return center
	# On a vertical slice, a legal point nearest the target is either at
	# the original height or just beyond a connected set of obstructions.
	var best=Vector2.ZERO
	var cost=INF
	var columns=[center.x]
	for rect in collisions:
		columns.append(rect.position.x-0.125)
		columns.append(rect.end.x+0.125)
	for x in columns:
		if x<lo.x or x>hi.x:continue
		var dx=(center.x-x)*(center.x-x)
		if dx>=cost:continue
		var up=center.y
		var down=center.y
		var changed=true
		while changed:
			changed=false
			for rect in collisions:
				if x<rect.position.x or x>rect.end.x:continue
				if up>=rect.position.y and up<=rect.end.y:
					up=rect.position.y-0.125
					changed=true
				if down>=rect.position.y and down<=rect.end.y:
					down=rect.end.y+0.125
					changed=true
		for y in [up,down]:
			if y<lo.y or y>hi.y:continue
			var distance=dx+(center.y-y)*(center.y-y)
			if distance<cost:
				best=Vector2(x,y)
				cost=distance
	return best if cost<INF else center
