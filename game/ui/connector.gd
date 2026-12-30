extends RefCounted
## A tag can fit between two people while the line pointing to its player
## runs underneath a third number. Route after the whole pack is placed.
const EDGE=Vector2(7,6)

static func route(frame,labels: Array,stage,racing: bool,last: Dictionary,dt: float) -> Dictionary:
	var radii=frame.marker_radii(stage,racing)
	for tag in labels:
		tag.head=frame.marks[tag.id]
		tag.radius=radii[tag.id]
		tag.field=tag.box.grow(3.5 if tag.focus else 1.0)
		tag.safe=tag.radius+(10.0 if racing else 6.5)
		tag.keep=tag.radius+4.5
	var current={}
	for tag in labels:
		_aim(tag,labels,last.get(tag.id,Vector2.ZERO),dt)
		current[tag.id]=tag.head.direction_to(tag.bend)
	return current

# Start on the nearest edge, then try exposed corners and both sides
# of the obstruction. Only build the longer alternatives if needed.
static func _aim(tag: Dictionary,labels: Array,prev: Vector2,dt: float) -> void:
	var rect:Rect2=tag.box
	var lo=rect.position+EDGE
	var hi=rect.end-EDGE
	var head:Vector2=tag.head
	var preferred=head.clamp(lo,hi)
	var best=INF
	var options=[PackedVector2Array([preferred])]
	# Nudge a moving arrow toward the direct path. A previous heading
	# is only a preference. Clear paths take priority over continuity.
	var desired=head.direction_to(preferred)
	var adjust=prev!=Vector2.ZERO and desired.dot(prev)<0.95
	if adjust:
		var direction=prev.slerp(desired,1.0-exp(-10.0*dt))
		if direction.dot(desired)>0.2:
			options.append(PackedVector2Array([head+direction*(tag.keep+12.0)]))
	var wide=false
	var n=0
	while n<=options.size():
		if n==options.size():
			if best<180.0 or wide:break
			wide=true
			_surround(options,tag,labels,lo,hi,preferred,head)
		var path:PackedVector2Array=options[n]
		var first=path[0]
		var bend=path[-1]
		var a=first.clamp(lo,hi)
		var dir=head.direction_to(bend)
		var b=head+dir*minf(tag.keep,head.distance_to(bend))
		if first!=a:path.insert(0,a)
		path.append(b)
		n+=1
		var d=a.distance_to(first)+first.distance_to(bend)+bend.distance_to(b)
		# Scores are in design pixels, including penalties. A hidden
		# number costs more than the entire width of the playfield.
		var price=d+preferred.distance_to(a)*0.17+(path.size()-2)*4
		if prev!=Vector2.ZERO:
			price+=(1.0-prev.dot(dir))*50.0
		if price>=best:continue
		if path.size()>=3:
			# No acute outside corners or hairpins in a thick polyline.
			if bend.distance_to(b)<0.5:continue
			var reverse=false
			for i in range(2,path.size()):
				if path[i-2].direction_to(path[i-1]).dot(path[i-1].direction_to(path[i])) < -0.46:reverse=true
			if reverse:continue
		for other in labels:
			if other.id==tag.id and path.size()<3:continue
			var c:Vector2=other.head
			var gap=INF
			var hit=false
			for i in range(1,path.size()):
				var p=path[i-1]
				var q=path[i]
				if other.id!=tag.id and _cut(p,q,other.field):hit=true
				gap=minf(gap,c.distance_to(Geometry2D.get_closest_point_to_segment(c,p,q)))
			if hit:
				price+=2000.0
				if n==1:_edges(options,other.field.grow(2.0),preferred,head)
			if price>=best:break
			if other.id==tag.id:
				if gap<tag.radius+2.5:price+=400.0
				continue
			var arrow=false
			if tag.focus:
				arrow=Geometry2D.get_closest_point_to_segment(c,b,b+dir*10.0).distance_to(c)<other.radius+10.0
				if arrow:price+=66.0
			if gap<other.safe or arrow:
				price+=maxf(0,other.safe-gap)*4.0
				if gap<other.radius+3.0:price+=225.0
				if n==1:
					var side=dir.orthogonal()*(other.safe+7.0)
					options.append(PackedVector2Array([c+side]))
					options.append(PackedVector2Array([c-side]))
					if gap<other.radius+3.0:
						var radius=Vector2.ONE*(other.keep+1.0)
						_edges(options,Rect2(c-radius,radius*2.0),preferred,head)
			if price>=best:break
		if price<best:
			tag.origin=a
			tag.bend=bend
			tag.tip=b
			tag.line=d>3.0
			tag.path=path
			best=price
		if n==1:
			if options.size()==1:break
			if tag.focus or price>80:
				var follow=prev if prev!=Vector2.ZERO else dir
				for angle in [-0.45,0.45]:
					options.append(PackedVector2Array([head+follow.rotated(angle)*(tag.keep+16.0)]))
			for j in 4:
				var p=Vector2(lo.x if j%2 else hi.x,lo.y if j<2 else hi.y)
				if p!=preferred:options.append(PackedVector2Array([p]))

# A badge immediately above another may have to clear both numbers.
static func _surround(options: Array,tag: Dictionary,labels: Array,lo: Vector2,hi: Vector2,a: Vector2,head: Vector2) -> void:
	var shield=Rect2()
	for other in labels:
		if other.id==tag.id:continue
		var r=Vector2.ONE*(other.radius+4.0)
		var body=Rect2(other.head-r,r*2.0)
		for shape in [other.field,body]:
			if _cut(a,head,shape):
				shield=shield.merge(shape) if shield.has_area() else shape
	if shield.has_area():_edges(options,shield.grow(1.0),a,head)
	for k in 16:
		var approach=Vector2.from_angle(TAU*k/16.0)
		var p=head+approach*(tag.keep+17.0)
		options.append(PackedVector2Array([p]))
		for other in labels:
			if other.id==tag.id:continue
			var from=p.clamp(lo,hi)
			var field=other.field
			if not _cut(from,p,field):
				if Geometry2D.get_closest_point_to_segment(other.head,from,p).distance_to(other.head)>=other.keep:continue
				var radius=Vector2.ONE*(other.radius+4.0)
				field=Rect2(other.head-radius,radius*2.0)
			var block=field.grow(1.1)
			for j in 4:
				var q=block.get_center()+block.size*0.5*Vector2(1 if j%2 else -1,1 if j<2 else -1)
				options.append(PackedVector2Array([q,p]))

static func _edges(options: Array,block: Rect2,a: Vector2,b: Vector2) -> void:
	var l=block.position
	var h=block.end
	var corners=[l,Vector2(h.x,l.y),h,Vector2(l.x,h.y)]
	for j in 4:
		var p:Vector2=corners[j]
		var q:Vector2=corners[(j+1)%4]
		options.append(PackedVector2Array([p]))
		if p.distance_to(a)+q.distance_to(b)>q.distance_to(a)+p.distance_to(b):
			options.append(PackedVector2Array([q,p]))
		else:options.append(PackedVector2Array([p,q]))

static func _cut(a: Vector2,b: Vector2,rect: Rect2) -> bool:
	var d=b-a
	if not Rect2(a,d).abs().intersects(rect,true):return false
	if absf(d.x)<0.0001 or absf(d.y)<0.0001:return true
	var l=(rect.position-a)/d
	var h=(rect.end-a)/d
	return maxf(minf(l.x,h.x),minf(l.y,h.y))<=minf(maxf(l.x,h.x),maxf(l.y,h.y))
