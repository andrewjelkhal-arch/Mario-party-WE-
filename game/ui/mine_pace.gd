extends RefCounted
## The first miner through ends either event. In Pay Dirt a different
## crew can still take first on gold, so track both races independently.
const Mine=preload("res://arenas/mine.gd")

# The upper half of a four-up layout has only 228 vertical pixels
# between the score and the keys. Leave the center free for the gem.
static func plate(box: Rect2,dash: bool) -> Rect2:
	var top=box.position.y+14 if box.position.y>0 else 93
	return Rect2(box.position.x+18,top,198 if dash and box.size.y<=450 else 400,61)

static func alert(box: Rect2) -> Rect2:
	var top=box.position.y+14 if box.position.y>0 else 93
	return Rect2(box.end.x-216,top,198,61)

static func read(a: Dictionary,table: Dictionary) -> Dictionary:
	var on_point={}
	var first=table.order[0]
	for i in table.order:
		var miner=a.actors[i]
		if Mine.mark(miner)>Mine.mark(a.actors[first]):first=i
		if not on_point.has(miner.side) or Mine.mark(miner)>Mine.mark(a.actors[on_point[miner.side]]):
			on_point[miner.side]=i
	var result={"first":first,"by_side":{}}
	var rich=a.get("special",false)
	for j in table.sides.size():
		var side=table.sides[j]
		var other=table.sides[1] if j==0 and table.sides.size()>1 else table.sides[0]
		var ours=a.actors[on_point[side]]
		var theirs=a.actors[on_point[other]]
		var lead=table.points[side]-table.points[other] if rich else Mine.mark(ours)-Mine.mark(theirs)
		var margin=Mine.depth_milli(ours)-Mine.depth_milli(theirs)
		var label="Tied"
		if lead!=0:
			var gap="<0.1" if absi(margin)<100 else "%.1f"%(absi(margin)*0.001)
			if rich:gap="%d gold"%absi(lead)
			label=gap+(" ahead" if lead>0 else " back")
		result.by_side[side]={"label":label,"lead":signi(lead),
			"front":ours.z,"rival":theirs.z,"first":on_point[side]}
	return result

static func cursor(box: Rect2,target: Vector2,shared: bool) -> Vector2:
	var marker=target*box.size+box.position
	var top=box.position.y+14 if box.position.y>0 else 93
	marker.x=clampf(marker.x,box.position.x+38,box.end.x-38)
	marker.y=clampf(marker.y,top+78,box.end.y-(207 if shared else 114))
	return marker
