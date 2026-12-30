extends RefCounted
## A compact explanation for the people who cannot see the winning view.
## Use exactly the rounded comparisons in Arena.standings.
const Arena=preload("res://arenas/contest.gd")
const Mine=Arena.Mine
const Ride=Arena.Ride

static func _lap_margin(units: int) -> String:
	var laps=units/float(Ride.LAP_WEIGHT)
	return "1 lap" if units==Ride.LAP_WEIGHT else ("%.3f of a lap"%laps if units<Ride.LAP_WEIGHT else "%.3f laps"%laps)

static func _race(a: Dictionary,first: int,next: int) -> String:
	var winner=a.cars[first]
	var other=a.cars[next]
	var delta=Ride.distance_units(winner)-Ride.distance_units(other)
	if a.get("special",false):
		var gates=winner.stamps-other.stamps
		if gates>0:return "Won by %d gate%s"%[gates,"" if gates==1 else "s"]
		if delta==0:return "Equal gates and distance"
		return "Equal gates    •    Won on distance by "+_lap_margin(delta)
	if delta==0:return "Equal distance to the nearest thousandth of a lap"
	return "Won by "+_lap_margin(delta)

static func _mine(s: Dictionary,first: int,next: int) -> String:
	var a=s.arena
	var stats=s.settlement.stats
	var top=stats.points[first]
	var second=stats.points[next]
	var gem=[]
	var us=-1
	var them=-1
	for i in stats.order:
		var v=a.actors[i]
		if v.side==first and us<0:us=i
		if v.side==next and them<0:them=i
		if v.finish>0:gem.append(i)
	if a.get("special",false):
		var reason="Same gold total" if top==second else "Won by %d gold"%(top-second)
		if gem.is_empty():return "Time ran out    •    "+reason
		if gem.size()>1:return reason+"    •    %d miners reached the gem for +%d each"%[gem.size(),Mine.EXIT_BONUS]
		var player=gem[0]
		var title=s.seats[player].name+("'s temp" if player==s.contest.proxy else "")
		return reason+"    •    %s reached the gem for +%d gold"%[title,Mine.EXIT_BONUS]
	var left=a.actors[us]
	var right=a.actors[them]
	if not gem.is_empty():
		if left.finish>0 and right.finish>0:return "Reached the gem together    •    %.2f s"%left.finish
		return "Reached the gem in %.2f s    •    %d walls cleared"%[left.finish,left.score]
	var diff=Mine.depth_milli(left)-Mine.depth_milli(right)
	if diff==0:
		if left.score==right.score:return "Equal depth and walls cleared"
		return "Equal depth    •    Cleared %d walls to %d"%[left.score,right.score]
	var amount=diff*0.001
	var depth="1 row" if diff==1000 else ("%.3f of a row"%amount if diff<1000 else "%.3f rows"%amount)
	return "Time ran out    •    Won by "+depth

# Finishing time and tunnel position used to share an unlabelled
# number column. Retain the thousandth used to rank close finishes.
static func row_label(actor: Dictionary) -> String:
	var units=Mine.depth_milli(actor)
	return "Row "+(str(units/1000) if units%1000==0 else String.num(units*0.001,3))

static func mine_score(actor: Dictionary) -> String:
	if actor.finish>0:return "Gem in %.2f s"%actor.finish
	return row_label(actor)+" • %d clear"%actor.score

static func reason(s: Dictionary) -> String:
	var stats=s.settlement.stats
	if stats.sides.size()<2:return ""
	var first=stats.sides[0]
	var next=stats.sides[1]
	var a=s.arena
	if a.game==1:return _mine(s,first,next)
	if a.game==2:return _race(a,first,next)
	var lead=stats.points[first]-stats.points[next]
	var line="Equal scores" if lead==0 else "Won by %d point%s"%[lead,"" if lead==1 else "s"]
	if a.get("special",false):return line+"    •    Only time in the gold ring scores"
	if lead==0:return line
	var kos=0
	for i in s.contest.sides[first]:kos+=a.actors[i].kos
	return line+"    •    %d knockout%s"%[kos,"" if kos==1 else "s"]
