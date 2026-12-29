extends "res://ui/placards.gd"
## The director moves the camera *after* the arena animates. Reproject
## through that final transform. The two credited players get names while
## everyone visible, including a bystander, keeps a clear face or turret.
const SINGLE=156.0
const PAIR=238.0
const STRIP=38.0
const TITLE=Rect2(26,74,650,82)
var last_time=-1.0
var last_wide=false
var last_saved=false
var radii={}
const EDGE=Vector2(11,6)

func show(drive,stage,saved: bool) -> Array:
	var s=drive.state
	var a=s.arena
	var race=a.game==2
	var event=drive.clip.moment
	var wide=drive.wide or stage.reduced
	var dt=drive.playhead-last_time
	if dt<0 or dt>0.16 or last_wide!=wide or last_saved!=saved:zone=-1
	last_time=drive.playhead
	last_wide=wide
	last_saved=saved
	frame.sync(stage,race)
	_circles(stage,race)
	limits=Rect2(19,98,1562,602 if saved else 535)
	begin(frame.points,stage.get_instance_id(),dt,[TITLE])
	var labels=[]
	var seen={}
	for k in [event.i,event.j]:
		if not a.actors.has(k):continue
		var id=a.actors[k].side if race else k
		if seen.has(id) or not frame.points.has(id):continue
		seen[id]=true
		if not race and a.actors[k].out>0 and _hidden(stage,id,a.radius):continue
		var point=frame.points[id]
		var target=frame.marks[id]
		# A number stuck on the bezel is easy to mistake for a driver or
		# fighter who is still on screen.
		if not frame.SCREEN.grow(-8).has_point(target):continue
		if target.y>limits.end.y+80 or target.y<limits.position.y-21:continue
		# A hit from a shared car could be a pulse from either seat or a
		# shot fired just before the swap. Keep the crew colors on the car.
		var seats=a.cars[id].crew if race else [id]
		var width=PAIR if seats.size()>1 else SINGLE
		var rect=place(id,point,width,STRIP)
		var link=_route(id,rect)
		labels.append({"box":rect,"anchor":point,"point":link.tip,"id":id,"seats":seats,
			"parts":link.parts,"dot":link.dot})
	return labels

func _hidden(stage,i: int,radius: float) -> bool:
	# Is a falling face hidden on the far side of the platform?
	var p=stage.actors[i].character.head.global_position
	if p.y>=0.0:return false
	var cam=stage.camera
	var ray=cam.position-p
	var crossing=p-ray*(p.y/ray.y)
	return Vector2(crossing.x,crossing.z).length()<radius

func _circles(stage,race: bool):
	radii.clear()
	var camera=stage.camera
	var px=900.0/camera.size if race else 450.0/tan(deg_to_rad(camera.fov)*0.5)
	for k in frame.marks:
		if race:
			radii[k]=px*0.455
		else:
			var head=stage.actors[k].character.head.global_position
			radii[k]=px*0.45/maxf(1.0,(camera.position-head).dot(camera.basis.z))

# Prefer a direct line to the closest shoulder or edge of the turret.
# When the line would pass across a face, try its other side. If the
# subject is boxed in, tuck the line behind the intervening bodies.
func _route(id: int,rect: Rect2) -> Dictionary:
	var head=frame.marks[id]
	var origin=head.clamp(rect.position+EDGE,rect.end-EDGE)
	var direction=head.direction_to(origin)
	var radius=radii[id]
	var best=INF
	var start=origin
	var tip=head
	var show_dot=true
	for step in [0,1,-1,2,-2,3,-3,4,-4]:
		var p=head+direction.rotated(step*0.338)*radius*1.24
		var q=p.clamp(rect.position+EDGE,rect.end-EDGE)
		var cost=absf(step)*4.0+0.116*p.distance_to(q)
		var visible=true
		if cost>=best:continue
		for k in radii:
			var center=frame.marks[k]
			var reach=radii[k]
			if k!=id and center.distance_to(p)<reach+7.0:
				cost+=97.0
				visible=false
			var nearest=Geometry2D.get_closest_point_to_segment(center,q,p)
			var overlap=reach+3.7-nearest.distance_to(center)
			if overlap>0:cost+=21.0+overlap
		if cost<best:
			start=q
			tip=p
			best=cost
			show_dot=visible
		if step==0 and best<20.0:break
	var parts=[]
	var length=start.distance_to(tip)
	if length>0.05:
		var axis=start.direction_to(tip)
		var cuts=[]
		for k in radii:
			var v=frame.marks[k]-start
			var r=radii[k]+3.7
			var h=absf(v.cross(axis))
			if h>=r:continue
			var x=v.dot(axis)
			var half=sqrt(maxf(0,r*r-h*h))
			if x+half<=0 or x-half>=length:continue
			cuts.append(Vector2(x-half,x+half))
		cuts.sort()
		var prev=0.0
		for gap in cuts:
			if prev<gap.x:parts.append([start+axis*prev,start+axis*gap.x])
			prev=maxf(prev,gap.y)
		if prev<length:parts.append([start+axis*prev,tip])
	return {"dot":show_dot,"tip":tip,"parts":parts}
