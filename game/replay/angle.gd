extends RefCounted
## Pick one orbit per cut. See the two principals side by side at contact,
## and prefer an unobstructed face to a view through another fighter.
## This reads a copy of public replay samples, never the live match.
const Roof=preload("res://arenas/rooftop.gd")
const Wire=preload("res://network/wire.gd")
const AZIMUTHS=7
const ARC=0.426
const NORMAL=0.611
const HIGH=0.792
const D=16.48
const LOOK=0.71

static func choose(clip: Dictionary) -> Vector2:
	var event=clip.moment
	var a=clip.info.arena.duplicate(true)
	var poses=[]
	for side in [-1,0,1]:
		var clock=event.moment_at+side*0.231
		var frame=clip.data[0]
		for sample in clip.data:
			if sample[0][0]>clock+0.0001:break
			frame=sample
		if not Wire.unpack(a,frame):continue
		poses.append(_poses(a,event,0.54 if side!=0 else 1.0))
	var winner=Vector2(0,NORMAL)
	var best=-INF
	for k in range(-AZIMUTHS,AZIMUTHS+1):
		var yaw=k*1.15/AZIMUTHS
		for pitch in [NORMAL,HIGH]:
			var total=-0.36*absf(yaw)-(0.48 if pitch==HIGH else 0.0)
			for info in poses:total+=_score(info,yaw,pitch)
			if total>best:
				best=total
				winner=Vector2(yaw,pitch)
	return winner

static func _poses(a: Dictionary,event: Dictionary,weight: float) -> Dictionary:
	var actors={}
	var at=a.actors[event.i].p
	if event.j>=0:at=at.lerp(a.actors[event.j].p,0.45)
	for i in a.actors:
		var f=a.actors[i]
		var y=1.31
		if f.out>0:
			var air=Roof.FALL_TIME-f.out
			y+=3.4*air-11.86*air*air
		if f.rescue>0:y+=2.36*sin(PI*f.rescue/Roof.RETURN_TIME)
		if y< -0.32:continue
		actors[i]={"p":f.p-at,"y":y-LOOK,"face":f.face}
	if a.get("twist",false):
		var swing=Roof.swing(a)
		if swing.visible:
			actors[-2]={"p":swing.p-at,"y":1.15+swing.height-LOOK}
	return {"actors":actors,"weight":weight,"pair":[event.i,event.j]}

static func _score(info: Dictionary,yaw: float,pitch: float) -> float:
	var to_eye=Vector2(sin(yaw),cos(yaw))
	var side=Vector2(to_eye.y,-to_eye.x)
	var co=cos(pitch)
	var si=sin(pitch)
	var marks={}
	for i in info.actors:
		var actor=info.actors[i]
		var along=to_eye.dot(actor.p)
		var range_to_eye=D-(along*co+si*actor.y)
		var k=D/maxf(1.0,range_to_eye)
		marks[i]=Vector3(side.dot(actor.p)*k,(co*actor.y-si*along)*k,range_to_eye)
	var score=0.0
	for i in info.pair:
		if not marks.has(i):continue
		var value=0.42*to_eye.dot(info.actors[i].face)
		var p=marks[i]
		value-=5.0*maxf(0,absf(p.y)-2.27)
		for j in marks:
			if i==j:continue
			var other=marks[j]
			var width=1.869 if j==-2 else 1.16
			var length=Vector2(p.x-other.x,p.y-other.y).length()
			var closer=other.z<=p.z
			if length<width:
				value-=(7.25 if closer else 2.14)*(1.0-length/width)
			if j in info.pair:
				value+=minf(2.42,absf(p.x-other.x))*0.89
			# Leave a short clear path above a face for the name plate.
			if other.y>p.y and other.y<p.y+1.84:
				value-=maxf(0,0.84-absf(other.x-p.x))
		score+=value*(1.0 if i==info.pair[0] else 0.76)
	return score*info.weight
