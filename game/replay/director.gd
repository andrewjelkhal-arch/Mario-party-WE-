extends RefCounted
## Select the camera subjects from observed play. Team order on a results
## screen is not a reliable way to tell who drove or reached the last row.
const Arena=preload("res://arenas/contest.gd")
const MOMENT={"fall":18,"counter":13,"wave":26,"rescue":19,"hit":5,
	"crash":11,"smash":6,"brace":13,"vault":12,"stopped":24}
var recent={}
var best={}
var last_event=-1.0
var lead=-1
var changes={}
var gains={}
var previous={}
var start=-1.0

static func representative(a: Dictionary,stats: Dictionary,side: int) -> int:
	if a.game==2:return a.cars[side].driver
	for i in stats.order:
		if a.actors[i].side==side:return i
	return -1

static func opponent(a: Dictionary,stats: Dictionary,i: int) -> int:
	for side in stats.sides:
		if side!=a.actors[i].side:return representative(a,stats,side)
	return -1

static func shot(at: float,kind: String,i: int,j: int,score: float) -> Dictionary:
	return {"moment_at":at,"what":kind,"i":i,"j":j,"score":score}

func _impact(a: Dictionary,local: Array) -> void:
	if a.event.is_empty() or a.event.t<=last_event:return
	var e=a.event
	last_event=e.t
	if not MOMENT.has(e.type) or e.t<start:return
	var j=e.get("j",-1)
	if a.game==2 and j>=0:j=a.cars[j].gunner
	var kind=e.type
	if kind=="wave" and e.get("blocked",-1)>=0:
		j=e.blocked
		kind="stopped"
	if e.i==j:j=-1
	var score=MOMENT[kind]+(5 if e.i in local or j in local else 0)+e.t/a.duration*9.0
	if j>=0:score+=3.0
	recent=shot(e.t,kind,e.i,j,score)
	if e.t-start>=1.1 and score>=best.get("score",0.0):best=recent

# Preserve earlier highlights, but never infer a change of lead, gate
# crossing or newly mined star from an interval we didn't see.
func resume(at: float) -> void:
	start=at
	lead=-1
	previous.clear()
	recent={}

# The teammate with the highest running score can be below the roof
# while a partner puts them into the lead. Follow the active scorer.
func _action(a: Dictionary,stats: Dictionary,side: int) -> int:
	if a.game==2:return representative(a,stats,side)
	var hero=-1
	var gain=-INF
	for i in stats.order:
		var actor=a.actors[i]
		if actor.side!=side:continue
		if a.game==0 and actor.out>0:continue
		var value=actor.score if a.game==0 else actor.gold
		var delta=value-previous.get(i,value)
		if delta>gain:
			hero=i
			gain=delta
	return hero

func sample(a: Dictionary,local: Array) -> void:
	if start<0:start=a.t
	_impact(a,local)
	var special=a.get("special",false)
	if a.game==1 and not special:return
	var stats=Arena.standings(a)
	var top=stats.sides[0] if stats.winners.size()==1 else -1
	if top>=0 and lead>=0 and top!=lead and a.t-start>=1.1:
		var focus=_action(a,stats,top)
		if focus>=0:changes[top]=shot(a.t,"lead",focus,representative(a,stats,lead),33.0)
	if top>=0:lead=top
	if not special:
		if a.game==0:
			for i in stats.order:previous[i]=a.actors[i].score
		return
	for i in stats.order:
		var actor=a.actors[i]
		var side=actor.side
		if a.game==2 and a.cars[side].driver!=i:continue
		var key=side if a.game==2 else i
		var value=actor.score
		if a.game==1:value=actor.gold
		if a.game==2:value=a.cars[side].stamps
		var gain=value-previous.get(key,value)
		previous[key]=value
		if gain<=0 or a.t-start<1.1:continue
		var what="ring"
		if a.game==1:
			if gain>=Arena.Mine.EXIT_BONUS and actor.finish>=0:what="exit"
			elif gain>=Arena.Mine.SEAM_BONUS+Arena.Mine.ROW_GOLD and actor.shine>0:what="seam"
			else:continue
		if a.game==2:what="gate"
		var event=shot(a.t,what,i,opponent(a,stats,i),24.0+7.0*a.t/a.duration)
		if what=="exit":event.score+=4
		gains[side]=event

func bookmark(a: Dictionary,seat: int) -> Dictionary:
	var stats=Arena.standings(a)
	var player=seat if a.actors.has(seat) else -1
	var other=-1
	if not recent.is_empty() and a.t-recent.moment_at<=1.5:
		if player<0:player=recent.i
		if player==recent.i:other=recent.j
		elif player==recent.j:other=recent.i
	if player<0:player=representative(a,stats,stats.sides[0])
	if other<0 and a.game==1:other=opponent(a,stats,player)
	return shot(a.t,"mark",player,other,100.0)

func choose(s: Dictionary) -> Dictionary:
	var a=s.arena
	var stats=s.settlement.stats
	var side=s.settlement.winner
	var winner=representative(a,stats,side)
	var rival=opponent(a,stats,winner)
	var end=maxf(start,a.t-0.38)
	if s.settlement.tie:return shot(end,"tie",winner,rival,32.0)
	var objective=gains.get(side,{})
	var change=changes.get(side,{})
	var fresh=not change.is_empty() and a.t-change.moment_at<=4.5
	if not objective.is_empty():
		if fresh and change.moment_at>objective.moment_at+0.35:return change
		return objective
	if a.game==1:
		var gap=absf(a.actors[winner].z-a.actors[rival].z)
		var close=13.0-clampf(gap*2.8,0,13)
		return shot(end,"finish",winner,rival,10.0+close)
	if fresh:return change
	if a.game==2 and not a.get("special",false):
		var second=a.cars[a.actors[rival].side]
		if absf(a.cars[side].dist-second.dist)<Arena.Ride.PHOTO_GAP:
			return shot(end,"photo",winner,rival,29.0)
	if not best.is_empty():return best
	return shot(end,"finish",winner,rival,10.0)
